%% Report §4.2: a qualified name resolves from the writer's namespace
%% outward. Its first segment is looked up first among the last segments
%% of the module's `use`s, then as a module namespace directly under the
%% writer's own namespace, then under each enclosing namespace in turn, and
%% last at the root; the segments after it descend from the namespace
%% found. A `use`'s target resolves so without the `use`s. A name is
%% written in its shortest resolving form, and one written longer is an
%% error whose help writes the short one (§11.5).
%%
%% The build resolves a module's names here, once it is parsed and before
%% its dependencies are found and it is checked, so that every later stage
%% reads each name whole. A `use` is gone then but for its node, which
%% holds the namespace its target resolved to, by which the checker
%% refuses it (refused_use/4) and the code a diagnostic writes takes its
%% forms (shortest/4). The pass asks the build which namespaces hold a
%% module, IsNamespace, since only the build reads the roots, and asks
%% them of a `use`'s target and the tree under it too; the root holds every
%% first segment no nearer namespace does, and is asked of only for the
%% help of a name unknown where a nearer namespace or a `use` hid one
%% (out_of_reach/6).
%%
%% A type or a constructor the module declares, written qualified by the
%% module's own namespace, is refused here, since no binding hides one
%% (§4.2); one it does not declare is the checker's to refuse as unknown.
%% `Prelude.` and a value of the module's own namespace are left to the
%% checker, whose rules for them read which binding hides a name.
-module(ern_resolve).

-export([resolved/3, resolved/4, uses/1, qualifiers/3, shortest/4, use_form/3, too_long/4,
         out_of_reach/6, refused_use/4, toolchain_named/3, name_span/2]).

-export_type([is_namespace/0, uses/0, resolution/0, named/0, writer/0]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Whether a namespace holds a module, at its path or under its directory:
%% asked of one below the root in the writer's tree, one segment under the
%% writer's own namespace or under a namespace the writer stands in, of a
%% `use`'s target and of one under it.
-type is_namespace() :: fun(([atom(), ...]) -> boolean()).

%% Report §4.2: each `use`'s last segment with the namespace its target
%% resolved to, the first `use`'s where two give one segment.
-type uses() :: #{atom() => [atom(), ...]}.

%% Report §11.1: what a `.erc` records of a name its source writes, a
%% qualifier with the namespace it resolved to, or a `use`'s target,
%% `{use, Target}`, with the namespace it did.
-type resolution() :: {[atom(), ...] | {use, [atom(), ...]}, [atom(), ...]}.

%% Report §4.2: what a `use`'s target names, as the checker finds it in the
%% tree and the interfaces it was given (refused_use/4).
-type named() :: fun(([atom(), ...], ern_diagnostic:position() | ern_diagnostic:span()) ->
                         namespace | type | alias | constructor | none
                         | ern_diagnostic:diagnostic()).

%% Report §4.2, §11.2: whose `use`s a name is read under, which the help of
%% a name a `use` hides names: a module's, an input's at the shell's
%% prompt, or the shell's session's.
-type writer() :: module | input | session.

%% Report §4.2, §11.1: Parsed with each `use` holding the namespace its
%% target resolves to and each qualified name's namespace the one it
%% resolves to from OwnNamespace, its `written` the namespace as the source
%% writes it; what the `.erc` records, each `use`'s target and each
%% qualifier the source writes with the namespace it resolves to, but a
%% qualifier a `use` routes, which its target decides; and the error of
%% each name written longer than its shortest resolving form. A target so
%% written is a `use` §4.2 refuses, and refused_use/4's.
-spec resolved([tuple()], [atom()], is_namespace()) ->
          {[tuple()], [resolution()], [ern_diagnostic:diagnostic()]}.
resolved(Parsed, OwnNamespace, IsNamespace) ->
    resolved(Parsed, OwnNamespace, #{}, IsNamespace).

%% Report §11.2's **Scope**: the same, the names read under Given too, `use`s
%% resolved already, the shell's session's, which Parsed's own replace where
%% they give the same last segment; what the `.erc` records is Parsed's own.
-spec resolved([tuple()], [atom()], uses(), is_namespace()) ->
          {[tuple()], [resolution()], [ern_diagnostic:diagnostic()]}.
resolved(Parsed, OwnNamespace, Given, IsNamespace) ->
    Targets = [Target || #use{target = Target} <- Parsed],
    {Found, Probed} = lists:mapfoldl(fun(Target, Acc) ->
                                         looked_up(Target, OwnNamespace, IsNamespace, Acc)
                                     end, #{}, Targets),
    Targeted = targeted(Parsed, Found),
    Uses = maps:merge(Given, uses(Targeted)),
    {WithShortest, _} = with_shortest(lists:usort(written(Parsed, [])),
                                      {OwnNamespace, Uses, IsNamespace}, Probed),
    Resolved = {OwnNamespace, maps:from_list(WithShortest), declared(Parsed)},
    {Rewritten, Errors} = rewritten(Targeted, Resolved, []),
    {Rewritten,
     [{{use, Target}, Namespace} || {Target, Namespace} <- lists:zip(Targets, Found)]
     ++ [{Qualifier, Namespace} || {[First | _] = Qualifier, {Namespace, _}} <- WithShortest,
                                   not is_map_key(First, Uses)],
     lists:sort(Errors)}.

%% Each `use` of Declarations holding the namespace its target resolved
%% to, the targets resolved in their order.
targeted([#use{} = Use | Rest], [Namespace | Targets]) ->
    [Use#use{namespace = Namespace} | targeted(Rest, Targets)];
targeted([Declaration | Rest], Targets) ->
    [Declaration | targeted(Rest, Targets)];
targeted([], []) ->
    [].

%% Report §4.2: the `use`s among Declarations, once resolved/3 resolved
%% them, each its target's last segment with the namespace the target
%% resolved to, the first of two that give one segment.
-spec uses([tuple()]) -> uses().
uses(Declarations) ->
    maps:from_list(lists:reverse([{lists:last(Namespace), Namespace}
                                  || #use{namespace = [_ | _] = Namespace} <- Declarations])).

%% Report §4.2: the module's own types, aliases and constructors, each by
%% its kind and its name, which the module writes plain; an alias is named
%% where a type is (§3.12).
declared(Declarations) ->
    sets:from_list(lists:append([declared_names(Declaration) || Declaration <- Declarations])).

declared_names(#abstract_declaration{declaration = Declaration}) ->
    declared_names(Declaration);
declared_names(#type_declaration{name = Name, constructors = Constructors}) ->
    [{type, Name}
     | [{constructor, Constructor} || #constructor{name = Constructor} <- Constructors]];
declared_names(#foreign_type_declaration{name = Name}) ->
    [{type, Name}];
declared_names(#alias_declaration{name = Name}) ->
    [{type, Name}];
declared_names(_) ->
    [].

%% Report §11.1, §11.2: each of Recorded, a qualifier or a `use`'s target
%% as a `.erc` records them (resolved/3), with the namespace it resolves to
%% from OwnNamespace in the tree as it now is, by which the shell's reload
%% finds a module `ern build` recompiles though its source is as it was. A
%% qualifier recorded is one no `use` routes, and a target is looked up
%% without the `use`s, so none is read.
-spec qualifiers([[atom(), ...] | {use, [atom(), ...]}], [atom()], is_namespace()) ->
          [resolution()].
qualifiers(Recorded, OwnNamespace, IsNamespace) ->
    {Resolved, _} = lists:mapfoldl(fun(Key, Probed) ->
                                       {Namespace, Probed1} = looked_up(written_of(Key),
                                                                        OwnNamespace, IsNamespace,
                                                                        Probed),
                                       {{Key, Namespace}, Probed1}
                                   end, #{}, Recorded),
    Resolved.

written_of({use, Target}) -> Target;
written_of(Qualifier) -> Qualifier.

%% Report §4.2: the shortest form of a namespace from OwnNamespace under
%% the module's `use`s, Uses, which the code a diagnostic writes takes
%% (§11.5), and which the checker asks of the module's own, a name of which
%% a module writes qualified where a binding hides its plain name; the
%% whole namespace where no form reaches it.
-spec shortest([atom(), ...], [atom()], uses(), is_namespace()) -> [atom(), ...].
shortest(Namespace, OwnNamespace, Uses, IsNamespace) ->
    {Shortest, _} = shortest_form(length(Namespace), Namespace,
                                  {OwnNamespace, Uses, IsNamespace}, #{}),
    Shortest.

%% Report §4.2, §11.5: the shortest form of a `use`'s target in the module
%% OwnNamespace that reaches the module Namespace, a target resolving
%% without the `use`s, which a help writes; none where none does, the whole
%% name's first segment standing nearer than the root, from `Top.App`
%% beside `Top.Shop` for `Shop.Order`.
-spec use_form([atom(), ...], [atom()], is_namespace()) -> [atom(), ...] | none.
use_form(Namespace, OwnNamespace, IsNamespace) ->
    Form = target_form(Namespace, {OwnNamespace, #{}, IsNamespace}),
    case looked_up(Form, OwnNamespace, IsNamespace, #{}) of
        {Namespace, _} -> Form;
        _ -> none
    end.

%%
%% The qualifiers a source writes
%%

%% Every qualifier the source writes: a qualified name's namespace, and the
%% namespace a fill names after `..`, of which the name is the last
%% segment (report §5.6). `Prelude.` reaches the prelude's names and is the
%% checker's (§4.2).
written(#e_constructor{written = Written, base = Base, args = Args}, Acc) ->
    written(Args, written_base(Base, qualifier(Written, Acc)));
written(#e_var{written = Written}, Acc) ->
    qualifier(Written, Acc);
written(#p_constructor{written = Written, args = Args}, Acc) ->
    written(Args, qualifier(Written, Acc));
written(#t_named{written = Written, args = Args}, Acc) ->
    written(Args, qualifier(Written, Acc));
written(Node, Acc) when is_tuple(Node), is_atom(element(1, Node)) ->
    written(tl(tuple_to_list(Node)), Acc);
written(Nodes, Acc) when is_list(Nodes) ->
    lists:foldl(fun written/2, Acc, Nodes);
written(_, Acc) ->
    Acc.

%% Report §5.6: the name after `..` is a namespace where it is a qualified
%% name of type names alone, which the parser reads as a constructor, and
%% an expression otherwise.
written_base(#e_constructor{written = Written, name = Name, args = none, base = undefined},
             Acc) ->
    qualifier(Written ++ [Name], Acc);
written_base(Base, Acc) ->
    written(Base, Acc).

qualifier(['Prelude' | _], Acc) -> Acc;
qualifier([_ | _] = Written, Acc) -> [Written | Acc];
qualifier([], Acc) -> Acc.

%%
%% Resolution
%%

%% Each qualifier of Written with the namespace it resolves to and its
%% shortest form from the writer's Place, its namespace, its `use`s and
%% IsNamespace (qualifier_resolved/3), Probed shared among them and given
%% back.
with_shortest(Written, Place, Probed) ->
    lists:mapfoldl(fun(Qualifier, Acc) -> qualifier_resolved(Qualifier, Place, Acc) end,
                   Probed, Written).

%% A written qualifier with the namespace it resolves to, through the `use`
%% its first segment names or else outward, and its shortest form where
%% that is to be held to (held/3): none for the module's own namespace,
%% which the checker holds (§4.2), and for a namespace that holds no
%% module, which names nothing, as the checker says. Probed holds each
%% namespace IsNamespace was asked of in the module's pass, asked once.
qualifier_resolved([First | Rest] = Written, {OwnNamespace, Uses, IsNamespace} = Place,
                   Probed) ->
    {Namespace, Probed1} = case Uses of
                               #{First := Target} -> {Target ++ Rest, Probed};
                               #{} -> looked_up(Written, OwnNamespace, IsNamespace, Probed)
                           end,
    {Held, Probed2} = held(Namespace, Place, Probed1),
    case Held of
        true ->
            {Shortest, Probed3} = shortest_form(length(Namespace), Namespace, Place, Probed2),
            {{Written, {Namespace, Shortest}}, Probed3};
        false ->
            {{Written, {Namespace, none}}, Probed2}
    end.

%% The namespace Written resolves to outward from OwnNamespace, no `use`
%% read.
looked_up([First | _] = Written, OwnNamespace, IsNamespace, Probed) ->
    {Above, Probed1} = climbed(First, OwnNamespace, IsNamespace, Probed),
    {Above ++ Written, Probed1}.

%% The namespace a first segment stands under: the nearest of OwnNamespace
%% and the namespaces it stands in under which the segment is a namespace
%% that holds a module, and the root, [], where none is.
climbed(Segment, OwnNamespace, IsNamespace, Probed) ->
    climbed_from(lists:reverse(OwnNamespace), Segment, IsNamespace, Probed).

climbed_from([], _Segment, _IsNamespace, Probed) ->
    {[], Probed};
climbed_from([_ | Outer] = Reversed, Segment, IsNamespace, Probed) ->
    Above = lists:reverse(Reversed),
    case probed(Above ++ [Segment], IsNamespace, Probed) of
        {true, Probed1} -> {Above, Probed1};
        {false, Probed1} -> climbed_from(Outer, Segment, IsNamespace, Probed1)
    end.

%% Whether a resolved namespace is one to hold to its shortest form: not the
%% module's own; a `use`'s target, which names a namespace or is refused
%% alone (refused_use/4); and below the root in the writer's tree or under
%% a `use`'s target, holding a module. One at the root of another tree,
%% under no target, has no shorter form.
held(OwnNamespace, {OwnNamespace, _Uses, _IsNamespace}, Probed) ->
    {false, Probed};
held(Namespace, {OwnNamespace, Uses, IsNamespace}, Probed) ->
    Targets = maps:values(Uses),
    case lists:member(Namespace, Targets) of
        true ->
            {true, Probed};
        false ->
            case is_in_tree(Namespace, OwnNamespace)
                 orelse lists:any(fun(Target) -> lists:prefix(Target, Namespace) end, Targets) of
                true -> probed(Namespace, IsNamespace, Probed);
                false -> {false, Probed}
            end
    end.

is_in_tree([First, _ | _], [First | _]) -> true;
is_in_tree(_Namespace, _OwnNamespace) -> false.

%% From the last segment back: the fewest last segments of Namespace whose
%% first, looked up from the writer's Place, names the segments before it
%% with it, through the `use` it is the last segment of or else outward,
%% where OwnNamespace stands in them; the whole name where none does, a
%% name a `use` hides among them (§4.2).
shortest_form(1, Namespace, _Place, Probed) ->
    {Namespace, Probed};
shortest_form(Index, Namespace, {OwnNamespace, Uses, IsNamespace} = Place, Probed) ->
    Above = lists:sublist(Namespace, Index - 1),
    Segment = lists:nth(Index, Namespace),
    {Reaches, Probed1} =
        case {Uses, lists:prefix(Above, OwnNamespace)} of
            {#{Segment := Target}, _} ->
                {Target =:= Above ++ [Segment], Probed};
            {#{}, true} ->
                {Found, Probed2} = climbed(Segment, OwnNamespace, IsNamespace, Probed),
                {Found =:= Above, Probed2};
            {#{}, false} ->
                {false, Probed}
        end,
    case Reaches of
        true -> {lists:nthtail(Index - 1, Namespace), Probed1};
        false -> shortest_form(Index - 1, Namespace, Place, Probed1)
    end.

probed(Namespace, IsNamespace, Probed) ->
    case Probed of
        #{Namespace := Holds} ->
            {Holds, Probed};
        _ ->
            Holds = IsNamespace(Namespace),
            {Holds, Probed#{Namespace => Holds}}
    end.

%%
%% The rewrite
%%

%% Each qualified node with its namespace the one its qualifier resolves to,
%% and an error, gathered in Acc, for each written longer than its shortest
%% form.
rewritten(#e_var{written = [_ | _] = Written, name = Name, span = Span} = Var, Resolved, Acc) ->
    {Namespace, Acc1} = named(value, Span, Written, [Name], Resolved, Acc),
    {Var#e_var{namespace = Namespace}, Acc1};
rewritten(#e_constructor{written = Written, name = Name, span = Span, base = Base,
                         args = Args} = Constructor, Resolved, Acc) ->
    {Base1, Acc1} = rewritten_base(Base, Resolved, Acc),
    {Args1, Acc2} = rewritten(Args, Resolved, Acc1),
    {Namespace, Acc3} = named(constructor, Span, Written, [Name], Resolved, Acc2),
    {Constructor#e_constructor{namespace = Namespace, base = Base1, args = Args1}, Acc3};
rewritten(#p_constructor{written = Written, name = Name, span = Span, args = Args} = Pattern,
          Resolved, Acc) ->
    {Args1, Acc1} = rewritten(Args, Resolved, Acc),
    {Namespace, Acc2} = named(constructor, Span, Written, [Name], Resolved, Acc1),
    {Pattern#p_constructor{namespace = Namespace, args = Args1}, Acc2};
rewritten(#t_named{written = Written, name = Name, span = Span, args = Args} = Type, Resolved,
          Acc) ->
    {Args1, Acc1} = rewritten(Args, Resolved, Acc),
    {Namespace, Acc2} = named(type, Span, Written, [Name], Resolved, Acc1),
    {Type#t_named{namespace = Namespace, args = Args1}, Acc2};
rewritten(Node, Resolved, Acc) when is_tuple(Node), is_atom(element(1, Node)) ->
    [Tag | Children] = tuple_to_list(Node),
    {Children1, Acc1} = rewritten(Children, Resolved, Acc),
    {list_to_tuple([Tag | Children1]), Acc1};
rewritten(Nodes, Resolved, Acc) when is_list(Nodes) ->
    lists:mapfoldl(fun(Child, Errors) -> rewritten(Child, Resolved, Errors) end, Acc, Nodes);
rewritten(Other, _Resolved, Acc) ->
    {Other, Acc}.

%% Report §5.6: a fill's namespace resolved whole, as one qualifier whose
%% last segment is the name; any other base is an expression.
rewritten_base(#e_constructor{written = Written, name = Name, span = Span, args = none,
                              base = undefined} = Fill, Resolved, Acc) ->
    case named(fill, Span, Written ++ [Name], [], Resolved, Acc) of
        {['Prelude' | _], Acc1} -> {Fill, Acc1};
        {Namespace, Acc1} -> {Fill#e_constructor{namespace = lists:droplast(Namespace)}, Acc1}
    end;
rewritten_base(Base, Resolved, Acc) ->
    rewritten(Base, Resolved, Acc).

%% The namespace Written resolves to, beside an error where Written is
%% longer than its shortest form, Name the segment after it that the
%% source writes, none for a fill's namespace. Kind is what the name names:
%% a value, a type or a constructor, or a fill's namespace. A type or a
%% constructor of the module's own namespace that the module does not
%% declare is left to the checker, which refuses it as unknown (§11.5).
%% Report §4.2, §5.6: a fill's namespace that is a type of the module's
%% own, written qualified, is refused as the type so written is, where no
%% module of the type's name stands; one that stands is held to the
%% namespace's shortest form.
named(_Kind, _Span, [], _Name, _Resolved, Acc) ->
    {[], Acc};
named(_Kind, _Span, ['Prelude' | _] = Written, _Name, _Resolved, Acc) ->
    {Written, Acc};
named(fill, Span, [_, _ | _] = Written, [], {OwnNamespace, Qualifiers, Declared}, Acc) ->
    Plain = lists:last(Written),
    {Namespace, Shortest} = Found = maps:get(Written, Qualifiers),
    case Shortest =:= none andalso lists:droplast(Namespace) =:= OwnNamespace
         andalso sets:is_element({type, Plain}, Declared) of
        true ->
            {Namespace,
             [written_plain(Span, lists:droplast(Written), OwnNamespace, [Plain]) | Acc]};
        false ->
            held_to_shortest(Span, Written, [], Found, Acc)
    end;
named(Kind, Span, Written, [Plain] = Name, {OwnNamespace, Qualifiers, Declared}, Acc)
  when Kind =:= type; Kind =:= constructor ->
    case maps:get(Written, Qualifiers) of
        {OwnNamespace, _} ->
            case sets:is_element({Kind, Plain}, Declared) of
                true -> {OwnNamespace, [written_plain(Span, Written, OwnNamespace, Name) | Acc]};
                false -> {OwnNamespace, Acc}
            end;
        Found -> held_to_shortest(Span, Written, Name, Found, Acc)
    end;
named(_Kind, Span, Written, Name, {_OwnNamespace, Qualifiers, _Declared}, Acc) ->
    held_to_shortest(Span, Written, Name, maps:get(Written, Qualifiers), Acc).

%% The namespace Written resolves to, held to its shortest form where it
%% has one (held/3): an error beside it where Written is longer.
held_to_shortest(Span, Written, Name, {Namespace, [_ | _] = Shortest}, Acc)
  when length(Shortest) < length(Written) ->
    {Namespace, [too_long(Span, Written ++ Name, Namespace ++ Name, Shortest ++ Name) | Acc]};
held_to_shortest(_Span, _Written, _Name, {Namespace, _}, Acc) ->
    {Namespace, Acc}.

%% Report §4.2: a module's own type or constructor, which no binding can
%% hide, is written by its plain name, a case of the shortest resolving
%% form; the message names it whole.
written_plain(Span, Written, OwnNamespace, Plain) ->
    PlainText = ern_namespace:text(Plain),
    #diagnostic{span = name_span(Span, Written ++ Plain), code = 'overqualified-name',
                message = ern_namespace:text(OwnNamespace ++ Plain) ++ " is the module's own "
                          ++ PlainText ++ ", which no binding hides",
                help = "write `" ++ PlainText ++ "`"}.

%% Report §11.5: a name written longer than its shortest resolving form,
%% reported at the name as written, Written, which the message names whole,
%% with a help line that writes the short one.
-spec too_long(ern_diagnostic:position() | ern_diagnostic:span(), [atom()], [atom()],
               [atom()]) -> ern_diagnostic:diagnostic().
too_long(Span, Written, Whole, Short) ->
    #diagnostic{span = name_span(Span, Written), code = 'overqualified-name',
                message = ern_namespace:text(Whole)
                          ++ " is written longer than its shortest resolving form",
                help = "write `" ++ ern_namespace:text(Short) ++ "`"}.

%% Report §4.2, §11.5: Diagnostic, a qualified name unknown in the namespace
%% it resolved to, with a help naming what hides the one it may have meant.
%% Under a `use`'s target, where the lookup outward from OwnNamespace would
%% find a namespace by the `use`'s last segment, IsNamespace asked nearer
%% than the root and AtRoot at it, the help names the two (use_hidden/5);
%% a target that names nothing has no unknown qualified name. Else, where
%% the first segment of the qualifier, or of the target, was found nearer
%% than the root and AtRoot says a module of that segment stands there,
%% out of reach from OwnNamespace, it names the module that hides it.
%% Resolved is what the `.erc` records (resolved/3); a name whose first
%% segment was found at the root asks nothing more.
%%
%% Report §11.2: the `use`s are Writer's, a module's, an input's, or the
%% shell's session's, whose help of a name its `use` hides names `:forget`.
-spec out_of_reach(ern_diagnostic:diagnostic(), [atom()], [resolution()], is_namespace(),
                   fun((atom()) -> boolean()), writer()) -> ern_diagnostic:diagnostic().
out_of_reach(#diagnostic{unknown_namespace = [_ | _] = Namespace, help = undefined,
                         unknown_qualified_name = QualifiedName} = Diagnostic,
             OwnNamespace, Resolved, IsNamespace, AtRoot, Writer) ->
    Uses = maps:from_list(lists:reverse([{lists:last(Target), Target}
                                         || {{use, _}, Target} <- Resolved])),
    %% the target the name was written through, the longest of those
    %% before it
    case lists:sort([{length(Target), Target}
                     || QualifiedName =/= undefined, Target <- maps:values(Uses),
                        lists:prefix(Target, Namespace)]) of
        [_ | _] = Targets ->
            {_, Target} = lists:last(Targets),
            use_hidden(Diagnostic, Target, {OwnNamespace, Uses, IsNamespace}, AtRoot, Writer);
        [] ->
            %% the shortest qualifier of the namespace, since a longer is
            %% an error of its own
            case lists:sort([{length(Written), Written}
                             || {Key, Found} <- Resolved, Found =:= Namespace,
                                Written <- [written_of(Key)]]) of
                [{Length, [First | _]} | _] when Length < length(Namespace) ->
                    Hiding = lists:sublist(Namespace, length(Namespace) - Length + 1),
                    case AtRoot(First) of
                        true ->
                            Segment = atom_to_list(First),
                            Diagnostic#diagnostic{help = Segment ++ " here is "
                                                         ++ ern_namespace:text(Hiding)
                                                         ++ ", which hides the root's " ++ Segment
                                                         ++ " from "
                                                         ++ ern_namespace:text(OwnNamespace)
                                                         ++ "; give it another name to reach"
                                                         " the root's"};
                        false ->
                            Diagnostic
                    end;
                _ ->
                    Diagnostic
            end
    end;
out_of_reach(Diagnostic, _OwnNamespace, _Resolved, _IsNamespace, _AtRoot, _Writer) ->
    Diagnostic.

%% Report §4.2, §11.5: Diagnostic, a qualified name unknown under Target, a
%% `use`'s, with the help that names the namespace the `use` hides, which
%% the lookup outward from the writer's Place finds by the target's last
%% segment, begun by the nearest name's in place of its first clause where
%% Target exports a name near the one written: nearer than the root, with
%% the name that reaches it, written after `..` for a fill's namespace,
%% whose qualified name is the namespace whole, and at the root, where
%% AtRoot finds a module, out of reach.
%% Report §11.2: a `use` of the shell's session or of an input, Writer,
%% whose namespace stands directly under the root, hides a module at the
%% root alone, which `:forget` of the session's `use`'s last segment
%% reaches again, and the input without its `use`.
use_hidden(#diagnostic{unknown_namespace = Namespace, unknown_qualified_name = QualifiedName,
                       near_name_help = NearName} = Diagnostic, Target,
           {OwnNamespace, _Uses, IsNamespace} = Place, AtRoot, Writer) ->
    Segment = lists:last(Target),
    Whose = case Writer of
                module -> "this module's";
                input -> "this input's";
                session -> "the session's"
            end,
    Head = case NearName of
               undefined ->
                   atom_to_list(Segment) ++ " here is " ++ ern_namespace:text(Target)
                       ++ ", which " ++ Whose ++ " `use` names; ";
               _ ->
                   NearName ++ "; "
           end,
    case climbed(Segment, OwnNamespace, IsNamespace, #{}) of
        {[_ | _] = Above, _} ->
            Hidden = Above ++ [Segment],
            {Form, _} = shortest_form(length(Hidden), Hidden, Place, #{}),
            Reaching = ern_namespace:text(Form ++ lists:nthtail(length(Target), QualifiedName)),
            Written = case QualifiedName of
                          Namespace -> ".." ++ Reaching;
                          _ -> Reaching
                      end,
            Diagnostic#diagnostic{help = Head ++ "write `" ++ Written ++ "` to reach "
                                         ++ ern_namespace:text(Hidden)};
        {[], _} ->
            Reach = case Writer of
                        session -> ":forget " ++ atom_to_list(Segment) ++ " reaches the root's ";
                        _ -> "drop the `use` to reach the root's "
                    end,
            case AtRoot(Segment) of
                true -> Diagnostic#diagnostic{help = Head ++ Reach ++ atom_to_list(Segment)};
                false -> Diagnostic
            end
    end.

%%
%% The `use`s a module writes
%%

%% Report §4.2, §11.5: the refusal of the first of Declarations' `use`s, in
%% source order, that §4.2 refuses, at its target, or none: a target that
%% names no namespace, as Named finds what it names, refused as a first
%% segment found nowhere is, by its whole name, or as the type, the alias or
%% the constructor it names, which no `use` names, or as a private name
%% where Named answers so; a target whose shortest resolving form is one
%% segment, which shortens nothing, however it is written, and where
%% another `use` gives its last segment the second of the two; one written
%% longer than that form, refused as any name so written is (too_long/4);
%% and a `use` of the last segment an earlier one gives, the earlier
%% labeled.
%%
%% Each help writes code in its shortest resolving form from OwnNamespace
%% under the module's `use`s and SessionUses, an input's session's at the
%% prompt, a target looked up without the `use`s. The `use`s are grouped
%% by their last segments once, so that each is checked in time that does
%% not grow with their count.
-spec refused_use([tuple()], {[atom()], uses()}, is_namespace(), named()) ->
          none | ern_diagnostic:diagnostic().
refused_use(Declarations, {OwnNamespace, SessionUses}, IsNamespace, Named) ->
    UseNodes = [Use || #use{} = Use <- Declarations],
    BySegment = maps:groups_from_list(fun(#use{namespace = Namespace}) -> lists:last(Namespace)
                                      end, UseNodes),
    first_refused(UseNodes, {OwnNamespace, maps:merge(SessionUses, uses(UseNodes)), IsNamespace},
                  {BySegment, declared(Declarations)}, Named).

first_refused([], _Place, _Module, _Named) ->
    none;
first_refused([#use{target_span = Span, namespace = ['Ernest' | _] = Namespace} | _],
              {OwnNamespace, _Uses, _IsNamespace}, _Module, _Named)
  when OwnNamespace =:= []; hd(OwnNamespace) =/= 'Ernest' ->
    toolchain_named(Span, "module", Namespace);
first_refused([#use{target = Written, target_span = Span, namespace = Namespace} = Use | Rest],
              Place, {BySegment, Declared} = Module, Named) ->
    Short = target_form(Namespace, Place),
    Giving = maps:get(lists:last(Namespace), BySegment),
    case Named(Namespace, Span) of
        namespace when length(Short) =:= 1 ->
            case {Giving, Giving -- [Use]} of
                {[Use | _], [Later | _]} -> given_twice(Use, Later, Place);
                {[First | _], [_ | _]} -> given_twice(First, Use, Place);
                _ -> shortens_nothing(Span, Namespace, Short)
            end;
        namespace when length(Short) < length(Written) ->
            too_long(Span, Written, Namespace, Short);
        namespace ->
            case Giving of
                [Use | _] -> first_refused(Rest, Place, Module, Named);
                [First | _] -> given_twice(First, Use, Place)
            end;
        none ->
            #diagnostic{span = Span, code = 'unknown-module',
                        message = "no module " ++ ern_namespace:text(Namespace)
                                  ++ " under the source root or on the load path",
                        help = through_use(Written, Namespace, Place,
                                           fun(Whole) -> Named(Whole, Span) =:= namespace end),
                        unknown_namespace = Namespace};
        #diagnostic{} = Refused ->
            Refused;
        Kind ->
            names_declaration(Span, Namespace, Kind, Place, Declared)
    end.

%% Report §11.5: a `use` whose target shortens nothing, with the help that
%% writes the target's one segment.
shortens_nothing(Span, Namespace, Short) ->
    #diagnostic{span = Span, code = 'use-shortens-nothing',
                message = "a `use` of " ++ ern_namespace:text(Namespace) ++ " shortens nothing",
                help = "`" ++ ern_namespace:text(Short) ++ "` names it already"}.

%% Report §11.5: the help of a target that names no namespace, Written,
%% whose first segment is another `use`'s last, which writes the target
%% whole, that `use`'s target in its first segment's place, in its
%% shortest resolving form without the `use`s, where so written it names a
%% namespace, as IsNamed answers; none for any other, so that the help
%% writes no `use` that is refused itself.
through_use([First, _ | _] = Written, Namespace, {_OwnNamespace, Uses, _IsNamespace} = Place,
            IsNamed) ->
    case Uses of
        #{First := Target} when Target =/= Namespace ->
            Whole = Target ++ tl(Written),
            case IsNamed(Whole) of
                true -> "write `use " ++ ern_namespace:text(target_form(Whole, Place)) ++ "`";
                false -> undefined
            end;
        _ ->
            undefined
    end;
through_use(_Written, _Namespace, _Place, _IsNamed) ->
    undefined.

%% Report §4.2: a name under `Ernest`, the toolchain's own, which no
%% program names, refused before it is looked for, What it would name and
%% its whole name in the message, which says why: a `use`'s target among
%% them, which names no module of a program's.
-spec toolchain_named(ern_diagnostic:position() | ern_diagnostic:span(), string(),
                      [atom(), ...]) -> ern_diagnostic:diagnostic().
toolchain_named(Span, What, QualifiedName) ->
    #diagnostic{span = ern_diagnostic:span(Span), code = 'toolchain-namespace',
                message = "unknown " ++ What ++ " " ++ ern_namespace:text(QualifiedName)
                          ++ ": a name under Ernest is the toolchain's own, and no program's"}.

%% Report §4.2: the shortest resolving form of a `use`'s target, Namespace,
%% looked up without the `use`s.
target_form(Namespace, {OwnNamespace, _Uses, IsNamespace}) ->
    {Form, _} = shortest_form(length(Namespace), Namespace, {OwnNamespace, #{}, IsNamespace},
                              #{}),
    Form.

%% Report §11.5: a target that names a type, an alias or a constructor, by
%% its whole name, the module's own by its plain name, with the help that
%% writes the name that names it where the `use` stands
%% (declaration_help/4).
names_declaration(Span, Namespace, Kind, {OwnNamespace, Uses, IsNamespace}, Declared) ->
    Declaring = lists:droplast(Namespace),
    Name = lists:last(Namespace),
    %% the `use`s but the one refused, which gives the name it names
    Others = case Uses of
                 #{Name := Namespace} -> maps:remove(Name, Uses);
                 _ -> Uses
             end,
    Named = case Declaring of
                OwnNamespace -> [Name];
                _ -> Namespace
            end,
    Article = case Kind of
                  alias -> "an ";
                  _ -> "a "
              end,
    #diagnostic{span = Span, code = 'use-of-declaration',
                message = ern_namespace:text(Named) ++ " is " ++ Article ++ atom_to_list(Kind)
                          ++ ", which no `use` names",
                help = declaration_help(Declaring, Name, {OwnNamespace, Others, IsNamespace},
                                        Declared)}.

%% Report §11.5: the help that writes the name that names Name of the
%% namespace Declaring where a `use` stands, in its shortest resolving form
%% under the writer's other `use`s: the module's own and the prelude's
%% plain, `Prelude.` before the prelude's where the module declares the
%% name; `Box.Key` where a `use` gives it; the `use` of Declaring and the
%% name it then gives, where that `use` shortens something; and the name
%% without a `use` where it would not. Where another `use` hides the
%% name's first segment, there is none.
declaration_help(OwnNamespace, Name, {OwnNamespace, _Uses, _IsNamespace}, _Declared) ->
    "`" ++ atom_to_list(Name) ++ "` names it without a `use`";
declaration_help([], Name, _Place, _Declared) ->
    "`" ++ atom_to_list(Name) ++ "` names it without a `use`";
declaration_help(['Prelude'], Name, _Place, Declared) ->
    Plain = case sets:is_element({type, Name}, Declared)
                 orelse sets:is_element({constructor, Name}, Declared) of
                true -> ['Prelude', Name];
                false -> [Name]
            end,
    "`" ++ ern_namespace:text(Plain) ++ "` names it without a `use`";
declaration_help(Declaring, Name, {OwnNamespace, Uses, IsNamespace} = Place, _Declared) ->
    [First | _] = Form = shortest(Declaring, OwnNamespace, Uses, IsNamespace),
    Through = lists:sublist(Declaring, length(Declaring) - length(Form) + 1),
    case {Uses, target_form(Declaring, Place)} of
        {#{First := Through}, _} ->
            "`" ++ ern_namespace:text(Form ++ [Name]) ++ "` names it";
        {#{First := _}, _} ->
            undefined;
        {_, [_, _ | _] = UseForm} ->
            case is_map_key(lists:last(UseForm), Uses) of
                true ->
                    undefined;
                false ->
                    "write `use " ++ ern_namespace:text(UseForm) ++ "`, and `"
                        ++ ern_namespace:text([lists:last(UseForm), Name]) ++ "` then names it"
            end;
        {_, [_]} ->
            "`" ++ ern_namespace:text(Form ++ [Name]) ++ "` names it without a `use`"
    end.

%% Report §4.2, §11.5: a second `use` of one last segment, reported at
%% Second's target, First's labeled; one target twice has no help, and two
%% have the one that tells them apart (told_apart/3).
given_twice(#use{target_span = FirstSpan, namespace = First},
            #use{target_span = Span, namespace = Second}, Place) ->
    Labels = [{ern_diagnostic:span(FirstSpan), "first written here"}],
    case First =:= Second of
        true ->
            #diagnostic{span = Span, code = 'duplicate-use',
                        message = ern_namespace:text(Second) ++ " has two `use`s",
                        labels = Labels};
        false ->
            #diagnostic{span = Span, code = 'duplicate-use',
                        message = "the `use`s of " ++ ern_namespace:text(First) ++ " and "
                                  ++ ern_namespace:text(Second) ++ " both give the name "
                                  ++ atom_to_list(lists:last(Second)),
                        labels = Labels, help = told_apart(First, Second, Place)}
    end.

%% Report §11.5: the help that names each of two targets of one last
%% segment by the fewest of its last segments, two or more, that tell it
%% from the other, and by its whole name, in its shortest resolving form,
%% where fewer do not, with each `use` those names need: the `use` of the
%% namespace a name's first segment then names, where that `use` would
%% shorten something. The module's other `use`s stand.
told_apart(First, Second, {OwnNamespace, Uses, IsNamespace}) ->
    Count = common_suffix(lists:reverse(First), lists:reverse(Second)) + 1,
    Others = maps:remove(lists:last(First), Uses),
    Told = [told_by(Target, Count, {OwnNamespace, Others, IsNamespace})
            || Target <- [First, Second]],
    [FirstName, SecondName] = [ern_namespace:text(Name) || {_, Name} <- Told],
    Names = "name them `" ++ FirstName ++ "` and `" ++ SecondName ++ "`",
    case [Form || {Form, _} <- Told, Form =/= none] of
        [] ->
            Names;
        Forms ->
            lists:flatten(["write ", lists:join(" and ", ["`use " ++ ern_namespace:text(Form) ++ "`"
                                                          || Form <- Forms]),
                           ", and ", Names])
    end.

common_suffix([Segment | First], [Segment | Second]) -> 1 + common_suffix(First, Second);
common_suffix(_First, _Second) -> 0.

%% A target named by its last Count segments, with the form of the `use`
%% that name needs, or none: by its whole name, in its shortest resolving
%% form from the writer's Place, where it has no more segments.
told_by(Target, Count, {OwnNamespace, Uses, IsNamespace}) when Count >= length(Target) ->
    {none, shortest(Target, OwnNamespace, Uses, IsNamespace)};
told_by(Target, Count, Place) ->
    Name = lists:nthtail(length(Target) - Count, Target),
    case target_form(lists:sublist(Target, length(Target) - Count + 1), Place) of
        [_] -> {none, Name};
        Form -> {Form, Name}
    end.

%% The span of a name as the source writes it, Written, from where its
%% node begins (report §11.5).
-spec name_span(ern_diagnostic:position() | ern_diagnostic:span(), [atom()]) ->
          ern_diagnostic:span().
name_span(Span, Written) ->
    {Line, Column, _} = ern_diagnostic:span(Span),
    {Line, Column, {Line, Column + length(ern_namespace:text(Written))}}.
