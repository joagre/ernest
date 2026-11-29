%% Report §12.7, The exchange, §11.1, §11.2: the unit the definitions of one
%% exchange make on the node they arrive at, made by the build's back end
%% from the same forms as a build's (ern_emitter:unit/1), compiled by the
%% host and loaded whole before any of it runs.
%%
%% A node has no checker's environment of the sender's, so what the forms
%% reference outside the unit is linked through the code table (ern_code):
%% a definition of another unit by its hash, to a unit that exports its
%% function (§11.1), a type to the forms the unit that holds it keeps; a
%% binding by its identity, to the unit that holds it, the latest loaded of
%% those with its value, or of all of them where none has, through its
%% getter, or, whose initializer is a ground term, to the value a unit
%% lists, which its read is compiled to (§11.1); and what the standard
%% library and the prelude declare by its name, as the build links it, from
%% the prelude's environment, which holds the library's interfaces
%% (ern_compile:named/2).
%%
%% A foreign declaration of the reach is a function of the unit's own,
%% which calls the host's function the sender's declaration names through
%% §8.4's check at its declared type, as the declaring module does; a
%% foreign function spawned or computed by its name crosses so too, with
%% no definition; and so is each foreign function the definitions call
%% beyond the spawned function's reach, from the declaration its code
%% frame carries.
%%
%% What the definitions name that the node lacks, a binding it holds in no
%% unit or a foreign function whose module or function is not here, is
%% linked to a function of the unit's own that faults naming it,
%% `'$lacked_K'`, which no process reaches, since a spawn whose reach names
%% it is answered `NotLoaded` before it starts; and so is a binding read
%% from a unit that holds it without its value.
%%
%% The unit is named from the node's pool (name/1), `ern$1`, `ern$2` and
%% on, the first the host holds no unit of from the exchange's count, which
%% grows with the units the node holds, for its life (§11.2), an arrival
%% that fails taking no name.
%%
%% The unit names each definition as its code frame does (ern_exchange): a
%% function and a type by the qualified name its form holds, whose atoms
%% the form's decoding made, and a binding, and a function whose code shows
%% another name, by the name the frame gave it, as text, which makes no
%% atom here (Appendix H); so that a fault's trace and a spawn site its
%% body writes show the sender's names and lines, `Counter.worker:23`, a
%% foreign function's frame the line of its declaration, which its reach
%% or its code frame carries.
%%
%% The unit exports every function it holds (§11.1), since a later
%% exchange's definitions call into it by hash. A binding that crosses,
%% alone since a lambda written in it was spawned or as a member of its
%% group, is the unit's for its lambdas' code, their entries, and its value
%% is the node's, which nothing here evaluates (ern_emitter), read where
%% the node holds it: the group's other members name it by its identity in
%% place of its position.
%%
%% What the unit records of its definitions is kept in the code table
%% beside its code, so that the node ships them onward as its own (§11.2):
%% every foreign declaration the reach and the code frames carried among
%% it, one it lacked with the host's module and function as text where the
%% node has no atom of them, by which a later spawn whose reach names it is
%% told the module and a code frame shipped onward carries it.
-module(ern_arrival).

-export([received/5, name/1]).

-include_lib("checker/include/ern_canonical.hrl").
-include_lib("emitter/include/ern_unit.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%% What the link gathers as it takes each reference outside the unit
%% (external/4): functions, each reference to a function or a binding
%% with where it is, #linked{}; others, the reach of each definition of
%% another unit referenced by hash; types, the type references; and
%% lacking, what the node lacks beyond the spawned function's reach, each
%% a #lack{}, the last first.
-record(linking, {functions = #{}, others = #{}, types = [], lacking = []}).

%% A reference the unit lacks: the reference, how many values its use
%% takes, its kind, `value` or `function`, as #linked{} holds it, its
%% identity, a binding's hash or `foreign`, and the text its use faults
%% with (lacked/2).
-record(lack, {reference, arity, kind, identity, text}).

%% Report §12.7: the definitions Arrived, each of one code frame, verified,
%% dependencies first, with Declared, the foreign declarations their code
%% frames say they call, each a #foreign_function{} whose name, module and
%% function are text and whose scheme is none, the forms writing it; and
%% the spawned function's reach, the bindings it names, each {Name, Hash},
%% and its foreign declarations, each a #foreign_function{} as the peer gave
%% it, whose module and function the node has and whose bindings their
%% values (ern_peer:reach_lacked/2): made the unit Unit, compiled, loaded
%% and in the code table; or the reason this node could not, in a line,
%% which the spawns that wait are answered with as `Other(text)`. Env is
%% the prelude's environment.
-spec received(atom(), [#definition{}], [#foreign_function{}],
               {[{[binary()], binary()}], [#foreign_function{}]}, ern_typecheck:env()) ->
          ok | limited | {error, binary()}.
received(Unit, Arrived, Declared, Reach, Env) ->
    try
        case made(Unit, Arrived, Declared, Reach, Env) of
            {ok, Made, Recorded} -> compiled(Made, Recorded);
            {error, _} = Error -> Error
        end
    catch
        error:{emitter_defect, _, Message} ->
            reason(["its back end could not compile what arrived: ", Message]);
        Class:Reason ->
            reason(["it failed on what arrived, ",
                    io_lib:format("~p:~P", [Class, Reason, 6])])
    end.

%% Report §12.7, §11.2: the first name of the pool, from Next, the host
%% holds no unit of, and the count the next arrival takes from once this
%% one is loaded. A unit is held for the node's life, so the count only
%% grows; a name the host holds a unit of is passed over, since an
%% exchange started again in one host counts from one, as each run of the
%% tests starts one.
-spec name(pos_integer()) -> {atom(), pos_integer()}.
name(Next) ->
    Unit = list_to_atom("ern$" ++ integer_to_list(Next)),
    case erlang:module_loaded(Unit) of
        false -> {Unit, Next + 1};
        true -> name(Next + 1)
    end.

reason(Text) ->
    {error, ern_show:controls(unicode:characters_to_binary(
                                ["this node could not take the code it received: " | Text]),
                              line)}.

%% The unit compiled by the host, loaded by the host's atomic load, one
%% batch, off the code path and without `-on_load`, and in the code table
%% with what it records; and the node says where its loads near a limit of
%% the host's (§11.2). Report §7.4, §12.5, Appendix E.27: the host's
%% compiler runs in a process of its own, which a full table of processes
%% keeps from being made, and the arrival is then `limited`, as a spawn
%% the node cannot start is.
compiled(#unit{name = Unit} = Made, Recorded) ->
    {Forms, _} = ern_emitter:unit(Made),
    try ern_compile:compiled(Forms, []) of
        {ok, Unit, Beam} ->
            case code:atomic_load([{Unit, atom_to_list(Unit), Beam}]) of
                ok ->
                    ok = ern_code:loaded(Unit, Beam, Recorded),
                    ern_carrier:say_limits();
                {error, [{_, What} | _]} ->
                    reason(["the host did not load it, ", atom_to_list(What)])
            end;
        {error, [{_, [{_, Compiler, Description} | _]} | _]} ->
            reason(["the host's compiler refused it, ", Compiler:format_error(Description)]);
        {error, _} ->
            reason(["the host's compiler refused it"])
    catch
        error:system_limit -> limited
    end.

%%
%% The unit, report §12.7 and §11.1
%%

made(Unit, Arrived, Declared, {Bindings, Foreigns}, Env) ->
    case binding_references([Definition || #definition{kind = binding, group = {_, _}} = Definition
                                               <- Arrived]) of
        {error, _} = Error ->
            Error;
        {ok, ByPosition} ->
            Compiled = [compiled_definition(Definition, ByPosition) || Definition <- Arrived],
            {Called, Lacking, LackedDeclarations} =
                called_foreign(Compiled, Declared, Foreigns),
            ForeignFunctions = [foreign_function(Foreign) || Foreign <- Foreigns] ++ Called,
            case linked(Unit, Compiled, ForeignFunctions, {Bindings, Lacking}, Env) of
                {ok, Link, Others, Lacked} ->
                    {ok, #unit{namespace = [], name = Unit, definitions = Compiled,
                               foreign_functions = ForeignFunctions,
                               exported = [QualifiedName || #definition{kind = function,
                                                                        qualified_name =
                                                                            QualifiedName}
                                                                <- Compiled],
                               reaches = ern_canonical:unit_reaches(Compiled, Others),
                               link = Link, code = true, form_namespace = [],
                               site_namespace = [], lacked = Lacked},
                     #recorded{definitions = Arrived,
                               foreign = ForeignFunctions ++ LackedDeclarations}};
                {error, _} = Error ->
                    Error
            end
    end.

%% Report Appendix H, §8.7, §12.7: each binding that crossed as a member of its
%% group, by its group and its position, as the reference that names it by
%% its identity, its qualified name with its hash, which the node holds
%% with its value, so its atoms are here.
binding_references(Bindings) ->
    try
        {ok, maps:from_list([{{GroupHash, Position},
                              {binding, [binary_to_existing_atom(Segment) || Segment <- Name],
                               Hash}}
                             || #definition{qualified_name = Name, hash = Hash,
                                            group = {GroupHash, Position}} <- Bindings])}
    catch
        error:badarg -> reason(["it names a binding this node does not hold"])
    end.

%% A definition as the back end compiles it, by the name its code frame
%% gave it, the members of its group that are bindings named by their
%% identities.
compiled_definition(#definition{form = Form, sourced = Sourced, group = Group} = Definition,
                    ByPosition) ->
    Definition#definition{form = in_group(Form, Group, ByPosition),
                          sourced = in_group(Sourced, Group, ByPosition)}.

in_group(Term, none, _) ->
    Term;
in_group({in_group, Position} = Reference, {GroupHash, _}, ByPosition)
  when is_integer(Position) ->
    maps:get({GroupHash, Position}, ByPosition, Reference);
in_group(Term, Group, ByPosition) when is_tuple(Term) ->
    list_to_tuple(in_group(tuple_to_list(Term), Group, ByPosition));
in_group([Head | Tail], Group, ByPosition) ->
    [in_group(Head, Group, ByPosition) | in_group(Tail, Group, ByPosition)];
in_group(Term, _, _) ->
    Term.

%% Report §12.7, §8.4, §11.2: each foreign function the definitions that
%% arrived call that the reach does not declare, from the declaration its
%% code frame carries, its scheme the one the forms write: a function of
%% the unit's own, as a declaration of the reach is, where the host's
%% module and function are here; and, where they are not, what this node
%% lacks, as a spawn whose reach named it would be answered (ern_peer), by
%% the reference the forms make, which the link takes to a function that
%% faults naming it, and the declaration as the unit records it, so that
%% the node names its module where a later spawn's reach names it and ships
%% it onward as its own (ern_code:declared/2), the module and the function
%% each an atom of the node's where one is, and text where none is, the
%% node never making an atom of a peer's name.
called_foreign(Compiled, Declared, Foreigns) ->
    Reached = [Name || #foreign_function{qualified_name = Name} <- Foreigns],
    Calls = lists:ukeysort(1, [{ern_namespace:text_segments(QualifiedName), Reference}
                               || {foreign, QualifiedName, _} = Reference
                                      <- ern_compile:references(definition_forms(Compiled))]),
    lists:foldr(fun({Name, {foreign, QualifiedName, Scheme} = Reference},
                    {Called, Lacking, Recorded}) ->
                        #foreign_function{host_module = HostModule,
                                          host_function = HostFunction} = Given =
                            lists:keyfind(Name, #foreign_function.qualified_name, Declared),
                        Declaration = Given#foreign_function{scheme = Scheme},
                        case ern_peer:foreign_lacked(Declaration) of
                            none ->
                                {[Declaration#foreign_function{
                                    qualified_name = QualifiedName,
                                    host_module = binary_to_existing_atom(HostModule),
                                    host_function = binary_to_existing_atom(HostFunction),
                                    export = true}
                                  | Called],
                                 Lacking, Recorded};
                            Lacked ->
                                {Called, Lacking#{Reference => Lacked},
                                 [Declaration#foreign_function{qualified_name = QualifiedName,
                                                               host_module = held(HostModule),
                                                               host_function = held(HostFunction)}
                                  | Recorded]}
                        end
                end, {[], #{}, []},
                [Call || {Name, _} = Call <- Calls, not lists:member(Name, Reached)]).

%% A peer's name as this node holds it: its atom where the node has one,
%% and its text where it has none.
held(Name) ->
    try binary_to_existing_atom(Name)
    catch error:badarg -> Name
    end.

definition_forms(Compiled) ->
    [Form || #definition{form = Form} <- Compiled].

%% Report §12.7, §8.4: a foreign declaration of the reach as a function of
%% the unit's, by its qualified name as the forms that call it write it,
%% where its atoms are here, and else as text, its scheme the declared
%% type the check holds the host's return to, printed in its cause as its
%% module writes it, at the line of its declaration (Appendix E.21). Its
%% module and function are the node's, whose atoms the reach's check made
%% sure of, so the frame makes none.
foreign_function(#foreign_function{qualified_name = Name, host_module = HostModule,
                                   host_function = HostFunction} = Foreign) ->
    QualifiedName = try [binary_to_existing_atom(Segment) || Segment <- Name]
                    catch error:badarg -> Name
                    end,
    Foreign#foreign_function{qualified_name = QualifiedName,
                             host_module = binary_to_existing_atom(HostModule),
                             host_function = binary_to_existing_atom(HostFunction),
                             export = true}.

%%
%% The link, report §12.7 and §11.1
%%

%% Report §12.7, §11.1: where each reference the unit's forms make outside
%% it is, as the code table and the prelude's environment know it; and the
%% reach of each definition of another unit its forms reference by hash,
%% which its own reaches take in. What the forms name that this node
%% lacks, a binding it holds in no unit or a foreign function Lacking
%% holds, is taken to a function of the unit's own that faults naming it,
%% each of the unit's lacked functions {Function, Arity, Text}, which no
%% process reaches, since a spawn whose reach names it is answered
%% `NotLoaded` first. Any other reference that links to nothing is the
%% reason the reach cannot be taken.
linked(Unit, Compiled, ForeignFunctions, Reach, Env) ->
    Hashes = maps:from_keys([Hash || #definition{hash = Hash} <- Compiled], true),
    Foreign = [QualifiedName || #foreign_function{qualified_name = QualifiedName}
                                    <- ForeignFunctions],
    Forms = definition_forms(Compiled)
        ++ [Scheme || #foreign_function{scheme = Scheme} <- ForeignFunctions],
    External = [Reference || Reference <- ern_compile:references(Forms),
                             not own(Reference, Hashes, Foreign)],
    %% report §4.6, §12.7: a binding that arrived is read where the node
    %% holds it, but a constant the node holds nowhere, whose value its form
    %% gives here, read where its definition stands in the unit, which is
    %% known once the types its form names are linked
    Arrived = maps:from_list([{Hash, QualifiedName}
                              || #definition{kind = binding, hash = Hash,
                                             qualified_name = QualifiedName} <- Compiled]),
    {Deferred, Direct} = lists:partition(fun({binding, _, Hash} = Reference) ->
                                                 is_map_key(Hash, Arrived)
                                                     andalso ern_code:valued(Reference) =:= none
                                                     andalso ern_code:grounded(Hash) =:= none;
                                            (_) ->
                                                 false
                                         end, External),
    try
        #linking{functions = Linked, types = TypeReferences} = First =
            lists:foldl(fun(Reference, Acc) -> external(Reference, Acc, Reach, Env) end,
                        #linking{}, Direct),
        Types = types(TypeReferences, #{}, {Hashes, #{}}, Env),
        Constants = ern_emitter:ground_terms(
                      #unit{namespace = [], name = Unit, definitions = Compiled,
                            link = #link{functions = Linked, types = Types},
                            code = true, form_namespace = [], site_namespace = []},
                      [maps:get(Hash, Arrived) || {binding, _, Hash} <- Deferred]),
        #linking{functions = Functions, others = Others, lacking = Lacking} =
            lists:foldl(fun({binding, _, Hash} = Reference, Acc) ->
                            case is_map_key(maps:get(Hash, Arrived), Constants) of
                                true -> Acc;
                                false -> external(Reference, Acc, Reach, Env)
                            end
                        end, First, Deferred),
        {Faulting, Lacked} = lacked(Unit, lists:reverse(Lacking)),
        {ok, #link{functions = maps:merge(Functions, Faulting), types = Types,
                   printing = ern_types:printing(ern_typecheck:type_state(Env))},
         Others, Lacked}
    catch
        throw:{unlinked, Text} -> reason(Text)
    end.

%% Report §12.7: each reference the unit lacks, a #lack{}, linked to a
%% function of the unit's own, `'$lacked_K'`, that faults with its text;
%% and those functions.
lacked(Unit, Lacking) ->
    Named = [{list_to_atom("$lacked_" ++ integer_to_list(Number)), Lack}
             || {Number, Lack} <- lists:enumerate(Lacking)],
    {maps:from_list([{Reference, #linked{unit = Unit, function = Function, arity = Arity,
                                         kind = Kind, identity = Identity}}
                     || {Function, #lack{reference = Reference, arity = Arity, kind = Kind,
                                         identity = Identity}} <- Named]),
     [{Function, Arity, unicode:characters_to_binary(Text)}
      || {Function, #lack{arity = Arity, text = Text}} <- Named]}.

own({hash, Hash}, Hashes, _) -> is_map_key(Hash, Hashes);
own({foreign, QualifiedName, _}, _, Foreign) -> lists:member(QualifiedName, Foreign);
own(_, _, _) -> false.

%% One reference outside the unit linked into the #linking{}: a function
%% or a binding among its functions, a type among its types, a function's
%% reach among its others, and what the node lacks beyond the reach among
%% its lacking.
external({hash, Hash} = Reference,
         #linking{functions = Functions, others = Others, types = Types} = Linking, _Reach,
         _Env) ->
    case ern_code:linkable(Hash) of
        {type, _} ->
            Linking#linking{others = Others#{Hash => {[], []}}, types = [Reference | Types]};
        #held_function{unit = Unit, function = Function, arity = Arity, reach = Reach} ->
            Linking#linking{functions = Functions#{Reference => #linked{unit = Unit,
                                                                         function = Function,
                                                                         arity = Arity,
                                                                         identity = Hash}},
                            others = Others#{Hash => Reach}};
        none ->
            throw({unlinked, ["it references a definition this node does not hold, ",
                              binary:encode_hex(Hash, lowercase)]})
    end;
external({binding, QualifiedName, Hash} = Reference,
         #linking{functions = Functions, lacking = Lacking} = Linking, _Reach, _Env) ->
    case binding_held(Reference) of
        {Unit, Getter, Term} ->
            %% report §11.1: a ground binding's read is its value
            Linking#linking{functions = Functions#{Reference => #linked{unit = Unit,
                                                                         function = Getter,
                                                                         arity = 0,
                                                                         kind = value,
                                                                         identity = Hash,
                                                                         term = Term}}};
        none ->
            Absent = ["the binding ", ern_namespace:text(QualifiedName), " has no value here"],
            Linking#linking{lacking = [#lack{reference = Reference, arity = 0, kind = value,
                                             identity = Hash, text = Absent}
                                       | Lacking]}
    end;
external({named, QualifiedName} = Reference,
         #linking{functions = Functions, types = Types} = Linking, _Reach, Env) ->
    case ern_typecheck:described_type(QualifiedName, Env) of
        undefined ->
            case ern_compile:named(Reference, Env) of
                [Named] ->
                    Linking#linking{functions = Functions#{Reference => Named}};
                [] ->
                    %% report §12.7, Appendix H, §4.2: a name the prelude's
                    %% environment holds as no type and no value is a
                    %% program's foreign type, since a program's other
                    %% declarations are named by hash and its namespaces are
                    %% not the library's, linked as a foreign type, declared
                    %% here or not (types/4)
                    Linking#linking{types = [Reference | Types]}
            end;
        _ ->
            Linking#linking{types = [Reference | Types]}
    end;
external({foreign, QualifiedName, Scheme} = Reference, #linking{lacking = Lacking} = Linking,
         {_, Lacked}, _Env) ->
    case Lacked of
        #{Reference := Text} ->
            Linking#linking{lacking = [#lack{reference = Reference,
                                             arity = ern_canonical:scheme_arity(Scheme),
                                             kind = function, identity = foreign, text = Text}
                                       | Lacking]};
        #{} ->
            throw({unlinked, ["it calls a foreign function its reach did not declare, ",
                              ern_namespace:text(QualifiedName)]})
    end.

%% Report §12.7, §4.6, §11.1: where a binding is held: the unit its read
%% goes through, the latest loaded of those whose initializers gave it a
%% value, or of all that hold it where none has (ern_code:holder/1), and
%% its getter; and a unit that lists it as a constant, whose value is its
%% read wherever its form is, evaluated nowhere, which the getter's term
%% answers; none where the node holds it in no unit.
binding_held({binding, _, Hash} = Reference) ->
    case {ern_code:holder(Reference), ern_code:grounded(Hash)} of
        {{Unit, Getter}, {_, _, Term}} -> {Unit, Getter, {term, Term}};
        {{Unit, Getter}, none} -> {Unit, Getter, none};
        {none, {Unit, Getter, Term}} -> {Unit, Getter, {term, Term}};
        {none, none} -> none
    end.

%% Report §8.4, §11.5, §12.7: each type of References with its name and
%% its constructors as its form writes them, a program's from the forms
%% the unit that holds it keeps, the library's and the prelude's from the
%% prelude's environment, a name that environment does not describe a
%% program's foreign type, and those its constructors name, each once,
%% which the descriptors read; a type of the unit's own the back end reads
%% from its form. Own holds the unit's hashes and the forms of each unit
%% read.
types([], Types, _Own, _Env) ->
    Types;
types([Reference | References], Types, Own, Env) when is_map_key(Reference, Types) ->
    types(References, Types, Own, Env);
types([{named, QualifiedName} = Reference | References], Types, Own, Env) ->
    Declared = case ern_typecheck:described_type(QualifiedName, Env) of
                   undefined -> foreign;
                   _ -> ern_canonical:declared_type(QualifiedName, Env, [], [])
               end,
    case Declared of
        foreign ->
            types(References, Types#{Reference => {QualifiedName, foreign}}, Own, Env);
        {Arity, Constructors, _} ->
            types(inner(Constructors) ++ References,
                  Types#{Reference => {QualifiedName, {Arity, Constructors}}}, Own, Env)
    end;
types([{hash, Hash} | References], Types, {Hashes, _} = Own, Env) when is_map_key(Hash, Hashes) ->
    types(References, Types, Own, Env);
types([{hash, Hash} = Reference | References], Types, {Hashes, Read}, Env) ->
    {{type, QualifiedName, Arity, _, _, Constructors}, Read1} = type_form(Hash, Read),
    types(inner(Constructors) ++ References,
          Types#{Reference => {QualifiedName, {Arity, Constructors}}}, {Hashes, Read1}, Env).

%% The types a type's constructors name, by hash or by name: a
%% constructor's field holds types alone, so each reference is to a type,
%% a program's foreign type among them.
inner(Constructors) ->
    [Reference || Reference <- ern_compile:references(Constructors),
                  case Reference of
                      {hash, _} -> true;
                      {named, _} -> true;
                      _ -> false
                  end].

%% The form of the type Hash names, from the forms the unit that holds it
%% keeps: that type's definition found by its hash and decoded alone, a
%% unit no file holds keeping each definition's forms encoded (report
%% §11.2, ern_code:decoded/1).
type_form(Hash, Read) ->
    Unit = case ern_code:linkable(Hash) of
               {type, Holder} -> Holder;
               _ -> throw({unlinked, ["it names a type this node does not hold, ",
                                      binary:encode_hex(Hash, lowercase)]})
           end,
    {Definitions, Read1} = ern_code:definitions(Unit, Read),
    case [Definition || #definition{hash = Defined} = Definition <- Definitions,
                        Defined =:= Hash] of
        [Definition | _] ->
            #definition{form = Form} = ern_code:decoded(Definition),
            {Form, Read1};
        [] -> throw({unlinked, ["it names a type whose form this node does not keep, ",
                                binary:encode_hex(Hash, lowercase)]})
    end.
