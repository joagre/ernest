%% Type terms, substitution, unification, generalization, instantiation,
%% and printing. See include/ern_types.hrl for the term shapes. All state
%% is in #type_state{} and threaded; nothing is mutated.
-module(ern_types).

-export([new/0, fresh/1, fresh/2, fresh_named/2, annotation_name/2, restrictions/2,
         add_restriction/3, is_marked_in_value_position/2, settled_none/2, is_unknown/2,
         unknown_marked/2, unfixed/2, is_enclosing/2, is_enclosing/3, level/1, enter/1, leave/1,
         resolve/2, substitute/2, unify/3, free_variables/2, monomorphic/1, generalize/2,
         generalize/3, instantiate/2,
         instance/2, unknown_instance/2, value_positions_marked/2, replace_variables/2,
         mismatch_pair/3, format/2, format_annotation/2, format_pair/4, format_pair/5,
         instance_names/3, named_as_declared/2, value_variables/2, equality_variables/2,
         value_args/3, args_in_value/3, set_scope/5, printing/1, from_root/2, set_forms/2,
         code_namespace/2, as_code/1, set_effect_params/2, set_held_params/2, with_in_scope/2,
         type_name_text/2, format_scheme/2, format_with_requirement/3, format_call/4,
         format_params/3, format_error/1]).

-export_type([type_state/0, type/0, effect/0, qualified_name/0, id/0, restrictions/0]).

-include_lib("checker/include/ern_types.hrl").

-type id() :: pos_integer().
-type qualified_name() :: [atom()].
%% Report §3.9's two inferred restrictions.
-type restriction() :: equality | process_only.
-type restrictions() :: [restriction()].
-type effect() :: none | type().
-type type() :: {tvar, id()} | {tcon, qualified_name(), [type()]} | {ttuple, [type()]}
              | {tfn, [type()], effect(), type()}.

-record(type_state, {next = 1, level = 0, substitution = #{}, variables = #{}, namespace = [],
                     session_types = [], shadows = [], input_names = #{}, effect_params = #{},
                     held_params = #{}, forms = undefined, code = false, in_scope = []}).
%% namespace, session_types, shadows: the module being checked, whose
%% types print unqualified; the session's types that print so too, each
%% the latest declaration of its name (report §11.2); and the prelude's
%% type names that a type of the module or the session hides, which print
%% as `Prelude.x` (§11.5)
%% input_names: the name each module of the session's inputs prints
%% with, `$Input4` for the fourth input's (report §11.2)
%% effect_params: for each type with a parameter that is no value position
%% (report §3.9), whether each of its arguments is one; held_params: for
%% each declared type with a parameter no field holds, whether each of its
%% arguments is held (report §3.10)
%% forms: while a module is checked, the shortest resolving form of a
%% namespace from it (ern_resolve:shortest/3), or undefined; code: whether
%% a type prints as code a diagnostic writes, another module's type in
%% that form (report §11.5)
%%
%% in_scope: the variables the annotations around the definition being
%% checked write, each with its name, which a type printed takes no name
%% of for a variable of its own though it holds none of them (report
%% §11.5, with_in_scope/2)
-opaque type_state() :: #type_state{}.

%% The names a type's variables print with, given as the type is printed
%% (report §11.5). named: the name given each variable met so far;
%% effect_only: the variables in no value position, which print as effect
%% variables; values, effects: how many fresh names of each kind have been
%% tried; taken: the names in use, without their marks; claimed: each
%% annotation's name the type's variables carry, by the first variable to
%% carry it, which keeps it, so that no fresh name takes it first.
-record(variable_names, {named = #{}, effect_only = [], values = 0, effects = 0, taken = [],
                         claimed = #{}}).

%%
%% State and variables
%%

-spec new() -> type_state().
new() -> #type_state{}.

-spec fresh(type_state()) -> {type(), type_state()}.
fresh(TypeState) -> fresh(TypeState, []).

-spec fresh(type_state(), restrictions()) -> {type(), type_state()}.
fresh(#type_state{next = Id, level = Level, variables = Variables} = TypeState, Restrictions) ->
    Variable = #type_variable{id = Id, level = Level, restrictions = Restrictions},
    {{tvar, Id}, TypeState#type_state{next = Id + 1, variables = Variables#{Id => Variable}}}.

%% A variable an annotation names (report §3.9, §11.5).
-spec fresh_named(atom(), type_state()) -> {type(), type_state()}.
fresh_named(Name, TypeState) ->
    {{tvar, Id} = Type, #type_state{variables = Variables} = TypeState1} = fresh(TypeState),
    Variable = maps:get(Id, Variables),
    Named = Variable#type_variable{name = Name},
    {Type, TypeState1#type_state{variables = Variables#{Id => Named}}}.

%% The name of the annotation that wrote a type, a variable resolved, or
%% none where it is no variable an annotation names (report §11.5), a
%% variable named `none` among those that are.
-spec annotation_name(type(), type_state()) -> {ok, atom()} | none.
annotation_name(Type, #type_state{variables = Variables} = TypeState) ->
    case resolve(Type, TypeState) of
        {tvar, Id} ->
            case Variables of
                #{Id := #type_variable{name = Name}} when Name =/= undefined -> {ok, Name};
                _ -> none
            end;
        _ ->
            none
    end.

-spec restrictions(id(), type_state()) -> restrictions().
restrictions(Id, #type_state{variables = Variables}) ->
    (maps:get(Id, Variables))#type_variable.restrictions.

-spec add_restriction(type(), restriction(), type_state()) -> type_state().
add_restriction(Type, Restriction, TypeState) ->
    case resolve(Type, TypeState) of
        {tvar, Id} ->
            #type_state{variables = Variables} = TypeState,
            #type_variable{restrictions = Restrictions} = Variable = maps:get(Id, Variables),
            Restricted = Variable#type_variable{restrictions =
                                                    lists:usort([Restriction | Restrictions])},
            TypeState#type_state{variables = Variables#{Id => Restricted}};
        _ ->
            TypeState
    end.

%% Report §3.9: whether the variable is marked as standing in a value
%% position of a type the definition under inference holds, `m` of an
%% instance of `self`'s type, so that none does not bind it
%% (value_positions_marked/2); value_variables/2 reads one type's value
%% positions.
-spec is_marked_in_value_position(id(), type_state()) -> boolean().
is_marked_in_value_position(Id, #type_state{variables = Variables}) ->
    (maps:get(Id, Variables))#type_variable.value_position.

%% Report §4.6, §3.9: the variable Id bound to none as the top-level `let`
%% that holds it ends, a variable that stands in no value position of the
%% binding's type and is not process-only; a mark a call of `self` or
%% `monitor` left is its definition's, which has ended, as generalization
%% elides a marked variable (generalize/3).
-spec settled_none(id(), type_state()) -> type_state().
settled_none(Id, TypeState) ->
    bind(Id, none, TypeState).

%% Report §11.5: whether a type holds a variable that stands, at a use of a
%% definition whose check failed, for what its signature leaves open
%% (unknown_instance/2), so that what reads the type reports nothing of it:
%% the definition's own error is the cause.
-spec is_unknown(type() | none, type_state()) -> boolean().
is_unknown(Type, #type_state{variables = Variables} = TypeState) ->
    lists:any(fun(Id) -> (maps:get(Id, Variables))#type_variable.unknown end,
              free_variables(Type, TypeState)).

%% Report §11.5: each variable of Type marked unknown, a check that waited
%% on an unknown one standing for what the failed definition left open as
%% it does (is_unknown/2).
-spec unknown_marked(type() | none, type_state()) -> type_state().
unknown_marked(Type, TypeState) ->
    lists:foldl(fun marked_unknown/2, TypeState, free_variables(Type, TypeState)).

%% Report §3.9, §6.2: whether a type is still a variable as the definition
%% of the current level ends: `own` where the variable is the definition's,
%% made at its level or deeper and tied to no enclosing definition's since,
%% so that nothing after the definition but its calls can fix it;
%% `enclosing` where an enclosing definition holds it, whose end reads it;
%% and false where it is a type, or a variable an annotation names, which
%% means every type (§3.9).
-spec unfixed(type() | none, type_state()) -> own | enclosing | false.
unfixed(Type, #type_state{level = Level, variables = Variables} = TypeState) ->
    case resolve(Type, TypeState) of
        {tvar, Id} ->
            case maps:get(Id, Variables) of
                #type_variable{name = Name} when Name =/= undefined -> false;
                #type_variable{level = VariableLevel} when VariableLevel >= Level -> own;
                _ -> enclosing
            end;
        _ ->
            false
    end.

%% Report §3.9: whether the variable Id is held by a definition around the
%% one whose end the current level is, made at an enclosing definition's
%% level or tied to one of its variables since, a variable its annotation
%% names among them.
-spec is_enclosing(id(), type_state()) -> boolean().
is_enclosing(Id, #type_state{level = Level} = TypeState) ->
    is_enclosing(Id, Level, TypeState).

%% The same, of the definition whose level is Level (level/1), the current
%% level or one around it.
-spec is_enclosing(id(), non_neg_integer(), type_state()) -> boolean().
is_enclosing(Id, Level, #type_state{variables = Variables}) ->
    (maps:get(Id, Variables))#type_variable.level < Level.

%% The current level, at which the definition being inferred makes its
%% variables (report §3.9).
-spec level(type_state()) -> non_neg_integer().
level(#type_state{level = Level}) -> Level.

-spec enter(type_state()) -> type_state().
enter(#type_state{level = Level} = TypeState) -> TypeState#type_state{level = Level + 1}.

-spec leave(type_state()) -> type_state().
leave(#type_state{level = Level} = TypeState) -> TypeState#type_state{level = Level - 1}.

%%
%% Substitution
%%

%% Follow bindings at the root only.
-spec resolve(type() | none, type_state()) -> type() | none.
resolve({tvar, Id} = Type, #type_state{substitution = Substitution} = TypeState) ->
    case Substitution of
        #{Id := Bound} -> resolve(Bound, TypeState);
        _ -> Type
    end;
resolve(Type, _TypeState) ->
    Type.

%% Follow bindings everywhere: the type with the substitution applied.
-spec substitute(type() | none, type_state()) -> type() | none.
substitute(Type, TypeState) ->
    case resolve(Type, TypeState) of
        {tcon, QualifiedName, Args} ->
            {tcon, QualifiedName, [substitute(Arg, TypeState) || Arg <- Args]};
        {ttuple, Elements} ->
            {ttuple, [substitute(Element, TypeState) || Element <- Elements]};
        {tfn, Params, Effect, Result} ->
            {tfn, [substitute(Param, TypeState) || Param <- Params],
             substitute(Effect, TypeState), substitute(Result, TypeState)};
        Other ->
            Other
    end.

bind(Id, Type, #type_state{substitution = Substitution} = TypeState) ->
    TypeState#type_state{substitution = Substitution#{Id => Type}}.

%%
%% Unification
%%

%% Expected is the expected type and Actual the actual one. A function's
%% parameters are unified the other way round, since there the actual
%% function is the one handed a value.
-spec unify(type() | none, type() | none, type_state()) -> {ok, type_state()} | {error, term()}.
unify(Expected, Actual, TypeState) ->
    try
        {ok, unify_resolved(resolve(Expected, TypeState), resolve(Actual, TypeState), TypeState)}
    catch
        throw:{unify_error, Reason} -> {error, Reason}
    end.

unify_resolved(Type, Type, TypeState) ->
    TypeState;
unify_resolved({tvar, Id} = Variable, Type, TypeState) ->
    bind_variable(Id, Variable, Type, TypeState);
unify_resolved(Type, {tvar, Id} = Variable, TypeState) ->
    bind_variable(Id, Variable, Type, TypeState);
unify_resolved({tcon, QualifiedName, ExpectedArgs}, {tcon, QualifiedName, ActualArgs}, TypeState)
  when length(ExpectedArgs) =:= length(ActualArgs) ->
    unify_list(ExpectedArgs, ActualArgs, TypeState);
unify_resolved({ttuple, ExpectedElements}, {ttuple, ActualElements}, TypeState)
  when length(ExpectedElements) =:= length(ActualElements) ->
    unify_list(ExpectedElements, ActualElements, TypeState);
unify_resolved({tfn, ExpectedParams, ExpectedEffect, ExpectedResult},
               {tfn, ActualParams, ActualEffect, ActualResult}, TypeState) ->
    case length(ExpectedParams) =:= length(ActualParams) of
        true ->
            TypeState1 = unify_list(ActualParams, ExpectedParams, TypeState),
            TypeState2 = unify_resolved(resolve(ExpectedEffect, TypeState1),
                                        resolve(ActualEffect, TypeState1), TypeState1),
            unify_resolved(resolve(ExpectedResult, TypeState2),
                           resolve(ActualResult, TypeState2), TypeState2);
        false ->
            throw({unify_error, {arity, length(ExpectedParams), length(ActualParams)}})
    end;
unify_resolved(none, Type, _TypeState) ->
    throw({unify_error, {none_vs_mailbox, Type}});
unify_resolved(Type, none, _TypeState) ->
    throw({unify_error, {none_vs_mailbox, Type}});
unify_resolved(Expected, Actual, _TypeState) ->
    throw({unify_error, {mismatch, Expected, Actual}}).

unify_list([], [], TypeState) ->
    TypeState;
unify_list([Expected | ExpectedRest], [Actual | ActualRest], TypeState) ->
    TypeState1 = unify_resolved(resolve(Expected, TypeState), resolve(Actual, TypeState),
                                TypeState),
    unify_list(ExpectedRest, ActualRest, TypeState1).

%% Binding a variable: the occurs check, the restrictions' rules, level
%% adjustment. None against a process-only variable, or one that stands in
%% a value position (report §3.9), fails as none against a mailbox type
%% does.
bind_variable(Id, Variable, none, #type_state{variables = Variables} = TypeState) ->
    case maps:get(Id, Variables) of
        #type_variable{value_position = true} -> throw({unify_error, {none_vs_mailbox, Variable}});
        #type_variable{restrictions = Restrictions} ->
            case lists:member(process_only, Restrictions) of
                true -> throw({unify_error, {none_vs_mailbox, Variable}});
                false -> bind(Id, none, TypeState)
            end
    end;
bind_variable(Id, _Variable, {tvar, SurvivorId}, TypeState) ->
    %% two variables: merge the restrictions and the marks into the
    %% survivor, keep the lower level and the annotation's name, if only the
    %% bound one has it (§11.5)
    #type_state{variables = Variables} = TypeState,
    #type_variable{level = Level, restrictions = Restrictions, name = Name,
                   value_position = InValue, unknown = Unknown} = maps:get(Id, Variables),
    #type_variable{level = SurvivorLevel, restrictions = SurvivorRestrictions,
                   name = SurvivorName, value_position = SurvivorInValue,
                   unknown = SurvivorUnknown} = Survivor = maps:get(SurvivorId, Variables),
    KeptName = case SurvivorName of undefined -> Name; _ -> SurvivorName end,
    Merged = Survivor#type_variable{level = min(Level, SurvivorLevel),
                                    restrictions = lists:usort(Restrictions
                                                               ++ SurvivorRestrictions),
                                    name = KeptName,
                                    value_position = InValue orelse SurvivorInValue,
                                    unknown = Unknown orelse SurvivorUnknown},
    TypeState1 = TypeState#type_state{variables = Variables#{SurvivorId => Merged}},
    bind(Id, {tvar, SurvivorId}, TypeState1);
bind_variable(Id, Variable, Type, TypeState) ->
    case occurs(Id, Type, TypeState) of
        true -> throw({unify_error, {occurs, Variable, Type}});
        false ->
            TypeState1 = adjust_levels(Id, Type, TypeState),
            bind(Id, Type, pass_unknown(Id, Type, pass_equality(Id, Type, TypeState1)))
    end.

%% Report §3.10: a variable with the equality restriction passes it to the
%% variables the type it is bound to holds (equality_variables/2), so that
%% what they are bound to later is compared as the variable's own binding
%% is, and to no other.
pass_equality(Id, Type, TypeState) ->
    case lists:member(equality, restrictions(Id, TypeState)) of
        true ->
            lists:foldl(fun(HeldId, Acc) -> add_restriction({tvar, HeldId}, equality, Acc) end,
                        TypeState, equality_variables(substitute(Type, TypeState), TypeState));
        false ->
            TypeState
    end.

%% Report §11.5: an unknown variable passes the mark to the variables of
%% the type it is bound to, which stand for what the failed definition left
%% open as it did.
pass_unknown(Id, Type, #type_state{variables = Variables} = TypeState) ->
    case maps:get(Id, Variables) of
        #type_variable{unknown = true} ->
            lists:foldl(fun marked_unknown/2, TypeState, free_variables(Type, TypeState));
        _ ->
            TypeState
    end.

marked_unknown(Id, #type_state{variables = Variables} = TypeState) ->
    Variable = maps:get(Id, Variables),
    TypeState#type_state{variables = Variables#{Id => Variable#type_variable{unknown = true}}}.

occurs(Id, Type, TypeState) ->
    case resolve(Type, TypeState) of
        {tvar, Id} -> true;
        {tvar, _} -> false;
        {tcon, _, Args} -> lists:any(fun(Arg) -> occurs(Id, Arg, TypeState) end, Args);
        {ttuple, Elements} ->
            lists:any(fun(Element) -> occurs(Id, Element, TypeState) end, Elements);
        {tfn, Params, Effect, Result} ->
            lists:any(fun(Part) -> occurs(Id, Part, TypeState) end, [Effect, Result | Params]);
        none -> false
    end.

%% Variables inside Type inherit the bound variable's level if lower, so
%% that generalization never quantifies a variable that escaped outward.
adjust_levels(Id, Type, #type_state{variables = Variables} = TypeState) ->
    #type_variable{level = Level} = maps:get(Id, Variables),
    Lower = fun(FreeId, #type_state{variables = Current} = Acc) ->
                #type_variable{level = FreeLevel} = Free = maps:get(FreeId, Current),
                case FreeLevel > Level of
                    true ->
                        Acc#type_state{variables =
                                           Current#{FreeId => Free#type_variable{level = Level}}};
                    false ->
                        Acc
                end
            end,
    lists:foldl(Lower, TypeState, free_variables(Type, TypeState)).

%% Free variable ids of a type, in order of first occurrence.
-spec free_variables(type() | none, type_state()) -> [id()].
free_variables(Type, TypeState) ->
    lists:reverse(free_variables(Type, TypeState, [])).

free_variables(Type, TypeState, Acc) ->
    Free = fun(Part, PartAcc) -> free_variables(Part, TypeState, PartAcc) end,
    case resolve(Type, TypeState) of
        {tvar, Id} ->
            case lists:member(Id, Acc) of
                true -> Acc;
                false -> [Id | Acc]
            end;
        {tcon, _, Args} -> lists:foldl(Free, Acc, Args);
        {ttuple, Elements} -> lists:foldl(Free, Acc, Elements);
        {tfn, Params, Effect, Result} -> lists:foldl(Free, Acc, Params ++ [Effect, Result]);
        none -> Acc
    end.

%%
%% Schemes
%%

-spec monomorphic(type()) -> #scheme{}.
monomorphic(Type) -> #scheme{quantified = [], type = Type}.

%% Quantify the variables of Type created at a deeper level than the
%% current one, carrying their restrictions, every effect variable among
%% them (report §3.9), but for a function's own effect that occurs nowhere
%% else, outside a parameter, which is none (elided_own_effect/3); one it
%% does not quantify, which a name in scope around the definition holds,
%% is that name's mailbox type and stays (§3.9). The mark of a value
%% position is the body's and not the scheme's: a variable that
%% stands in one of the scheme's type is marked again at each instance,
%% and one that stands in none, whose body called `self` or `monitor`
%% without showing the address, may be none at a call (§3.9).
-spec generalize(type(), type_state()) -> {#scheme{}, type_state()}.
generalize(Type, TypeState) -> generalize(Type, [], TypeState).

-spec generalize(type(), [id()], type_state()) -> {#scheme{}, type_state()}.
generalize(Type, Keep, #type_state{level = Level, variables = Variables} = TypeState) ->
    Quantifies = fun(Id) ->
                     (maps:get(Id, Variables))#type_variable.level > Level
                         orelse lists:member(Id, Keep)
                 end,
    Elides = fun(Id) -> Quantifies(Id) andalso not lists:member(Id, Keep) end,
    Elided = elided_own_effect(substitute(Type, TypeState), Elides, TypeState),
    Ids = [Id || Id <- free_variables(Elided, TypeState), Quantifies(Id)],
    Names = maps:from_list([{Id, Name} || Id <- Ids,
                                          Name <- [(maps:get(Id, Variables))#type_variable.name],
                                          Name =/= undefined]),
    Quantified = [{Id, (maps:get(Id, Variables))#type_variable.restrictions} || Id <- Ids],
    {#scheme{quantified = Quantified, type = Elided, names = Names}, TypeState}.

%% Report §3.9, §11.5: a function type's own effect variable that occurs
%% nowhere else in the type, is not process-only and is one Elides takes,
%% is none, in the type itself and within its result alike, since every
%% caller binds such a variable as it binds none; one within a parameter's
%% type stays, since none there would refuse a function with a mailbox
%% type where the variable admits one. Generalization takes one it
%% quantifies and does not keep (generalize/3); a printed type, and a type
%% read outside generalization, one that stands in no value position of a
%% type the definition holds (unmarked/1).
elided_own_effect(Type, Elides, TypeState) ->
    elided_own_effect(Type, count_variables(Type, #{}), Elides, TypeState).

elided_own_effect({tfn, Params, Effect, Result}, Counts, Elides, TypeState) ->
    Kept = case Effect of
               {tvar, Id} ->
                   case maps:get(Id, Counts) =:= 1
                       andalso not lists:member(process_only, restrictions(Id, TypeState))
                       andalso Elides(Id) of
                       true -> none;
                       false -> Effect
                   end;
               _ ->
                   Effect
           end,
    {tfn, Params, Kept, elided_own_effect(Result, Counts, Elides, TypeState)};
elided_own_effect({tcon, QualifiedName, Args}, Counts, Elides, TypeState) ->
    {tcon, QualifiedName, [elided_own_effect(Arg, Counts, Elides, TypeState) || Arg <- Args]};
elided_own_effect({ttuple, Elements}, Counts, Elides, TypeState) ->
    {ttuple, [elided_own_effect(Element, Counts, Elides, TypeState) || Element <- Elements]};
elided_own_effect(Type, _Counts, _Elides, _TypeState) ->
    Type.

%% Report §3.9: the lone effect variables a type read outside
%% generalization elides, those that stand in no value position of a type
%% the definition holds, since a marked one is a mailbox type until its
%% definition ends, where a call of `self` or `monitor` left it.
unmarked(TypeState) ->
    fun(Id) -> not is_marked_in_value_position(Id, TypeState) end.

count_variables({tvar, Id}, Counts) -> maps:update_with(Id, fun(Count) -> Count + 1 end, 1, Counts);
count_variables({tcon, _, Args}, Counts) -> lists:foldl(fun count_variables/2, Counts, Args);
count_variables({ttuple, Elements}, Counts) -> lists:foldl(fun count_variables/2, Counts, Elements);
count_variables({tfn, Params, Effect, Result}, Counts) ->
    lists:foldl(fun count_variables/2, Counts, Params ++ [Effect, Result]);
count_variables(none, Counts) -> Counts.

effect_positions({tfn, Params, Effect, Result}, Acc) ->
    Acc1 = case Effect of {tvar, Id} -> [Id | Acc]; _ -> Acc end,
    lists:foldl(fun effect_positions/2, Acc1, Params ++ [Result]);
effect_positions({tcon, _, Args}, Acc) -> lists:foldl(fun effect_positions/2, Acc, Args);
effect_positions({ttuple, Elements}, Acc) -> lists:foldl(fun effect_positions/2, Acc, Elements);
effect_positions(_, Acc) -> Acc.

%% Fresh variables for the quantified ones, restrictions copied. An
%% instance's variables carry no names: a name belongs to the annotation
%% that wrote it, not to a use of the value (report §11.5).
-spec instantiate(#scheme{}, type_state()) -> {type(), type_state()}.
instantiate(Scheme, TypeState) ->
    {Type, _, TypeState1} = instance(Scheme, TypeState),
    {Type, TypeState1}.

%% Report §4.9: an instance of a declaration's scheme, and its requirement
%% at that instance, each member with the type its variable stands for
%% there. A monomorphic scheme's variables are its own, so its requirement
%% names them as they are. Report §3.9: an effect variable of the instance
%% that stands in a value position too, `m` of `self`'s, is marked so.
-spec instance(#scheme{}, type_state()) -> {type(), [{type(), atom()}], type_state()}.
instance(Scheme, TypeState) ->
    {Instance, Requirement, _, TypeState1} = replaced(Scheme, TypeState),
    {Instance, Requirement, TypeState1}.

%% Report §11.5: an instance of the scheme of a definition whose check
%% failed, or of a constructor, as instance/2 makes it, each variable that
%% stands for one its signature or its fields leave open, which no
%% annotation names, marked unknown.
-spec unknown_instance(#scheme{}, type_state()) -> {type(), [{type(), atom()}], type_state()}.
unknown_instance(#scheme{names = Names} = Scheme, TypeState) ->
    {Instance, Requirement, Replacements, TypeState1} = replaced(Scheme, TypeState),
    Open = [NewId || Id := {tvar, NewId} <- Replacements, not is_map_key(Id, Names)],
    {Instance, Requirement, lists:foldl(fun marked_unknown/2, TypeState1, Open)}.

replaced(#scheme{quantified = Quantified, type = Type, requirement = Requirement}, TypeState) ->
    Fresh = fun({Id, Restrictions}, {Replacements, Acc}) ->
                {Variable, Acc1} = fresh(Acc, Restrictions),
                {Replacements#{Id => Variable}, Acc1}
            end,
    {Replacements, TypeState1} = lists:foldl(Fresh, {#{}, TypeState}, Quantified),
    Instance = replace_variables(Type, Replacements),
    {Instance,
     [{maps:get(Id, Replacements, {tvar, Id}), Member} || {Id, Member} <- Requirement],
     Replacements, value_positions_marked(Instance, TypeState1)}.

%% Report §3.9: each effect variable of Type that also stands in a value
%% position, in a signature or an instance, ranges over types alone, and is
%% marked so that none does not bind it while its definition is inferred.
-spec value_positions_marked(type(), type_state()) -> type_state().
value_positions_marked(Type, TypeState) ->
    Substituted = substitute(Type, TypeState),
    case effect_variables(Substituted) of
        [] ->
            TypeState;
        Effects ->
            Values = value_variables(Substituted, TypeState),
            lists:foldl(fun marked_in_value_position/2, TypeState,
                        [Id || Id <- Effects, lists:member(Id, Values)])
    end.

marked_in_value_position(Id, #type_state{variables = Variables} = TypeState) ->
    Variable = maps:get(Id, Variables),
    TypeState#type_state{variables =
                             Variables#{Id => Variable#type_variable{value_position = true}}}.

%% The type with each variable Replacements names replaced by its type.
-spec replace_variables(type() | none, #{id() => type()}) -> type() | none.
replace_variables({tvar, Id} = Variable, Replacements) ->
    maps:get(Id, Replacements, Variable);
replace_variables({tcon, QualifiedName, Args}, Replacements) ->
    {tcon, QualifiedName, [replace_variables(Arg, Replacements) || Arg <- Args]};
replace_variables({ttuple, Elements}, Replacements) ->
    {ttuple, [replace_variables(Element, Replacements) || Element <- Elements]};
replace_variables({tfn, Params, Effect, Result}, Replacements) ->
    {tfn, [replace_variables(Param, Replacements) || Param <- Params],
     replace_variables(Effect, Replacements), replace_variables(Result, Replacements)};
replace_variables(none, _) ->
    none.

%%
%% Printing, report §11.5. Variables are named a, b, c, ... in order of
%% appearance; a variable with the equality restriction prints as a=, and a
%% process-only effect variable in no value position as m+.
%%

%% Report §11.5: the differing part of two types that do not unify, so a
%% message shows Int against String rather than two whole function types.
-spec mismatch_pair(type() | none, type() | none, type_state()) ->
          {type() | none, type() | none}.
mismatch_pair(Expected, Actual, TypeState) ->
    differing(substitute(Expected, TypeState), substitute(Actual, TypeState), TypeState).

differing({tcon, QualifiedName, ExpectedArgs}, {tcon, QualifiedName, ActualArgs}, TypeState)
  when length(ExpectedArgs) =:= length(ActualArgs) ->
    first_differing(ExpectedArgs, ActualArgs,
                    {{tcon, QualifiedName, ExpectedArgs}, {tcon, QualifiedName, ActualArgs}},
                    TypeState);
differing({ttuple, ExpectedElements}, {ttuple, ActualElements}, TypeState)
  when length(ExpectedElements) =:= length(ActualElements) ->
    first_differing(ExpectedElements, ActualElements,
                    {{ttuple, ExpectedElements}, {ttuple, ActualElements}}, TypeState);
differing({tfn, ExpectedParams, ExpectedEffect, ExpectedResult} = Expected,
          {tfn, ActualParams, ActualEffect, ActualResult} = Actual, TypeState)
  when length(ExpectedParams) =:= length(ActualParams) ->
    first_differing(ExpectedParams ++ [ExpectedEffect, ExpectedResult],
                    ActualParams ++ [ActualEffect, ActualResult], {Expected, Actual}, TypeState);
differing(Expected, Actual, _TypeState) ->
    {Expected, Actual}.

%% The parts unified in order, each under what the parts before it bound,
%% and the first that does not unify named. A part where either side is a
%% variable does not differ, since the variable takes the other.
first_differing(ExpectedParts, ActualParts, Whole, TypeState) ->
    first_failing(lists:zip(ExpectedParts, ActualParts), Whole, TypeState).

first_failing([], Whole, _TypeState) ->
    Whole;
first_failing([{Expected, Actual} | Rest], Whole, TypeState) ->
    case unify(Expected, Actual, TypeState) of
        {ok, TypeState1} ->
            first_failing(Rest, Whole, TypeState1);
        {error, _} ->
            case is_variable(Expected) orelse is_variable(Actual) of
                true -> first_failing(Rest, Whole, TypeState);
                false -> differing(substitute(Expected, TypeState),
                                   substitute(Actual, TypeState), TypeState)
            end
    end.

is_variable({tvar, _}) -> true;
is_variable(_) -> false.

-spec format(type() | none, type_state()) -> string().
format(Type, TypeState) ->
    %% report §11.5: a function's own effect variable that occurs nowhere
    %% else, outside a parameter, and is not process-only, prints as none,
    %% but one a call of `self` or `monitor` marked while its definition is
    %% inferred, which is a mailbox type until the definition ends (§3.9)
    Elided = elided_own_effect(substitute(Type, TypeState), unmarked(TypeState), TypeState),
    EffectOnly = effect_only_variables(Elided, TypeState),
    {Text, _} = format_type(Elided, TypeState,
                            #variable_names{effect_only = EffectOnly,
                                            claimed = maps:merge(in_scope(TypeState),
                                                                 claimed(Elided, TypeState))}),
    lists:flatten(Text).

%% Report §11.5: a type as a help writes it in an annotation, as code
%% (as_code/1), each variable left in it, which the writer chooses, written
%% `...`, a process-only effect variable among them:
%% `Address(Option(...))`, `() -> Unit receiving ...`. Report §4.9: a
%% function type's effect that is a variable not process-only is left out,
%% with its `receiving`: `() -> List(...)`.
-spec format_annotation(type() | none, type_state()) -> string().
format_annotation(Type, TypeState) ->
    Closed = closed_effects(substitute(Type, TypeState), TypeState),
    Chosen = maps:from_list([{Id, {tcon, ['...'], []}}
                             || Id <- free_variables(Closed, TypeState)]),
    format(replace_variables(Closed, Chosen), as_code(TypeState)).

%% A substituted type with each function type's effect that is a variable
%% not process-only none.
closed_effects({tfn, Params, Effect, Result}, TypeState) ->
    Closed = case Effect of
                 {tvar, Id} ->
                     case lists:member(process_only, restrictions(Id, TypeState)) of
                         true -> Effect;
                         false -> none
                     end;
                 _ ->
                     closed_effects(Effect, TypeState)
             end,
    {tfn, [closed_effects(Param, TypeState) || Param <- Params], Closed,
     closed_effects(Result, TypeState)};
closed_effects({tcon, QualifiedName, Args}, TypeState) ->
    {tcon, QualifiedName, [closed_effects(Arg, TypeState) || Arg <- Args]};
closed_effects({ttuple, Elements}, TypeState) ->
    {ttuple, [closed_effects(Element, TypeState) || Element <- Elements]};
closed_effects(Type, _TypeState) ->
    Type.

%% Report §11.5: two types a message prints together, an expected one and
%% one found, named as one, so that a variable has one name in both and
%% two variables never share one, and none named with one of Taken, the
%% names a pattern the message shows binds, so that a type found for
%% `#(a, b)` reads `#(c, d)` and not the pattern again.
-spec format_pair(type(), type(), [string()], type_state()) -> {string(), string()}.
format_pair(Expected, Actual, Taken, TypeState) ->
    format_pair(Expected, Actual, Taken, [], TypeState).

%% Kept: the effect variables printed though lone, an annotation's whose
%% binding the mismatch is (report §11.5).
-spec format_pair(type(), type(), [string()], [id()], type_state()) -> {string(), string()}.
format_pair(Expected, Actual, Taken, Kept, TypeState) ->
    {ttuple, [SubstitutedExpected, SubstitutedActual]} = Substituted =
        substitute({ttuple, [Expected, Actual]}, TypeState),
    Counts = count_variables(Substituted, #{}),
    Unmarked = unmarked(TypeState),
    Elides = fun(Id) -> Unmarked(Id) andalso not lists:member(Id, Kept) end,
    {ttuple, [ElidedExpected, ElidedActual]} = Elided =
        {ttuple, [elided_own_effect(SubstitutedExpected, Counts, Elides, TypeState),
                  elided_own_effect(SubstitutedActual, Counts, Elides, TypeState)]},
    EffectOnly = effect_only_variables(Elided, TypeState),
    Names = #variable_names{effect_only = EffectOnly, taken = Taken,
                            claimed = maps:merge(in_scope(TypeState),
                                                 claimed(Elided, TypeState))},
    {ExpectedText, Names1} = format_type(ElidedExpected, TypeState, Names),
    {ActualText, _} = format_type(ElidedActual, TypeState, Names1),
    {lists:flatten(ExpectedText), lists:flatten(ActualText)}.

%% Report §11.5: the names Scheme's declaration gives its variables, by the
%% ids of the variables of Instance, an instance of the scheme's type, that
%% stand in their places; a variable the declaration leaves unnamed is not
%% among them.
-spec instance_names(#scheme{}, type(), type_state()) -> #{id() => atom()}.
instance_names(#scheme{type = Type, names = Names}, Instance, TypeState) ->
    aligned(Type, substitute(Instance, TypeState), Names, #{}).

aligned({tvar, Id}, {tvar, InstanceId}, Names, Acc) ->
    case Names of
        #{Id := Name} -> Acc#{InstanceId => Name};
        _ -> Acc
    end;
aligned({tcon, QualifiedName, Args}, {tcon, QualifiedName, InstanceArgs}, Names, Acc) ->
    aligned_list(Args, InstanceArgs, Names, Acc);
aligned({ttuple, Elements}, {ttuple, InstanceElements}, Names, Acc) ->
    aligned_list(Elements, InstanceElements, Names, Acc);
aligned({tfn, Params, Effect, Result}, {tfn, InstanceParams, InstanceEffect, InstanceResult},
        Names, Acc) ->
    aligned_list([Effect, Result | Params], [InstanceEffect, InstanceResult | InstanceParams],
                 Names, Acc);
aligned(_Type, _Instance, _Names, Acc) ->
    Acc.

aligned_list([Type | Types], [Instance | Instances], Names, Acc) ->
    aligned_list(Types, Instances, Names, aligned(Type, Instance, Names, Acc));
aligned_list(_Types, _Instances, _Names, Acc) ->
    Acc.

%% Report §11.5: the state a message prints under where its label shows a
%% declaration's type beside an instance of it: each variable of the
%% instance, by its id in Named, that is still a variable no annotation
%% names takes the name the declaration gives the variable it stands for,
%% so that the message and its label name one variable alike. The state
%% serves the printing alone, since an instance's variables carry no names
%% of their own (instantiate/2).
-spec named_as_declared(#{id() => atom()}, type_state()) -> type_state().
named_as_declared(Named, #type_state{variables = Variables} = TypeState) ->
    Name = fun(Id, Given, Acc) ->
               case resolve({tvar, Id}, TypeState) of
                   {tvar, Representative} ->
                       case Acc of
                           #{Representative := #type_variable{name = undefined} = Variable} ->
                               Acc#{Representative => Variable#type_variable{name = Given}};
                           _ ->
                               Acc
                       end;
                   _ ->
                       Acc
               end
           end,
    TypeState#type_state{variables = maps:fold(Name, Variables, Named)}.

%% Variables that occur in no value position are named e, e1, ...: those
%% after `receiving`, and those only in a type argument that is no value
%% position, `H(e)`; the others a, b, c, d, f, ... (report §3.9 writes `e`
%% for effect variables).
effect_only_variables(Type, TypeState) ->
    free_variables(Type, TypeState) -- value_variables(Type, TypeState).

%% The variable ids in value positions of a substituted type. Report §3.9:
%% a type argument is a value position unless the state says its parameter
%% occurs in no value position of the type's fields.
-spec value_variables(type() | none, type_state()) -> [id()].
value_variables(Type, #type_state{effect_params = EffectParams}) ->
    lists:usort(value_positions(Type, EffectParams, [])).

%% Report §3.10: the variable ids a substituted type holds, which `==` on a
%% value of it gives the equality constraint: a tuple holds its components,
%% a built-in or a foreign type its arguments, and a declared type those
%% arguments whose parameter its fields hold, as the state says, so that
%% `m` of `Peer.Service(m)` is none. A function type, which has no
%% equality, is read as value_variables/2 reads it.
-spec equality_variables(type() | none, type_state()) -> [id()].
equality_variables(Type, #type_state{held_params = HeldParams}) ->
    lists:usort(value_positions(Type, HeldParams, [])).

%% The arguments of a type in value positions, those whose parameter occurs
%% in a value position of the type's fields (report §3.9).
-spec value_args(qualified_name(), [type()], type_state()) -> [type()].
value_args(QualifiedName, Args, #type_state{effect_params = EffectParams}) ->
    args_in_value(QualifiedName, Args, EffectParams).

%% The same against IsValue, for each type with a parameter in no value
%% position whether each parameter is in one, as the state holds it or as
%% the checker's fixpoint builds it; a type IsValue does not name has
%% every argument in a value position. A type's name a message prints
%% alone, `{tcon, QualifiedName, []}`, has none (report §11.5).
-spec args_in_value(qualified_name(), [type()], #{qualified_name() => [boolean()]}) ->
          [type()].
args_in_value(_QualifiedName, [], _IsValue) ->
    [];
args_in_value(QualifiedName, Args, IsValue) ->
    case IsValue of
        #{QualifiedName := TypeIsValue} -> [Arg || {Arg, true} <- lists:zip(Args, TypeIsValue)];
        _ -> Args
    end.

%% The variable ids in effect positions of a substituted type, those after
%% `receiving`.
effect_variables(Type) -> lists:usort(effect_positions(Type, [])).

value_positions({tvar, Id}, _EffectParams, Acc) ->
    [Id | Acc];
value_positions({tcon, QualifiedName, Args}, EffectParams, Acc) ->
    value_positions_list(args_in_value(QualifiedName, Args, EffectParams), EffectParams, Acc);
value_positions({ttuple, Elements}, EffectParams, Acc) ->
    value_positions_list(Elements, EffectParams, Acc);
value_positions({tfn, Params, _Effect, Result}, EffectParams, Acc) ->
    value_positions_list(Params ++ [Result], EffectParams, Acc);
value_positions(none, _EffectParams, Acc) ->
    Acc.

value_positions_list(Types, EffectParams, Acc) ->
    lists:foldl(fun(Type, TypeAcc) -> value_positions(Type, EffectParams, TypeAcc) end, Acc,
                Types).

%% The module being checked, the session's types, the prelude's type names
%% they hide, which print as `Prelude.x` (report §11.5), and the names the
%% session's inputs print with (§11.2).
-spec set_scope(qualified_name(), [qualified_name()], [atom()], #{qualified_name() => string()},
                type_state()) -> type_state().
set_scope(Namespace, SessionTypes, Shadows, InputNames, TypeState) ->
    TypeState#type_state{namespace = Namespace, session_types = SessionTypes, shadows = Shadows,
                         input_names = InputNames}.

%% Report §11.5: the state a type prints under, the module's scope and its
%% types' parameters that are no value position, kept from TypeState, and
%% no variable, for printing a type whose variables are its own.
-spec printing(type_state()) -> type_state().
printing(#type_state{namespace = Namespace, session_types = SessionTypes, shadows = Shadows,
                     input_names = InputNames, effect_params = EffectParams}) ->
    #type_state{namespace = Namespace, session_types = SessionTypes, shadows = Shadows,
                input_names = InputNames, effect_params = EffectParams}.

%% Report §12.3: the state a check's cause prints a type under, TypeState
%% with no module's scope, so that a type name is written whole from the
%% root, as a trace writes a name (§4.2), whichever module's crossing made
%% the check, a prelude type's plain. Under a session's input a type the
%% session declared, the latest of its name or one shadowed, is written in
%% Session, the session's namespace as a trace writes it, `$Session1.Count`
%% (§11.2); none outside one.
-spec from_root([atom()] | none, type_state()) -> type_state().
from_root(none, TypeState) ->
    TypeState#type_state{namespace = [], session_types = [], shadows = [], input_names = #{}};
from_root(Session,
          #type_state{session_types = SessionTypes, input_names = InputNames} = TypeState) ->
    Text = ern_namespace:text(Session),
    Inputs = [lists:droplast(Type) || Type <- SessionTypes] ++ maps:keys(InputNames),
    TypeState#type_state{namespace = [], session_types = [], shadows = [],
                         input_names = maps:from_list([{Input, Text} || Input <- Inputs])}.

%% Report §11.5: the shortest resolving form of each namespace from the
%% module being checked, Forms, or undefined, where every name is printed
%% whole.
-spec set_forms(fun(([atom(), ...]) -> [atom(), ...]) | undefined, type_state()) ->
          type_state().
set_forms(Forms, TypeState) ->
    TypeState#type_state{forms = Forms}.

%% Report §11.5: a namespace as code a diagnostic writes it, its shortest
%% resolving form from the module being checked, or whole where no form is
%% known.
-spec code_namespace([atom(), ...], type_state()) -> [atom(), ...].
code_namespace(Namespace, #type_state{forms = undefined}) -> Namespace;
code_namespace(Namespace, #type_state{forms = Forms}) -> Forms(Namespace).

%% Report §11.5: the state a type prints under as code a diagnostic writes,
%% in its message or its help: another module's type in its shortest
%% resolving form where the error stands.
-spec as_code(type_state()) -> type_state().
as_code(TypeState) ->
    TypeState#type_state{code = true}.

%% Report §3.9: the types with a parameter that occurs in no value position
%% of their fields, each with whether each of its arguments is a value
%% position.
-spec set_effect_params(#{qualified_name() => [boolean()]}, type_state()) -> type_state().
set_effect_params(EffectParams, TypeState) ->
    TypeState#type_state{effect_params = EffectParams}.

%% Report §3.10: the declared types with a parameter that no field holds,
%% each with whether each of its arguments is held.
-spec set_held_params(#{qualified_name() => [boolean()]}, type_state()) -> type_state().
set_held_params(HeldParams, TypeState) ->
    TypeState#type_state{held_params = HeldParams}.

%% Report §11.5: the state a definition's messages print under, InScope the
%% variables its annotations and those around it write, each with its name,
%% whose names a variable of no annotation does not take, though the type
%% printed holds none of them.
-spec with_in_scope([{atom(), type()}], type_state()) -> type_state().
with_in_scope(InScope, TypeState) ->
    TypeState#type_state{in_scope = InScope}.

%% Report §11.5: a type's or an alias's name as a diagnostic prints it
%% (type_name/2).
-spec type_name_text(qualified_name(), type_state()) -> string().
type_name_text(QualifiedName, TypeState) ->
    type_name(QualifiedName, TypeState).

%% Report §11.5: a type name plain where the module or the session
%% declares it, a prelude type that one of theirs hides as `Prelude.x`, and
%% another module's whole, from the root.
type_name([Name], #type_state{shadows = Shadows}) ->
    case lists:member(Name, Shadows) of
        true -> "Prelude." ++ atom_to_list(Name);
        false -> atom_to_list(Name)
    end;
type_name(QualifiedName, #type_state{namespace = Namespace, session_types = SessionTypes,
                                     input_names = InputNames, forms = Forms, code = Code}) ->
    Name = lists:last(QualifiedName),
    IsOwn = lists:droplast(QualifiedName) =:= Namespace
        orelse lists:member(QualifiedName, SessionTypes),
    case {IsOwn, maps:find(lists:droplast(QualifiedName), InputNames)} of
        {true, _} -> atom_to_list(Name);
        %% report §11.2: a session type a later input shadowed prints under
        %% the input that declared it
        {false, {ok, InputName}} -> InputName ++ "." ++ atom_to_list(Name);
        {false, error} when Code, Forms =/= undefined ->
            ern_namespace:text(Forms(lists:droplast(QualifiedName)) ++ [Name]);
        {false, error} -> ern_namespace:text(QualifiedName)
    end.

%% The scheme's own restrictions apply, whatever state it is printed under.
%% Report §11.5: a declaration's type ends in its requirement as declared.
-spec format_scheme(#scheme{}, type_state()) -> string().
format_scheme(#scheme{type = Type, requirement = Requirement} = Scheme, TypeState) ->
    SchemeState = scheme_state(Scheme, TypeState),
    Elided = elided_own_effect(substitute(Type, SchemeState), unmarked(SchemeState), SchemeState),
    EffectOnly = effect_only_variables(Elided, SchemeState),
    {Text, Names} = format_type(Elided, SchemeState,
                                #variable_names{effect_only = EffectOnly,
                                                claimed = claimed(Elided, SchemeState)}),
    lists:flatten([Text | requirement_text(over_variables(Requirement), SchemeState, Names)]).

%% Report §4.9, §11.5: an instance of a declaration's type, the type at a
%% use, ending in its requirement at that use, each member at its type.
-spec format_with_requirement(type(), [{type(), atom()}], type_state()) -> string().
format_with_requirement(Type, Requirement, TypeState) ->
    Elided = elided_own_effect(substitute(Type, TypeState), unmarked(TypeState), TypeState),
    EffectOnly = effect_only_variables(Elided, TypeState),
    {Text, Names} = format_type(Elided, TypeState,
                                #variable_names{effect_only = EffectOnly,
                                                claimed = maps:merge(in_scope(TypeState),
                                                                     claimed(Elided, TypeState))}),
    lists:flatten([Text | requirement_text([{substitute(Instance, TypeState), Member}
                                            || {Instance, Member} <- Requirement],
                                           TypeState, Names)]).

%% Report §4.9, §11.5: ` needs a.compare, b.+`, each member's type, a
%% variable or a type at a use, under the name the type printed it with,
%% without its marks.
requirement_text([], _TypeState, _Names) ->
    [];
requirement_text(Requirement, TypeState, Names) ->
    {Members, _} = lists:mapfoldl(fun({Type, Member}, Acc) ->
                                          member_text(Type, Member, TypeState, Acc)
                                  end, Names, Requirement),
    [" needs ", lists:join(", ", Members)].

%% A scheme's requirement, over its variables' ids, as requirement_text/3
%% takes it, over the variables.
over_variables(Requirement) ->
    [{{tvar, Id}, Member} || {Id, Member} <- Requirement].

member_text(Type, Member, TypeState, Names) ->
    {Text, Names1} = format_type(Type, TypeState, Names),
    {[string:trim(lists:flatten(Text), trailing, "=+"), ".", atom_to_list(Member)], Names1}.

%% The state with a scheme's variables named as its declaration names them.
%% They are the scheme's own, bound by it, so the state's substitution does
%% not reach them: a scheme another module or an earlier input declared
%% numbers its variables in a state of its own, where the same id may be
%% bound here to something else.
scheme_state(#scheme{quantified = Quantified, names = Names},
             #type_state{variables = Variables, substitution = Substitution} = TypeState) ->
    Declare = fun({Id, Restrictions}, Acc) ->
                  Variable = maps:get(Id, Acc, #type_variable{id = Id, level = 0}),
                  Acc#{Id => Variable#type_variable{restrictions = Restrictions,
                                                    name = maps:get(Id, Names, undefined),
                                                    value_position = false,
                                                    unknown = false}}
              end,
    TypeState#type_state{variables = lists:foldl(Declare, Variables, Quantified),
                         substitution = maps:without([Id || {Id, _} <- Quantified], Substitution)}.

%% Report §11.2: a function's signature as `Shift-Tab` shows it inside a
%% call, each parameter under the name its declaration gives it, where it
%% gives one, and the variables named once across the whole: the text
%% before the parameter at the cursor, counted from 0, that parameter, and
%% the text after it, so that whoever paints it can mark the middle part.
%% Params are the declaration's parameters, `_` for a pattern with no `as`,
%% shown by its type alone, or `{written, Text}` for one named so beside its
%% type, as a page writes a pattern (§11.4); or none for a function that has no
%% declaration of its own, a value of a function type.
-spec format_call(#scheme{}, [atom() | {written, string()}] | none, non_neg_integer(),
                  type_state()) ->
          {string(), string(), string()}.
format_call(#scheme{type = Type} = Scheme, Params, MarkedIndex, TypeState) ->
    SchemeState = scheme_state(Scheme, TypeState),
    case elided_own_effect(substitute(Type, SchemeState), unmarked(SchemeState),
                           SchemeState) of
        {tfn, _, Effect, Result} = Elided ->
            {Named, Names1} = named_params(Elided, Params, SchemeState),
            {ResultText, Names2} = format_result(Result, Effect, SchemeState, Names1),
            EffectText = case Effect of
                             none ->
                                 [];
                             _ ->
                                 {EffectShown, _} = format_type(Effect, SchemeState, Names2),
                                 [" receiving ", EffectShown]
                         end,
            %% a declaration's head, whatever its parameters, writes its
            %% result after `:`; a function's type alone keeps its arrow
            %% (§4.5)
            Arrow = case Params of
                        none -> ") -> ";
                        _ -> ") : "
                    end,
            RequirementText = requirement_text(over_variables(Scheme#scheme.requirement),
                                               SchemeState, Names2),
            marked(Named, MarkedIndex, [Arrow, ResultText, EffectText, RequirementText]);
        _ ->
            {format_scheme(Scheme, TypeState), "", ""}
    end.

%% Report §11.5: each parameter of a function's declared type, Scheme's, as
%% format_call/4 shows it, `ms : Int`, under the names Params of its
%% declaration; none where the scheme is no function's.
-spec format_params(#scheme{}, [atom() | {written, string()}], type_state()) ->
          [string()] | none.
format_params(#scheme{type = Type} = Scheme, Params, TypeState) ->
    SchemeState = scheme_state(Scheme, TypeState),
    case elided_own_effect(substitute(Type, SchemeState), unmarked(SchemeState),
                           SchemeState) of
        {tfn, _, _, _} = Elided ->
            {Named, _} = named_params(Elided, Params, SchemeState),
            [lists:flatten(Param) || Param <- Named];
        _ ->
            none
    end.

%% The parameters of the function type Elided, each under its name of
%% Params, and the variables' names they took.
named_params({tfn, ParamTypes, _, _} = Elided, Params, SchemeState) ->
    Names = #variable_names{effect_only = effect_only_variables(Elided, SchemeState),
                            claimed = claimed(Elided, SchemeState)},
    {Shown, Names1} = lists:mapfoldl(fun(ParamType, Acc) ->
                                         format_type(ParamType, SchemeState, Acc)
                                     end, Names, ParamTypes),
    {[parameter(Name, Text)
      || {Name, Text} <- lists:zip(padded(Params, length(ParamTypes)), Shown)],
     Names1}.

%% The signature in three parts around the parameter at the cursor; past
%% the last parameter, the whole is the first part.
marked(Named, MarkedIndex, Tail) when MarkedIndex < length(Named) ->
    {Left, [This | Right]} = lists:split(MarkedIndex, Named),
    {lists:flatten(["(", [[Param, ", "] || Param <- Left]]), lists:flatten(This),
     lists:flatten([[[", ", Param] || Param <- Right], Tail])};
marked(Named, _Marked, Tail) ->
    {lists:flatten(["(", lists:join(", ", Named), Tail]), "", ""}.

parameter('_', Type) -> Type;
parameter({written, Text}, Type) -> [Text, " : ", Type];
parameter(Name, Type) -> [atom_to_list(Name), " : ", Type].

padded(Params, Count) when is_list(Params), length(Params) =:= Count -> Params;
padded(_, Count) -> lists:duplicate(Count, '_').

%% Report §11.5: the annotation's name if the variable has one and it is
%% not in use for another, else a fresh name that is not in use.
format_type({tvar, Id}, TypeState,
            #variable_names{named = Named, effect_only = EffectOnly, taken = Taken,
                            claimed = Claimed} = Names) ->
    case Named of
        #{Id := Name} -> {Name, Names};
        _ ->
            Given = annotated_name(Id, TypeState),
            Keeps = Given =/= undefined andalso not lists:member(Given, Taken)
                andalso maps:get(Given, Claimed, Id) =:= Id,
            {Base, Names1} = case Keeps of
                                 true -> {Given, Names};
                                 false -> fresh_name(Id, Names)
                             end,
            %% report §11.5: a process-only variable is marked where it
            %% occurs in no value position, since one that does is never none
            Restrictions = known_restrictions(Id, TypeState),
            Marks = [$= || lists:member(equality, Restrictions)]
                 ++ [$+ || lists:member(process_only, Restrictions), lists:member(Id, EffectOnly)],
            Name = Base ++ Marks,
            {Name, Names1#variable_names{named = Named#{Id => Name}, taken = [Base | Taken]}}
    end;
format_type({tcon, QualifiedName, []}, TypeState, Names) ->
    {type_name(QualifiedName, TypeState), Names};
format_type({tcon, QualifiedName, Args}, TypeState, Names) ->
    {ArgsText, Names1} = format_list(Args, TypeState, Names),
    {[type_name(QualifiedName, TypeState), "(", ArgsText, ")"], Names1};
format_type({ttuple, Elements}, TypeState, Names) ->
    {ElementsText, Names1} = format_list(Elements, TypeState, Names),
    {["#(", ElementsText, ")"], Names1};
format_type({tfn, Params, Effect, Result}, TypeState, Names) ->
    {ParamsText, Names1} = format_list(Params, TypeState, Names),
    {ResultText, Names2} = format_result(Result, Effect, TypeState, Names1),
    case Effect of
        none -> {["(", ParamsText, ") -> ", ResultText], Names2};
        _ ->
            {EffectText, Names3} = format_type(Effect, TypeState, Names2),
            {["(", ParamsText, ") -> ", ResultText, " receiving ", EffectText], Names3}
    end;
format_type(none, _TypeState, Names) ->
    {"none", Names}.

%% A function type in result position is parenthesized where the outer
%% function receives: the parentheses keep the result's own `receiving`
%% inside them, so that the `receiving` after them is the outer arrow's,
%% `(A) -> ((B) -> C) receiving M`; where the outer receives nothing, `(A)
%% -> (B) -> C receiving M` is the inner's (report §3.4).
format_result({tfn, _, _, _} = Type, OuterEffect, TypeState, Names) when OuterEffect =/= none ->
    {Text, Names1} = format_type(Type, TypeState, Names),
    {["(", Text, ")"], Names1};
format_result(Type, _OuterEffect, TypeState, Names) ->
    format_type(Type, TypeState, Names).

format_list(Types, TypeState, Names) ->
    {Texts, Names1} = lists:mapfoldl(fun(Type, Acc) -> format_type(Type, TypeState, Acc) end,
                                     Names, Types),
    {lists:join(", ", Texts), Names1}.

%% a, b, c, ... or e, e1, ..., skipping names in use and those an
%% annotation's variable keeps.
fresh_name(Id, #variable_names{effect_only = EffectOnly, values = ValueCount,
                               effects = EffectCount, taken = Taken, claimed = Claimed} = Names) ->
    InUse = fun(Name) -> lists:member(Name, Taken) orelse is_map_key(Name, Claimed) end,
    case lists:member(Id, EffectOnly) of
        true ->
            Names1 = Names#variable_names{effects = EffectCount + 1},
            case InUse(effect_variable_name(EffectCount)) of
                true -> fresh_name(Id, Names1);
                false -> {effect_variable_name(EffectCount), Names1}
            end;
        false ->
            Names1 = Names#variable_names{values = ValueCount + 1},
            case InUse(value_variable_name(ValueCount)) of
                true -> fresh_name(Id, Names1);
                false -> {value_variable_name(ValueCount), Names1}
            end
    end.

%% Each name the variables in scope carry, by the variable each resolves
%% to, as claimed/2 gives a name.
in_scope(#type_state{in_scope = InScope} = TypeState) ->
    maps:from_list([{atom_to_list(Name), Id}
                    || {Name, Variable} <- InScope, {tvar, Id} <- [resolve(Variable, TypeState)]]).

%% Each annotation's name the variables of a substituted type carry, by
%% the first of them in the order the type prints.
claimed(Type, TypeState) ->
    claimed(Type, TypeState, #{}).

claimed({tvar, Id}, TypeState, Acc) ->
    case annotated_name(Id, TypeState) of
        undefined -> Acc;
        Name -> maps:merge(#{Name => Id}, Acc)
    end;
claimed({tcon, _, Args}, TypeState, Acc) ->
    lists:foldl(fun(Arg, Acc1) -> claimed(Arg, TypeState, Acc1) end, Acc, Args);
claimed({ttuple, Elements}, TypeState, Acc) ->
    lists:foldl(fun(Element, Acc1) -> claimed(Element, TypeState, Acc1) end, Acc, Elements);
claimed({tfn, Params, Effect, Result}, TypeState, Acc) ->
    lists:foldl(fun(Part, Acc1) -> claimed(Part, TypeState, Acc1) end, Acc,
                Params ++ [Result, Effect]);
claimed(_, _TypeState, Acc) ->
    Acc.

annotated_name(Id, #type_state{variables = Variables}) ->
    case Variables of
        #{Id := #type_variable{name = undefined}} -> undefined;
        #{Id := #type_variable{name = Name}} -> atom_to_list(Name);
        _ -> undefined
    end.

known_restrictions(Id, #type_state{variables = Variables}) ->
    case Variables of
        #{Id := #type_variable{restrictions = Restrictions}} -> Restrictions;
        _ -> []
    end.

%% a, b, c, d, f, ... skipping e, and past z a1, b1, ...: a flat string, so
%% that it is compared with the names already taken.
value_variable_name(Count) ->
    Letters = "abcdfghijklmnopqrstuvwxyz",
    case Count < 25 of
        true -> [lists:nth(Count + 1, Letters)];
        false -> [lists:nth(Count rem 25 + 1, Letters) | integer_to_list(Count div 25)]
    end.

effect_variable_name(0) -> "e";
effect_variable_name(Count) -> "e" ++ integer_to_list(Count).

-spec format_error(term()) -> string().
format_error({arity, ExpectedCount, ActualCount}) ->
    lists:flatten(io_lib:format("a function of ~B argument~s where one of ~B was expected",
                                [ActualCount, plural(ActualCount), ExpectedCount]));
format_error({occurs, _, _}) ->
    "a type that would contain itself".

plural(1) -> "";
plural(_) -> "s".
