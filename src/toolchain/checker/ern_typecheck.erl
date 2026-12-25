%% Type inference for Ernest modules, report §3, §4, §5, §6: algorithm W
%% with levels for generalization over the AST of ern_parser, producing the
%% same AST with every type slot filled and the module's interface.
%%
%% Effects are the extra slot on the arrow, its mailbox type (report §3.9,
%% §6.1): a call to a function that receives nothing constrains nothing;
%% any other effect is unified with the enclosing function's effect.
%% receive, self, and the functions that deliver into the caller's mailbox
%% force that effect to be a mailbox type.
%%
%% Per definition, after inference, as post_checks/3 runs them: what was
%% deferred, operators, selections, `<-` and receive guards' orderings
%% (report §4.8, §3.5, §5.5, §6.3); a call of `self` or `monitor` whose
%% variable a `fn`'s `: T` left free (§4.5); a spawned function's mailbox
%% type that nothing fixed, which is Never (§6.2); what each requirement is
%% supplied with (§4.9); rigidity of annotation variables (§3.9); match
%% exhaustiveness (ern_exhaust); the restrictions instances carry (§3.9,
%% §3.10); and a `receiving m` that names no mailbox type (§4.5). Errors
%% are collected per definition; checking continues with the next.
-module(ern_typecheck).

-export([check/3, check_resolved/6, check_resolved/7, check/5, check/7, hidden_prelude_types/2,
         check_string/2, type_state/1, scope_state/2, set_type_state/2, prelude_names/1,
         prelude_values/1, prelude_constructor/2, prelude_constructors/1, held_prelude_env/0,
         prelude_env/0, seeded/2,
         without_interface/2, with_interfaces/2, lookup_type/2, identity/2, position/2, reach/2,
         ground_term/2, shim/2,
         global_scheme/2,
         is_provided/2, described_type/2, let_order/1, settled/2, declared_member/2,
         foreign_implementation/1, spawned_position/1, to_string_scheme/1, expanded/2,
         constructor_code/2, compare_ways/3, fields/2, declared_scheme/3, declared_referent/3,
         is_running_never/2,
         declaration_type/2, is_lone_result/1, is_top_let/2, is_foreign/2, declaration_scheme/2,
         declared_fields/3,
         found_in/3, is_member_name/3, prelude_one_text/2, session_member/3, lookup_constructor/4,
         constructor_info/2, param_names/1, is_value/2, resolve_type/2, node_type/1,
         plain_nearest_help/2, nearest/2]).

-export_type([env/0, session_scope/0]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% The checker's environment. Of its fields:
%% lets: the qualified names, this module's and its dependencies', that
%% were declared with `let`; the emitter reaches a value through its getter
%% session_scope: the shell's session, a scope between this module's own
%% declarations and the prelude (report §11.2), empty in every other module
%%
%% pending, deferred: what the definition being checked leaves for its
%% end, the #pending_restriction{}s and the deferred records below
%% mailboxes: the mailbox types of the functions the definition's spawns,
%% computes and runs are given, each with the words a refusal names its
%% function by, each Never at its end where nothing fixed it (report §6.2,
%% §3.11, Appendix E.21), and one an enclosing definition holds left for
%% that one's end (unfixed_mailboxes/2)
%% receives: each `receive` with a pattern clause whose mailbox type was a
%% variable where it stood, its span and that type, read as the definition
%% ends, where §6.2 or §8.1 may make the type Never (report §6.8)
%%
%% effect_origin: undefined or the #effect_origin{} of the mailbox here
%% declared_none: whether the function whose body is inferred, a `fn` or a
%% lambda, is written `: T` without `receiving`, over whose body a call of
%% `self` or `monitor` leaves its variable free (report §4.5, use_effect/5)
%% standing: the calls in the body of a function written `: T` whose
%% effect variable stands in a value position of the callee's type,
%% `self`'s and `monitor`'s, left free while the body is inferred, {Span,
%% Name, Effect}, the latest first, each read as the function ends (report
%% §4.5, read_standing/2)
%%
%% receiving_use: the use in the body of the function being inferred that
%% a lambda's mismatch labels where a function that receives nothing is
%% expected, {decided, Span} or {open, Span}, or undefined (report §11.5,
%% use_recorded/3, receiving_origin/4)
%%
%% groups: qualified name => the dependency group not yet checked that
%% declares it, checked on first demand (a reference, or an operator
%% resolving to it); typed: the declarations of the groups checked so
%% far, the latest first; diagnostics: their errors
%% let_order: the module's top-level lets in the order §8.5 evaluates
%% them, which the emitter reads
%% generalizing: whether the lambda about to be inferred is a binding's
%% whole value that is generalized, so that a type variable its annotation
%% names first is rigid and quantified (report §3.9)
%% provided: the namespaces the toolchain provides, the prelude's and the
%% standard library's, whose names a canonical form holds by name (report
%% Appendix H)
%%
%% inferring: the definitions whose inference is under way, {global,
%% QualifiedName} for a top-level group's members and {local, Name} for a
%% block's local fns, so that a call to one is known as a recursive call
%% (report §3.9, §11.5)
%% requirement: the members in force in the definition being checked, the
%% enclosing `fn` declarations' requirements, [{TypeVariable, Member}]
%% (report §4.9); signature: the type variables their signatures write,
%% [{TypeVariable, Name, DeclarationName}], which an error names;
%% definition: the top-level or local definition being checked, {fn, Name}
%% or {'let', Name}
%% failed: the qualified names of the module's definitions whose check
%% failed, and of those whose signature a use of one left open, whose uses
%% draw no error of their own from what that signature leaves open (report
%% §11.5, used_instance/3, publish/3)
-record(env, {namespace = [], types = #{}, constructors = #{}, globals = #{}, lets = #{},
              local_types = #{}, local_constructors = #{}, local_values = #{}, session_scope = #{},
              locals = #{}, effect = none, type_state, pending = [], deferred = [], standing = [],
              mailboxes = [], receives = [], annotation_variables = #{}, rigid = [],
              effect_origin = undefined, declared_none = false, receiving_use = undefined,
              groups = #{}, typed = [], diagnostics = [], let_order = [],
              generalizing = false, provided = [], inferring = [], requirement = [], failed = [],
              signature = [], definition, private_types = #{},
              private_values = #{}, back_end = #{}, foreign = #{}, uses = #{}, binder = none,
              definition_type, definition_level, shortest = [], parameters = #{},
              let_locals = #{}, lambda_parameters = [], function, exported = [],
              declared_params = #{}, local_fn_params = #{}, place = none, generalized = #{},
              aliases = #{}, local_aliases = #{}, alias_bodies = #{}, private_names = #{},
              modules = #{}, own_declarations = #{}, functions = [], use_namespaces = #{}}).
%% aliases: every alias in scope by its qualified name, the module's own,
%% the session's and those the interfaces given export, an #alias_info{}
%% (report §3.12); local_aliases: the module's own by their names, as
%% local_types holds its types; alias_bodies: each of the module's own by
%% its name, its parameters' names and its body as written, which a type
%% of a recursive group named through it is found in (at_parameters/5)
%%
%% private_names: the names the interfaces given keep private and do not
%% carry, by which a name of one is refused as private (report §11.5)
%%
%% modules: the namespaces of the modules whose interfaces were given, the
%% standard library's among them, which a fill's namespace names (report
%% §5.6, named_namespace/3), each a key of the map, so that an interface is
%% added in time that does not grow with those added before it (§11.2)
%%
%% place: report §5.2's place the call being checked stands in, a #place{},
%% or none (never_returns/4, report §11.5)
%%
%% generalized: by each name a block binds by a local fn or a `let` of a
%% lambda, which it generalizes, the scheme it is bound at, so that a call
%% of the name is told one report §5.2 knows never to return where its
%% binding is still that one (§3.9, bound_scheme/2)
%%
%% exported: the qualified names of the types and values the module's own
%% declarations export, among which the nearest name of its own namespace
%% is chosen (nearest_help/4, report §11.5)
%%
%% declared_params: by each function's qualified name, the module's own and
%% those the interfaces given export, the names its declaration gives its
%% parameters, as §11.4 names them, which the help of a call short of
%% arguments names (arity_help/5, report §11.5); local_fn_params: by each
%% local fn's name, its declaration, the names the declarations around it
%% write, and the scheme it is bound at, so that the help names its
%% parameters where the local's binding is still the fn's
%%
%% own_declarations: the module's own top-level `fn`, `foreign fn` and
%% type declarations as written, by qualified name, whose annotations the
%% help writes where a function that receives is given where one of them
%% fixed one that receives nothing (annotated_help/5, report §11.5)
%%
%% parameters: by each name the parameters in scope bind, the scheme it was
%% bound at and its parameter's pattern, so that a local of a name is told
%% a parameter where its binding is still the parameter's, and the help to
%% annotate it writes the parameter whole (local_kind/2, report §4.8,
%% §11.5); let_locals: the schemes of the locals a block's `let` binds by
%% their name alone, `let line = ...`, so that a local a pattern binds is
%% told from one of them (report §4.8)
%%
%% lambda_parameters: the parameters of the lambdas the expression being
%% checked stands in, the nearest lambda's first, each its #param{}, its
%% type and the schemes its names were bound at, {Param, Type, Binders};
%% while a use's requirement is supplied, the #param{} and the type of each
%% in scope at the use, which its #pending_member{} carries (supplied/2,
%% open_help/4, report §4.9)
%%
%% function: the function the body being checked stands in, as a message
%% names it: a `fn`'s name, the local a lambda is bound to, or `the lambda`
%% functions: the names of the `fn`s whose bodies the expression being
%% checked stands in, the nearest first, which a local fn's help does not
%% write as a mailbox type (local_fn_params/2, report §11.5)
%% shortest: the shortest form of the module's own namespace from its own
%% place (report §4.2), which a name of the module's that a binding hides is
%% written qualified in, and in no longer form (own_shortest/2)
%%
%% definition_type: the type of the definition whose uses post_checks/3
%% supplies, once it is inferred, whose variables are those a signature
%% could name, which a requirement's error reads (open_help/4); while a
%% `fn`'s body is inferred, the `fn`'s, under which a lambda a block's
%% `let` binds, which has no signature, is supplied (let_binding/2);
%% definition_level: that definition's level (ern_types:level/1), against
%% which a variable a name around it holds is told from its own
%% binder: the local or the top-level `let` an initializer is checked for,
%% with the initializer's span, or none: a fill that is the whole
%% initializer asks for that name's annotation (filled/7, report §5.6)
%%
%% foreign: the module's own foreign declarations, by qualified name,
%% which have no hash and are no definition (report Appendix H, §3.11)
%% private_types: the private types of the modules given that their
%% exported declarations name, a mailbox type an exported function
%% receives or a type an abstract type's fields name; the descriptor
%% builder reads them (described_type/2), and no name resolves to one
%% (report §4.2, §11.1)
%%
%% back_end: the back end's facts of the definitions and foreign
%% declarations of the modules given, a #back_end{} by qualified name,
%% which their interfaces hold: the hash the canonical form names a
%% definition by (identity/2, report Appendix H), a function's reach that a
%% dependent's reaches take in (reach/2, §8.7, §11.1), the position its
%% code calls a function by, in the unit of the module that declares it,
%% its qualified name's namespace (position/2, §11.1), the value of a
%% binding whose initializer is a ground term (ground_term/2, §11.1), and
%% the host's function a foreign declaration of the standard library's
%% names (shim/2, §11.1); the checker reads none
%%
%% uses: the uses of each definition under inference, by its placeholder's
%% variable, newest first, each with whether its result type was still
%% undetermined there, the last such the use that gave it, which labels a
%% body that disagrees (giving_use/4, report §11.5)
%%
%% use_namespaces: by the last segment of each `use`, the module's and at
%% the prompt the session's, the namespace its target resolved to
%% (ern_resolve:uses/1), by which the help of an unknown type names the
%% type a target names (used_type_help/2, report §11.5)
-opaque env() :: #env{}.

%% The fields of the scope of the definition being checked, which a name
%% demanded before its group ran sets aside whole (demand/2). The uses of
%% the definitions under inference are no definition's own: a demanded
%% definition's body that disagrees with a use the demanding one made labels
%% that use (giving_use/4).
-define(SCOPE, [#env.locals, #env.effect, #env.pending, #env.deferred, #env.standing,
                #env.mailboxes, #env.receives, #env.annotation_variables, #env.rigid,
                #env.effect_origin, #env.declared_none, #env.receiving_use, #env.inferring,
                #env.requirement, #env.signature, #env.definition, #env.binder,
                #env.generalizing, #env.definition_type, #env.definition_level,
                #env.parameters, #env.let_locals, #env.lambda_parameters, #env.function,
                #env.local_fn_params, #env.place, #env.generalized, #env.functions]).

%% What fixes the mailbox where an expression stands, which an effect error
%% names (report §11.5): what receives nothing or has the mailbox, "f",
%% "the lambda", "a guard", or top_let for a top-level `let`, whose mailbox
%% is Never; the span that made it so, its label, undefined where no
%% annotation made it so, and what to do, which for a function written
%% `: T` is {receiving, Name}, its help naming the mailbox type the error
%% needs (help/2), and {after_result, Name, Result} where `T` is a function
%% type that ends in a `receiving`, Result `T` printed without it.
-record(effect_origin, {what, span, label, help}).

%% The equality constraint an instance carries, checked when its
%% definition ends (report §3.9, §3.10): the type variable's id, where the
%% instance stands, what needs the equality, the name and printed type the
%% instance was taken of, and the span and place of the argument a call
%% passes the variable in, {Span, Index}.
-record(pending_restriction, {id, span, need, who, argument}).

%% What waits for the end of a definition, where its types are known: an
%% operator and a field selection whose operand type is still a variable
%% (report §4.8, §3.5), with the origin of the type expected of the
%% result; and a `<-` whose sum type is (§5.5). What a requirement is
%% supplied with, and what `Io.show` writes by (§4.9, Appendix E.1), waits
%% in the typed AST as a #pending_member{}. settled: the span of the
%% unification that fixed the operand type, a label of the mismatch (§11.5);
%% local: the local whose annotation would fix the operand's type, which
%% the request to annotate names, or undefined (annotatable/2; an
%% operator's, operands_local/2).
-record(deferred_operator, {span, operator, operand_type, result, origin, settled, local}).
-record(deferred_selection, {span, field, operand_type, result, origin, settled, local}).
-record(deferred_bind_arrow, {span, spans, expr_type, pattern_type, rest_type, fixed, bound,
                              local}).
%% bound: the names the `<-`'s pattern binds, which a type its mismatch
%% prints beside it does not give its variables (§11.5)
%% A `receive` guard's ordering whose operand type is still a variable
%% (report §6.3), checked once the type is known; the operator's own
%% deferral, which reads both operands, asks for the annotation first.
-record(deferred_guard_order, {span, operator, operand_type}).
%% A hole whose type is still a variable (report §2.5, §4.8), checked once
%% the type is known: span, where its name or its selector stands; text,
%% the hole as written, `count` of `\{count}`; local, as an operator's.
-record(deferred_hole, {span, text, operand_type, local}).

%% What the checks after inference need of a definition: its scope as it
%% ends, since a deferred operator calls its member under the definition's
%% own mailbox and adds its restrictions to the definition's (report §4.8,
%% §3.4, §3.10), and a requirement is supplied from the members in force
%% there (§4.9).
-record(post_check, {span, type, effect, effect_origin, rigid, pending, deferred, standing,
                     mailboxes, receives, requirement, signature, definition}).

%% A block's local fns as its statements are inferred (report §5.4, §3.9),
%% each by its name: its declaration, its placeholder type and the local
%% fns it names; the groups inferred before each statement, by the
%% statement's position, each position's in dependency order; the bindings
%% in force at each one's declaration, once the statements reach it, as
%% {Locals, Generalized, LocalFnParams}, the parts of the env its body
%% reads (declared_scope/3); each one's declaration as its group's end
%% left it, with its scheme; the position of the statement at hand,
%% counted from 1; and the refusal of a local fn used before a `let` it
%% references, at the position of the statement that uses it, or none
%% (ern_scope:read_block/1).
-record(local_fns, {declarations = #{}, placeholders = #{}, dependencies = #{}, placed = #{},
                    scopes = #{}, ended = #{}, position = 1, refusal = none}).

%% A fill, `Ops(..OrderedSet)`, as its construction's fields are checked
%% (report §5.6): the construction as written, the namespace after `..` as
%% written and as it resolves, the fields it fills, and the local or the
%% binding the record initializes, or none, whose annotation fixes the
%% record's type.
-record(fill, {written, base, namespace, filled, binder}).

%% A place of report §5.2, where a call that never returns is refused, as
%% the expression around the call gives it (placed/3): the call's span;
%% what is never done, the message's end, `so spawn is never called`; what
%% is expected there, {type, Type}, {function, Arity} at a callee, unknown
%% in an update that names a path, or undefined; and how the help writes
%% the lambda in the call's place, its frame (lambda_help/3), or none where
%% it writes none: where no function is expected, at a callee, and in an
%% update that names a path (report §11.5).
-record(place, {span, outcome, expected, frame = none}).

%% A member's Erlang function name the host may not hold (report §11.1): the
%% declaration's span, the type it belongs to, its name, and its kind as the
%% message names it.
-record(host_member, {span, member_of, name, kind}).

%% A parameter whose annotation, and whose function's result, a help writes
%% (written_help/4, report §11.5): its function's declaration, a `fn`'s or
%% a `foreign fn`'s, the names the declarations around it write, their
%% own, their type variables' and their parameters', and its place.
-record(declared_parameter, {declaration, around = [], index}).

-type key() :: atom() | {atom(), atom()}.
-type session_scope() :: #{values => #{key() => [atom()]}, types => #{atom() => [atom()]},
                           constructors => #{atom() => [atom()]},
                           uses => ern_resolve:uses(),
                           input_names => #{[atom()] => string()}}.

-define(INT, {tcon, ['Int'], []}).
-define(FLOAT, {tcon, ['Float'], []}).
-define(CHAR, {tcon, ['Char'], []}).
-define(STRING, {tcon, ['String'], []}).
-define(BYTES, {tcon, ['Bytes'], []}).
-define(BOOL, {tcon, ['Bool'], []}).
%% Report §2.5: the types besides String a hole takes, each written by
%% its module's `toString`.
-define(HOLE_TYPES, ['Char', 'Int', 'Float', 'Bool', 'Path']).
-define(UNIT, {tcon, ['Unit'], []}).
-define(NEVER, {tcon, ['Never'], []}).
-define(ARITH, ['+', '-', '*', '/', '%']).
-define(ORDER, ['<', '<=', '>', '>=']).
%% Report §6.3: the help for a `receive` guard that calls: what the guard
%% needs, bound before the `receive`, keeps the guard and the message it
%% leaves in the mailbox; a `match` after the `receive` takes the message
%% out, another program, and comes second.
-define(GUARD_CALLS_HELP,
        "bind what the guard needs that does not come from the message with a `let` before"
        " the `receive` and compare that; or receive the message and `match` it, which takes"
        " it out of the mailbox").

%%
%% Entry points
%%

%% On success: the typed declarations, the module's interface, and the
%% environment, which the compiler needs for the layouts of private types.
%% Report §4.2: a module checked alone, which no module stands beside, has
%% its names resolved first, its own namespace and those it stands in alone
%% below the root; a name written longer than its shortest form is an
%% error beside the checker's.
-spec check([atom()], [tuple()], [#interface{}]) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check(Namespace, Parsed, Interfaces) ->
    IsNamespace = fun(Candidate) -> lists:prefix(Candidate, Namespace) end,
    {Declarations, _, TooLong} = ern_resolve:resolved(Parsed, Namespace, IsNamespace),
    Shortest = ern_resolve:shortest(Namespace, Namespace, ern_resolve:uses(Declarations),
                                    IsNamespace),
    check_resolved(Namespace, Declarations, Interfaces, Shortest, TooLong, IsNamespace).

%% Report §4.2, §11.5: a module whose names the build resolved
%% (ern_resolve), Shortest the shortest form of its own namespace; the
%% errors of the names written longer than their shortest form, TooLong,
%% stand beside the checker's, which checks the module as resolved; and
%% IsNamespace, by which a `use`'s target names a namespace and the code a
%% diagnostic writes names a name of another module in its shortest
%% resolving form. Report §11.1: every module is checked against the one
%% prelude's environment the host holds (held_prelude_env/0), and none is
%% built for it.
-spec check_resolved([atom()], [tuple()], [#interface{}], [atom()],
                     [ern_diagnostic:diagnostic()], ern_resolve:is_namespace()) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check_resolved(Namespace, Declarations, Interfaces, Shortest, TooLong, IsNamespace) ->
    check_resolved(Namespace, Declarations, Interfaces, held_prelude_env(), Shortest, TooLong,
                   IsNamespace).

%% Report §11.2: a module checked as check_resolved/6 checks it, in Env,
%% the prelude's environment or one seeded from it (seeded/2), with
%% Interfaces added: `ern test` seeds one for a module's doc examples, and
%% gives each example's check the interfaces of the modules it names
%% beyond them, as the shell keeps one between its inputs.
%%
%% Report §4.2, §11.5: a `use` that §4.2 refuses is an error in what the
%% module declares, which ends its check and stands alone, the first in
%% source order, before every declaration's; one that stands is gone once
%% its names resolved, but in the forms the code a diagnostic writes takes
%% (ern_resolve:shortest/4).
-spec check_resolved([atom()], [tuple()], [#interface{}], env(), [atom()],
                     [ern_diagnostic:diagnostic()], ern_resolve:is_namespace()) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check_resolved(Namespace, Declarations, Interfaces, Env, Shortest, TooLong, IsNamespace) ->
    used_checked(Namespace, Declarations, Interfaces, #{}, Env, Shortest, TooLong, IsNamespace).

%% A module or an input, its `use`s among its Declarations and an input's
%% session's in its SessionScope, checked as check_resolved/7 says; one
%% that writes no `use` asks nothing of the modules that stand, so that
%% an input's check does not grow with the session's.
used_checked(Namespace, Declarations, Interfaces, SessionScope, Env, Shortest, TooLong,
             IsNamespace) ->
    SessionUses = maps:get(uses, SessionScope, #{}),
    Refused = case lists:any(fun(Declaration) -> is_record(Declaration, use) end,
                             Declarations) of
                  true ->
                      Named = target_kind(Namespace, Declarations, Interfaces, Env, IsNamespace),
                      ern_resolve:refused_use(Declarations, {Namespace, SessionUses}, IsNamespace,
                                              Named);
                  false ->
                      none
              end,
    case Refused of
        none ->
            Uses = maps:merge(SessionUses, ern_resolve:uses(Declarations)),
            Forms = fun(Written) -> ern_resolve:shortest(Written, Namespace, Uses, IsNamespace)
                    end,
            Declared = [Declaration || Declaration <- Declarations,
                                       not is_record(Declaration, use)],
            case {checked(Namespace, Declared, Interfaces, SessionScope,
                          Env#env{use_namespaces = Uses}, Shortest, Forms),
                  TooLong} of
                {{ok, _, _, _} = Checked, []} -> Checked;
                {{ok, _, _, _}, _} -> {error, TooLong};
                {{error, Diagnostics}, _} -> {error, lists:sort(TooLong ++ Diagnostics)}
            end;
        Refused ->
            {error, [Refused]}
    end.

%% Report §4.2: the function that answers what a `use`'s target, Target,
%% written at Span, names, for the refusal of one that names no namespace
%% (ern_resolve:refused_use/4): a namespace where a module stands at it or
%% under it, the module's own, one whose interface is given or the
%% prelude's, or where IsNamespace finds one, at its path or under its
%% directory; else the type, the alias or the constructor its last segment
%% names in the namespace before it, the module's own, an interface's or
%% the prelude's; none otherwise. Report §11.5: one that another module
%% keeps private is answered with its refusal as a private name
%% (private_target/4). The namespaces of the modules that stand are made
%% once, each with those above it, so that each target is looked for in
%% time that does not grow with their count.
target_kind(OwnNamespace, Declarations, Interfaces, #env{modules = Modules} = Env,
            IsNamespace) ->
    Standing = sets:from_list([lists:sublist(Module, Length)
                               || Module <- [OwnNamespace
                                             | [Module || #interface{namespace = Module}
                                                              <- Interfaces]]
                                      ++ maps:keys(Modules),
                                  Length <- lists:seq(1, length(Module))]),
    fun(Target, Span) ->
        case sets:is_element(Target, Standing) orelse is_prelude_namespace(Target)
             orelse IsNamespace(Target) of
            true ->
                namespace;
            false ->
                Given = with_interfaces(Interfaces, Env),
                Kind = declared_kind(Target, OwnNamespace, Declarations, Given),
                private_target(Span, Kind, Target, OwnNamespace, Given)
        end
    end.

%% Report §11.5: a `use`'s target that names what a module other than
%% OwnNamespace keeps private, Kind of it, refused as a private name is,
%% the type's or the alias's (unknown_type/3) and the constructor's
%% (unknown_constructor/3); any other Kind as it is.
private_target(Span, Kind, Target, OwnNamespace,
               #env{types = Types, aliases = Aliases, constructors = Constructors} = Env) ->
    IsOthers = not lists:member(lists:droplast(Target), [OwnNamespace, [], ['Prelude']]),
    try
        case Kind of
            constructor when IsOthers, not is_map_key(Target, Constructors) ->
                unknown_constructor(Span, Target, Env);
            _ when IsOthers, Kind =/= none, Kind =/= constructor,
                   not is_map_key(Target, Types), not is_map_key(Target, Aliases) ->
                unknown_type(Span, Target, Env);
            _ ->
                Kind
        end
    catch
        throw:{type_error, Refusal} -> Refusal
    end.

%% Report §4.2, §4.8: `Prelude`, and a prelude type's name, which names the
%% namespace of its members.
is_prelude_namespace(Namespace) ->
    Namespace =:= ['Prelude'] orelse ern_prelude:is_type_module(Namespace).

%% What a qualified name declares, a type, an alias or a constructor, or
%% none: the module's own by its Declarations, a plain name the module's
%% own where it declares one and else the prelude's (report §11.5), and any
%% other in Env, which holds the interfaces given.
declared_kind(QualifiedName, OwnNamespace, Declarations, Env) ->
    Name = lists:last(QualifiedName),
    case lists:droplast(QualifiedName) of
        OwnNamespace ->
            Types = own_type_names(Declarations),
            Aliases = [Alias || #alias_declaration{name = Alias} <- Declarations],
            Constructors = [Constructor || #type_declaration{constructors = TypeConstructors}
                                               <- declared_types(Declarations),
                                           #constructor{name = Constructor} <- TypeConstructors],
            kind_of([lists:member(Name, Types) andalso not lists:member(Name, Aliases),
                     lists:member(Name, Aliases), lists:member(Name, Constructors)]);
        [] ->
            case declared_kind(OwnNamespace ++ [Name], OwnNamespace, Declarations, Env) of
                none -> env_kind([Name], Env);
                Own -> Own
            end;
        ['Prelude'] ->
            env_kind([Name], Env);
        _ ->
            env_kind(QualifiedName, Env)
    end.

%% What QualifiedName declares in Env, a type first, then an alias, then a
%% constructor, a private one among them.
env_kind(QualifiedName, #env{types = Types, private_types = PrivateTypes, aliases = Aliases,
                             constructors = Constructors, private_names = PrivateNames}) ->
    Private = maps:get({type, QualifiedName}, PrivateNames, none),
    kind_of([is_map_key(QualifiedName, Types) orelse is_map_key(QualifiedName, PrivateTypes)
             orelse Private =:= type orelse Private =:= foreign,
             is_map_key(QualifiedName, Aliases) orelse Private =:= alias,
             is_map_key(QualifiedName, Constructors)
             orelse is_map_key({constructor, QualifiedName}, PrivateNames)]).

kind_of([true, _, _]) -> type;
kind_of([false, true, _]) -> alias;
kind_of([false, false, true]) -> constructor;
kind_of([false, false, false]) -> none.

%% Report §11.2: the shell's session is a scope of its own, looked in after
%% the input's own declarations and before the prelude. Its three maps take
%% an unqualified name, as a module's own do, to the qualified name of the
%% input that declared it. The prelude's environment is given, the one the
%% host holds (held_prelude_env/0) seeded as the session seeds it, and not
%% built for each input.
%% An input stands directly under the root and its names resolve there
%% (§11.2), as written.
-spec check([atom()], [tuple()], [#interface{}], session_scope(), env()) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check(Namespace, Parsed, Interfaces, SessionScope, Prelude) ->
    checked(Namespace, Parsed, Interfaces, SessionScope, Prelude, Namespace, undefined).

%% Report §11.2, §4.2: an input at the prompt whose names the shell resolved
%% through the session's `use`s, its scope's `uses`, and its own, which
%% stand in Declarations, each holding the namespace its target resolved
%% to (ern_resolve:resolved/3). A `use` of its own that §4.2 refuses ends
%% the check and stands alone, as a module's does (check_resolved/7); the
%% session's were checked at their own inputs. The errors of the names
%% written longer than their shortest form, TooLong, stand beside the
%% checker's, and the code a diagnostic writes takes its forms under both
%% kinds of `use`, IsNamespace saying which namespaces hold a module; with
%% neither, each form is the whole name, as at the root it is.
-spec check([atom()], [tuple()], [#interface{}], session_scope(), env(),
            [ern_diagnostic:diagnostic()], ern_resolve:is_namespace()) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check(Namespace, Declarations, Interfaces, SessionScope, Prelude, TooLong, IsNamespace) ->
    used_checked(Namespace, Declarations, Interfaces, SessionScope, Prelude, Namespace, TooLong,
                 IsNamespace).

checked(Namespace, Declarations, Interfaces, SessionScope, Prelude, Shortest, Forms) ->
    Seeded = (seeded(Interfaces, Prelude))#env{namespace = Namespace, shortest = Shortest},
    try
        %% Appendix H: a member's qualified name names its member by its
        %% Erlang name, which host_names/1 has checked first
        host_names(Declarations),
        %% report §11.5: the code a diagnostic writes takes its forms from
        %% the start, an unknown type's help in a declaration's among it
        %% report §11.2: a session type prints unqualified, except one a
        %% later input has shadowed, which prints as the input that declared it
        SessionTypes = maps:values(maps:get(types, SessionScope, #{})),
        %% report §11.5: the module's types and aliases and the session's
        %% print unqualified, and a prelude type one of them hides as
        %% `Prelude.x`, in a declaration's error too (arity/5)
        Shadows = hidden_prelude_types(own_type_names(Declarations)
                                       ++ [lists:last(Session) || Session <- SessionTypes],
                                       Seeded),
        InputNames = maps:get(input_names, SessionScope, #{}),
        Scoped = ern_types:set_scope(Namespace, SessionTypes, Shadows, InputNames,
                                     ern_types:set_forms(Forms, Seeded#env.type_state)),
        Env = Seeded#env{session_scope = SessionScope, exported = exported(Declarations, Seeded),
                         type_state = Scoped,
                         declared_params = maps:merge(Seeded#env.declared_params,
                                                      declared_params(Declarations, Seeded)),
                         own_declarations = own_declarations(Declarations, Seeded)},
        one_clause(Declarations),
        declared_twice(Declarations),
        field_declared_twice(Declarations),
        constructor_named_as_type(Declarations, Env),
        one_positional_field(Declarations),
        abstract_hides_nothing(Declarations, Namespace),
        {Env1, TypeDiagnostics, Failed} = declare_types(Declarations, Env),
        TypeState1 = ern_types:set_scope(Namespace, SessionTypes, Shadows, InputNames,
                                         param_state(Env1)),
        Env2 = mark_abstract(Declarations, Env1#env{type_state = TypeState1}),
        %% report §4.4: `derives equality` that can give no module equality
        derived_equality(Declarations, Failed, Env2),
        %% report §3.5: a type that derives compare gains the member
        WithDerived = derived_members(Declarations, Failed, Env2),
        {Typed, Env3, ValueDiagnostics} = check_values(WithDerived, Env2),
        ExportDiagnostics = check_abstract(Declarations) ++ check_exports(WithDerived, Env3),
        case lists:sort(TypeDiagnostics ++ ValueDiagnostics ++ ExportDiagnostics) of
            [] ->
                %% the forms are the check's, and the environment kept
                %% after it holds none
                Kept = Env3#env{type_state = ern_types:set_forms(undefined,
                                                                 Env3#env.type_state)},
                {ok, Typed, interface_of(WithDerived, Kept), Kept};
            Found -> {error, hidden_notes(Declarations, Found, Seeded)}
        end
    catch
        throw:{type_error, #diagnostic{} = Diagnostic} ->
            {error, hidden_notes(Declarations, [Diagnostic], Seeded)};
        throw:{type_errors, Diagnostics} ->
            {error, hidden_notes(Declarations, lists:sort(Diagnostics), Seeded)}
    end.

%% Report §11.5: the names among Names of a prelude type, which a type of
%% the module or the session of that name hides, so that the prelude's
%% prints as `Prelude.x`.
-spec hidden_prelude_types([atom()], env()) -> [atom()].
hidden_prelude_types(Names, #env{types = Types}) ->
    lists:usort([Name || Name <- Names, is_map_key([Name], Types)]).

%% Report §4.2, §11.5: a module's own declaration hides a prelude name of
%% the same spelling in the module, and an error at a use of such a name
%% says so, with the prelude's qualified name, since what the writer meant
%% may be the prelude's. The note is a label on the use. Seeded is the
%% environment the check began with, the prelude's names among it.
hidden_notes(Declarations, Diagnostics, Seeded) ->
    {PreludeTypes, PreludeConstructors} = prelude_names(Seeded),
    PreludeValues = [QualifiedName || {[_] = QualifiedName, _, _, _} <- ern_prelude:values()],
    Types = [Name || #type_declaration{name = Name} <- declared_types(Declarations)],
    Aliases = [Name || #alias_declaration{name = Name} <- Declarations],
    ConstructorNames = [Name || #type_declaration{constructors = Constructors}
                                    <- declared_types(Declarations),
                                #constructor{name = Name} <- Constructors],
    Values = [Name || Declaration <- Declarations, Name <- top_value_name(Declaration)],
    Hidden = [{type, Name} || Name <- Types, lists:member([Name], PreludeTypes)]
        ++ [{alias, Name} || Name <- Aliases, lists:member([Name], PreludeTypes)]
        ++ [{constructor, Name} || Name <- ConstructorNames,
                                   lists:member([Name], PreludeConstructors)]
        ++ [{value, Name} || Name <- Values, lists:member([Name], PreludeValues)],
    case Hidden of
        [] -> Diagnostics;
        _ ->
            Uses = hidden_uses(Declarations, Hidden),
            [hidden_note(Diagnostic, Uses) || Diagnostic <- Diagnostics]
    end.

declared_types(Declarations) ->
    [Declaration || #type_declaration{} = Declaration <- Declarations]
        ++ [Declaration || #abstract_declaration{declaration = #type_declaration{} = Declaration}
                               <- Declarations].

%% The names of the module's types, foreign types and aliases, which hide
%% the prelude's types of their names (report §4.2, §3.12).
own_type_names(Declarations) ->
    [Name || #type_declaration{name = Name} <- declared_types(Declarations)]
        ++ [Name || #foreign_type_declaration{name = Name} <- Declarations]
        ++ [Name || #alias_declaration{name = Name} <- Declarations].

top_value_name(#fn_declaration{member_of = undefined, name = Name}) -> [Name];
top_value_name(#let_declaration{name = Name}) -> [Name];
top_value_name(#foreign_fn_declaration{member_of = undefined, name = Name}) -> [Name];
top_value_name(_) -> [].

%% Each unqualified use of a hidden name, its span and what it names.
hidden_uses(Declarations, Hidden) ->
    Uses = fun Walk(#t_named{namespace = [], name = Name, span = Span} = Node) ->
                   [{Span, Kind, Name} || Kind <- [type, alias], lists:member({Kind, Name}, Hidden)]
                       ++ Walk(Node#t_named.args);
               Walk(#e_constructor{namespace = [], name = Name, span = Span} = Node) ->
                   [{Span, constructor, Name} || lists:member({constructor, Name}, Hidden)]
                       ++ Walk(Node#e_constructor.base) ++ Walk(Node#e_constructor.args);
               Walk(#p_constructor{namespace = [], name = Name, span = Span} = Node) ->
                   [{Span, constructor, Name} || lists:member({constructor, Name}, Hidden)]
                       ++ Walk(Node#p_constructor.args);
               Walk(#e_var{namespace = [], name = Name, span = Span}) ->
                   [{Span, value, Name} || lists:member({value, Name}, Hidden)];
               Walk(Node) when is_tuple(Node) ->
                   lists:append([Walk(Child) || Child <- tuple_to_list(Node)]);
               Walk(Nodes) when is_list(Nodes) -> lists:append([Walk(Child) || Child <- Nodes]);
               Walk(_) -> []
           end,
    Uses(Declarations).

%% A diagnostic whose primary span holds a use of a hidden name gains the
%% note at that use.
hidden_note(#diagnostic{span = Span, labels = Labels} = Diagnostic, Uses) ->
    Notes = [{ern_diagnostic:span(UseSpan), note_text(Kind, Name)}
             || {UseSpan, Kind, Name} <- Uses, is_within(ern_diagnostic:span(UseSpan), Span)],
    Diagnostic#diagnostic{labels = Labels ++ lists:usort(Notes)};
hidden_note(Diagnostic, _) ->
    Diagnostic.

note_text(Kind, Name) ->
    Text = atom_to_list(Name),
    Text ++ " here is this module's " ++ atom_to_list(Kind) ++ ", and the prelude's is Prelude."
    ++ Text.

%% Whether a position lies inside a span, whose end is past its last
%% column (ern_diagnostic).
is_within({Line, Column, _}, {StartLine, StartColumn, {EndLine, EndColumn}}) ->
    ({Line, Column} >= {StartLine, StartColumn}) andalso ({Line, Column} < {EndLine, EndColumn});
is_within(_, _) ->
    false.

%% Report §4.5, §11.5: a function has one clause, and a second fn of one
%% name and one count of parameters directly after the first, the habit of
%% languages whose functions have clauses, is said to be that, at the
%% second with the first labeled. Two whose counts of parameters differ,
%% or whose parameters are annotated with types that differ, are no
%% clauses of one `match`, and are declared twice as two apart are (§4.2,
%% declared_twice/1, one_local_fn/2).
one_clause([#fn_declaration{span = First, member_of = MemberOf, name = Name, params = Params},
            #fn_declaration{span = Second, member_of = MemberOf, name = Name,
                            params = Others} = Next | Rest]) ->
    case length(Params) =/= length(Others) orelse annotations_differ(Params, Others) of
        true ->
            one_clause([Next | Rest]);
        false ->
            fail(Second, 'multiple-clauses', "a function has one clause",
                 [{ern_diagnostic:span(First), "first clause"}],
                 "write one clause whose body is a `match`")
    end;
one_clause([_ | Rest]) ->
    one_clause(Rest);
one_clause([]) ->
    ok.

%% Whether a parameter that both lists, of one length, annotate, at one
%% place, has types that differ there, each read as the type it resolves
%% to (report §4.2).
annotations_differ(Params, Others) ->
    lists:any(fun({#param{annotation = One}, #param{annotation = Other}}) ->
                      One =/= undefined andalso Other =/= undefined
                          andalso ern_ast:type_text(One, resolved)
                                  =/= ern_ast:type_text(Other, resolved)
              end, lists:zip(Params, Others)).

%% Report §4.2, §11.5: a type, a constructor or a value a module declares
%% twice is an error at the second, named as it writes it, with the first
%% labeled. A value is keyed by the type it is a member of, or undefined,
%% and its name, so that in a prelude type's module `fn Int.compare` and
%% `fn compare` are two (§4.2, §4.8).
declared_twice(Declarations) ->
    Named = [{{Kind, Key}, Span} || Declaration <- Declarations,
                                    {Kind, Key, Span} <- declaration_names(Declaration)],
    case repeated(Named) of
        none ->
            ok;
        {{Kind, Key}, First, Second} ->
            fail(Second, 'duplicate-declaration',
                 atom_to_list(Kind) ++ " " ++ key_text(Key) ++ " is declared twice",
                 [{ern_diagnostic:span(First), "first declared here"}], undefined)
    end.

%% Report §3.1: a type whose one constructor is named as a type or an
%% alias in scope other than its own, `type Word = String`, is an error at
%% the constructor; a type of more constructors may take a prelude name for
%% one (§4.2). A type or an alias in scope is one the module declares, the
%% session's at the shell's prompt (§11.2), or the prelude's type.
constructor_named_as_type(Declarations, Env) ->
    case [{TypeName, Params, Constructor}
          || #type_declaration{name = TypeName, params = Params, constructors = [Constructor]}
                 <- declared_types(Declarations),
             #constructor{name = Name} <- [Constructor],
             Name =/= TypeName, type_in_scope(Name, Declarations, Env) =/= none] of
        [] ->
            ok;
        [{TypeName, Params, #constructor{span = Span, name = Name, fields = Fields}} | _] ->
            {Kind, Where, Count} = type_in_scope(Name, Declarations, Env),
            %% report §3.1, §11.5: the help writes the alias and the wrapper
            %% where what is written reads as that type or alias, its
            %% positional fields as many as its parameters; elsewhere the
            %% name is another's, and the constructor is renamed
            Head = head_text(TypeName, Params),
            Help = case {Fields, Count} of
                       {none, 0} -> alias_help(TypeName, Head, atom_to_list(Name));
                       {{positional, Type}, 1} ->
                           alias_help(TypeName, Head, atom_to_list(Name) ++ "("
                                      ++ ern_ast:type_text(Type, written) ++ ")");
                       {{positionals, Types, _}, Count} when length(Types) =:= Count ->
                           Applied = #t_named{written = [], name = Name, args = Types},
                           alias_help(TypeName, Head, ern_ast:type_text(Applied, written));
                       _ -> "rename the constructor; " ++ atom_to_list(Name) ++ " is "
                                ++ where_declared(Kind, Where)
                   end,
            fail(Span, 'constructor-named-as-type',
                 "constructor " ++ atom_to_list(Name) ++ " is named as the "
                 ++ atom_to_list(Kind) ++ " " ++ atom_to_list(Name), [], Help)
    end.

%% Report §3.5, §11.5: a field named twice in a constructor is a name
%% declared twice, an error of what the module declares, reported alone: at
%% the second, named, the first labeled.
field_declared_twice(Declarations) ->
    Repeated = [Found || #type_declaration{constructors = Constructors}
                             <- declared_types(Declarations),
                         #constructor{fields = {named, Fields}} <- Constructors,
                         Found <- [repeated([{Name, Span} || #field{name = Name, span = Span}
                                                                 <- Fields])],
                         Found =/= none],
    case Repeated of
        [] ->
            ok;
        [{Name, First, Second} | _] ->
            fail(Second, 'duplicate-declaration',
                 "field " ++ atom_to_list(Name) ++ " is declared twice",
                 [{ern_diagnostic:span(First), "first declared here"}], undefined)
    end.

%% Report §3.5: a constructor has one positional field at most, so several,
%% in a constructor constructor_named_as_type/2 did not refuse, are an
%% error at the first `,`, whose help names the two ways to write them.
one_positional_field(Declarations) ->
    case [{Name, Comma} || #type_declaration{constructors = Constructors}
                               <- declared_types(Declarations),
                           #constructor{name = Name, fields = {positionals, _, Comma}}
                               <- Constructors] of
        [] ->
            ok;
        [{Name, Comma} | _] ->
            Text = atom_to_list(Name),
            fail(Comma, 'several-positional-fields',
                 "a constructor has exactly one positional field", [],
                 "name the fields, `" ++ Text ++ "(x : ..., y : ...)`, or hold a tuple, `" ++ Text
                 ++ "(#(..., ...))`")
    end.

%% Report §4.4, §3.5, §3.12, §11.5: an abstract alias (abstract_alias/2)
%% and an abstract type with no constructor hide nothing, an error of what
%% the module declares, reported alone and so before an abstract type the
%% module keeps private is; the type's help writes the declaration without
%% the word, and at the prompt, where the shell exports every declaration
%% and `export` adds nothing (§11.2), without `export`.
abstract_hides_nothing(Declarations, Namespace) ->
    AtPrompt = lists:prefix("$", ern_namespace:text(Namespace)),
    case [Declaration || #abstract_declaration{declaration = #alias_declaration{}} = Declaration
                             <- Declarations] of
        [] -> ok;
        [Abstract | _] -> abstract_alias(Abstract, AtPrompt)
    end,
    case [Declaration || #abstract_declaration{declaration = #type_declaration{constructors = []}}
                             = Declaration <- Declarations] of
        [] ->
            ok;
        [#abstract_declaration{span = Span, export = Export,
                               declaration = #type_declaration{name = Name, params = Params}}
         | _] ->
            Text = atom_to_list(Name),
            Written = [["export " || Export, not AtPrompt], "type ", Text,
                       [["(", lists:join(", ", [atom_to_list(Param) || Param <- Params]), ")"]
                        || Params =/= []]],
            fail(abstract_word(ern_diagnostic:span(Span)), 'abstract-hides-nothing',
                 Text ++ " has no constructor for `abstract` to hide", [],
                 lists:flatten(["write `", Written, "`"]))
    end.

%% Report §3.12, §11.5: an alias has no constructor for `abstract` to hide,
%% refused at the word, and its help writes a type whose one constructor
%% holds what the alias names, exported whether or not the declaration
%% writes `export`, since an abstract type the module keeps private hides
%% its constructors from no module (§4.4), and at the prompt without
%% `export` (§11.2).
-spec abstract_alias(#abstract_declaration{}, boolean()) -> no_return().
abstract_alias(#abstract_declaration{span = Span,
                                     declaration = #alias_declaration{name = Name,
                                                                      params = Params}},
               AtPrompt) ->
    Text = atom_to_list(Name),
    Written = [["export " || not AtPrompt], "abstract type ", head_text(Name, Params),
               " = ", Text, "(...)"],
    fail(abstract_word(ern_diagnostic:span(Span)), 'abstract-hides-nothing',
         Text ++ " is an alias, which has no constructor for `abstract` to hide", [],
         lists:flatten(["a type that hides what it holds has a constructor, `", Written, "`"])).

%% A declaration's head as written, its name and its parameters,
%% `Pair(a)`, or its name alone where it has none.
head_text(Name, []) ->
    atom_to_list(Name);
head_text(Name, Params) ->
    lists:flatten([atom_to_list(Name), "(", lists:join(", ", [atom_to_list(Param)
                                                              || Param <- Params]), ")"]).

%% Report §3.5: whether Type is a type with no constructor, a type declared
%% with `type` and no `=`, the prelude's Never among them, another module's
%% or the session's alike; a built-in and a foreign type have values.
-spec is_no_constructor(ern_types:type(), env()) -> boolean().
is_no_constructor(Type, #env{type_state = TypeState} = Env) ->
    case ern_types:resolve(Type, TypeState) of
        {tcon, QualifiedName, _} ->
            case described_type(QualifiedName, Env) of
                #type_info{foreign = false, constructors = []} ->
                    true;
                _ ->
                    false
            end;
        _ ->
            false
    end.

%% Report §3.1, §11.2: a type or an alias of a name in scope, which it is,
%% where it is declared, the module's own hiding the session's and the
%% session's the prelude's, and the count of parameters it takes, undefined
%% where it is not at hand; none where no type or alias of the name is in
%% scope.
type_in_scope(Name, Declarations, #env{types = Types, aliases = Aliases} = Env) ->
    Own = [{type, length(Params)} || #type_declaration{name = Declared, params = Params}
                                         <- declared_types(Declarations), Declared =:= Name]
        ++ [{type, length(Params)} || #foreign_type_declaration{name = Declared, params = Params}
                                          <- Declarations, Declared =:= Name]
        ++ [{alias, length(Params)} || #alias_declaration{name = Declared, params = Params}
                                           <- Declarations, Declared =:= Name],
    case {Own, session_name(types, Name, Env)} of
        {[{Kind, Count} | _], _} ->
            {Kind, own, Count};
        {[], {ok, QualifiedName}} ->
            case Aliases of
                #{QualifiedName := #alias_info{params = Params}} ->
                    {alias, session, length(Params)};
                _ ->
                    {type, session, parameter_count(QualifiedName, Types)}
            end;
        {[], error} when is_map_key([Name], Types) ->
            {type, prelude, parameter_count([Name], Types)};
        {[], error} ->
            none
    end.

parameter_count(QualifiedName, Types) ->
    case Types of
        #{QualifiedName := #type_info{params = Params}} -> length(Params);
        _ -> undefined
    end.

where_declared(type, own) -> "a type this module declares";
where_declared(alias, own) -> "an alias this module declares";
where_declared(type, session) -> "a type the session declares";
where_declared(alias, session) -> "an alias the session declares";
where_declared(type, prelude) -> "the prelude's type".

%% Report §3.1, §11.5: the help writes the two fixes, the alias that names
%% what is written, Held, and the type that holds it, each with the
%% declaration's head, Head.
alias_help(TypeName, Head, Held) ->
    "a name for " ++ Held ++ " is written `type alias " ++ Head ++ " = " ++ Held
        ++ "`, and a new type that holds one `type " ++ Head ++ " = " ++ atom_to_list(TypeName)
        ++ "(" ++ Held ++ ")`".

%% Report §11.1: the host holds a name of at most 255 characters, so a
%% member whose Erlang function name, its type's name and its own joined by
%% `.`, passes it is refused, a foreign one and a derived `compare` among
%% them. A module's Erlang name is the build's to refuse
%% (ern_build:module_of/3), and a foreign fn's implementation's names are
%% refused where it is checked. Every other name the module compiles to is
%% a name of §2.3's length or the emitter's own, which it cuts to fit.
host_names(Declarations) ->
    Members = [#host_member{span = Span, member_of = MemberOf, name = Name, kind = "member"}
               || #fn_declaration{span = Span, member_of = MemberOf, name = Name} <- Declarations,
                  MemberOf =/= undefined]
        ++ [#host_member{span = Span, member_of = MemberOf, name = Name, kind = "member"}
            || #foreign_fn_declaration{span = Span, member_of = MemberOf, name = Name}
                   <- Declarations,
               MemberOf =/= undefined]
        ++ [#host_member{span = Span, member_of = Name, name = compare, kind = "derived member"}
            || #type_declaration{name = Name, derives = {compare, Span}}
                   <- declared_types(Declarations)],
    lists:foreach(fun(#host_member{span = Span, member_of = MemberOf, name = Name,
                                   kind = Kind}) ->
                      Function = atom_to_list(MemberOf) ++ "." ++ atom_to_list(Name),
                      length(Function) =< ern_namespace:host_name_limit()
                          orelse fail(Span, 'host-name-too-long',
                                      host_member_text(Kind, Name, Function), [],
                                      host_member_help(MemberOf, Function))
                  end, Members).

%% Report §11.5: the member named, its kind and its name, since the caret
%% under `derives compare` names it nowhere else.
host_member_text(Kind, Name, Function) ->
    ern_namespace:host_name_text("the Erlang name of the " ++ Kind ++ " " ++ atom_to_list(Name)
                                 ++ ", its type's name and its own joined by `.`,", Function).

host_member_help(MemberOf, Function) ->
    Most = length(atom_to_list(MemberOf)) - (length(Function) - ern_namespace:host_name_limit()),
    lists:flatten(io_lib:format("shorten the type's name to at most ~B characters", [Most])).

%% The first of Items whose key an earlier one has, with that earlier one's
%% value and its own, `{Key, First, Second}`, or `none`.
repeated(Items) ->
    repeated(Items, #{}).

repeated([], _Seen) ->
    none;
repeated([{Key, Value} | Rest], Seen) ->
    case Seen of
        #{Key := First} -> {Key, First, Value};
        _ -> repeated(Rest, Seen#{Key => Value})
    end.

declaration_names(#type_declaration{span = Span, name = Name, constructors = Constructors}) ->
    [{type, Name, Span}
     | [{constructor, ConstructorName, ConstructorSpan}
        || #constructor{span = ConstructorSpan, name = ConstructorName} <- Constructors]];
declaration_names(#abstract_declaration{declaration = TypeDeclaration}) ->
    declaration_names(TypeDeclaration);
declaration_names(#foreign_type_declaration{span = Span, name = Name}) ->
    [{type, Name, Span}];
declaration_names(#alias_declaration{span = Span, name = Name}) ->
    [{type, Name, Span}];
declaration_names(#fn_declaration{span = Span, member_of = MemberOf, name = Name}) ->
    [{value, {MemberOf, Name}, Span}];
declaration_names(#let_declaration{span = Span, name = Name}) ->
    [{value, {undefined, Name}, Span}];
declaration_names(#foreign_fn_declaration{span = Span, member_of = MemberOf, name = Name}) ->
    [{value, {MemberOf, Name}, Span}];
declaration_names(_) ->
    [].

key_text({MemberOf, Name}) -> local_name(MemberOf, Name);
key_text(Name) -> atom_to_list(Name).

-spec check_string([atom()], unicode:chardata()) ->
          {ok, [tuple()], #interface{}, env()} | {error, [ern_diagnostic:diagnostic()]}.
check_string(Namespace, Text) ->
    case ern_parser:parse_string(Text) of
        {ok, Declarations} -> check(Namespace, Declarations, []);
        {error, Diagnostic} -> {error, [Diagnostic]}
    end.

-spec type_state(env()) -> ern_types:type_state().
type_state(#env{type_state = TypeState}) -> TypeState.

%% The state a type is printed under outside a check: the prelude's, and
%% which parameters of the types of Interfaces are no value position (report
%% §3.9), so a variable found only in one prints as an effect variable does.
-spec scope_state([#interface{}], env()) -> ern_types:type_state().
scope_state(Interfaces, PreludeEnv) ->
    param_state(lists:foldl(fun add_interface/2, PreludeEnv, Interfaces)).

-spec set_type_state(ern_types:type_state(), env()) -> env().
set_type_state(TypeState, Env) -> Env#env{type_state = TypeState}.

%%
%% The prelude's environment, its names and its values' schemes (report §9, §11.2)
%%

%% Report §11.2: the types and constructors the prelude declares, for
%% the shell's completion, which offers them as it offers a module's. Env
%% is the prelude's environment, prelude_env/0's or one built over it.
-spec prelude_names(env()) -> {[[atom()]], [[atom()]]}.
prelude_names(#env{types = Types, constructors = Constructors}) ->
    {maps:keys(Types), maps:keys(Constructors)}.

%% Report §11.2: the values the prelude declares, each with its scheme, for
%% the shell's `:browse Prelude` and its completion.
-spec prelude_values(env()) -> [{[atom()], #scheme{}}].
prelude_values(#env{globals = Globals}) ->
    [{QualifiedName, maps:get(QualifiedName, Globals)}
     || {QualifiedName, _, _, _} <- ern_prelude:values(), is_map_key(QualifiedName, Globals)].

%% Report §11.2: a prelude constructor, whose type is the page that
%% documents it and whose scheme a listing shows, for the shell.
-spec prelude_constructor(atom(), env()) -> {ok, #constructor_info{}} | none.
prelude_constructor(Name, Env) ->
    case prelude_constructors(Env) of
        #{[Name] := ConstructorInfo} -> {ok, ConstructorInfo};
        _ -> none
    end.

%% Every prelude constructor by its qualified name.
-spec prelude_constructors(env()) -> #{[atom()] => #constructor_info{}}.
prelude_constructors(#env{constructors = Constructors}) ->
    Constructors.

%% Report §11.1, §11.2, §12.7: the prelude's environment as prelude_env/0
%% builds it, built at a host's first need and held with the setting of the
%% standard library's directory it was built under
%% (ern_prelude:stdlib_setting/0), a persistent term, which a read, a spawn
%% and a message do not copy: each module a build checks, the shell's
%% sessions, a node's exchange and a load of a unit made from its forms read
%% this one term. The toolchain's tree does not change under a running
%% host, so it is built again only where the directory is set, which makes
%% another setting (ern_prelude:set_stdlib_directory/1); one put under a
%% setting a set has replaced since is built again at the next need. Two
%% that need it at once may each build it, and the second put of an equal
%% term changes nothing.
-spec held_prelude_env() -> env().
held_prelude_env() ->
    {_, Setting} = ern_prelude:stdlib_setting(),
    case persistent_term:get({?MODULE, prelude_env}, none) of
        {Setting, Env} ->
            Env;
        _ ->
            Env = prelude_env(),
            persistent_term:put({?MODULE, prelude_env}, {Setting, Env}),
            Env
    end.

-spec prelude_env() -> env().
prelude_env() ->
    Env1 = #env{type_state = ern_types:new()},
    AddBuiltin = fun({Name, Arity, _Doc}, Acc) ->
                     {Params, Acc1} = parameter_variables(lists:seq(1, Arity), Acc),
                     add_type(Acc1, #type_info{qualified_name = [Name], params = Params,
                                               foreign = true,
                                               equality = ern_prelude:equality_params(Name)})
                 end,
    Env2 = lists:foldl(AddBuiltin, Env1, ern_prelude:builtin_types()),
    {ok, Declarations} = ern_parser:parse_string(ern_prelude:declared_types()),
    {Env3, [], #{}} = declare_types(Declarations, Env2),
    Env4 = Env3#env{type_state = param_state(Env3)},
    Env5 = lists:foldl(fun({QualifiedName, Text, _Params, _Doc}, Acc) ->
                           {Scheme, Acc1} = prelude_scheme(Text, Acc),
                           Acc1#env{globals = maps:put(QualifiedName, Scheme, Acc1#env.globals)}
                       end,
                       Env4#env{namespace = [], local_types = #{}, local_constructors = #{},
                                local_values = #{}},
                       ern_prelude:values()),
    %% the standard library modules written in Ernest, by their interfaces
    Stdlib = ern_prelude:stdlib_interfaces(),
    Provided = lists:usort(ern_prelude:member_types()
                           ++ [hd(Interface#interface.namespace) || Interface <- Stdlib]),
    lists:foldl(fun add_interface/2, Env5#env{provided = Provided}, Stdlib).

%% Report §9.6, §4.9: a prelude value's scheme from its signature in the
%% table, with its requirement over the scheme's variables, as a `fn`
%% declaration's is: `compare`'s `needs a.compare`.
prelude_scheme(Text, Env) ->
    {TypeText, Members} = ern_prelude:signature(Text),
    {ok, Syntax} = ern_parser:parse_type(TypeText),
    {#scheme{names = Names} = Scheme, Env1} = signature_scheme(Syntax, Env),
    Requirement = [{Id, Member} || {Variable, Member} <- Members,
                                   Id := Name <- Names, Name =:= Variable],
    {Scheme#scheme{requirement = Requirement}, Env1}.

%%
%% Interfaces in the environment: a module's dependencies, a session's seed
%% and the back end's facts (report §4.2, §11.1, §11.2)
%%

%% Report §11.1, §11.2: Env with Interfaces added, each one's names taking
%% the place of what it held of that module, and every type they name
%% declared among them (every_type_declared/2), as check/5 seeds the
%% environment it checks a module in; the shell keeps one so seeded
%% between a session's inputs, and gives it to check/5 with no interface,
%% and `ern test` one for a module's doc examples (check_resolved/7).
-spec seeded([#interface{}], env()) -> env().
seeded(Interfaces, Env) ->
    Seeded = lists:foldl(fun add_interface/2, Env, Interfaces),
    every_type_declared(Interfaces, Seeded),
    Seeded.

%% Report §11.2: Env without what Interface added to it (add_interface/2),
%% an interface whose namespace no other interface of Env shares, one of a
%% shell session's own inputs and holders, so that its names, its types
%% and its constructors are its alone: the session lets one go as no name
%% reaches it any more.
-spec without_interface(#interface{}, env()) -> env().
without_interface(#interface{namespace = Namespace, types = InterfaceTypes, values = Values,
                             lets = Lets, private_types = PrivateTypes, back_end = BackEnd,
                             private_values = PrivateValues, aliases = Aliases,
                             private_names = PrivateNames},
                  #env{types = Types, globals = Globals, constructors = Constructors} = Env) ->
    Names = maps:keys(Values),
    ConstructorNames = [QualifiedName || #type_info{constructors = TypeConstructors}
                                             <- maps:values(InterfaceTypes),
                                         #constructor_info{qualified_name = QualifiedName}
                                             <- TypeConstructors],
    Env#env{types = maps:without(maps:keys(InterfaceTypes), Types),
            globals = maps:without(Names, Globals),
            constructors = maps:without(ConstructorNames, Constructors),
            private_types = maps:without(maps:keys(PrivateTypes), Env#env.private_types),
            private_values = maps:without(maps:keys(PrivateValues), Env#env.private_values),
            aliases = maps:without(maps:keys(Aliases), Env#env.aliases),
            private_names = maps:without(maps:keys(PrivateNames), Env#env.private_names),
            declared_params = maps:without(Names, Env#env.declared_params),
            back_end = maps:without(Names ++ maps:keys(BackEnd), Env#env.back_end),
            lets = maps:without(Names ++ Lets, Env#env.lets),
            modules = maps:remove(Namespace, Env#env.modules)}.

%% Report §11.1: every type the interfaces given name, in a value's scheme
%% or a constructor's, has a declaration among them or the prelude's, or is
%% a private type its module's interface carries, as a mailbox type an
%% exported function receives (§4.2). One that has none is the toolchain's
%% own defect, since a module depends on each module that declares a type
%% an interface it depends on names, so the check fails closed rather than
%% read such a type as a built-in one.
every_type_declared(Interfaces, Env) ->
    Undeclared = [QualifiedName
                  || #interface{types = InterfaceTypes, values = Values, aliases = Aliases}
                         <- Interfaces,
                     Bodies <- [[Body || #alias_info{body = Body} <- maps:values(Aliases)]],
                     QualifiedName <- lists:usort(type_names({maps:values(Values),
                                                              maps:values(InterfaceTypes),
                                                              Bodies},
                                                             [])),
                     described_type(QualifiedName, Env) =:= undefined],
    case Undeclared of
        [] -> ok;
        [QualifiedName | _] ->
            erlang:error({interface_names_undeclared_type, ern_namespace:text(QualifiedName)})
    end.

type_names({tcon, QualifiedName, Args}, Acc) when is_list(QualifiedName) ->
    type_names(Args, [QualifiedName | Acc]);
type_names(Term, Acc) when is_tuple(Term) ->
    type_names(tuple_to_list(Term), Acc);
type_names(Term, Acc) when is_map(Term) ->
    type_names(maps:to_list(Term), Acc);
type_names([Head | Tail], Acc) ->
    type_names(Tail, type_names(Head, Acc));
type_names(_, Acc) ->
    Acc.

%% Report §4.4: the type's info, and so the compiled interface, marks an
%% abstract type, whose constructor lookup_constructor refuses from another
%% module, and what each type derives, by which another module compares an
%% abstract type (§3.10).
mark_abstract(Declarations, #env{local_types = LocalTypes, types = Types} = Env) ->
    Mark = fun(Declaration, Acc) ->
                   case derivable(Declaration) of
                       {#type_declaration{name = Name, derives = Derives}, _} ->
                           Marked = fun(TypeInfo) ->
                                            TypeInfo#type_info{
                                              abstract = is_record(Declaration,
                                                                   abstract_declaration),
                                              derives = derived_word(Derives)}
                                    end,
                           maps:update_with(maps:get(Name, LocalTypes), Marked, Acc);
                       {none, _} ->
                           Acc
                   end
           end,
    Env#env{types = lists:foldl(Mark, Types, Declarations)}.

derived_word({Word, _}) -> Word;
derived_word(undefined) -> undefined.

%% Report §11.1, §11.2: an environment with the interfaces given added,
%% each one's names, types and positions taking the place of what it held of
%% that module: what a module's code is linked through once the modules it
%% names are compiled, the build's emit of a module after those its forms
%% reference (ern_build), and the shell's load of a compiled module beside
%% another unit of its name (ern_compile:from_compiled/7).
-spec with_interfaces([#interface{}], env()) -> env().
with_interfaces(Interfaces, Env) ->
    lists:foldl(fun add_interface/2, Env, Interfaces).

add_interface(#interface{namespace = Namespace, types = InterfaceTypes, values = Values,
                         lets = Lets, private_types = PrivateTypes, back_end = BackEnd,
                         private_values = PrivateValues, params = Params, aliases = Aliases,
                         private_names = PrivateNames},
              #env{types = Types, globals = Globals} = Env) ->
    Constructors = maps:fold(fun(_, #type_info{constructors = TypeConstructors}, Acc) ->
                                 add_constructors(TypeConstructors, Acc)
                             end, Env#env.constructors, InterfaceTypes),
    Env#env{types = maps:merge(Types, InterfaceTypes), globals = maps:merge(Globals, Values),
            constructors = Constructors,
            private_types = maps:merge(Env#env.private_types, PrivateTypes),
            private_values = maps:merge(Env#env.private_values, PrivateValues),
            aliases = maps:merge(Env#env.aliases, Aliases),
            private_names = maps:merge(Env#env.private_names, PrivateNames),
            declared_params = maps:merge(maps:without(maps:keys(Values),
                                                      Env#env.declared_params), Params),
            lets = maps:merge(maps:without(maps:keys(Values), Env#env.lets),
                              maps:from_list([{QualifiedName, true} || QualifiedName <- Lets])),
            %% each name's facts replaced whole, so that a value of the
            %% module given, a reload's version among them, holds no fact
            %% it held before that the interface does not carry now
            back_end = maps:merge(maps:without(maps:keys(Values), Env#env.back_end),
                                  honored(Namespace, BackEnd, Env)),
            modules = (Env#env.modules)#{Namespace => true}}.

%% Report §11.1, §4.2: an interface's back-end facts, with their shims
%% where it is the standard library's, a namespace no other module may
%% take: the library's interfaces the prelude's environment holds
%% (prelude_env/0), and every interface while the library's own source
%% root builds, its installed copy set aside, when the only modules are its
%% own; none of any other, so that no compiled form claims a host function
%% a dependent calls with no check of what it returns.
honored(Namespace, BackEnd, Env) ->
    case lists:all(fun(#back_end{shim = Shim}) -> Shim =:= none end, maps:values(BackEnd))
         orelse is_provided(hd(Namespace), Env) orelse ern_prelude:stdlib_directory() =:= none of
        true -> BackEnd;
        false -> maps:map(fun(_, Facts) -> Facts#back_end{shim = none} end, BackEnd)
    end.

add_type(#env{types = Types, constructors = Known} = Env,
         #type_info{qualified_name = QualifiedName, constructors = Constructors} = TypeInfo) ->
    Env#env{types = Types#{QualifiedName => TypeInfo},
            constructors = add_constructors(Constructors, Known)}.

%% Constructors by their qualified names, added to Known.
add_constructors(ConstructorInfos, Known) ->
    lists:foldl(fun(#constructor_info{qualified_name = QualifiedName} = ConstructorInfo, Acc) ->
                    Acc#{QualifiedName => ConstructorInfo}
                end, Known, ConstructorInfos).

%% A signature from the prelude tables: every annotation variable is
%% generalized. An effect variable that also occurs in a value position, as
%% `self`'s does, ranges over types alone (report §3.9), which each
%% instance marks (ern_types:instance/2).
signature_scheme(Syntax, Env) ->
    TypeState1 = ern_types:enter(Env#env.type_state),
    {Type, AnnotationVariables, TypeState2} =
        annotation_type(Syntax, #{}, Env#env{type_state = TypeState1}),
    Substituted = ern_types:substitute(Type, TypeState2),
    TypeState3 = ern_types:leave(TypeState2),
    Kept = [Id || {tvar, Id} <- maps:values(AnnotationVariables)],
    {Scheme, TypeState4} = ern_types:generalize(Substituted, Kept, TypeState3),
    {Scheme, Env#env{type_state = TypeState4}}.

%%
%% Annotations: syntactic types to semantic types. AnnotationVariables maps
%% annotation variable names to type variables shared across one signature.
%%

annotation_type(undefined, AnnotationVariables, Env) ->
    {none, AnnotationVariables, Env#env.type_state};
annotation_type(#t_var{span = Span, name = Name, equality = true}, _, _) ->
    %% report §4.7: the mark stands in a foreign function's parameters
    %% alone, which signature_shape takes off before it comes here, and the
    %% compiler infers it anywhere else
    {ErrorCode, Message, Help} = ern_ast:mark_refusal(plain, Name),
    fail(Span, ErrorCode, Message, [], Help);
annotation_type(#t_var{name = Name}, AnnotationVariables, Env) ->
    case AnnotationVariables of
        #{Name := Variable} -> {Variable, AnnotationVariables, Env#env.type_state};
        _ ->
            {Variable, TypeState} = ern_types:fresh_named(Name, Env#env.type_state),
            {Variable, AnnotationVariables#{Name => Variable}, TypeState}
    end;
annotation_type(#t_named{span = Span, namespace = Namespace, name = Name, args = Args},
                AnnotationVariables, Env) ->
    case lookup_type_name(Span, Namespace, Name, Env) of
        {alias, QualifiedName, AliasInfo} ->
            alias_type(Span, QualifiedName, AliasInfo, Args, AnnotationVariables, Env);
        {QualifiedName, Arity} ->
            arity(Span, QualifiedName, Arity, Args, Env),
            {ArgTypes, AnnotationVariables1, TypeState} =
                annotation_types(Args, AnnotationVariables, Env),
            Type = {tcon, QualifiedName, ArgTypes},
            {Type, AnnotationVariables1, keys_restricted(Type, Env#env{type_state = TypeState})}
    end;
annotation_type(#t_tuple{elements = Elements}, AnnotationVariables, Env) ->
    {Types, AnnotationVariables1, TypeState} = annotation_types(Elements, AnnotationVariables, Env),
    {{ttuple, Types}, AnnotationVariables1, TypeState};
annotation_type(#t_fn{params = Params, result_type = Result, effect = Effect},
                AnnotationVariables, Env) ->
    {ParamTypes, AnnotationVariables1, TypeState1} =
        annotation_types(Params, AnnotationVariables, Env),
    {ResultType, AnnotationVariables2, TypeState2} =
        annotation_type(Result, AnnotationVariables1, Env#env{type_state = TypeState1}),
    {EffectType, AnnotationVariables3, TypeState3} =
        annotation_type(Effect, AnnotationVariables2, Env#env{type_state = TypeState2}),
    {{tfn, ParamTypes, EffectType, ResultType}, AnnotationVariables3, TypeState3}.

%% Report §11.5: a type or an alias written with another number of
%% arguments than it has parameters is refused at its name, printed as the
%% module's scope prints it.
arity(Span, QualifiedName, Arity, Args, #env{type_state = TypeState}) ->
    length(Args) =:= Arity orelse
        fail(Span, 'type-argument-count', io_lib:format("~s takes ~B type argument~s, not ~B",
                                 [ern_types:type_name_text(QualifiedName, TypeState), Arity,
                                  plural(Arity), length(Args)])).

%% Report §3.12: an alias written as a type is its expansion, its body with
%% each argument in its parameter's place. An alias whose declaration has
%% an error stands for a type a use draws no error of its own from (§11.5).
alias_type(Span, QualifiedName, #alias_info{params = Params, body = Body}, Args,
           AnnotationVariables, Env) ->
    arity(Span, QualifiedName, length(Params), Args, Env),
    {ArgTypes, AnnotationVariables1, TypeState} = annotation_types(Args, AnnotationVariables, Env),
    case Body of
        failed ->
            {Variable, TypeState1} = ern_types:fresh(TypeState),
            {Variable, AnnotationVariables1, ern_types:unknown_marked(Variable, TypeState1)};
        _ ->
            Expansion = expansion(Params, Body, ArgTypes),
            {Expansion, AnnotationVariables1,
             keys_restricted(Expansion, Env#env{type_state = TypeState})}
    end.

%% Report §3.12: an alias's body with each of its parameters' variables
%% replaced by its argument.
-spec expansion([ern_types:type()], ern_types:type(), [ern_types:type()]) -> ern_types:type().
expansion(Params, Body, Args) ->
    ern_types:replace_variables(Body, maps:from_list(lists:zip([Id || {tvar, Id} <- Params],
                                                               Args))).

%% Report §3.10, §4.7, §9.2: a parameter declared `k=` puts the equality
%% restriction on every variable of its argument, wherever the type is
%% written, an alias's expansion among them (§3.12); an argument that holds
%% a function or an address is refused at the type's first operation, not
%% here.
keys_restricted({tcon, QualifiedName, Args}, Env) ->
    TypeState = keys_restricted_all(Args, Env),
    Keys = case lookup_type(QualifiedName, Env) of
               #type_info{equality = [_ | _] = Equality} ->
                   [Arg || {Arg, true} <- lists:zip(Args, Equality)];
               _ -> []
           end,
    Restricted = [{tvar, Id} || Key <- Keys,
                                lacks_equality(Key, Env#env{type_state = TypeState}) =:= false,
                                Id <- ern_types:free_variables(Key, TypeState)],
    lists:foldl(fun(Type, Acc) -> ern_types:add_restriction(Type, equality, Acc) end, TypeState,
                Restricted);
keys_restricted({ttuple, Elements}, Env) ->
    keys_restricted_all(Elements, Env);
keys_restricted({tfn, Params, Effect, Result}, Env) ->
    keys_restricted_all([Effect, Result | Params], Env);
keys_restricted(_, #env{type_state = TypeState}) ->
    TypeState.

keys_restricted_all(Types, Env) ->
    lists:foldl(fun(Type, TypeState) -> keys_restricted(Type, Env#env{type_state = TypeState}) end,
                Env#env.type_state, Types).

annotation_types(Syntaxes, AnnotationVariables, Env) ->
    Step = fun(Syntax, {Acc, TypeStateAcc}) ->
               {Type, Acc1, TypeStateAcc1} =
                   annotation_type(Syntax, Acc, Env#env{type_state = TypeStateAcc}),
               {Type, {Acc1, TypeStateAcc1}}
           end,
    {Types, {AnnotationVariables1, TypeState}} =
        lists:mapfoldl(Step, {AnnotationVariables, Env#env.type_state}, Syntaxes),
    {Types, AnnotationVariables1, TypeState}.

%% Report §4.2, §3.12: the type or the alias a type name names, a type by
%% its qualified name and the number of its parameters, an alias as {alias,
%% QualifiedName, #alias_info{}}: unqualified, the module's own, then the
%% session's at the prompt, then the prelude's. Report §11.5: one that
%% names none of them has the help that names the nearest of them, or the
%% type a `use` of its name reaches (used_type_help/2).
lookup_type_name(Span, [], Name, #env{types = Types} = Env) ->
    case own_type_name(Name, Env) of
        {ok, QualifiedName} ->
            type_or_alias(QualifiedName, Env);
        error ->
            case Types of
                #{[Name] := #type_info{params = Params}} -> {[Name], length(Params)};
                _ -> fail(Span, 'unknown-name', "unknown type " ++ atom_to_list(Name), [],
                          used_type_help(Name, Env))
            end
    end;
lookup_type_name(Span, ['Prelude'], Name, #env{types = Types} = Env) ->
    %% report §4.2: `Prelude.T` is the prelude's T, where the module hides it
    case Types of
        #{[Name] := #type_info{params = Params}} ->
            hidden(Span, [Name], is_prelude_hidden("type", Name, Env)),
            {[Name], length(Params)};
        _ ->
            unknown(Span, "type", ['Prelude', Name], Env)
    end;
lookup_type_name(Span, ['Prelude' | _] = Namespace, Name, _Env) ->
    prelude_one(Span, Namespace, Name);
lookup_type_name(Span, Namespace, Name, #env{types = Types, aliases = Aliases} = Env) ->
    ernest_qualified(Span, "type", Namespace, Name, Env),
    QualifiedName = Namespace ++ [Name],
    case {Types, Aliases} of
        {#{QualifiedName := #type_info{params = Params}}, _} -> {QualifiedName, length(Params)};
        {_, #{QualifiedName := AliasInfo}} -> {alias, QualifiedName, AliasInfo};
        _ -> unknown_type(Span, QualifiedName, Env)
    end.

%% The qualified name of the type or the alias an unqualified type name
%% names in the module or, at the prompt, in the session, or error.
own_type_name(Name, #env{local_types = LocalTypes, local_aliases = LocalAliases} = Env) ->
    case {LocalTypes, LocalAliases} of
        {#{Name := QualifiedName}, _} -> {ok, QualifiedName};
        {_, #{Name := QualifiedName}} -> {ok, QualifiedName};
        _ -> session_name(types, Name, Env)
    end.

type_or_alias(QualifiedName, #env{types = Types, aliases = Aliases}) ->
    case Aliases of
        #{QualifiedName := AliasInfo} -> {alias, QualifiedName, AliasInfo};
        _ -> {QualifiedName, length((maps:get(QualifiedName, Types))#type_info.params)}
    end.

%% The alias an unqualified name names in the module or the session, where
%% it names one, or error.
own_alias(Name, #env{aliases = Aliases} = Env) ->
    case own_type_name(Name, Env) of
        {ok, QualifiedName} when is_map_key(QualifiedName, Aliases) ->
            {ok, maps:get(QualifiedName, Aliases)};
        _ ->
            error
    end.

%% Report §4.2, §11.5: a qualified type nothing declares is unknown, its
%% namespace one the shell may offer to load; a type or an alias another
%% module keeps private, which that module's interface carries whole since
%% an exported declaration names it (§11.1) or carries by its name alone,
%% is refused as private, with the help that writes its declaration's
%% export, `export foreign type` for a foreign type.
-spec unknown_type(ern_diagnostic:span(), [atom()], env()) -> no_return().
unknown_type(Span, QualifiedName, #env{private_types = PrivateTypes,
                                        private_names = PrivateNames} = Env) ->
    Module = lists:droplast(QualifiedName),
    Private = case {maps:get(QualifiedName, PrivateTypes, none),
                    maps:get({type, QualifiedName}, PrivateNames, none)} of
                  {#type_info{} = TypeInfo, _} -> {"a type", type_keyword(TypeInfo)};
                  {none, foreign} -> {"a type", "foreign type"};
                  {none, type} -> {"a type", "type"};
                  {none, alias} -> {"an alias", "type alias"};
                  {none, none} -> none
              end,
    case Private of
        {Kind, Keyword} ->
            fail(Span, 'private-name',
                 ern_namespace:text(QualifiedName) ++ " is " ++ Kind ++ " "
                 ++ ern_namespace:text(Module) ++ " keeps private", [],
                 export_help(Keyword, QualifiedName, Module));
        none ->
            unknown(Span, "type", QualifiedName, Env)
    end.

%% Report §11.5: the keyword that exports a type, `foreign type` for a
%% foreign type's declaration.
type_keyword(#type_info{foreign = true}) -> "foreign type";
type_keyword(#type_info{}) -> "type".

%% Report §11.5: the help of a refused private name writes its export in
%% the module that declares it, `export fn start` in Plain.
export_help(Keyword, QualifiedName, Module) ->
    "`export " ++ Keyword ++ " " ++ ern_namespace:text(lists:nthtail(length(Module), QualifiedName))
    ++ "` in " ++ ern_namespace:text(Module) ++ " exports it".

-spec lookup_type([atom()], env()) -> #type_info{} | undefined.
lookup_type(QualifiedName, #env{types = Types}) -> maps:get(QualifiedName, Types, undefined).

%% Report §11.1, Appendix H: the hash of another module's definition, which
%% its interface holds, `foreign` for its foreign declaration, or undefined
%% where the modules given hold none of that name.
-spec identity([atom()], env()) -> binary() | foreign | undefined.
identity(QualifiedName, Env) ->
    (facts(QualifiedName, Env))#back_end.identity.

%% Report §11.1: the namespace of the module that declares another module's
%% function, a definition's or a foreign function's, its qualified name's
%% (Appendix H), and its position in that module's unit, which its
%% interface holds; undefined where the modules given declare none of that
%% name.
-spec position([atom()], env()) -> {[atom()], pos_integer()} | undefined.
position(QualifiedName, Env) ->
    case (facts(QualifiedName, Env))#back_end.position of
        undefined -> undefined;
        Number -> {lists:droplast(QualifiedName), Number}
    end.

%% Report §8.7, §11.1: the reach of another module's function, the bindings
%% and the foreign declarations it names transitively, which its interface
%% holds; empty where it names none.
-spec reach([atom()], env()) -> ern_canonical:reach().
reach(QualifiedName, Env) ->
    (facts(QualifiedName, Env))#back_end.reach.

%% Report §11.1: the value of another module's binding whose initializer is
%% a ground term, which its interface holds, or none.
-spec ground_term([atom()], env()) -> {term, term()} | none.
ground_term(QualifiedName, Env) ->
    (facts(QualifiedName, Env))#back_end.term.

%% Report §11.1: the host's module and function a foreign declaration of
%% the standard library's names, which its interface holds, or none for
%% any other value.
-spec shim([atom()], env()) -> {module(), atom()} | none.
shim(QualifiedName, Env) ->
    (facts(QualifiedName, Env))#back_end.shim.

%% The back end's facts of another module's definition or foreign
%% declaration, each at its default where the modules given hold none.
facts(QualifiedName, #env{back_end = BackEnd}) ->
    maps:get(QualifiedName, BackEnd, #back_end{}).

%% A value's scheme by its qualified name, of a module given or the
%% prelude, or undefined.
-spec global_scheme([atom()], env()) -> #scheme{} | undefined.
global_scheme(QualifiedName, #env{globals = Globals}) ->
    maps:get(QualifiedName, Globals, undefined).

%% Report §4.2: whether a namespace's first segment is one the toolchain
%% provides, the prelude's or the standard library's.
-spec is_provided(atom(), env()) -> boolean().
is_provided(Name, #env{provided = Provided}) ->
    lists:member(Name, Provided).

%% Report §8.4, §11.1, Appendix E.1: a type as a value of it is described,
%% printed or checked: one in scope, or a private type of another module
%% that its exported declarations name, which its interface carries.
-spec described_type([atom()], env()) -> #type_info{} | undefined.
described_type(QualifiedName, #env{types = Types, private_types = PrivateTypes}) ->
    case Types of
        #{QualifiedName := TypeInfo} -> TypeInfo;
        _ -> maps:get(QualifiedName, PrivateTypes, undefined)
    end.

%%
%% Type declarations
%%

%% The module's types, foreign types and aliases declared, the errors found
%% in them, and Failed, by name, the types with a field whose type has an
%% error, which is left unknown (report §11.5).
declare_types(Declarations, Env1) ->
    TypeDeclarations = [TypeDeclaration || Declaration <- Declarations,
                                           TypeDeclaration <- type_declaration_of(Declaration)],
    AliasDeclarations = [Declaration || #alias_declaration{} = Declaration <- Declarations],
    %% pass one: names and arities, so recursive references resolve
    Env2 = lists:foldl(fun declare_type_name/2, Env1, TypeDeclarations),
    Env3 = lists:foldl(fun declare_foreign_type/2, Env2,
                       [Declaration || #foreign_type_declaration{} = Declaration <- Declarations]),
    %% report §3.12: the aliases' names, then their bodies, each after the
    %% aliases it names, so that a type's fields read each one's expansion
    Named = lists:foldl(fun declare_alias_name/2, Env3, AliasDeclarations),
    alias_errors(AliasDeclarations),
    {WithAliases, AliasDiagnostics} = declare_aliases(AliasDeclarations, Named),
    %% pass two: constructors, a type of a recursive group named at another
    %% number of arguments than it takes helped by the group
    Groups = recursive_groups(TypeDeclarations, WithAliases),
    {Env4, Diagnostics, Failed} =
        lists:foldl(fun(TypeDeclaration, Acc) ->
                        constructors_declared(TypeDeclaration, Groups, Acc)
                    end, {WithAliases, AliasDiagnostics, #{}}, TypeDeclarations),
    %% pass three: each recursive group's types named at their parameters,
    %% over the declarations whose constructors declared with no error, so
    %% every name resolves
    GroupDiagnostics = check_recursive_groups([TypeDeclaration
                                               || #type_declaration{name = Name} = TypeDeclaration
                                                      <- TypeDeclarations,
                                                  not is_map_key(Name, Failed)], Env4),
    {Env4, Diagnostics ++ GroupDiagnostics, Failed}.

%% Report §3.12, §4.2: an alias's name, which the module's type names share,
%% and its parameters, distinct as a type's are.
declare_alias_name(#alias_declaration{name_span = NameSpan, name = Name, params = Params,
                                      param_spans = ParamSpans, body = Body}, Env) ->
    not_prelude(NameSpan, Name, "an alias"),
    distinct_parameters(Name, Params, ParamSpans),
    Env#env{local_aliases = (Env#env.local_aliases)#{Name => Env#env.namespace ++ [Name]},
            alias_bodies = (Env#env.alias_bodies)#{Name => {Params, Body}}}.

%% Report §3.12, §11.5: an alias's parameter its body does not name, and an
%% alias that names itself, are errors of what the module declares, each
%% reported alone, the first in source order: a parameter at the
%% parameter, and a cycle at the first of its aliases in source order, at
%% the name in its body that leads into the cycle.
alias_errors(AliasDeclarations) ->
    Names = [Name || #alias_declaration{name = Name} <- AliasDeclarations],
    Graph = digraph:new(),
    try
        lists:foreach(fun(Name) -> digraph:add_vertex(Graph, Name) end, Names),
        lists:foreach(fun(#alias_declaration{name = Name, body = Body}) ->
                          [digraph:add_edge(Graph, Name, Named)
                           || #t_named{namespace = [], name = Named} <- named_nodes(Body),
                              lists:member(Named, Names)]
                      end, AliasDeclarations),
        Cyclic = lists:append(digraph_utils:cyclic_strong_components(Graph)),
        lists:foreach(fun(AliasDeclaration) ->
                          unnamed_parameter(AliasDeclaration),
                          alias_cycle(AliasDeclaration, Cyclic, Graph)
                      end, AliasDeclarations)
    after
        digraph:delete(Graph)
    end.

unnamed_parameter(#alias_declaration{name = Name, params = Params, param_spans = ParamSpans,
                                     body = Body}) ->
    Written = [Variable || #t_var{name = Variable} <- variable_nodes(Body)],
    case [{Param, Span} || {Param, Span} <- lists:zip(Params, ParamSpans),
                           not lists:member(Param, Written)] of
        [] ->
            ok;
        [{Param, Span} | _] ->
            fail(Span, 'unused-alias-parameter',
                 "the parameter " ++ atom_to_list(Param) ++ " of " ++ atom_to_list(Name)
                 ++ " occurs nowhere in its body", [],
                 "a parameter that only tells two types apart is a type's, `"
                 ++ held_text(Name, Params, Body) ++ "`")
    end.

alias_cycle(#alias_declaration{name = Name, params = Params, body = Body}, Cyclic, Graph) ->
    case lists:member(Name, Cyclic) of
        false ->
            ok;
        true ->
            %% the first name in the body that leads back to the alias, and
            %% the aliases between, in the cycle's order
            [{Node, Through} | _] =
                [{Node, Through}
                 || #t_named{namespace = [], name = Named} = Node <- in_source_order(Body),
                    Through <- [cycle_through(Named, Name, Graph)], Through =/= none],
            Message = case Through of
                          [] -> "the alias " ++ atom_to_list(Name) ++ " names itself";
                          _ -> "the alias " ++ atom_to_list(Name) ++ " names itself through "
                                   ++ listed_names(Through)
                      end,
            fail(ern_ast:span(Node), 'recursive-alias', Message, [],
                 "a type that holds itself has a constructor, `" ++ held_text(Name, Params, Body)
                 ++ "`")
    end.

%% The aliases from Named back to Name, Name left out, or none where Named
%% leads to no cycle through Name.
cycle_through(Name, Name, _Graph) ->
    [];
cycle_through(Named, Name, Graph) ->
    case digraph:get_short_path(Graph, Named, Name) of
        false -> none;
        Path -> lists:droplast(Path)
    end.

%% Names listed as a message lists them, `B`, `B and C`, `B, C and D`.
listed_names([Name]) ->
    atom_to_list(Name);
listed_names(Names) ->
    lists:flatten(lists:join(", ", [atom_to_list(Name) || Name <- lists:droplast(Names)]))
        ++ " and " ++ atom_to_list(lists:last(Names)).

%% Report §3.12, §11.5: an alias written as a type whose one constructor
%% holds its body, `type Tree = Tree(List(Tree))`.
held_text(Name, Params, Body) ->
    "type " ++ head_text(Name, Params) ++ " = " ++ atom_to_list(Name) ++ "("
        ++ ern_ast:type_text(Body, written) ++ ")".

%% The named types an annotation holds, in the order they are written.
in_source_order(Annotation) ->
    [Node || {_, Node} <- lists:sort([{start_of(ern_ast:span(Node)), Node}
                                       || Node <- named_nodes(Annotation)])].

start_of(Span) ->
    {Line, Column, _} = ern_diagnostic:span(Span),
    {Line, Column}.

%% Report §3.12: the module's aliases' bodies, each after the aliases it
%% names, which alias_errors/1 has found to name none in a cycle. An error
%% in a body is collected, and the alias holds no expansion, so that its
%% uses draw no error of their own (§11.5); so does an alias whose body
%% names such an alias.
%%
%% An alias of the same name an interface the checker holds carries, an
%% earlier version's of a declaration of the session's compiled again
%% (§11.2), is declared anew.
declare_aliases(AliasDeclarations, #env{namespace = Namespace, aliases = Held} = Env) ->
    ByName = #{Name => AliasDeclaration
               || #alias_declaration{name = Name} = AliasDeclaration <- AliasDeclarations},
    Fresh = Env#env{aliases = maps:without([Namespace ++ [Name] || Name := _ <- ByName], Held)},
    lists:foldl(fun(#alias_declaration{name = Name}, Acc) -> declare_alias(Name, ByName, Acc) end,
                {Fresh, []}, AliasDeclarations).

declare_alias(Name, ByName, {#env{namespace = Namespace, aliases = Aliases} = Env, Found} = Acc) ->
    QualifiedName = Namespace ++ [Name],
    case is_map_key(QualifiedName, Aliases) of
        true ->
            Acc;
        false ->
            #alias_declaration{params = Params, body = Body} = maps:get(Name, ByName),
            Before = lists:foldl(fun(#t_named{namespace = [], name = Named}, BeforeAcc)
                                       when is_map_key(Named, ByName) ->
                                         declare_alias(Named, ByName, BeforeAcc);
                                    (_, BeforeAcc) ->
                                         BeforeAcc
                                 end, {Env, Found}, named_nodes(Body)),
            alias_body(QualifiedName, Params, Body, Before)
    end.

alias_body(QualifiedName, Params, Body, {Env, Found}) ->
    {Variables, Env1} = parameter_variables(Params, Env),
    AnnotationVariables = maps:from_list(lists:zip(Params, Variables)),
    AliasInfo = #alias_info{qualified_name = QualifiedName, params = Variables,
                            param_names = Params},
    try declared_field_type(Body, {alias, lists:last(QualifiedName), Params}, AnnotationVariables,
                            Env1) of
        {Type, #env{type_state = TypeState} = Env2} ->
            Expansion = case ern_types:is_unknown(Type, TypeState) of
                            true -> failed;
                            false -> Type
                        end,
            {add_alias(Env2, AliasInfo#alias_info{body = Expansion}), Found}
    catch
        throw:{type_error, #diagnostic{} = Diagnostic} ->
            {add_alias(Env1, AliasInfo#alias_info{body = failed}), [Diagnostic | Found]}
    end.

add_alias(#env{aliases = Aliases} = Env, #alias_info{qualified_name = QualifiedName} = AliasInfo) ->
    Env#env{aliases = Aliases#{QualifiedName => AliasInfo}}.

%% Report §3.9: within a recursive group of the module's types, a type of
%% the group is named in the group's fields at type variables that are
%% parameters of the type declared, and at nothing else, so that every
%% type can be walked: a walker of `Deeper(Nest(List(a)))` would call
%% itself at `Nest(List(a))`, then at `Nest(List(List(a)))`, without end.
%% The groups are recursive_groups/2's, over the declarations whose
%% constructors declared.
check_recursive_groups(TypeDeclarations, #env{local_types = LocalTypes} = Env) ->
    Declared = [{maps:get(Name, LocalTypes), TypeDeclaration}
                || #type_declaration{name = Name} = TypeDeclaration <- TypeDeclarations],
    lists:append([[Diagnostic || QualifiedName <- Group,
                                 {_, TypeDeclaration} <-
                                     [lists:keyfind(QualifiedName, 1, Declared)],
                                 Diagnostic <- group_named(TypeDeclaration, Group, Env)]
                  || Group <- recursive_groups(TypeDeclarations, Env)]).

%% Report §3.9: the recursive groups of the module's types TypeDeclarations,
%% each the qualified names of the types of a cyclic strong component over
%% the names in their fields, a name that names no type passed over, as
%% the check refuses them (check_recursive_groups/2) and as the help of a
%% type of a group named at another number of arguments than it takes
%% reads them before the constructors are (group_arity/4).
recursive_groups(TypeDeclarations, #env{local_types = LocalTypes} = Env) ->
    Declared = [{maps:get(Name, LocalTypes), TypeDeclaration}
                || #type_declaration{name = Name} = TypeDeclaration <- TypeDeclarations],
    Graph = digraph:new(),
    lists:foreach(fun({QualifiedName, _}) -> digraph:add_vertex(Graph, QualifiedName) end,
                  Declared),
    lists:foreach(fun({QualifiedName, TypeDeclaration}) ->
                      [digraph:add_edge(Graph, QualifiedName, Named)
                       || Named <- named_types_of(TypeDeclaration, Env),
                          lists:keymember(Named, 1, Declared)]
                  end, Declared),
    Groups = digraph_utils:cyclic_strong_components(Graph),
    digraph:delete(Graph),
    Groups.

%% The types a declaration's fields name, by qualified name, each once, an
%% alias's those of its expansion (report §3.12).
named_types_of(#type_declaration{constructors = Constructors}, Env) ->
    lists:usort([Named || #constructor{fields = Fields} <- Constructors,
                          Annotation <- field_annotations(Fields),
                          Node <- named_nodes(Annotation),
                          Named <- names_through(Node, Env)]).

names_through(#t_named{span = Span, namespace = Namespace, name = Name}, Env) ->
    try lookup_type_name(Span, Namespace, Name, Env) of
        {alias, _, #alias_info{body = failed}} -> [];
        {alias, _, #alias_info{body = Body}} -> type_names(Body, []);
        {QualifiedName, _} -> [QualifiedName]
    catch
        throw:{type_error, _} -> []
    end.

%% The diagnostic of the first name of a group's type at other than the
%% declaring type's parameters in the declaration's fields, if any.
group_named(#type_declaration{name = Name, params = Params, constructors = Constructors},
            Group, Env) ->
    try
        lists:foreach(fun(Annotation) -> at_parameters(Annotation, Name, Params, Group, Env) end,
                      [Annotation || #constructor{fields = Fields} <- Constructors,
                                     Annotation <- field_annotations(Fields)]),
        []
    catch
        throw:{type_error, #diagnostic{} = Diagnostic} -> [Diagnostic]
    end.

at_parameters(#t_named{span = Span, namespace = Namespace, name = Named} = Annotation, Declaring,
              Params, Group, Env) ->
    case lookup_type_name(Span, Namespace, Named, Env) of
        {alias, _, _} -> through_alias(Annotation, Declaring, Params, Group, Env);
        {QualifiedName, _} ->
            at_parameters(QualifiedName, Annotation, Declaring, Params, Group, Env)
    end;
at_parameters(#t_tuple{elements = Elements}, Declaring, Params, Group, Env) ->
    lists:foreach(fun(Element) -> at_parameters(Element, Declaring, Params, Group, Env) end,
                  Elements);
at_parameters(#t_fn{params = FnParams, result_type = Result, effect = Effect}, Declaring, Params,
              Group, Env) ->
    lists:foreach(fun(Part) -> at_parameters(Part, Declaring, Params, Group, Env) end,
                  [Part || Part <- [Result, Effect | FnParams], Part =/= undefined]);
at_parameters(_, _, _, _, _) ->
    ok.

%% Report §3.12, §11.5: a type of a recursive group named through an alias,
%% at its arguments, and in the module's own alias's body with its arguments
%% in its parameters' places, where one found in the body is refused at the
%% alias as written and labels the name in the body.
through_alias(#t_named{name = Named, args = Args} = Annotation, Declaring, Params, Group,
              #env{alias_bodies = Bodies} = Env) ->
    lists:foreach(fun(Arg) -> at_parameters(Arg, Declaring, Params, Group, Env) end, Args),
    case Bodies of
        #{Named := {AliasParams, Body}} when Annotation#t_named.namespace =:= [] ->
            Arguments = maps:from_list(lists:zip(AliasParams, Args)),
            try
                at_parameters(substituted(Body, Arguments), Declaring, Params, Group, Env)
            catch
                throw:{type_error, #diagnostic{span = Found, labels = Labels} = Diagnostic} ->
                    case is_within(Found, ern_diagnostic:span(ern_ast:span(Body))) of
                        true ->
                            Label = [{Found, "named here, in the body of " ++ atom_to_list(Named)}
                                     || Labels =:= []],
                            throw({type_error,
                                   Diagnostic#diagnostic{
                                     span = ern_diagnostic:span(ern_ast:span(Annotation)),
                                     labels = Label ++ Labels}});
                        false ->
                            throw({type_error, Diagnostic})
                    end
            end;
        _ ->
            ok
    end.

%% A body as written with each of its parameters' variables replaced by
%% the argument Arguments gives it.
substituted(#t_var{name = Name} = Variable, Arguments) ->
    maps:get(Name, Arguments, Variable);
substituted(Node, Arguments) when is_tuple(Node) ->
    list_to_tuple(substituted(tuple_to_list(Node), Arguments));
substituted(Nodes, Arguments) when is_list(Nodes) ->
    [substituted(Node, Arguments) || Node <- Nodes];
substituted(Other, _) ->
    Other.

at_parameters(QualifiedName, #t_named{name = Named, args = Args} = Annotation, Declaring, Params,
              Group, Env) ->
    case lists:member(QualifiedName, Group) of
        true ->
            Where = case Named =:= Declaring of
                        true -> "its own fields";
                        false -> "the fields of " ++ atom_to_list(Declaring)
                    end,
            Listed = fun(Names) ->
                             lists:flatten(lists:join(", ", [atom_to_list(Name) || Name <- Names]))
                     end,
            case [Arg || Arg <- Args, not is_parameter(Arg, Params)] of
                [] ->
                    %% the parameters, each in its place: named at them in
                    %% another order, a walk would call itself at another type
                    Written = [Name || #t_var{name = Name} <- Args],
                    Written =:= Params
                        orelse fail(ern_ast:span(Annotation), 'nonuniform-recursion',
                                    atom_to_list(Named) ++ " is named at "
                                    ++ arguments_text(Listed(Written), Written) ++ " in " ++ Where
                                    ++ ", and a type of a recursive group is named in its fields"
                                    " at the declaring type's parameters, each in its place, ("
                                    ++ Listed(Params) ++ ")", [],
                                    at_parameters_help(QualifiedName, Declaring, Params, undefined,
                                                       Listed, Env));
                [First | _] ->
                    {Type, _, TypeState} = annotation_type(First, #{}, Env),
                    fail(ern_ast:span(Annotation), 'nonuniform-recursion',
                         atom_to_list(Named) ++ " is named at " ++ ern_types:format(Type, TypeState)
                         ++ " in " ++ Where ++ ", and a type of a recursive group is named in its"
                         " fields at the declaring type's parameters alone", [],
                         at_parameters_help(QualifiedName, Declaring, Params, First, Listed, Env))
            end;
        false ->
            lists:foreach(fun(Arg) -> at_parameters(Arg, Declaring, Params, Group, Env) end, Args)
    end.

%% Report §11.5: the arguments a type is named at, as the message names
%% them: one alone, `b`, and several in parentheses, `(b, a)`.
arguments_text(Text, [_]) -> Text;
arguments_text(Text, _) -> "(" ++ Text ++ ")".

%% Report §11.5: the fix, the type named at the declaring type's parameters,
%% held in the type it was named at where that one takes it, `List(Nest(a))`
%% for `Nest(List(a))`; report §3.9: where the type named and the type
%% declaring it take different numbers of parameters, the declaration of
%% the one that takes fewer (group_help/2).
at_parameters_help(QualifiedName, Declaring, Params, First, Listed, Env) ->
    #type_info{param_names = NamedParams} = lookup_type(QualifiedName, Env),
    case length(NamedParams) =:= length(Params) of
        true -> at_parameters_help(lists:last(QualifiedName), Params, First, Listed);
        false -> group_help({lists:last(QualifiedName), NamedParams}, {Declaring, Params})
    end.

at_parameters_help(Named, Params, First, Listed) ->
    AtParameters = atom_to_list(Named) ++ "(" ++ Listed(Params) ++ ")",
    case First of
        #t_named{namespace = Namespace, name = Holder, args = [_]} ->
            HolderText = ern_namespace:text(Namespace ++ [Holder]),
            "write `" ++ AtParameters ++ "`, or `" ++ HolderText ++ "(" ++ AtParameters
            ++ ")` to hold it in a " ++ HolderText;
        _ ->
            "write `" ++ AtParameters ++ "`"
    end.

%% Report §3.9: the help of two types of a recursive group that take
%% different numbers of parameters, each with its parameters' names: the
%% declaration of the one that takes fewer, with its own parameters and
%% after them the other's from the first it lacks, its `=` written so that
%% it reads as no type with no constructor (§3.5), and where that names a
%% parameter twice, the two counts, the fewer first.
group_help({_, FirstParams} = First, {_, SecondParams} = Second)
  when length(FirstParams) > length(SecondParams) ->
    group_help(Second, First);
group_help({FewerName, FewerParams}, {OtherName, OtherParams}) ->
    Params = FewerParams ++ lists:nthtail(length(FewerParams), OtherParams),
    Same = "the types of a group take the same parameters: ",
    case length(lists:usort(Params)) =:= length(Params) of
        true ->
            Same ++ "declare `type " ++ atom_to_list(FewerName) ++ "("
                ++ lists:flatten(lists:join(", ", [atom_to_list(Param) || Param <- Params]))
                ++ ") = ...`";
        false ->
            Same ++ atom_to_list(FewerName) ++ " takes " ++ integer_to_list(length(FewerParams))
                ++ " and " ++ atom_to_list(OtherName) ++ " "
                ++ integer_to_list(length(OtherParams))
    end.

is_parameter(#t_var{name = Name}, Params) ->
    lists:member(Name, Params);
is_parameter(_, _) ->
    false.

declare_type_name(#type_declaration{name_span = NameSpan, name = Name, params = Params,
                                    param_spans = ParamSpans}, Env) ->
    not_prelude(NameSpan, Name),
    distinct_parameters(Name, Params, ParamSpans),
    QualifiedName = Env#env.namespace ++ [Name],
    {Variables, Env1} = parameter_variables(Params, Env),
    Added = add_type(Env1, #type_info{qualified_name = QualifiedName, params = Variables,
                                      param_names = Params}),
    Added#env{local_types = maps:put(Name, QualifiedName, Added#env.local_types)}.

%% A type variable for each of a type's parameters, which its constructors'
%% schemes are over.
parameter_variables(Params, #env{type_state = TypeState} = Env) ->
    {Variables, TypeState1} = lists:mapfoldl(fun(_, Acc) -> ern_types:fresh(Acc) end,
                                             TypeState, Params),
    {Variables, Env#env{type_state = TypeState1}}.

%% Report §4.7: a foreign type, whose parameters written `k=` require
%% equality.
declare_foreign_type(#foreign_type_declaration{name_span = NameSpan, name = Name,
                                               params = Params, param_spans = ParamSpans,
                                               equality = Equality},
                     Env) ->
    not_prelude(NameSpan, Name),
    distinct_parameters(Name, Params, ParamSpans),
    QualifiedName = Env#env.namespace ++ [Name],
    RequiresEquality = case lists:member(true, Equality) of
                           true -> Equality;
                           false -> []
                       end,
    {Variables, Env1} = parameter_variables(Params, Env),
    Added = add_type(Env1, #type_info{qualified_name = QualifiedName, params = Variables,
                                      param_names = Params, foreign = true,
                                      equality = RequiresEquality}),
    Added#env{local_types = maps:put(Name, QualifiedName, Added#env.local_types)}.

%% A type's constructors declared, the errors in its fields' types
%% collected, so that the module's other types are declared, and the type
%% added to Failed where it has one (declare_types/2).
constructors_declared(#type_declaration{name = Name} = TypeDeclaration, Groups,
                      {Env, Found, Failed}) ->
    case declare_constructors(TypeDeclaration, Env) of
        {Env1, []} ->
            {Env1, Found, Failed};
        {Env1, FieldDiagnostics} ->
            {Env1, [group_arity(Diagnostic, TypeDeclaration, Groups, Env)
                    || Diagnostic <- FieldDiagnostics] ++ Found, Failed#{Name => true}}
    end.

%% Every named type an annotation holds, itself among them.
named_nodes(Annotation) ->
    ern_ast:walk(fun(#t_named{} = Node, Acc) -> [Node | Acc];
                    (_, Acc) -> Acc
                 end, Annotation, []).

%% The qualified name a named type names, or none where it names no type,
%% an alias among what names none.
known_type_name(#t_named{span = Span, namespace = Namespace, name = Name}, Env) ->
    try lookup_type_name(Span, Namespace, Name, Env) of
        {alias, _, _} -> [];
        {QualifiedName, _} -> [QualifiedName]
    catch
        throw:{type_error, _} -> []
    end.

%% Report §3.9: Diagnostic, a type of a recursive group named in the
%% fields of TypeDeclaration, of the group too, with another number of
%% arguments than it takes, where the two take different numbers of
%% parameters, with the help that declares the one that takes fewer; any
%% other as it is.
group_arity(#diagnostic{span = Span, help = undefined} = Diagnostic,
            #type_declaration{name = Name, params = Params, constructors = Constructors},
            Groups, #env{local_types = LocalTypes} = Env) ->
    Declaring = maps:get(Name, LocalTypes),
    Helps = [group_help({lists:last(QualifiedName), NamedParams}, {Name, Params})
             || #constructor{fields = Fields} <- Constructors,
                Annotation <- field_annotations(Fields),
                #t_named{span = NodeSpan, args = Args} = Node <- named_nodes(Annotation),
                ern_diagnostic:span(NodeSpan) =:= Span,
                QualifiedName <- known_type_name(Node, Env),
                #type_info{param_names = NamedParams} <- [lookup_type(QualifiedName, Env)],
                length(Args) =/= length(NamedParams),
                length(NamedParams) =/= length(Params),
                lists:any(fun(Group) ->
                              lists:member(QualifiedName, Group)
                                  andalso lists:member(Declaring, Group)
                          end, Groups)],
    case Helps of
        [Help | _] -> Diagnostic#diagnostic{help = Help};
        [] -> Diagnostic
    end;
group_arity(Diagnostic, _TypeDeclaration, _Groups, _Env) ->
    Diagnostic.

%% Report §3.9: a type argument is a value position where its parameter
%% occurs in a value position of the type's fields, or in no field at all;
%% one of a built-in or foreign type always is. Report §3.10: a declared
%% type holds an argument whose parameter its fields hold, read as a value
%% position is, an abstract type of another module through the fields its
%% interface carries, and the private types they name (§11.1); `m` of
%% `Peer.Service(m)` it does not. The type state is given the types that
%% have a parameter that is not a value position, and those with one that
%% is not held.
param_state(#env{types = Types, private_types = PrivateTypes, type_state = TypeState}) ->
    IsValue = param_occurrences(Types, fun in_value/3, fun in_no_field/1),
    IsHeld = param_occurrences(maps:merge(PrivateTypes, Types), fun in_value/3,
                               fun(#type_info{params = Params}) -> [false || _ <- Params] end),
    HasFalse = fun(_, Flags) -> lists:member(false, Flags) end,
    ern_types:set_held_params(maps:filter(HasFalse, IsHeld),
                              ern_types:set_effect_params(maps:filter(HasFalse, IsValue),
                                                          TypeState)).

%% For each declared type with parameters, whether each parameter occurs in
%% its fields as Occurs says, or holds from the start as Given says. A
%% parameter may occur only as an argument of another type, or of its own,
%% so the occurrences are a least fixpoint over every declared type in
%% scope.
param_occurrences(Types, Occurs, Given) ->
    Declared = maps:from_list([{QualifiedName, TypeInfo}
                               || QualifiedName := #type_info{foreign = false,
                                                              params = [_ | _]} = TypeInfo
                                      <- Types]),
    param_fixpoint(Declared, Occurs, maps:map(fun(_, TypeInfo) -> Given(TypeInfo) end, Declared)).

%% Report §3.9: whether each of a type's parameters occurs in no field of
%% the type, `m` of `Peer.Service(m)`, which makes it a value position.
in_no_field(#type_info{params = Params} = TypeInfo) ->
    Fields = field_types(TypeInfo),
    [not lists:any(fun(FieldType) -> mentions(Id, FieldType) end, Fields)
     || {tvar, Id} <- Params].

%% The types of a type's fields, of every constructor.
field_types(#type_info{constructors = Constructors}) ->
    lists:append([FieldTypes
                  || #constructor_info{scheme = #scheme{type = Type}} <- Constructors,
                     {tfn, FieldTypes, _, _} <- [Type]]).

%% Does variable Id stand anywhere in the type, an effect among it?
mentions(Id, {tvar, Id}) ->
    true;
mentions(Id, {tcon, _, Args}) ->
    lists:any(fun(Arg) -> mentions(Id, Arg) end, Args);
mentions(Id, {ttuple, Elements}) ->
    lists:any(fun(Element) -> mentions(Id, Element) end, Elements);
mentions(Id, {tfn, Params, Effect, Result}) ->
    lists:any(fun(Part) -> mentions(Id, Part) end, [Effect, Result | Params]);
mentions(_, _) ->
    false.

param_fixpoint(Declared, Occurs, Occurring) ->
    Occurring1 = maps:map(fun(QualifiedName, TypeOccurring) ->
                              type_occurring(maps:get(QualifiedName, Declared), TypeOccurring,
                                             Occurs, Occurring)
                          end, Occurring),
    case Occurring1 =:= Occurring of
        true -> Occurring;
        false -> param_fixpoint(Declared, Occurs, Occurring1)
    end.

%% One step of the fixpoint for one type: a parameter occurs where it did,
%% or where Occurs finds it in a field.
type_occurring(#type_info{params = Params} = TypeInfo, TypeOccurring, Occurs, Occurring) ->
    Fields = field_types(TypeInfo),
    [Occurred orelse lists:any(fun(FieldType) -> Occurs(Id, FieldType, Occurring) end, Fields)
     || {Occurred, {tvar, Id}} <- lists:zip(TypeOccurring, Params)].

%% Does variable Id occur in a value position of the type, given which
%% parameters of the declared types are value positions so far?
in_value(Id, {tvar, Id}, _IsValue) ->
    true;
in_value(Id, {tcon, QualifiedName, Args}, IsValue) ->
    lists:any(fun(Arg) -> in_value(Id, Arg, IsValue) end,
              ern_types:args_in_value(QualifiedName, Args, IsValue));
in_value(Id, {ttuple, Elements}, IsValue) ->
    lists:any(fun(Element) -> in_value(Id, Element, IsValue) end, Elements);
in_value(Id, {tfn, Params, _, Result}, IsValue) ->
    lists:any(fun(Part) -> in_value(Id, Part, IsValue) end, [Result | Params]);
in_value(_, _, _) ->
    false.

type_declaration_of(#type_declaration{} = TypeDeclaration) -> [TypeDeclaration];
type_declaration_of(#abstract_declaration{declaration = TypeDeclaration}) -> [TypeDeclaration];
type_declaration_of(_) -> [].

%% Report §4.2: `Prelude.X` names the prelude's X, so no type is Prelude,
%% refused at the name. A type declared twice is declared_twice/1's to
%% refuse, before any is.
not_prelude(Span, Name) ->
    not_prelude(Span, Name, "a type").

not_prelude(Span, 'Prelude', What) ->
    fail(Span, 'prelude-as-name', "Prelude names the prelude, and " ++ What ++ " may not take it");
not_prelude(_, _, _) ->
    ok.

%% Report §4.3, §4.7: a type's parameters are distinct type variables; the
%% second of two alike is underlined and the first labeled (§11.5).
distinct_parameters(Name, Params, ParamSpans) ->
    lists:foldl(fun({Param, Span}, Seen) ->
                    case lists:keyfind(Param, 1, Seen) of
                        {Param, First} ->
                            fail(Span, 'duplicate-variable',
                                 "type variable " ++ atom_to_list(Param)
                                 ++ " appears twice among the parameters of "
                                 ++ atom_to_list(Name),
                                 [{First, "first written here"}], undefined);
                        false ->
                            [{Param, Span} | Seen]
                    end
                end, [], lists:zip(Params, ParamSpans)),
    ok.

%% A type's constructors, and the errors in their fields' types, each such
%% field left unknown (field_type_or_unknown/4), so that the type keeps its
%% constructors and their fields (report §11.5).
declare_constructors(#type_declaration{name = Name, params = Params, constructors = Constructors},
                     Env) ->
    QualifiedName = maps:get(Name, Env#env.local_types),
    %% the type variable of each parameter, shared by all constructors
    #type_info{params = ParamVariables} = maps:get(QualifiedName, Env#env.types),
    AnnotationVariables = maps:from_list(lists:zip(Params, ParamVariables)),
    TypeState1 = ern_types:enter(Env#env.type_state),
    Result = {tcon, QualifiedName, ParamVariables},
    Declare = fun(Constructor, Acc) ->
                  declare_constructor(Constructor, {Name, Params}, QualifiedName,
                                      AnnotationVariables, Result, Acc)
              end,
    Env1 = Env#env{type_state = TypeState1},
    {ConstructorInfos, {Env2, Found}} = lists:mapfoldl(Declare, {Env1, []}, Constructors),
    TypeInfo = (maps:get(QualifiedName, Env2#env.types))#type_info{constructors = ConstructorInfos},
    Env3 = Env2#env{type_state = ern_types:leave(Env2#env.type_state)},
    {Env3#env{types = maps:put(QualifiedName, TypeInfo, Env3#env.types)}, lists:reverse(Found)}.

%% Report §3.5: a constructor of the type TypeQualifiedName, whose value is
%% Result, its fields' annotation variables the type's parameters, which
%% Declared names as the declaration writes them, the type's name and its
%% parameters; the accumulator holds the environment and the errors found
%% in the fields' types.
declare_constructor(#constructor{name = Name, fields = Fields}, Declared, TypeQualifiedName,
                    AnnotationVariables, {tcon, _, ParamVariables} = Result, Acc) ->
    {FieldSpec, FieldTypes, {Env, Found}} =
        constructor_fields(Fields, Declared, AnnotationVariables, Acc),
    QualifiedName = Env#env.namespace ++ [Name],
    Type = case FieldSpec of
               none -> Result;
               _ -> {tfn, FieldTypes, none, Result}
           end,
    %% report §11.5: a variable of the fields that is no parameter stands
    %% for a field whose type has an error, or that names an alias whose
    %% declaration has one, and is quantified beside the parameters and
    %% named by none, so that each use has its own (constructor_instance/2)
    Parameters = [Id || {tvar, Id} <- ParamVariables],
    Unknown = lists:usort([Id || FieldType <- FieldTypes,
                                 Id <- ern_types:free_variables(FieldType, Env#env.type_state)])
        -- Parameters,
    Quantified = [{Id, []} || Id <- Parameters ++ Unknown],
    %% report §11.5: the type's parameters print under the names its
    %% declaration gives them
    Names = #{Id => Param || Param := {tvar, Id} <- AnnotationVariables},
    ConstructorInfo = #constructor_info{name = Name, qualified_name = QualifiedName,
                                        type_qualified_name = TypeQualifiedName,
                                        fields = FieldSpec, tag_arity = length(FieldTypes),
                                        scheme = #scheme{quantified = Quantified, type = Type,
                                                         names = Names}},
    {ConstructorInfo,
     {Env#env{local_constructors = maps:put(Name, QualifiedName, Env#env.local_constructors),
              constructors = maps:put(QualifiedName, ConstructorInfo, Env#env.constructors)},
      Found}}.

%% Field types; annotation variables must be parameters (report §3.9).
constructor_fields(none, _Declared, _AnnotationVariables, Acc) ->
    {none, [], Acc};
constructor_fields({positional, Syntax}, Declared, AnnotationVariables, Acc) ->
    {Type, Acc1} = field_type_or_unknown(Syntax, Declared, AnnotationVariables, Acc),
    {positional, [Type], Acc1};
constructor_fields({named, Fields}, Declared, AnnotationVariables, Acc) ->
    %% report §3.5: the fields in the order the declaration writes them,
    %% none twice (field_declared_twice/1)
    Names = [Name || #field{name = Name} <- Fields],
    {Types, Acc1} = lists:mapfoldl(fun(#field{annotation = Syntax}, FieldAcc) ->
                                       field_type_or_unknown(Syntax, Declared,
                                                             AnnotationVariables, FieldAcc)
                                   end, Acc, Fields),
    {{named, Names}, Types, Acc1}.

%% Report §11.5: a field's type, or where it has an error, a fresh variable
%% marked unknown, as a use of an alias whose declaration has an error is
%% (alias_type/6), the field left open; the error is added to those found.
field_type_or_unknown(Syntax, Declared, AnnotationVariables, {Env, Found}) ->
    try declared_field_type(Syntax, Declared, AnnotationVariables, Env) of
        {Type, Env1} ->
            {Type, {Env1, Found}}
    catch
        throw:{type_error, #diagnostic{} = Diagnostic} ->
            {Variable, TypeState} = ern_types:fresh(Env#env.type_state),
            {Variable, {Env#env{type_state = ern_types:unknown_marked(Variable, TypeState)},
                        [Diagnostic | Found]}}
    end.

%% Report §3.9, §3.12, §11.5: a type variable that is no parameter, in a
%% type's field or an alias's body, is refused naming the declaration, and
%% the help writes the declaration's head with the variable after the
%% parameters it has, `type Box(a) = ...` or `type alias Items(a) = ...`.
declared_field_type(Syntax, {TypeName, Params}, AnnotationVariables, Env) ->
    declared_field_type(Syntax, {type, TypeName, Params}, AnnotationVariables, Env);
declared_field_type(Syntax, {Kind, TypeName, Params}, AnnotationVariables, Env) ->
    {Type, AnnotationVariables1, TypeState} = annotation_type(Syntax, AnnotationVariables, Env),
    case maps:keys(AnnotationVariables1) -- maps:keys(AnnotationVariables) of
        [] ->
            {Type, Env#env{type_state = TypeState}};
        [Extra | _] ->
            Keyword = case Kind of
                          type -> "`type ";
                          alias -> "`type alias "
                      end,
            %% at the variable where it is first written
            [Variable | _] = [VariableSpan || #t_var{span = VariableSpan, name = Name}
                                                  <- variable_nodes(Syntax),
                                              Name =:= Extra],
            fail(Variable, 'unbound-type-variable',
                 "type variable " ++ atom_to_list(Extra)
                 ++ " is not a parameter of " ++ atom_to_list(TypeName), [],
                 Keyword ++ head_text(TypeName, Params ++ [Extra]) ++ " = ...` declares it")
    end.

%%
%% Values: fn, let, foreign fn, in dependency order
%%

check_values(Declarations, Env1) ->
    Values = [Declaration || Declaration <- Declarations, is_value_declaration(Declaration)],
    %% names first, so every body can see every other
    Env2 = lists:foldl(fun register_value_name/2, Env1, Values),
    Groups = dependency_groups(Values, Env2),
    UncheckedGroups = maps:from_list([{group_qualified_name(Declaration, Env2), Group}
                                      || Group <- Groups, Declaration <- Group]),
    Env3 = lists:foldl(fun run_group/2,
                       Env2#env{groups = UncheckedGroups, typed = [], diagnostics = []}, Groups),
    %% the groups in the order they ran, which run_group/2 holds the latest
    %% first
    Checked = lists:reverse(Env3#env.typed),
    Graph = reference_graph(Checked, Env3),
    Diagnostics = let_cycles(Checked, Graph) ++ Env3#env.diagnostics,
    %% restore declaration order for the typed output, a key naming one
    %% declaration (declared_twice/1)
    ByKey = maps:from_list([{declaration_key(Declaration), Declaration}
                            || Declaration <- Checked]),
    Typed = [maps:get(declaration_key(Declaration), ByKey, Declaration)
             || Declaration <- Declarations],
    Order = case Diagnostics of
                [] ->
                    initialization_order([Declaration || Declaration <- Typed,
                                                         is_value_declaration(Declaration)], Graph);
                _ -> []
            end,
    digraph:delete(Graph),
    {Typed, Env3#env{groups = #{}, typed = [], diagnostics = [], let_order = Order}, Diagnostics}.

%% Report §8.5: the order the module's top-level lets are evaluated in, a
%% let after every let its initializer reaches, directly or through the
%% functions it names, and otherwise in declaration order; the cycle check
%% has passed.
-spec let_order(env()) -> [{atom() | undefined, atom()}].
let_order(#env{let_order = Order}) ->
    Order.

group_qualified_name(Declaration, Env) ->
    {MemberOf, Name} = declaration_key(Declaration),
    value_qualified_name(Env, MemberOf, Name).

%% A group is checked once, when the fold reaches it or when a definition
%% under inference demands one of its names first (report §4.8: an
%% operator names its member only once the operand type is known, so the
%% reference graph cannot order it). A failed group gets placeholders so
%% later groups report their own errors.
run_group(Group, #env{groups = UncheckedGroups} = Env) ->
    Keys = [group_qualified_name(Declaration, Env) || Declaration <- Group],
    case maps:is_key(hd(Keys), UncheckedGroups) of
        false ->
            Env;
        true ->
            Env1 = Env#env{groups = maps:without(Keys, UncheckedGroups)},
            try check_group(Group, Env1) of
                {Typed, Env2} -> Env2#env{typed = lists:reverse(Typed, Env2#env.typed)}
            catch
                throw:{Kind, _} = Thrown when Kind =:= type_error; Kind =:= type_errors ->
                    Failed = placeholder_group(Group, Env1),
                    Failed#env{typed = lists:reverse(Group, Failed#env.typed),
                               diagnostics = diagnostics(Thrown) ++ Failed#env.diagnostics}
            end
    end.

%% A name demanded before its group ran: the group is checked now, with
%% the demanding definition's own scope set aside whole, each of its fields
%% as a new environment has it, and restored after.
demand(QualifiedName, #env{groups = UncheckedGroups} = Env) ->
    case UncheckedGroups of
        #{QualifiedName := Group} ->
            restore_scope(run_group(Group, cleared_scope(Env)), Env);
        _ ->
            Env
    end.

%% A definition's own scope set aside: Checked, the environment after it,
%% with the scope of Env, the environment before it, every field of it, and
%% the names its messages print under with it.
restore_scope(Checked, Env) ->
    with_rigid(Env#env.rigid,
               lists:foldl(fun(Field, Acc) -> setelement(Field, Acc, element(Field, Env)) end,
                           Checked, ?SCOPE)).

%% Report §3.9, §11.5: Env with Rigid the annotations' variables in scope,
%% each with its name, which an annotation names for every type, and whose
%% names a variable of no annotation does not take in a message.
with_rigid(Rigid, #env{type_state = TypeState} = Env) ->
    Env#env{rigid = Rigid, type_state = ern_types:with_in_scope(Rigid, TypeState)}.

%% Env with no definition's scope, each field of it as a new environment
%% has it.
cleared_scope(Env) ->
    restore_scope(Env, #env{}).

is_value_declaration(#fn_declaration{}) -> true;
is_value_declaration(#let_declaration{}) -> true;
is_value_declaration(#foreign_fn_declaration{}) -> true;
is_value_declaration(_) -> false.

%% Where a declaration's name stands, a member's `Color.negate` whole.
name_span(#fn_declaration{name_span = NameSpan}) -> NameSpan;
name_span(#foreign_fn_declaration{name_span = NameSpan}) -> NameSpan.

declaration_key(#fn_declaration{member_of = MemberOf, name = Name}) -> {MemberOf, Name};
declaration_key(#let_declaration{name = Name}) -> {undefined, Name};
declaration_key(#foreign_fn_declaration{member_of = MemberOf, name = Name}) -> {MemberOf, Name};
declaration_key(Declaration) -> {other, ern_ast:span(Declaration)}.

%% A declaration's qualified name, as the forms and the build key it.
value_qualified_name(#env{namespace = Namespace}, MemberOf, Name) ->
    ern_canonical:qualified(Namespace, MemberOf, Name).

register_value_name(Declaration, #env{local_values = LocalValues} = Env) ->
    {MemberOf, Name} = declaration_key(Declaration),
    Key = local_key(MemberOf, Name),
    %% report §3.12, §11.5: an alias has no member
    case MemberOf =/= undefined andalso own_alias(MemberOf, Env) of
        {ok, #alias_info{body = Body}} ->
            fail(name_span(Declaration), 'alias-member',
                 atom_to_list(MemberOf) ++ " is an alias, and takes no"
                 " member", [], alias_member_help(Body, Name, Env));
        _ ->
            ok
    end,
    %% report §11.5: a member of no type it may name is refused at its name
    Declared = MemberOf =:= undefined orelse member_of_type(MemberOf, Env) =/= error,
    Declared orelse fail(name_span(Declaration), 'member-of-undeclared-type',
                         atom_to_list(MemberOf) ++ " is not a type declared in this module"),
    QualifiedName = value_qualified_name(Env, MemberOf, Name),
    Lets = case Declaration of
               #let_declaration{} -> (Env#env.lets)#{QualifiedName => true};
               _ -> Env#env.lets
           end,
    Foreign = case Declaration of
                  #foreign_fn_declaration{} -> (Env#env.foreign)#{QualifiedName => true};
                  _ -> Env#env.foreign
              end,
    Env#env{local_values = LocalValues#{Key => QualifiedName}, lets = Lets, foreign = Foreign}.

%% Report §3.12, §11.5: the help of a member of an alias declares it on the
%% type the alias names where the module or the session declares that type.
alias_member_help({tcon, QualifiedName, _}, Name, Env) ->
    Type = lists:last(QualifiedName),
    case own_type_name(Type, Env) of
        {ok, QualifiedName} -> "declare it on the type, `fn " ++ local_name(Type, Name) ++ "`";
        _ -> undefined
    end;
alias_member_help(_, _, _) ->
    undefined.

local_key(undefined, Name) -> Name;
local_key(MemberOf, Name) -> {MemberOf, Name}.

local_name(undefined, Name) -> atom_to_list(Name);
local_name(MemberOf, Name) -> atom_to_list(MemberOf) ++ "." ++ atom_to_list(Name).

%% Strongly connected components of the reference graph, the module's groups
%% (report §3.9), in the order in_dependency_order/2 gives.
dependency_groups(Values, Env) ->
    Keys = [declaration_key(Declaration) || Declaration <- Values],
    Known = maps:from_keys(Keys, true),
    References = maps:from_list([{declaration_key(Declaration),
                                  [Reference || Reference <- references(Declaration, Env),
                                                is_map_key(Reference, Known)]}
                                 || Declaration <- Values]),
    ByKey = maps:from_list([{declaration_key(Declaration), Declaration} || Declaration <- Values]),
    [[maps:get(Key, ByKey) || Key <- Component]
     || Component <- in_dependency_order(Keys, References)].

%% The strongly connected components of the graph of Keys and the
%% References between them, each a list of Keys, in dependency order, each
%% in the order of Keys, and those no dependency orders in the order of
%% Keys too, so that the order the groups and their members are checked in,
%% which a group's verdict may depend on (check_group/2), is the source's
%% and not the graph's, whose order changes from one start of the host to
%% the next. A module's groups and a block's are ordered so (report §3.9,
%% §5.4). A component is known by its first key, so that each step takes
%% time that does not grow with the component.
in_dependency_order(Keys, References) ->
    Place = maps:from_list([{Key, Number} || {Number, Key} <- lists:enumerate(Keys)]),
    InOrder = fun(Members) ->
                  lists:sort(fun(First, Second) ->
                                 maps:get(First, Place) =< maps:get(Second, Place)
                             end, Members)
              end,
    Components = [InOrder(Component) || Component <- strong_components(Keys, References)],
    Members = maps:from_list([{First, Component} || [First | _] = Component <- Components]),
    ComponentOf = maps:from_list([{Key, First}
                                  || [First | _] = Component <- Components, Key <- Component]),
    Uses = fun(First) ->
                   Referenced = InOrder([Reference || Key <- maps:get(First, Members),
                                                      Reference <- maps:get(Key, References)]),
                   [Used || Reference <- Referenced, Used <- [maps:get(Reference, ComponentOf)],
                            Used =/= First]
           end,
    {_, Ordered} = lists:foldl(fun(Key, Acc) -> after_uses(maps:get(Key, ComponentOf), Uses, Acc)
                               end, {#{}, []}, Keys),
    [maps:get(First, Members) || First <- lists:reverse(Ordered)].

%% The strongly connected components of the graph of Keys and the
%% references between them.
strong_components(Keys, References) ->
    Graph = digraph:new(),
    lists:foreach(fun(Key) -> digraph:add_vertex(Graph, Key) end, Keys),
    [digraph:add_edge(Graph, Key, Reference)
     || Key := Referenced <- References, Reference <- Referenced],
    Components = digraph_utils:strong_components(Graph),
    digraph:delete(Graph),
    Components.

%% A component placed, the latest first, after the components it uses, each
%% in the order Uses gives them, unless it is placed already, which Placed,
%% a map of the components placed, answers in one lookup.
after_uses(Component, _Uses, {Placed, _} = Acc) when is_map_key(Component, Placed) ->
    Acc;
after_uses(Component, Uses, {Placed, Ordered}) ->
    {Placed1, Ordered1} = lists:foldl(fun(Used, UsedAcc) -> after_uses(Used, Uses, UsedAcc) end,
                                      {Placed#{Component => placed}, Ordered}, Uses(Component)),
    {Placed1, [Component | Ordered1]}.

%% Local value keys a declaration's body refers to: by name, and through
%% an operator whose operand type is known, the member it resolves to
%% (report §4.8, §3.10, §5.1). Before inference no operand type is known,
%% so the graph that orders the groups holds names only and a member is
%% checked on demand (run_group); after it, the typed AST names every
%% member, which the §8.5 cycle rule reads.
references(#fn_declaration{params = Params} = Declaration, Env) ->
    lists:usort(references_in(body_of(Declaration), Env, [], binds_params(Params, #{})));
references(Declaration, Env) ->
    lists:usort(references_in(body_of(Declaration), Env, [], #{})).

body_of(#fn_declaration{body = Body}) -> Body;
body_of(#let_declaration{body = Body}) -> Body;
body_of(_) -> undefined.

%% Report §8.5: what a definition refers to, with the names bound inside
%% it left out. A lambda's parameter, a pattern's variable, or a block's
%% binding shadows a top-level name (§4.2), and counting it as a
%% reference made a definition depend on a `let` it never reads, which
%% the cycle check then reported as a cycle.
references_in(#e_lambda{params = Params, body = Body}, Env, Acc, Bound) ->
    references_in(Body, Env, Acc, binds_params(Params, Bound));
references_in(#clause{pattern = Pattern, guard = Guard, body = Body}, Env, Acc, Bound) ->
    Bound1 = binds(Pattern, Bound),
    references_in(Body, Env,
                  references_in(Guard, Env, references_in_pattern(Pattern, Env, Acc, Bound),
                                Bound1), Bound1);
references_in(#e_block{statements = Statements}, Env, Acc, Bound) ->
    %% a local `fn` is in scope for the whole block, a binding from the
    %% statement after it
    BlockBound = lists:foldl(fun(#fn_declaration{member_of = undefined, name = Name}, InScope) ->
                                     InScope#{Name => true};
                                (_, InScope) ->
                                     InScope
                             end, Bound, Statements),
    {Acc1, _} = lists:foldl(fun(Statement, FoundAndScope) ->
                                statement_references(Statement, FoundAndScope, Env)
                            end, {Acc, BlockBound}, Statements),
    Acc1;
references_in(#e_var{supplies = [_ | _] = Supplies} = Variable, Env, Acc, Bound) ->
    %% report §4.9, §8.5: the members a requirement supplies at a use are
    %% named there, a fill's and a derived compare's among them
    references_in(Variable#e_var{supplies = []}, Env, references_in(Supplies, Env, Acc, Bound),
                  Bound);
references_in(#e_var{namespace = [], name = Name}, _Env, Acc, Bound) when is_map_key(Name, Bound) ->
    Acc;
references_in(#e_var{namespace = [], name = Name}, _Env, Acc, _Bound) ->
    [{undefined, Name} | Acc];
references_in(#e_var{namespace = Namespace, name = Name}, #env{namespace = Namespace}, Acc, _Bound)
  when Namespace =/= [] ->
    %% the module's own qualified name (report §4.2), which a local binding
    %% of the same name does not hide
    [{undefined, Name} | Acc];
references_in(#e_var{}, _Env, Acc, _Bound) ->
    %% another module's name, a dotted name's first segment being a
    %% namespace (report §4.2)
    Acc;
references_in(#e_binop{operator = Operator, left = Left, right = Right}, Env, Acc, Bound)
  when is_atom(Operator) ->
    Member = case {lists:member(Operator, ?ORDER), lists:member(Operator, ?USEROPS)} of
                 {true, _} -> compare;
                 {false, true} -> Operator;
                 {false, false} -> none
             end,
    references_in(Right, Env,
                  references_in(Left, Env, operator_ref(Member, Left, Env) ++ Acc, Bound), Bound);
references_in(#e_not{expr = Operand}, Env, Acc, Bound) ->
    references_in(Operand, Env, Acc, Bound);
references_in(#known_member{qualified_name = QualifiedName, member = Member,
                            supplies = Supplies},
              #env{namespace = Namespace, local_types = LocalTypes} = Env, Acc, Bound) ->
    %% report §4.9, §8.5: a supplied member is called where it is supplied
    MemberOf = lists:last(QualifiedName),
    Own = [{MemberOf, Member} || is_own_type_namespace(QualifiedName, Namespace),
                                 is_map_key(MemberOf, LocalTypes)],
    references_in(Supplies, Env, Own ++ Acc, Bound);
references_in(#e_negation{expr = Operand}, Env, Acc, Bound) ->
    references_in(Operand, Env, operator_ref(negate, Operand, Env) ++ Acc, Bound);
references_in(Node, Env, Acc, Bound) when is_tuple(Node) ->
    lists:foldl(fun(Child, Found) ->
                    references_in(Child, Env, Found, Bound)
                end, Acc, tl(tuple_to_list(Node)));
references_in(Nodes, Env, Acc, Bound) when is_list(Nodes) ->
    lists:foldl(fun(Child, Found) -> references_in(Child, Env, Found, Bound) end, Acc, Nodes);
references_in(_, _, Acc, _Bound) -> Acc.

%% A statement's references, and the names in scope for the statements
%% after it.
statement_references(#binding{pattern = Pattern, expr = Expr}, {Found, InScope}, Env) ->
    {references_in(Expr, Env, Found, InScope), binds(Pattern, InScope)};
statement_references(#fn_declaration{params = Params, body = Body}, {Found, InScope}, Env) ->
    {references_in(Body, Env, Found, binds_params(Params, InScope)), InScope};
statement_references(Statement, {Found, InScope}, Env) ->
    {references_in(Statement, Env, Found, InScope), InScope}.

%% A pattern binds its variables; an expression inside it, a bitstring
%% segment's size, refers as any expression does.
binds(Pattern, Bound) ->
    lists:foldl(fun({Name, _}, Acc) ->
                    Acc#{Name => true}
                end, Bound, ern_ast:pattern_bindings(Pattern)).

binds_params(Params, Bound) ->
    lists:foldl(fun(#param{pattern = Pattern}, Acc) -> binds(Pattern, Acc) end, Bound, Params).

references_in_pattern(#p_bitstring{segments = Segments}, Env, Acc, Bound) ->
    %% report §5.11: a size expression sees the earlier segments' variables
    {Found, _} = lists:foldl(fun(#bit_segment{value = Value, specs = Specs}, {Reached, Earlier}) ->
                                 {references_in(Specs, Env, Reached, Earlier),
                                  binds(Value, Earlier)}
                             end, {Acc, Bound}, Segments),
    Found;
references_in_pattern(Pattern, Env, Acc, Bound) ->
    case Pattern of
        _ when is_tuple(Pattern) ->
            lists:foldl(fun(Child, Found) ->
                            references_in_pattern(Child, Env, Found, Bound)
                        end, Acc, tl(tuple_to_list(Pattern)));
        _ when is_list(Pattern) ->
            lists:foldl(fun(Child, Found) ->
                            references_in_pattern(Child, Env, Found, Bound)
                        end, Acc, Pattern);
        _ -> Acc
    end.

%% The member an operator on Operand calls, once typed and of a local type.
operator_ref(none, _, _) -> [];
operator_ref(Member, Operand, #env{namespace = Namespace, local_types = LocalTypes}) ->
    case node_type(Operand) of
        {tcon, QualifiedName, _} ->
            MemberOf = lists:last(QualifiedName),
            IsLocal = is_own_type_namespace(QualifiedName, Namespace)
                andalso maps:is_key(MemberOf, LocalTypes),
            case IsLocal of
                true -> [{MemberOf, Member}];
                false -> []
            end;
        _ ->
            []
    end.

%% Report §4.2: is Namespace the module's own and one name below it,
%% as `M.T` in module M, where T may be a type the module declares?
is_own_type_namespace(Namespace, OwnNamespace) ->
    length(Namespace) =:= length(OwnNamespace) + 1 andalso lists:prefix(OwnNamespace, Namespace).

%% A group failed: give its names the type their signatures state, what
%% the annotations leave open and a signature in error being any type, so
%% that later groups report their own errors rather than cascades (report
%% §11.5), and a use of one draws none of its own from what is left open
%% (used_instance/3).
placeholder_group(Group, Env) ->
    lists:foldl(fun(Declaration, Acc) ->
                    {MemberOf, Name} = declaration_key(Declaration),
                    QualifiedName = value_qualified_name(Acc, MemberOf, Name),
                    {Variable, TypeState} = ern_types:fresh(ern_types:enter(Acc#env.type_state)),
                    Placed = Acc#env{type_state = TypeState,
                                     globals = maps:put(QualifiedName,
                                                        ern_types:monomorphic(Variable),
                                                        Acc#env.globals)},
                    Shaped = try signature_shape(Declaration, Variable, Placed)
                             catch
                                 throw:{type_error, #diagnostic{}} -> Placed
                             end,
                    {Generalized, TypeState1} =
                        ern_types:generalize(Variable, ern_types:leave(Shaped#env.type_state)),
                    Scheme = with_requirement(Generalized,
                                              maps:get(QualifiedName, Shaped#env.globals),
                                              TypeState1),
                    Acc#env{type_state = TypeState1,
                            globals = maps:put(QualifiedName, Scheme, Acc#env.globals),
                            failed = [QualifiedName | Acc#env.failed]}
                end, Env, Group).

check_group(Group, Env) ->
    lists:foreach(fun ern_scope:check_names/1, Group),
    TypeState1 = ern_types:enter(Env#env.type_state),
    %% a monomorphic placeholder per member for recursion
    Fresh = fun(Declaration, Acc) ->
                {Variable, Acc1} = ern_types:fresh(Acc),
                {{declaration_key(Declaration), Variable}, Acc1}
            end,
    {Placeholders, TypeState2} = lists:mapfoldl(Fresh, TypeState1, Group),
    Placeholder = fun(Declaration) ->
                      proplists:get_value(declaration_key(Declaration), Placeholders)
                  end,
    Env1 = lists:foldl(fun declare_placeholder/2, Env#env{type_state = TypeState2}, Placeholders),
    %% annotated shapes first, so every member sees every other's signature
    Env2 = lists:foldl(fun(Declaration, Acc) ->
                           signature_shape(Declaration, Placeholder(Declaration), Acc)
                       end, Env1, Group),
    Check = fun(Declaration, Acc) ->
                {TypedDeclaration, Post, Acc1} =
                    check_value(Declaration, Placeholder(Declaration), Acc),
                {{TypedDeclaration, Post}, Acc1}
            end,
    {TypedAndPost, Env3} = lists:mapfoldl(Check, Env2, in_checking_order(Group)),
    {Typed, Env4} = lists:mapfoldl(fun({TypedDeclaration, Post}, Acc) ->
                                       post_checks(TypedDeclaration, Post, Acc)
                                   end, Env3, TypedAndPost),
    %% report §3.11: a spawn on a peer, read once the whole definition is
    %% inferred, since a local fn's end leaves the types of what its lambdas
    %% capture from around it to the definition that encloses it, and once
    %% its mailbox type nothing fixed is Never (post_checks/3)
    lists:foreach(fun({Declaration, {_, Post}}) -> ern_bound:check(Declaration, posted(Post, Env4))
                  end, lists:zip(Typed, TypedAndPost)),
    Env5 = Env4#env{type_state = ern_types:leave(Env4#env.type_state),
                    inferring = Env#env.inferring},
    %% generalize and publish; the typed AST is substituted so consumers read
    %% resolved types off the nodes
    Publish = fun(Declaration, Acc) -> publish(Declaration, Placeholder(Declaration), Acc) end,
    lists:mapfoldl(Publish, Env5, Typed).

%% Report §11.5: Env as a definition's check left it, its messages printed
%% under the names its annotations write.
posted(#post_check{rigid = Rigid}, #env{type_state = TypeState} = Env) ->
    Env#env{type_state = ern_types:with_in_scope(Rigid, TypeState)};
posted(none, Env) ->
    Env.

%% Report §4.5: a group's members in the order they are checked, a module's
%% and a block's alike, those written `: T` after the others, so that a
%% call in one of them reads its callee's effect variable as the callee's
%% body left it, marked where that body calls `self` or `monitor`
%% (use_effect/5), in whatever order the group is written.
in_checking_order(Group) ->
    {WrittenNone, Others} = lists:partition(fun is_written_none/1, Group),
    Others ++ WrittenNone.

is_written_none(#fn_declaration{result_type = ResultAnnotation, effect = Effect}) ->
    declares_none(ResultAnnotation, Effect);
is_written_none(_) ->
    false.

%% A member's placeholder among the globals, its definition under inference.
declare_placeholder({{MemberOf, Name}, Variable}, Env) ->
    QualifiedName = value_qualified_name(Env, MemberOf, Name),
    Env#env{globals = maps:put(QualifiedName, ern_types:monomorphic(Variable), Env#env.globals),
            inferring = [{global, QualifiedName} | Env#env.inferring]}.

%% A checked member generalized, its shape as a member checked, and its
%% scheme published and set on its typed declaration. Report §11.5: a
%% member whose type a use of a failed definition left open is used as a
%% failed one is, so that a use of it draws no error of its own from what
%% is left open (used_instance/3), which generalization would make fresh.
publish(Declaration, Variable, Env) ->
    {MemberOf, Name} = declaration_key(Declaration),
    QualifiedName = value_qualified_name(Env, MemberOf, Name),
    Failed = case ern_types:is_unknown(Variable, Env#env.type_state) of
                 true -> [QualifiedName | Env#env.failed];
                 false -> Env#env.failed
             end,
    {Generalized, TypeState} = generalized(Declaration, Variable, Env),
    Placeholder = maps:get(QualifiedName, Env#env.globals),
    Scheme = with_requirement(Generalized, Placeholder, TypeState),
    member_shape(Declaration, Scheme, Env#env{type_state = TypeState}),
    Env1 = Env#env{type_state = TypeState, failed = Failed,
                   globals = maps:put(QualifiedName, Scheme, Env#env.globals)},
    {substitute_ast(set_declaration_scheme(Declaration, Scheme), TypeState), Env1}.

%% Report §4.9: a generalized scheme with the requirement its placeholder
%% carried, each member's variable the scheme's own.
with_requirement(Scheme, #scheme{requirement = Requirement}, TypeState) ->
    Scheme#scheme{requirement = [{Quantified, Member}
                                 || {Id, Member} <- Requirement,
                                    {tvar, Quantified}
                                        <- [ern_types:resolve({tvar, Id}, TypeState)]]}.

%% Report §3.9, §4.6: a definition's scheme, generalized over its free
%% variables, except a top-level let whose initializer is no value, which
%% has the type its call gives (call_scheme/5).
generalized(#let_declaration{span = Span, name = Name, annotation = Annotation, body = Body},
            Variable, #env{type_state = TypeState} = Env) ->
    case is_value_form(Body) of
        true -> ern_types:generalize(Variable, TypeState);
        false -> call_scheme(Span, Name, Annotation, Variable, Env)
    end;
generalized(_, Variable, #env{type_state = TypeState}) ->
    ern_types:generalize(Variable, TypeState).

%% Report §4.6: the scheme of a top-level let whose initializer is or holds
%% a call, which has the type the call gives, generalized where that type
%% holds no function type, foreign type, address, reply or abstract type
%% another module declares (non_data/2), and otherwise keeping no type
%% variable: an effect variable that stands in no value position and is
%% not process-only is none as a function type's effect and Never as a
%% type argument (settled_call_type/2), a spawned function's unfixed
%% mailbox type is Never (§6.2), and any other is a type error, whose help
%% writes the binding's annotation, Annotation where it has one.
call_scheme(Span, Name, Annotation, Variable, #env{type_state = TypeState} = Env) ->
    case ern_types:free_variables(Variable, TypeState) =:= [] orelse non_data(Variable, Env) of
        true ->
            {ern_types:monomorphic(ern_types:substitute(Variable, TypeState)), TypeState};
        false ->
            ern_types:generalize(Variable, TypeState);
        Held ->
            TypeState1 = settled_call_type(Variable, TypeState),
            %% report §11.5: one a failed definition left open is that
            %% definition's error
            case ern_types:free_variables(Variable, TypeState1) =:= []
                 orelse ern_types:is_unknown(Variable, TypeState1) of
                true ->
                    {ern_types:monomorphic(ern_types:substitute(Variable, TypeState1)),
                     TypeState1};
                false ->
                    Text = atom_to_list(Name),
                    fail(Span, 'ungeneralized-let',
                         "the type of " ++ Text ++ ", "
                         ++ ern_types:format(Variable, TypeState1) ++ ", is not determined,"
                         " and a top-level `let` whose initializer is no value is not"
                         " generalized where its type holds " ++ Held, [],
                         undetermined_let_help(Text, Annotation, Variable, TypeState1))
            end
    end.

%% Report §4.6: the help of a top-level `let` whose type is not
%% determined writes its annotation, and where the annotation the binding
%% has writes a variable left, it asks for a type in that variable's
%% place, the first that the type holds.
undetermined_let_help(Text, Annotation, Variable, TypeState) ->
    Form = "`let " ++ Text ++ " : " ++ ern_types:format_annotation(Variable, TypeState)
        ++ " = ...`",
    Left = [Name || Id <- ern_types:free_variables(Variable, TypeState),
                    {ok, Name} <- [ern_types:annotation_name({tvar, Id}, TypeState)],
                    writes_variable(Annotation, {tvar, Id}, TypeState)],
    case Left of
        [] -> "annotate it, " ++ Form;
        [First | _] -> "write a type in place of " ++ atom_to_list(First) ++ ", " ++ Form
    end.

%% Report §4.6, §4.9: whether the annotation Annotation writes the type
%% variable Variable, by the name it was written with.
writes_variable(Annotation, Variable, TypeState) ->
    case ern_types:annotation_name(Variable, TypeState) of
        {ok, Name} -> lists:member(Name, [Written || #t_var{name = Written}
                                                         <- variable_nodes(Annotation)]);
        none -> false
    end.

%% Report §4.6, §3.9: the type state with the type a call gives a top-level
%% `let`, Type, settled: each effect variable left in it that stands in no
%% value position and is not process-only is none where it stands as a
%% function type's effect, as one's or as several's, within a parameter's
%% type too, where none asks for a function that receives nothing, which
%% stands wherever one that receives is expected; and Never where it
%% stands as a type argument, `m` of `Test.Case(m)`, a type argument being
%% a type (§6.2, §11.2). A spawned function's unfixed mailbox type is Never
%% by now (unfixed_mailboxes/2), and any other variable left, a
%% process-only one among them, is the binding's error (call_scheme/4). A
%% mark a call of `self` or `monitor` left is the definition's, which has
%% ended, as generalization reads it (§3.9).
settled_call_type(Type, TypeState) ->
    Substituted = ern_types:substitute(Type, TypeState),
    Arguments = argument_variables(Substituted),
    Settled = fun(Id, Acc) ->
                  case lists:member(Id, Arguments) of
                      true ->
                          {ok, Acc1} = ern_types:unify({tvar, Id}, ?NEVER, Acc),
                          Acc1;
                      false ->
                          ern_types:settled_none(Id, Acc)
                  end
              end,
    lists:foldl(Settled, TypeState,
                [Id || Id <- ern_types:free_variables(Substituted, TypeState)
                             -- ern_types:value_variables(Substituted, TypeState),
                       not lists:member(process_only, ern_types:restrictions(Id, TypeState))]).

%% Report §4.6, §11.2: Type closed as a top-level `let` that is not
%% generalized closes its own (settled_call_type/2), as an input at the
%% prompt closes the type it gives a name.
-spec settled(ern_types:type(), env()) -> ern_types:type().
settled(Type, #env{type_state = TypeState}) ->
    ern_types:substitute(Type, settled_call_type(Type, TypeState)).

%% The variables that stand as a type argument in a substituted type.
argument_variables({tcon, _, Args}) ->
    [Id || {tvar, Id} <- Args] ++ lists:append([argument_variables(Arg) || Arg <- Args]);
argument_variables({ttuple, Elements}) ->
    lists:append([argument_variables(Element) || Element <- Elements]);
argument_variables({tfn, Params, Effect, Result}) ->
    lists:append([argument_variables(Part) || Part <- [Effect, Result | Params]]);
argument_variables(_) ->
    [].

%% Report §4.6: what of a type keeps a call's binding from being
%% generalized, as a phrase, or false: a function type, a foreign type
%% (§3.8), an address, a reply, or an abstract type a module other than the
%% binding's declares, named without its arguments, read through what the
%% type holds (found_in/3). Such an abstract type's fields are not entered:
%% they say what its values are made of, and not what they name, which is
%% its module's promise (the log's *Another Module's Abstract Type Is Not
%% Read Through*). The binding's own abstract type is read through as any
%% declared type is; §3.11's reading enters every one, and §3.10's one that
%% derives (equality_leaf/2).
non_data(Type, #env{type_state = TypeState} = Env) ->
    found_in(fun({tfn, _, _, _}, _) -> "a function";
                ({tcon, ['Address'], _}, _) -> "an address";
                ({tcon, ['Reply'], _}, _) -> "a reply";
                ({tcon, QualifiedName, _} = Applied, _) ->
                     IsOwn = is_own_type(QualifiedName, Env),
                     case {ern_prelude:is_builtin(QualifiedName),
                           described_type(QualifiedName, Env)} of
                         {false, #type_info{foreign = true}} ->
                             "the foreign type " ++ ern_types:format(Applied, TypeState);
                         {false, #type_info{abstract = true}} when not IsOwn ->
                             "the abstract type "
                             ++ ern_types:format({tcon, QualifiedName, []}, TypeState);
                         _ ->
                             inside
                     end;
                (_, _) -> inside
             end, Type, Env).

%% Report §4.6: a value, which a top-level `let` generalizes: a literal, a
%% negated number literal, a name, a lambda, whose body is its own, a tuple
%% or a list of values, a list built with `::` from values, or a
%% constructor applied to values, a record update of a value and a fill
%% among them (§5.6). The parser keeps no parentheses, so a value in them
%% is that value. Any other initializer is or holds a call.
is_value_form(#e_literal{}) -> true;
is_value_form(#e_negation{expr = #e_literal{kind = Kind}}) when Kind =:= int; Kind =:= float ->
    true;
is_value_form(#e_var{}) -> true;
is_value_form(#e_lambda{}) -> true;
is_value_form(#e_constructor{base = Base, args = Args}) ->
    (Base =:= undefined orelse is_value_form(Base)) andalso constructed_values(Args);
is_value_form(#e_tuple{elements = Elements}) -> lists:all(fun is_value_form/1, Elements);
is_value_form(#e_list{elements = Elements}) -> lists:all(fun is_value_form/1, Elements);
is_value_form(#e_binop{operator = '::', left = Left, right = Right}) ->
    is_value_form(Left) andalso is_value_form(Right);
is_value_form(_) -> false.

constructed_values(none) -> true;
constructed_values({positional, Expr}) -> is_value_form(Expr);
constructed_values({named, FieldSets}) ->
    lists:all(fun(#field_set{expr = Expr}) -> is_value_form(Expr) end, FieldSets).

%% Report §4.8: a member named by an operator has the type (T, T) -> R for
%% its type T, T.compare the type (T, T) -> Ordering, and T.negate the type
%% (T) -> R, each receiving nothing. T is the member's type with any type arguments, the
%% same in both parameters, a prelude type's in its module (§4.8, §9.6).
member_shape(Declaration, #scheme{type = {tfn, Params, Effect, ResultType}} = Scheme, Env) ->
    case member_type(Declaration, Env) of
        none ->
            ok;
        {TypeQualifiedName, Member} ->
            {Arity, Help} = case Member of
                                negate -> {1, "negate takes one value of its type and receives"
                                              " nothing"};
                                compare -> {2, "compare takes two values of its type, returns an"
                                               " Ordering, and receives nothing"};
                                _ -> {2, "a member named by an operator takes two values of its"
                                         " type and receives nothing"}
                            end,
            {MemberOfType, TypeState} = case Params of
                                            [{tcon, TypeQualifiedName, _} = First | _] ->
                                                {First, Env#env.type_state};
                                            _ -> fresh_instance(TypeQualifiedName, Env)
                                        end,
            Result = case Member of
                         compare -> {tcon, ['Ordering'], []};
                         _ -> ResultType
                     end,
            Expected = {tfn, lists:duplicate(Arity, MemberOfType), none, Result},
            case ern_types:substitute({tfn, Params, Effect, ResultType}, TypeState) =:= Expected of
                true ->
                    ok;
                false ->
                    Shown = fun(Type) ->
                                ern_types:format_scheme(Scheme#scheme{type = Type}, TypeState)
                            end,
                    Breaking = shape_span(Declaration, Params, MemberOfType, Arity,
                                          ern_types:substitute(Effect, TypeState) =/= none,
                                          TypeState),
                    fail(Breaking, 'member-signature',
                         ern_namespace:text([lists:last(TypeQualifiedName), Member])
                         ++ " must have the type " ++ Shown(Expected) ++ ", not "
                         ++ Shown(Scheme#scheme.type), [], Help)
            end
    end;
member_shape(_, _, _) ->
    ok.

%% Report §11.5: the part of a member's declaration that breaks its shape:
%% the first parameter not of its type or past its arity, else the
%% `receiving` of one that receives, else the declaration whole, which has
%% too few parameters or a result of another type.
shape_span(Declaration, Params, MemberOfType, Arity, Receives, TypeState) ->
    {Written, Effect} = case Declaration of
                            #fn_declaration{params = FnParams, effect = FnEffect} ->
                                {FnParams, FnEffect};
                            #foreign_fn_declaration{params = ForeignParams,
                                                    effect = ForeignEffect} ->
                                {ForeignParams, ForeignEffect}
                        end,
    Breaking = [Span || {Index, #param{span = Span}, Type}
                            <- lists:zip3(lists:seq(1, length(Written)), Written, Params),
                        Index > Arity
                            orelse ern_types:substitute(Type, TypeState) =/= MemberOfType],
    case {Breaking, Receives andalso Effect =/= undefined} of
        {[Span | _], _} -> Span;
        {[], true} -> ern_ast:span(Effect);
        {[], false} -> ern_ast:span(Declaration)
    end.

%% Report §4.5, §11.4, Appendix H: a function's or a `let`'s qualified name,
%% as the forms and the interface key it, and the member it declares, its
%% type's qualified name and its own, `{['Int'], compare}` for `fn
%% Int.compare` in int.ern, or none, which `ern doc` keys and heads its
%% entry by (ern_docs).
-spec declared_member(tuple(), env()) -> {[atom()], {[atom()], atom()} | none}.
declared_member(Declaration, Env) ->
    {MemberOf, Name} = declaration_key(Declaration),
    {value_qualified_name(Env, MemberOf, Name), member_type(Declaration, Env)}.

%% The type and the member a declaration names by an operator, compare, or
%% negate, or none.
member_type(Declaration, Env)
  when is_record(Declaration, fn_declaration); is_record(Declaration, foreign_fn_declaration) ->
    {MemberOf, Name} = declaration_key(Declaration),
    case MemberOf =/= undefined andalso lists:member(Name, [compare, negate | ?USEROPS]) of
        true -> {member_of_qualified_name(MemberOf, Env), Name};
        false -> none
    end;
member_type(_, _) ->
    none.

%% Report §4.8, §11.5: a compare whose declared result is another type is
%% an error at that result, before its body, whose own `<` would call it.
early_compare_shape(Declaration, ResultAnnotation, {tfn, Params, _, ResultType},
                    #env{type_state = TypeState} = Env) ->
    case {member_type(Declaration, Env), ern_types:resolve(ResultType, TypeState)} of
        {{TypeQualifiedName, compare}, {tcon, QualifiedName, _}}
          when QualifiedName =/= ['Ordering'] ->
            Self = case Params of
                       [First | _] -> First;
                       [] -> {tcon, TypeQualifiedName, []}
                   end,
            Shown = fun(Type) -> ern_types:format(Type, TypeState) end,
            fail(ern_ast:span(ResultAnnotation), 'member-signature',
                 ern_namespace:text([lists:last(TypeQualifiedName), compare])
                 ++ " must have the type "
                 ++ Shown({tfn, [Self, Self], none, {tcon, ['Ordering'], []}})
                 ++ ", not " ++ Shown({tfn, Params, none, ResultType}), [],
                 "compare takes two values of its type, returns an Ordering, and receives"
                 " nothing");
        _ ->
            ok
    end.

%% The type a member's declaration names, which register_value_name/2 has
%% found.
member_of_qualified_name(MemberOf, Env) ->
    {ok, QualifiedName} = member_of_type(MemberOf, Env),
    QualifiedName.

%% Report §4.8, §11.2: the type a member's declaration names, by its
%% qualified name: the module's own, at the prompt one the session
%% declared, and in the standard library module of a prelude type that
%% type, `Float` of `fn Float.+` in float.ern; error for any other.
member_of_type(MemberOf, #env{namespace = Namespace, local_types = LocalTypes} = Env) ->
    Found = case maps:find(MemberOf, LocalTypes) of
                error -> session_name(types, MemberOf, Env);
                Local -> Local
            end,
    case Found of
        {ok, _} -> Found;
        error ->
            case Namespace =:= [MemberOf] andalso ern_prelude:is_type_module(Namespace) of
                true -> {ok, Namespace};
                false -> error
            end
    end.

%% The type TypeQualifiedName over fresh variables, for its parameters.
fresh_instance(TypeQualifiedName, #env{types = Types, type_state = TypeState}) ->
    #type_info{params = Params} = maps:get(TypeQualifiedName, Types),
    {Args, TypeState1} = lists:mapfoldl(fun(_, Acc) -> ern_types:fresh(Acc) end, TypeState, Params),
    {{tcon, TypeQualifiedName, Args}, TypeState1}.

substitute_ast({tvar, _} = Type, TypeState) -> ern_types:substitute(Type, TypeState);
substitute_ast({tcon, _, _} = Type, TypeState) -> ern_types:substitute(Type, TypeState);
substitute_ast({ttuple, _} = Type, TypeState) -> ern_types:substitute(Type, TypeState);
substitute_ast({tfn, _, _, _} = Type, TypeState) -> ern_types:substitute(Type, TypeState);
substitute_ast(Node, TypeState) when is_tuple(Node) ->
    list_to_tuple([substitute_ast(Child, TypeState) || Child <- tuple_to_list(Node)]);
substitute_ast(Nodes, TypeState) when is_list(Nodes) ->
    [substitute_ast(Child, TypeState) || Child <- Nodes];
substitute_ast(Leaf, _) -> Leaf.

%% Report §8.5: a cycle among top-level let initializers, directly or through
%% functions they call, is a compile-time error. Read off the typed
%% declarations, since an operator names its member only once typed; one
%% error per cycle, at its first let.
let_cycles(Declarations, Graph) ->
    %% in source order, a node's span being its first field (ern_ast:span/1)
    Lets = lists:keysort(2, [Declaration || #let_declaration{} = Declaration <- Declarations]),
    Fns = [declaration_key(Declaration) || #fn_declaration{} = Declaration <- Declarations],
    %% a let is searched for its cycle only where it is on one, which the
    %% graph's cyclic components say once for every let
    OnCycle = maps:from_list([{Key, on_cycle}
                              || Component <- digraph_utils:cyclic_strong_components(Graph),
                                 Key <- Component]),
    {Diagnostics, _} = lists:foldl(fun(Declaration, {Acc, Seen}) ->
                                       let_cycle(Declaration, Graph, Fns, Acc, Seen)
                                   end, {[], []},
                                   [Declaration || Declaration <- Lets,
                                                   is_map_key(declaration_key(Declaration),
                                                              OnCycle)]),
    lists:reverse(Diagnostics).

%% Report §8.5: the lets of Declarations, which are in declaration order, each
%% after every let its initializer reaches and otherwise as declared.
initialization_order(Declarations, Graph) ->
    Lets = [declaration_key(Declaration) || #let_declaration{} = Declaration <- Declarations],
    Place = maps:from_list([{Key, Number} || {Number, Key} <- lists:enumerate(Lets)]),
    Needs = #{Key => needs(digraph:out_neighbours(Graph, Key), Graph, Place, #{Key => seen}, [])
              || Key <- Lets},
    NeededBy = lists:foldl(fun({Key, Needed}, Acc) ->
                               maps:update_with(Needed, fun(By) -> [Key | By] end, [Key], Acc)
                           end, #{},
                           [{Key, Needed} || Key := LetNeeds <- Needs, Needed <- LetNeeds]),
    Unplaced = #{Key => length(Needed) || Key := Needed <- Needs},
    Ready = gb_sets:from_list([{maps:get(Key, Place), Key}
                               || Key := Count <- Unplaced, Count =:= 0]),
    in_order(Ready, Unplaced, NeededBy, Place, []).

%% The lets an initializer reaches from Vertices through functions alone, a
%% let met ending its path. A let after these is after every let it
%% reaches, since each of these is after the lets it reaches in turn.
needs([], _, _, _, Acc) ->
    Acc;
needs([Vertex | Rest], Graph, Place, Seen, Acc) when is_map_key(Vertex, Seen) ->
    needs(Rest, Graph, Place, Seen, Acc);
needs([Vertex | Rest], Graph, Place, Seen, Acc) when is_map_key(Vertex, Place) ->
    needs(Rest, Graph, Place, Seen#{Vertex => seen}, [Vertex | Acc]);
needs([Vertex | Rest], Graph, Place, Seen, Acc) ->
    needs(digraph:out_neighbours(Graph, Vertex) ++ Rest, Graph, Place, Seen#{Vertex => seen}, Acc).

%% Each let once every let it needs is placed, the first declared of those
%% that can go next first: Ready holds the lets that can go next by their
%% place in the source, and Unplaced how many of each let's needs are not
%% placed yet, which each let placed lowers for the lets that need it.
in_order(Ready, Unplaced, NeededBy, Place, Placed) ->
    case gb_sets:is_empty(Ready) of
        true ->
            lists:reverse(Placed);
        false ->
            {{_, Next}, Ready1} = gb_sets:take_smallest(Ready),
            Lowered = fun(Key, {ReadyAcc, UnplacedAcc}) ->
                          case maps:get(Key, UnplacedAcc) - 1 of
                              0 -> {gb_sets:add({maps:get(Key, Place), Key}, ReadyAcc),
                                    UnplacedAcc#{Key := 0}};
                              Count -> {ReadyAcc, UnplacedAcc#{Key := Count}}
                          end
                      end,
            {Ready2, Unplaced1} = lists:foldl(Lowered, {Ready1, Unplaced},
                                              maps:get(Next, NeededBy, [])),
            in_order(Ready2, Unplaced1, NeededBy, Place, [Next | Placed])
    end.

%% The module's references, from each declaration to those it names.
reference_graph(Declarations, Env) ->
    Keys = [declaration_key(Declaration) || Declaration <- Declarations],
    Graph = digraph:new(),
    lists:foreach(fun(Key) -> digraph:add_vertex(Graph, Key) end, Keys),
    lists:foreach(fun(Declaration) ->
                      [digraph:add_edge(Graph, declaration_key(Declaration), Reference)
                       || Reference <- references(Declaration, Env),
                          digraph:vertex(Graph, Reference) =/= false]
                  end, Declarations),
    Graph.

let_cycle(#let_declaration{span = Span, name = Name, body = Body} = Declaration, Graph, Fns,
          Diagnostics, Seen) ->
    Key = declaration_key(Declaration),
    case lists:member(Key, Seen) of
        true ->
            {Diagnostics, Seen};
        false ->
            case digraph:get_cycle(Graph, Key) of
                false ->
                    {Diagnostics, Seen};
                Cycle ->
                    %% the cycle is [Key, ..., Key], or [Key] where the let
                    %% names itself; what stands between, in the cycle's
                    %% order, and the last of it reads the let
                    Between = case Cycle of
                                  [_] -> [];
                                  [_ | After] -> lists:droplast(After)
                              end,
                    {[depends_on_itself(Span, Name, Body, Between, Fns) | Diagnostics],
                     Cycle ++ Seen}
            end
    end.

%% Report §8.5, §5: a `let` whose initializer depends on itself, at the
%% top level through the definitions Between, and in a block directly
%% (self_dependent/2), its whole `let` the span.
depends_on_itself(Span, Name, Body, Between, Fns) ->
    LetName = atom_to_list(Name),
    Through = case Between of
                  [] -> "";
                  _ ->
                      Names = [local_name(MemberOf, ValueName)
                               || {MemberOf, ValueName} <- Between],
                      ", through " ++ lists:join(", ", Names)
              end,
    #diagnostic{span = ern_diagnostic:span(Span), code = 'cyclic-initializer',
                message = lists:flatten(["the initializer of ", LetName, " depends on itself",
                                         Through]),
                help = cycle_help(LetName, Body, Between, Fns)}.

%% Report §11.5: a lambda on a cycle is a recursive function, which is a
%% `fn` whatever else the cycle holds; a value that a function reads, the
%% function that closes the cycle, is built by a `fn` when it is asked for;
%% a cycle closed by a let has no help.
cycle_help(LetName, #e_lambda{}, _, _) ->
    "a recursive function is declared with `fn " ++ LetName ++ "(...) = ...`";
cycle_help(_, _, [], _) ->
    undefined;
cycle_help(LetName, _, Between, Fns) ->
    {MemberOf, Reader} = lists:last(Between),
    case lists:member({MemberOf, Reader}, Fns) of
        true ->
            lists:flatten([local_name(MemberOf, Reader), " reads ", LetName,
                           " when it is called; a `fn ", LetName, "() = ...` builds the value"
                           " when it is asked for"]);
        false ->
            undefined
    end.

%% Unify a placeholder with what the annotations say, before any body. A
%% local fn's annotations name the enclosing definition's variables where
%% they share a name (report §3.9).
signature_shape(#fn_declaration{params = Params, result_type = ResultAnnotation,
                                effect = Effect} = Declaration,
                Placeholder, Env) ->
    ParamType = fun(Param, {Acc, TypeStateAcc}) ->
                    {Type, Acc1, TypeStateAcc1} =
                        param_type(Param, Acc, Env#env{type_state = TypeStateAcc}),
                    {Type, {Acc1, TypeStateAcc1}}
                end,
    {ParamTypes, {AnnotationVariables, TypeState1}} =
        lists:mapfoldl(ParamType, {Env#env.annotation_variables, Env#env.type_state}, Params),
    {ResultType, EffectType, AnnotationVariables1, TypeState2} =
        result_types(ResultAnnotation, Effect, AnnotationVariables,
                     Env#env{type_state = TypeState1}),
    FunctionType = {tfn, ParamTypes, EffectType, ResultType},
    Requirement = requirement_variables(Declaration, AnnotationVariables1, FunctionType,
                                        TypeState2),
    Env1 = bound(Placeholder, FunctionType,
                 Env#env{type_state = ern_types:value_positions_marked(FunctionType,
                                                                       TypeState2)}),
    placeholder_requirement(Declaration, Placeholder,
                            [{Id, Member} || {{tvar, Id}, Member} <- Requirement], Env1);
signature_shape(#let_declaration{annotation = Annotation}, Placeholder, Env)
  when Annotation =/= undefined ->
    {Type, _, TypeState} = annotation_type(Annotation, #{}, Env),
    bound(Placeholder, Type, Env#env{type_state = TypeState});
signature_shape(#foreign_fn_declaration{span = Span, params = Params,
                                        result_type = ResultAnnotation, effect = Effect}
                = Declaration, Placeholder, Env) ->
    Annotations = [Type || #param{annotation = Type} <- Params],
    Marked = [Name || {Name, _} <- equality_marks(Annotations, [ResultAnnotation, Effect])],
    Syntax = #t_fn{span = Span, params = unmarked(Annotations), result_type = ResultAnnotation,
                   effect = Effect},
    {Type, AnnotationVariables, TypeState} = annotation_type(Syntax, #{}, Env),
    TypeState1 = lists:foldl(fun(Name, Acc) ->
                                 ern_types:add_restriction(maps:get(Name, AnnotationVariables),
                                                           equality, Acc)
                             end, TypeState, Marked),
    Env1 = bound(Placeholder, Type, Env#env{type_state = foreign_effect(Type, TypeState1)}),
    placeholder_requirement(Declaration, Placeholder, shown_requirement(Declaration, Type, Env),
                            Env1);
signature_shape(_, _, Env) ->
    Env.

%% Report §4.9: each member a requirement names, with the type variable of
%% the signature it names, which stands in a value position.
requirement_variables(#fn_declaration{requirement = Members}, AnnotationVariables, FunctionType,
                      TypeState) ->
    named_once(Members),
    Values = ern_types:value_variables(ern_types:substitute(FunctionType, TypeState), TypeState),
    [case AnnotationVariables of
         #{Variable := Type} ->
             {tvar, Id} = ern_types:resolve(Type, TypeState),
             lists:member(Id, Values)
                 orelse fail(Span, 'effect-variable-requirement',
                             atom_to_list(Variable) ++ " is an effect variable, and a"
                             " requirement names a type variable in a value position"),
             {{tvar, Id}, Member};
         _ ->
             fail(Span, 'unknown-requirement-variable',
                  atom_to_list(Variable) ++ " is no type variable of the signature")
     end
     || #member{span = Span, member_of = Variable, name = Member} <- Members].

%% Report §4.9, §11.5: a requirement names each member once; the second
%% naming is the error, the first labeled.
named_once(Members) ->
    lists:foldl(fun(#member{span = Span, member_of = Variable, name = Name}, Seen) ->
                    case Seen of
                        #{{Variable, Name} := First} ->
                            fail(Span, 'duplicate-requirement',
                                 "the requirement names " ++ atom_to_list(Variable) ++ "."
                                 ++ atom_to_list(Name) ++ " twice",
                                 [{ern_diagnostic:span(First), "first named here"}], undefined);
                        _ ->
                            Seen#{{Variable, Name} => Span}
                    end
                end, #{}, Members),
    ok.

%% A requirement's members on the placeholder that names its declaration
%% while the declaration's group is checked, so that a recursive use is
%% supplied as a later one is: a local fn's among the names bound around
%% it, a top-level one's among the module's.
placeholder_requirement(_Declaration, _Placeholder, [], Env) ->
    Env;
placeholder_requirement(#foreign_fn_declaration{member_of = MemberOf, name = Name}, _Placeholder,
                        Requirement, #env{globals = Globals} = Env) ->
    QualifiedName = value_qualified_name(Env, MemberOf, Name),
    Scheme = maps:get(QualifiedName, Globals),
    Env#env{globals = Globals#{QualifiedName => Scheme#scheme{requirement = Requirement}}};
placeholder_requirement(#fn_declaration{member_of = MemberOf, name = Name}, Placeholder,
                        Requirement, #env{locals = Locals, globals = Globals} = Env) ->
    case Locals of
        #{Name := #scheme{type = Placeholder} = Scheme} ->
            Env#env{locals = Locals#{Name => Scheme#scheme{requirement = Requirement}}};
        _ ->
            QualifiedName = value_qualified_name(Env, MemberOf, Name),
            Scheme = maps:get(QualifiedName, Globals),
            Env#env{globals = Globals#{QualifiedName => Scheme#scheme{requirement = Requirement}}}
    end.

%% Report §4.7: the type variables a foreign function's parameters mark
%% with `=`, each once, in the order they are written. A mark in the
%% result type or the effect, Rest, or a second one is an error;
%% annotation_type refuses one anywhere else.
equality_marks(Annotations, Rest) ->
    case [Variable || #t_var{equality = true} = Variable <- variable_nodes(Rest)] of
        [] -> ok;
        [#t_var{span = Span, name = Name} | _] ->
            {ErrorCode, Message, Help} = ern_ast:mark_refusal(result, Name),
            fail(Span, ErrorCode, Message, [], Help)
    end,
    Marks = [Variable || #t_var{equality = true} = Variable <- variable_nodes(Annotations)],
    lists:foldl(fun equality_mark/2, [], Marks).

equality_mark(#t_var{span = Span, name = Name}, Marked) ->
    case lists:keyfind(Name, 1, Marked) of
        {_, First} ->
            Text = atom_to_list(Name),
            fail(Span, 'duplicate-mark',
                 Text ++ " is marked twice", [{ern_diagnostic:span(First), "first here"}],
                 "write `" ++ Text ++ "=` once; it marks every occurrence of " ++ Text);
        false -> Marked ++ [{Name, Span}]
    end.

%% The type variables of syntactic types, each occurrence in the order it
%% is written.
variable_nodes(#t_var{} = Variable) -> [Variable];
variable_nodes(Node) when is_tuple(Node) -> variable_nodes(tuple_to_list(Node));
variable_nodes(Nodes) when is_list(Nodes) -> lists:append([variable_nodes(Node) || Node <- Nodes]);
variable_nodes(_) -> [].

%% Syntactic types with every equality mark taken off.
unmarked(#t_var{} = Variable) -> Variable#t_var{equality = false};
unmarked(Node) when is_tuple(Node) -> list_to_tuple(unmarked(tuple_to_list(Node)));
unmarked(Nodes) when is_list(Nodes) -> [unmarked(Node) || Node <- Nodes];
unmarked(Other) -> Other.

%% Report §9.4: `Io.show` needs `a.show`, the requirement its type
%% states; a foreign function declares none of its own.
shown_requirement(#foreign_fn_declaration{member_of = undefined, name = show},
                  {tfn, [{tvar, Id}], _, _}, #env{namespace = ['Io']}) ->
    [{Id, show}];
shown_requirement(_, _, _) ->
    [].

%% A parameter's type as its annotation shapes it, a fresh variable where
%% it has none.
param_type(#param{annotation = undefined}, AnnotationVariables, Env) ->
    {Type, TypeState} = ern_types:fresh(Env#env.type_state),
    {Type, AnnotationVariables, TypeState};
param_type(#param{annotation = Syntax}, AnnotationVariables, Env) ->
    annotation_type(Syntax, AnnotationVariables, Env).

set_declaration_scheme(#fn_declaration{} = Declaration, Scheme) ->
    Declaration#fn_declaration{scheme = Scheme};
set_declaration_scheme(#let_declaration{} = Declaration, Scheme) ->
    Declaration#let_declaration{scheme = Scheme};
set_declaration_scheme(#foreign_fn_declaration{} = Declaration, Scheme) ->
    Declaration#foreign_fn_declaration{scheme = Scheme};
set_declaration_scheme(Declaration, _) -> Declaration.

check_value(#fn_declaration{span = Span, params = Params, result_type = ResultAnnotation,
                            effect = Effect, requirement = Requirement} = Declaration,
            Placeholder, Env) ->
    %% report §3.9: a local fn's signature shares the enclosing one's
    %% variables; at top level there are none
    {TypedParams, ParamTypes, Env1, AnnotationVariables} =
        bind_params(Params, Env, Env#env.annotation_variables),
    {ResultType, EffectType, AnnotationVariables1, TypeState} =
        result_types(ResultAnnotation, Effect, AnnotationVariables, Env1),
    FunctionType = {tfn, ParamTypes, EffectType, ResultType},
    %% report §4.5, §11.5: a recursive call is at the definition's own type,
    %% so the name has it before the body is read, and a call at another
    %% type is refused at its argument, as any call is
    Env2 = unify_at(Span, Placeholder, FunctionType, Env1#env{type_state = TypeState},
                    "recursive use does not match the definition"),
    TypeState1 = Env2#env.type_state,
    Origin = effect_origin(declaration_name(Declaration), ResultAnnotation, Effect, ResultType,
                           EffectType, TypeState1),
    %% report §4.9: the declaration's requirement is in force in its body,
    %% beside the enclosing declarations' for the variables it shares
    Name = declaration_name(Declaration),
    Members = [Member#member{type = maps:get(Variable, AnnotationVariables1)}
               || #member{member_of = Variable} = Member <- Requirement],
    Signature = [{Variable, VariableName, Name}
                 || VariableName := Variable <- AnnotationVariables1,
                    not is_map_key(VariableName, Env#env.annotation_variables)],
    {_, Declared} = declaration_key(Declaration),
    Env3 = with_rigid(maps:to_list(AnnotationVariables1),
                      Env2#env{type_state = ern_types:value_positions_marked(FunctionType,
                                                                            TypeState1),
                               effect = EffectType,
                               pending = [], deferred = [], standing = [], mailboxes = [],
                               receives = [], annotation_variables = AnnotationVariables1,
                               effect_origin = Origin,
                               declared_none = declares_none(ResultAnnotation, Effect),
                               receiving_use = undefined,
                               requirement = [{Variable, Member}
                                              || #member{type = Variable, name = Member}
                                                     <- Members]
                                             ++ Env#env.requirement,
                               signature = Signature ++ Env#env.signature,
                               definition = {fn, Name}, function = Name,
                               functions = [Declared | Env#env.functions],
                               definition_type = FunctionType,
                               definition_level = ern_types:level(TypeState1)}),
    early_compare_shape(Declaration, ResultAnnotation, FunctionType, Env3),
    {TypedBody, Env4} = checked_body(Declaration, ResultType, Placeholder, Env3),
    Env5 = unify_at(Span, Placeholder, FunctionType, Env4,
                    "recursive use does not match the definition"),
    {Declaration#fn_declaration{params = TypedParams, requirement = Members, body = TypedBody},
     post(Span, FunctionType, Env5), restore_scope(Env5, Env)};
check_value(#let_declaration{span = Span, name = Name, annotation = Annotation,
                             body = Body} = Declaration,
            Placeholder, Env) ->
    {AnnotationType, AnnotationVariables, TypeState} =
        case Annotation of
            undefined -> {undefined, #{}, Env#env.type_state};
            _ -> annotation_type(Annotation, #{}, Env)
        end,
    %% report §4.6: a top-level initializer is a body of mailbox type Never,
    %% which may spawn, send, and call, and receives no message
    Origin = #effect_origin{what = top_let, span = Span,
                            label = "the initializer of " ++ declaration_name(Declaration)
                                    ++ " runs as a body of mailbox type Never",
                            help = "receive in a process the initializer spawns"},
    Env1 = with_rigid(maps:to_list(AnnotationVariables),
                      Env#env{type_state = TypeState, effect = ?NEVER, pending = [],
                              deferred = [], standing = [], mailboxes = [], receives = [],
                              annotation_variables = AnnotationVariables,
                              declared_none = false, receiving_use = undefined,
                              definition = {'let', declaration_name(Declaration)},
                              %% report §3.9: a lambda that is the whole initializer
                              %% is generalized with it, and may name variables of
                              %% its own
                              generalizing = is_record(Body, e_lambda),
                              binder = {ern_ast:span(Body), Declaration#let_declaration.name},
                              effect_origin = Origin}),
    {TypedBody, BodyType, Env2} =
        case AnnotationType of
            undefined -> infer(Body, Env1);
            _ -> check_expr(Body, AnnotationType,
                            {annotated, "the value does not have the declared type",
                             {'let', atom_to_list(Name), Annotation}},
                            annotation_origin(Annotation, AnnotationType, Env1), Env1)
        end,
    %% report §8.5, §11.5: only a use in the let's own group binds its
    %% placeholder, and a group holding the let and a use of it is a cycle
    %% through the let, refused with its own error; a mismatch here follows
    %% from that one, so it is not reported and the let keeps its body's type
    Env3 = case ern_types:unify(BodyType, Placeholder, Env2#env.type_state) of
               {ok, TypeState1} ->
                   case rigid_kept(Env2#env.rigid, TypeState1) of
                       true -> Env2#env{type_state = TypeState1};
                       false -> Env2
                   end;
               {error, _} ->
                   Env2
           end,
    {Declaration#let_declaration{body = TypedBody}, post(Span, BodyType, Env3),
     restore_scope(Env3, Env)};
check_value(#foreign_fn_declaration{span = Span, params = Params, implementation = Implementation,
                                    implementation_span = ImplementationSpan} = Declaration,
            _Placeholder, Env) ->
    distinct_param_names(Params),
    %% report §8.4: the implementation is module:function/arity; report
    %% §11.5: the error stands at the string
    ErrorSpan = case ImplementationSpan of
                    undefined -> Span;
                    _ -> ImplementationSpan
                end,
    case foreign_implementation(Implementation) of
        {ok, {_, _, Arity}} when Arity =:= length(Params) -> ok;
        {ok, {_, _, Arity}} ->
            Count = length(Params),
            fail(ErrorSpan, 'implementation-arity',
                 io_lib:format("the implementation names arity ~B, and ~s has ~B"
                                          " parameter~s",
                                          [Arity, declaration_name(Declaration), Count,
                                           plural(Count)]));
        {too_long, Part, Name} ->
            fail(ErrorSpan, 'host-name-too-long',
                 ern_namespace:host_name_text("the implementation's " ++ Part
                                                         ++ " name", Name));
        untaken_module ->
            malformed_implementation(ErrorSpan, Declaration,
                                     "the host takes a module's name of Latin-1 characters,"
                                     " and no control character");
        blank_module ->
            malformed_implementation(ErrorSpan, Declaration,
                                     "the host takes a module's name with a visible character");
        %% report §11.1: a unit's functions are named by their position
        {unit, Module} ->
            fail(ErrorSpan, 'implementation-names-unit',
                 "the implementation names " ++ Module ++ ", a unit of Ernest's,"
                 " whose functions are named by their position", [],
                 "call an Ernest function by its name, and name the host's own module here");
        error ->
            Count = length(Params),
            malformed_implementation(ErrorSpan, Declaration,
                                     lists:flatten(io_lib:format(
                                                     "write the host's module and function and"
                                                     " the arity ~B, as `module:function/~B`,"
                                                     " each as Erlang writes an atom",
                                                     [Count, Count])))
    end,
    %% its type is its signature's, which signature_shape gave it
    {Declaration, none, Env}.

%% Report §8.4: an implementation written otherwise than §8.4 says, or
%% whose module's name is otherwise, refused at Span, its string, in one
%% message whatever is wrong, with Help, which says what is.
-spec malformed_implementation(ern_diagnostic:position() | ern_diagnostic:span(),
                               #foreign_fn_declaration{}, string()) -> no_return().
malformed_implementation(Span, Declaration, Help) ->
    fail(Span, 'malformed-implementation',
         "the implementation of " ++ declaration_name(Declaration)
         ++ " is not written `module:function/arity`", [], Help).

post(Span, Type, Env) ->
    #post_check{span = Span, type = Type, effect = Env#env.effect,
                effect_origin = Env#env.effect_origin, rigid = Env#env.rigid,
                pending = Env#env.pending, deferred = Env#env.deferred,
                standing = Env#env.standing, mailboxes = Env#env.mailboxes,
                receives = Env#env.receives, requirement = Env#env.requirement,
                signature = Env#env.signature, definition = Env#env.definition}.

%% Report §3.9: a foreign fn's effect is its own, and so process-only,
%% unless it is the effect of one of its parameters' function types, where
%% it is that callback's and the function is effect-polymorphic.
foreign_effect({tfn, Params, {tvar, Id} = Effect, _}, TypeState) ->
    case lists:any(fun(Param) -> parameter_effect(Param, Id) end, Params) of
        true -> TypeState;
        false -> ern_types:add_restriction(Effect, process_only, TypeState)
    end;
foreign_effect(_, TypeState) -> TypeState.

parameter_effect({tfn, _, {tvar, Id}, _}, Id) -> true;
parameter_effect(_, _) -> false.

%% Report §8.4: the implementation name of a foreign fn, module:function/arity,
%% the module and the function each written as Erlang writes an atom
%% (atom_name/1), the module's not empty, the function an operator `erlang`
%% exports too, with no white space outside quotes and the arity in decimal
%% digits; the arity is read from the end, since an operator may hold a `/`.
%%
%% Report §8.4: a module whose name, its quotes and escapes read, the host
%% does not take is answered `untaken_module` or `blank_module` whatever
%% its length (module_name/1); a function's name holds any character.
%%
%% Report §11.1: a module or function name the host does not hold, its
%% quotes and escapes read, is answered `{too_long, Part, Name}` before any
%% atom is made of it, and a module that is a unit, `ern@` and a path,
%% `{unit, Module}`, written as Erlang writes it, since a unit's functions
%% are named by their position and an Ernest function is called by its
%% name.
-spec foreign_implementation(binary()) ->
          {ok, {atom(), atom(), non_neg_integer()}} | untaken_module | blank_module
          | {too_long, string(), string()} | {unit, string()} | error.
foreign_implementation(Implementation) ->
    maybe
        [_ | _] = Text ?= unicode:characters_to_list(Implementation),
        {ok, [_ | _] = Module, ":" ++ Rest} ?= atom_name(Text),
        {ok, FunctionText, Arity} ?= arity_parted(Rest),
        {ok, Function} ?= function_name(FunctionText),
        named(Module, Function, Arity)
    else
        _ -> error
    end.

%% The text before an implementation's arity and the arity, the digits
%% after its last `/`.
arity_parted(Text) ->
    case lists:splitwith(fun is_digit/1, lists:reverse(Text)) of
        {[_ | _] = Arity, [$/ | Function]} ->
            {ok, lists:reverse(Function), list_to_integer(lists:reverse(Arity))};
        _ ->
            error
    end.

named(Module, Function, Arity) ->
    TooLong = [{Part, Name} || {Part, Name} <- [{"module", Module}, {"function", Function}],
                               length(Name) > ern_namespace:host_name_limit()],
    case {module_name(Module), TooLong} of
        {taken, [{Part, Name} | _]} ->
            {too_long, Part, Name};
        {taken, []} ->
            case Module of
                "ern@" ++ _ ->
                    {unit, unicode:characters_to_list(ern_namespace:atom_text(Module))};
                _ ->
                    {ok, {list_to_atom(Module), list_to_atom(Function), Arity}}
            end;
        {Untaken, _} ->
            Untaken
    end.

%% Report §8.4: whether the host's compiler takes Module, its escapes
%% read, as a module's name, its own or a call's: each character lies from
%% U+0020 to U+007E or from U+00A0 to U+00FF, Latin-1's but its controls,
%% `untaken_module` otherwise; at least one of them is not U+0020, U+00A0
%% or U+00AD, which the host does not see, `blank_module` otherwise, an
%% empty name among them; `taken` where both hold.
module_name(Module) ->
    IsLatin1 = fun(Character) ->
                       Character >= 16#20 andalso Character =< 16#7E
                           orelse Character >= 16#A0 andalso Character =< 16#FF
               end,
    IsBlank = fun(Character) -> lists:member(Character, [16#20, 16#A0, 16#AD]) end,
    case {lists:all(IsLatin1, Module), lists:all(IsBlank, Module)} of
        {false, _} -> untaken_module;
        {true, true} -> blank_module;
        {true, false} -> taken
    end.

%% Report §8.4: the function of an implementation, an operator `erlang`
%% exports or an atom with nothing after it.
function_name(Text) ->
    case lists:member(Text, erlang_operators()) of
        true ->
            {ok, Text};
        false ->
            case atom_name(Text) of
                {ok, Name, []} -> {ok, Name};
                _ -> error
            end
    end.

%% Report §8.4: the functions `erlang` exports whose names are operators,
%% which an implementation names bare; a test holds the list to the host's.
erlang_operators() ->
    ["!", "*", "+", "++", "-", "--", "/", "/=", "<", "=/=", "=:=", "=<", "==", ">", ">="].

%% Report §8.4: the name of the atom Text begins with, as erl_scan reads
%% it, and the text after it: bare, as ern_namespace:unquoted_atom/1 reads
%% one, a reserved word among them, or between single quotes, each escape
%% read as erl_scan reads it.
atom_name([$' | Text]) ->
    quoted(Text, []);
atom_name(Text) ->
    ern_namespace:unquoted_atom(Text).

quoted([$' | Rest], Name) ->
    {ok, lists:reverse(Name), Rest};
quoted([$\\ | Text], Name) ->
    case escaped(Text) of
        {ok, Character, Rest} -> quoted(Rest, [Character | Name]);
        error -> error
    end;
quoted([Character | Rest], Name) ->
    case is_unicode(Character) of
        true -> quoted(Rest, [Character | Name]);
        false -> error
    end;
quoted([], _) ->
    error.

%% Report §8.4: the character an escape inside quotes stands for, read from
%% the text after its `\` as erl_scan reads it: one to three octal digits,
%% `x` and two hexadecimal digits or any number of them between braces, `^`
%% and the character of a control, one of the nine letters that name a
%% control, and else the character itself.
escaped([Digit | _] = Text) when Digit >= $0, Digit =< $7 ->
    {Digits, _} = lists:splitwith(fun is_octal/1, lists:sublist(Text, 3)),
    {ok, list_to_integer(Digits, 8), lists:nthtail(length(Digits), Text)};
escaped("x{" ++ Text) ->
    maybe
        {[_ | _] = Digits, "}" ++ Rest} ?= lists:splitwith(fun is_hexadecimal/1, Text),
        %% a number past six digits after its zeros is no character, and
        %% is never made
        true ?= length(lists:dropwhile(fun(Digit) -> Digit =:= $0 end, Digits)) =< 6,
        Character = list_to_integer(Digits, 16),
        true ?= is_unicode(Character),
        {ok, Character, Rest}
    else
        _ -> error
    end;
escaped([$x, High, Low | Rest]) ->
    case is_hexadecimal(High) andalso is_hexadecimal(Low) of
        true -> {ok, list_to_integer([High, Low], 16), Rest};
        false -> error
    end;
escaped([$x | _]) ->
    error;
escaped([$^, $? | Rest]) ->
    {ok, 16#7F, Rest};
escaped([$^, Character | Rest]) when Character >= $@, Character =< $_;
                                     Character >= $a, Character =< $z ->
    {ok, Character band 16#1F, Rest};
escaped([$^ | _]) ->
    error;
escaped([Character | Rest]) ->
    case is_unicode(Character) of
        true -> {ok, control(Character), Rest};
        false -> error
    end;
escaped([]) ->
    error.

control($n) -> $\n;
control($r) -> $\r;
control($t) -> $\t;
control($v) -> $\v;
control($b) -> $\b;
control($f) -> $\f;
control($e) -> $\e;
control($s) -> $\s;
control($d) -> $\d;
control(Character) -> Character.

is_digit(Character) -> Character >= $0 andalso Character =< $9.

is_octal(Character) -> Character >= $0 andalso Character =< $7.

is_hexadecimal(Character) ->
    is_digit(Character) orelse Character >= $a andalso Character =< $f
        orelse Character >= $A andalso Character =< $F.

%% A character erl_scan takes inside quotes: a code point but a surrogate,
%% U+FFFE and U+FFFF.
is_unicode(Character) ->
    Character >= 0 andalso Character =< 16#10FFFF
        andalso not (Character >= 16#D800 andalso Character =< 16#DFFF)
        andalso Character =/= 16#FFFE andalso Character =/= 16#FFFF.

%% Parameters bind pattern variables monomorphically; annotation variables
%% are shared across the parameters and the result annotation.
bind_params(Params, Env, AnnotationVariables) ->
    distinct_param_names(Params),
    {Typed, {Env1, AnnotationVariables1}} =
        lists:mapfoldl(fun bind_param/2, {Env, AnnotationVariables}, Params),
    {TypedParams, Types} = lists:unzip(Typed),
    Bound = #{Name => {maps:get(Name, Env1#env.locals), Pattern}
              || #param{pattern = Pattern} <- Params, Name <- binder_names(Pattern)},
    {TypedParams, Types, Env1#env{parameters = maps:merge(Env1#env.parameters, Bound)},
     AnnotationVariables1}.

%% The names a parameter's pattern binds, in their order.
binder_names(Pattern) ->
    [Name || {Name, _, _} <- ern_ast:pattern_binders(Pattern)].

%% Report §4.5: each name appears at most once among a function's
%% parameters, a lambda's and a foreign fn's alike, as a variable does in
%% a pattern; the second is refused and the first labeled (§11.5), the
%% first repeated name as written where several are. A name twice in one
%% parameter's pattern is the pattern's error (check_pattern/2).
distinct_param_names(Params) ->
    lists:foldl(fun(#param{pattern = Pattern}, Seen) ->
                    All = [{Name, Span} || {Name, Span, _} <- ern_ast:pattern_binders(Pattern)],
                    Binders = [Binder || {Name, _} = Binder <- All,
                                         lists:keyfind(Name, 1, All) =:= Binder],
                    [fail(Span, 'duplicate-variable',
                          "parameter " ++ atom_to_list(Name) ++ " appears twice",
                          [{ern_diagnostic:span(First), "first bound here"}], undefined)
                     || {Name, Span} <- Binders, {_, First} <- [lists:keyfind(Name, 1, Seen)]],
                    Binders ++ Seen
                end, [], Params),
    ok.

bind_param(#param{span = Span, pattern = Pattern, annotation = Annotation} = Param,
           {Env, AnnotationVariables}) ->
    whole_pattern(Pattern, Env),
    {TypedPattern, PatternType, Bindings, Env1} = check_pattern(Pattern, Env),
    irrefutable(Pattern, Env1) orelse fail(Span, 'refutable-parameter',
                                           "a parameter pattern must be irrefutable", [],
                                           "take the value whole, and match on it in the body"),
    {AnnotationVariables1, Env2} =
        param_annotation(Annotation, Pattern, PatternType, AnnotationVariables, Env1),
    {{Param#param{pattern = TypedPattern}, PatternType},
     {bind_locals(Bindings, Env2), AnnotationVariables1}}.

%% A parameter's pattern against its annotation, the annotation's new
%% variables added to those of the signature.
param_annotation(undefined, _Pattern, _PatternType, AnnotationVariables, Env) ->
    {AnnotationVariables, Env};
param_annotation(Annotation, Pattern, PatternType, AnnotationVariables, Env) ->
    {AnnotationType, Extended, TypeState} = annotation_type(Annotation, AnnotationVariables, Env),
    Annotated = Env#env{type_state = TypeState},
    {Extended, unify_at(ern_ast:span(Pattern), AnnotationType, PatternType, Annotated,
                        {pattern, "the parameter pattern does not fit its annotation",
                         bound_names(Pattern)},
                        annotation_origin(Annotation, AnnotationType, Annotated))}.

%% The result type and the effect a function's annotation writes, fresh
%% variables where it writes none.
result_types(undefined, _Effect, AnnotationVariables, Env) ->
    {ResultType, TypeState1} = ern_types:fresh(Env#env.type_state),
    {EffectType, TypeState2} = ern_types:fresh(TypeState1),
    {ResultType, EffectType, AnnotationVariables, TypeState2};
result_types(ResultAnnotation, Effect, AnnotationVariables, Env) ->
    {ResultType, AnnotationVariables1, TypeState1} =
        annotation_type(ResultAnnotation, AnnotationVariables, Env),
    {EffectType, AnnotationVariables2, TypeState2} =
        annotation_type(Effect, AnnotationVariables1, Env#env{type_state = TypeState1}),
    {ResultType, EffectType, AnnotationVariables2, TypeState2}.

%% Report §3.9, §11.5: a fn's body against its result type. An annotated
%% one is checked against the annotation, which a help writes
%% (annotated_help/5). An unannotated one is inferred against a variable
%% of its own, since its result type is no fresh one: an earlier use, or
%% the body's own recursive one, may have given it a type, and the body
%% that disagrees is the mismatch.
checked_body(#fn_declaration{result_type = undefined, body = Body} = Declaration, ResultType,
             Placeholder, Env) ->
    Name = declaration_name(Declaration),
    {Fresh, TypeState} = ern_types:fresh(Env#env.type_state),
    {TypedBody, BodyType, Use, Env1} = checked_first(Body, Fresh,
                                                     Env#env{type_state = TypeState}),
    {TypedBody, unify_at(ern_ast:span(Body), ResultType, BodyType, Env1,
                         "the body does not have the result type " ++ Name ++ "'s uses give it",
                         receiving_origin(giving_use(Name, Placeholder, ResultType, Env1), Use,
                                          {ResultType, TypedBody}, Env1#env.type_state))};
checked_body(#fn_declaration{result_type = ResultAnnotation, body = Body} = Declaration,
             ResultType, _Placeholder, Env) ->
    {TypedBody, _, Env1} =
        check_expr(Body, ResultType,
                   {annotated, "the body does not have the declared result type",
                    {result, Declaration}},
                   result_origin(ResultAnnotation, ResultType, Env), Env),
    {TypedBody, Env1}.

%% Report §11.5: an expression checked where nothing fixed its type,
%% Expected a fresh variable, as a first branch is (check_expr/5), with the
%% use its mismatch labels where it is a lambda (lambda/2), and undefined
%% where it is not.
checked_first(#e_lambda{} = Expr, Expected, Env) ->
    {Typed, Type, Use, Env1} = lambda(Expr, Env),
    {Typed, Type, Use, bound(Expected, Type, Env1)};
checked_first(Expr, Expected, Env) ->
    {Typed, Type, Env1} = check_expr(Expr, Expected, undefined, undefined, Env),
    {Typed, Type, undefined, Env1}.

%% Report §11.5: the use that gave a definition its result type, the last
%% at which the result was still undetermined, as the label of a body that
%% disagrees; undefined where no use gave it one.
giving_use(Name, {tvar, Id}, ResultType, #env{uses = Uses, type_state = TypeState}) ->
    case [Span || {Span, true} <- maps:get(Id, Uses, [])] of
        [Span | _] ->
            {Span, "this use gives " ++ Name ++ "'s result as "
                   ++ ern_types:format(ResultType, TypeState)};
        [] ->
            undefined
    end.

result_rule(undefined, _Rule) -> undefined;
result_rule(_ResultAnnotation, Rule) -> Rule.

%% Report §11.5: a result annotation is the origin of the body's expected
%% type, which labels a body that disagrees.
result_origin(undefined, _ResultType, _Env) -> undefined;
result_origin(ResultAnnotation, ResultType, Env) ->
    {ern_ast:span(ResultAnnotation),
     "result type " ++ ern_types:format(ResultType, Env#env.type_state) ++ " declared here"}.

annotation_origin(Annotation, AnnotationType, Env) ->
    {ern_ast:span(Annotation),
     "declared " ++ ern_types:format(AnnotationType, Env#env.type_state) ++ " here"}.

%% Report §11.5: the origin of the function's effect, which an effect error
%% labels: a `receiving`, or a result type without one. A result type that
%% is a function type ending in a `receiving` has that `receiving` as its
%% own (Appendix A), which the label says, and the help writes the
%% function's mailbox type after the result type in parentheses. Name:
%% what the function is named in an error.
effect_origin(_Name, undefined, undefined, _ResultType, _EffectType, _TypeState) -> undefined;
effect_origin(Name, ResultAnnotation, undefined, ResultType, _EffectType, TypeState) ->
    Span = ern_ast:span(ResultAnnotation),
    case ending_receiving_removed(ResultAnnotation, ResultType) of
        undefined ->
            #effect_origin{what = Name, span = Span,
                           label = "`: " ++ ern_types:format(ResultType, TypeState)
                                   ++ "` without `receiving` declares that " ++ Name
                                   ++ " receives nothing",
                           help = {receiving, Name}};
        %% report §3.12, §11.5: a `receiving` an alias's expansion holds
        %% is the alias's, and the mailbox type is written after it, or
        %% after the result type in parentheses where the alias ends it
        {alias, Alias, Written, Where} ->
            Help = case Where of
                       whole -> {after_alias, Written};
                       within -> {after_result, Name, ern_ast:type_text(ResultAnnotation, written)}
                   end,
            #effect_origin{what = Name, span = Span,
                           label = "the `receiving` is " ++ Alias ++ "'s, and " ++ Name
                                   ++ " receives nothing",
                           help = Help};
        Removed ->
            #effect_origin{what = Name, span = Span,
                           label = "the `receiving` here is the result type's, and " ++ Name
                                   ++ " receives nothing",
                           help = {after_result, Name, ern_types:format(Removed, TypeState)}}
    end;
effect_origin(Name, _ResultAnnotation, Effect, _ResultType, EffectType, TypeState) ->
    #effect_origin{what = Name, span = ern_ast:span(Effect),
                   label = Name ++ " is declared `receiving "
                           ++ ern_types:format(EffectType, TypeState) ++ "` here"}.

%% Report §11.5, Appendix A: the result type, Type, of a result annotation
%% that is a function type ending in a `receiving`, without that one
%% `receiving`: the first met down the chain of results, through function
%% types that have none, parentheses making no node. A function type a
%% parameter's or another type's argument holds is not where the chain
%% goes, and an annotation that ends in no `receiving` is undefined.
%% Report §3.12: a type name whose type is a function type is an alias,
%% whose expansion's chain ending in a `receiving` is {alias, Alias,
%% Written, Where}: its name and the alias as written, the whole annotation
%% or within its chain.
ending_receiving_removed(#t_fn{effect = undefined, result_type = Result},
                         {tfn, Params, Effect, ResultType}) ->
    case ending_receiving_removed(Result, ResultType) of
        undefined -> undefined;
        {alias, Alias, Written, _} -> {alias, Alias, Written, within};
        Removed -> {tfn, Params, Effect, Removed}
    end;
ending_receiving_removed(#t_fn{}, {tfn, Params, _Effect, ResultType}) ->
    {tfn, Params, none, ResultType};
ending_receiving_removed(#t_named{written = Written, name = Name} = Annotation,
                         {tfn, _, _, _} = Type) ->
    case receives_along(Type) of
        true -> {alias, ern_namespace:text(Written ++ [Name]),
                 ern_ast:type_text(Annotation, written), whole};
        false -> undefined
    end;
ending_receiving_removed(_Annotation, _Type) ->
    undefined.

%% Whether a function type's chain of results ends in a `receiving`.
receives_along({tfn, _, none, Result}) -> receives_along(Result);
receives_along({tfn, _, _, _}) -> true;
receives_along(_) -> false.

%% Report §8.1: an exported `main` of no parameters is the entry point a
%% module's run starts, which `--main` may name otherwise.
is_entry(#fn_declaration{export = true, member_of = undefined, name = main, params = []}) ->
    true;
is_entry(_) ->
    false.

%% Report §4.5: whether a function, a `fn` or a lambda, is written `: T`
%% without `receiving`, over whose body a call of `self` or `monitor`
%% leaves its variable free.
declares_none(undefined, _Effect) -> false;
declares_none(_ResultAnnotation, Effect) -> Effect =:= undefined.

declaration_name(Declaration) ->
    {MemberOf, Name} = declaration_key(Declaration),
    local_name(MemberOf, Name).

bind_locals(Bindings, #env{locals = Locals, generalized = Generalized} = Env) ->
    Bind = fun({Name, Type}, Acc) -> Acc#{Name => ern_types:monomorphic(Type)} end,
    Env#env{locals = lists:foldl(Bind, Locals, Bindings),
            generalized = maps:without([Name || {Name, _} <- Bindings], Generalized)}.

%% Report §5.4, §5.9, §5.10: Inner, the environment as an inner scope ends,
%% with the scope of Outer, where it began, back: its locals, which of them
%% are generalized, and its local fns' parameters, so that what the inner
%% scope bound is its own.
restored_scope(#env{locals = Locals, generalized = Generalized, local_fn_params = LocalFnParams},
               Inner) ->
    Inner#env{locals = Locals, generalized = Generalized, local_fn_params = LocalFnParams}.

%%
%% Post checks per definition
%%

post_checks(Declaration, none, Env) ->
    {Declaration, Env};
post_checks(Declaration,
            #post_check{span = Span, type = Type, effect = Effect, effect_origin = Origin,
                        rigid = Rigid, pending = Pending, deferred = Deferred,
                        standing = Standing, mailboxes = Mailboxes, receives = Receives,
                        requirement = Requirement, signature = Signature,
                        definition = Definition},
            Env) ->
    %% report §11.5: its messages print under the names its annotations
    %% write, as its inference's did
    Solved = solve_deferred(with_rigid(Rigid,
                                       Env#env{effect = Effect, effect_origin = Origin,
                                               pending = Pending, deferred = Deferred,
                                               standing = Standing, mailboxes = Mailboxes,
                                               receives = Receives, requirement = Requirement,
                                               signature = Signature,
                                               definition = Definition})),
    %% report §4.5: what a call left free is read as the body left it,
    %% before §6.2 makes a mailbox type nothing fixed Never
    read_standing(Type, Solved),
    entry_receives(Declaration, Type, Solved),
    %% report §6.2, §3.11: the definition's inference ends here, and a
    %% spawned function's mailbox type nothing fixed is Never before
    %% anything reads the definition's types
    Env1 = unfixed_mailboxes(fixing_type(Declaration, Type, Solved), Solved),
    %% report §4.9: what each use of a requirement is supplied with, read
    %% now that the definition's types are known
    {Supplied, Env2} = supplied(Declaration,
                                Env1#env{definition_type = Type,
                                         definition_level = ern_types:level(Env1#env.type_state)}),
    TypedBody = body(Supplied),
    rigid_annotation_variables(Span, Rigid, Env2),
    ern_exhaust:check(TypedBody, Env2),
    check_pending_restrictions(TypedBody, Env2),
    %% the lesser error last, so that a restriction the body breaks is what
    %% a refusal names first
    needless_effect(Declaration, Type, Env2),
    {Supplied, with_rigid(Env#env.rigid,
                          Env2#env{effect = Env#env.effect, effect_origin = Env#env.effect_origin,
                                   pending = Env#env.pending, deferred = Env#env.deferred,
                                   standing = Env#env.standing,
                                   mailboxes = Env2#env.mailboxes ++ Env#env.mailboxes,
                                   receives = Env2#env.receives ++ Env#env.receives,
                                   requirement = Env#env.requirement,
                                   signature = Env#env.signature,
                                   definition = Env#env.definition,
                                   definition_type = Env#env.definition_type,
                                   definition_level = Env#env.definition_level})}.

%% Report §6.2, §3.11, Appendix E.21: as a definition of type Type ends,
%% each mailbox type its spawns', computes' and runs' functions were given
%% that is still a variable of its own, which no annotation names, is
%% Never, a process-only one among them, since Never is a type; but one
%% each call fixes, which a parameter's type holds or which is the
%% definition's own mailbox type, keeps. One an enclosing definition holds
%% stays for that definition's end, and a variable inside a mailbox type is
%% none of these.
%%
%% Report §6.8: a `receive` with a pattern clause whose mailbox type is now
%% Never waits for what cannot come, and is refused, named for the function
%% whose mailbox type the end made Never, and as one at a type with no
%% constructor, Never among them, is where the body made it so; one an
%% enclosing definition holds is read at that one's end.
unfixed_mailboxes(Type, #env{mailboxes = Mailboxes, receives = Receives,
                             type_state = TypeState} = Env) ->
    Called = called_variables(Type, TypeState),
    Unfixed = [{Mailbox, What, ern_types:unfixed(Mailbox, TypeState)}
               || {Mailbox, What} <- Mailboxes],
    Ended = [{Id, What} || {Mailbox, What, own} <- Unfixed,
                           {tvar, Id} <- [ern_types:resolve(Mailbox, TypeState)],
                           not lists:member(Id, Called)],
    Never = lists:foldl(fun({Id, _}, Acc) -> bound(?NEVER, {tvar, Id}, Acc) end, Env, Ended),
    lists:foreach(fun({Span, Mailbox, _}) ->
                      case ern_types:resolve(Mailbox, TypeState) of
                          {tvar, Id} ->
                              case lists:keyfind(Id, 1, Ended) of
                                  {Id, What} -> never_waits(Span, What);
                                  false -> ok
                              end;
                          Resolved ->
                              not is_no_constructor(Resolved, Env)
                                  orelse never_receives(Span, Resolved, undefined, Env)
                      end
                  end, lists:reverse(Receives)),
    TypeState1 = Never#env.type_state,
    Never#env{mailboxes = [{Mailbox, What} || {Mailbox, What, enclosing} <- Unfixed],
              receives = [Receive || {_, Mailbox, _} = Receive <- Receives,
                                     ern_types:unfixed(Mailbox, TypeState1) =:= enclosing]}.

%% Report §11.2, §6.2: the type of a definition by whose calls a spawned
%% function's mailbox type is fixed: an input at the prompt that is a
%% `let` with `<-` takes the rest the session stands for as a parameter,
%% one no program writes, `$rest`, which fixes nothing, so that its
%% mailbox types are Never as at a block's end.
fixing_type(#fn_declaration{params = Params}, Type, #env{type_state = TypeState}) ->
    case ern_types:resolve(Type, TypeState) of
        {tfn, ParamTypes, Effect, Result} when length(ParamTypes) =:= length(Params) ->
            {tfn, [ParamType || {#param{pattern = Pattern}, ParamType}
                                    <- lists:zip(Params, ParamTypes),
                                not is_session_rest(Pattern)],
             Effect, Result};
        _ ->
            Type
    end;
fixing_type(_Declaration, Type, _Env) ->
    Type.

is_session_rest(#p_var{name = Name}) -> hd(atom_to_list(Name)) =:= $$;
is_session_rest(_Pattern) -> false.

%% Report §8.1, §6.8: the entry point's process has mailbox Never where its
%% mailbox type is a variable, so a `receive` with a pattern clause at that
%% variable waits for what cannot come, and is refused.
entry_receives(Declaration, Type, #env{receives = Receives, type_state = TypeState}) ->
    case {is_entry(Declaration), ern_types:resolve(Type, TypeState)} of
        {true, {tfn, [], Effect, _}} ->
            Variable = ern_types:resolve(Effect, TypeState),
            lists:foreach(fun({Span, Mailbox, _}) ->
                              ern_types:resolve(Mailbox, TypeState) =/= Variable
                                  orelse never_waits(Span, "main")
                          end, [Receive || is_tuple(Variable), element(1, Variable) =:= tvar,
                                           Receive <- lists:reverse(Receives)]);
        _ ->
            ok
    end.

%% Report §6.2: the variables each call of a definition of type Type fixes,
%% those its parameters' types hold and its own mailbox type, and so of the
%% function it answers, whose parameters are the definition's as a curried
%% function's are, `fn make() = fn(f) = spawn(f)` as `fn start(f)`, and an
%% input at the prompt that binds a lambda as a `let` in a block binds it
%% (§11.2).
called_variables(Type, TypeState) ->
    case ern_types:resolve(Type, TypeState) of
        {tfn, Params, Effect, Result} ->
            ern_types:free_variables({ttuple, Params}, TypeState)
                ++ ern_types:free_variables(Effect, TypeState)
                ++ called_variables(Result, TypeState);
        _ ->
            []
    end.

%% Report §6.2, §3.11, Appendix E.21: the mailbox type of the function a
%% spawn, a compute or a run is given, at the instance of its name,
%% wherever the name is used, with the words a refusal names the function
%% by; none for any other name. `Process.runEach`'s function takes an
%% element, and each other takes none.
spawned_mailbox(Referent, {tfn, Params, _, _}) ->
    case spawned_position(Referent) of
        none ->
            [];
        {Position, What} ->
            case lists:nth(Position, Params) of
                {tfn, _, Mailbox, _} -> [{Mailbox, What}];
                _ -> []
            end
    end;
spawned_mailbox(_, _) ->
    [].

%% Report §6.2, §11.5: a call written as the whole of the argument of
%% `spawn` or `spawnMonitored` that takes the function, which wants the
%% function and not its call, with the help that writes the lambda, the
%% call as §11.5 writes it (call_text/1).
spawned_call(#e_var{referent = {prelude, [Spawn]}} = Callee,
             [#e_call{callee = Called} = Call | Rest])
  when Spawn =:= spawn, Rest =:= []; Spawn =:= spawnMonitored, length(Rest) =:= 1 ->
    Others = lists:append([", ..." || _ <- Rest]),
    {ern_diagnostic:span(ern_ast:span(Call)),
     "to start " ++ ern_ast:help_text(Called) ++ " in a process of its own, write `"
     ++ ern_ast:help_text(Callee) ++ "(fn() = " ++ call_text(Call) ++ Others ++ ")`"};
spawned_call(_Callee, _Args) ->
    none.

%% Report §6.2, Appendix E.21, E.24, E.27: the position of the function
%% among the parameters of a name that runs it in a process of its own, as
%% the checker resolved the name, and the words a refusal names it by:
%% `spawn`'s, `spawnMonitored`'s, and `Peer`'s spawns' and computes', after
%% the peer's name where one is taken, are a spawned function, and
%% `Process.run`'s, `Process.runEach`'s and `Test.faults`'s are named as
%% given to them.
-spec spawned_position(term()) -> {pos_integer(), string()} | none.
spawned_position({prelude, [spawn]}) -> {1, "a spawned function"};
spawned_position({prelude, [spawnMonitored]}) -> {1, "a spawned function"};
spawned_position(#remote_declaration{namespace = ['Peer'], member_of = undefined, name = Name}) ->
    case Name of
        spawn -> {2, "a spawned function"};
        spawnMonitored -> {2, "a spawned function"};
        compute -> {2, "a spawned function"};
        computeAnywhere -> {1, "a spawned function"};
        _ -> none
    end;
spawned_position(#remote_declaration{namespace = ['Process'], member_of = undefined, name = run}) ->
    {1, "the function given to Process.run"};
spawned_position(#remote_declaration{namespace = ['Process'], member_of = undefined,
                                     name = runEach}) ->
    {2, "the function given to Process.runEach"};
spawned_position(#remote_declaration{namespace = ['Test'], member_of = undefined, name = faults}) ->
    {1, "the function given to Test.faults"};
spawned_position(_) -> none.

%% Report §4.5, §3.9: a `fn` whose result annotation writes an effect
%% variable that §3.9 makes none receives nothing, and is written so
%% (needless/5).
needless_effect(#fn_declaration{member_of = MemberOf, name = Name, effect = #t_var{} = Effect},
                Type, #env{type_state = TypeState}) ->
    needless(local_name(MemberOf, Name), Effect, Type, [], TypeState);
needless_effect(_, _, _) ->
    ok.

%% Report §4.5, §3.9, §11.5: a function, a `fn` or a lambda, named Declared,
%% of type Type, whose result annotation writes the effect variable Effect
%% that §3.9 makes none at its end, one that nothing fixed, that no
%% definition around it holds, that no `receive` made process-only, that stands
%% nowhere else in its type and that no check waiting for the definition's
%% end holds (Held), is refused: the variable would be none at every call,
%% and the printed type already leaves it out. A body that calls `self` or
%% `monitor` without showing the address is such a body, written `: T`
%% alone (use_effect/5).
needless(Declared, #t_var{span = EffectSpan, name = Written}, Type, Held, TypeState) ->
    case ern_types:substitute(Type, TypeState) of
        {tfn, Params, {tvar, Id}, Result} ->
            Elsewhere = lists:member(Id, Held ++ ern_types:free_variables(
                                                    {ttuple, Params ++ [Result]}, TypeState)),
            Receives = lists:member(process_only, ern_types:restrictions(Id, TypeState))
                orelse ern_types:is_enclosing(Id, TypeState),
            case Elsewhere orelse Receives of
                true ->
                    ok;
                false ->
                    fail(EffectSpan, 'unused-receiving',
                         Declared ++ " receives nothing, and `receiving "
                         ++ atom_to_list(Written)
                         ++ "` names no parameter's mailbox type",
                         [], "write " ++ Declared ++ "'s type without `receiving`")
            end;
        _ ->
            ok
    end;
needless(_Declared, _Effect, _Type, _Held, _TypeState) ->
    ok.

body(#fn_declaration{body = Body}) -> Body;
body(#let_declaration{body = Body}) -> Body.

%% Report Appendix E.1: `Io.show` writes a value by the type at which the
%% name is used, as a callee or an argument, the library's own uses in
%% io.ern among them; the type is read once the definition is inferred, as
%% an operator's operand type is (§4.8), and supplied as a requirement's
%% `show` is (§4.9).
%% Report §8.4, Appendix E.12: `Foreign.term` gives its value by the type
%% at which the name is used, read the same way.
%% Report §8.7, §3.11, Appendix E.27: `Peer.service` makes its service at
%% the message type at which the name is used, read the same way, and the
%% service holds the type's hash beside its name.
shown(Span, Referent, Type, Env) ->
    case {declared(Referent, Env), Type} of
        {{'Foreign', term}, {tfn, [Argument], _, _}} ->
            [#pending_member{span = Span, type = Argument, member = exposed, need = exposed}];
        {{'Peer', service}, {tfn, [_], _, {tcon, ['Peer', 'Service'], [Message]}}} ->
            [#pending_member{span = Span, type = Message, member = service, need = service}];
        _ ->
            []
    end.

%% Report §9.4, Appendix E.1: `Io.show`, whose requirement is named for
%% the function in what a refusal says.
io_shown(Referent, Env) ->
    case declared(Referent, Env) of
        {'Io', show} -> {ok, show};
        _ -> none
    end.

%% The module and name of a prelude-provided function a name resolved to.
declared(#remote_declaration{namespace = [Module], member_of = undefined, name = Called}, _) ->
    {Module, Called};
declared(#own_declaration{member_of = undefined, name = Called}, #env{namespace = Namespace})
  when Namespace =:= ['Io']; Namespace =:= ['Foreign'] ->
    {hd(Namespace), Called};
declared(_, _) ->
    none.

%% Report §5.5: `let p <- e` is resolved from the type of e, or from the
%% block's type, once the definition is inferred. Solving one may resolve
%% another, so iterate to a fixpoint. Report §11.5: one whose type a failed
%% definition left open is that definition's error, and what it would have
%% given is left open as well (waits_on_unknown/2).
solve_deferred(#env{deferred = []} = Env) ->
    Env;
solve_deferred(#env{deferred = Deferred} = Env) ->
    {Left, Env1} = lists:foldl(fun(Item, {Acc, EnvAcc}) ->
                                   case solve_one(Item, EnvAcc) of
                                       {solved, EnvAcc1} -> {Acc, EnvAcc1};
                                       unsolved -> {[Item | Acc], EnvAcc}
                                   end
                               end, {[], Env#env{deferred = []}}, Deferred),
    case {length(Left) < length(Deferred),
          lists:partition(fun(Item) -> waits_on_unknown(Item, Env1) end, Left)} of
        {true, _} ->
            solve_deferred(Env1#env{deferred = Left});
        {false, {[], _}} ->
            unresolved(earliest(Left), Env1);
        {false, {Unknown, Known}} ->
            Marked = lists:foldl(fun(Item, Acc) ->
                                     ern_types:unknown_marked(waited(Item), Acc)
                                 end, Env1#env.type_state, Unknown),
            solve_deferred(Env1#env{type_state = Marked, deferred = Known})
    end.

%% Report §11.5: whether what a deferred check waits on, an operand's type
%% or a `<-`'s value and block, is a type a failed definition left open.
waits_on_unknown(Item, #env{type_state = TypeState}) ->
    ern_types:is_unknown(waited_on(Item), TypeState).

waited_on(#deferred_operator{operand_type = OperandType}) -> OperandType;
waited_on(#deferred_selection{operand_type = OperandType}) -> OperandType;
waited_on(#deferred_guard_order{operand_type = OperandType}) -> OperandType;
waited_on(#deferred_hole{operand_type = OperandType}) -> OperandType;
waited_on(#deferred_bind_arrow{expr_type = ExprType, rest_type = RestType}) ->
    {ttuple, [ExprType, RestType]}.

%% Every type a deferred check holds, as one type.
waited(#deferred_operator{operand_type = OperandType, result = Result}) ->
    {ttuple, [OperandType, Result]};
waited(#deferred_selection{operand_type = OperandType, result = Result}) ->
    {ttuple, [OperandType, Result]};
waited(#deferred_guard_order{operand_type = OperandType}) ->
    OperandType;
waited(#deferred_hole{operand_type = OperandType}) ->
    OperandType;
waited(#deferred_bind_arrow{expr_type = ExprType, pattern_type = PatternType,
                            rest_type = RestType}) ->
    {ttuple, [ExprType, PatternType, RestType]}.

%% The deferred item that stands first in the source, each record's span
%% being its first field; the rounds of solving leave them in no order.
earliest(Items) ->
    Place = fun(Item) ->
                {Line, Column, _} = ern_diagnostic:span(element(2, Item)),
                {Line, Column}
            end,
    hd(lists:sort(fun(First, Second) -> Place(First) =< Place(Second) end, Items)).

%% What is still unknown when nothing more resolves is an error, the first
%% one reported.
-spec unresolved(tuple(), env()) -> no_return().
unresolved(#deferred_bind_arrow{span = Span, local = Local}, _Env) ->
    fail(Span, 'undetermined-type',
         "`<-` needs to know whether the value is an Either or an Option", [],
         annotate_help(Local));
unresolved(#deferred_operator{span = Span, operator = Operator, operand_type = OperandType,
                              local = Local}, Env) ->
    %% report §4.9: on a type variable of the signature, its member is the
    %% requirement's to name; report §4.8: resolution precedes
    %% generalization
    Member = operator_member_name(Operator),
    case signature_variable(OperandType, Env) of
        {Variable, Declaration} ->
            Wanted = Variable ++ "." ++ atom_to_list(Member),
            fail(Span, 'undeclared-requirement',
                 "`" ++ operator_text(Operator) ++ "` needs " ++ Wanted ++ ", which "
                 ++ Declaration ++ " does not declare", [],
                 requirement_help(Wanted, Declaration));
        none ->
            undetermined(Span, "the operand type of `" ++ atom_to_list(Operator)
                               ++ "` is not determined", operand, OperandType, Local, Env)
    end;
unresolved(#deferred_guard_order{span = Span, operator = Operator, operand_type = OperandType},
           Env) ->
    undetermined(Span, "the operand type of `" ++ atom_to_list(Operator) ++ "` is not determined",
                 operand, OperandType, undefined, Env);
unresolved(#deferred_hole{span = Span, text = Text, operand_type = OperandType, local = Local},
           Env) ->
    %% report §4.8, §2.5: no requirement reaches a hole, so a type variable
    %% of the signature is a type no hole takes
    case signature_variable(OperandType, Env) of
        {Variable, Declaration} ->
            fail(Span, 'hole-type',
                 hole_needs(Text) ++ ", and " ++ Text ++ " is a value of " ++ Variable
                 ++ ", a type variable of " ++ Declaration ++ "'s signature", [],
                 "under `needs " ++ Variable ++ ".show`, write its text first, `let text = "
                 "Io.show(" ++ Text ++ ")`");
        none ->
            undetermined(Span, "the type of `\\{" ++ Text ++ "}` is not determined", operand,
                         OperandType, Local, Env)
    end;
unresolved(#deferred_selection{span = Span, field = Field, operand_type = OperandType,
                               local = Local}, Env) ->
    %% report §11.5: a type variable of the signature is determined and has
    %% no field; report §4.9: a member the requirement names on it is
    %% reached as on a known type
    case signature_variable(OperandType, Env) of
        {Variable, Declaration} ->
            fail(Span, 'field-of-type-variable',
                 "a value of " ++ Variable ++ ", a type variable of " ++ Declaration
                 ++ "'s signature, has no field " ++ atom_to_list(Field), [],
                 written_on_variable(Variable, Field, OperandType, Env));
        none ->
            undetermined(Span, "the type whose field " ++ atom_to_list(Field)
                               ++ " is read is not determined", field, OperandType, Local, Env)
    end.

%% Report §4.8, §3.5, §11.5: an operand whose type is not determined, with
%% the request to annotate the local it is read from where there is one.
%% Where the type is that of the messages a `receive` takes, or a part of
%% it, which a pattern's variable holds and no annotation reaches, the
%% request is the mailbox type of the function the `receive` stands in,
%% the `receive` labeled, and the help of a field read adds a
%% constructor's pattern where the type is the whole message's.
-spec undetermined(ern_diagnostic:span(), string(), field | operand, ern_types:type(),
                   {parameter | local, atom()} | undefined, env()) -> no_return().
undetermined(Span, Message, Read, OperandType, Local,
             #env{receives = Receives, type_state = TypeState}) ->
    Variable = ern_types:resolve(OperandType, TypeState),
    case [Receive || {tvar, Id} <- [Variable], {_, Mailbox, _} = Receive <- Receives,
                     lists:member(Id, ern_types:free_variables(Mailbox, TypeState))] of
        [{ReceiveSpan, Mailbox, Function} | _] ->
            Constructor = case {Read, ern_types:resolve(Mailbox, TypeState)} of
                              {field, Variable} ->
                                  ", or match the message with a constructor's pattern";
                              _ ->
                                  ""
                          end,
            %% report §4.8: the `receive` is labeled, the first line names
            %% the function it stands in, and the help gives that function
            %% its mailbox type; report §11.2: an input at the prompt or a
            %% doc example's body, which a function no program names holds,
            %% names no function, and has the annotation's help
            Labels = [{ern_diagnostic:span(ReceiveSpan), "this `receive` takes the message"}],
            case Function of
                [$$ | _] ->
                    fail(Span, 'undetermined-type', Message, Labels,
                         annotate_help(Local) ++ Constructor);
                _ ->
                    fail(Span, 'undetermined-type', Message ++ " in " ++ Function, Labels,
                         "give " ++ Function ++ " its mailbox type, `receiving ...`"
                         ++ Constructor)
            end;
        [] ->
            fail(Span, 'undetermined-type', Message, [], annotate_help(Local))
    end.

%% Report §11.5: the help that asks for an annotation names the kind of
%% the local and writes the form, so that its name does not read as a
%% word: `annotate the parameter, `a : ...``.
annotate_help({parameter, Pattern}) ->
    parameter_help(Pattern, "...");
annotate_help({local, Name}) ->
    "annotate the local, `let " ++ atom_to_list(Name) ++ " : ... = ...`";
annotate_help(undefined) ->
    "annotate the value where it is bound".

%% Report §4.8, §4.9: the help that annotates a parameter, written as its
%% name or, a parameter that is a pattern, as its pattern, since a name a
%% pattern binds takes no annotation (Appendix A), its type written as Form.
parameter_help(Pattern, Form) ->
    "annotate the parameter, `" ++ ern_parser:pattern_text(Pattern) ++ " : " ++ Form ++ "`".

%% The local whose annotation would fix an operand's type, with its kind:
%% the variable at the root of a chain of selections, `line` of
%% `line.total`; undefined for any other operand.
annotatable(#e_var{namespace = [], name = Name, referent = var}, Env) -> local_kind(Name, Env);
annotatable(#e_selection{expr = Expr}, Env) -> annotatable(Expr, Env);
annotatable(_, _) -> undefined.

%% Report §4.8: the local an operator's help names, its left operand's,
%% and its right one's where the left is read from neither a parameter nor
%% a local.
operands_local(Operands, Env) ->
    case [Local || Operand <- Operands, Local <- [annotatable(Operand, Env)],
                   Local =/= undefined] of
        [Local | _] -> Local;
        [] -> undefined
    end.

%% A local is a parameter where its binding is the one a parameter made,
%% with the parameter's pattern, and a `let`'s where it is the one a `let`
%% made by its name (report §4.8); one a pattern binds, a clause's or a
%% `let`'s of a pattern, takes the plain request, since no annotation
%% stands at its name, and so does a name no program spells, which a path's
%% update binds (§5.6).
local_kind(Name, #env{locals = Locals, parameters = Parameters, let_locals = LetLocals}) ->
    case {atom_to_list(Name), Locals, Parameters, LetLocals} of
        {[$$ | _], _, _, _} -> undefined;
        {_, #{Name := Scheme}, #{Name := {Scheme, Pattern}}, _} -> {parameter, Pattern};
        {_, #{Name := Scheme}, _, #{Name := Scheme}} -> {local, Name};
        _ -> undefined
    end.

%% Report §11.5, §4.9, §4.5: the help that writes what reaches a member
%% the requirement names at the type variable, its values left to the
%% writer; none where the requirement names no member of the field's name
%% there, `show` being no member.
written_on_variable(Variable, Field, OperandType, Env) ->
    case Field =/= show andalso is_in_force(OperandType, Field, Env) of
        true ->
            Reaching = case Field of
                           compare -> "`compare(..., ...)`";
                           negate -> "`-(...)`"
                       end,
            "under `needs " ++ Variable ++ "." ++ atom_to_list(Field) ++ "`, write " ++ Reaching;
        false ->
            undefined
    end.

solve_one(#deferred_selection{span = Span, field = Field, operand_type = OperandType,
                              result = Result} = Deferred,
          Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} -> unsolved;
        _ ->
            {Closed, Env1} = resolve_select(Span, Field, OperandType, Env),
            %% opened as a selection resolved at once is (report §3.9)
            {Opened, TypeState} = open_effect(Closed, Env1#env.type_state),
            {solved, unify_at(Span, Result, Opened, Env1#env{type_state = TypeState},
                              "the field " ++ atom_to_list(Field),
                              settled_origin(Deferred, Env1))}
    end;
solve_one(#deferred_operator{span = Span, operator = Operator, operand_type = OperandType,
                             result = Result, origin = Origin} = Deferred,
          Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} = Variable ->
            case required_operator(Operator, Variable, Env) of
                {ok, Resolved} ->
                    {solved, unify_at(Span, Result, Resolved, Env,
                                      "the result of `" ++ operator_text(Operator) ++ "`",
                                      Origin)};
                error ->
                    unsolved
            end;
        _ ->
            {Closed, Env1} = resolve_operator(Span, Operator, OperandType, Env),
            {Opened, TypeState} = open_effect(Closed, Env1#env.type_state),
            {solved, unify_at(Span, Result, Opened, Env1#env{type_state = TypeState},
                              "the result of `" ++ operator_text(Operator) ++ "`",
                              settled_origin(Deferred, Env1))}
    end;
solve_one(#deferred_hole{span = Span, text = Text, operand_type = OperandType}, Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} -> unsolved;
        Type -> {solved, hole_of(Span, Text, Type, Env)}
    end;
solve_one(#deferred_guard_order{span = Span, operand_type = OperandType}, Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} = Variable ->
            %% report §6.3: a type variable of the signature stands for a
            %% type the guard cannot order, whatever the requirement names
            case signature_variable(Variable, Env) of
                none -> unsolved;
                _ -> unordered(Span, Variable, Env)
            end;
        Type ->
            guard_order(Span, Type, Env),
            {solved, Env}
    end;
solve_one(#deferred_bind_arrow{span = Span, spans = {_, ExprSpan}, expr_type = ExprType,
                               pattern_type = PatternType, rest_type = RestType,
                               fixed = Fixed} = BindArrow,
          Env) ->
    TypeState = Env#env.type_state,
    case {ern_types:resolve(ExprType, TypeState), ern_types:resolve(RestType, TypeState)} of
        {{tcon, ['Either'], [ErrorType, ValueType]}, _} ->
            {solved, bind_arrow(BindArrow, either, ErrorType, ValueType, Env)};
        {{tcon, ['Option'], [ValueType]}, _} ->
            {solved, bind_arrow(BindArrow, option, none, ValueType, Env)};
        {{tvar, _}, {tcon, ['Either'], [ErrorType, _]}} ->
            Env1 = unify_at(ExprSpan, {tcon, ['Either'], [ErrorType, PatternType]}, ExprType, Env,
                            "`<-` on an Either",
                            fixed_label(Fixed, RestType, TypeState)),
            {solved, bind_arrow(BindArrow, either, ErrorType, PatternType, Env1)};
        {{tvar, _}, {tcon, ['Option'], [_]}} ->
            Env1 = unify_at(ExprSpan, {tcon, ['Option'], [PatternType]}, ExprType, Env,
                            "`<-` on an Option",
                            fixed_label(Fixed, RestType, TypeState)),
            {solved, bind_arrow(BindArrow, option, none, PatternType, Env1)};
        {{tvar, _}, _} ->
            unsolved;
        {Other, _} ->
            fail(Span, 'not-either-or-option',
                 "`<-` needs an Either or an Option, not "
                 ++ ern_types:format(Other, TypeState))
    end.

%% Report §11.5: the pattern is reported where it stands, against the value
%% inside, whose type the value's span labels. The value is reported against
%% the block's sum type, labeled where that type was fixed.
bind_arrow(#deferred_bind_arrow{spans = {PatternSpan, ExprSpan}, expr_type = ExprType,
                                pattern_type = PatternType, rest_type = RestType, fixed = Fixed,
                                bound = Bound},
           Wrap, ErrorType, ValueType, Env) ->
    Label = "the value inside has type " ++ ern_types:format(ValueType, Env#env.type_state),
    Env1 = unify_at(PatternSpan, ValueType, PatternType, Env,
                    {pattern, "the pattern does not fit the value inside the sum type", Bound},
                    {ExprSpan, Label}),
    {RestValue, TypeState} = ern_types:fresh(Env1#env.type_state),
    Rest = case Wrap of
               either -> {tcon, ['Either'], [ErrorType, RestValue]};
               option -> {tcon, ['Option'], [RestValue]}
           end,
    case ern_types:unify(RestType, Rest, TypeState) of
        {ok, TypeState1} ->
            Env1#env{type_state = TypeState1};
        {error, _} ->
            fail(ExprSpan, 'type-mismatch',
                 "the value of `<-` must have the block's sum type: expected "
                 ++ ern_types:format(RestType, TypeState) ++ ", found "
                 ++ ern_types:format(ExprType, TypeState),
                 labels(fixed_label(Fixed, RestType, TypeState)), undefined)
    end.

%% Report §11.5: the block's last expression fixed its type; an `if` or a
%% `match` there did so by its branches, which are labeled each, since two
%% of them together may tie the value inside the sum to the sum itself.
fixed_label({last, Last}, RestType, TypeState) ->
    Text = "the block's value has type " ++ ern_types:format(RestType, TypeState),
    case Last of
        #e_if{then_branch = Then, else_branch = Else} ->
            branch_labels(Text, [Then, Else]);
        #e_match{clauses = Clauses} ->
            branch_labels(Text, [Body || #clause{body = Body} <- Clauses]);
        _ ->
            {ern_ast:span(Last), Text}
    end;
fixed_label(Origin, _, _) ->
    Origin.

branch_labels(Text, [First | Others]) ->
    [{ern_ast:span(First), Text ++ " here"}
     | [{ern_ast:span(Other), "and here"} || Other <- Others]].

%% Restrictions checked at instantiation (report §3.9, §3.10): an
%% equality-restricted variable bound to a type containing a function, an
%% address or a reply. They are checked in the order they stand in the
%% source, so that the one reported is the first place that needed the
%% restriction: a map's first operation, and a comparison before a later
%% use that made its type one without equality.
check_pending_restrictions(Body, #env{pending = Pending} = Env) ->
    Ordered = lists:sort(fun(First, Second) -> place(First) =< place(Second) end, Pending),
    lists:foreach(fun(Restriction) -> check_pending(Restriction, Body, Env) end, Ordered).

%% Report §11.5: a rejected call site is reported at the argument, naming
%% its place among the parameters, with the callee's type, which carries the
%% restriction, as the label; an instance no call applies is reported where
%% it stands, its type in the message, and the later use that broke it
%% labeled where a `let` binds the instance to a local.
check_pending(#pending_restriction{id = Id, span = Span, need = Need, who = Who,
                                   argument = Argument},
              Body, Env) ->
    Type = ern_types:substitute({tvar, Id}, Env#env.type_state),
    case {lacks_equality(Type, Env), Argument} of
        {false, _} ->
            ok;
        {Lack, undefined} ->
            unequal(Span, 'no-equality',
                    lacking_text(ern_types:format(Type, Env#env.type_state), Lack)
                    ++ ", does not support equality, " ++ need_text(Need, Who)
                    ++ identity_hint(Type), later_use(Span, Body, Env), Lack, Env);
        {Lack, {ArgumentSpan, Index}} ->
            unequal(ArgumentSpan, 'no-equality',
                    lacking_text(ern_types:format(Type, Env#env.type_state), Lack)
                    ++ ", does not support equality, "
                    ++ argument_need_text(Need, Who, Index) ++ identity_hint(Type),
                    [callee_label(Span, Who)], Lack, Env)
    end.

callee_label(Span, {Name, Type}) -> {Span, Name ++ " : " ++ Type}.

%% Report §11.5: the first use of the local a `let` binds the instance at
%% Span to, a call underlined whole, at the type the local holds; none
%% where no `let` binds the instance alone. The use is the local's own, in
%% the statements after the `let`, where the local is in scope, and no use
%% of another binding of its name, before it or shadowing it.
later_use(Span, Body, #env{type_state = TypeState}) ->
    Instance = ern_diagnostic:span(Span),
    Bound = fun(#e_block{statements = Statements}, Acc) ->
                    bound_instance(Instance, Statements, Acc);
               (_, Acc) ->
                    Acc
            end,
    case ern_ast:walk(Bound, Body, []) of
        [{Name, Type, After}] ->
            Uses = [{ern_diagnostic:span(VarSpan), VarSpan}
                    || #e_var{span = VarSpan, name = Used, referent = var}
                           <- ern_ast:free_uses(#e_block{statements = After}, []),
                       Used =:= Name],
            case lists:sort(Uses) of
                [{Key, VarSpan} | _] ->
                    [{ern_diagnostic:span(underlined(Key, VarSpan, After)),
                      "this use takes " ++ atom_to_list(Name) ++ " at "
                      ++ ern_types:format(Type, TypeState)}];
                [] ->
                    []
            end;
        _ ->
            []
    end.

%% The local a statement of a block binds the instance at Instance to,
%% alone, with its type and the statements after it.
bound_instance(Instance, [#binding{pattern = #p_var{name = Name, type = Type}, expr = Expr}
                          | After], Acc) ->
    case ern_diagnostic:span(ern_ast:span(Expr)) of
        Instance -> [{Name, Type, After} | Acc];
        _ -> bound_instance(Instance, After, Acc)
    end;
bound_instance(Instance, [_ | After], Acc) ->
    bound_instance(Instance, After, Acc);
bound_instance(_, [], Acc) ->
    Acc.

%% The span a use is underlined at, its call's where the use at Key is the
%% callee of a call among Statements.
underlined(Key, VarSpan, Statements) ->
    Calls = ern_ast:walk(fun(#e_call{span = CallSpan, callee = #e_var{span = Callee}}, Acc) ->
                                 case ern_diagnostic:span(Callee) of
                                     Key -> [CallSpan | Acc];
                                     _ -> Acc
                                 end;
                            (_, Acc) ->
                                 Acc
                         end, Statements, []),
    case Calls of
        [CallSpan | _] -> CallSpan;
        [] -> VarSpan
    end.

argument_need_text(compared, {Name, _}, Index) ->
    "which " ++ Name ++ " requires of its " ++ ordinal(Index) ++ " argument";
argument_need_text(map, {Name, _}, Index) ->
    "which " ++ Name ++ " requires of a Map's key, in its " ++ ordinal(Index) ++ " argument";
argument_need_text(set, {Name, _}, Index) ->
    "which " ++ Name ++ " requires of a Set's element, in its " ++ ordinal(Index) ++ " argument".

%% A parameter's place, as a word to the tenth and as a number after it.
ordinal(Index) when Index =< 10 ->
    lists:nth(Index, ["first", "second", "third", "fourth", "fifth", "sixth", "seventh",
                      "eighth", "ninth", "tenth"]);
ordinal(Index) when Index rem 100 >= 11, Index rem 100 =< 13 ->
    integer_to_list(Index) ++ "th";
ordinal(Index) ->
    integer_to_list(Index) ++ case Index rem 10 of
                                  1 -> "st";
                                  2 -> "nd";
                                  3 -> "rd";
                                  _ -> "th"
                              end.

%% Report §11.5: each restriction the callee's instance carries, where the
%% callee is a name, that the argument just checked breaks is placed at
%% that argument, the first of the call to break it. A callee that is itself
%% a call, `pair()(r)`, places none, since the arguments are not the named
%% function's; a restriction a later use breaks is placed at no argument.
placed_argument(CalleeSpan, Arg, Index, #env{pending = Pending, type_state = TypeState} = Env) ->
    Placed = fun(#pending_restriction{argument = undefined, who = {_, _}, span = Span,
                                      id = Id} = Pending1) ->
                     Type = ern_types:substitute({tvar, Id}, TypeState),
                     case ern_diagnostic:span(Span) =:= CalleeSpan
                          andalso lacks_equality(Type, Env) =/= false of
                         true ->
                             Pending1#pending_restriction{
                               argument = {ern_diagnostic:span(ern_ast:span(Arg)), Index}};
                         false ->
                             Pending1
                     end;
                (Pending1) ->
                     Pending1
             end,
    Env#env{pending = lists:map(Placed, Pending)}.

%% Where a pending restriction was needed, as a line and a column.
place(#pending_restriction{span = Span}) ->
    {Line, Column, _} = ern_diagnostic:span(Span),
    {Line, Column}.

who(undefined, Default) -> Default;
who({Name, _}, _) -> Name.

signature_of(undefined) -> "";
signature_of({Name, Type}) -> ": " ++ Name ++ " : " ++ Type.

need_text(compared, undefined) -> "but it is compared here";
need_text(compared, Who) -> "which " ++ who(Who, "") ++ " requires" ++ signature_of(Who);
need_text(map, _) -> "and a Map's key needs it";
need_text(set, _) -> "and a Set's element needs it".

%% The restrictions an instance of a scheme carries, checked when its
%% definition ends: each equality-restricted variable with what needs the
%% equality: a Map's key or a Set's element it stands in, or else a
%% comparison (report §3.10).
instance_pending(Type, Span, TypeState) ->
    instance_pending(Type, Span, TypeState, undefined).

%% Who: the name the instance was taken of, and its printed type.
instance_pending(Type, Span, TypeState, Who) ->
    [#pending_restriction{id = Id, span = Span, need = need(Id, Type, TypeState), who = Who}
     || Id <- ern_types:free_variables(Type, TypeState),
        lists:member(equality, ern_types:restrictions(Id, TypeState))].

need(Id, Type, TypeState) ->
    case container_of(Id, Type, TypeState) of
        none -> compared;
        Container -> Container
    end.

container_of(Id, Type, TypeState) ->
    case ern_types:resolve(Type, TypeState) of
        {tcon, ['Map'], [Key, Value]} ->
            case lists:member(Id, ern_types:free_variables(Key, TypeState)) of
                true -> map;
                false -> container_of(Id, Value, TypeState)
            end;
        {tcon, ['Set'], [Element]} ->
            case lists:member(Id, ern_types:free_variables(Element, TypeState)) of
                true -> set;
                false -> none
            end;
        {tcon, _, Args} -> first_container(Id, Args, TypeState);
        {ttuple, Elements} -> first_container(Id, Elements, TypeState);
        {tfn, Params, _, Result} -> first_container(Id, Params ++ [Result], TypeState);
        _ -> none
    end.

first_container(_Id, [], _TypeState) -> none;
first_container(Id, [Type | Types], TypeState) ->
    case container_of(Id, Type, TypeState) of
        none -> first_container(Id, Types, TypeState);
        Found -> Found
    end.

%% Report §3.1: a literal's type, in an expression and in a pattern.
literal_type(int) -> ?INT;
literal_type(float) -> ?FLOAT;
literal_type(char) -> ?CHAR;
literal_type(string) -> ?STRING;
literal_type(bool) -> ?BOOL.

%% Report §4.8, §3.10, §5.1: an operator resolves against its operand
%% type as soon as that type is known; an operand still a variable is
%% deferred to the end of the definition, where it must be known. The
%% result: the operand type for Int, Float, and `<>`; Bool for an
%% ordering; a user type's own member, `T.+` or `T.compare`, instantiated
%% and applied to two operands of the type, or `T.negate` to one, since
%% prefix `-` is `negate` in the operand type's namespace (§5.1). Operands,
%% as typed and the left one first, name the local an unresolved operator
%% asks to annotate (operands_local/2).
operator_result(Span, Operator, Operands, OperandType, Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} = Variable ->
            case required_operator(Operator, Variable, Env) of
                {ok, Result} ->
                    {Result, Env};
                error ->
                    {Result, TypeState} = ern_types:fresh(Env#env.type_state),
                    Deferred = #deferred_operator{span = Span, operator = Operator,
                                                  operand_type = OperandType, result = Result,
                                                  local = operands_local(Operands, Env)},
                    {Result, Env#env{type_state = TypeState,
                                     deferred = [Deferred | Env#env.deferred]}}
            end;
        _ ->
            resolve_operator(Span, Operator, OperandType, Env)
    end.

%% Report §4.9, §4.8: an operator on a type variable whose member the
%% requirement in force names resolves to it, with its shape: an ordering
%% answers Bool, and an operator and `negate` the type itself.
required_operator(Operator, Variable, Env) ->
    Member = operator_member_name(Operator),
    case is_in_force(Variable, Member, Env) of
        true when Member =:= compare -> {ok, ?BOOL};
        true -> {ok, Variable};
        false -> error
    end.

operator_member_name(Operator) ->
    case lists:member(Operator, ?ORDER) of
        true -> compare;
        false -> Operator
    end.

%% Report §4.8, §4.9: the member an arithmetic or ordering operator, or
%% prefix `-`, resolves to, read at the definition's end, where its operand
%% type is known; the runtime's own operation needs none.
operator_member(Span, Operator, OperandType, Env) ->
    case lists:member(Operator, [negate | ?USEROPS ++ ?ORDER]) of
        true ->
            #pending_member{span = Span, type = OperandType,
                            member = operator_member_name(Operator), need = {operator, Operator},
                            parameters = in_scope_parameters(Env)};
        false ->
            undefined
    end.

%% Report §4.9: the #param{} and the type of each parameter of the lambdas
%% around a use that a name it binds still stands for there, the nearest
%% lambda's first, which the definition's end no longer holds.
in_scope_parameters(#env{lambda_parameters = Parameters, locals = Locals}) ->
    InScope = fun({Name, Scheme}) -> maps:get(Name, Locals, undefined) =:= Scheme end,
    [{Param, Type} || {Param, Type, Binders} <- Parameters, lists:any(InScope, Binders)].

%%
%% Holes (report §2.5)
%%

%% Report §2.5, §4.8: an interpolation's part, its text as it is and a
%% hole inferred, its type resolved at once where it is known and at the
%% definition's end where it is not.
hole(Text, Env) when is_binary(Text) ->
    {Text, Env};
hole(Hole, Env) ->
    {Typed, Type, Env1} = infer(Hole, Env),
    Span = hole_span(Typed),
    Text = ern_ast:help_text(Typed),
    case ern_types:resolve(Type, Env1#env.type_state) of
        {tvar, _} ->
            Deferred = #deferred_hole{span = Span, text = Text, operand_type = Type,
                                      local = annotatable(Typed, Env1)},
            {Typed, Env1#env{deferred = [Deferred | Env1#env.deferred]}};
        Resolved ->
            {Typed, hole_of(Span, Text, Resolved, Env1)}
    end.

%% Report §11.5: a hole's error stands at its name, or at its selector.
hole_span(#e_selection{field_span = FieldSpan}) -> FieldSpan;
hole_span(Hole) -> ern_ast:span(Hole).

%% Report §2.5: a hole takes a String and a value of the five types whose
%% `toString` writes it; any other type is refused. Report §11.5: the help
%% writes the hole's text with the type's `toString` where it has one
%% (to_string_call/2), and with `Io.show` otherwise (Appendix E.1).
hole_of(Span, Text, Type, #env{type_state = TypeState} = Env) ->
    case is_hole_type(Type) of
        true ->
            Env;
        false ->
            Call = case to_string_call(Type, Env) of
                       undefined -> "Io.show";
                       ToString -> ToString
                   end,
            fail(Span, 'hole-type',
                 hole_needs(Text) ++ ", and " ++ Text ++ " is "
                 ++ kind_and_type(Type, TypeState), [],
                 "write its text first, `let text = " ++ Call ++ "(" ++ Text ++ ")`")
    end.

%% Report §11.5: a type as a hole's refusal writes it after `is`: a
%% function's and a tuple's kind before it, `a function, () -> Unit`, `a
%% tuple, #(Int, String)`, and a named type with its article.
kind_and_type({tfn, _, _, _} = Type, TypeState) ->
    "a function, " ++ ern_types:format(Type, TypeState);
kind_and_type({ttuple, _} = Type, TypeState) ->
    "a tuple, " ++ ern_types:format(Type, TypeState);
kind_and_type(Type, TypeState) ->
    with_article(ern_types:format(Type, TypeState)).

is_hole_type({tcon, [Name], []}) -> lists:member(Name, ['String' | ?HOLE_TYPES]);
is_hole_type(_) -> false.

hole_needs(Text) ->
    "`\\{" ++ Text ++ "}` needs a String, a Char, an Int, a Float, a Bool or a Path".

%% Report §2.5, Appendix H: an interpolation is the `<>` chain of its
%% parts, joined left to right, once its holes' types are known: a text
%% run is a string literal, a String hole is its value, and any other hole
%% is the call of its type's `toString` on it. A hole of a type a failed
%% definition left open stays as it is, since the module fails (§11.5).
interpolation_chain(#e_interpolation{span = Span, parts = Parts}, Env) ->
    {Operands, Env1} = lists:mapfoldl(fun(Part, Acc) -> hole_text(Span, Part, Acc) end, Env,
                                      Parts),
    Join = fun(Right, Left) ->
               #e_binop{span = Span, operator = '<>', left = Left, right = Right,
                        member = undefined, type = ?STRING}
           end,
    {lists:foldl(Join, hd(Operands), tl(Operands)), Env1}.

hole_text(Span, Text, Env) when is_binary(Text) ->
    {#e_literal{span = Span, kind = string, value = Text, type = ?STRING}, Env};
hole_text(_Span, Hole, Env) ->
    Converted = case ern_types:resolve(node_type(Hole), Env#env.type_state) of
                    {tcon, [TypeName], []} -> lists:member(TypeName, ?HOLE_TYPES) andalso TypeName;
                    _ -> false
                end,
    case Converted of
        false ->
            {Hole, Env};
        Name ->
            HoleSpan = ern_ast:span(Hole),
            Referent = to_string(Name),
            {Callee, _, TypeState} = used_instance(to_string_scheme(Name), Referent, Env),
            Written = case Env#env.namespace of
                          [Name] -> [];
                          _ -> [Name]
                      end,
            {#e_call{span = HoleSpan,
                     callee = #e_var{span = HoleSpan, namespace = [Name], name = toString,
                                     referent = Referent, written = Written, type = Callee},
                     args = [Hole], type = ?STRING},
             Env#env{type_state = TypeState}}
    end.

%% Report §2.5, §4.8: the `toString` of the type Name, by its qualified
%% name at the type §2.5 fixes, with no module named, so that a hole
%% resolves alike in every build, the standard library's own among them,
%% whose modules depend on the names they write (§11.1); in Name's own
%% module too, whose form names its own declaration so (Appendix H).
to_string(Name) ->
    #remote_declaration{namespace = [Name], member_of = undefined, name = toString}.

%% Report §2.5: the type of the `toString` a hole of the type Name takes,
%% `(Int) -> String`, which a test holds to the library's interface.
-spec to_string_scheme(atom()) -> #scheme{}.
to_string_scheme(Name) ->
    #scheme{type = {tfn, [{tcon, [Name], []}], none, ?STRING}}.

%% A type as a message writes it after `is`: `a List(Int)`, `an Option(Int)`.
with_article([First | _] = Text) when First =:= $A; First =:= $E; First =:= $I; First =:= $O ->
    "an " ++ Text;
with_article(Text) ->
    "a " ++ Text.

%%
%% Derived members (report §3.5)
%%

%% Report §3.5: each type that derives compare gains the member, a `fn`
%% declaration made here and checked as any other, with the requirement
%% the comparison reaches (§4.9). Report §11.5: a type with a field whose
%% type has an error, Failed, its error reported with the others, has its
%% derivation skipped, its member declared with the body `Equal`
%% and no requirement, so that the check goes on and a use of the member is
%% no error; the module's check fails at the field's error, so nothing of
%% it is compiled.
derived_members(Declarations, Failed, Env) ->
    Derived = [{TypeDeclaration, Export}
               || Declaration <- Declarations,
                  {#type_declaration{derives = {compare, _}} = TypeDeclaration, Export}
                      <- [derivable(Declaration)]],
    lists:foreach(fun({TypeDeclaration, _}) -> declared_too(TypeDeclaration, Declarations) end,
                  Derived),
    Requirements = derived_requirements([TypeDeclaration || {TypeDeclaration, _} <- Derived],
                                        Failed, Declarations, Env),
    %% each after its type, where the page lists it (report §11.4, §3.5)
    lists:append([case derivable(Declaration) of
                      {#type_declaration{name = Name, derives = {compare, _}} = TypeDeclaration,
                       Export} ->
                          [Declaration, derived_compare(TypeDeclaration, Export,
                                                        maps:get(Name, Requirements),
                                                        Declarations,
                                                        is_map_key(Name, Failed), Env)];
                      _ ->
                          [Declaration]
                  end || Declaration <- Declarations]).

%% Report §4.4, §11.5: `derives equality` on a type that is not abstract is
%% an error, the only one of the mark there, refused before any other; on
%% an abstract type, over a field whose type is without equality in a
%% module that declares none of the types it names, the type's parameters
%% read as types with equality and the type itself as one that derives it.
%% Each ends the module's check and is reported alone. A type with a field
%% whose type has an error, Failed, has its error reported with the others,
%% and its fields are not read.
derived_equality(Declarations, Failed, Env) ->
    lists:foreach(fun(#type_declaration{name = Name, derives = {equality, Span}}) ->
                          fail(Span, 'non-abstract-equality',
                               atom_to_list(Name) ++ " derives equality and is not abstract",
                               [], "remove `derives equality`; only an abstract type takes it");
                     (_) ->
                          ok
                  end, Declarations),
    lists:foreach(fun(#abstract_declaration{
                         declaration = #type_declaration{name = Name, derives = {equality, _},
                                                         constructors = Constructors}})
                        when not is_map_key(Name, Failed) ->
                          [equality_field(Name, Annotation, Env)
                           || #constructor{fields = Fields} <- Constructors,
                              Annotation <- field_annotations(Fields)];
                     (_) ->
                          ok
                  end, Declarations).

%% Report §4.4, §11.5: a field of the abstract type Name, which derives
%% equality, refused where its type is without equality in a module that
%% declares none of the types it names, with the help that names the
%% declaration to end where the field holds an abstract type that derives
%% nothing and may take the mark, the module's own named plain and another
%% module's by the build or the session (equality_hinted/2 there), and
%% otherwise the help that removes the mark.
equality_field(Name, Annotation, #env{local_types = LocalTypes} = Env) ->
    {Type, _, TypeState} = annotation_type(Annotation, #{}, Env),
    Reading = Env#env{type_state = TypeState, local_types = #{}},
    case found_in(equality_leaf([maps:get(Name, LocalTypes)], Reading), Type, Reading) of
        false ->
            ok;
        Found ->
            Text = atom_to_list(Name),
            Span = ern_diagnostic:span(ern_ast:span(Annotation)),
            {Help, Unequal} = equality_field_help(Text, Found, Env#env{type_state = TypeState}),
            throw({type_error,
                   #diagnostic{span = Span, code = 'underivable-member',
                               message = Text ++ " cannot derive equality: "
                                         ++ ern_types:format(Type, TypeState)
                                         ++ " has no equality",
                               help = Help, unequal = Unequal}})
    end.

equality_field_help(_Text, {nothing, {tcon, QualifiedName, _}}, Env) ->
    case {may_derive_equality(QualifiedName, Env), is_own_type(QualifiedName, Env)} of
        {true, true} ->
            {"end " ++ atom_to_list(lists:last(QualifiedName))
             ++ "'s declaration with `derives equality`", undefined};
        {true, false} ->
            {undefined, {lists:droplast(QualifiedName), lists:last(QualifiedName)}};
        {false, _} ->
            {undefined, undefined}
    end;
equality_field_help(Text, _, _) ->
    {"remove `derives equality`; no other module can compare " ++ with_article(Text), undefined}.

derivable(#type_declaration{export = Export} = TypeDeclaration) -> {TypeDeclaration, Export};
derivable(#abstract_declaration{export = Export, declaration = TypeDeclaration}) ->
    {TypeDeclaration, Export};
derivable(_) -> {none, false}.

%% A type that derives compare declares none of its own.
declared_too(#type_declaration{name = Name, derives = {compare, Span}}, Declarations) ->
    case [Declared || #fn_declaration{member_of = MemberOf, name = compare, span = Declared}
                          <- Declarations, MemberOf =:= Name] of
        [] -> ok;
        [Declared | _] ->
            fail(Span, 'derived-and-declared',
                 atom_to_list(Name) ++ " derives compare and declares it too",
                 [{ern_diagnostic:span(Declared), "declared here"}],
                 "keep the declaration, or `derives compare`")
    end.

%% Report §3.5, §4.9: the requirement each derived compare declares, the
%% members of its parameters its fields' comparisons reach, read through
%% each field type's own compare; a derived type's own is what the others
%% reach so far, to a fixpoint. A failed type's stays none.
derived_requirements(TypeDeclarations, Failed, Declarations, Env) ->
    Initial = maps:from_list([{Name, []} || #type_declaration{name = Name} <- TypeDeclarations]),
    Reading = [TypeDeclaration || #type_declaration{name = Name} = TypeDeclaration
                                      <- TypeDeclarations,
                                  not is_map_key(Name, Failed)],
    derived_fixpoint(Reading, TypeDeclarations, Declarations, Env, Initial).

derived_fixpoint(Reading, TypeDeclarations, Declarations, Env, Requirements) ->
    Next = maps:merge(Requirements,
                      maps:from_list([{Name, derived_requirement(TypeDeclaration,
                                                                 TypeDeclarations, Requirements,
                                                                 Declarations, Env)}
                                      || #type_declaration{name = Name} = TypeDeclaration
                                             <- Reading])),
    case Next =:= Requirements of
        true -> Requirements;
        false -> derived_fixpoint(Reading, TypeDeclarations, Declarations, Env, Next)
    end.

%% In the order of the type's parameters, and of the members after.
derived_requirement(#type_declaration{name = Name, params = Params, constructors = Constructors},
                    TypeDeclarations, Requirements, Declarations, Env) ->
    Known = {TypeDeclarations, Requirements, Declarations},
    Reached = lists:usort(lists:append([reach(Annotation, compare, Name, Known, Env)
                                        || #constructor{fields = Fields} <- Constructors,
                                           Annotation <- field_annotations(Fields)])),
    [{Param, Member} || Param <- Params, {Reaching, Member} <- Reached, Reaching =:= Param].

field_annotations(none) -> [];
field_annotations({positional, Annotation}) -> [Annotation];
field_annotations({named, Fields}) -> [Annotation || #field{annotation = Annotation} <- Fields].

%% The members of the derived type's parameters a field's Member reaches:
%% a parameter's own, and through a named type's member the members its
%% requirement names at the type's arguments.
reach(#t_var{name = Param}, Member, _MemberOf, _Known, _Env) ->
    [{Param, Member}];
%% report §3.10: a tuple's compare reaches its components'
reach(#t_tuple{elements = Elements}, compare, MemberOf, Known, Env) ->
    lists:append([reach(Element, compare, MemberOf, Known, Env) || Element <- Elements]);
reach(#t_named{span = Span, namespace = Namespace, name = Name, args = Args} = Annotation, Member,
      MemberOf, Known, Env) ->
    case lookup_type_name(Span, Namespace, Name, Env) of
        %% report §3.12, §11.5: an alias is read as its expansion, written
        %% where the alias stands, and one whose declaration has an error
        %% draws no error of its own
        {alias, _, #alias_info{body = failed}} ->
            [];
        {alias, _, AliasInfo} ->
            Expansion = expansion_syntax(ern_ast:span(Annotation), AliasInfo, Args, Env),
            reach(Expansion, Member, MemberOf, Known, Env);
        {QualifiedName, _} ->
            reach_named(QualifiedName, Annotation, Member, MemberOf, Known, Env)
    end;
reach(Annotation, Member, MemberOf, _Known, Env) ->
    cannot_derive(MemberOf, Annotation, Member, Env).

reach_named(QualifiedName, #t_named{args = Args} = Annotation, Member, MemberOf, Known, Env) ->
    case member_requirement(QualifiedName, Member, Known, Env) of
        none ->
            %% report §4.2, §11.5: a member another module keeps private is
            %% refused as private, as an operator that resolves to it is
            private_member(ern_ast:span(Annotation), QualifiedName, Member, Env),
            cannot_derive(MemberOf, Annotation, Member, Env);
        {ok, Routes} ->
            lists:append([reach(Argument, Needed, MemberOf, Known, Env)
                          || {ArgumentRoute, Needed} <- Routes,
                             Argument <- argument_at(Args, ArgumentRoute)])
    end.

%% Report §3.12, §11.4: an alias's expansion at its arguments Args as a type
%% is written, each type named as the module names it, the module's own and
%% the prelude's plain, `Prelude.` before a prelude type the module or the
%% session hides, and any other's whole; each node but the arguments at
%% Span, where the alias stands.
-spec expansion_syntax(ern_diagnostic:span(), #alias_info{}, [tuple()], env()) -> tuple().
expansion_syntax(Span, #alias_info{params = Params, body = Body}, Args, Env) ->
    written_type(Body, Span, maps:from_list(lists:zip([Id || {tvar, Id} <- Params], Args)), Env).

written_type({tvar, Id}, _Span, Arguments, _Env) ->
    maps:get(Id, Arguments);
written_type({tcon, QualifiedName, Args}, Span, Arguments, Env) ->
    Namespace = written_namespace(QualifiedName, Env),
    #t_named{span = Span, namespace = Namespace, written = Namespace,
             name = lists:last(QualifiedName),
             args = [written_type(Arg, Span, Arguments, Env) || Arg <- Args]};
written_type({ttuple, Elements}, Span, Arguments, Env) ->
    #t_tuple{span = Span, elements = [written_type(Element, Span, Arguments, Env)
                                      || Element <- Elements]};
written_type({tfn, Params, Effect, Result}, Span, Arguments, Env) ->
    #t_fn{span = Span, params = [written_type(Param, Span, Arguments, Env) || Param <- Params],
          result_type = written_type(Result, Span, Arguments, Env),
          effect = case Effect of
                       none -> undefined;
                       _ -> written_type(Effect, Span, Arguments, Env)
                   end}.

%% Report §11.4, §3.12: an annotation as a page writes it, each alias it
%% names written as its expansion (expansion_syntax/4).
-spec expanded(tuple(), env()) -> tuple().
expanded(#t_named{span = Span, namespace = Namespace, name = Name, args = Args} = Node, Env) ->
    Expanded = [expanded(Arg, Env) || Arg <- Args],
    try lookup_type_name(Span, Namespace, Name, Env) of
        {alias, _, #alias_info{body = Body} = AliasInfo} when Body =/= failed ->
            expansion_syntax(Span, AliasInfo, Expanded, Env);
        _ ->
            Node#t_named{args = Expanded}
    catch
        throw:{type_error, _} -> Node#t_named{args = Expanded}
    end;
expanded(#t_tuple{elements = Elements} = Node, Env) ->
    Node#t_tuple{elements = [expanded(Element, Env) || Element <- Elements]};
expanded(#t_fn{params = Params, result_type = Result, effect = Effect} = Node, Env) ->
    Node#t_fn{params = [expanded(Param, Env) || Param <- Params],
              result_type = expanded(Result, Env),
              effect = case Effect of
                           undefined -> undefined;
                           _ -> expanded(Effect, Env)
                       end};
expanded(Other, _Env) ->
    Other.

written_namespace([Name], Env) ->
    case own_type_name(Name, Env) of
        error -> [];
        {ok, _} -> ['Prelude']
    end;
written_namespace(QualifiedName, #env{namespace = Namespace}) ->
    case lists:droplast(QualifiedName) of
        Namespace -> [];
        Other -> Other
    end.

%% Report §3.5: a field whose type has no compare is an error at the
%% declaration, at that field, with the help that declares the member or
%% changes the field (§11.5).
-spec cannot_derive(atom(), tuple(), atom(), env()) -> no_return().
cannot_derive(MemberOf, Annotation, Member, Env) ->
    {Type, _, TypeState} = annotation_type(Annotation, #{}, Env),
    fail(ern_ast:span(Annotation), 'underivable-member',
         atom_to_list(MemberOf) ++ ".compare cannot be derived: "
         ++ ern_types:format(Type, TypeState) ++ " has no " ++ atom_to_list(Member), [],
         "declare `fn " ++ atom_to_list(MemberOf) ++ ".compare` yourself, or hold a field whose"
         " type has a compare").

%% The requirement of the member Member of the type QualifiedName, each of
%% its members with the route, through the type's arguments, to the type
%% variable it names: a derived compare's as reached so far, a member of
%% this module's as its declaration writes it, another's as its interface
%% has it; none where the type has no such member.
member_requirement(QualifiedName, Member, {TypeDeclarations, Requirements, Declarations},
                   #env{namespace = Namespace} = Env) ->
    case is_own_type_namespace(QualifiedName, Namespace) of
        true -> own_member_requirement(lists:last(QualifiedName), Member, TypeDeclarations,
                                       Requirements, Declarations);
        false ->
            case maps:get(session_member(QualifiedName, Member, Env), Env#env.globals, undefined) of
                #scheme{type = {tfn, [First | _], _, _}, requirement = Requirement} ->
                    {ok, [{Route, Needed} || {Id, Needed} <- Requirement,
                                            Route <- type_routes(First, Id)]};
                #scheme{} -> {ok, []};
                undefined -> none
            end
    end.

own_member_requirement(Name, compare, TypeDeclarations, Requirements, _Declarations)
  when is_map_key(Name, Requirements) ->
    [#type_declaration{params = Params}] =
        [TypeDeclaration || #type_declaration{name = Derived} = TypeDeclaration <- TypeDeclarations,
                            Derived =:= Name],
    {ok, [{[index_of(Param, Params)], Needed} || {Param, Needed} <- maps:get(Name, Requirements)]};
own_member_requirement(Name, Member, _TypeDeclarations, _Requirements, Declarations) ->
    case [Declaration || Declaration <- Declarations,
                         declaration_key(Declaration) =:= {Name, Member}] of
        [#fn_declaration{params = Params, requirement = Members}] ->
            %% the variable's place is read from whichever parameter the
            %% member annotates; a requirement names a variable the
            %% signature writes, so one does
            {ok, lists:usort([{Route, Needed}
                              || #member{member_of = Variable, name = Needed} <- Members,
                                 #param{annotation = Annotation} <- Params,
                                 Route <- annotation_routes(Annotation, Variable)])};
        [_] -> {ok, []};
        [] -> none
    end.

%% The routes through a type's arguments to a variable, a route a list of
%% argument indexes.
type_routes({tcon, _, Args}, Id) ->
    lists:append([case Arg of
                      {tvar, Id} -> [[Index]];
                      _ -> [[Index | Route] || Route <- type_routes(Arg, Id)]
                  end || {Index, Arg} <- lists:enumerate(Args)]);
type_routes(_, _) ->
    [].

annotation_routes(#t_named{args = Args}, Variable) ->
    lists:append([case Arg of
                      #t_var{name = Variable} -> [[Index]];
                      _ -> [[Index | Route] || Route <- annotation_routes(Arg, Variable)]
                  end || {Index, Arg} <- lists:enumerate(Args)]);
annotation_routes(_, _) ->
    [].

%% The annotation at a route through a named type's arguments, if it has one.
argument_at(Args, [Index]) when Index =< length(Args) ->
    [lists:nth(Index, Args)];
argument_at(Args, [Index | Route]) when Index =< length(Args) ->
    case lists:nth(Index, Args) of
        #t_named{args = Inner} -> argument_at(Inner, Route);
        _ -> []
    end;
argument_at(_, _) ->
    [].

%% Report §3.5: the derived member, `fn T.compare(left : T(a), right : T(a))
%% : Ordering`, which orders two values by constructor in declaration order
%% and then field by field from the left, each by the prelude's `compare` at
%% the field's type, `Prelude.compare` where the module or the session
%% hides the prelude's (§3.10, §4.2).
derived_compare(#type_declaration{name = Name, params = Params, constructors = Constructors,
                                  derives = {compare, Span}}, Export, Requirement, Declarations,
                Failed, Env) ->
    Self = #t_named{span = Span, name = Name, args = [#t_var{span = Span, name = Param}
                                                      || Param <- Params]},
    Side = fun(Variable) ->
               #param{span = Span, pattern = #p_var{span = Span, name = Variable},
                      annotation = Self}
           end,
    Scrutinee = #e_tuple{span = Span, elements = [#e_var{span = Span, name = left},
                                                  #e_var{span = Span, name = right}]},
    #fn_declaration{span = Span, doc = derived_doc(), export = Export, member_of = Name,
                    name = compare, params = [Side(left), Side(right)],
                    result_type = #t_named{span = Span,
                                           namespace = prelude_namespace(types, 'Ordering', Env),
                                           name = 'Ordering'},
                    requirement = [#member{span = Span, member_of = Param, name = Member}
                                   || {Param, Member} <- Requirement],
                    body = case Failed of
                               true ->
                                   ordering('Equal', Span, Env);
                               false ->
                                   #e_match{span = Span, scrutinee = Scrutinee,
                                            clauses = derived_clauses(
                                                        Constructors, Span,
                                                        prelude_compare(Declarations, Env), Env)}
                           end}.

derived_doc() ->
    <<"The order of two values: by constructor in the order the type declares them, then by"
      " field from left to right, each by its type's `compare`.">>.

%% The namespace the derived compare writes the prelude's `compare` in: a
%% module's own `compare` hides it, and a member, `fn T.compare`, does not
%% (§4.2).
prelude_compare(Declarations, Env) ->
    Declared = lists:member(compare, lists:append([top_value_name(Declaration)
                                                   || Declaration <- Declarations])),
    hidden_namespace(Declared orelse session_name(values, compare, Env) =/= error).

%% Of two values of one constructor, their fields compared; of two
%% constructors, the one declared first is less.
derived_clauses([Last], Span, Compare, Env) ->
    [same_constructor(Last, Span, Compare, Env)];
derived_clauses([Constructor | Rest], Span, Compare, Env) ->
    Any = any_of(Constructor, Span),
    Wildcard = #p_wildcard{span = Span},
    [same_constructor(Constructor, Span, Compare, Env),
     #clause{span = Span, pattern = #p_tuple{span = Span, elements = [Any, Wildcard]},
             body = ordering('Less', Span, Env)},
     #clause{span = Span, pattern = #p_tuple{span = Span, elements = [Wildcard, Any]},
             body = ordering('Greater', Span, Env)}
     | derived_clauses(Rest, Span, Compare, Env)].

same_constructor(#constructor{name = Name, fields = Fields}, Span, Compare, Env) ->
    Annotations = field_annotations(Fields),
    Pattern = #p_tuple{span = Span, elements = [fields_bound(Name, Fields, "left", Span),
                                                fields_bound(Name, Fields, "right", Span)]},
    Compared = [{Annotation, side_name("left", Index), side_name("right", Index)}
                || {Index, Annotation} <- lists:enumerate(Annotations)],
    #clause{span = Span, pattern = Pattern, body = compared(Compared, Span, Compare, Env)}.

%% A constructor's pattern binding each field to the side's name and index.
fields_bound(Name, none, _Side, Span) ->
    #p_constructor{span = Span, name = Name};
fields_bound(Name, {positional, _}, Side, Span) ->
    #p_constructor{span = Span, name = Name,
                   args = {positional, #p_var{span = Span, name = side_name(Side, 1)}}};
fields_bound(Name, {named, Fields}, Side, Span) ->
    #p_constructor{span = Span, name = Name,
                   args = {named, [#field_pattern{span = Span, name = Field,
                                                  pattern = #p_var{span = Span,
                                                                   name = side_name(Side, Index)}}
                                   || {Index, #field{name = Field}} <- lists:enumerate(Fields)]}}.

any_of(#constructor{name = Name, fields = none}, Span) ->
    #p_constructor{span = Span, name = Name};
any_of(#constructor{name = Name, fields = {positional, _}}, Span) ->
    #p_constructor{span = Span, name = Name, args = {positional, #p_wildcard{span = Span}}};
any_of(#constructor{name = Name, fields = {named, _}}, Span) ->
    #p_constructor{span = Span, name = Name, args = {named, []}}.

side_name(Side, Index) -> list_to_atom(Side ++ integer_to_list(Index)).

%% The fields compared in turn, the first that is not Equal deciding.
compared([], Span, _Compare, Env) ->
    ordering('Equal', Span, Env);
compared([Last], _Span, Compare, _Env) ->
    field_compared(Last, Compare);
compared([Field | Rest], Span, Compare, Env) ->
    Order = #p_var{span = Span, name = order},
    #e_match{span = Span, scrutinee = field_compared(Field, Compare),
             clauses = [#clause{span = Span,
                                pattern = #p_constructor{span = Span,
                                                         namespace = prelude_namespace(constructors,
                                                                             'Equal', Env),
                                                         name = 'Equal'},
                                body = compared(Rest, Span, Compare, Env)},
                        #clause{span = Span, pattern = Order,
                                body = #e_var{span = Span, name = order}}]}.

%% A field's two values compared at the field's type, which the pattern
%% gives them, by the type's own compare, a parameter's through the
%% requirement and the type's own as a recursion (§3.10, §4.9).
field_compared({Annotation, Left, Right}, Compare) ->
    Span = ern_ast:span(Annotation),
    #e_call{span = Span, callee = #e_var{span = Span, namespace = Compare, name = compare},
            args = [#e_var{span = Span, name = Left}, #e_var{span = Span, name = Right}]}.

ordering(Name, Span, Env) ->
    #e_constructor{span = Span, namespace = prelude_namespace(constructors, Name, Env),
                   name = Name}.

%% Report §4.2: the prelude's name as the module may write it, `Prelude.`
%% before it where the module or the session hides it.
prelude_namespace(types, Name, Env) ->
    hidden_namespace(own_type_name(Name, Env) =/= error);
prelude_namespace(constructors, Name, #env{local_constructors = LocalConstructors} = Env) ->
    hidden_namespace(is_map_key(Name, LocalConstructors)
                orelse session_name(constructors, Name, Env) =/= error).

hidden_namespace(true) -> ['Prelude'];
hidden_namespace(false) -> [].

%% Report §11.5: a constructor as a diagnostic names it: plain where the
%% module or the session declares it, as §9 lists it where the prelude
%% does, `Prelude.x` where one of theirs hides it, and another module's
%% whole, from the root.
-spec constructor_text(#constructor_info{}, env()) -> string().
constructor_text(ConstructorInfo, Env) ->
    named_constructor(ConstructorInfo, fun(Namespace) -> Namespace end, Env).

%% Report §11.5: the constructor of a construction as a diagnostic names
%% it (constructor_text/2); a pattern's is named from the constructor its
%% check has looked up (infer_pattern/2).
constructed_text(#e_constructor{span = Span, namespace = Namespace, name = Name}, Env) ->
    constructor_text(lookup_constructor(Span, Namespace, Name, Env), Env).

%% Report §11.5: a constructor as code a diagnostic writes it, in its
%% message or its help: another module's in its shortest resolving form
%% where the error stands.
-spec constructor_code(#constructor_info{}, env()) -> string().
constructor_code(ConstructorInfo, #env{type_state = TypeState} = Env) ->
    named_constructor(ConstructorInfo,
                      fun(Namespace) -> ern_types:code_namespace(Namespace, TypeState) end, Env).

named_constructor(#constructor_info{qualified_name = [Name]}, _Form, Env) ->
    ern_namespace:text(prelude_namespace(constructors, Name, Env) ++ [Name]);
named_constructor(#constructor_info{qualified_name = QualifiedName, name = Name}, Form,
                  #env{namespace = Own, session_scope = SessionScope} = Env) ->
    Namespace = lists:droplast(QualifiedName),
    case {Namespace =:= Own orelse session_name(constructors, Name, Env) =:= {ok, QualifiedName},
          maps:find(Namespace, maps:get(input_names, SessionScope, #{}))} of
        {true, _} -> atom_to_list(Name);
        %% report §11.2: a session constructor a later input declared again
        %% prints under the input that declared it
        {false, {ok, InputName}} -> InputName ++ "." ++ atom_to_list(Name);
        {false, error} -> ern_namespace:text(Form(Namespace) ++ [Name])
    end.

%%
%% The fill (report §5.6)
%%

%% Report §5.6: the name after `..` is a namespace where it is a qualified
%% name of type names alone, a constructor of the same name notwithstanding,
%% since no constructor is a record an update could take fields from; and
%% an expression otherwise. `Prelude.` reaches a name, not a namespace
%% (§4.2).
fill_namespace(#e_constructor{span = Span, namespace = ['Prelude'], name = Name, args = none,
                              base = undefined}, _) ->
    fail(Span, 'prelude-namespace',
         "`Prelude." ++ atom_to_list(Name) ++ "` names no namespace: `Prelude.` reaches"
         " one of the prelude's names", [],
         "write the namespace after `..` as it is, `.." ++ atom_to_list(Name) ++ "`");
fill_namespace(#e_constructor{namespace = Namespace, name = Name, args = none, base = undefined},
               _) ->
    {namespace, Namespace ++ [Name]};
fill_namespace(_, _) ->
    expression.

%% Report §5.6: `Ops(..Set)`, each field not given beside the namespace the
%% declaration of its name there, at the field's type, as the construction
%% that names each would be.
filled(#e_constructor{span = Span, name = Name,
                      base = Base} = Expr,
       Namespace, Names, FieldTypes, Constructed, FieldSets, Env) ->
    BaseSpan = ern_ast:span(Base),
    %% report §5.6: the local or the binding the record is the initializer
    %% of, whose annotation fixes the record's type
    Binder = case Env#env.binder of
                 {Span, Bound} -> atom_to_list(Bound);
                 _ -> none
             end,
    %% report §11.5: the fill as the source writes it, in backticks
    #e_constructor{written = BaseWritten, name = BaseName} = Base,
    WrittenBase = ern_namespace:text(BaseWritten ++ [BaseName]),
    Written = "`" ++ ern_namespace:text(Expr#e_constructor.written ++ [Name]) ++ "(.."
        ++ WrittenBase ++ ")`",
    %% report §5.6: a path updates a value, which a namespace is not
    lists:foreach(fun(#field_set{span = SetSpan, name = Field, path = [_ | _] = Rest}) ->
                          fail(SetSpan, 'misplaced-path',
                               "`" ++ path_text([Field | Rest]) ++ "` is a path, which"
                               " updates a value, and `.." ++ WrittenBase
                               ++ "` names a namespace");
                     (_) ->
                          ok
                  end, FieldSets),
    Given = [Field || #field_set{name = Field} <- FieldSets],
    Missing = [Field || Field <- Names, not lists:member(Field, Given)],
    alias_namespace(BaseSpan, Namespace, Env),
    named_namespace(BaseSpan, Namespace, Env),
    {Filled, Env1} = lists:mapfoldl(fun(Field, Acc) ->
                                        fill_field(BaseSpan, {Written, WrittenBase}, Namespace,
                                                   Field, Acc)
                                    end, Env, Missing),
    infer_named(Expr#e_constructor{base = undefined}, Names, FieldTypes, Constructed, undefined,
                FieldSets ++ Filled, #fill{written = Written, base = WrittenBase,
                                           namespace = Namespace, filled = Missing,
                                           binder = Binder}, Env1).

%% Report §5.6, §4.2: a fill's namespace names a module or a type: the
%% module's own, the prelude's, a module whose interface was given, or a
%% type in scope. One that names neither is refused as the type of its
%% name is, `unknown type Nope`, and as private or under `Ernest` where
%% such a type is, before any field is filled from it, so that a field it
%% lacks is told of a namespace that is there; its whole namespace is the
%% one the shell offers to load, and the build and the prompt name its
%% first segment found nowhere as no module, as a qualified name's
%% (ern_build:found_nowhere/4, §11.5).
named_namespace(Span, Namespace, Env) ->
    is_module_or_type(Namespace, Env) orelse named_type_namespace(Span, Namespace, Env).

%% Whether a fill's namespace names, as it is written, a module, the
%% module's own, the prelude's or one whose interface was given, or a type
%% by its qualified name.
is_module_or_type(Namespace, #env{namespace = Own, modules = Modules, types = Types}) ->
    Namespace =:= Own orelse Namespace =:= ['Prelude'] orelse is_map_key(Namespace, Modules)
        orelse is_map_key(Namespace, Types).

%% Report §3.12, §5.6: a fill's namespace that names no module and no type
%% but an alias, the module's, the session's at the prompt or another
%% module's, is refused at the namespace, whether a field is filled from it
%% or not, since an alias is no namespace (no_namespace/5); the alias is
%% named as §11.5 prints a name, plain where the module or the session
%% declares it.
alias_namespace(Span, Namespace, Env) ->
    case {is_module_or_type(Namespace, Env), namespace_alias(Namespace, Env)} of
        {false, {ok, Text, AliasInfo}} ->
            no_namespace(Span, Text, AliasInfo, fun(Expansion) -> ".." ++ Expansion end, Env);
        _ ->
            ok
    end.

%% The alias a fill's namespace names, with its name as the message
%% writes it, or none where it names none.
namespace_alias([Name], Env) ->
    case own_alias(Name, Env) of
        {ok, AliasInfo} -> {ok, atom_to_list(Name), AliasInfo};
        error -> none
    end;
namespace_alias(Namespace, #env{namespace = Own, aliases = Aliases}) ->
    case {Aliases, lists:droplast(Namespace)} of
        {#{Namespace := AliasInfo}, Own} -> {ok, atom_to_list(lists:last(Namespace)), AliasInfo};
        {#{Namespace := AliasInfo}, _} -> {ok, ern_namespace:text(Namespace), AliasInfo};
        _ -> none
    end.

%% Report §3.12, §4.2: a qualified name whose first segment names no
%% module here, neither the module's own nor one whose interface was
%% given, but an alias of the module's or of the session's, is refused at
%% the name, since an alias is no namespace (no_namespace/5).
alias_segment(Span, [First | Rest], Env) ->
    case segment_alias(First, Env) of
        {ok, AliasInfo} ->
            no_namespace(Span, atom_to_list(First), AliasInfo,
                         fun(Expansion) -> ern_namespace:text([Expansion | Rest]) end, Env);
        error ->
            ok
    end.

%% The alias a qualified name's first segment names where it names no
%% module here, neither the module's own nor one whose interface was given,
%% but an alias of the module's or of the session's; error otherwise.
segment_alias(First, #env{namespace = Own, modules = Modules} = Env) ->
    case lists:any(fun(Module) -> lists:prefix([First], Module) end,
                   [Own | maps:keys(Modules)]) of
        true -> error;
        false -> own_alias(First, Env)
    end.

%% Report §3.12, §11.5: an alias, named Text, written where a namespace
%% is, a qualified name's first segment or a fill's namespace, is refused
%% there, one refusal for both, its help the name with the expansion in the
%% alias's place, as Written writes it, where the expansion is a type's
%% name alone, printed as §11.5 prints a type; none otherwise.
-spec no_namespace(ern_diagnostic:position() | ern_diagnostic:span(), string(), #alias_info{},
                   fun((string()) -> string()), env()) -> no_return().
no_namespace(Span, Text, #alias_info{body = Body}, Written, #env{type_state = TypeState}) ->
    Help = case Body of
               {tcon, _, []} -> "write `" ++ Written(ern_types:format(Body, TypeState)) ++ "`";
               _ -> undefined
           end,
    no_namespace(Span, Text, Help).

%% The refusal of an alias, named Text, as no namespace, with Help.
-spec no_namespace(ern_diagnostic:position() | ern_diagnostic:span(), string(),
                   string() | undefined) -> no_return().
no_namespace(Span, Text, Help) ->
    fail(Span, 'alias-namespace', Text ++ " is an alias, which is no namespace", [], Help).

named_type_namespace(Span, [Name] = Namespace, Env) ->
    own_type_name(Name, Env) =/= error
        orelse throw({type_error, #diagnostic{span = ern_diagnostic:span(Span),
                                               code = 'unknown-name',
                                               message = "unknown type " ++ atom_to_list(Name),
                                               unknown_namespace = Namespace}});
named_type_namespace(Span, Namespace, Env) ->
    try lookup_type_name(Span, lists:droplast(Namespace), lists:last(Namespace), Env) of
        _ -> true
    catch
        throw:{type_error, #diagnostic{unknown_namespace = [_ | _]} = Diagnostic} ->
            throw({type_error, Diagnostic#diagnostic{unknown_namespace = Namespace,
                                                     unknown_qualified_name = Namespace}})
    end.

%% A field filled from the namespace, which must declare its name; one
%% under `Ernest` is refused as the toolchain's own (report §4.2). Report
%% §5.6: a fill takes no member, which no use site names (§4.5), and a
%% field whose name in the namespace names one is refused saying so, the
%% member named by its type's name as §11.5 prints it and the help giving
%% the field beside the namespace as the source writes it: `compare` as the
%% pun, which the use site's `compare` reaches the member through, and
%% `negate` as the lambda over prefix `-`.
fill_field(Span, {Written, WrittenBase}, Namespace, Field, Env) ->
    ernest_qualified(Span, "name", Namespace, Field, Env),
    case is_member_name(Namespace, Field, Env) of
        true ->
            Given = case Field of
                        compare -> "=compare";
                        negate -> "negate = fn(x) = -x"
                    end,
            Member = member_text({tcon, Namespace, []}, Field, Env#env.type_state),
            fail(Span, 'fill-lacks-field',
                 Written ++ " lacks " ++ atom_to_list(Field) ++ ": " ++ Member
                 ++ " is a member, which a fill does not take", [],
                 "add `" ++ Given ++ "` beside `.." ++ WrittenBase ++ "`");
        false ->
            ok
    end,
    Declared = try lookup_value(Span, Namespace, Field, Env) of
                   {_, _, Env1} -> {ok, Env1}
               catch
                   throw:{type_error, _} -> none
               end,
    case Declared of
        {ok, Env2} ->
            {#field_set{span = Span, name = Field,
                        expr = #e_var{span = Span, namespace = Namespace, name = Field}}, Env2};
        none ->
            fail(Span, 'fill-lacks-field',
                 Written ++ " lacks " ++ atom_to_list(Field) ++ ": "
                 ++ ern_namespace:text(Namespace) ++ " has no " ++ atom_to_list(Field))
    end.

%%
%% A path in a record update (report §5.6)
%%

%% Report §5.6: `Pool(..pool, stats.indexed = e)` is `Pool(..pool, stats =
%% Stats(..pool.stats, indexed = e))`, the base and each value bound once,
%% in source order, before the construction reads them (§5.1); each type
%% along a path has one constructor with the named field. The bindings
%% take names no program spells (§2.3).
updated_through_paths(#e_constructor{span = Span, name = Name} = Expr, Names, FieldTypes,
                      Constructed, Base, FieldSets, Env) ->
    lists:foreach(fun(#field_set{span = SetSpan, name = FieldName}) ->
                      lists:member(FieldName, Names)
                          orelse fail(SetSpan, 'unknown-field',
                                      atom_to_list(Name) ++ " has no field "
                                      ++ atom_to_list(FieldName))
                  end, FieldSets),
    no_path_covers_another(FieldSets),
    %% report §5.2: the base and each field's value are places; §11.5: a
    %% field's value here has no help
    Made = made_place(Expr),
    {TypedBase, BaseType, Env1} = infer(Base, placed(Base, Made, Env)),
    Label = {constructor_name_span(Expr),
             "a constructor of " ++ ern_types:format(Constructed, Env1#env.type_state)},
    Env2 = unify_at(ern_ast:span(Base), Constructed, BaseType, Env1,
                    "the base of `..` must have the constructor's type", Label),
    BaseSpan = ern_ast:span(Base),
    Env3 = bind_locals([{'$base', BaseType}], Env2),
    {Bound, Env4} = lists:mapfoldl(fun(Indexed, Acc) ->
                                       bound_value(Indexed, Made#place{expected = unknown}, Acc)
                                   end, Env3, lists:enumerate(FieldSets)),
    Bindings = [binding('$base', BaseSpan, TypedBase, BaseType)
                | [Binding || {_, {Binding, _}} <- Bound, Binding =/= none]],
    Sets = [{FieldName, Path, ValueName, SetSpan}
            || {#field_set{span = SetSpan, name = FieldName, path = Path}, {_, ValueName}}
                   <- Bound],
    Local = annotatable(TypedBase, Env),
    Construction = Expr#e_constructor{base = #e_var{span = BaseSpan, name = '$base'},
                                      args = {named, [update_set(Group, Names, FieldTypes, Local,
                                                                 Env4)
                                                      || Group <- by_first_segment(Sets)]}},
    {TypedConstruction, _, Env5} = infer(Construction, Env4),
    {#e_block{span = Span, statements = Bindings ++ [TypedConstruction], type = Constructed},
     Constructed, restored_scope(Env, Env5)}.

%% A value bound to a name of its own, unless it is such a name already,
%% as the values of an inner update are.
bound_value({_, #field_set{expr = #e_var{namespace = [], name = Bound}} = FieldSet}, Place, Env)
  when is_atom(Bound) ->
    case atom_to_list(Bound) of
        [$$ | _] -> {{FieldSet, {none, Bound}}, Env};
        _ -> fresh_bound_value(FieldSet, Place, Env)
    end;
bound_value({_, FieldSet}, Place, Env) ->
    fresh_bound_value(FieldSet, Place, Env).

fresh_bound_value(#field_set{span = SetSpan, expr = Value} = FieldSet, Place, Env) ->
    ValueName = list_to_atom("$value" ++ integer_to_list(map_size(Env#env.locals))),
    {TypedValue, ValueType, Env1} = infer(Value, placed(Value, Place, Env)),
    {{FieldSet, {binding(ValueName, SetSpan, TypedValue, ValueType), ValueName}},
     bind_locals([{ValueName, ValueType}], Env1)}.

binding(Name, Span, TypedExpr, Type) ->
    #binding{span = Span, pattern = #p_var{span = Span, name = Name, type = Type},
             operator = '=', expr = TypedExpr}.

%% The field sets by their first segment, in the order the segments first
%% stand, each with its members in source order.
by_first_segment(Sets) ->
    Ordered = [FieldName || {FieldName, _, _, _} <- Sets],
    [{FieldName, [Set || {Name, _, _, _} = Set <- Sets, Name =:= FieldName]}
     || FieldName <- lists:uniq(Ordered)].

%% A field given plainly reads its bound value; one reached by paths is the
%% inner update, whose base is the field of the outer base and whose field
%% sets are the paths shortened by their first segment. Report §11.5: a
%% field left open, whose type's declaration has the error, keeps the
%% base's value, the paths' values checked alone, and the module, which
%% fails, is not compiled.
update_set({FieldName, [{FieldName, [], ValueName, SetSpan}]}, _Names, _FieldTypes, _Local,
           _Env) ->
    #field_set{span = SetSpan, name = FieldName,
               expr = #e_var{span = SetSpan, name = ValueName}};
update_set({FieldName, [{_, _, _, FirstSpan} | _] = Members}, Names, FieldTypes, Local, Env) ->
    Base = #e_selection{span = FirstSpan, expr = #e_var{span = FirstSpan, name = '$base'},
                        field = FieldName, field_span = FirstSpan},
    Sets = [#field_set{span = SetSpan, name = Next, path = Rest,
                       expr = #e_var{span = SetSpan, name = ValueName}}
            || {_, [Next | Rest], ValueName, SetSpan} <- Members],
    Expr = case reached_constructor(FieldName, Members, Names, FieldTypes, Local, Env) of
               unknown ->
                   Base;
               {Namespace, Inner} ->
                   #e_constructor{span = FirstSpan, namespace = Namespace, name = Inner,
                                  base = Base, args = {named, Sets}}
           end,
    #field_set{span = FirstSpan, name = FieldName, expr = Expr}.

%% Report §5.6, §11.5: the one constructor of the type a path reaches
%% through the field, as the construction writes it, or unknown where the
%% field is left open; outside its module a path reaches no abstract type
%% and no private one (reached_type/4).
reached_constructor(FieldName, [{_, Path, _, FirstSpan} | _], Names, FieldTypes, Local,
                    #env{type_state = TypeState} = Env) ->
    Written = path_text([FieldName | Path]),
    FieldType = ern_types:resolve(lists:nth(index_of(FieldName, Names), FieldTypes), TypeState),
    Shown = ern_types:format(FieldType, TypeState),
    case FieldType of
        {tcon, QualifiedName, _} ->
            case reached_type(FirstSpan, QualifiedName, Shown, Env) of
                #type_info{constructors = [#constructor_info{qualified_name = Constructor}]} ->
                    {constructor_namespace(Constructor, Env), lists:last(Constructor)};
                #type_info{constructors = []} ->
                    fail(FirstSpan, 'fieldless-path',
                         "`" ++ Written ++ "` reaches " ++ Shown
                         ++ ", which has no fields");
                #type_info{constructors = Constructors} ->
                    fail(FirstSpan, 'several-constructors',
                         io_lib:format("`~s` reaches ~s, which has ~B constructors,"
                                                  " and a path goes through a type with one",
                                                  [Written, Shown, length(Constructors)]))
            end;
        {tvar, _} ->
            ern_types:is_unknown(FieldType, TypeState)
                orelse fail(FirstSpan, 'undetermined-type',
                            "the type of " ++ atom_to_list(FieldName) ++ " under `"
                            ++ Written ++ "` is not determined", [],
                            annotate_help(Local)),
            unknown;
        _ ->
            fail(FirstSpan, 'fieldless-path',
                 "`" ++ Written ++ "` reaches " ++ Shown ++ ", which has no fields")
    end.

%% Report §4.2: a constructor as the module writes it, the prelude's past a
%% name the module hides, and its own plain.
constructor_namespace([Name], Env) ->
    prelude_namespace(constructors, Name, Env);
constructor_namespace(QualifiedName, #env{namespace = OwnNamespace}) ->
    case lists:droplast(QualifiedName) of
        OwnNamespace -> [];
        Namespace -> Namespace
    end.

%% Report §5.6, §11.5: no path is a prefix of another, and none is given
%% twice; the second is reported, the first labeled.
no_path_covers_another(FieldSets) ->
    Paths = [{[FieldName | Path], SetSpan}
             || #field_set{span = SetSpan, name = FieldName, path = Path} <- FieldSets],
    lists:foldl(fun({Path, Span}, Earlier) ->
                    [case {Path =:= Other,
                           lists:prefix(Path, Other) orelse lists:prefix(Other, Path)} of
                         {true, _} ->
                             fail(Span, 'duplicate-field',
                                  "field " ++ path_text(Path) ++ " is given twice",
                                  [{ern_diagnostic:span(OtherSpan), "first given here"}],
                                  undefined);
                         {false, true} ->
                             fail(Span, 'overlapping-paths',
                                  "`" ++ path_text(Path) ++ "` and `" ++ path_text(Other)
                                  ++ "` update one field",
                                  [{ern_diagnostic:span(OtherSpan), "given here"}],
                                  "give the field once, or paths into it that do not overlap");
                         _ -> ok
                     end || {Other, OtherSpan} <- Earlier],
                    [{Path, Span} | Earlier]
                end, [], Paths),
    ok.

path_text(Path) -> lists:join(".", [atom_to_list(Segment) || Segment <- Path]).

%%
%% Requirements (report §4.9)
%%

%% Whether the requirement in force names the member at the type variable.
is_in_force(TypeVariable, Member, #env{requirement = Requirement, type_state = TypeState}) ->
    Resolved = ern_types:resolve(TypeVariable, TypeState),
    lists:any(fun({Named, Name}) ->
                  Name =:= Member andalso ern_types:resolve(Named, TypeState) =:= Resolved
              end, Requirement).

%% Report §4.9: a member's shape at the type it is taken of: `compare`
%% answers an Ordering, `negate` and an operator the type itself.
member_arity(negate) -> 1;
member_arity(_) -> 2.

member_shape_at(compare, Type) -> {tfn, [Type, Type], none, {tcon, ['Ordering'], []}};
member_shape_at(negate, Type) -> {tfn, [Type], none, Type};
member_shape_at(_Operator, Type) -> {tfn, [Type, Type], none, Type}.

declaration_text(#env{definition = {_, Name}}) -> Name;
declaration_text(_) -> "the definition".

%% The variable's name and the declaration whose signature writes it, or
%% none.
signature_variable(Type, #env{signature = Signature, type_state = TypeState}) ->
    Resolved = ern_types:resolve(Type, TypeState),
    case [{atom_to_list(Name), Declaration}
          || {Variable, Name, Declaration} <- Signature,
             ern_types:resolve(Variable, TypeState) =:= Resolved] of
        [Found | _] -> Found;
        [] -> none
    end.

%% The definition with each #pending_member{} its uses left replaced by what
%% supplies it (report §4.9): every one is resolved where it stands, since
%% a local fn's were resolved at its own end.
supplied(#pending_member{span = Span, type = Type, member = Member, need = Need,
                         parameters = Parameters}, Env) ->
    %% report §11.5: a member at a type a failed definition left open is
    %% that definition's error, and the module, which fails, is not emitted
    case ern_types:is_unknown(Type, Env#env.type_state) of
        true ->
            {undefined, Env};
        false ->
            %% report §4.9: the lambdas' parameters in scope at the use, which
            %% the help of a variable no requirement can name reads
            {Supply, Env1} = supply(Span, Type, Member, Need, undefined,
                                    Env#env{lambda_parameters = Parameters}),
            {Supply, Env1#env{lambda_parameters = Env#env.lambda_parameters}}
    end;
supplied(#e_interpolation{} = Interpolation, Env) ->
    {Chain, Env1} = interpolation_chain(Interpolation, Env),
    supplied(Chain, Env1);
supplied(Node, Env) when is_tuple(Node) ->
    {Elements, Env1} = lists:mapfoldl(fun supplied/2, Env, tuple_to_list(Node)),
    {list_to_tuple(Elements), Env1};
supplied(Nodes, Env) when is_list(Nodes) ->
    lists:mapfoldl(fun supplied/2, Env, Nodes);
supplied(Leaf, Env) ->
    {Leaf, Env}.

%% Report §4.9: what supplies the member at the type once the definition is
%% inferred. A type variable is the requirement's in force; `show` at a type
%% known whole its descriptor; an operator on a prelude type the runtime's
%% own operation; and a known type its member, with that member's own
%% requirement supplied at its type, members supplying members. Outer is the
%% member first needed, {Type, Member}, where this one supplies another's
%% requirement.
supply(Span, Type, service, _Need, _Outer, #env{type_state = TypeState} = Env) ->
    %% report §3.11, §8.7: a service's message type is known whole where the
    %% service is made, and crosses
    Message = ern_types:substitute(ern_types:resolve(Type, TypeState), TypeState),
    Text = ern_types:format(Message, TypeState),
    ern_types:free_variables(Message, TypeState) =:= []
        orelse fail(Span, 'crossing-type-variable',
                    "Peer.service names a service at a message type known whole, and here"
                    " it is " ++ Text, [],
                    "annotate the service where it is bound, `let service : Peer.Service(Msg) ="
                    " Peer.service(\"name\")`"),
    case {ern_bound:binds(Message, Env), ern_bound:resource_message(Message)} of
        {false, _} ->
            {#service_type{type = Message}, Env};
        {_, {Phrase, Held}} ->
            %% report §3.11: the message type of a resource is bound itself
            fail(Span, 'node-bound-value',
                 "Peer.service names a service at " ++ Text ++ ", " ++ Phrase ++ ", which"
                 " is bound to its node", [],
                 "offer a process of the program's own, which holds the " ++ Held
                 ++ " and takes values that cross");
        {Why, none} ->
            fail(Span, 'node-bound-value',
                 "Peer.service names a service at " ++ Text ++ ", which is bound to its"
                 " node, since it holds " ++ Why, [],
                 "keep " ++ ern_bound:binds(Message, help, Env) ++ " out of " ++ Text
                 ++ "; send a value that crosses, which the process acts on")
    end;
supply(Span, Type, exposed, _Need, _Outer, #env{type_state = TypeState} = Env) ->
    %% report §8.4, Appendix E.12: Foreign.term gives its value at a type
    %% known whole, and no requirement names it, a record's fill among
    %% what cannot
    Substituted = ern_types:substitute(ern_types:resolve(Type, TypeState), TypeState),
    case ern_types:value_variables(Substituted, TypeState) of
        [] -> {#shown_type{type = Substituted, member = exposed}, Env};
        _ -> not_exposed(Span, Substituted, Env)
    end;
supply(Span, Type, Member, Need, Outer, #env{type_state = TypeState} = Env) ->
    case ern_types:resolve(Type, TypeState) of
        {tvar, _} = Variable ->
            case is_in_force(Variable, Member, Env) of
                true -> {#required_member{variable = Variable, member = Member}, Env};
                false -> not_in_force(Span, Variable, Member, Need, Outer, Env)
            end;
        Resolved when Member =:= show ->
            %% report §9.4, Appendix E.1: a type known whole is written by
            %% its descriptor, and one built from type variables the
            %% requirement in force names `show` for by the descriptor
            %% composed of theirs
            Substituted = ern_types:substitute(Resolved, TypeState),
            Unnamed = [Id || Id <- ern_types:value_variables(Substituted, TypeState),
                             not is_in_force({tvar, Id}, show, Env)],
            case Unnamed of
                [] ->
                    {#shown_type{type = Substituted}, Env};
                [Id | _] ->
                    case signature_variable({tvar, Id}, Env) of
                        none -> not_shown(Span, Substituted, Need, Env);
                        _ -> not_in_force(Span, {tvar, Id}, show, Need, Outer, Env)
                    end
            end;
        {tcon, QualifiedName, _} = Resolved ->
            case is_runtime_operation(QualifiedName, Member, Need) of
                true -> {undefined, Env};
                false -> known_member(Span, QualifiedName, Resolved, Member, Need, Outer, Env)
            end;
        {ttuple, Elements} = Resolved when Member =:= compare ->
            %% report §3.10: a tuple's compare is the language's, its
            %% components' compares in order, each supplied at its type
            Outer1 = case Outer of
                         undefined -> {Resolved, compare};
                         _ -> Outer
                     end,
            Supplying = case Need of
                            {operator, Operator} -> {operand, Operator};
                            _ -> Need
                        end,
            {Supplies, Env1} =
                lists:mapfoldl(fun(Element, Acc) ->
                                   supply(Span, Element, compare, Supplying, Outer1, Acc)
                               end, Env, Elements),
            {#tuple_compare{supplies = Supplies}, Env1};
        Resolved ->
            no_member(Span, Resolved, Member, Need, Outer, Env)
    end.

%% Report §4.8, §9.6: a prelude type's operator is the runtime's own
%% operation, or its module's, which the emitter names; an ordering is the
%% runtime's on the types it orders (ern_prelude:is_runtime_ordered/1), and
%% any other prelude type's is its module's compare, which a requirement
%% may need supplied, `List.compare`'s (§3.10).
is_runtime_operation([TypeName], Member, Need) when element(1, Need) =:= operator ->
    Member =/= compare orelse ern_prelude:is_runtime_ordered(TypeName);
is_runtime_operation(_, _, _) ->
    false.

%% The member of a known type, its shape checked where it supplies a
%% requirement (§4.9: an operator's and negate's result is the type itself),
%% and its own requirement supplied at the type, as any requirement is, the
%% operator that needed the member named in its errors.
known_member(Span, QualifiedName, Type, Member, Need, Outer, Env) ->
    case member_scheme(QualifiedName, Member, Env) of
        {undefined, Env1} ->
            private_member(Span, QualifiedName, Member, Env1),
            no_member(Span, Type, Member, Need, Outer, Env1);
        {Scheme, Env1} ->
            {Requirement, TypeState} = member_at(Span, Scheme, Type, Member, Need,
                                                 Env1#env.rigid, Env1#env.type_state),
            Outer1 = case Outer of
                         undefined -> {Type, Member};
                         _ -> Outer
                     end,
            Supplying = case Need of
                            {operator, Operator} -> {operand, Operator};
                            _ -> Need
                        end,
            {Supplies, Env2} =
                lists:mapfoldl(fun({Instanced, Needed}, Acc) ->
                                   supply(Span, Instanced, Needed, Supplying, Outer1, Acc)
                               end, Env1#env{type_state = TypeState}, Requirement),
            {#known_member{qualified_name = QualifiedName, member = Member,
                           supplies = Supplies}, Env2}
    end.

%% The member's instance at the type, and its requirement there: its
%% operands are the type, and where it supplies a requirement its result
%% is too. Report §4.9, §3.5: a member whose own type fixes a variable of
%% the annotations in scope, Rigid, which stands for every type, does not
%% fit, and is refused where it is needed.
member_at(Span, Scheme, Type, Member, Need, Rigid, TypeState) ->
    {Instance, Requirement, TypeState1} = ern_types:instance(Scheme, TypeState),
    {Operands, Result, TypeState2} = operands(Member, Type, TypeState1),
    Shape = member_shape_at(Member, Type),
    Fitted = case ern_types:unify(Operands, Instance, TypeState2) of
                 {ok, Unified} ->
                     case rigid_kept(Rigid, TypeState2) andalso not rigid_kept(Rigid, Unified) of
                         true -> misfit(Span, Type, Member, Shape, Instance, Need, TypeState2);
                         false -> Unified
                     end;
                 {error, _} ->
                     misfit(Span, Type, Member, Shape, Instance, Need, TypeState2)
             end,
    case {element(1, Need), Member} of
        {operator, _} -> {Requirement, Fitted};
        {_, compare} -> {Requirement, Fitted};
        _ -> {Requirement, answers(Span, Type, Member, Shape, Result, Need, Fitted)}
    end.

%% A member's function type over operands of the type, its effect and its
%% result open; a member whose own check failed has a variable for its
%% type, which takes this shape.
operands(Member, Type, TypeState) ->
    {Effect, TypeState1} = ern_types:fresh(TypeState),
    {Result, TypeState2} = ern_types:fresh(TypeState1),
    {{tfn, lists:duplicate(member_arity(Member), Type), Effect, Result}, Result, TypeState2}.

%% An operator member and negate supply a requirement only where they answer
%% the type itself.
answers(Span, Type, Member, Shape, Result, Need, TypeState) ->
    case ern_types:unify(Result, Type, TypeState) of
        {ok, TypeState1} ->
            TypeState1;
        {error, _} ->
            Wanted = member_text(Type, Member, TypeState),
            %% report §4.9: the requirement's shape, over its variable
            General = case member_arity(Member) of
                          1 -> "(a) -> a";
                          _ -> "(a, a) -> a"
                      end,
            fail(Span, 'member-misfit',
                 needer_text(Need) ++ " needs " ++ Wanted ++ " : "
                 ++ ern_types:format(Shape, TypeState) ++ ", and " ++ Wanted ++ " answers "
                 ++ ern_types:format(Result, TypeState), [],
                 "a requirement names `" ++ atom_to_list(Member) ++ "` at one type, " ++ General
                 ++ "; a function that takes the operation as a parameter takes this one")
    end.

-spec misfit(ern_diagnostic:span(), term(), atom(), term(), term(), term(), term()) ->
          no_return().
misfit(Span, Type, Member, Shape, Instance, Need, TypeState) ->
    fail(Span, 'member-misfit',
         needer_text(Need) ++ " needs " ++ member_text(Type, Member, TypeState) ++ " : "
         ++ ern_types:format(Shape, TypeState) ++ ", and the member's type is "
         ++ ern_types:format(Instance, TypeState)).

-spec no_member(ern_diagnostic:span(), term(), atom(), term(), term(), env()) -> no_return().
no_member(Span, Type, Member, Need, Outer, #env{type_state = TypeState, namespace = Namespace,
                                                 types = Types}) ->
    Wanted = case Outer of
                 undefined -> member_text(Type, Member, TypeState);
                 {OuterType, OuterMember} -> member_text(OuterType, OuterMember, TypeState)
             end,
    Text = ern_types:format(Type, TypeState),
    MemberText = atom_to_list(Member),
    %% report §11.5, §3.5, §4.5: the help names the fix: the member declared
    %% on a type of this module, `derives compare` on one the module
    %% declares with `type`, and another's value held in a type of the
    %% program's own that declares it; a function has no member to give
    Own = case ern_types:resolve(Type, TypeState) of
              {tcon, QualifiedName, _} ->
                  case lists:droplast(QualifiedName) =:= Namespace of
                      true -> {own, atom_to_list(lists:last(QualifiedName)),
                               is_underivable(QualifiedName, Types)};
                      false -> {other, QualifiedName}
                  end;
              {tfn, _, _, _} ->
                  function;
              _ ->
                  other
          end,
    Help = case {Own, Member} of
               {{own, Name, Underivable}, compare} -> "give " ++ Name ++ " a compare, "
                                                      ++ compare_ways(Name, Underivable, "fn");
               {{own, Name, _}, _} -> "declare `fn " ++ Name ++ "." ++ MemberText ++ "`";
               {function, _} -> undefined;
               _ -> "hold it in a type of your own that declares `" ++ MemberText ++ "`"
           end,
    %% report §11.5: another module's type, which the build or the shell
    %% gives the help of where it compiles the module's source
    Uncompared = case {Own, Member} of
                     {{other, [_, _ | _] = Other}, compare} ->
                         {lists:droplast(Other), lists:last(Other),
                          is_underivable(Other, Types)};
                     _ ->
                         undefined
                 end,
    throw({type_error, #diagnostic{span = ern_diagnostic:span(Span), code = 'missing-member',
                                   message = lists:flatten(needer_text(Need) ++ " needs " ++ Wanted
                                                           ++ ", and " ++ Text ++ " has no "
                                                           ++ atom_to_list(Member)),
                                   help = Help, uncompared = Uncompared}}).

%% Report §11.5: the ways to give the type Name a compare, `derives compare`
%% on its declaration but where it can derive nothing, Underivable, and its
%% member declared with Keyword, `fn` or `export fn`.
-spec compare_ways(string(), boolean(), string()) -> string().
compare_ways(Name, Underivable, Keyword) ->
    lists:append(["`derives compare` on its declaration or " || not Underivable])
        ++ "`" ++ Keyword ++ " " ++ Name ++ ".compare`".

%% Report §3.5, §4.7: a foreign type and a type with no constructor derive
%% nothing, having no constructors to compare.
is_underivable(QualifiedName, Types) ->
    case Types of
        #{QualifiedName := #type_info{foreign = true}} -> true;
        #{QualifiedName := #type_info{constructors = []}} -> true;
        _ -> false
    end.

-spec not_in_force(ern_diagnostic:span(), term(), atom(), term(), term(), env()) -> no_return().
not_in_force(Span, Variable, Member, Need, Outer, #env{type_state = TypeState} = Env) ->
    %% report §4.9, §11.5: a variable of the enclosing signature is the
    %% requirement's to name, a fill's among them (§5.6)
    case {signature_variable(Variable, Env), Need} of
        {{Name, Declaration}, _} ->
            Wanted = Name ++ "." ++ atom_to_list(Member),
            fail(Span, 'undeclared-requirement',
                 needer_text(Need) ++ " needs " ++ Wanted ++ ", which " ++ Declaration
                 ++ " does not declare", [], requirement_help(Wanted, Declaration));
        {none, {fill, _, Binder}} ->
            Name = variable_text(Variable, TypeState),
            %% report §5.6, §11.5: the binding that holds the record is what
            %% an annotation fixes, and with none the value is bound with
            %% one, as Io.debug's help says
            Help = case Binder of
                       none -> "bind the value with an annotation, `let value : ... = ...`";
                       _ -> "annotate the binding, `let " ++ Binder ++ " : ... = ...`"
                   end,
            fail(Span, 'unnameable-requirement',
                 needer_text(Need) ++ " needs " ++ Name ++ "." ++ atom_to_list(Member)
                 ++ ", and the record's type leaves the variable " ++ Name
                 ++ " undetermined", [], Help);
        {none, {shown, _}} ->
            not_shown(Span, ern_types:substitute(Variable, TypeState), Need, Env);
        {none, _} ->
            {Name, At} = holder_text(Variable, Need, Outer, TypeState),
            Wanted = Name ++ "." ++ atom_to_list(Member),
            case Env#env.definition of
                {'let', _} ->
                    fail(Span, 'requirement-in-let',
                         needer_text(Need) ++ " needs " ++ Wanted
                         ++ ", which a top-level `let` cannot declare", [],
                         "declare a `fn` with `needs " ++ Wanted ++ "`");
                {fn, [$$ | _]} ->
                    %% report §11.2: an input at the prompt, named as no
                    %% program names a function (§2.3), has no signature
                    fail(Span, 'unnameable-requirement',
                         needer_text(Need) ++ " needs " ++ Wanted ++ ", " ++ At, [],
                         "apply it at a known type, or declare a `fn` with the requirement");
                _ ->
                    fail(Span, 'unnameable-requirement',
                         needer_text(Need) ++ " needs " ++ Wanted ++ ", " ++ At, [],
                         open_help(Variable, Wanted, Outer, Env))
            end
    end.

%% Report §4.9: the variable no requirement can name, as the type that
%% holds it names it, `at the a of Either(a, Int)`: for a call the first of
%% the callee's parameter types that holds it, as the call instantiates
%% them, or else its result type; for an operator its operand's type. Where
%% that type is the variable alone, and for a name taken as a value, no type
%% is named. An unnamed variable takes no name the signature's variables
%% carry (report §11.5).
holder_text(Variable, Need, Outer, TypeState) ->
    {tvar, Id} = ern_types:resolve(Variable, TypeState),
    Holds = fun(Type) -> lists:member(Id, ern_types:free_variables(Type, TypeState)) end,
    Holder = case {Need, Outer} of
                 {{call, _, Callee}, _} ->
                     case ern_types:substitute(Callee, TypeState) of
                         {tfn, Params, _, Result} ->
                             case [Param || Param <- Params ++ [Result], Holds(Param)] of
                                 [First | _] -> First;
                                 [] -> Variable
                             end;
                         _ ->
                             Variable
                     end;
                 {_, {OuterType, _}} ->
                     OuterType;
                 _ ->
                     Variable
             end,
    Unnamed = "a type variable no requirement can name",
    case ern_types:resolve(Holder, TypeState) of
        {tvar, Id} ->
            {string:trim(ern_types:format(Variable, TypeState), trailing, "=+"),
             "at " ++ Unnamed};
        _ ->
            {HolderText, VariableText} = ern_types:format_pair(Holder, Variable, [], TypeState),
            Name = string:trim(VariableText, trailing, "=+"),
            {Name, "at the " ++ Name ++ " of " ++ HolderText ++ ", " ++ Unnamed}
    end.

%% Report §11.5, §4.9: the help for a type variable no requirement names,
%% Wanted the requirement it needs, by what holds it: the type of the
%% nearest enclosing `fn`, and no type around it, a type variable its
%% signature could name, which takes the requirement there; a lambda's
%% parameter in scope at the use, the nearest lambda's first, which an
%% annotation of the parameter fixes, or, where that annotation writes the
%% variable, which a `fn` declared with the requirement keeps generic; or
%% else a type nothing fixes, which an annotation where the value is bound
%% fixes. Each form writes the type's open parts `...`.
open_help(Variable, Wanted, Outer,
          #env{definition_type = DefinitionType, definition_level = DefinitionLevel,
               lambda_parameters = Parameters, type_state = TypeState} = Env) ->
    {tvar, Id} = ern_types:resolve(Variable, TypeState),
    Holds = fun(Type) -> lists:member(Id, ern_types:free_variables(Type, TypeState)) end,
    Held = DefinitionType =/= undefined andalso Holds(DefinitionType)
        andalso not ern_types:is_enclosing(Id, DefinitionLevel, TypeState),
    case {Held, [Parameter || {_, Type} = Parameter <- Parameters, Holds(Type)], Outer} of
        {true, _, _} ->
            "annotate it with a type variable of " ++ declaration_text(Env)
                ++ "'s signature, and add the requirement there";
        {false, [{#param{pattern = Pattern, annotation = Annotation}, Type} | _], _} ->
            case writes_variable(Annotation, Variable, TypeState) of
                true -> "declare a `fn` with `needs " ++ Wanted ++ "`";
                false -> parameter_help(Pattern, ern_types:format_annotation(Type, TypeState))
            end;
        {false, [], undefined} ->
            "annotate the value where it is bound";
        {false, [], {OuterType, _}} ->
            "annotate the value where it is bound, `let value : "
                ++ ern_types:format_annotation(OuterType, TypeState) ++ " = ...`"
    end.

%% Report §11.5: the help line that adds a requirement, written as code.
requirement_help(Wanted, Declaration) ->
    "add `needs " ++ Wanted ++ "` to " ++ Declaration ++ "'s signature".

%% Report Appendix E.1, §4.9, §11.5: a `show` supplied at a type not known
%% whole, `Io.show`'s, and every other a requirement is supplied with,
%% `Io.debug`'s among them, which is refused as a call that needs its
%% `show`; each has the help. An annotation stands where a value is bound,
%% so the help binds it with one, its type written with `...` for what the
%% writer chooses.
-spec not_shown(ern_diagnostic:span(), term(), term(), env()) -> no_return().
not_shown(Span, Type, Need, #env{type_state = TypeState}) ->
    %% report §11.5: the help says what the fix does with the value, which
    %% Io.show writes and a call that needs its show is passed
    {Message, Passed} =
        case Need of
            {shown, Name} ->
                {"the type " ++ ern_types:format(Type, TypeState) ++ " is not known whole here,"
                 " and Io." ++ atom_to_list(Name) ++ " writes a value by its type", "show"};
            _ ->
                {needer_text(Need) ++ " needs " ++ ern_types:format(Type, TypeState)
                 ++ ".show, and Io.show writes a type known whole, or a requirement's type"
                 " variable", "pass"}
        end,
    fail(Span, 'type-not-known-whole', Message, [],
         "bind the value with an annotation, `let value : "
         ++ ern_types:format_annotation(Type, TypeState) ++ " = ...`, and " ++ Passed
         ++ " that; at a type variable of the signature, a requirement `needs a.show` lets it"
         " write the value").

%% Report §11.5, E.12: a type that holds a signature's variable is no
%% annotation's to fix, and a `foreign fn` gives such a value.
-spec not_exposed(ern_diagnostic:span(), term(), env()) -> no_return().
not_exposed(Span, Type, #env{type_state = TypeState} = Env) ->
    Help = case holds_signature_variable(Type, Env) of
               true -> "a value of a type variable is given by a `foreign fn` whose parameter is"
                       " of that variable";
               false -> "annotate the value where it is bound"
           end,
    fail(Span, 'type-not-known-whole',
         "the type " ++ ern_types:format(Type, TypeState) ++ " is not known whole here, and"
         " Foreign.term gives foreign code a value by its type", [], Help).

holds_signature_variable(Type, #env{signature = Signature, type_state = TypeState}) ->
    Free = ern_types:free_variables(Type, TypeState),
    lists:any(fun({Variable, _, _}) ->
                      case ern_types:resolve(Variable, TypeState) of
                          {tvar, Id} -> lists:member(Id, Free);
                          _ -> false
                      end
              end, Signature).

needer_text({call, Name, _}) -> Name;
needer_text({value, Name, _}) -> Name;
needer_text({fill, Name, _}) -> Name;
needer_text({shown, Name}) -> "Io." ++ atom_to_list(Name);
needer_text({operator, Operator}) -> "`" ++ operator_text(Operator) ++ "`";
needer_text({operand, Operator}) -> "`" ++ operator_text(Operator) ++ "`".

%% Report §11.5: the member of a type a message names, `Foo.compare`, and
%% a function type's apart from it, since `(Int) -> Int.compare` would read
%% as a function type whose result is `Int.compare`.
member_text(Type, Member, TypeState) ->
    Text = ern_types:format(Type, TypeState),
    case ern_types:resolve(Type, TypeState) of
        {tfn, _, _, _} -> "the " ++ atom_to_list(Member) ++ " of " ++ Text;
        _ -> Text ++ "." ++ atom_to_list(Member)
    end.

%% A type variable as an error names it, without the marks a printed type
%% gives it (report §11.5).
variable_text(Variable, TypeState) ->
    string:trim(ern_types:format(Variable, TypeState), trailing, "=+").

%% Report §3.5, §4.8: a field selection resolves against its operand's type
%% as an operator does, deferred while that type is still a variable, the
%% operand as typed naming the local to annotate.
select_result(Span, Field, Operand, OperandType, Env) ->
    case ern_types:resolve(OperandType, Env#env.type_state) of
        {tvar, _} ->
            {Result, TypeState} = ern_types:fresh(Env#env.type_state),
            Deferred = #deferred_selection{span = Span, field = Field, operand_type = OperandType,
                                           result = Result, local = annotatable(Operand, Env)},
            {Result, Env#env{type_state = TypeState, deferred = [Deferred | Env#env.deferred]}};
        _ ->
            resolve_select(Span, Field, OperandType, Env)
    end.

%% Report §3.5, §11.2: the fields a value of the type selects, each with
%% its type, by the rule selection itself follows: those every constructor
%% has, none of an abstract type outside its module, and none of a private
%% type of another module, which no name in scope reaches. The shell's
%% completion asks it.
-spec fields(ern_types:type(), env()) -> [{atom(), ern_types:type()}].
fields(Type, #env{type_state = TypeState, types = Types} = Env) ->
    case ern_types:resolve(Type, TypeState) of
        {tcon, QualifiedName, _} ->
            case maps:get(QualifiedName, Types, undefined) of
                #type_info{constructors = [#constructor_info{fields = {named, Names}} | _]} ->
                    lists:filtermap(fun(Field) -> selected(Field, Type, Env) end, Names);
                _ ->
                    []
            end;
        _ ->
            []
    end.

selected(Field, Type, Env) ->
    %% the position is never shown: a field that selects nothing is left out
    try resolve_select({1, 1, {1, 1}}, Field, Type, Env) of
        {FieldType, Env1} -> {true, {Field, ern_types:substitute(FieldType, Env1#env.type_state)}}
    catch
        throw:_ -> false
    end.

%% Report §3.5: the selector f exists where every constructor of the type
%% has a named field f, of one type, of a type whose fields the module may
%% name (reached_type/4).
resolve_select(Span, Field, OperandType, #env{type_state = TypeState} = Env) ->
    Type = ern_types:resolve(OperandType, TypeState),
    FieldText = atom_to_list(Field),
    Shown = ern_types:format(Type, TypeState),
    case Type of
        {tcon, QualifiedName, _} ->
            case reached_type(Span, QualifiedName, Shown, Env) of
                #type_info{constructors = [_ | _] = Constructors} ->
                    selected_field_type(Span, Field, Type, Constructors, Env);
                #type_info{} ->
                    fail(Span, 'unknown-field', Shown ++ " has no field " ++ FieldText)
            end;
        _ ->
            fail(Span, 'unknown-field', Shown ++ " has no field " ++ FieldText)
    end.

%% Report §3.5, §5.6, §11.5: the declaration of the type whose fields a
%% selector or a path reaches, Shown as the message prints it. Outside its
%% module an abstract type's fields are its module's alone (§4.4), and so
%% are a private type's, which another module's interface carries and no
%% name resolves to (§4.2): each is refused before its constructors are
%% read, whether or not it has the field.
reached_type(Span, QualifiedName, Shown,
             #env{types = Types, local_types = LocalTypes, private_types = PrivateTypes}) ->
    IsOwn = maps:get(lists:last(QualifiedName), LocalTypes, undefined) =:= QualifiedName,
    case {Types, PrivateTypes} of
        {#{QualifiedName := #type_info{abstract = true}}, _} when not IsOwn ->
            fail(Span, 'abstract-fields',
                 Shown ++ " is abstract, and its fields are its module's alone");
        {#{QualifiedName := TypeInfo}, _} ->
            TypeInfo;
        {_, #{QualifiedName := TypeInfo}} ->
            Module = lists:droplast(QualifiedName),
            fail(Span, 'private-name',
                 Shown ++ " is a type " ++ ern_namespace:text(Module)
                 ++ " keeps private, and its fields are its module's alone", [],
                 export_help(type_keyword(TypeInfo), QualifiedName, Module));
        _ ->
            %% report §11.1: a type no interface declares is the
            %% toolchain's own defect, not a type without fields
            erlang:error({undeclared_type, ern_namespace:text(QualifiedName)})
    end.

selected_field_type(Span, Field, Type, Constructors, Env) ->
    Shown = ern_types:format(Type, Env#env.type_state),
    HasField = fun(#constructor_info{fields = {named, FieldNames}}) ->
                       lists:member(Field, FieldNames);
                  (_) ->
                       false
               end,
    %% report §11.5, §5.4: a field selected of Unit has the help of the
    %% token after a `.`, a statement ended with a `.` before a line
    Help = case Type of
               ?UNIT -> "nothing ends with `.`, and statements are separated by `;`";
               _ -> undefined
           end,
    lists:any(HasField, Constructors)
        orelse fail(Span, 'unknown-field', Shown ++ " has no field " ++ atom_to_list(Field), [],
                    Help),
    %% report §11.5: each message names the constructors it compares
    Step = fun(ConstructorInfo, Acc) ->
               constructor_field_type(Span, Field, Type, Shown, ConstructorInfo, Acc)
           end,
    {FieldType, _, Env1} = lists:foldl(Step, {undefined, undefined, Env}, Constructors),
    {FieldType, Env1}.

%% The field's type in one constructor, unified with its type in the
%% constructor before, which the accumulator carries.
constructor_field_type(Span, Field, Type, Shown,
                       #constructor_info{fields = Fields} = ConstructorInfo,
                       {PreviousType, Previous, Env}) ->
    FieldNames = case Fields of {named, Named} -> Named; _ -> [] end,
    case index_of(Field, FieldNames) of
        none ->
            fail(Span, 'partial-field',
                 "not every constructor of " ++ Shown ++ " has the field "
                 ++ atom_to_list(Field) ++ ": " ++ constructor_text(ConstructorInfo, Env)
                 ++ " has none");
        Index ->
            {{tfn, FieldTypes, none, Constructed}, TypeState1} =
                constructor_instance(ConstructorInfo, Env#env.type_state),
            %% Constructed is Type's constructor applied to fresh variables
            Env1 = bound(Type, Constructed, Env#env{type_state = TypeState1}),
            ThisType = lists:nth(Index, FieldTypes),
            Env2 = case PreviousType of
                       undefined -> Env1;
                       _ -> one_field_type(Span, Field, Shown, {Previous, PreviousType},
                                           {ConstructorInfo, ThisType}, Env1)
                   end,
            {ThisType, ConstructorInfo, Env2}
    end.

one_field_type(Span, Field, Shown, {Previous, PreviousType}, {Constructor, FieldType},
               #env{type_state = TypeState} = Env) ->
    case ern_types:unify(PreviousType, FieldType, TypeState) of
        {ok, TypeState1} ->
            Env#env{type_state = TypeState1};
        {error, _} ->
            Name = atom_to_list(Field),
            fail(Span, 'inconsistent-field-type',
                 Shown ++ " has no field " ++ Name ++ " of one type: " ++ Name ++ " is "
                 ++ ern_types:format(PreviousType, TypeState) ++ " in "
                 ++ constructor_text(Previous, Env) ++ " and "
                 ++ ern_types:format(FieldType, TypeState) ++ " in "
                 ++ constructor_text(Constructor, Env))
    end.

index_of(Item, Items) -> index_of(Item, Items, 1).
index_of(_, [], _) -> none;
index_of(Item, [Item | _], Index) -> Index;
index_of(Item, [_ | Rest], Index) -> index_of(Item, Rest, Index + 1).

resolve_operator(Span, Operator, OperandType, #env{type_state = TypeState} = Env) ->
    Type = ern_types:resolve(OperandType, TypeState),
    case Type of
        ?INT when Operator =:= negate -> {OperandType, Env};
        ?FLOAT when Operator =:= negate -> {OperandType, Env};
        ?INT -> arith_or_order(Operator, OperandType, ?ARITH, Span, Env);
        ?FLOAT -> arith_or_order(Operator, OperandType, ['+', '-', '*', '/'], Span, Env);
        ?STRING when Operator =:= '<>' -> {OperandType, Env};
        %% report §3.10: a tuple is ordered where its components are, which
        %% its compare's supply checks once the definition is inferred
        {ttuple, _} -> arith_or_order(Operator, OperandType, [], Span, Env);
        {tcon, ['List'], _} when Operator =:= '<>' -> {OperandType, Env};
        ?BYTES when Operator =:= '<>' -> {OperandType, Env};
        {tcon, QualifiedName, _} when length(QualifiedName) > 1 ->
            user_operator(Span, Operator, OperandType, QualifiedName, Env);
        %% report §9.6: a prelude type the runtime orders has its ordering
        %% and no other operator here; any other prelude type's is a
        %% member, `Path.<>`, which the type's module provides
        {tcon, [TypeName] = QualifiedName, _} ->
            case ern_prelude:is_runtime_ordered(TypeName) of
                true -> arith_or_order(Operator, OperandType, [], Span, Env);
                false -> user_operator(Span, Operator, OperandType, QualifiedName, Env)
            end;
        _ -> not_defined(Span, Operator, Type, Env)
    end.

arith_or_order(Operator, OperandType, Arith, Span, Env) ->
    case lists:member(Operator, Arith) of
        true -> {OperandType, Env};
        false ->
            case lists:member(Operator, ?ORDER) of
                true -> {?BOOL, Env};
                false -> not_defined(Span, Operator, OperandType, Env)
            end
    end.

user_operator(Span, Operator, OperandType, QualifiedName, Env) ->
    Member = case lists:member(Operator, ?ORDER) of true -> compare; false -> Operator end,
    %% report §11.5: a member is printed as its type's name and its own
    Name = ern_types:format({tcon, QualifiedName, []}, Env#env.type_state) ++ "."
           ++ atom_to_list(Member),
    case member_scheme(QualifiedName, Member, Env) of
        {undefined, Env1} when Member =:= compare ->
            %% report §3.10, §11.5: an order on a type without compare is
            %% refused as compare and an order on a tuple holding it are
            private_member(Span, QualifiedName, Member, Env1),
            no_member(Span, OperandType, compare, {operator, Operator}, undefined, Env1);
        {undefined, Env1} ->
            private_member(Span, QualifiedName, Member, Env1),
            not_defined(Span, Operator, OperandType, Env1);
        {Scheme, Env1} ->
            {MemberType, TypeState1} = ern_types:instantiate(Scheme, Env1#env.type_state),
            %% as a reference to the member would, report §3.9
            Pending = instance_pending(MemberType, Span, TypeState1),
            {Effect, TypeState2} = ern_types:fresh(TypeState1),
            {Result, TypeState3} = ern_types:fresh(TypeState2),
            {Operands, Rule} =
                case Operator of
                    negate -> {[OperandType], Name ++ " does not fit an operand of "};
                    _ -> {[OperandType, OperandType], Name ++ " does not fit two operands of "}
                end,
            Declared = member_declared(QualifiedName, Member, Name, MemberType,
                                       Env1#env{type_state = TypeState3}),
            Env2 = unify_at(Span, {tfn, Operands, Effect, Result}, MemberType,
                            Env1#env{type_state = TypeState3,
                                     pending = Pending ++ Env1#env.pending},
                            Rule ++ ern_types:format(OperandType, TypeState3), Declared),
            Env3 = use_effect(Span, Name, Effect, undefined, Env2),
            case Member of
                compare ->
                    Env4 = unify_at(Span, {tcon, ['Ordering'], []}, Result, Env3,
                                    Name ++ " must return an Ordering"),
                    {?BOOL, Env4};
                _ ->
                    {Result, Env3}
            end
    end.

%% Report §11.5: a member this module declares is labeled at its
%% declaration with its type; another module's is not in the source shown.
member_declared(QualifiedName, Member, Name, MemberType,
                #env{namespace = Namespace, typed = Typed, type_state = TypeState}) ->
    IsOwn = is_own_type_namespace(QualifiedName, Namespace),
    case [Declaration || Declaration <- Typed, IsOwn,
                         declaration_key(Declaration) =:= {lists:last(QualifiedName), Member}] of
        [Declaration | _] ->
            {head_span(Declaration), Name ++ " : " ++ ern_types:format(MemberType, TypeState)};
        [] -> undefined
    end.

%% A declaration's head, through its result annotation where it has one.
head_span(#fn_declaration{span = Span, result_type = ResultAnnotation})
  when ResultAnnotation =/= undefined ->
    {Line, Column, _} = ern_diagnostic:span(Span),
    {_, _, End} = ern_diagnostic:span(ern_ast:span(ResultAnnotation)),
    {Line, Column, End};
head_span(Declaration) ->
    ern_ast:span(Declaration).

%% Report §11.5, §4.2: a member of another module's type that the module
%% declares without `export`, an operator, a compare or a negate, which the
%% module's compiled form carries as it carries a private function
%% (§11.1), is refused in another module and at the prompt as private,
%% with the help that exports it; a type without the member passes, to be
%% refused as having none.
private_member(Span, QualifiedName, Member, #env{private_values = PrivateValues} = Env) ->
    MemberQualifiedName = ern_canonical:member_qualified(QualifiedName, Member),
    case PrivateValues of
        #{MemberQualifiedName := {Kind, Module}} when Kind =:= function; Kind =:= derived ->
            %% report §11.5: a foreign member is exported as a foreign
            %% declaration, and a derived `compare` with its type
            Help = case {Kind, identity(MemberQualifiedName, Env)} of
                       {derived, _} -> export_help("type", QualifiedName, Module);
                       {function, foreign} -> export_help("foreign fn", MemberQualifiedName,
                                                          Module);
                       {function, _} -> export_help("fn", MemberQualifiedName, Module)
                   end,
            fail(Span, 'private-name',
                 ern_namespace:text(MemberQualifiedName) ++ " is a member "
                 ++ ern_namespace:text(Module) ++ " keeps private", [], Help);
        _ ->
            ok
    end.

%% Report §11.5: an operator on a type without its member is refused naming
%% the operator, and a prefix `-`, which is `negate` (§5.1), as negation.
-spec not_defined(ern_diagnostic:span(), atom(), term(), env()) -> no_return().
not_defined(Span, negate, Type, #env{type_state = TypeState} = Env) ->
    fail(Span, 'undefined-operator',
         "negation is not defined on " ++ ern_types:format(Type, TypeState), [],
         negate_help(ern_types:resolve(Type, TypeState), Env));
not_defined(Span, Operator, Type, #env{type_state = TypeState}) ->
    %% report §4.8: strings are joined by `<>`
    Help = case {Operator, ern_types:resolve(Type, TypeState)} of
               {'+', ?STRING} -> "`<>` joins two strings";
               _ -> undefined
           end,
    fail(Span, 'undefined-operator',
         "`" ++ atom_to_list(Operator) ++ "` is not defined on "
         ++ ern_types:format(Type, TypeState), [], Help).

%% Report §11.5, §5.1: the help of a negation on a type without `negate`
%% declares the member where the module or the session declares the type;
%% another module's type, the prelude's among them, cannot gain it here.
negate_help({tcon, QualifiedName, _}, Env) ->
    Type = lists:last(QualifiedName),
    case own_type_name(Type, Env) of
        {ok, QualifiedName} -> "`fn " ++ local_name(Type, negate) ++ "` declares it";
        _ -> undefined
    end;
negate_help(_, _) ->
    undefined.

operator_text(negate) -> "-";
operator_text(Operator) -> atom_to_list(Operator).

%% The scheme of Member in the type QualifiedName: in this module, a local
%% value, checked now if its group has not run; in another, through its
%% compiled interface.
member_scheme(QualifiedName, Member,
              #env{namespace = Namespace, local_values = LocalValues} = Env) ->
    MemberQualifiedName =
        case is_own_type_namespace(QualifiedName, Namespace) of
            true -> maps:get({lists:last(QualifiedName), Member}, LocalValues, undefined);
            false -> session_member(QualifiedName, Member, Env)
        end,
    case MemberQualifiedName of
        undefined -> {undefined, Env};
        _ ->
            Env1 = demand(MemberQualifiedName, Env),
            {maps:get(MemberQualifiedName, Env1#env.globals, undefined), Env1}
    end.

%% Annotation variables scope over the definition and must stay distinct
%% and unbound: `fn id(x : a) : a = 1` is an error.
rigid_annotation_variables(Span, Rigid, #env{type_state = TypeState}) ->
    Resolved = [{Name, ern_types:resolve(Variable, TypeState)} || {Name, Variable} <- Rigid],
    lists:foreach(fun({_Name, {tvar, _}}) ->
                          ok;
                     ({Name, Type}) ->
                          fail(Span, 'rigid-type-variable',
                               "type variable " ++ atom_to_list(Name)
                               ++ " in the annotation is used as "
                               ++ ern_types:format(Type, TypeState))
                  end, Resolved),
    case [{First, Second} || {First, {tvar, FirstId}} <- Resolved,
                             {Second, {tvar, SecondId}} <- Resolved, First < Second,
                             FirstId =:= SecondId] of
        [] -> ok;
        [{First, Second} | _] ->
            fail(Span, 'rigid-type-variable',
                 "type variables " ++ atom_to_list(First) ++ " and " ++ atom_to_list(Second)
                 ++ " in the annotation are used as one type")
    end.

%% Report §11.5: a callee's type for the label at its call: a name's as its
%% declaration writes it, under the declaration's own variable names, as
%% `:type` prints it, with those names by the ids of the variables of the
%% callee's instance that stand for them, under which a mismatch at the
%% call prints; any other callee's as inferred, with the requirement it
%% carries, its variables printed as the mismatch prints them.
callee_signature(#e_var{namespace = Namespace, name = Name}, TypedCallee, CalleeType, Env)
  when Name =/= undefined ->
    case declared_scheme(Namespace, Name, Env) of
        {ok, Scheme} ->
            {ern_types:format_scheme(Scheme, Env#env.type_state),
             ern_types:instance_names(Scheme, CalleeType, Env#env.type_state)};
        error ->
            {ern_types:format_with_requirement(CalleeType, requirement_of(TypedCallee),
                                               Env#env.type_state), #{}}
    end;
callee_signature(_, TypedCallee, CalleeType, Env) ->
    {ern_types:format_with_requirement(CalleeType, requirement_of(TypedCallee),
                                       Env#env.type_state), #{}}.

%% Report §11.2: the type of a name as its declaration writes it, for the
%% shell's input that is one name; the scheme keeps the declaration's
%% variable names, which an instance does not.
-spec declared_scheme([atom()], atom(), env()) -> {ok, #scheme{}} | error.
declared_scheme(Namespace, Name, Env) ->
    case declared_value(Namespace, Name, Env) of
        {ok, Scheme, _} -> {ok, Scheme};
        error -> error
    end.

%% Report §11.2, §3.11: the declaration a name refers to, for the shell's
%% input that is one name, which `:type` says of a primitive.
-spec declared_referent([atom()], atom(), env()) -> {ok, term()} | error.
declared_referent(Namespace, Name, Env) ->
    case declared_value(Namespace, Name, Env) of
        {ok, _, Referent} -> {ok, Referent};
        error -> error
    end.

%% The scheme of a name and the declaration it refers to, or error where
%% it names none; the position looked up at is never shown.
declared_value(Namespace, Name, Env) ->
    try lookup_value({1, 1, {1, 1}}, Namespace, Name, Env) of
        {Scheme, Referent, _} -> {ok, Scheme, Referent}
    catch
        throw:{type_error, _} -> error
    end.


%%
%% Expressions: infer(Expr, Env) -> {TypedExpr, Type, Env}
%%

%% Report §3.9: a function that receives nothing stands where one with a
%% mailbox type is expected, so an expression whose type is a function type
%% without one takes a fresh effect variable in its outermost arrow, which
%% the context binds.
open_effect(Type, TypeState) ->
    case ern_types:resolve(Type, TypeState) of
        {tfn, Params, Effect, Result} ->
            case ern_types:resolve(Effect, TypeState) of
                none ->
                    {Fresh, TypeState1} = ern_types:fresh(TypeState),
                    {{tfn, Params, Fresh, Result}, TypeState1};
                _ -> {Type, TypeState}
            end;
        _ -> {Type, TypeState}
    end.

infer(#e_literal{kind = Kind} = Expr, Env) ->
    Type = literal_type(Kind),
    {Expr#e_literal{type = Type}, Type, Env};
infer(#e_interpolation{parts = Parts} = Expr, Env) ->
    %% report §2.5: a String, its holes inferred as the names and the
    %% fields they hold
    {Typed, Env1} = lists:mapfoldl(fun hole/2, Env, Parts),
    {Expr#e_interpolation{parts = Typed, type = ?STRING}, ?STRING, Env1};
infer(#e_var{span = Span, namespace = Namespace, name = Name} = Expr, Env) ->
    %% report §4.5: a member's name is no value
    no_member_written(Expr, value, Env),
    %% report §11.2: a name the session declared resolves to the input that
    %% declared it, which its referent records; its namespace stays as written
    {Scheme, Referent, Env1} =
        try
            lookup_value(Span, Namespace, Name, Env)
        catch
            throw:{type_error, #diagnostic{unknown_namespace = [_ | _]} = Diagnostic}
              when Name =:= length ->
                throw({type_error, length_helped(Diagnostic, Expr, Env)});
            throw:{type_error, #diagnostic{unknown_namespace = [_ | _]} = Diagnostic} ->
                throw({type_error, conversion_helped(Diagnostic, Expr, Env)})
        end,
    own_shortest(Expr, Env1),
    {Closed, Requirement, TypeState1} = used_instance(Scheme, Referent, Env1),
    {Type, TypeState} = open_effect(Closed, TypeState1),
    Who = case Scheme of
              #scheme{quantified = []} -> undefined;
              _ ->
                  {ern_namespace:text(Namespace ++ [Name]),
                   ern_types:format_scheme(Scheme, TypeState)}
          end,
    Pending = instance_pending(Type, Span, TypeState, Who),
    %% report §4.9: a call writes nothing for a requirement; what supplies
    %% it is read at the definition's end, as is what `Io.show` writes by,
    %% and its errors name the callee as a call's other errors do (§4.2)
    Need = case io_shown(Referent, Env1) of
               {ok, Shown} -> {shown, Shown};
               none -> {value, callee_name(Expr), Type}
           end,
    Supplies = [#pending_member{span = Span, type = Instance, member = Member, need = Need,
                                parameters = in_scope_parameters(Env1)}
                || {Instance, Member} <- Requirement]
        ++ shown(Span, Referent, Type, Env1),
    %% report §6.2, §3.11, Appendix E.21: the mailbox type a spawn's or a
    %% run's function is given is read at the definition's end
    Mailboxes = spawned_mailbox(Referent, ern_types:resolve(Type, TypeState)),
    %% report §4.2: what the name resolved to is recorded, so that the
    %% emitter reads the decision rather than making it again
    Typed = Expr#e_var{type = Type, referent = Referent, supplies = Supplies},
    {Typed, Type,
     used(Typed, Scheme, Env1#env{type_state = TypeState, pending = Pending ++ Env1#env.pending,
                                  mailboxes = Mailboxes ++ Env1#env.mailboxes})};
infer(#e_constructor{} = Expr, Env) ->
    constructed(Expr, undefined, Env);
infer(#e_tuple{elements = Elements} = Expr, Env) ->
    %% report §5.2: an element is a place
    {TypedElements, Types, Env1} =
        infer_list(Elements, #place{outcome = "so the tuple is never made"}, Env),
    Type = {ttuple, Types},
    {Expr#e_tuple{elements = TypedElements, type = Type}, Type, Env1};
infer(#e_list{elements = Elements} = Expr, Env) ->
    {ElementType, TypeState} = ern_types:fresh(Env#env.type_state),
    Check = fun({Index, Element}, {Acc, Origin}) ->
                %% report §5.2: an element is a place
                Place = #place{outcome = "so the list is never made",
                               expected = {type, ElementType}, frame = {element, Elements, Index}},
                {TypedElement, _, Acc1} = check_expr(Element, ElementType,
                                                     "list elements must have one type", Origin,
                                                     placed(Element, Place, Acc)),
                {TypedElement, {Acc1, first_origin(Origin, Element, ElementType, Acc1)}}
            end,
    {TypedElements, {Env1, _}} =
        lists:mapfoldl(Check, {Env#env{type_state = TypeState}, undefined},
                       lists:enumerate(Elements)),
    Type = {tcon, ['List'], [ElementType]},
    {Expr#e_list{elements = TypedElements, type = Type}, Type, Env1};
infer(#e_bitstring{span = Span, segments = Segments} = Expr, Env) ->
    %% report §5.11; §5.2: an element is a place
    Check = fun(#bit_segment{value = Value} = Segment, Acc) ->
                Place = #place{outcome = "so the bitstring is never made"},
                bit_segment(Segment, construct, placed(Value, Place, Acc))
            end,
    {TypedSegments, Env1} = lists:mapfoldl(Check, Env, Segments),
    alignment(Span, TypedSegments, "the bitstring"),
    {Expr#e_bitstring{segments = TypedSegments, type = ?BYTES}, ?BYTES, Env1};
infer(#e_block{span = Span, statements = Statements} = Expr, Env) ->
    {TypedStatements, Type, Env1} = infer_block(Statements, Span, undefined, Env),
    {Expr#e_block{statements = TypedStatements, type = Type}, Type, restored_scope(Env, Env1)};
infer(#e_call{pipe = true,
              callee = #e_constructor{span = ConstructorSpan, args = ConstructorArgs}}, _Env)
  when ConstructorArgs =/= none ->
    %% report §5.7, Appendix A: a construction is a value of its type, never
    %% a function, which the pipe applies and does not fill
    fail(ConstructorSpan, 'piped-construction',
         "a construction is a value, not a call, and `|>` does not fill it", [],
         "put the piped value in the construction itself");
infer(#e_call{span = Span, callee = Callee, args = Args} = Expr, #env{place = Place} = Env) ->
    %% report §4.5: a member's name called, refused with the call to write
    no_member_written(Callee, {called, Args}, Env),
    %% report §5.2: a callee is a place, where a call that never returns
    %% is refused; §11.5: it has no lambda's help
    {Inferred, CalleeType, Env0} =
        infer(Callee, placed(Callee, #place{outcome = "so nothing is called",
                                            expected = {function, length(Args)}}, Env)),
    TypedCallee = as_called(Inferred),
    Env1 = called(TypedCallee, Span, Env0),
    Name = callee_name(Callee),
    case ern_types:resolve(CalleeType, Env1#env.type_state) of
        {tfn, ParamTypes, _, _} when length(ParamTypes) =/= length(Args) ->
            fail(Span, 'argument-count', io_lib:format("~s takes ~B argument~s, not ~B",
                                     [Name, length(ParamTypes), plural(length(ParamTypes)),
                                      length(Args)]),
                 [], arity_help(TypedCallee, Name, ParamTypes, Args, Env1));
        {tfn, ParamTypes, Effect, ResultType} ->
            %% report §11.5: the callee's type ends in its requirement, and
            %% a mismatch names its variables as the label does
            {Signature, Named} = callee_signature(Callee, TypedCallee, CalleeType, Env1),
            Origin = {ern_ast:span(Callee), Name ++ " : " ++ Signature},
            Rule = {named, argument_rule(Name, TypedCallee, Env1), Named},
            CalleeSpan = ern_diagnostic:span(ern_ast:span(Callee)),
            Spawned = spawned_call(TypedCallee, Args),
            %% report §5.7, §11.5: a pipe into a constructor is the
            %% construction it writes, `x |> Some` being `Some(x)`, so the
            %% piped value is the constructor's argument, refused, told and
            %% helped as a construction's is (constructed/3)
            {Outcome, ArgRule, ArgOrigin, Construction} =
                case Expr of
                    #e_call{pipe = true,
                            callee = #e_constructor{span = ConstructorSpan,
                                                    namespace = ConstructorNamespace,
                                                    name = ConstructorName}} ->
                        ConstructorInfo = lookup_constructor(ConstructorSpan, ConstructorNamespace,
                                                             ConstructorName, Env1),
                        {{made, Callee},
                         field_rule("the field of " ++ constructor_text(ConstructorInfo, Env1),
                                    ConstructorInfo, positional, Env1),
                         undefined, {positional, ConstructorInfo}};
                    _ ->
                        {"so " ++ Name ++ " is never called", Rule, Origin, none}
                end,
            Declared = callee_declaration(TypedCallee, Env1),
            Check = fun({Index, Arg, ParamType}, Acc) ->
                        %% report §5.2: an argument is a place
                        Frame = case Construction of
                                    none -> {argument, TypedCallee, Args, Index, Spawned};
                                    _ -> Construction
                                end,
                        ArgPlace = #place{outcome = Outcome, expected = {type, ParamType},
                                          frame = Frame},
                        ArgRule1 = unfixed_mailbox_rule(ArgRule, ParamType, ParamTypes, Acc),
                        {TypedArg, _, Acc1} =
                            check_expr(Arg, ParamType, parameter_rule(ArgRule1, Declared, Index),
                                       ArgOrigin, placed(Arg, ArgPlace, Acc)),
                        {TypedArg, placed_argument(CalleeSpan, Arg, Index, Acc1)}
                    end,
            {TypedArgs, Env2} = lists:mapfoldl(Check, Env1,
                                               lists:zip3(lists:seq(1, length(Args)), Args,
                                                          ParamTypes)),
            %% report §5.2, §11.5: a call that never returns, in a place,
            %% is refused before its effect error and E.28's
            never_returns(Place, Expr, {TypedCallee, Effect, ResultType, Origin}, Env2),
            %% report §11.5: the call's effect error has the lambda's help
            %% where the place gives it one
            Env3 = use_effect(Span, Name, Effect,
                              answered_lambda_help(Place, Expr, Effect, ResultType, Env2),
                              running_mailbox(TypedCallee, TypedArgs, ResultType, Env2)),
            {Opened, TypeState1} = open_effect(ResultType, Env3#env.type_state),
            {Expr#e_call{callee = TypedCallee, args = TypedArgs, type = Opened}, Opened,
             Env3#env{type_state = TypeState1, place = Place}};
        {tvar, _} ->
            %% report §5.2: an argument is a place
            {TypedArgs, ArgTypes, Env2} =
                infer_list(Args, #place{outcome = "so " ++ Name ++ " is never called"}, Env1),
            {ResultType, TypeState} = ern_types:fresh(Env2#env.type_state),
            {Effect, TypeState1} = ern_types:fresh(TypeState),
            Env3 = unify_at(Span, CalleeType, {tfn, ArgTypes, Effect, ResultType},
                            Env2#env{type_state = TypeState1},
                            "the call of " ++ Name),
            Env4 = use_effect(Span, Name, Effect, undefined, Env3),
            {Expr#e_call{callee = TypedCallee, args = TypedArgs, type = ResultType}, ResultType,
             Env4#env{place = Place}};
        _ when Args =:= [], is_record(Callee, e_constructor) ->
            %% Appendix A: empty parentheses after a constructor are a call
            %% of its value, and one without fields is no function (report
            %% §5.6)
            fail(Span, 'empty-parentheses', "empty parentheses after " ++ Name, [],
                 "a constructor without fields is written without parentheses, `" ++ Name ++ "`");
        Other ->
            %% report §11.5, §6.6: a `Reply` called with one argument
            %% answers as another language's reply function does; §5.2,
            %% §5.4: a call given an argument whose callee is a call that
            %% answers Unit is a statement whose `;` was left out before a
            %% parenthesized expression
            Help = case {Other, Args} of
                       {{tcon, ['Reply'], [_]}, [Arg]} ->
                           "write `answer(" ++ ern_ast:help_text(Callee) ++ ", "
                           ++ ern_ast:help_text(Arg) ++ ")`";
                       {?UNIT, [_ | _]} when is_record(Callee, e_call) ->
                           separated_help();
                       _ ->
                           undefined
                   end,
            fail(Span, 'not-a-function',
                 Name ++ " is not a function; it has type "
                 ++ ern_types:format(Other, Env1#env.type_state), [], Help)
    end;
infer(#e_not{expr = Operand} = Expr, Env) ->
    %% report §4.8: `!` is Bool's, as `&&` and `||` are, its operand's
    %% mismatch at the operand (§11.5); §5.2: the operand is a place
    {TypedOperand, OperandType, Env1} = infer(Operand, operand_placed(Operand, '!', Env)),
    Env2 = unify_at(ern_ast:span(Operand), ?BOOL, OperandType, Env1, "the operand of `!`"),
    {Expr#e_not{expr = TypedOperand, type = ?BOOL}, ?BOOL, Env2};
infer(#e_selection{span = Span, expr = Operand, field = Field, field_span = FieldSpan} = Expr,
      Env) ->
    %% report §4.5: `a.compare` names a member, which no body writes
    no_member_written(Expr, value, Env),
    {TypedOperand, OperandType, Env1} = selection_operand(Operand, Field, Env),
    %% report §11.5: a selection's error stands at the selector
    ErrorSpan = case FieldSpan of
                    undefined -> Span;
                    _ -> FieldSpan
                end,
    {Closed, Env2} = select_result(ErrorSpan, Field, TypedOperand, OperandType, Env1),
    {Type, TypeState} = open_effect(Closed, Env2#env.type_state),
    {Expr#e_selection{expr = TypedOperand, type = Type}, Type, Env2#env{type_state = TypeState}};
infer(#e_negation{span = Span, expr = Operand} = Expr, Env) ->
    {TypedOperand, OperandType, Env1} = infer(Operand, operand_placed(Operand, '-', Env)),
    {Closed, Env2} = operator_result(Span, negate, [TypedOperand], OperandType, Env1),
    {Type, TypeState} = open_effect(Closed, Env2#env.type_state),
    Member = operator_member(Span, negate, OperandType, Env2),
    {Expr#e_negation{expr = TypedOperand, member = Member, type = Type}, Type,
     Env2#env{type_state = TypeState}};
infer(#e_binop{span = Span, operator = Operator, left = Left, right = Right} = Expr, Env) ->
    %% report §5.2: an operand is a place, but the right one of `&&` and
    %% `||`, which may go unevaluated
    {TypedLeft, LeftType, Env1} = infer(Left, operand_placed(Left, Operator, Env)),
    RightPlaced = case Operator of
                      '&&' -> Env1#env{place = none};
                      '||' -> Env1#env{place = none};
                      _ -> operand_placed(Right, Operator, Env1)
                  end,
    {TypedRight, RightType, Env2} = infer(Right, RightPlaced),
    {Closed, Env3} = binop_type(Span, Operator, TypedLeft, LeftType, TypedRight, RightType,
                                Env2),
    {Type, TypeState} = open_effect(Closed, Env3#env.type_state),
    Member = operator_member(Span, Operator, LeftType, Env3),
    {Expr#e_binop{left = TypedLeft, right = TypedRight, member = Member, type = Type}, Type,
     Env3#env{type_state = TypeState}};
infer(#e_lambda{} = Expr, Env) ->
    {Typed, Type, _Use, Env1} = lambda(Expr, Env),
    {Typed, Type, Env1};
infer(Expr, Env) when is_record(Expr, e_if); is_record(Expr, e_match); is_record(Expr, e_receive) ->
    {Type, TypeState} = ern_types:fresh(Env#env.type_state),
    check_expr(Expr, Type, undefined, undefined, Env#env{type_state = TypeState}).

%% Report §11.5: an expression inferred, with the use its mismatch labels
%% where it is a lambda (lambda/2), and undefined where it is not.
inferred(#e_lambda{} = Expr, Env) ->
    lambda(Expr, Env);
inferred(Expr, Env) ->
    {Typed, Type, Env1} = infer(Expr, Env),
    {Typed, Type, undefined, Env1}.

%% Report §4.5, §3.9: a lambda, as its typed form, its type, the use in its
%% body that its mismatch labels or undefined (report §11.5,
%% use_recorded/3), and the environment after it.
lambda(#e_lambda{span = LambdaSpan, params = Params, result_type = ResultAnnotation,
                 effect = Effect, body = Body} = Expr, Env) ->
    %% report §4.5, §3.9: the lambda is inferred at a level of its own, so
    %% that its end tells a variable of its own from one a name around it
    %% holds
    Entered = Env#env{type_state = ern_types:enter(Env#env.type_state)},
    {TypedParams, ParamTypes, Env1, AnnotationVariables} =
        bind_params(Params, Entered, Env#env.annotation_variables),
    {ResultType, EffectType, AnnotationVariables1, TypeState} =
        result_types(ResultAnnotation, Effect, AnnotationVariables, Env1),
    Type = {tfn, ParamTypes, EffectType, ResultType},
    %% report §3.9: the definition's annotation variables are in scope and
    %% rigid; a name new here means every type, as it does in a `fn`, and
    %% is rigid where the lambda is generalized; one that is not generalized
    %% may name none
    New = [{Name, Variable} || Name := Variable <- AnnotationVariables1,
                               not is_map_key(Name, Env#env.annotation_variables)],
    case {New, Env#env.generalizing} of
        {[_ | _], false} ->
            fail(LambdaSpan, 'ungeneralized-type-variable',
                 "type variable " ++ atom_to_list(lists:min([Name || {Name, _} <- New]))
                 ++ " in the lambda's annotation means every type, and the lambda is not"
                 " generalized", [],
                 "write the type, or leave the annotation out");
        _ ->
            ok
    end,
    Function = case Env#env.binder of
                   {LambdaSpan, Bound} -> atom_to_list(Bound);
                   _ -> "the lambda"
               end,
    %% report §4.9: a parameter the help of a variable no requirement can
    %% name may name, the nearest lambda's first
    Parameters = [{Param, ParamType,
                   [{Name, maps:get(Name, Env1#env.locals)} || Name <- binder_names(Pattern)]}
                  || {#param{pattern = Pattern} = Param, ParamType}
                         <- lists:zip(Params, ParamTypes)],
    Env2 = with_rigid(New ++ Env1#env.rigid,
                      Env1#env{type_state = ern_types:value_positions_marked(Type, TypeState),
                               effect = EffectType, standing = [],
                               declared_none = declares_none(ResultAnnotation, Effect),
                               receiving_use = undefined,
                               annotation_variables = AnnotationVariables1,
                               generalizing = false,
                               %% report §11.5: the label names the annotation that
                               %% fixed the mailbox, and an unannotated lambda's is
                               %% its own, not the enclosing definition's
                               effect_origin = effect_origin("the lambda", ResultAnnotation,
                                                             Effect, ResultType, EffectType,
                                                             TypeState),
                               function = Function,
                               lambda_parameters = Parameters ++ Env1#env.lambda_parameters}),
    Rule = result_rule(ResultAnnotation, {annotated, "the lambda body does not have the declared"
                                                     " type", {result, Expr}}),
    ResultOrigin = result_origin(ResultAnnotation, ResultType, Env2),
    {TypedBody, _BodyType, Env3} = check_expr(Body, ResultType, Rule, ResultOrigin, Env2),
    rigid_annotation_variables(LambdaSpan, New, Env3),
    %% report §4.5, §3.9: as the lambda ends, a call under its `: T` is
    %% read as a `fn`'s is, and a call that left its own effect variable
    %% free has it receive nothing
    read_standing(Type, Env3),
    %% report §4.5, §3.9: a `receiving m` that §3.9 makes none at the
    %% lambda's end is refused as a `fn`'s is at its own
    needless("the lambda", Effect, Type, held_variables(Type, Env3), Env3#env.type_state),
    Own = own_type(Type, Env3),
    %% the body was checked as the annotation says; a lambda written
    %% without `receiving` stands where one with a mailbox type is
    %% expected, as any expression of such a function type does (report
    %% §3.9)
    {Opened, TypeState1} = open_effect(Own, ern_types:leave(Env3#env.type_state)),
    Env4 = Env3#env{type_state = TypeState1, effect = Env#env.effect, standing = Env#env.standing,
                    declared_none = Env#env.declared_none, receiving_use = Env#env.receiving_use,
                    annotation_variables = Env#env.annotation_variables,
                    effect_origin = Env#env.effect_origin, parameters = Env#env.parameters,
                    lambda_parameters = Env#env.lambda_parameters, function = Env#env.function,
                    generalizing = false},
    %% report §3.9, §4.9: the variables a generalized lambda's annotations
    %% name are rigid until its definition ends, where its requirements are
    %% supplied (let_binding/2, post_checks/3); a lambda not generalized
    %% names none of its own
    {Expr#e_lambda{params = TypedParams, body = TypedBody, type = Own}, Opened,
     Env3#env.receiving_use, with_rigid(New ++ Env#env.rigid, restored_scope(Env, Env4))}.

%% Report §4.5, §3.9: the type a lambda has as it ends. One whose effect
%% variable a call of `self` or `monitor` left free, the lambda's own,
%% neither process-only, in a value position of its type, nor held by a
%% check waiting for the definition's end (held_variables/2), receives
%% nothing, as a `fn` written `: T` over its body does, and the body keeps
%% the variable; any other has the type it was inferred at.
own_type({tfn, Params, Effect, Result} = Type, #env{type_state = TypeState} = Env) ->
    case ern_types:resolve(Effect, TypeState) of
        {tvar, Id} = Variable ->
            case ern_types:is_marked_in_value_position(Id, TypeState)
                 andalso is_free_standing(Variable, held_variables(Type, Env), TypeState) of
                true -> {tfn, Params, none, Result};
                false -> Type
            end;
        _ ->
            Type
    end.

%% Report §3.9, §11.5: an instance of the scheme a name resolved to, at its
%% use; where it is a definition of the module whose check failed, the
%% variables its signature leaves open are unknown, so that the use draws
%% no error of its own from them, the definition's own error being the
%% cause (ern_types:is_unknown/2).
used_instance(Scheme, #own_declaration{member_of = MemberOf, name = Name},
              #env{type_state = TypeState, failed = Failed} = Env) ->
    case lists:member(value_qualified_name(Env, MemberOf, Name), Failed) of
        true -> ern_types:unknown_instance(Scheme, TypeState);
        false -> ern_types:instance(Scheme, TypeState)
    end;
used_instance(Scheme, _Referent, #env{type_state = TypeState}) ->
    ern_types:instance(Scheme, TypeState).

%% Report §3.5, §11.5: an instance of a constructor's scheme at its use. The
%% scheme names its type's parameters, and a variable it quantifies besides
%% stands for a field left open (declare_constructor/6), marked unknown here
%% as a failed definition's are, so that the use draws no error of its own
%% from that field.
constructor_instance(#constructor_info{scheme = Scheme}, TypeState) ->
    {Instance, _, TypeState1} = ern_types:unknown_instance(Scheme, TypeState),
    {Instance, TypeState1}.

%% Report §3.11, Appendix E.28: `Code.running(f)` answers the addresses of
%% processes whose mailbox type is f's, the effect of f where the call
%% names it, and `Never` where f's declaration receives nothing or is
%% process-only (is_running_never/2); what f may be is read once the
%% definition is inferred (ern_bound).
running_mailbox(#e_var{referent = #remote_declaration{namespace = ['Code'],
                                                            member_of = undefined,
                                                            name = running}},
                [Function], ResultType, #env{type_state = TypeState} = Env) ->
    case {Function, ern_types:resolve(node_type(Function), TypeState),
          ern_types:resolve(ResultType, TypeState)} of
        {#e_var{referent = Referent}, {tfn, _, Effect, _}, {tcon, ['List'], [Address]}} ->
            %% the call's mailbox type is a fresh variable of its scheme's
            {tcon, ['Address'], [Mailbox]} = ern_types:resolve(Address, TypeState),
            case is_running_never(Referent, Env) of
                true -> bound(Mailbox, ?NEVER, Env);
                false -> bound(Mailbox, Effect, Env)
            end;
        _ ->
            Env
    end;
running_mailbox(_, _, _, Env) ->
    Env.

%% Report §3.11, Appendix E.28: whether `Code.running` lists the processes
%% that run the top-level declaration a name resolved to at `Never`: those
%% of one that receives nothing or is process-only, which runs in a process
%% whose mailbox type it does not know (§6.2), so that nothing is sent to
%% one. It reads the declaration and not the use, a function that receives
%% nothing standing at a use for one that receives (§3.9), as the checker
%% holds it now (declaration_type/2).
-spec is_running_never(term(), env()) -> boolean().
is_running_never(Referent, #env{type_state = TypeState} = Env) ->
    case declaration_scheme(Referent, Env) of
        #scheme{quantified = Quantified} = Scheme ->
            case declaration_type(Scheme, TypeState) of
                {tfn, _, none, _} ->
                    true;
                {tfn, _, {tvar, Id}, _} ->
                    Restrictions = case lists:keyfind(Id, 1, Quantified) of
                                       {Id, Quantifying} -> Quantifying;
                                       false -> ern_types:restrictions(Id, TypeState)
                                   end,
                    lists:member(process_only, Restrictions);
                _ ->
                    false
            end;
        undefined ->
            false
    end.

%% Report §3.11, Appendix E.28: a declaration's type as the checker holds
%% it now: a scheme that quantifies variables is its own, numbered in the
%% state that generalized it, which may be another module's, so the type
%% state here does not reach them (ern_types:format_scheme/2); one that
%% quantifies none, a definition's of the group under inference among them,
%% its placeholder, has the variables of the type state here.
-spec declaration_type(#scheme{}, ern_types:type_state()) -> ern_types:type().
declaration_type(#scheme{quantified = [], type = Type}, TypeState) ->
    ern_types:substitute(Type, TypeState);
declaration_type(#scheme{type = Type}, _TypeState) ->
    Type.

%% Report §11.5: after a sequence's first element, its type is the origin
%% of the rest's expected type.
first_origin(undefined, Element, ElementType, Env) ->
    {ern_ast:span(Element),
     "the first element has type " ++ ern_types:format(ElementType, Env#env.type_state)};
first_origin(Origin, _, _, _) ->
    Origin.

%% Report §11.5: an expression checked against an expected type. The
%% expectation is pushed into branches, clauses, and a block's last
%% statement, so a mismatch is reported at the leaf; Rule is the rule its
%% message opens with, and Origin the span that fixed the expectation, or
%% undefined when it is the first branch, which then becomes the origin for
%% the rest.
check_expr(#e_if{condition = Condition, then_branch = Then, else_branch = Else} = Expr,
           Expected, Rule, Origin, Env) ->
    {TypedCondition, _, Env1} =
        check_expr(Condition, ?BOOL, "the condition of `if`", undefined, Env),
    {TypedThen, _, Env2} = check_expr(Then, Expected, Rule, Origin, Env1),
    {Rule1, Origin1} = sibling(Rule, Origin, "the branches of `if` must have one type",
                               Then, "the then branch", Expected, Env2),
    {TypedElse, _, Env3} = check_expr(Else, Expected, Rule1, Origin1, Env2),
    {Expr#e_if{condition = TypedCondition, then_branch = TypedThen, else_branch = TypedElse,
               type = Expected},
     Expected, Env3};
check_expr(#e_match{scrutinee = Scrutinee, clauses = Clauses} = Expr, Expected, Rule,
           Origin, Env) ->
    {TypedScrutinee, ScrutineeType, Env1} = infer(Scrutinee, Env),
    ScrutineeOrigin = {ern_ast:span(Scrutinee), "the value matched has type "
                       ++ ern_types:format(ScrutineeType, Env1#env.type_state)},
    {TypedClauses, Env2} = check_clauses(match, Clauses, ScrutineeType, ScrutineeOrigin,
                                         Expected, Rule, Origin,
                                         "the clauses must have one type", Env1),
    {Expr#e_match{scrutinee = TypedScrutinee, clauses = TypedClauses, type = Expected}, Expected,
     Env2};
check_expr(#e_receive{span = Span, clauses = Clauses, 'after' = After} = Expr, Expected, Rule,
           Origin, Env) ->
    {MailboxType, Env1} = clause_mailbox(Span, Clauses, Env),
    {TypedClauses, Env2} = check_clauses('receive', Clauses, MailboxType, undefined, Expected,
                                         Rule, Origin, "the clauses must have one type", Env1),
    {TypedAfter, Env3} =
        case After of
            undefined -> {undefined, Env2};
            #after_clause{timeout = Timeout, body = Body} = AfterClause ->
                {TypedTimeout, _, AfterEnv1} =
                    check_expr(Timeout, ?INT, "the `after` time is in milliseconds", undefined,
                               Env2),
                {Rule1, Origin1} =
                    case {Clauses, Origin} of
                        {[#clause{body = First} | _], undefined} ->
                            sibling(Rule, Origin, "the `after` body must have the clauses' type",
                                    First, "the first clause", Expected, AfterEnv1);
                        _ -> {Rule, Origin}
                    end,
                {TypedBody, _, AfterEnv2} =
                    check_expr(Body, Expected, Rule1, Origin1, AfterEnv1),
                {AfterClause#after_clause{timeout = TypedTimeout, body = TypedBody}, AfterEnv2}
        end,
    {Expr#e_receive{clauses = TypedClauses, 'after' = TypedAfter, type = Expected}, Expected, Env3};
check_expr(#e_block{span = Span, statements = Statements} = Expr, Expected, Rule, Origin, Env) ->
    {TypedStatements, Type, Env1} = infer_block(Statements, Span, {Expected, Rule, Origin}, Env),
    {Expr#e_block{statements = TypedStatements, type = Type}, Type, restored_scope(Env, Env1)};
check_expr(Expr, Expected, undefined, _Origin, Env) ->
    %% the first branch where nothing fixed the type: the expectation is a
    %% fresh variable, which the branch fixes
    constructor_as_function(Expr, Expected, Env),
    {Typed, Type, Env1} = infer(Expr, Env),
    {Typed, Type, bound(Expected, Type, Env1)};
check_expr(#e_constructor{} = Expr, Expected, Rule, Origin, Env) ->
    constructor_as_function(Expr, Expected, Env),
    {Typed, Type, Env1} = constructed(Expr, Expected, Env),
    {Typed, Type,
     unify_at(ern_ast:span(Expr), Expected, Type, expecting(Type, Origin, Env1),
              leaf_rule(Rule, Expr, Expected, Type, Env1), Origin)};
check_expr(#e_lambda{result_type = ResultAnnotation} = Expr, Expected, Rule, Origin, Env) ->
    {Typed, Type, Use, Env1} = lambda(Expr, Env),
    Rule1 = case ResultAnnotation of
                undefined -> discard_helped(Rule, Expected, Type, Env1);
                _ -> Rule
            end,
    Env2 = unify_at(ern_ast:span(Expr), Expected, Type, expecting(Type, Origin, Env1), Rule1,
                    receiving_origin(Origin, Use, {Expected, Typed}, Env1#env.type_state)),
    New = length(Env1#env.receives) - length(Env#env.receives),
    never_given(lists:sublist(Env1#env.receives, New), Origin, Env2),
    {Typed, Type, Env2};
check_expr(Expr, Expected, Rule, Origin, Env) ->
    constructor_as_function(Expr, Expected, Env),
    reply_lacking_call(Expr, Expected, Env),
    {Typed, Type, Env1} = infer(Expr, Env),
    {Typed, Type,
     unify_at(ern_ast:span(Expr), Expected, Type, expecting(Type, Origin, Env1),
              leaf_rule(Rule, Typed, Expected, Type, Env1), Origin)}.

%% Report §11.5: Rule with the help of a mismatch at the expression Expr,
%% of type Actual where Expected is expected, that only the expression
%% gives (leaf_help/4); a help of Rule's own stands.
leaf_rule({named, Rule, Named}, Expr, Expected, Actual, Env) ->
    {named, leaf_rule(Rule, Expr, Expected, Actual, Env), Named};
leaf_rule({annotated, Rule, Annotated}, Expr, Expected, Actual, Env) ->
    {annotated, leaf_rule(Rule, Expr, Expected, Actual, Env), Annotated};
leaf_rule(Text, Expr, Expected, Actual, Env) when is_list(Text) ->
    case leaf_help(Expr, Expected, Actual, Env) of
        undefined -> Text;
        Help -> {help, Text, Help}
    end;
leaf_rule(Rule, _Expr, _Expected, _Actual, _Env) ->
    Rule.

%% Report §11.5, §6.2: a call in one of §5.2's places, where a function of
%% no parameter is expected and the call answers no function, has the help
%% that writes the lambda where it fits (lambda_mismatch_help/3); and a
%% String expected of an expression of another type whose own module's
%% `toString` makes it one, the help that writes that call
%% (to_string_help/4); and a Process expected of an Address, the help that
%% writes `Process.fromAddress` on it (Appendix E.21). Expr is typed.
leaf_help(Expr, Expected, Actual, #env{type_state = TypeState} = Env) ->
    case {ern_types:resolve(Expected, TypeState), ern_types:resolve(Actual, TypeState)} of
        {{tfn, [], _, _}, _} ->
            lambda_mismatch_help(Expr, Actual, Env);
        {?STRING, {tcon, _, _}} ->
            to_string_help(Expr, Expected, Actual, Env);
        {{tcon, ['Process'], []}, {tcon, ['Address'], [_]}} ->
            called_on(ern_namespace:text(code_name("name", ['Process'], fromAddress, Env)),
                      Expr);
        _ ->
            undefined
    end.

%% Report §11.5: the help that writes the call of the function Call on the
%% expression Expr where it is a name and on `...` otherwise.
called_on(Call, Expr) ->
    Argument = case Expr of
                   #e_var{} -> ern_ast:help_text(Expr);
                   _ -> "..."
               end,
    "write `" ++ Call ++ "(" ++ Argument ++ ")`".

%% Report §11.5: where a String is expected of an expression of the type
%% Actual, and its type's `toString` makes it one (to_string_call/2), the
%% help that writes the call on the expression where it is a name and on
%% `...` otherwise.
to_string_help(Expr, Expected, Actual, #env{type_state = TypeState} = Env) ->
    case {ern_types:resolve(Expected, TypeState), ern_types:resolve(Actual, TypeState)} of
        {?STRING, Found} when Found =/= ?STRING ->
            case to_string_call(Found, Env) of
                undefined -> undefined;
                Call -> called_on(Call, Expr)
            end;
        _ ->
            undefined
    end.

%% Report §11.5: `T.toString`, T the resolved type Found's own module,
%% `Int` for Int and `Uri` for `Uri.Reference`, where it takes Found and
%% answers a String, written in its shortest form where the error stands;
%% undefined where there is none. The module's own `toString`, declared
%% after the use, is checked for it as a member is (member_scheme/3), and
%% what that check finds is left to its own place, where it is checked
%% again.
to_string_call({tcon, QualifiedName, _} = Found, Env) ->
    Module = case QualifiedName of
                 [_] -> QualifiedName;
                 _ -> lists:droplast(QualifiedName)
             end,
    #env{type_state = TypeState, globals = Globals} = demand(Module ++ [toString], Env),
    Scheme = maps:get(Module ++ [toString], Globals, undefined),
    case Scheme =/= undefined andalso is_to_string(Scheme, Found, TypeState) of
        true -> ern_namespace:text(code_name("name", Module, toString, Env));
        false -> undefined
    end;
to_string_call(_Found, _Env) ->
    undefined.

%% Whether a function of the scheme takes the type Found alone and answers
%% a String.
is_to_string(Scheme, Found, TypeState) ->
    case ern_types:instantiate(Scheme, TypeState) of
        {{tfn, [Param], _, Result}, TypeState1} ->
            case ern_types:unify(Param, Found, TypeState1) of
                {ok, TypeState2} -> element(1, ern_types:unify(Result, ?STRING, TypeState2))
                                        =:= ok;
                {error, _} -> false
            end;
        _ ->
            false
    end.

%% Report §11.5, §5.4: a lambda that writes no result type, of type Actual,
%% where a function whose result is Unit is expected, the two differing at
%% the result alone, a result that is its parameter's type variable among
%% them, has the help that writes the block that discards the lambda's
%% value, where the types with the result made Unit bind no annotation's
%% variable; a help of Rule's own stands. A lambda that writes its result
%% type keeps Rule (check_expr/5), since its annotation refuses the block.
discard_helped(Rule, Expected, Actual, #env{type_state = TypeState, rigid = Rigid}) ->
    case {ern_types:resolve(Expected, TypeState), ern_types:resolve(Actual, TypeState)} of
        {{tfn, _, _, Result} = Function, {tfn, Params, Effect, Found}} ->
            IsResultAlone = ern_types:resolve(Result, TypeState) =:= ?UNIT
                andalso ern_types:resolve(Found, TypeState) =/= ?UNIT
                andalso case ern_types:unify(Function, {tfn, Params, Effect, Result},
                                             TypeState) of
                            {ok, TypeState1} -> rigid_kept(Rigid, TypeState1);
                            {error, _} -> false
                        end,
            case IsResultAlone of
                true -> discarding(Rule);
                false -> Rule
            end;
        _ ->
            Rule
    end.

discarding({named, Rule, Named}) -> {named, discarding(Rule), Named};
discarding({annotated, Rule, Annotated}) -> {annotated, discarding(Rule), Annotated};
discarding(Text) when is_list(Text) ->
    {help, Text, "`{ let _ = ...; Unit }` discards the value on purpose"};
discarding(Rule) -> Rule.

%%
%% A call that never returns, given in a place (report §5.2, §11.5)
%%

%% Report §5.2: Env with Place the place of Expr, its span the call's,
%% where Expr is a call, and with no place where it is anything else, since
%% §5.2 refuses a call alone; the call's check reads it (never_returns/4).
placed(#e_call{span = Span}, Place, Env) ->
    Env#env{place = Place#place{span = ern_diagnostic:span(Span)}};
placed(_Expr, _Place, Env) ->
    Env#env{place = none}.

%% Report §5.2: an operand of Operator, as written, is a place.
operand_placed(Operand, Operator, Env) ->
    placed(Operand, #place{outcome = "so " ++ atom_to_list(Operator) ++ " is never applied"},
           Env).

%% Report §5.2: a construction's argument, a field's value and the base of
%% `..` are places, where a call refused makes nothing.
made_place(Expr) ->
    #place{outcome = {made, Expr}}.

outcome_text(#place{outcome = {made, Expr}}, Env) ->
    "so " ++ constructed_text(Expr, Env) ++ " is never made";
outcome_text(#place{outcome = Outcome}, _Env) ->
    Outcome.

%% Report §5.2, §11.5: a call of a name that never returns, in a place, is
%% refused at the call, the name labeled with its type, Origin; a call
%% whose own arguments or their number are in error has that error, which
%% its check met first. Its message writes the call (call_text/1) and what
%% is never done, and its help what the place expects (refusal_help/5).
never_returns(#place{span = Placed} = Place, #e_call{span = Span, callee = Callee} = Call,
              {TypedCallee, Effect, ResultType, Origin}, Env) ->
    case ern_diagnostic:span(Span) =:= Placed
         andalso never_returning(TypedCallee, ResultType, Env) of
        false ->
            ok;
        Kind ->
            fail(Span, 'never-returns',
                 "`" ++ call_text(Call) ++ "` never returns, " ++ outcome_text(Place, Env),
                 labels(Origin),
                 refusal_help(Kind, Place, Call, {Callee, {tfn, [], Effect, ResultType}}, Env))
    end;
never_returns(none, _Call, _Typed, _Env) ->
    ok.

%% Report §5.2, §3.9: how a call of Callee, whose result at the call is
%% ResultType, is known never to return: where Callee is a name that a
%% `fn`, a local one among them, a `foreign fn`, a top-level `let` or a
%% block's `let` of a lambda binds, written outside the group inferred with
%% it, `variable` where its result is a type variable it is generalized
%% over that stands nowhere else in its type, its mailbox type counted and
%% its requirement no part of it (§4.9), as the prelude's `fault`'s is, and
%% `never` where its result is a type with no constructor, Never among them
%% (is_no_constructor/2); false for any other callee. A
%% parameter, a pattern's binding and a block's `let` of no lambda bind
%% none of them, and a name whose check failed is none where its signature
%% leaves the result open (§11.5).
never_returning(#e_var{} = Callee, ResultType, #env{type_state = TypeState} = Env) ->
    case bound_scheme(Callee, Env) of
        undefined ->
            false;
        #scheme{quantified = Quantified} = Scheme ->
            case declaration_type(Scheme, TypeState) of
                {tfn, _, _, {tvar, Id}} = Type ->
                    lists:keymember(Id, 1, Quantified)
                        andalso is_lone_result(Type)
                        andalso not ern_types:is_unknown(ResultType, TypeState)
                        andalso variable;
                {tfn, _, _, Result} ->
                    is_no_constructor(Result, Env) andalso never;
                _ ->
                    false
            end
    end;
never_returning(_Callee, _ResultType, _Env) ->
    false.

%% Report §5.2, Appendix E.28: whether the result of the function type
%% Type, a declaration's (declaration_type/2), is a type variable that
%% stands nowhere else in it, its mailbox type counted, its variables read
%% in a state of none, since no substitution applies to a scheme's own.
-spec is_lone_result(ern_types:type()) -> boolean().
is_lone_result({tfn, Params, Effect, {tvar, Id}}) ->
    Elsewhere = ern_types:free_variables({ttuple, [Part || Part <- [Effect | Params],
                                                           Part =/= none]},
                                         ern_types:new()),
    not lists:member(Id, Elsewhere);
is_lone_result(_) ->
    false.

%% Report §5.2, §3.9: the scheme of a name that §5.2's declarations bind,
%% written outside the group inferred with it: a declaration's, the
%% prelude's, or a local's that a block bound by a local `fn` or a `let` of
%% a lambda and that its binding still is; undefined for any other name.
bound_scheme(#e_var{referent = var, name = Name},
             #env{locals = Locals, generalized = Generalized}) ->
    case {Locals, Generalized} of
        {#{Name := Scheme}, #{Name := Scheme}} -> Scheme;
        _ -> undefined
    end;
bound_scheme(#e_var{referent = {prelude, QualifiedName}}, #env{globals = Globals}) ->
    maps:get(QualifiedName, Globals, undefined);
bound_scheme(#e_var{referent = Referent} = Callee, Env) ->
    case is_under_inference(Callee, Env) of
        true -> undefined;
        false -> declaration_scheme(Referent, Env)
    end.

%% Report §11.5: the help of §5.2's refusal of Call, a call of Callee that
%% never returns by Kind, whose lambda would have the type Lambda: the
%% lambda's help where its place gives one (lambda_place_help/4). Of a call
%% whose result is a variable, where a function of parameters is expected,
%% the help that gives the function itself or a lambda; as the argument of
%% `Code.running` (Appendix E.28), the one that gives the function itself;
%% and elsewhere where no function is expected, the help that calls it in a
%% branch.
%%
%% No other refusal has a help: not one of a call whose result is Never,
%% and not one where a function of no parameter is expected that the lambda
%% does not fit, at a callee of no argument, or of a field's value in an
%% update that names a path.
refusal_help(Kind, #place{expected = Expected, frame = Frame} = Place, Call, {Callee, Lambda},
             Env) ->
    Arity = expected_arity(Expected, Env),
    case {lambda_place_help(Place, Call, Lambda, Env), Kind, Frame} of
        {undefined, variable, {argument, #e_var{referent = #remote_declaration{
                                                              namespace = ['Code'],
                                                              member_of = undefined,
                                                              name = running}}, _, _, _}} ->
            "give the function itself, `" ++ ern_ast:help_text(Callee) ++ "`";
        {undefined, variable, _} when is_integer(Arity), Arity > 0 ->
            "give the function itself, `" ++ ern_ast:help_text(Callee)
            ++ "`, or a lambda that calls it";
        {undefined, variable, _} when Arity =:= none ->
            "call it in a branch of its own, as a `match` or an `if` has";
        {Help, _, _} ->
            Help
    end.

%% Report §11.5: the help that writes the lambda in the place of Call
%% (lambda_help/3), where Call stands in one of §5.2's places but a callee
%% and a field's value in an update that names a path, a function of no
%% parameter is expected there, and the lambda that calls it, of the type
%% Lambda, fits; undefined elsewhere. It is the help of §5.2's refusal
%% (refusal_help/5), and, where the call answers no function, of a
%% mismatch at the call and of the call's effect error
%% (answered_lambda_help/5).
lambda_place_help(#place{span = Placed, expected = Expected, frame = Frame} = Place,
                  #e_call{span = Span} = Call, Lambda, Env) when Frame =/= none ->
    case ern_diagnostic:span(Span) =:= Placed andalso expected_arity(Expected, Env) =:= 0
         andalso lambda_fits(Expected, Lambda, Env) of
        true -> lambda_help(Place, Call, Env);
        false -> undefined
    end;
lambda_place_help(_Place, _Call, _Lambda, _Env) ->
    undefined.

%% Report §11.5: the lambda's help of Call, a call in Place whose callee
%% receives by Effect and that answers Answer, for a mismatch at the call
%% and for the call's effect error (lambda_place_help/4); undefined where
%% the call answers a function, which was given where the lambda was not
%% meant.
answered_lambda_help(Place, Call, Effect, Answer, #env{type_state = TypeState} = Env) ->
    case ern_types:resolve(Answer, TypeState) of
        {tfn, _, _, _} -> undefined;
        _ -> lambda_place_help(Place, Call, {tfn, [], Effect, Answer}, Env)
    end.

%% The number of parameters of the function a place expects, none where it
%% expects no function, and unknown where what it expects is not known.
expected_arity({function, Arity}, _Env) ->
    Arity;
expected_arity({type, Type}, #env{type_state = TypeState}) ->
    case ern_types:resolve(Type, TypeState) of
        {tfn, Params, _, _} -> length(Params);
        _ -> none
    end;
expected_arity(undefined, _Env) ->
    none;
expected_arity(unknown, _Env) ->
    unknown.

%% Report §11.5: whether a lambda of no parameter of the type Lambda, its
%% body the call, fits the type a place expects, no annotation's variable
%% bound by it (§3.9).
lambda_fits({type, Expected}, {tfn, [], Effect, Result},
            #env{type_state = TypeState, rigid = Rigid}) ->
    {Opened, TypeState1} = case ern_types:resolve(Effect, TypeState) of
                               none -> ern_types:fresh(TypeState);
                               _ -> {Effect, TypeState}
                           end,
    case ern_types:unify(Expected, {tfn, [], Opened, Result}, TypeState1) of
        {ok, TypeState2} -> rigid_kept(Rigid, TypeState2);
        {error, _} -> false
    end.

%% Report §11.5: the help that writes the lambda in the call's place, the
%% other arguments, fields or elements as `...`, `write
%% `Process.run(fn() = tick(0))``, an update's base that is a name as
%% written, `..j`, any other as `...`, and a fill as written; the spawn's
%% own where the call is the whole `f` of `spawn` or `spawnMonitored`
%% (spawned_call/2).
lambda_help(#place{span = Placed, frame = Frame}, Call, Env) ->
    Lambda = "fn() = " ++ call_text(Call),
    Others = fun(Index, Total) ->
                     lists:append(lists:join(", ", [case Each of
                                                        Index -> Lambda;
                                                        _ -> "..."
                                                    end || Each <- lists:seq(1, Total)]))
             end,
    case Frame of
        {argument, _, _, _, {Placed, SpawnHelp}} ->
            SpawnHelp;
        {argument, Callee, Args, Index, _} ->
            "write `" ++ ern_ast:help_text(Callee) ++ "(" ++ Others(Index, length(Args)) ++ ")`";
        {positional, ConstructorInfo} ->
            "write `" ++ constructor_code(ConstructorInfo, Env) ++ "(" ++ Lambda ++ ")`";
        {field, #e_constructor{span = Span, namespace = Namespace, name = Name, base = Base,
                               args = {named, FieldSets}}, Fill} ->
            Code = constructor_code(lookup_constructor(Span, Namespace, Name, Env), Env),
            Before = case {Fill, Base} of
                         {#fill{base = Filled}, _} -> [".." ++ Filled];
                         {none, undefined} -> [];
                         {none, #e_var{}} -> [".." ++ ern_ast:help_text(Base)];
                         {none, _} -> ["..."]
                     end,
            Fields = [case ern_diagnostic:span(ern_ast:span(Value)) of
                          Placed -> atom_to_list(FieldName) ++ " = " ++ Lambda;
                          _ -> "..."
                      end || #field_set{name = FieldName, expr = Value} <- FieldSets],
            "write `" ++ Code ++ "(" ++ lists:append(lists:join(", ", Before ++ Fields)) ++ ")`";
        {element, Elements, Index} ->
            "write `[" ++ Others(Index, length(Elements)) ++ "]`"
    end.

%% Report §11.5: the help of a mismatch at Expr, of the type Actual, where
%% it is a call in the place the check leaves in Env: the lambda's
%% (answered_lambda_help/5); undefined for any other expression.
lambda_mismatch_help(#e_call{callee = Callee} = Call, Actual,
                     #env{place = Place, type_state = TypeState} = Env) ->
    case ern_types:resolve(node_type(Callee), TypeState) of
        {tfn, _, Effect, _} -> answered_lambda_help(Place, Call, Effect, Actual, Env);
        _ -> undefined
    end;
lambda_mismatch_help(_Expr, _Actual, _Env) ->
    undefined.

%% Report §11.5: a call as §5.2's message and the helps of a call in a
%% place write it: its callee and its arguments, none in parentheses and a
%% pipe written as the call it is, each as a help writes it.
call_text(#e_call{callee = Callee, args = Args}) ->
    ern_ast:help_text(Callee) ++ "("
        ++ lists:append(lists:join(", ", [ern_ast:help_text(Arg) || Arg <- Args])) ++ ")".

%%
%% Expressions continued: constructions, calls, their arguments and their
%% effects, `receive`, fields, operators, equality and clauses (report §3.9,
%% §3.10, §5.2, §5.6, §5.9, §6.3, §6.8)
%%

%% Report §5.6, §11.5: a construction, Expected the type expected of it or
%% undefined. A fill fills each field at the field's type, which the
%% expected type, where it is of the construction's own type, fixes before
%% the fields are read, so that a field filled at another type is told at
%% the types the record has; any other construction is inferred, and its
%% type then fits the expected one (check_expr/5).
constructed(#e_constructor{span = Span, namespace = ConstructorNamespace, name = Name,
                           base = Base, args = Args} = Expr, Expected, Env) ->
    ConstructorInfo = lookup_constructor(Span, ConstructorNamespace, Name, {expression, Args}, Env),
    {ConstructorType, TypeState} = constructor_instance(ConstructorInfo, Env#env.type_state),
    Env1 = Env#env{type_state = TypeState},
    Text = constructor_text(ConstructorInfo, Env),
    case {ConstructorInfo#constructor_info.fields, Args} of
        {none, none} ->
            {Expr#e_constructor{type = ConstructorType}, ConstructorType, Env1};
        {none, _} ->
            fail(Span, 'no-fields', Text ++ " takes no fields");
        {positional, {positional, Arg}} ->
            {tfn, [FieldType], none, Constructed} = ConstructorType,
            %% report §5.2: a constructor's argument is a place
            Place = #place{outcome = "so " ++ Text ++ " is never made",
                           expected = {type, FieldType}, frame = {positional, ConstructorInfo}},
            {TypedArg, _ArgType, Env2} =
                check_expr(Arg, FieldType,
                           field_rule("the field of " ++ Text, ConstructorInfo, positional, Env1),
                           undefined, placed(Arg, Place, Env1)),
            {Expr#e_constructor{args = {positional, TypedArg}, type = Constructed}, Constructed,
             Env2};
        {positional, none} ->
            %% a single-positional constructor is a function value (§5.6)
            {Opened, TypeState1} = open_effect(ConstructorType, TypeState),
            {Expr#e_constructor{type = Opened}, Opened, Env1#env{type_state = TypeState1}};
        {positional, {named, [#field_set{name = Field, path = [],
                                         expr = #e_var{namespace = [], name = Field}}]}} ->
            positional_pun(Span, ConstructorInfo, Field, Env);
        {positional, {named, _}} ->
            fail(Span, 'one-positional-field',
                 Text ++ " has one positional field, not named fields");
        {{named, Names}, {named, FieldSets}} ->
            {tfn, FieldTypes, none, Constructed} = ConstructorType,
            Base =:= undefined orelse one_constructor(Span, ConstructorInfo, Env1),
            case fill_namespace(Base, Env1) of
                {namespace, Namespace} ->
                    filled(Expr, Namespace, Names, FieldTypes, Constructed, FieldSets,
                           expected_record(Constructed, Expected, Env1));
                expression ->
                    %% report §5.6: a record update gives at least one field
                    Base =:= undefined orelse FieldSets =/= []
                        orelse fail(Span, 'empty-update',
                                    "a record update gives at least one field after its"
                                    " `..`", [],
                                    "give the fields that change; with none, the value after"
                                    " `..` is the record"),
                    Base =:= undefined
                        andalso reply_lacking(Expr, ConstructorInfo, Names, FieldTypes, Expected,
                                              Env1),
                    infer_named(Expr, Names, FieldTypes, Constructed, Base, FieldSets, none, Env1)
            end;
        {{named, Names}, _} ->
            fail(Span, 'named-fields', Text ++ " has named fields", [],
                 "write `" ++ named_form(constructor_code(ConstructorInfo, Env), Names, "...")
                 ++ "`")
    end.

%% Report §11.5, §6.6: a construction that lacks only its one field of
%% type `Reply`, where a function from a `Reply` is expected, as a request
%% is, is refused with the help that writes that function, its parameter
%% the field's name.
reply_lacking(#e_constructor{span = Span, args = {named, FieldSets}}, ConstructorInfo, Names,
              FieldTypes, Expected, #env{type_state = TypeState} = Env) ->
    Given = [FieldName || #field_set{name = FieldName} <- FieldSets],
    case {Names -- Given, is_reply_function(Expected, Env)} of
        {[Field], true} ->
            case ern_types:resolve(lists:nth(index_of(Field, Names), FieldTypes), TypeState) of
                {tcon, ['Reply'], [_]} ->
                    Text = atom_to_list(Field),
                    Fields = [field_text(FieldSet) || FieldSet <- FieldSets] ++ ["=" ++ Text],
                    fail(Span, 'missing-field', "missing field " ++ Text, [],
                         lists:flatten(["write `fn(", Text, ") = ",
                                        constructor_code(ConstructorInfo, Env), "(",
                                        lists:join(", ", Fields), ")`"]));
                _ ->
                    ok
            end;
        _ ->
            ok
    end.

%% A field given as the source writes it, a pun as `=x`.
field_text(#field_set{name = Name, expr = #e_var{namespace = [], name = Name}}) ->
    "=" ++ atom_to_list(Name);
field_text(#field_set{name = Name, expr = Value}) ->
    atom_to_list(Name) ++ " = " ++ ern_ast:help_text(Value).

%% Whether Expected is a function from a `Reply`, as a request is (§6.6).
is_reply_function(undefined, _Env) ->
    false;
is_reply_function(Expected, #env{type_state = TypeState}) ->
    case ern_types:resolve(Expected, TypeState) of
        {tfn, [Param], _, _} ->
            case ern_types:resolve(Param, TypeState) of
                {tcon, ['Reply'], [_]} -> true;
                _ -> false
            end;
        _ ->
            false
    end.

%% Report §11.5, §6.6: a constructor of one positional field of type
%% `Reply` called with no argument, where a function from a `Reply` is
%% expected, is refused with the help that writes that function, which is
%% the constructor alone (§5.6), as code there writes it.
reply_lacking_call(#e_call{span = Span, pipe = false, args = [],
                           callee = #e_constructor{span = ConstructorSpan, namespace = Namespace,
                                                   name = Name, args = none}},
                   Expected, Env) ->
    case is_reply_function(Expected, Env)
         andalso lookup_constructor(ConstructorSpan, Namespace, Name, {expression, none}, Env) of
        #constructor_info{fields = positional, scheme = Scheme} = ConstructorInfo ->
            case ern_types:instantiate(Scheme, Env#env.type_state) of
                {{tfn, [Field], _, _}, TypeState} ->
                    case ern_types:resolve(Field, TypeState) of
                        {tcon, ['Reply'], [_]} ->
                            fail(Span, 'argument-count',
                                 constructor_text(ConstructorInfo, Env)
                                 ++ " takes 1 argument, not 0", [],
                                 "write `" ++ constructor_code(ConstructorInfo, Env) ++ "`");
                        _ ->
                            ok
                    end;
                _ ->
                    ok
            end;
        _ ->
            ok
    end;
reply_lacking_call(_Expr, _Expected, _Env) ->
    ok.

%% The record's type unified with Expected, where Expected is a type of its
%% own constructor; the record's arguments being fresh, nothing fails.
expected_record(_Constructed, undefined, Env) ->
    Env;
expected_record({tcon, QualifiedName, _} = Constructed, Expected, Env) ->
    case ern_types:resolve(Expected, Env#env.type_state) of
        {tcon, QualifiedName, _} -> bound(Constructed, Expected, Env);
        _ -> Env
    end.

%% Report §5.6, §11.5: a constructor of named fields is no function, and
%% one that stands where a function of as many parameters as it has fields
%% is wanted, as a wrap is (Appendix E.0, shape rule 8), is told the lambda
%% that constructs it, each field a pun of its parameter, as the style
%% writes it (guide/style.md); one that stands elsewhere is told the
%% construction (infer/2).
constructor_as_function(#e_constructor{span = Span, namespace = Namespace, name = Name,
                                       args = none}, Expected, Env) ->
    #constructor_info{fields = Fields} = ConstructorInfo =
        lookup_constructor(Span, Namespace, Name, {expression, none}, Env),
    case {Fields, ern_types:resolve(Expected, Env#env.type_state)} of
        {{named, Names}, {tfn, Params, _, _}} when length(Params) =:= length(Names) ->
            Texts = [atom_to_list(Field) || Field <- Names],
            fail(Span, 'named-fields',
                 constructor_text(ConstructorInfo, Env) ++ " has named fields", [],
                 lists:flatten(["write `fn(", lists:join(", ", Texts), ") = ",
                                constructor_code(ConstructorInfo, Env), "(",
                                lists:join(", ", ["=" ++ Text || Text <- Texts]), ")`"]));
        _ ->
            ok
    end;
constructor_as_function(_Expr, _Expected, _Env) ->
    ok.

%% Report §11.5: a selection or an operator deferred until its operand's
%% type is known keeps the span that fixed its expected type, the label of
%% its mismatch when it is resolved.
expecting(_Type, undefined, Env) ->
    Env;
expecting(Type, Origin, #env{deferred = Deferred} = Env) ->
    Env#env{deferred = [with_origin(Item, Type, Origin) || Item <- Deferred]}.

with_origin(#deferred_operator{result = Type, origin = undefined} = Item, Type, Origin) ->
    Item#deferred_operator{origin = Origin};
with_origin(#deferred_selection{result = Type, origin = undefined} = Item, Type, Origin) ->
    Item#deferred_selection{origin = Origin};
with_origin(Item, _Type, _Origin) ->
    Item.

%% Report §11.5: a typed lambda that receives, checked where a function
%% that receives nothing is Expected, has the use recorded in its body
%% (use_recorded/3) labeled beside Origin; an expression with no use, a
%% lambda that receives through its annotation alone among them, has none
%% labeled.
receiving_origin(Origin, undefined, _Checked, _TypeState) ->
    Origin;
receiving_origin(Origin, {_Kind, Use}, {Expected, #e_lambda{type = {tfn, _, Effect, _}}},
                 TypeState) ->
    case {ern_types:resolve(Expected, TypeState), ern_types:resolve(Effect, TypeState)} of
        {_, none} ->
            Origin;
        {{tfn, _, ExpectedEffect, _}, _} ->
            case ern_types:resolve(ExpectedEffect, TypeState) of
                none -> [Origin, {Use, "this makes the lambda receive"}];
                _ -> Origin
            end;
        _ ->
            Origin
    end.

%% Report §11.5: a deferred operand type that a unification at Span fixes,
%% a variable under Before and no longer one now, keeps Span, where the
%% definition settled it.
settle(Span, Before, #env{deferred = Deferred, type_state = TypeState} = Env) ->
    Fixes = fun(OperandType) ->
                is_variable(OperandType, Before) andalso not is_variable(OperandType, TypeState)
            end,
    Settled = fun(#deferred_operator{settled = undefined, operand_type = OperandType} = Item) ->
                      case Fixes(OperandType) of
                          true -> Item#deferred_operator{settled = ern_diagnostic:span(Span)};
                          false -> Item
                      end;
                 (#deferred_selection{settled = undefined, operand_type = OperandType} = Item) ->
                      case Fixes(OperandType) of
                          true -> Item#deferred_selection{settled = ern_diagnostic:span(Span)};
                          false -> Item
                      end;
                 (Item) ->
                      Item
              end,
    Env#env{deferred = lists:map(Settled, Deferred)}.

is_variable(Type, TypeState) ->
    element(1, ern_types:resolve(Type, TypeState)) =:= tvar.

%% Report §11.5: a deferred mismatch's labels, the span that fixed the
%% expected type and the one that settled the operand type, which a later
%% use in the definition did.
settled_origin(#deferred_operator{origin = Origin, settled = undefined}, _Env) ->
    Origin;
settled_origin(#deferred_operator{origin = Origin, settled = Span, operator = Operator,
                                  operand_type = OperandType}, #env{type_state = TypeState}) ->
    [Origin, {Span, "this fixes `" ++ operator_text(Operator) ++ "`'s operands as "
                    ++ ern_types:format(OperandType, TypeState)}];
settled_origin(#deferred_selection{origin = Origin, settled = undefined}, _Env) ->
    Origin;
settled_origin(#deferred_selection{origin = Origin, settled = Span, field = Field,
                                   operand_type = OperandType}, #env{type_state = TypeState}) ->
    [Origin, {Span, "this fixes the value whose " ++ atom_to_list(Field) ++ " is read as "
                    ++ ern_types:format(OperandType, TypeState)}].

%% Report §6.3: a receive guard is a guard expression, since it selects a
%% message without removing it: `true`, `false`, a Bool operand, or a
%% comparison of two operands, under `!`, `&&`, and `||`. The guard is
%% already a Bool, so a bare operand is a Bool one.
receive_guard(#e_binop{operator = Operator, left = Left, right = Right}, Env)
  when Operator =:= '&&'; Operator =:= '||' ->
    receive_guard(Right, receive_guard(Left, Env));
receive_guard(#e_binop{operator = Operator, left = Left, right = Right}, Env)
  when Operator =:= '=='; Operator =:= '!=' ->
    guard_operand(Left, Env),
    guard_operand(Right, Env),
    Env;
receive_guard(#e_binop{span = Span, operator = Operator, left = Left, right = Right}, Env)
  when Operator =:= '<'; Operator =:= '<='; Operator =:= '>'; Operator =:= '>=' ->
    %% report §4.8: an operand type a later use fixes is known at the
    %% definition's end, where the ordering is checked
    Env1 = case ern_types:resolve(node_type(Left), Env#env.type_state) of
               {tvar, _} ->
                   Deferred = #deferred_guard_order{span = Span, operator = Operator,
                                                    operand_type = node_type(Left)},
                   Env#env{deferred = [Deferred | Env#env.deferred]};
               Type ->
                   guard_order(Span, Type, Env),
                   Env
           end,
    guard_operand(Left, Env1),
    guard_operand(Right, Env1),
    Env1;
receive_guard(#e_not{expr = Operand}, Env) -> receive_guard(Operand, Env);
receive_guard(#e_literal{kind = bool}, Env) -> Env;
receive_guard(Operand, Env) when is_record(Operand, e_var); is_record(Operand, e_selection) ->
    guard_operand(Operand, Env),
    Env;
receive_guard(Guard, _) ->
    fail(ern_ast:span(Guard), 'receive-guard-call',
         "a `receive` guard combines `true`, `false`, Bool variables, and"
         " comparisons with `!`, `&&`, and `||`, and calls nothing",
         [], ?GUARD_CALLS_HELP).

%% Report §6.3: a `receive` guard orders a type the runtime orders, by the
%% runtime's own order (ern_prelude:is_runtime_ordered/1), and no type
%% whose order is its `compare`; the refusal names the types as §6.3 does.
guard_order(Span, Type, Env) ->
    IsOrdered = case Type of
                    {tcon, [TypeName], []} -> ern_prelude:is_runtime_ordered(TypeName);
                    _ -> false
                end,
    case IsOrdered of
        true -> ok;
        false -> unordered(Span, Type, Env)
    end.

%% Report §6.3: the refusal of a guard's order of Type, which the runtime
%% does not order, a type variable of the signature among them.
-spec unordered(ern_diagnostic:span(), term(), env()) -> no_return().
unordered(Span, Type, Env) ->
    fail(Span, 'receive-guard-order',
         "a `receive` guard orders only Int, Float, String, Char, and Bool, not "
         ++ ern_types:format(Type, Env#env.type_state),
         [], "receive the message and `match` it").

%% An operand: a variable of the pattern or of the enclosing function, a
%% top-level `let`, which the `receive` reads before it waits, a field
%% selected from one of these or from such a selection, `s.at`,
%% `s.lot.at`, which cannot fault (§3.5), a literal, a negative number
%% literal, or a nullary constructor. A selection from anything else is
%% refused as a call where it selects from one, and otherwise as an operand
%% that is none of these is (Appendix I).
guard_operand(#e_literal{}, _) -> ok;
guard_operand(#e_negation{expr = #e_literal{kind = Kind}}, _) when Kind =:= int; Kind =:= float ->
    ok;
guard_operand(#e_constructor{args = none}, _) -> ok;
guard_operand(#e_var{namespace = [], name = Name}, #env{locals = Locals})
  when is_map_key(Name, Locals) ->
    ok;
guard_operand(#e_var{referent = Referent} = Variable, Env) ->
    %% the guard was checked as a Bool before this walk, which refused a
    %% name of a function, by `==` or by the type of a bare operand
    is_top_let(Referent, Env)
        orelse defect(ern_ast:span(Variable),
                      callee_name(Variable) ++ " is a function, and a `receive` guard calls"
                      " nothing");
guard_operand(#e_selection{expr = Selected} = Operand, Env) ->
    case Selected of
        _ when is_record(Selected, e_var); is_record(Selected, e_selection) ->
            guard_operand(Selected, Env);
        _ ->
            ErrorCode = case Selected of
                            #e_call{} -> 'receive-guard-call';
                            _ -> 'receive-guard-operand'
                        end,
            fail(ern_ast:span(Operand), ErrorCode,
                 "a `receive` guard selects a field from a variable, a"
                 " top-level `let`, or a field of one, and calls nothing",
                 [], ?GUARD_CALLS_HELP)
    end;
guard_operand(Operand, _) ->
    fail(ern_ast:span(Operand), 'receive-guard-operand',
         "a comparison in a `receive` guard compares variables, top-level"
         " lets, their fields, literals, and nullary constructors",
         [], "receive the message and `match` it").

%% Whether a name's referent is a top-level `let`, of this module or another.
-spec is_top_let(term(), env()) -> boolean().
is_top_let(#own_declaration{member_of = MemberOf, name = Name},
           #env{namespace = Namespace, lets = Lets}) ->
    is_map_key(Namespace ++ [Part || Part <- [MemberOf], Part =/= undefined] ++ [Name], Lets);
is_top_let(#remote_declaration{namespace = Namespace, member_of = MemberOf, name = Name},
           #env{lets = Lets}) ->
    is_map_key(Namespace ++ [Part || Part <- [MemberOf], Part =/= undefined] ++ [Name], Lets);
is_top_let({prelude, QualifiedName}, #env{lets = Lets}) ->
    is_map_key(QualifiedName, Lets);
is_top_let(_, _) ->
    false.

%% Report §3.11, Appendix E.28: whether a name resolved to a foreign
%% declaration, the module's own or another module's, which has no hash.
-spec is_foreign(term(), env()) -> boolean().
is_foreign(#own_declaration{member_of = MemberOf, name = Name}, #env{foreign = Foreign} = Env) ->
    is_map_key(value_qualified_name(Env, MemberOf, Name), Foreign);
is_foreign(#remote_declaration{namespace = Namespace, member_of = MemberOf, name = Name}, Env) ->
    identity(Namespace ++ [Part || Part <- [MemberOf], Part =/= undefined] ++ [Name], Env)
        =:= foreign;
is_foreign(_, _) ->
    false.

%% Report §3.11, Appendix E.28: the scheme of the top-level declaration a
%% name resolved to, as the checker holds it now: a definition's of the
%% group under inference is its placeholder, whose type the type state
%% resolves; undefined for any other name.
-spec declaration_scheme(term(), env()) -> #scheme{} | undefined.
declaration_scheme(#own_declaration{member_of = MemberOf, name = Name}, Env) ->
    global_scheme(value_qualified_name(Env, MemberOf, Name), Env);
declaration_scheme(#remote_declaration{namespace = Namespace, member_of = MemberOf, name = Name},
                   Env) ->
    global_scheme(Namespace ++ [Part || Part <- [MemberOf], Part =/= undefined] ++ [Name], Env);
declaration_scheme(_, _) ->
    undefined.

%% After the first branch, the expectation's origin is that branch when
%% nothing outside fixed it.
sibling(Rule, undefined, SiblingRule, First, What, Expected, Env) ->
    {default(Rule, SiblingRule),
     {ern_ast:span(First), What ++ " has type " ++ ern_types:format(Expected, Env#env.type_state)}};
sibling(Rule, Origin, _SiblingRule, _First, _What, _Expected, _Env) ->
    {Rule, Origin}.

default(undefined, Text) -> Text;
default(Rule, _) -> Rule.

%% Each expression inferred in turn, each a place of report §5.2 (placed/3).
infer_list(Exprs, Place, Env) ->
    {Typed, Env1} = lists:mapfoldl(fun(Expr, Acc) ->
                                       {TypedExpr, ExprType, Acc1} =
                                           infer(Expr, placed(Expr, Place, Acc)),
                                       {{TypedExpr, ExprType}, Acc1}
                                   end, Env, Exprs),
    {TypedExprs, Types} = lists:unzip(Typed),
    {TypedExprs, Types, Env1}.

%% Report §4.9: a name's requirement, needed where the name is taken as a
%% value, is needed by the call where the name is called, whose error names
%% the callee's parameter type that holds the variable (holder_text/5).
as_called(#e_var{supplies = Supplies} = Callee) ->
    Callee#e_var{supplies = [case Need of
                                 {value, Name, Type} -> Supply#pending_member{
                                                          need = {call, Name, Type}};
                                 _ -> Supply
                             end || #pending_member{need = Need} = Supply <- Supplies]};
as_called(Callee) ->
    Callee.

%% The requirement a callee's use carries, each member at its type there.
requirement_of(#e_var{supplies = Supplies}) ->
    [{Type, Member} || #pending_member{type = Type, member = Member, need = {call, _, _}}
                           <- Supplies];
requirement_of(_) ->
    [].

callee_name(#e_var{namespace = Namespace, name = Name}) -> ern_namespace:text(Namespace ++ [Name]);
%% report §11.5: a selected field called, named as written, `ops.toList`
callee_name(#e_selection{expr = Expr, field = Field}) ->
    case callee_name(Expr) of
        "the callee" -> "the callee";
        Name -> Name ++ "." ++ atom_to_list(Field)
    end;
%% report §5.6: a constructor's value called, named as written, `None()`
callee_name(#e_constructor{namespace = Namespace, name = Name, args = none}) ->
    ern_namespace:text(Namespace ++ [Name]);
callee_name(_) -> "the callee".

%% Report §5.2, §11.5: the help of a call with the wrong number of
%% arguments. Too few: there is no partial application. Two to `List.sort`
%% (Appendix E.2): it orders by the elements' own `compare`, and
%% `List.sortBy` by a key; the namespace `List` is taken (§4.2), so a
%% callee that resolved to it is the standard library's. Too many to a
%% function of one tuple of as many: the values are passed as the tuple.
%% Any other: none, the message having said how many it takes.
arity_help(Callee, _Name, ParamTypes, Args, Env) when length(Args) < length(ParamTypes) ->
    case lacking_params(Callee, ParamTypes, Args, Env) of
        none -> "a call supplies all the arguments; there is no partial application";
        Lacking -> "a call supplies all the arguments; this one lacks " ++ code_list(Lacking)
    end;
arity_help(#e_var{referent = #remote_declaration{namespace = ['List'], member_of = undefined,
                                                 name = sort}},
           _Name, _ParamTypes, [_, _], _Env) ->
    "`List.sort` orders by the elements' own `compare`; `List.sortBy` orders by a key";
arity_help(_Callee, Name, [ParamType], Args, #env{type_state = TypeState}) ->
    case ern_types:resolve(ParamType, TypeState) of
        {ttuple, Elements} when length(Elements) =:= length(Args) ->
            Tuple = "#(" ++ lists:append(lists:join(", ", lists:duplicate(length(Args), "...")))
                ++ ")",
            Called = case Name of
                         "the callee" -> Tuple;
                         _ -> Name ++ "(" ++ Tuple ++ ")"
                     end,
            "pass the values as one tuple, `" ++ Called ++ "`";
        _ ->
            undefined
    end;
arity_help(_Callee, _Name, _ParamTypes, _Args, _Env) ->
    undefined.

%% Report §11.5, §5.2: the parameters a call of Callee short of arguments
%% lacks, each as its function's declaration names it beside its declared
%% type, `ms : Int`, where the declaration names each and the arguments
%% given, Args, fit the parameters before them; none otherwise.
lacking_params(#e_var{namespace = Namespace, name = Name, referent = Referent}, ParamTypes,
               Args, Env) ->
    case declared_params_of(Namespace, Name, Referent, Env) of
        {Params, Scheme} when length(Params) =:= length(ParamTypes) ->
            Lacking = lists:nthtail(length(Args), Params),
            case not lists:member('_', Lacking) andalso args_fit(Args, ParamTypes, Env)
                andalso ern_types:format_params(Scheme, Params, Env#env.type_state) of
                Texts when is_list(Texts) -> lists:nthtail(length(Args), Texts);
                _ -> none
            end;
        _ ->
            none
    end;
lacking_params(_Callee, _ParamTypes, _Args, _Env) ->
    none.

%% The names the declaration of a function a name refers to gives its
%% parameters, with the function's scheme: a local fn's, where the local's
%% binding is still the fn's, the module's own, another module's that its
%% interface carries, or the prelude's; none for any other local and for a
%% value.
declared_params_of([], Name, var, #env{locals = Locals, local_fn_params = LocalFnParams}) ->
    case {Locals, LocalFnParams} of
        {#{Name := Scheme}, #{Name := {#fn_declaration{params = Params}, _, Scheme}}} ->
            {param_names(Params), Scheme};
        _ ->
            none
    end;
declared_params_of(Namespace, Name, Referent, Env) ->
    case {declared_params_of(Referent, Env), declared_scheme(Namespace, Name, Env)} of
        {Params, {ok, Scheme}} when is_list(Params) -> {Params, Scheme};
        _ -> none
    end.

declared_params_of(#own_declaration{member_of = MemberOf, name = Name},
                   #env{declared_params = Declared} = Env) ->
    maps:get(value_qualified_name(Env, MemberOf, Name), Declared, none);
declared_params_of(#remote_declaration{namespace = Namespace, member_of = undefined,
                                       name = Name}, #env{declared_params = Declared}) ->
    maps:get(Namespace ++ [Name], Declared, none);
declared_params_of({prelude, QualifiedName}, _Env) ->
    ern_prelude:parameters(QualifiedName);
declared_params_of(_Referent, _Env) ->
    none.

%% Whether each argument checks at the parameter type of its place.
args_fit(Args, ParamTypes, Env) ->
    Check = fun({Arg, ParamType}, Acc) ->
                {_, _, Acc1} = check_expr(Arg, ParamType, "", undefined, Acc),
                Acc1
            end,
    try lists:foldl(Check, Env, lists:zip(Args, lists:sublist(ParamTypes, length(Args)))) of
        _ -> true
    catch
        throw:_ -> false
    end.

%% Report §11.5: texts each in backticks, joined as a sentence joins them,
%% `` `a` ``, `` `a` and `b` `` and `` `a`, `b` and `c` ``.
code_list(Texts) ->
    Quoted = ["`" ++ Text ++ "`" || Text <- Texts],
    case lists:split(length(Quoted) - 1, Quoted) of
        {[], [Last]} -> Last;
        {Init, [Last]} -> lists:flatten(lists:join(", ", Init)) ++ " and " ++ Last
    end.

%% Report §3.9, §11.5: an argument's mismatch in a recursive call, one to a
%% definition whose inference is under way, names the rule it breaks: no
%% polymorphic recursion.
argument_rule(Name, Callee, Env) ->
    case is_under_inference(Callee, Env) of
        true -> {help, "the argument of a recursive call does not fit " ++ Name ++ " at its own"
                       " type",
                 "declare a second function for the call at another type"};
        false -> "the argument does not fit " ++ Name
    end.

%% Report §6.2, §11.5: an argument's Rule, where its parameter's type is
%% Never and another argument gives an address of mailbox type Never, as
%% §6.2 makes a spawned function's that nothing fixed: its help gives the
%% spawned function a mailbox type, in the words of a `receive`'s effect
%% error (receiving_help/2). A Never an annotation wrote is not told apart.
unfixed_mailbox_rule({named, Text, Named} = Rule, ParamType, ParamTypes,
                     #env{type_state = TypeState}) when is_list(Text) ->
    Substituted = [ern_types:substitute(Type, TypeState) || Type <- ParamTypes],
    case ern_types:substitute(ParamType, TypeState) =:= ?NEVER
         andalso lists:member({tcon, ['Address'], [?NEVER]}, Substituted) of
        true -> {named, {help, Text, receiving_help("the spawned function", clauses)}, Named};
        false -> Rule
    end;
unfixed_mailbox_rule(Rule, _ParamType, _ParamTypes, _Env) ->
    Rule.

%% Report §11.5: an argument's Rule, with the declaration of the function
%% the callee names, where it is the module's own or a local fn's, at the
%% argument's place, Index: the parameter whose annotation, or whose
%% function's, a help writes (annotated_help/5).
parameter_rule(Rule, none, _Index) ->
    Rule;
parameter_rule(Rule, #declared_parameter{} = Parameter, Index) ->
    {annotated, Rule, Parameter#declared_parameter{index = Index}}.

%% The declaration of the function a callee names, with the names the
%% declarations around it write: the module's own `fn` or `foreign fn`, or
%% a local fn's where the local's binding is still the fn's; none for any
%% other callee.
callee_declaration(#e_var{referent = #own_declaration{member_of = MemberOf, name = Name}},
                   #env{own_declarations = Own} = Env) ->
    case maps:get(value_qualified_name(Env, MemberOf, Name), Own, none) of
        #type_declaration{} -> none;
        none -> none;
        Declaration -> #declared_parameter{declaration = Declaration}
    end;
callee_declaration(#e_var{namespace = [], name = Name, referent = var},
                   #env{locals = Locals, local_fn_params = LocalFnParams}) ->
    case {Locals, LocalFnParams} of
        {#{Name := Scheme}, #{Name := {Declaration, Around, Scheme}}} ->
            #declared_parameter{declaration = Declaration, around = Around};
        _ ->
            none
    end;
callee_declaration(_Callee, _Env) ->
    none.

%% Report §11.5: the Rule of a value given the field Field, its name or
%% positional, of the constructor ConstructorInfo, with the field's
%% annotation in its type's declaration, where the type is the module's
%% own, which a help writes (annotated_help/5).
field_rule(Rule, #constructor_info{name = Constructor, type_qualified_name = TypeName}, Field,
           #env{own_declarations = Own}) ->
    case maps:get(TypeName, Own, none) of
        #type_declaration{constructors = Constructors} = Declaration ->
            case [Annotation || #constructor{name = Name, fields = Fields} <- Constructors,
                                Name =:= Constructor,
                                Annotation <- field_annotation(Fields, Field)] of
                [Annotation] -> {annotated, Rule, {field, Declaration, Annotation}};
                _ -> Rule
            end;
        _ ->
            Rule
    end.

field_annotation({positional, Annotation}, positional) ->
    [Annotation];
field_annotation({named, Fields}, Field) ->
    [Annotation || #field{name = Name, annotation = Annotation} <- Fields, Name =:= Field];
field_annotation(_Fields, _Field) ->
    [].

%% Whether a name is of a definition whose inference is under way, a local
%% fn's or a top-level group's.
is_under_inference(#e_var{referent = var, namespace = [], name = LocalName},
                   #env{inferring = Inferring}) ->
    lists:member({local, LocalName}, Inferring);
is_under_inference(#e_var{referent = #own_declaration{member_of = MemberOf,
                                                      name = DeclarationName}},
                   #env{inferring = Inferring} = Env) ->
    lists:member({global, value_qualified_name(Env, MemberOf, DeclarationName)}, Inferring);
is_under_inference(_, _) ->
    false.

%% Report §11.5: a use of a definition under inference, its placeholder a
%% variable, recorded with whether its result type is still undetermined,
%% so that the use that gave it, the last of those, labels a body that
%% disagrees (checked_body/5).
used(Typed, #scheme{quantified = [], type = {tvar, Id}}, #env{uses = Uses} = Env) ->
    case is_under_inference(Typed, Env) of
        true ->
            Open = case ern_types:resolve({tvar, Id}, Env#env.type_state) of
                       {tvar, _} -> true;
                       {tfn, _, _, Result} -> is_variable(Result, Env#env.type_state);
                       _ -> false
                   end,
            Env#env{uses = Uses#{Id => [{ern_ast:span(Typed), Open} | maps:get(Id, Uses, [])]}};
        false ->
            Env
    end;
used(_Typed, _Scheme, Env) ->
    Env.

%% Report §11.5: a use that a call's callee is, as the use just recorded
%% (used/3), is the call, which a label underlines whole.
called(#e_var{span = CalleeSpan} = Callee, Span, #env{uses = Uses} = Env) ->
    case is_under_inference(Callee, Env) andalso placeholder_of(Callee, Env) of
        {tvar, Id} ->
            case maps:get(Id, Uses, []) of
                [{CalleeSpan, Open} | Rest] -> Env#env{uses = Uses#{Id => [{Span, Open} | Rest]}};
                _ -> Env
            end;
        _ ->
            Env
    end;
called(_Callee, _Span, Env) ->
    Env.

%% The placeholder of a definition under inference, as its name holds it.
placeholder_of(#e_var{referent = var, name = Name}, #env{locals = Locals}) ->
    (maps:get(Name, Locals))#scheme.type;
placeholder_of(#e_var{referent = #own_declaration{member_of = MemberOf, name = Name}},
               #env{globals = Globals} = Env) ->
    (maps:get(value_qualified_name(Env, MemberOf, Name), Globals))#scheme.type.

%% A callee's effect: one that receives nothing constrains nothing;
%% anything else is the enclosing function's effect (report §6.1). Report
%% §4.5, §3.9: in the body of a function written `: T`, a callee's effect
%% variable that stands in a value position of its type, `self`'s or
%% `monitor`'s, and that no `receive` made process-only, stands free, since
%% the function receives nothing where nothing in its body has the
%% variable's type; the function's end reads it (read_standing/2). Report
%% §11.5: LambdaHelp, the help that writes the lambda in the call's place
%% (answered_lambda_help/5), or undefined, is the help of an error here,
%% in place of its own.
use_effect(Span, Name, Effect, LambdaHelp,
           #env{type_state = TypeState, effect = Have, effect_origin = Origin,
                declared_none = DeclaredNone, standing = Standing, rigid = Rigid} = Env) ->
    case ern_types:resolve(Effect, TypeState) of
        none ->
            Env;
        Resolved ->
            case DeclaredNone andalso is_standing(Resolved, TypeState) of
                true ->
                    Env#env{standing = [{Span, Name, Resolved} | Standing]};
                false ->
                    case ern_types:unify(Have, Effect, TypeState) of
                        {ok, TypeState1} ->
                            case rigid_kept(Rigid, TypeState)
                                 andalso not rigid_kept(Rigid, TypeState1) of
                                true ->
                                    rigid_mailbox(Span, Name, Resolved, Have, Origin,
                                                  LambdaHelp, TypeState);
                                false ->
                                    Called = call_recorded(Span, Resolved, Env),
                                    Called#env{type_state = TypeState1}
                            end;
                        {error, {mismatch, _, _}} ->
                            fail(Span, 'wrong-mailbox',
                                 Name ++ " needs mailbox "
                                 ++ ern_types:format(Effect, TypeState)
                                 ++ ", and the mailbox here is "
                                 ++ ern_types:format(Have, TypeState),
                                 labels(Origin),
                                 effect_mismatch_help(Name, Effect, LambdaHelp, Env));
                        {error, _Reason} when LambdaHelp =:= undefined ->
                            needs_mailbox(Span, Name, Effect, Origin, TypeState);
                        {error, _Reason} ->
                            needs_mailbox(Span, Name, Origin, LambdaHelp)
                    end
            end
    end.

%% Report §11.5, Appendix E.21: of two mailbox types, a call of a function
%% that receives in a top-level `let`'s initializer, whose mailbox is Never,
%% has the help that runs it in a process of its own with `Process.run`,
%% since no mailbox type can be given there; a call that takes a wrap, whose
%% callee's mailbox variable stands in a value position of its type, as
%% `monitor`'s does, has none, since the messages it makes would reach the
%% process `Process.run` makes; and a call whose place has the lambda's
%% help, LambdaHelp, has that help in place of either.
effect_mismatch_help(Name, Effect, undefined,
                     #env{effect_origin = Origin, type_state = TypeState}) ->
    IsWrapped = case Effect of
                    {tvar, Id} -> ern_types:is_marked_in_value_position(Id, TypeState);
                    _ -> false
                end,
    case Origin of
        #effect_origin{what = top_let} when not IsWrapped ->
            "run " ++ Name ++ " in a process of its own with `Process.run`";
        _ ->
            undefined
    end;
effect_mismatch_help(_Name, _Effect, LambdaHelp, _Env) ->
    LambdaHelp.

is_standing({tvar, Id}, TypeState) ->
    ern_types:is_marked_in_value_position(Id, TypeState)
        andalso not lists:member(process_only, ern_types:restrictions(Id, TypeState));
is_standing(_Effect, _TypeState) ->
    false.

%% Report §11.5, §3.9: a call is a use of its function's mailbox by its
%% callee's effect there, Effect. One after which the mailbox can no longer
%% be none is decided: a mailbox type, a process-only variable, or an
%% annotation's. One that leaves it open is a variable in a value position
%% of the callee's type, as `self`'s is, and a `monitor`'s whose wrap
%% faults. A variable of no restriction is one the callee takes from its
%% arguments or its caller, as `List.map`'s, and is no use.
call_recorded(Span, Effect, Env) ->
    case call_kind(Effect, Env) of
        passed -> Env;
        Kind -> use_recorded(Kind, Span, Env)
    end.

call_kind({tvar, Id} = Effect, #env{type_state = TypeState, rigid = Rigid}) ->
    Annotations = [ern_types:resolve(Variable, TypeState) || {_, Variable} <- Rigid],
    case {lists:member(process_only, ern_types:restrictions(Id, TypeState))
          orelse lists:member(Effect, Annotations),
          ern_types:is_marked_in_value_position(Id, TypeState)} of
        {true, _} -> decided;
        {false, true} -> open;
        {false, false} -> passed
    end;
call_kind(_Mailbox, _Env) ->
    decided.

%% Report §11.5: the use at Span, of Kind, recorded where it is the one a
%% lambda's mismatch labels: a decided use before an open one, and of two of
%% one kind the first in the source, the one that begins first, or begins
%% with the other and ends first.
use_recorded(Kind, Span, #env{receiving_use = Recorded} = Env) ->
    Env#env{receiving_use = labeled_use({Kind, ern_diagnostic:span(Span)}, Recorded)}.

labeled_use(Use, undefined) -> Use;
labeled_use({decided, _} = Use, {open, _}) -> Use;
labeled_use({open, _}, {decided, _} = Recorded) -> Recorded;
labeled_use({Kind, Span}, {Kind, RecordedSpan}) -> {Kind, min(Span, RecordedSpan)}.

%% Effect: the mailbox type the callee needs, which the help gives where it
%% is known, a variable where any will do (help/2).
-spec needs_mailbox(ern_diagnostic:span(), string(), term(), term(), term()) -> no_return().
needs_mailbox(Span, Name, Effect, Origin, TypeState) ->
    Need = case ern_types:resolve(Effect, TypeState) of
               {tvar, _} -> any;
               Type -> {mailbox, ern_types:format(Type, ern_types:as_code(TypeState))}
           end,
    needs_mailbox(Span, Name, Origin, help(Origin, Need)).

%% Report §11.5: the refusal of a use that needs a mailbox where Origin
%% receives nothing, with its help, Help.
-spec needs_mailbox(ern_diagnostic:span(), string(), term(), string() | undefined) ->
          no_return().
needs_mailbox(Span, Name, Origin, Help) ->
    fail(Span, 'no-mailbox',
         Name ++ " needs a mailbox, and " ++ what(Origin) ++ " receives nothing",
         labels(Origin), Help).

%% Report §3.9, §11.5: a call whose mailbox type Effect would bind an
%% annotation's variable, which stands for every type a caller may choose,
%% to the mailbox here, Have, is refused at the call, where the definition's
%% end would see the variable bound and not where: none here is a function
%% that receives nothing, and any other mailbox, a type or another
%% annotation's variable, takes the callee's mailbox type in its place. A
%% call whose place has the lambda's help, LambdaHelp, has that help in
%% place of either (report §11.5).
-spec rigid_mailbox(ern_diagnostic:span(), string(), term(), term(), term(),
                    string() | undefined, term()) -> no_return().
rigid_mailbox(Span, Name, Effect, Have, Origin, LambdaHelp, TypeState) ->
    Written = ern_types:format(Effect, ern_types:as_code(TypeState)),
    case ern_types:resolve(Have, TypeState) of
        none ->
            needs_mailbox(Span, Name, Origin,
                          default(LambdaHelp, help(Origin, {mailbox, Written})));
        _ ->
            fail(Span, 'wrong-mailbox',
                 Name ++ " needs mailbox " ++ ern_types:format(Effect, TypeState)
                 ++ ", and the mailbox here is " ++ ern_types:format(Have, TypeState),
                 labels(Origin),
                 default(LambdaHelp, "declare " ++ what(Origin) ++ " `receiving " ++ Written
                                     ++ "`"))
    end.

%% Report §4.5, §3.9: as a function written `: T` ends, a `fn` or a
%% lambda, each variable a call in its body left free (use_effect/5) is
%% read. One that a `receive` made process-only, that something fixed, that an
%% enclosing definition holds, that stands in a value position of the
%% signature, Type, a parameter or the result, or that a check waiting for
%% the definition's end may yet fix, is a mailbox the function needs, and
%% the call is refused in the words and at the place use_effect/5 refuses
%% one at once.
read_standing(Type, #env{standing = Standing, type_state = TypeState,
                         effect_origin = Origin} = Env) ->
    Held = held_variables(Type, Env),
    lists:foreach(fun({Span, Name, Effect}) ->
                      is_free_standing(Effect, Held, TypeState)
                          orelse needs_mailbox(Span, Name, Effect, Origin, TypeState)
                  end, lists:reverse(Standing)).

%% Report §3.9, §4.8: the variables a function of type Type may not leave
%% free as it ends: those in the value positions of its type, and those a
%% deferred check of the enclosing definition holds, which its end may fix,
%% since a lambda ends before the definition it stands in; a `fn`'s are
%% resolved by then (post_checks/3).
held_variables(Type, #env{type_state = TypeState, deferred = Deferred}) ->
    ern_types:value_variables(ern_types:substitute(Type, TypeState), TypeState)
        ++ ern_types:free_variables({ttuple, [waited(Item) || Item <- Deferred]}, TypeState).

%% Report §3.9, §6.2: whether the variable is still the definition's own,
%% neither process-only nor among the variables its end may not leave free,
%% Held (held_variables/2).
is_free_standing(Effect, Held, TypeState) ->
    case ern_types:resolve(Effect, TypeState) of
        {tvar, Id} = Variable ->
            ern_types:unfixed(Variable, TypeState) =:= own
                andalso not lists:member(process_only, ern_types:restrictions(Id, TypeState))
                andalso not lists:member(Id, Held);
        _ ->
            false
    end.

%% Report §6.8, §4.6: a receive where the mailbox is a type with no
%% constructor, Mailbox, in a function or in a top-level initializer.
-spec never_receives(ern_diagnostic:span(), ern_types:type(), term(), env()) -> no_return().
never_receives(Span, Mailbox, #effect_origin{what = top_let, help = Help} = Origin, Env) ->
    fail(Span, 'cannot-receive',
         "a top-level initializer runs with mailbox " ++ mailbox_text(Mailbox, Env)
         ++ " and cannot receive", labels(Origin), Help);
never_receives(Span, Mailbox, #effect_origin{what = Name} = Origin, Env) ->
    %% report §11.5: the function named, and the `receiving` that fixed its
    %% mailbox labeled
    fail(Span, 'cannot-receive',
         Name ++ " is declared with mailbox " ++ mailbox_text(Mailbox, Env)
         ++ " and cannot receive", labels(Origin),
         "give " ++ Name ++ " another mailbox type with `receiving`; to wait a time, write"
         " `Clock.sleep(ms)`");
never_receives(Span, Mailbox, _, Env) ->
    fail(Span, 'cannot-receive',
         unnamed_receives_text(Mailbox, Env), [], "to wait a time, write `Clock.sleep(ms)`").

%% Report §6.8, §11.5: a lambda whose `receive` the type expected of it
%% gives a type with no constructor as its mailbox is refused at the
%% `receive`, what fixed the type labeled, and the wait for a time its
%% help, since the mailbox type is not the lambda's to change.
never_given(Receives, Origin, #env{type_state = TypeState} = Env) when Origin =/= undefined ->
    lists:foreach(fun({Span, Mailbox, _}) ->
                      Resolved = ern_types:resolve(Mailbox, TypeState),
                      not is_no_constructor(Resolved, Env)
                          orelse fail(Span, 'cannot-receive',
                                      unnamed_receives_text(Resolved, Env), labels(Origin),
                                      "to wait a time, write `Clock.sleep(ms)`")
                  end, lists:reverse(Receives));
never_given(_Receives, _Origin, _Env) ->
    ok.

unnamed_receives_text(Mailbox, Env) ->
    "a function with mailbox " ++ mailbox_text(Mailbox, Env) ++ " cannot receive".

%% Report §6.8, §11.5: a receive's mailbox that is a type with no
%% constructor, as its refusal names it: the prelude's Never by its name,
%% the type a first user meets there, and any other with what it is.
mailbox_text(Mailbox, #env{type_state = TypeState}) ->
    Text = ern_types:format(Mailbox, TypeState),
    case Mailbox of
        ?NEVER -> Text;
        _ -> Text ++ ", a type with no constructor,"
    end.

%% Report §6.8, §6.2, §8.1, §11.5, Appendix E.21: a receive whose mailbox
%% the definition's end makes Never, in the function a spawn or a run is
%% given or in the entry point, refused at the receive, What naming the
%% function.
-spec never_waits(ern_diagnostic:span(), string()) -> no_return().
never_waits(Span, What) ->
    fail(Span, 'cannot-receive', What ++ " runs with mailbox Never and cannot receive", [],
         "the wait can never end, since nothing has the type Never; give the mailbox the"
         " messages' type, in a pattern or with `receiving`").

labels(undefined) -> [];
labels(Origins) when is_list(Origins) -> lists:append([labels(Origin) || Origin <- Origins]);
labels({Span, Label}) -> [{ern_diagnostic:span(Span), Label}];
labels(#effect_origin{label = undefined}) -> [];
labels(#effect_origin{span = Span, label = Label}) -> [{ern_diagnostic:span(Span), Label}].

what(undefined) -> "this function";
what(#effect_origin{what = top_let}) -> "a top-level `let`";
what(#effect_origin{what = What}) -> What.

%% Report §11.5: a field given or matched twice, named, at the second, the
%% first labeled.
twice(Fields, Verb) ->
    case repeated(Fields) of
        none -> ok;
        {Name, First, Second} ->
            fail(Second, 'duplicate-field',
                 "field " ++ atom_to_list(Name) ++ " is " ++ Verb ++ " twice",
                 [{ern_diagnostic:span(First), "first " ++ Verb ++ " here"}], undefined)
    end.

%% Report §11.5: the help of an effect error names the fix. A function
%% written `: T` that needs a mailbox is given one: the mailbox type Need
%% names, where it is known; where any will do, a variable, which its
%% callers fix; where a `receive`'s clauses will fix it, the type of the
%% messages they take. Where `T` is a function type that ends in a
%% `receiving`, the mailbox type is written after Result, the result type
%% without it, in parentheses.
help(undefined, _Need) -> "give the function its mailbox type with `receiving`";
help(#effect_origin{help = {receiving, Name}}, Need) -> receiving_help(Name, Need);
help(#effect_origin{help = {after_result, Name, Result}}, Need) ->
    after_result_help(Name, Result, Need);
help(#effect_origin{help = {after_alias, Written}}, Need) ->
    after_alias_help(Written, Need);
help(#effect_origin{help = Help}, _Need) -> Help.

receiving_help(Name, {mailbox, Text}) ->
    "give " ++ Name ++ " its mailbox type, `receiving " ++ Text ++ "`";
receiving_help(Name, clauses) ->
    "give " ++ Name ++ " its mailbox type with `receiving`, the type of the messages it takes";
receiving_help(Name, any) ->
    "give " ++ Name ++ " its mailbox type, `receiving e`".

after_result_help(Name, Result, {mailbox, Text}) ->
    "write " ++ Name ++ "'s mailbox type after its result type in parentheses, `: ("
        ++ Result ++ ") receiving " ++ Text ++ "`";
after_result_help(Name, Result, clauses) ->
    "write " ++ Name ++ "'s mailbox type, the type of the messages it takes, after its result"
        " type in parentheses, `: (" ++ Result ++ ") receiving ...`";
after_result_help(Name, Result, any) ->
    after_result_help(Name, Result, {mailbox, "e"}).

%% Report §3.12, §11.5: the mailbox type after the alias as written.
after_alias_help(Written, {mailbox, Text}) ->
    "write `: " ++ Written ++ " receiving " ++ Text ++ "`";
after_alias_help(Written, clauses) ->
    "write `: " ++ Written ++ " receiving ...`, the type of the messages it takes";
after_alias_help(Written, any) ->
    after_alias_help(Written, {mailbox, "e"}).

infer_named(Expr, Names, FieldTypes, Constructed, Base, FieldSets, none, Env)
  when Base =/= undefined ->
    case [FieldSet || #field_set{path = [_ | _]} = FieldSet <- FieldSets] of
        [] -> infer_fields(Expr, Names, FieldTypes, Constructed, Base, FieldSets, none, Env);
        _ -> updated_through_paths(Expr, Names, FieldTypes, Constructed, Base, FieldSets, Env)
    end;
infer_named(Expr, Names, FieldTypes, Constructed, Base, FieldSets, Fill, Env) ->
    infer_fields(Expr, Names, FieldTypes, Constructed, Base, FieldSets, Fill, Env).

infer_fields(Expr, Names, FieldTypes, Constructed, Base, FieldSets, Fill, Env) ->
    SetNames = [FieldName || #field_set{name = FieldName} <- FieldSets],
    twice([{FieldName, FieldSpan} || #field_set{span = FieldSpan, name = FieldName} <- FieldSets],
          "given"),
    %% report §11.5: at the field given, as a field matched is
    lists:foreach(fun(#field_set{span = FieldSpan, name = FieldName}) ->
                      lists:member(FieldName, Names) orelse
                          fail(FieldSpan, 'unknown-field',
                               constructed_text(Expr, Env) ++ " has no field "
                               ++ atom_to_list(FieldName))
                  end, FieldSets),
    {TypedBase, Env1} = named_base(Expr, Base, Names -- SetNames, Constructed, Env),
    Check = fun(FieldSet, Acc) ->
                    check_field_set(FieldSet, Expr, Names, FieldTypes, Fill, Acc)
            end,
    {TypedFieldSets, Env2} = lists:mapfoldl(Check, Env1, FieldSets),
    {Expr#e_constructor{base = TypedBase, args = {named, TypedFieldSets}, type = Constructed},
     Constructed, Env2}.

%% Report §5.6: the base of `..`, of the constructed type, or, where there
%% is none, every field given.
named_base(#e_constructor{span = Span}, undefined, Missing, _Constructed, Env) ->
    Missing =:= [] orelse
        fail(Span, 'missing-field',
             "missing field" ++ plural(length(Missing)) ++ " "
             ++ lists:join(", ", [atom_to_list(Field) || Field <- Missing])),
    {undefined, Env};
named_base(Expr, Base, _Missing, Constructed, Env) ->
    %% report §5.2: the base is a place
    {Typed, BaseType, BaseEnv} = infer(Base, placed(Base, made_place(Expr), Env)),
    Label = {constructor_name_span(Expr),
             "a constructor of " ++ ern_types:format(Constructed, BaseEnv#env.type_state)},
    {Typed, unify_at(ern_ast:span(Base), Constructed, BaseType, BaseEnv,
                     "the base of `..` must have the constructor's type", Label)}.

%% A field given in a construction, at the type its constructor declares;
%% one a fill gave (report §5.6) is named with the namespace it came from,
%% and what its requirement is supplied with is the record's to fix.
check_field_set(#field_set{name = FieldName, expr = Value} = FieldSet, Expr, Names, FieldTypes,
                Fill, Env) ->
    FieldType = lists:nth(index_of(FieldName, Names), FieldTypes),
    %% report §5.2: a field's value is a place
    Place = (made_place(Expr))#place{expected = {type, FieldType}, frame = {field, Expr, Fill}},
    {TypedValue, ValueType, Use, Env1} = inferred(Value, placed(Value, Place, Env)),
    Declares = constructed_text(Expr, Env) ++ " declares " ++ atom_to_list(FieldName) ++ " : "
               ++ declared_field_text(Expr, index_of(FieldName, Names), Env1),
    {Rule, Given} =
        case Fill of
            #fill{written = Written, namespace = Namespace, filled = Filled, binder = Binder} ->
                case lists:member(FieldName, Filled) of
                    true ->
                        #e_var{supplies = Supplies} = TypedValue,
                        %% report §5.6: the declaration the fill names, whole
                        Need = {fill, ern_namespace:text(Namespace ++ [FieldName]), Binder},
                        {Written ++ " fills " ++ atom_to_list(FieldName) ++ " with "
                         ++ ern_namespace:text(Namespace ++ [FieldName]),
                         TypedValue#e_var{supplies = [Supply#pending_member{need = Need}
                                                      || Supply <- Supplies]}};
                    false -> {"the field " ++ atom_to_list(FieldName), TypedValue}
                end;
            none -> {"the field " ++ atom_to_list(FieldName), TypedValue}
        end,
    %% report §11.5: a call that answers no function where a function of
    %% no parameter is expected has the help that writes the lambda
    Rule1 = case lambda_mismatch_help(TypedValue, ValueType, Env1) of
                undefined -> Rule;
                Help -> {help, Rule, Help}
            end,
    #e_constructor{span = Span, namespace = ConstructorNamespace, name = Constructor} = Expr,
    Rule2 = field_rule(Rule1, lookup_constructor(Span, ConstructorNamespace, Constructor, Env1),
                       FieldName, Env1),
    {FieldSet#field_set{expr = Given},
     unify_at(ern_ast:span(Value), FieldType, ValueType, Env1, Rule2,
              receiving_origin({constructor_name_span(Expr), Declares}, Use,
                               {FieldType, TypedValue}, Env1#env.type_state))}.

%% Report §11.5: a field's type as its constructor's declaration writes it,
%% under the type's own parameter names, for the label at a field given.
declared_field_text(#e_constructor{span = Span, namespace = Namespace, name = Name}, Index,
                    Env) ->
    #constructor_info{scheme = #scheme{type = {tfn, Params, _, _}} = Scheme} =
        lookup_constructor(Span, Namespace, Name, Env),
    ern_types:format_scheme(Scheme#scheme{type = lists:nth(Index, Params), requirement = []},
                            Env#env.type_state).

%% The span of a construction's constructor as the source writes it,
%% `Point` or `Shape.Circle`, which labels what fixed a field's type.
constructor_name_span(#e_constructor{span = Span, written = Written, name = Name}) ->
    ern_resolve:name_span(Span, Written ++ [Name]).

%% Report §5.6: `..` takes the unlisted fields from a value that has them,
%% so its type has one constructor.
one_constructor(Span, #constructor_info{type_qualified_name = TypeQualifiedName} = ConstructorInfo,
                #env{types = Types} = Env) ->
    case maps:get(TypeQualifiedName, Types) of
        #type_info{constructors = [_]} ->
            true;
        #type_info{constructors = Constructors} ->
            Shown = ern_types:format({tcon, TypeQualifiedName, []}, Env#env.type_state),
            fail(Span, 'several-constructors',
                 io_lib:format("`..` is allowed only on a type with one constructor, and"
                                     " ~s has ~B", [Shown, length(Constructors)]),
                 [], "give every field of " ++ constructor_text(ConstructorInfo, Env))
    end.

%% Report §5.6, §5.10: a pun names a field, and a single-positional
%% constructor has none, `Some(=x)`. The pun is `x = x` read textually, so
%% `Some(x = x)` is told the same.
-spec positional_pun(ern_diagnostic:span(), #constructor_info{}, atom(), env()) -> no_return().
positional_pun(Span, ConstructorInfo, Field, Env) ->
    fail(Span, 'one-positional-field',
         constructor_text(ConstructorInfo, Env) ++ " has one positional field", [],
         "write `" ++ constructor_code(ConstructorInfo, Env) ++ "(" ++ atom_to_list(Field)
         ++ ")`").

%% Report §5.6, §5.10: a constructor with named fields as it is written,
%% each field given `Part`: `Point(x = ..., y = ...)`.
named_form(Name, Fields, Part) ->
    lists:flatten(Name ++ "("
                  ++ lists:join(", ", [atom_to_list(Field) ++ " = " ++ Part || Field <- Fields])
                  ++ ")").

binop_type(Span, Operator, Left, LeftType, Right, RightType, Env)
  when Operator =:= '=='; Operator =:= '!=' ->
    Env1 = same_operands(Operator, Left, LeftType, Right, RightType, Env),
    Env2 = restrict_equality(Span, LeftType, Env1),
    {?BOOL, Env2};
binop_type(_Span, Operator, Left, LeftType, Right, RightType, Env)
  when Operator =:= '&&'; Operator =:= '||' ->
    Text = atom_to_list(Operator),
    Env1 = unify_at(ern_ast:span(Left), ?BOOL, LeftType, Env,
                    unit_left("the left operand of `" ++ Text ++ "`", LeftType, Env)),
    Env2 = unify_at(ern_ast:span(Right), ?BOOL, RightType, Env1,
                    "the right operand of `" ++ Text ++ "`"),
    {?BOOL, Env2};
binop_type(_Span, '::', Left, LeftType, Right, RightType, Env) ->
    ListType = {tcon, ['List'], [LeftType]},
    Env1 = unify_at(ern_ast:span(Right), ListType, RightType, Env,
                    unit_left("the right operand of `::` must be a list of the left operand's"
                              " type", LeftType, Env),
                    {ern_ast:span(Left), "the left operand has type "
                                         ++ ern_types:format(LeftType, Env#env.type_state)}),
    {ListType, Env1};
binop_type(Span, Operator, Left, LeftType, Right, RightType, Env) ->
    %% report §4.8: an operator a type may declare and an ordering resolve
    %% by the operand type
    true = lists:member(Operator, ?USEROPS ++ ?ORDER),
    operator_result(Span, Operator, [Left, Right], LeftType,
                    same_operands(Operator, Left, LeftType, Right, RightType, Env)).

same_operands(Operator, Left, LeftType, Right, RightType, Env) ->
    Text = "both operands of `" ++ atom_to_list(Operator) ++ "` must have the same type",
    %% report §4.8: both operands have one type; report §11.5: a left
    %% operand of type Unit has the help that separates statements
    %% (unit_left/3), a String expected of the right operand the help that
    %% writes its type's `toString` on it, and so has the left operand of
    %% `<>` whose right operand is a String (left_to_string/5)
    Rule = case {unit_left(Text, LeftType, Env), Operator,
                 to_string_help(Right, LeftType, RightType, Env)} of
               {{help, _, _} = Separated, _, _} -> Separated;
               {_, _, ToString} when ToString =/= undefined -> {help, Text, ToString};
               {_, '<>', undefined} -> left_to_string(Text, Left, LeftType, RightType, Env);
               _ -> Text
           end,
    unify_at(ern_ast:span(Right), LeftType, RightType, Env, Rule,
             {ern_ast:span(Left), "the left operand has type "
                                  ++ ern_types:format(LeftType, Env#env.type_state)}).

%% Report §11.5, §5.4: the Rule of an operator's mismatch, Text, with the
%% help that separates statements where its left operand, of type
%% LeftType, is of type Unit, a statement whose `;` was left out before a
%% line the operator begins.
unit_left(Text, LeftType, #env{type_state = TypeState}) ->
    case ern_types:resolve(LeftType, TypeState) of
        ?UNIT -> {help, Text, separated_help()};
        _ -> Text
    end.

separated_help() ->
    "statements are separated by `;`".

%% Report §11.5: the left operand of `<>` whose right operand is a String
%% has the help that writes its type's `toString` on it, where the
%% mismatch has no help of its own (mismatch_help/6), as the constructor's
%% of a type whose one positional field is a String. A left operand of a
%% type with a `toString` is no String, so the two types do not unify.
left_to_string(Text, Left, LeftType, RightType, #env{type_state = TypeState} = Env) ->
    case to_string_help(Left, RightType, LeftType, Env) of
        undefined ->
            Text;
        ToString ->
            {error, Reason} = ern_types:unify(LeftType, RightType, TypeState),
            case mismatch_help(Reason, value, LeftType, RightType, TypeState, Env) of
                undefined -> {help, Text, ToString};
                _ -> Text
            end
    end.

%% Report §3.10: == on a type that holds variables records the restriction
%% on each it holds and on no other (ern_types:equality_variables/2), and
%% the comparison as where it was needed, so that a later use that makes
%% the type one without equality is reported here; on a concrete type
%% without equality it is an error now.
restrict_equality(Span, Type, Env) ->
    TypeState = Env#env.type_state,
    Substituted = ern_types:substitute(Type, TypeState),
    case lacks_equality(Substituted, Env) of
        false ->
            Variables = ern_types:equality_variables(Substituted, TypeState),
            TypeState1 = lists:foldl(fun(Id, Acc) ->
                                         ern_types:add_restriction({tvar, Id}, equality, Acc)
                                     end, TypeState, Variables),
            Compared = [#pending_restriction{id = Id, span = Span, need = compared}
                        || Id <- Variables],
            Env#env{type_state = TypeState1, pending = Compared ++ Env#env.pending};
        Lack ->
            unequal(Span, 'no-equality', "`==` is not defined on "
                    ++ lacking_text(ern_types:format(Substituted, TypeState), Lack)
                    ++ identity_hint(Substituted), [], Lack, Env)
    end.

%% Report §11.5: a refusal for want of equality, its help named by the
%% build or the session where the type Lack names is another module's
%% abstract type whose declaration may end in `derives equality`
%% (ern_build:equality_hinted/2).
-spec unequal(ern_diagnostic:span(), ern_error_code:code(), io_lib:chars(),
              [{ern_diagnostic:span(), string()}], {itself | inside, string(), term()}, env()) ->
          no_return().
unequal(Span, ErrorCode, Message, Labels, {_, _, Unequal}, Env) ->
    throw({type_error, #diagnostic{span = ern_diagnostic:span(Span), code = ErrorCode,
                                   message = lists:flatten(Message), labels = Labels,
                                   unequal = unequal_declaration(Unequal, Env)}}).

%% The module and the name of an abstract type that derives nothing, where
%% its declaration may end in `derives equality` (§4.4), or undefined.
unequal_declaration({tcon, QualifiedName, _}, Env) ->
    case may_derive_equality(QualifiedName, Env) of
        true -> {lists:droplast(QualifiedName), lists:last(QualifiedName)};
        false -> undefined
    end;
unequal_declaration(undefined, _) ->
    undefined.

%% Report §3.10, Appendix E.21: where an address is what is compared, the
%% process behind it is what has equality.
identity_hint(Type) ->
    case has_address(Type) of
        true -> "; compare the processes behind addresses, `Process.fromAddress(a)`";
        false -> ""
    end.

has_address({tcon, ['Address'], _}) -> true;
has_address({tcon, _, Args}) -> lists:any(fun has_address/1, Args);
has_address({ttuple, Elements}) -> lists:any(fun has_address/1, Elements);
has_address(_) -> false.

%% Report §3.10: false where a value of the type has equality in Env's
%% module, the one that writes the `==` or instantiates the constraint, and
%% else what it is or holds that has none (equality_leaf/2). A `Foreign`
%% value has the runtime's exact equality (§3.8). A built-in or foreign
%% type holds its arguments, and a declared type its fields with its
%% arguments in place of its parameters, a declared type met again inside
%% its own fields not read again (found_in/3). The answer is false, or
%% {itself, What, Unequal} where the type is one without equality and
%% {inside, What, Unequal} where it holds one, What naming it for a
%% message and Unequal the abstract type that derives nothing, whose
%% declaration the help names (§11.5), or undefined.
lacks_equality(Type, #env{type_state = TypeState} = Env) ->
    Resolved = ern_types:resolve(Type, TypeState),
    case found_in(equality_leaf([], Env), Resolved, Env) of
        false ->
            false;
        {Kind, Found} ->
            Unequal = case Kind of
                          nothing -> Found;
                          _ -> undefined
                      end,
            case Found =:= Resolved of
                true -> {itself, itself_text(Kind), Unequal};
                false -> {inside, inside_text(Kind, Found, TypeState), Unequal}
            end
    end.

itself_text(function) -> "a function type";
itself_text(address) -> "the type of an address";
itself_text(reply) -> "the type of a reply";
itself_text(nothing) -> "an abstract type that derives no equality";
itself_text(fields) -> "an abstract type whose fields have no equality".

inside_text(function, _, _) -> "a function";
inside_text(address, _, _) -> "an address";
inside_text(reply, _, _) -> "a reply";
inside_text(Kind, Found, TypeState) ->
    ern_types:format(Found, TypeState) ++ ", " ++ itself_text(Kind).

%% Report §3.10, §11.5: the type and why it has no equality, as a message
%% writes them: `() -> Int, a function type`, `List(() -> Int), which
%% contains a function`, `Box, which contains Stack.Stack(Int), an
%% abstract type that derives no equality`.
lacking_text(Text, {itself, What, _}) -> Text ++ ", " ++ What;
lacking_text(Text, {inside, What, _}) -> Text ++ ", which contains " ++ What.

%% Report §3.10, §4.4: the leaf of found_in/3 that finds, as {Kind, Type},
%% what has no equality in Env's module: a function type, an address or a
%% reply; another module's abstract type that derives neither `equality`
%% nor `compare`, `nothing`; and another module's abstract type that
%% derives one and whose own fields hold a type without equality, its
%% arguments read as types with equality (own_fields_lack/3), `fields`,
%% which a refusal names without its fields (§11.5). Any other type is
%% read on, an abstract type that derives one through its fields with its
%% arguments in place of its parameters. Checking: the abstract types whose
%% own fields are being read, each read on where it is met again as one
%% that derives `equality`.
equality_leaf(Checking, Env) ->
    fun({tfn, _, _, _} = Found, _) ->
            {function, Found};
       ({tcon, ['Address'], _} = Found, _) ->
            {address, Found};
       ({tcon, ['Reply'], _} = Found, _) ->
            {reply, Found};
       ({tcon, QualifiedName, _} = Found, _) ->
            case lists:member(QualifiedName, Checking) orelse is_own_type(QualifiedName, Env) of
                true ->
                    inside;
                false ->
                    case described_type(QualifiedName, Env) of
                        #type_info{abstract = true, derives = undefined} ->
                            {nothing, Found};
                        #type_info{abstract = true} ->
                            case own_fields_lack(QualifiedName, Checking, Env) of
                                false -> inside;
                                _ -> {fields, Found}
                            end;
                        _ ->
                            inside
                    end
            end;
       (_, _) ->
            inside
    end.

%% Report §3.10, §4.4: what a declared type's own fields hold that has no
%% equality in Env's module, the type's parameters read as types with
%% equality, found as equality_leaf/2 finds it, the type itself read on
%% where it is met again; false where they hold none.
own_fields_lack(QualifiedName, Checking, Env) ->
    #type_info{params = Params} = described_type(QualifiedName, Env),
    case declared_fields(QualifiedName, [{tcon, ['Int'], []} || _ <- Params], Env) of
        {ok, Fields} ->
            Leaf = equality_leaf([QualifiedName | Checking], Env),
            first_found(fun(Field) -> found_in(Leaf, Field, Env, [QualifiedName]) end, Fields);
        none ->
            false
    end.

%% Report §4.4: whether an abstract type's declaration may end in `derives
%% equality`: its fields hold no type without equality in a module that
%% declares none of the types they name, its parameters read as types with
%% equality and the type itself as one that derives it.
may_derive_equality(QualifiedName, Env) ->
    own_fields_lack(QualifiedName, [], Env#env{local_types = #{}}) =:= false.

%% Whether a type is one Env's module declares, as §4.4 tells an abstract
%% type's constructor.
is_own_type(QualifiedName, #env{local_types = LocalTypes}) ->
    maps:get(lists:last(QualifiedName), LocalTypes, undefined) =:= QualifiedName.

%% The field types of a declared type's constructors, its arguments in
%% place of its parameters, and the empty list for a type with no
%% constructor, which holds nothing at any arguments (report §3.5, §3.10,
%% §3.11, §4.6); none for a built-in or a foreign type. A private type of
%% another module that its exported declarations name is read from the
%% interface that carries it (report §11.1). A type with no
%% declaration at all is the toolchain's own defect, and the check fails
%% closed rather than read it as a built-in one.
-spec declared_fields([atom()], [ern_types:type()], env()) -> {ok, [ern_types:type()]} | none.
declared_fields(QualifiedName, Args, Env) ->
    case described_type(QualifiedName, Env) of
        #type_info{foreign = false, params = Params, constructors = Constructors}
          when length(Params) =:= length(Args) ->
            Replacements = maps:from_list([{Id, Arg}
                                           || {{tvar, Id}, Arg} <- lists:zip(Params, Args)]),
            {ok, [ern_types:replace_variables(FieldType, Replacements)
                  || #constructor_info{scheme = #scheme{type = {tfn, FieldTypes, _, _}}}
                         <- Constructors,
                     FieldType <- FieldTypes]};
        #type_info{} ->
            none;
        undefined ->
            erlang:error({undeclared_type, ern_namespace:text(QualifiedName)})
    end.

%% Report §3.10, §3.11, §4.6: what Leaf finds first in a type, read
%% through what the type holds, or false. Leaf is given the type resolved
%% and a fun that reads a type inside it so, and answers what it finds,
%% false where it finds nothing, or `inside` to read on: a tuple's
%% elements, a declared type's fields with its arguments in place of its
%% parameters, and a built-in or a foreign type's arguments. A declared
%% type met again inside its own fields is not read again: what its fields
%% hold of their own is being read already, and what its arguments bring
%% is read in their place, since types recurse.
-spec found_in(fun((ern_types:type(), fun((ern_types:type()) -> false | term()))
                   -> inside | false | term()),
               ern_types:type(), env()) -> false | term().
found_in(Leaf, Type, Env) ->
    found_in(Leaf, Type, Env, []).

found_in(Leaf, Type, #env{type_state = TypeState} = Env, Seen) ->
    Resolved = ern_types:resolve(Type, TypeState),
    case Leaf(Resolved, fun(Inner) -> found_in(Leaf, Inner, Env, Seen) end) of
        inside -> found_inside(Leaf, Resolved, Env, Seen);
        Found -> Found
    end.

found_inside(Leaf, {ttuple, Elements}, Env, Seen) ->
    first_found(fun(Element) -> found_in(Leaf, Element, Env, Seen) end, Elements);
found_inside(Leaf, {tcon, QualifiedName, Args}, Env, Seen) ->
    case {lists:member(QualifiedName, Seen), declared_fields(QualifiedName, Args, Env)} of
        {false, {ok, Fields}} ->
            first_found(fun(Field) -> found_in(Leaf, Field, Env, [QualifiedName | Seen]) end,
                        Fields);
        _ ->
            first_found(fun(Arg) -> found_in(Leaf, Arg, Env, Seen) end,
                        ern_types:value_args(QualifiedName, Args, Env#env.type_state))
    end;
found_inside(_, _, _, _) ->
    false.

first_found(_, []) ->
    false;
first_found(Find, [Type | Types]) ->
    case Find(Type) of
        false -> first_found(Find, Types);
        Found -> Found
    end.

%% A `receive`, which has a pattern clause (§6.3): the enclosing
%% function's effect must be a mailbox type, which the clauses' patterns
%% are typed against, and process-only where they fix no type (report
%% §3.9). Report §6.8: a `receive` where the mailbox is a type with no
%% constructor, Never among them, is refused now, and where it is a
%% variable as the definition ends (receives).
clause_mailbox(Span, Clauses, #env{effect_origin = Origin} = Env) ->
    case ern_types:resolve(Env#env.effect, Env#env.type_state) of
        none ->
            fail(Span, 'no-mailbox',
                 "`receive` needs a mailbox, and " ++ what(Origin) ++ " receives nothing",
                 labels(Origin), help(Origin, patterns_mailbox(Clauses, Env)));
        {tvar, _} = Variable ->
            {Mailbox, TypeState} = ern_types:fresh(Env#env.type_state, [process_only]),
            Env1 = bound(Variable, Mailbox, Env#env{type_state = TypeState}),
            {Mailbox, use_recorded(decided, Span,
                                   Env1#env{receives = [{Span, Mailbox, Env1#env.function}
                                                        | Env1#env.receives]})};
        Type ->
            not is_no_constructor(Type, Env) orelse never_receives(Span, Type, Origin, Env),
            {Type, use_recorded(decided, Span, Env)}
    end.

%% Report §11.5: the mailbox type a `receive`'s patterns fix whole, as the
%% help writes it, or clauses where they leave it open.
patterns_mailbox(Clauses, Env) ->
    {Mailbox, TypeState} = ern_types:fresh(Env#env.type_state),
    Fit = fun(#clause{pattern = Pattern}, Acc) ->
                  {_, Type, _, Acc1} = infer_pattern(Pattern, Acc),
                  case ern_types:unify(Mailbox, Type, Acc1#env.type_state) of
                      {ok, Fitted} -> Acc1#env{type_state = Fitted};
                      {error, _} -> Acc1
                  end
          end,
    #env{type_state = Fitted} = lists:foldl(Fit, Env#env{type_state = TypeState}, Clauses),
    Fixed = ern_types:substitute(Mailbox, Fitted),
    case ern_types:free_variables(Fixed, Fitted) of
        [] -> {mailbox, ern_types:format(Fixed, ern_types:as_code(Fitted))};
        _ -> clauses
    end.

check_clauses(Kind, Clauses, ScrutineeType, ScrutineeOrigin, Expected, Rule, Origin,
              SiblingRule, Env) ->
    Check = fun(#clause{body = Body} = Clause, {Acc, RuleAcc, OriginAcc}) ->
                {Typed, Acc1} = check_clause(Kind, Clause, ScrutineeType, ScrutineeOrigin,
                                             Expected, RuleAcc, OriginAcc, Acc),
                {RuleAcc1, OriginAcc1} = sibling(RuleAcc, OriginAcc, SiblingRule, Body,
                                                 "the first clause", Expected, Acc1),
                {Typed, {Acc1, RuleAcc1, OriginAcc1}}
            end,
    {Typed, {Env1, _, _}} = lists:mapfoldl(Check, {Env, Rule, Origin}, Clauses),
    {Typed, Env1}.

%% One clause: its pattern against the scrutinee's type, its guard, and its
%% body against the expected type; what it binds is its own.
check_clause(Kind, #clause{pattern = Pattern, guard = Guard, body = Body} = Clause,
             ScrutineeType, ScrutineeOrigin, Expected, Rule, Origin, Env) ->
    {TypedPattern, PatternType, Bindings, Env1} = check_pattern(Pattern, Env),
    Env2 = unify_at(ern_ast:span(Pattern), ScrutineeType, PatternType, Env1,
                    {pattern, "the pattern does not fit the value", bound_names(Pattern)},
                    ScrutineeOrigin),
    Env3 = bind_locals(Bindings, alternatives_agree(TypedPattern, Env2)),
    {TypedGuard, Env4} = check_guard(Kind, Guard, Env3),
    {TypedBody, _, Env5} = check_expr(Body, Expected, Rule, Origin, Env4),
    {Clause#clause{pattern = TypedPattern, guard = TypedGuard, body = TypedBody},
     restored_scope(Env, Env5)}.

%% Report §5.9: a guard receives nothing; a receive's is a guard
%% expression (§6.3).
check_guard(_Kind, undefined, Env) ->
    {undefined, Env};
check_guard(Kind, Guard, Env) ->
    %% report §11.5: no annotation made the guard receive nothing, so the
    %% error labels nothing beside the message, which says so
    Origin = #effect_origin{what = "a guard", span = ern_ast:span(Guard),
                            help = "compute the value before the match"},
    Guarded = Env#env{effect = none, effect_origin = Origin, declared_none = false},
    {TypedGuard, _, GuardEnv} = check_expr(Guard, ?BOOL, "the guard", undefined, Guarded),
    GuardEnv1 = case Kind of
                    'receive' -> receive_guard(TypedGuard, GuardEnv);
                    match -> GuardEnv
                end,
    {TypedGuard, GuardEnv1#env{effect = Env#env.effect, effect_origin = Env#env.effect_origin,
                               declared_none = Env#env.declared_none}}.

%%
%% Blocks (report §5.4, §5.5)
%%

%% Report §5.4, §3.9: a block's local fns are inferred a group at a time,
%% as a module's definitions are, a group being the fns that name one
%% another or a fn alone, in the order a module's groups take
%% (in_dependency_order/2). Each group is inferred before the first `let`
%% or expression that names one of its fns, directly or through other fns,
%% at any depth, and a group that none names after the block's last
%% expression; the `let`s and expressions are inferred in order. So a use
%% outside a group reads the scheme of the fn it names.
infer_block(Statements, Span, Expect, Env) ->
    Fns = [Statement || #fn_declaration{} = Statement <- Statements],
    one_clause(Statements),
    one_local_fn(Fns, []),
    {Local, Env1} = local_fns(Fns, Statements, Env),
    infer_statements(Statements, Span, Expect, Env1, Local, []).

%% Report §5.4: a block's local fns read before its statements are
%% inferred, a local fn used before a `let` it references refused at the
%% statement that uses it. The refusal is thrown before the groups placed
%% at that statement are inferred, since such a group would read a `let`
%% not yet inferred; so a group inferred before the statements reach a
%% fn's declaration reads no `let` between (declared_scope/3). The names
%% are visible throughout the block, so each gets a placeholder type up
%% front, which its annotations shape before any use, as at top level, at
%% the block's level so that the fn still generalizes.
local_fns([], _Statements, Env) ->
    {#local_fns{}, Env};
local_fns(Fns, Statements, Env) ->
    {Dependencies, Reached, Refusal} = ern_scope:read_block(Statements),
    TypeState1 = ern_types:enter(Env#env.type_state),
    Fresh = fun(#fn_declaration{name = Name}, Acc) ->
                {Placeholder, Acc1} = ern_types:fresh(Acc),
                {{Name, Placeholder}, Acc1}
            end,
    {Placeholders, TypeState2} = lists:mapfoldl(Fresh, TypeState1, Fns),
    Env1 = lists:foldl(fun declare_local_placeholder/2, Env#env{type_state = TypeState2},
                       Placeholders),
    Env2 = lists:foldl(fun({Declaration, {_, Placeholder}}, Acc) ->
                           signature_shape(Declaration, Placeholder, Acc)
                       end, Env1, lists:zip(Fns, Placeholders)),
    Env3 = local_fn_params(Fns, Env2#env{type_state = ern_types:leave(Env2#env.type_state)}),
    %% each group at the position of the statement that first reaches its
    %% fns, which reaches them all, or past the last
    Past = length(Statements) + 1,
    Place = fun([Name | _] = Group, Acc) ->
                maps:update_with(maps:get(Name, Reached, Past), fun(Groups) -> [Group | Groups] end,
                                 [Group], Acc)
            end,
    Groups = in_dependency_order([Name || #fn_declaration{name = Name} <- Fns], Dependencies),
    {#local_fns{declarations = #{Name => Declaration
                                 || #fn_declaration{name = Name} = Declaration <- Fns},
                placeholders = maps:from_list(Placeholders), dependencies = Dependencies,
                placed = lists:foldr(Place, #{}, Groups), refusal = Refusal},
     Env3}.

%% Report §11.5: each local fn's declaration, whose parameters' names a
%% help names as §11.4 names them (param_names/1) and whose annotations a
%% help writes (annotated_help/5), with the names the declarations around
%% it write, their own, their type variables' and their parameters', at
%% the scheme it is bound at.
local_fn_params(Fns, #env{locals = Locals, annotation_variables = Variables,
                          parameters = Parameters, functions = Functions} = Env) ->
    Around = Functions ++ maps:keys(Variables) ++ maps:keys(Parameters),
    Env#env{local_fn_params = maps:merge(Env#env.local_fn_params,
                                         #{Name => {Declaration, Around, maps:get(Name, Locals)}
                                           || #fn_declaration{name = Name} = Declaration
                                                  <- Fns})}.

%% A local fn's placeholder in scope, which its group's inference reads
%% and its end generalizes (infer_local_group/3).
declare_local_placeholder({Name, Placeholder}, Env) ->
    Env#env{locals = maps:put(Name, ern_types:monomorphic(Placeholder), Env#env.locals)}.

%% Report §4.2, §5.4: a block declares each local fn name once, as a
%% module declares each top-level name once.
one_local_fn([], _Seen) ->
    ok;
one_local_fn([#fn_declaration{span = Span, name = Name} | Rest], Seen) ->
    case lists:keyfind(Name, 1, Seen) of
        {Name, First} ->
            fail(Span, 'duplicate-declaration',
                 "local function " ++ atom_to_list(Name) ++ " is declared twice in the block",
                 [{ern_diagnostic:span(First), "first declared here"}], undefined);
        false ->
            one_local_fn(Rest, [{Name, Span} | Seen])
    end.

%% Report §4.5, §11.5: a member is a top-level form, and a local fn has a
%% plain name. A local member is refused at its declaration's statement,
%% after the errors of the statements before it, or where its group is
%% inferred, where a statement before reaches it, so that its body is
%% never inferred as a local fn's.
plain_local_fn(#fn_declaration{member_of = undefined}) ->
    ok;
plain_local_fn(#fn_declaration{span = DeclarationSpan, member_of = MemberOf, name = Name}) ->
    fail(DeclarationSpan, 'local-member',
         "a member, `fn " ++ local_name(MemberOf, Name)
         ++ "`, is a top-level form;"
         " a local function has a plain name").

%% Report §3.9, §6.2, §4.9: a group of a block's local fns inferred as a
%% top-level group is (check_group/2): each member's body checked in the
%% scope of its declaration (declared_scope/3), a call within the group at
%% the called fn's own type, then each one's post checks in that scope,
%% its spawns' mailbox types fixed, its operators resolved and its
%% requirements supplied, and then each is generalized.
infer_local_group(Group, Env, #local_fns{declarations = Declarations,
                                         placeholders = Placeholders} = Local) ->
    lists:foreach(fun(Name) -> plain_local_fn(maps:get(Name, Declarations)) end, Group),
    Entered = Env#env{type_state = ern_types:enter(Env#env.type_state),
                      inferring = [{local, Name} || Name <- Group] ++ Env#env.inferring},
    Check = fun(#fn_declaration{name = Name} = Declaration, Acc) ->
                Scope = declared_scope(Name, Local, Acc),
                {Checked, Post, CheckedEnv} =
                    check_value(Declaration, maps:get(Name, Placeholders), Scope),
                {{Checked, Post, Scope}, restored_scope(Acc, CheckedEnv)}
            end,
    {TypedAndPost, Env1} =
        lists:mapfoldl(Check, Entered,
                       in_checking_order([maps:get(Name, Declarations) || Name <- Group])),
    PostCheck = fun({Checked, Post, Scope}, Acc) ->
                    {Ended, Posted} = post_checks(Checked, Post, restored_scope(Scope, Acc)),
                    {Ended, restored_scope(Acc, Posted)}
                end,
    {Typed, Env2} = lists:mapfoldl(PostCheck, Env1, TypedAndPost),
    Left = Env2#env{type_state = ern_types:leave(Env2#env.type_state),
                    inferring = Env#env.inferring},
    lists:foldl(fun generalized_local_fn/2, {Left, Local}, Typed).

%% Report §5.4: Env with the bindings a local fn's body reads: those in
%% force at its declaration where the statements have reached it, beside
%% the block's local fns it names as they stand now; and Env's own where
%% they have not, since its group is then inferred before every `let`
%% between, none of which it references (local_fns/3).
declared_scope(Name, #local_fns{scopes = Scopes, dependencies = Dependencies}, Env) ->
    case Scopes of
        #{Name := {Locals, Generalized, LocalFnParams}} ->
            Named = maps:get(Name, Dependencies),
            Env#env{locals = as_now(Named, Env#env.locals, Locals),
                    generalized = as_now(Named, Env#env.generalized, Generalized),
                    local_fn_params = as_now(Named, Env#env.local_fn_params, LocalFnParams)};
        #{} ->
            Env
    end.

%% Then with each of Names as Now holds it, or without it where Now does
%% not.
as_now(Names, Now, Then) ->
    lists:foldl(fun(Name, Acc) ->
                    case Now of
                        #{Name := Value} -> Acc#{Name => Value};
                        #{} -> maps:remove(Name, Acc)
                    end
                end, Then, Names).

%% Report §3.9: a local fn of a group that has ended generalized at the
%% block's level, its scheme in scope, on its declaration and in what a
%% help reads of it (local_fn_params/2).
generalized_local_fn(#fn_declaration{name = Name} = Declaration, {Env, Local}) ->
    {Generalized, TypeState} =
        ern_types:generalize(maps:get(Name, Local#local_fns.placeholders), Env#env.type_state),
    Scheme = with_requirement(Generalized, maps:get(Name, Env#env.locals), TypeState),
    {Written, Around, _} = maps:get(Name, Env#env.local_fn_params),
    {Env#env{type_state = TypeState, locals = maps:put(Name, Scheme, Env#env.locals),
             local_fn_params = maps:put(Name, {Written, Around, Scheme}, Env#env.local_fn_params),
             generalized = maps:put(Name, Scheme, Env#env.generalized)},
     Local#local_fns{ended = maps:put(Name, Declaration#fn_declaration{scheme = Scheme},
                                      Local#local_fns.ended)}}.

infer_local_groups(Groups, Env, Local) ->
    lists:foldl(fun(Group, {Acc, LocalAcc}) -> infer_local_group(Group, Acc, LocalAcc) end,
                {Env, Local}, Groups).

%% The block's statements as typed, each local fn's declaration as its
%% group's end left it.
ended(Typed, #local_fns{ended = Ended}) ->
    [case Statement of
         #fn_declaration{name = Name} -> maps:get(Name, Ended);
         _ -> Statement
     end || Statement <- Typed].

next(#local_fns{position = Position} = Local) ->
    Local#local_fns{position = Position + 1}.

%% Report §5.4, §11.5: a local fn used before a `let` it references is
%% refused at the statement that uses it, after the errors of the
%% statements before it.
infer_statements(_Statements, _Span, _Expect, _Env,
                 #local_fns{position = Position, refusal = {Position, Diagnostic}}, _Acc) ->
    throw({type_error, Diagnostic});
%% Report §5.4: the groups placed before the statement at hand are inferred
%% first.
infer_statements(Statements, Span, Expect, Env,
                 #local_fns{position = Position, placed = Placed} = Local, Acc)
  when is_map_key(Position, Placed) ->
    {Groups, Placed1} = maps:take(Position, Placed),
    {Env1, Local1} = infer_local_groups(Groups, Env, Local#local_fns{placed = Placed1}),
    infer_statements(Statements, Span, Expect, Env1, Local1, Acc);
%% A block ends with an expression, which the parser ensures (report §5.4);
%% the groups nothing reaches are inferred after it.
infer_statements([Last], _Span, Expect, Env,
                 #local_fns{position = Position, placed = Placed} = Local, Acc) ->
    {Typed, Type, Env1} = case Expect of
                              undefined -> infer(Last, Env);
                              {ExpectedType, Rule, Origin} ->
                                  check_expr(Last, ExpectedType, Rule, Origin, Env)
                          end,
    {Env2, Local1} = infer_local_groups(maps:get(Position + 1, Placed, []), Env1, Local),
    {ended(lists:reverse([Typed | Acc]), Local1), Type, Env2};
infer_statements([#fn_declaration{name = Name} = Declaration | Rest], Span, Expect, Env, Local,
                 Acc) ->
    plain_local_fn(Declaration),
    %% report §5.4: its body sees the bindings in force here
    Scopes = maps:put(Name, {Env#env.locals, Env#env.generalized, Env#env.local_fn_params},
                      Local#local_fns.scopes),
    infer_statements(Rest, Span, Expect, Env, next(Local#local_fns{scopes = Scopes}),
                     [Declaration | Acc]);
infer_statements([#binding{operator = '='} = Binding | Rest], Span, Expect, Env, Local, Acc) ->
    Continue = fun(Next, Typed) ->
                   infer_statements(Rest, Span, Expect, Next, next(Local), Typed ++ Acc)
               end,
    case binding_fallback(Binding, Env) of
        none ->
            {TypedBinding, Env1} = let_binding(Binding, Env),
            Continue(Env1, [TypedBinding]);
        {ok, Fallback} ->
            %% report §11.5: the binding binds nothing, or the annotation
            %% fixes the name's type whatever the value is, so nothing after
            %% depends on the value's error
            try let_binding(Binding, Env) of
                {TypedBinding, Env1} -> Continue(Env1, [TypedBinding])
            catch
                throw:{Kind, _} = Thrown when Kind =:= type_error; Kind =:= type_errors ->
                    recovered(Thrown, fun() -> Continue(Fallback, []) end)
            end
    end;
infer_statements([#binding{span = BindingSpan, pattern = Pattern, annotation = Annotation,
                           operator = '<-', expr = Expr} = Binding | Rest],
                 Span, Expect, Env, Local, Acc) ->
    %% report §5.5: e : Either(err, a) binds p : a; the rest is Either(err, _).
    %% Which sum type is decided at the end of the definition (solve_deferred).
    {TypedExpr, ExprType, Env1} = initializer(Binding, fun() -> infer(Expr, Env) end),
    whole_pattern(Pattern, Env1),
    {TypedPattern, PatternType, Bindings, Env2} = check_pattern(Pattern, Env1),
    irrefutable(Pattern, Env2) orelse fail(BindingSpan, 'refutable-let',
                                           "a `let` pattern must be irrefutable", [],
                                           "use `match` for a pattern that can fail"),
    Annotated = case Annotation of
                    undefined -> Env2;
                    _ ->
                        {AnnotationType, _, TypeState} =
                            annotation_type(Annotation, Env2#env.annotation_variables, Env2),
                        unify_at(BindingSpan, AnnotationType, PatternType,
                                 Env2#env{type_state = TypeState},
                                 {pattern, "the value does not have the declared type", []})
                end,
    Spans = {ern_ast:span(Pattern), ern_ast:span(Expr)},
    Bound = bound_names(Pattern),
    Env3 = known_bind_arrow(BindingSpan, Spans, Bound, ExprType, PatternType, Annotated),
    Env4 = bind_locals(Bindings, Env3),
    %% the rest goes on with the block's statements so far, so that the
    %% block's end puts each local fn's declaration as its group's end left
    %% it in its place, one before the `<-` among them (ended/2)
    TypedBinding = Binding#binding{pattern = TypedPattern, expr = TypedExpr},
    {Typed, RestType, Env5} = infer_statements(Rest, Span, Expect, Env4, next(Local),
                                               [TypedBinding | Acc]),
    %% report §11.5: what fixed the block's type, the annotation that did,
    %% or else the block's last expression
    Fixed = case Expect of
                {_, _, {_, _} = Origin} -> Origin;
                _ -> {last, lists:last(Rest)}
            end,
    Deferred = #deferred_bind_arrow{span = BindingSpan, spans = Spans, expr_type = ExprType,
                                    pattern_type = PatternType, rest_type = RestType,
                                    fixed = Fixed, bound = Bound,
                                    local = annotatable(TypedExpr, Env)},
    {Typed, RestType, Env5#env{deferred = [Deferred | Env5#env.deferred]}};
infer_statements([Expr | Rest], Span, Expect, Env, Local, Acc) ->
    %% report §11.5: a statement binds nothing, so the rest of its block is
    %% checked after its error too
    Continue = fun(Next, Typed) ->
                   infer_statements(Rest, Span, Expect, Next, next(Local), Typed ++ Acc)
               end,
    try
        {Typed, Type, Env1} = infer(Expr, Env),
        {Typed, statement_unit(Expr, Type, Env1)}
    of
        {TypedExpr, Env2} -> Continue(Env2, [TypedExpr])
    catch
        throw:{Kind, _} = Thrown when Kind =:= type_error; Kind =:= type_errors ->
            recovered(Thrown, fun() -> Continue(Env, []) end)
    end.

%% Report §11.5, §5.5: a `<-` whose value's sum type is known as it is read
%% is checked there, the value and the pattern inside it, so that an error
%% in it stops its block before what follows uses its names or settles its
%% types; one whose sum type is still open waits for the end of the
%% definition (solve_one), which checks the rest against the block.
known_bind_arrow(Span, {PatternSpan, ExprSpan}, Bound, ExprType, PatternType, Env) ->
    TypeState = Env#env.type_state,
    Inside = fun(ValueType) ->
                 unify_at(PatternSpan, ValueType, PatternType, Env,
                          {pattern, "the pattern does not fit the value inside the sum type",
                           Bound},
                          {ExprSpan, "the value inside has type "
                                     ++ ern_types:format(ValueType, TypeState)})
             end,
    case ern_types:resolve(ExprType, TypeState) of
        {tcon, ['Either'], [_, ValueType]} -> Inside(ValueType);
        {tcon, ['Option'], [ValueType]} -> Inside(ValueType);
        {tvar, _} -> Env;
        Other -> fail(Span, 'not-either-or-option',
                      "`<-` needs an Either or an Option, not "
                      ++ ern_types:format(Other, TypeState))
    end.

%% Report §4.6: a block's `let p = e` checked: the binding as typed, and the
%% environment with its names bound.
let_binding(#binding{span = BindingSpan, pattern = Pattern, annotation = Annotation,
                     expr = Expr} = Binding, Env) ->
    %% report §4.6: a `let` of a lambda to a name is generalized, as a local
    %% `fn` is; any other block binding is not. Report §4.8: the lambda is a
    %% definition, whose operators, selections and `<-`s wait for its end
    Generalize = is_record(Pattern, p_var) andalso is_record(Expr, e_lambda),
    Scoped = case Generalize of
                 true ->
                     Entered = ern_types:enter(Env#env.type_state),
                     Env#env{type_state = Entered, generalizing = true, deferred = []};
                 false -> Env
             end,
    Binder = case Pattern of
                 #p_var{name = Local} -> {ern_ast:span(Expr), Local};
                 _ -> none
             end,
    {TypedExpr, ExprType, Inferred} =
        initializer(Binding,
                    fun() ->
                        case Annotation of
                            undefined -> infer(Expr, Scoped#env{binder = Binder});
                            _ -> annotated_value(BindingSpan, Pattern, Annotation, Expr,
                                                 Generalize, Scoped)
                        end
                    end),
    Env1 = Inferred#env{binder = Env#env.binder},
    whole_pattern(Pattern, Env1),
    {TypedPattern, PatternType, Bindings, Env2} = check_pattern(Pattern, Env1),
    irrefutable(Pattern, Env2) orelse fail(BindingSpan, 'refutable-let',
                                           "a `let` pattern must be irrefutable", [],
                                           "use `match` for a pattern that can fail"),
    Env3 = unify_at(ern_ast:span(Pattern), ExprType, PatternType, Env2,
                    {pattern, "the pattern does not fit the value", bound_names(Pattern)},
                    {ern_ast:span(Expr), "the value has type "
                                         ++ ern_types:format(ExprType, Env2#env.type_state)}),
    {Supplied, Env4} =
        case Generalize of
            true ->
                %% report §4.8, §3.9: the lambda is a definition, whose
                %% operators, selections and `<-`s are resolved before it is
                %% generalized, so that no variable one of them still
                %% constrains is quantified; report §6.2: and its spawns'
                %% mailbox types nothing fixed are Never
                Ended = unfixed_mailboxes(ExprType, solve_deferred(Env3)),
                %% report §4.9, Appendix E.1, E.12, §8.7: and its requirements,
                %% and what a `show`, a `Foreign.term` or a `Peer.service`
                %% reads, are supplied then, as a local fn's are (post_checks/3),
                %% so that an argument a supply fixes as the member's (§4.8) is
                %% fixed in its type; report §3.9: a variable its annotations
                %% name is still every type there
                {SuppliedExpr, Read} = supplied(TypedExpr, Ended),
                rigid_annotation_variables(BindingSpan, Read#env.rigid -- Env#env.rigid, Read),
                TypeState1 = ern_types:leave(Read#env.type_state),
                {Scheme, TypeState2} = ern_types:generalize(ExprType, TypeState1),
                #p_var{name = Name} = Pattern,
                {SuppliedExpr,
                 with_rigid(Env#env.rigid,
                            Read#env{type_state = TypeState2, generalizing = false,
                                     deferred = Env#env.deferred,
                                     locals = maps:put(Name, Scheme, Env3#env.locals),
                                     generalized = maps:put(Name, Scheme,
                                                            Env3#env.generalized)})};
            false ->
                {TypedExpr, bind_locals(Bindings, Env3)}
        end,
    %% report §4.8: a local the `let` binds by its name, whose annotation
    %% the help to annotate an operand writes in the `let`'s form
    Env5 = case Pattern of
               #p_var{name = Named} ->
                   Env4#env{let_locals = maps:put(Named, maps:get(Named, Env4#env.locals),
                                                  Env4#env.let_locals)};
               _ ->
                   Env4
           end,
    {Binding#binding{pattern = TypedPattern, expr = Supplied}, Env5}.

%% Report §5, §8.5: a block binding's initializer, Infer checking it. A
%% name its own pattern binds is not in scope in it, so a use of one that
%% no earlier binding of the name answers is the initializer depending on
%% itself, reported as a top-level `let`'s is; the diagnostic keeps the
%% unknown name, which a doc example's help reads.
initializer(Binding, Infer) ->
    try
        Infer()
    catch
        throw:{type_error, #diagnostic{}} = Thrown -> self_dependent(Thrown, Binding);
        throw:{type_errors, _} = Thrown -> self_dependent(Thrown, Binding)
    end.

-spec self_dependent({type_error, ern_diagnostic:diagnostic()}
                     | {type_errors, [ern_diagnostic:diagnostic()]}, #binding{}) -> no_return().
self_dependent(Thrown, #binding{span = Span, pattern = Pattern, expr = Expr}) ->
    Own = [Name || {Name, _} <- ern_ast:pattern_bindings(Pattern)],
    Rewrite = fun(#diagnostic{unknown_name = Name} = Diagnostic, {Kept, Seen}) ->
                      case {lists:member(Name, Own), lists:member(Name, Seen)} of
                          {false, _} ->
                              {[Diagnostic | Kept], Seen};
                          {true, true} ->
                              {Kept, Seen};
                          {true, false} ->
                              Itself = depends_on_itself(Span, Name, Expr, [], []),
                              {[Itself#diagnostic{unknown_name = Name} | Kept], [Name | Seen]}
                      end
              end,
    case lists:foldl(Rewrite, {[], []}, diagnostics(Thrown)) of
        {_, []} -> throw(Thrown);
        {[One], _} -> throw({type_error, One});
        {Kept, _} -> throw({type_errors, lists:reverse(Kept)})
    end.

%% Report §3.9: a block binding's value against its annotation. The
%% definition's annotation variables are in scope and rigid; a name new
%% here means every type, and only a generalized binding may name one.
%% Report §11.5: a mismatch's help may write the annotation beside the
%% binding's pattern.
annotated_value(BindingSpan, Pattern, Annotation, Expr, Generalize, Env) ->
    {AnnotationType, AnnotationVariables, TypeState} =
        annotation_type(Annotation, Env#env.annotation_variables, Env),
    New = [{Name, Variable} || Name := Variable <- AnnotationVariables,
                               not is_map_key(Name, Env#env.annotation_variables)],
    case {New, Generalize} of
        {[_ | _], false} ->
            fail(BindingSpan, 'ungeneralized-type-variable',
                 "type variable " ++ atom_to_list(lists:min([Name || {Name, _} <- New]))
                 ++ " in the annotation means every type, and a `let` in a block is"
                 " generalized only over a lambda", [],
                 "write the type, or leave the annotation out");
        _ ->
            ok
    end,
    Annotated = with_rigid(New ++ Env#env.rigid,
                           Env#env{type_state = TypeState,
                                   annotation_variables = AnnotationVariables}),
    Origin = annotation_origin(Annotation, AnnotationType, Annotated),
    {TypedValue, ValueType, Checked} =
        check_expr(Expr, AnnotationType,
                   {annotated, "the value does not have the declared type",
                    {'let', ern_parser:pattern_text(Pattern), Annotation}},
                   Origin, Annotated),
    rigid_annotation_variables(BindingSpan, New, Checked),
    %% report §3.9, §4.9: a generalized lambda's variables, the annotation's
    %% and its own, stay rigid until its `let` supplies its requirements
    %% (let_binding/2); any other binding names none of its own
    {TypedValue, ValueType, Checked#env{annotation_variables = Env#env.annotation_variables}}.

%% Report §11.5: the environment the rest of a block is checked in after a
%% binding's error. A `let` whose pattern binds no name, `let _ = e` and
%% `let #(_, _) = e`, binds nothing, and the rest is checked as after a
%% statement; a `let x : T = e` binds x at T whatever e's error, so the
%% rest is checked with x at T; any other binding's error may be the cause
%% of one after it, and the block stops there. A lambda's annotation may
%% name variables of its own, and is not taken so.
binding_fallback(#binding{pattern = Pattern} = Binding, Env) ->
    case bound_names(Pattern) of
        [] -> {ok, Env};
        _ -> annotated_fallback(Binding, Env)
    end.

annotated_fallback(#binding{pattern = #p_var{name = Name}, annotation = Annotation,
                            expr = Expr}, Env)
  when Annotation =/= undefined, not is_record(Expr, e_lambda) ->
    try annotation_type(Annotation, Env#env.annotation_variables, Env) of
        {AnnotationType, AnnotationVariables, TypeState}
          when map_size(AnnotationVariables) =:= map_size(Env#env.annotation_variables) ->
            {ok, bind_locals([{Name, AnnotationType}], Env#env{type_state = TypeState})};
        _ ->
            none
    catch
        throw:_ -> none
    end;
annotated_fallback(_, _) ->
    none.

%% Report §11.5: a statement's error, then those the rest of the block has
%% of its own, checked as though the statement had failed silently; the
%% definition fails with them all.
-spec recovered(term(), fun(() -> term())) -> no_return().
recovered(Thrown, Rest) ->
    Later = try Rest() of
                _ -> []
            catch
                throw:{Kind, _} = LaterThrown when Kind =:= type_error; Kind =:= type_errors ->
                    diagnostics(LaterThrown)
            end,
    throw({type_errors, diagnostics(Thrown) ++ Later}).

diagnostics({type_error, #diagnostic{} = Diagnostic}) -> [Diagnostic];
diagnostics({type_errors, Diagnostics}) -> Diagnostics.

%% Report §5.4: an expression that is not a block's last statement has type
%% Unit, so no value is dropped unseen; §11.5 reports it whole, with the
%% help that discards the value, and where the statement's type has no
%% constructor (§3.5), which no value is of, the help that writes the
%% result of a function that never returns (§5.2).
statement_unit(Expr, Type, #env{type_state = TypeState, rigid = Rigid} = Env) ->
    %% a rigid annotation variable (§3.9) is no Unit either
    Unified = case ern_types:unify(?UNIT, Type, TypeState) of
                  {ok, UnitState} ->
                      case rigid_kept(Rigid, UnitState) orelse not rigid_kept(Rigid, TypeState) of
                          true -> {ok, UnitState};
                          false -> rigid
                      end;
                  Error -> Error
              end,
    case Unified of
        {ok, TypeState1} -> Env#env{type_state = TypeState1};
        _ ->
            Help = case is_no_constructor(Type, Env) of
                       true -> "a function that never returns has a type variable for its result,"
                               " `: a`, as `fault` has";
                       false -> "`let _ = ...` discards it on purpose"
                   end,
            fail(ern_ast:span(Expr), 'discarded-value',
                 "this statement's value is discarded: expected Unit, found "
                 ++ ern_types:format(Type, TypeState), [], Help)
    end.

%%
%% Patterns: check_pattern(Pattern, Env) -> {TypedPattern, Type, Bindings, Env}
%%

%% Report §11.5, §2.3: the whole pattern of a block's `let`, a `<-` or a
%% parameter that is a constructor, unqualified and without arguments,
%% that nothing declares, was meant as a name, and is refused with the
%% help that writes it (unknown_plain_constructor/4).
whole_pattern(#p_constructor{span = Span, namespace = [], name = Name, args = none}, Env) ->
    lookup_constructor(Span, [], Name, whole, Env),
    ok;
whole_pattern(_Pattern, _Env) ->
    ok.

check_pattern(Pattern, Env) ->
    sizes_see_no_sibling(Pattern, Env),
    {TypedPattern, Type, Bindings, Env1} = infer_pattern(Pattern, Env),
    Names = [Name || {Name, _} <- Bindings],
    case Names -- lists:usort(Names) of
        [] -> ok;
        [Repeated | _] ->
            %% report §11.5: at the second, the first labeled; a name
            %% after `as` binds as a variable does
            [First, Second | _] = [Span || {Name, Span, _} <- ern_ast:pattern_binders(Pattern),
                                           Name =:= Repeated],
            fail(Second, 'duplicate-variable',
                 "variable " ++ atom_to_list(Repeated) ++ " appears twice in the pattern",
                 [{ern_diagnostic:span(First), "first bound here"}], twice_help(Repeated))
    end,
    {TypedPattern, Type, Bindings, Env1}.

%% Report §5.10, §11.5: equality is written in a guard, so the help binds
%% a second name and compares the two there.
twice_help(Name) ->
    Other = case Name of
                y -> "z";
                _ -> "y"
            end,
    Text = atom_to_list(Name),
    "bind two names and compare them in a guard, `when " ++ Text ++ " == " ++ Other ++ "`".

%% Report §5.9: the alternatives bind each variable at one type, checked
%% once the clause's pattern has met the value's type.
alternatives_agree(#p_or{alternatives = [First | Rest]}, Env) ->
    Bindings = ern_ast:pattern_bindings(First),
    lists:foldl(fun(Alternative, Acc) ->
                    lists:foldl(fun(Binding, InnerAcc) ->
                                    agree(Binding, Alternative, First, Bindings, InnerAcc)
                                end, Acc, ern_ast:pattern_bindings(Alternative))
                end, Env, Rest);
alternatives_agree(_, Env) ->
    Env.

%% One name an alternative binds, at the type the first alternative binds
%% it at.
agree({Name, ThisType}, Alternative, First, Bindings, Env) ->
    {Name, FirstType} = lists:keyfind(Name, 1, Bindings),
    Label = atom_to_list(Name) ++ " is bound here at "
            ++ ern_types:format(FirstType, Env#env.type_state),
    unify_at(binds_at(Name, Alternative), FirstType, ThisType, Env,
             {pattern, "the alternatives must bind " ++ atom_to_list(Name) ++ " at one type", []},
             {binds_at(Name, First), Label}).

%% Where a pattern binds the variable Name.
binds_at(Name, Pattern) ->
    hd([Span || {Bound, Span, _} <- ern_ast:pattern_binders(Pattern), Bound =:= Name]).

-spec alternatives_differ(ern_diagnostic:span(), [atom()], [atom()]) -> no_return().
alternatives_differ(Span, Names, AlternativeNames) ->
    Text = case Names -- AlternativeNames of
               [Name | _] -> atom_to_list(Name) ++ " is bound by the first alternative and not by"
                             " this one";
               [] -> [Name | _] = AlternativeNames -- Names,
                     atom_to_list(Name) ++ " is bound by this alternative and not by the first"
           end,
    %% report §5.10: `as` names what one alternative matches, and `or` stands
    %% between whole patterns, so each alternative names the value itself
    fail(Span, 'mismatched-alternatives',
         "the alternatives of a clause bind different variables: " ++ Text, [],
         "bind each name in every alternative, as `Some(1) as x or Some(2) as x`").

infer_pattern(#p_wildcard{} = Pattern, Env) ->
    {Type, TypeState} = ern_types:fresh(Env#env.type_state),
    {Pattern#p_wildcard{type = Type}, Type, [], Env#env{type_state = TypeState}};
infer_pattern(#p_var{name = Name} = Pattern, Env) ->
    {Type, TypeState} = ern_types:fresh(Env#env.type_state),
    {Pattern#p_var{type = Type}, Type, [{Name, Type}], Env#env{type_state = TypeState}};
infer_pattern(#p_literal{kind = Kind} = Pattern, Env) ->
    Type = literal_type(Kind),
    {Pattern#p_literal{type = Type}, Type, [], Env};
infer_pattern(#p_constructor{span = Span, namespace = Namespace, name = Name,
                             args = Args} = Pattern, Env) ->
    ConstructorInfo = lookup_constructor(Span, Namespace, Name, Env),
    {ConstructorType, TypeState} = constructor_instance(ConstructorInfo, Env#env.type_state),
    Env1 = Env#env{type_state = TypeState},
    Text = constructor_text(ConstructorInfo, Env),
    Code = constructor_code(ConstructorInfo, Env),
    case {ConstructorInfo#constructor_info.fields, Args} of
        {none, none} ->
            {Pattern#p_constructor{type = ConstructorType}, ConstructorType, [], Env1};
        {none, _} ->
            fail(Span, 'no-fields', Text ++ " takes no fields");
        {positional, {positional, SubPattern}} ->
            {tfn, [FieldType], none, Constructed} = ConstructorType,
            {TypedSubPattern, SubType, Bindings, Env2} = infer_pattern(SubPattern, Env1),
            Env3 = unify_at(Span, FieldType, SubType, Env2, {pattern, "the field of " ++ Text, []}),
            {Pattern#p_constructor{args = {positional, TypedSubPattern}, type = Constructed},
             Constructed, Bindings, Env3};
        {positional, {named, [#field_pattern{name = Field, pattern = #p_var{name = Field}}]}} ->
            positional_pun(Span, ConstructorInfo, Field, Env);
        {positional, {positionals, SubPatterns}} ->
            {tfn, [FieldType], none, _} = ConstructorType,
            fail(Span, 'one-positional-field', Text ++ " has one positional field", [],
                 positionals_help(ern_types:resolve(FieldType, TypeState), length(SubPatterns),
                                  Code, Text));
        {positional, _} ->
            fail(Span, 'one-positional-field', Text ++ " has one positional field", [],
                 "write `" ++ Code ++ "(_)` to match any " ++ Text);
        {{named, Names}, {named, FieldPatterns}} ->
            {tfn, FieldTypes, none, Constructed} = ConstructorType,
            twice([{FieldName, FieldSpan}
                   || #field_pattern{span = FieldSpan, name = FieldName} <- FieldPatterns],
                  "matched"),
            Check = fun(FieldPattern, Acc) ->
                        check_field_pattern(FieldPattern, Text, Names, FieldTypes, Acc)
                    end,
            {Typed, Env2} = lists:mapfoldl(Check, Env1, FieldPatterns),
            {TypedFieldPatterns, Bindings} = lists:unzip(Typed),
            {Pattern#p_constructor{args = {named, TypedFieldPatterns}, type = Constructed},
             Constructed, lists:append(Bindings), Env2};
        {{named, Names}, _} ->
            %% report §5.10: a constructor with named fields is written with
            %% its parentheses, `C()` matching any value of it, the help of
            %% a bare `C` and of a `C(_)` alike; any other pattern is told
            %% the fields by name
            Any = "write `" ++ Code ++ "()` to match any " ++ Text,
            Help = case Args of
                       none -> Any;
                       {positional, #p_wildcard{}} -> Any;
                       _ -> "write `" ++ named_form(Code, Names, "...") ++ "`"
                   end,
            fail(Span, 'named-fields', Text ++ " has named fields", [], Help)
    end;
infer_pattern(#p_tuple{elements = Elements} = Pattern, Env) ->
    Infer = fun(Element, Acc) ->
                {TypedElement, Type, ElementBindings, Acc1} = infer_pattern(Element, Acc),
                {{TypedElement, Type, ElementBindings}, Acc1}
            end,
    {Typed, Env1} = lists:mapfoldl(Infer, Env, Elements),
    {TypedElements, Types, Bindings} = lists:unzip3(Typed),
    Type = {ttuple, Types},
    {Pattern#p_tuple{elements = TypedElements, type = Type}, Type, lists:append(Bindings), Env1};
infer_pattern(#p_list{elements = Elements} = Pattern, Env) ->
    {ElementType, TypeState} = ern_types:fresh(Env#env.type_state),
    Infer = fun(Element, {Acc, Origin}) ->
                {TypedElement, Type, ElementBindings, Acc1} = infer_pattern(Element, Acc),
                Acc2 = case Origin of
                           undefined -> bound(ElementType, Type, Acc1);
                           _ -> unify_at(ern_ast:span(Element), ElementType, Type, Acc1,
                                         {pattern, "list elements must have one type", []},
                                         Origin)
                       end,
                {{TypedElement, ElementBindings},
                 {Acc2, first_origin(Origin, Element, ElementType, Acc2)}}
            end,
    {Typed, {Env1, _}} =
        lists:mapfoldl(Infer, {Env#env{type_state = TypeState}, undefined}, Elements),
    {TypedElements, Bindings} = lists:unzip(Typed),
    Type = {tcon, ['List'], [ElementType]},
    {Pattern#p_list{elements = TypedElements, type = Type}, Type, lists:append(Bindings), Env1};
infer_pattern(#p_cons{head = Head, tail = Tail} = Pattern, Env) ->
    {TypedHead, HeadType, HeadBindings, Env1} = infer_pattern(Head, Env),
    {TypedTail, TailType, TailBindings, Env2} = infer_pattern(Tail, Env1),
    Type = {tcon, ['List'], [HeadType]},
    Env3 = unify_at(ern_ast:span(Tail), Type, TailType, Env2,
                    {pattern, "the tail of `::` must be a list of the head's type", []},
                    {ern_ast:span(Head), "the head has type "
                                         ++ ern_types:format(HeadType, Env2#env.type_state)}),
    {Pattern#p_cons{head = TypedHead, tail = TypedTail, type = Type}, Type,
     HeadBindings ++ TailBindings, Env3};
infer_pattern(#p_as{pattern = SubPattern, name = Name} = Pattern, Env) ->
    {TypedSubPattern, Type, Bindings, Env1} = infer_pattern(SubPattern, Env),
    {Pattern#p_as{pattern = TypedSubPattern, type = Type}, Type, Bindings ++ [{Name, Type}], Env1};
infer_pattern(#p_or{alternatives = [First | Rest]} = Pattern, Env) ->
    %% report §5.9: every alternative binds the same variables at the same types
    {TypedFirst, Type, Bindings, Env1} = check_pattern(First, Env),
    Names = lists:sort([Name || {Name, _} <- Bindings]),
    Check = fun(Alternative, Acc) -> check_alternative(Alternative, First, Type, Names, Acc) end,
    {TypedRest, Env2} = lists:mapfoldl(Check, Env1, Rest),
    {Pattern#p_or{alternatives = [TypedFirst | TypedRest], type = Type}, Type, Bindings, Env2};
infer_pattern(#p_bitstring{span = Span, segments = Segments} = Pattern, Env) ->
    %% report §5.11: each segment pattern in turn, the size expressions in
    %% the scope of the earlier segments' variables
    Infer = fun(Segment, {Earlier, Acc}) ->
                {TypedSegment, SegmentBindings, Acc1} = bit_pattern(Segment, Earlier, Acc),
                {TypedSegment, {Earlier ++ SegmentBindings, Acc1}}
            end,
    {TypedSegments, {Bindings, Env1}} = lists:mapfoldl(Infer, {[], Env}, Segments),
    alignment(Span, TypedSegments, "the pattern"),
    last_sizeless(TypedSegments),
    {Pattern#p_bitstring{segments = TypedSegments, type = ?BYTES}, ?BYTES, Bindings, Env1}.

%% Report §5.10: the help of a single-positional constructor's pattern that
%% holds Count patterns naming no field: the tuple where the field's
%% declared type is a type variable, an `...` for each pattern, or a tuple,
%% one for each of its elements, and elsewhere the pattern of any value.
positionals_help({tvar, _}, Count, Code, _Text) ->
    tuple_help(Code, Count);
positionals_help({ttuple, Elements}, _Count, Code, _Text) ->
    tuple_help(Code, length(Elements));
positionals_help(_, _Count, Code, Text) ->
    "write `" ++ Code ++ "(_)` to match any " ++ Text.

tuple_help(Code, Count) ->
    Parts = lists:append(lists:join(", ", lists:duplicate(Count, "..."))),
    "match a tuple, `" ++ Code ++ "(#(" ++ Parts ++ "))`".

%% A field matched in a pattern, at the type its constructor declares.
check_field_pattern(#field_pattern{span = FieldSpan, name = FieldName,
                                   pattern = SubPattern} = FieldPattern,
                    Text, Names, FieldTypes, Env) ->
    lists:member(FieldName, Names) orelse
        fail(FieldSpan, 'unknown-field', Text ++ " has no field " ++ atom_to_list(FieldName)),
    FieldType = lists:nth(index_of(FieldName, Names), FieldTypes),
    {TypedSubPattern, SubType, SubBindings, Env1} = infer_pattern(SubPattern, Env),
    Env2 = unify_at(FieldSpan, FieldType, SubType, Env1,
                    {pattern, "the field " ++ atom_to_list(FieldName), []}),
    {{FieldPattern#field_pattern{pattern = TypedSubPattern}, SubBindings}, Env2}.

%% Report §5.9: an alternative after the first, of its type and binding its
%% names.
check_alternative(Alternative, First, Type, Names, Env) ->
    {TypedAlternative, AlternativeType, AlternativeBindings, Env1} =
        check_pattern(Alternative, Env),
    Label = {ern_ast:span(First),
             "the first alternative has type " ++ ern_types:format(Type, Env1#env.type_state)},
    Env2 = unify_at(ern_ast:span(Alternative), Type, AlternativeType, Env1,
                    {pattern, "the alternatives of a clause must match one type", []}, Label),
    AlternativeNames = lists:sort([Name || {Name, _} <- AlternativeBindings]),
    AlternativeNames =:= Names
        orelse alternatives_differ(ern_ast:span(Alternative), Names, AlternativeNames),
    {TypedAlternative, Env2}.

%% Report §5.11: a segment's value against its specifiers' type.
bit_segment(#bit_segment{span = Span, value = SegmentValue, specs = Specs} = Segment,
            construct, Env) ->
    Spec = spec_of(Span, Specs),
    case SegmentValue of
        #e_literal{kind = Kind, value = Value} -> literal_fits(SegmentValue, Kind, Value, Spec);
        #e_negation{expr = #e_literal{kind = Kind, value = Value}} ->
            literal_fits(SegmentValue, Kind, -Value, Spec);
        _ -> ok
    end,
    {TypedSpecs, Env1} = check_sizes(Specs, Env),
    {TypedValue, _, Env2} =
        check_expr(SegmentValue, segment_type(Spec), segment_rule(Spec), undefined, Env1),
    {Segment#bit_segment{value = TypedValue, specs = TypedSpecs}, Env2}.

bit_pattern(#bit_segment{span = Span, value = SegmentValue, specs = Specs} = Segment,
            Bindings, Env) ->
    Spec = spec_of(Span, Specs),
    case SegmentValue of
        #p_var{} -> ok;
        #p_wildcard{} -> ok;
        #p_literal{kind = Kind, value = Value} -> literal_fits(SegmentValue, Kind, Value, Spec);
        _ -> fail(ern_ast:span(SegmentValue), 'complex-segment-pattern',
                  "a segment pattern is a variable, `_`, or a literal")
    end,
    %% a size expression receives nothing and sees the earlier segments
    %% (report §5.11)
    Origin = #effect_origin{what = "a size expression", span = Span,
                            help = "compute the size before the match"},
    Scoped = bind_locals(Bindings, Env#env{effect = none, effect_origin = Origin,
                                           declared_none = false}),
    {TypedSpecs, Scoped1} = check_sizes(Specs, Scoped),
    lists:foreach(fun({size, SizeExpr}) -> size_shape(SizeExpr, Scoped1);
                     (_) -> ok
                  end, TypedSpecs),
    Env1 = restored_scope(Env, Scoped1#env{effect = Env#env.effect,
                                          effect_origin = Env#env.effect_origin,
                                          declared_none = Env#env.declared_none}),
    {TypedValue, ValueType, ValueBindings, Env2} = infer_pattern(SegmentValue, Env1),
    Env3 = unify_at(ern_ast:span(SegmentValue), segment_type(Spec), ValueType, Env2,
                    segment_rule(Spec)),
    {Segment#bit_segment{value = TypedValue, specs = TypedSpecs}, ValueBindings, Env3}.

%% Report §5.11: a literal the compiler sees not fitting a segment of
%% constant width is a compile-time error, in a construction and in a
%% pattern, which it would never match; any other value is checked at
%% construction, as the runtime's ern_bits checks it.
literal_fits(Literal, int, Value, #{kind := int, size := {const, Bits}, sign := Sign}) ->
    {Signedness, Low, High} =
        case Sign of
            unsigned -> {"an unsigned", 0, (1 bsl Bits) - 1};
            signed -> {"a signed", -(1 bsl (Bits - 1)), (1 bsl (Bits - 1)) - 1}
        end,
    (Value >= Low andalso Value =< High)
        orelse fail(ern_ast:span(Literal), 'literal-overflows-segment',
                    io_lib:format("the literal does not fit ~s segment of ~B bits, which holds"
                                  " ~B to ~B", [Signedness, Bits, Low, High]));
literal_fits(Literal, float, Value, #{kind := float, size := {const, Bits}}) ->
    Largest = case Bits of
                  16 -> 65504.0;
                  32 -> 3.4028234663852886e38;
                  64 -> infinity
              end,
    (Largest =:= infinity orelse abs(Value) =< Largest)
        orelse fail(ern_ast:span(Literal), 'literal-overflows-segment',
                    io_lib:format("the literal does not fit a float segment of ~B bits, whose"
                                  " largest finite value is ~s",
                                  [Bits, float_to_list(Largest, [short])]));
literal_fits(_, _, _, _) ->
    ok.

check_sizes(Specs, Env) ->
    lists:mapfoldl(fun({size, SizeExpr}, Acc) ->
                           {TypedSize, _, Acc1} =
                               check_expr(SizeExpr, ?INT, "the size of a segment", undefined, Acc),
                           {{size, TypedSize}, Acc1};
                      (Other, Acc) ->
                           {Other, Acc}
                   end, Env, Specs).

%% Report §5.11: a size in a pattern is a variable, a top-level `let`, a
%% literal, or +, -, * of them, since the runtime evaluates it while
%% matching; the `match` or `receive` reads a top-level `let` before it.
size_shape(Expr, Env) ->
    size_expression(Expr, Env) orelse
        fail(ern_ast:span(Expr), 'uncomputable-size',
             "a size in a pattern is a variable, a top-level `let`, an Int"
             " literal, or `+`, `-`, `*` of them").

size_expression(#e_literal{kind = int}, _) -> true;
size_expression(#e_var{namespace = [], name = Name}, #env{locals = Locals})
  when is_map_key(Name, Locals) ->
    true;
size_expression(#e_var{referent = Referent}, Env) -> is_top_let(Referent, Env);
size_expression(#e_negation{expr = Operand}, Env) -> size_expression(Operand, Env);
size_expression(#e_binop{operator = Operator, left = Left, right = Right}, Env)
  when Operator =:= '+'; Operator =:= '-'; Operator =:= '*' ->
    size_expression(Left, Env) andalso size_expression(Right, Env);
size_expression(_, _) -> false.

%% Report §5.11: a variable bound elsewhere in the same pattern is not in
%% scope in its sizes, only one an earlier segment of the same bitstring
%% binds; a size that names one is refused as such, where it would
%% otherwise be an unknown name.
sizes_see_no_sibling(Pattern, Env) ->
    Bound = [{Name, Span} || {Name, Span, _} <- ern_ast:pattern_binders(Pattern)],
    Check = fun(#bit_segment{value = SegmentValue, specs = Specs}, Earlier) ->
                [sibling_size(Variable, Bound, Earlier, Env)
                 || {size, Size} <- Specs,
                    Variable <- ern_ast:walk(fun size_variables/2, Size, [])],
                Own = #{Name => true || #p_var{name = Name} <- [SegmentValue]},
                maps:merge(Earlier, Own)
            end,
    ern_ast:walk(fun(#p_bitstring{segments = Segments}, ok) ->
                         lists:foldl(Check, #{}, Segments),
                         ok;
                    (_, ok) ->
                         ok
                 end, Pattern, ok).

size_variables(#e_var{namespace = [], name = _} = Variable, Acc) -> Acc ++ [Variable];
size_variables(_, Acc) -> Acc.

sibling_size(#e_var{span = Span, name = Name}, Bound, Earlier, Env) ->
    case lists:keyfind(Name, 1, Bound) of
        {Name, BoundSpan} when not is_map_key(Name, Earlier) ->
            NameText = atom_to_list(Name),
            is_known_name(Name, Env) orelse
                fail(Span, 'size-before-binding',
                     NameText ++ " is bound in the same pattern, and a size names a variable"
                     " an earlier segment of its bitstring binds, or one bound before the"
                     " pattern",
                     [{ern_diagnostic:span(BoundSpan), NameText ++ " is bound here"}],
                     "match the bitstring in a `match` of its own, once " ++ NameText
                     ++ " is bound");
        _ ->
            true
    end.

%% Whether an unqualified name is bound where the pattern stands.
is_known_name(Name, #env{locals = Locals, local_values = LocalValues, globals = Globals} = Env) ->
    is_map_key(Name, Locals) orelse is_map_key(Name, LocalValues)
        orelse is_map_key([Name], Globals) orelse session_name(values, Name, Env) =/= error.

segment_type(#{kind := int}) -> ?INT;
segment_type(#{kind := float}) -> ?FLOAT;
segment_type(#{kind := Kind}) when Kind =:= utf8; Kind =:= utf16; Kind =:= utf32 -> ?CHAR;
segment_type(_) -> ?BYTES.

segment_rule(#{kind := Kind})
  when Kind =:= int; Kind =:= utf8; Kind =:= utf16; Kind =:= utf32 ->
    "an `" ++ atom_to_list(Kind) ++ "` segment";
segment_rule(#{kind := Kind}) -> "a `" ++ atom_to_list(Kind) ++ "` segment".

spec_of(Span, Specs) ->
    case ern_bitspec:spec(Specs) of
        {ok, Spec} -> Spec;
        {error, ErrorCode, Message} -> fail(Span, ErrorCode, Message)
    end.

%% Report §5.11: a bit count that is constant and not a multiple of 8 is
%% an error. A segment with a dynamic size counted in bits, an `int` or a
%% `float` one, leaves the count open; one in octets keeps it.
alignment(Span, Segments, What) ->
    Count = fun(#bit_segment{specs = Specs}, {BitsAcc, OpenAcc}) ->
                {ok, #{size := Size, unit := Unit}} = ern_bitspec:spec(Specs),
                case Size of
                    {const, Width} -> {BitsAcc + Width * Unit, OpenAcc};
                    {expr, _} when Unit rem 8 =:= 0 -> {BitsAcc, OpenAcc};
                    {expr, _} -> {BitsAcc, true};
                    none -> {BitsAcc, OpenAcc}
                end
            end,
    {Bits, Open} = lists:foldl(Count, {0, false}, Segments),
    case not Open andalso Bits rem 8 =/= 0 of
        true ->
            fail(Span, 'unaligned-bitstring',
                 What ++ " is " ++ integer_to_list(Bits) ++ " bits, not a multiple of 8");
        false ->
            ok
    end.

%% A `bytes` segment without a size takes the rest, so it is last.
last_sizeless([]) -> ok;
last_sizeless([_]) -> ok;
last_sizeless([#bit_segment{span = Span, specs = Specs} | Rest]) ->
    case ern_bitspec:spec(Specs) of
        {ok, #{kind := bytes, size := none}} ->
            fail(Span, 'rest-segment-not-last',
                 "a `bytes` segment without a size takes the rest, so it is the last"
                 " segment");
        _ -> last_sizeless(Rest)
    end.

%% Report §5.10.
irrefutable(#p_wildcard{}, _) -> true;
irrefutable(#p_var{}, _) -> true;
irrefutable(#p_as{pattern = Pattern}, Env) -> irrefutable(Pattern, Env);
irrefutable(#p_tuple{elements = Elements}, Env) ->
    lists:all(fun(Element) -> irrefutable(Element, Env) end, Elements);
irrefutable(#p_constructor{span = Span, namespace = Namespace, name = Name, args = Args}, Env) ->
    #constructor_info{type_qualified_name = TypeQualifiedName} =
        lookup_constructor(Span, Namespace, Name, Env),
    #type_info{constructors = Constructors} = maps:get(TypeQualifiedName, Env#env.types),
    length(Constructors) =:= 1 andalso
        case Args of
            none -> true;
            {positional, Pattern} -> irrefutable(Pattern, Env);
            {named, FieldPatterns} ->
                lists:all(fun(#field_pattern{pattern = Pattern}) -> irrefutable(Pattern, Env) end,
                          FieldPatterns)
        end;
irrefutable(_, _) -> false.

%%
%% A member's name (report §4.5)
%%

%% Report §4.5, §11.5: a member is reached by its operator, prefix `-` or
%% `compare` alone, and its name, `Int.compare`, `Stack.negate` or under a
%% requirement `a.compare`, stands in no expression. It is refused naming
%% what reaches it, the help writing the call with its arguments, or where
%% the name is a value, `compare` or a lambda. Use is value or {called,
%% Args}. An operator's name, `Int.+`, is the parser's to refuse, since
%% Appendix A writes none in an expression. Report §3.12: one whose first
%% segment is an alias is refused as no namespace (alias_segment/3), with
%% the help the name with the expansion in the alias's place draws.
no_member_written(Expr, Use, Env) ->
    case written_member(Expr, Env) of
        {ok, Written, Member} ->
            fail(ern_ast:span(Expr), 'named-member',
                 "`" ++ Written ++ "` names a member, which an expression"
                 " reaches through " ++ reaching(Member), [],
                 member_help(Member, Use));
        {aliased, Alias, Member} ->
            no_namespace(ern_ast:span(Expr), Alias, member_help(Member, Use));
        none ->
            ok
    end.

%% The member Expr names, as written, or none: a qualified name of one
%% (is_member_name/3), or `a.compare` and `a.negate`, a type variable of
%% the signature that no name around it binds; and the alias that stands
%% for a type's name alone in a qualified name of one (aliased_member/3).
written_member(#e_var{namespace = [_ | _] = Namespace, name = Name}, Env)
  when Name =:= compare; Name =:= negate ->
    case is_member_name(Namespace, Name, Env) of
        true -> {ok, ern_namespace:text(Namespace ++ [Name]), Name};
        false -> aliased_member(Namespace, Name, Env)
    end;
written_member(#e_selection{expr = #e_var{namespace = [], name = Variable}, field = Field},
               #env{locals = Locals, local_values = LocalValues,
                    annotation_variables = AnnotationVariables})
  when Field =:= compare; Field =:= negate ->
    case is_map_key(Variable, AnnotationVariables) andalso not is_map_key(Variable, Locals)
             andalso not is_map_key(Variable, LocalValues) of
        true -> {ok, atom_to_list(Variable) ++ "." ++ atom_to_list(Field), Field};
        false -> none
    end;
written_member(_, _) ->
    none.

%% Report §3.12, §4.5: a qualified name whose first segment is an alias of
%% a type's name alone (segment_alias/2) and that names a member with the
%% type's name in the alias's place, `Money.compare` of `type alias Money
%% = Int`, which `Int.compare` names: the alias, named as written, and the
%% member; none otherwise.
aliased_member([First | Rest], Name, Env) ->
    case segment_alias(First, Env) of
        {ok, #alias_info{body = {tcon, TypeName, []}}} ->
            case is_member_name(TypeName ++ Rest, Name, Env) of
                true -> {aliased, atom_to_list(First), Name};
                false -> none
            end;
        _ ->
            none
    end.

%% Report §4.2, §4.5: whether Namespace.Name names a member, `Prelude.`
%% before it or not, where it names no value: a value of the module its
%% namespace names, `M.Stack.compare` of the module M.Stack, one it keeps
%% private among them, which is refused as private (§11.5), and the
%% module's own, `Int.compare` in an int.ern that declares a `compare`,
%% are that value. A member is one the module or the session declares,
%% `Stack.compare` and `M.Stack.compare` in M, `Int.compare` in int.ern;
%% one of another module's type, `M.Stack.compare`, which M declares; or,
%% outside its module, one of a prelude type that §9.6 lists,
%% `Int.compare`, which that module declares. The shell's `:type` and
%% `:doc` ask it of a name (§11.2).
-spec is_member_name([atom()], atom(), env()) -> boolean().
is_member_name([], _Name, _Env) ->
    false;
is_member_name(['Prelude' | [_ | _] = Namespace], Name, Env) ->
    is_member_name(Namespace, Name, Env);
is_member_name(Namespace, Name, #env{namespace = OwnNamespace, local_values = LocalValues,
                                     globals = Globals, private_values = PrivateValues} = Env) ->
    MemberOf = lists:last(Namespace),
    IsValue = is_map_key(Namespace ++ [Name], Globals)
        orelse is_map_key(Namespace ++ [Name], PrivateValues)
        orelse (Namespace =:= OwnNamespace andalso is_map_key(Name, LocalValues)),
    IsOwn = (Namespace =:= [MemberOf] orelse is_own_type_namespace(Namespace, OwnNamespace))
        andalso (is_map_key({MemberOf, Name}, LocalValues)
                 orelse session_name(values, {MemberOf, Name}, Env) =/= error),
    not IsValue
        andalso (IsOwn orelse (Namespace =/= OwnNamespace
                               andalso is_map_key(session_member(Namespace, Name, Env), Globals))).

reaching(compare) -> "`compare`";
reaching(negate) -> "prefix `-`".

%% Report §11.5: the help that writes what reaches the member, its
%% arguments as written where the help can write them.
member_help(compare, {called, [Left, Right]}) ->
    "write `compare(" ++ ern_ast:help_text(Left) ++ ", " ++ ern_ast:help_text(Right) ++ ")`";
member_help(compare, {called, _}) ->
    "write `compare(..., ...)`";
member_help(compare, value) ->
    "write `compare`";
member_help(negate, {called, [Operand]}) ->
    "write `" ++ negated_text(Operand) ++ "`";
member_help(negate, {called, _}) ->
    "write `-(...)`";
member_help(negate, value) ->
    "where a function is wanted, write a lambda, `fn(x) = -x`".

%% Report §11.5: a negated operand in parentheses, `-(-1)`, since `--1`
%% does not parse.
negated_text(Operand) ->
    case ern_ast:help_text(Operand) of
        "..." -> "-(...)";
        [$- | _] = Text -> "-(" ++ Text ++ ")";
        Text -> "-" ++ Text
    end.

%%
%% Name lookup (report §4.2)
%%

%% A name's scheme, what it refers to (the referent of #e_var{}), and the
%% environment, since a local name whose group has not run is checked on
%% demand. An unqualified name is the innermost of the names bound around
%% it, then the module's declaration (report §4.2).
lookup_value(Span, [], Name, #env{locals = Locals, local_values = LocalValues} = Env) ->
    case {Locals, LocalValues} of
        {#{Name := Scheme}, _} ->
            {Scheme, var, Env};
        {_, #{Name := QualifiedName}} ->
            local_global(QualifiedName, Env);
        _ ->
            lookup_outside(Span, Name, Env)
    end;
lookup_value(Span, ['Prelude'], Name, #env{globals = Globals} = Env) ->
    %% report §4.2: `Prelude.x` is the prelude's x, where a binding or a
    %% declaration of the module's hides it
    case Globals of
        #{[Name] := Scheme} ->
            hidden(Span, [Name], is_prelude_hidden("name", Name, Env)),
            {Scheme, {prelude, [Name]}, Env};
        _ ->
            unknown(Span, "name", ['Prelude', Name], Env)
    end;
lookup_value(Span, ['Prelude' | _] = Namespace, Name, _Env) ->
    prelude_one(Span, Namespace, Name);
lookup_value(Span, Namespace, Name,
             #env{namespace = OwnNamespace, local_values = LocalValues} = Env) ->
    ernest_qualified(Span, "name", Namespace, Name, Env),
    %% report §4.2: a dotted name's first segment is a namespace, a member
    %% standing in no expression (no_member_written/3); a module may name
    %% its own declarations qualified where a binding hides the plain name
    case {Namespace =:= OwnNamespace, LocalValues} of
        {true, #{Name := QualifiedName}} ->
            own_qualified(Span, Namespace, Name, Env),
            local_global(QualifiedName, Env);
        _ ->
            lookup_global(Span, Namespace, Name, Env)
    end.

%% Report §4.2: a name under `Ernest` is the toolchain's own, which no
%% program names: one a module outside `Ernest` writes is unknown, the
%% message saying why, before it is looked for, so that a load path that
%% holds a build of the toolchain's own lends a program none of it, and the
%% shell offers no `:load` for it. What is the toolchain's own stands under
%% `Ernest` itself, the shell's modules.
ernest_qualified(_Span, _What, ['Ernest' | _], _Name, #env{namespace = ['Ernest' | _]}) ->
    ok;
ernest_qualified(Span, What, ['Ernest' | _] = Namespace, Name, _Env) ->
    throw({type_error, ern_resolve:toolchain_named(Span, What, Namespace ++ [Name])});
ernest_qualified(_Span, _What, _Namespace, _Name, _Env) ->
    ok.

%% Report §4.2: a module's own qualified name is written where a binding
%% hides the plain name, and nowhere else, as `Prelude.` is; the span is
%% the name's as the use writes it, which is the use's own.
own_qualified(Span, Namespace, Name, #env{locals = Locals}) ->
    case is_map_key(Name, Locals) of
        true ->
            ok;
        false ->
            Plain = atom_to_list(Name),
            fail(Span, 'overqualified-name',
                 ern_namespace:text(Namespace ++ [Name])
                 ++ " is written only where a binding hides " ++ Plain, [],
                 "write `" ++ Plain ++ "`")
    end.

%% Report §4.2, §11.5: where a binding hides it, a module's own name is
%% written in the shortest form of the module's namespace, and a longer
%% form is an error whose help writes that one.
own_shortest(#e_var{span = Span, namespace = OwnNamespace, written = [_ | _] = Written,
                    name = Name},
             #env{namespace = OwnNamespace, shortest = Shortest}) when Written =/= Shortest ->
    throw({type_error, ern_resolve:too_long(Span, Written ++ [Name], OwnNamespace ++ [Name],
                                            Shortest ++ [Name])});
own_shortest(_, _) ->
    ok.

%% Report §4.2: whether the prelude's Name of What's kind is hidden here, a
%% value's by a binding, a declaration of the module's or the session's,
%% and a type's and a constructor's by a declaration.
is_prelude_hidden("name", Name, #env{locals = Locals, local_values = LocalValues} = Env) ->
    is_map_key(Name, Locals) orelse is_map_key(Name, LocalValues)
        orelse session_name(values, Name, Env) =/= error;
is_prelude_hidden("type", Name, Env) ->
    own_type_name(Name, Env) =/= error;
is_prelude_hidden("constructor", Name, #env{local_constructors = LocalConstructors} = Env) ->
    is_map_key(Name, LocalConstructors) orelse session_name(constructors, Name, Env) =/= error.

%% Report §4.2: `Prelude.` is written where the module hides the prelude's
%% name, and nowhere else, where the plain name is the one way to write it.
hidden(_Span, _QualifiedName, true) ->
    ok;
hidden(Span, QualifiedName, false) ->
    Plain = ern_namespace:text(QualifiedName),
    Written = "Prelude." ++ Plain,
    {Line, Column, _} = ern_diagnostic:span(Span),
    fail({Line, Column, {Line, Column + length(Written)}}, 'overqualified-name',
         Written ++ " is written only where the module hides the prelude's " ++ Plain, [],
         "write `" ++ Plain ++ "`").

%% Report §4.2: `Prelude.` takes one name the prelude declares and no
%% namespace, since a module's own type hides none; the help writes the
%% name without it.
-spec prelude_one(ern_diagnostic:span(), [atom()], atom()) -> no_return().
prelude_one(Span, Namespace, Name) ->
    {Message, Help} = prelude_one_text(Namespace, Name),
    fail(Span, 'prelude-namespace', Message, [], Help).

%% The refusal's message and help, which the shell's `:doc` writes too
%% (report §11.2).
-spec prelude_one_text([atom()], atom()) -> {string(), string()}.
prelude_one_text(['Prelude' | Namespace] = Written, Name) ->
    {ern_namespace:text(Written ++ [Name])
     ++ ": Prelude takes one name the prelude declares, as `Prelude.Some`",
     "write `" ++ ern_namespace:text(Namespace ++ [Name]) ++ "`"}.

%% Report §4.4: an abstract type's constructor is its module's alone, and
%% each input of a session is a module of its own (report §11.2).
session_constructor(Span, QualifiedName, #env{constructors = Constructors, types = Types}) ->
    #constructor_info{type_qualified_name = TypeQualifiedName} = ConstructorInfo =
        maps:get(QualifiedName, Constructors),
    case Types of
        #{TypeQualifiedName := #type_info{abstract = true}} ->
            %% report §11.2: the session writes its names unqualified, and
            %% an input, not a module, is what the constructor belongs to
            fail(Span, 'abstract-constructor',
                 atom_to_list(lists:last(QualifiedName))
                 ++ " is the constructor of an abstract type and is not visible outside"
                 " the input that declared it");
        _ ->
            ConstructorInfo
    end.

%% Report §4.8, §11.2, Appendix H: the qualified name of the member an
%% operator on the type QualifiedName resolves to, as the module that
%% declares the type declares it (ern_canonical:member_qualified/2); at
%% the prompt, a member of the session's latest type of its name may have
%% been declared by a later input than the type.
-spec session_member([atom()], atom(), env()) -> [atom()].
session_member(QualifiedName, Member, Env) ->
    Name = lists:last(QualifiedName),
    Declared = ern_canonical:member_qualified(QualifiedName, Member),
    case session_name(types, Name, Env) of
        {ok, QualifiedName} ->
            case session_name(values, {Name, Member}, Env) of
                {ok, MemberQualifiedName} -> MemberQualifiedName;
                error -> Declared
            end;
        _ ->
            Declared
    end.

%% Report §11.2: what the session declared under this unqualified name.
session_name(Which, Name, #env{session_scope = SessionScope}) ->
    case maps:get(Which, SessionScope, #{}) of
        #{Name := QualifiedName} -> {ok, QualifiedName};
        _ -> error
    end.

%% An unqualified name the module neither binds nor declares: at the
%% prompt the session's (report §11.2), and else the prelude's (§4.2).
lookup_outside(Span, Name, Env) ->
    case {session_name(values, Name, Env), Env#env.globals} of
        {{ok, QualifiedName}, _} -> session_global(QualifiedName, Name, Env);
        {error, #{[Name] := Scheme}} -> {Scheme, {prelude, [Name]}, Env};
        {error, _} ->
            %% report §11.5: a name that with its first letter in uppercase
            %% is a constructor here has the help that writes it, in place
            %% of any other (lowercase_constructor_help/4); a name with a
            %% help of its own has it (named_help/2); report §4.9: a type
            %% variable names a type, and no value; report §11.5: `not`,
            %% `return`, `catch` and `try` are another language's words
            Help = case {lowercase_constructor_help(Span, [], Name, Env),
                         named_help("name", [Name]),
                         is_map_key(Name, Env#env.annotation_variables)} of
                       {undefined, undefined, true} ->
                           atom_to_list(Name) ++ " is a type variable of the signature, which"
                           " names a type and no value";
                       {undefined, undefined, false} -> ern_ast:word_help(Name);
                       {undefined, Named, _} -> Named;
                       {Constructor, _, _} -> Constructor
                   end,
            unknown_name(Span, Name, Help)
    end.

%% A selection's operand. Report §4.9: `a.show` names nothing in a body,
%% and where `a` is a type variable of the signature the help names
%% `Io.show`, which writes the value under `needs a.show`, and not a
%% member, which `show` is not.
selection_operand(#e_var{span = Span, namespace = [], name = Name} = Operand, Field, Env) ->
    try
        infer(Operand, Env)
    catch
        throw:{type_error, #diagnostic{unknown_name = Name} = Diagnostic}
          when Field =:= show, is_map_key(Name, Env#env.annotation_variables) ->
            Variable = atom_to_list(Name),
            throw({type_error,
                   Diagnostic#diagnostic{help = "`" ++ Variable ++ ".show` names nothing in a"
                                         " body; under `needs " ++ Variable ++ ".show`, write"
                                         " the value with `Io.show`"}});
        throw:{type_error, #diagnostic{unknown_name = Name} = Diagnostic}
          when Name =:= process, Field =:= send ->
            %% report §11.5, §6.2: `process.send` is a send, which the help
            %% writes in place of any other
            throw({type_error, Diagnostic#diagnostic{help = send_help()}});
        throw:{type_error, #diagnostic{unknown_name = Name, help = Help} = Diagnostic} ->
            %% report §11.5, §4.2: an unknown name before a field's
            %% selection, that with its first letter in uppercase makes a
            %% qualified name that names something here, was meant as a
            %% module's; one the check was given no module of is left to
            %% the build, which reads the roots. Such a name is a
            %% namespace's and no constructor's, so the help that writes a
            %% constructor (lowercase_constructor_help/4) is none here,
            %% `path.join` meaning `Path.join` beside the prelude's `Path`
            case Help =:= undefined
                 orelse Help =:= lowercase_constructor_help(Span, [], Name, Env) of
                true ->
                    Capital = capitalized(Name),
                    Hinted = case names_something(Capital, Field, Env) of
                                 true ->
                                     Diagnostic#diagnostic{
                                       help = "a module's name begins with an uppercase"
                                              " letter, `" ++ Capital ++ "."
                                              ++ atom_to_list(Field) ++ "`"};
                                 false ->
                                     Diagnostic#diagnostic{help = undefined,
                                                           lowercase_module = {Capital, Field}}
                             end,
                    throw({type_error, Hinted});
                false ->
                    throw({type_error, Diagnostic})
            end
    end;
selection_operand(Operand, _Field, Env) ->
    infer(Operand, Env).

%% Whether Module.Field, Module a namespace's text, names a function or a
%% binding here, a member of a type of Module's among none.
names_something(Module, Field, #env{globals = Globals}) ->
    try
        QualifiedName = [list_to_existing_atom(Segment)
                         || Segment <- string:split(Module, ".", all)] ++ [Field],
        is_map_key(QualifiedName, Globals)
    catch
        error:badarg -> false
    end.

%% This module's own value, a name the module declares; no expression names
%% a member (§4.5).
local_global(QualifiedName, Env) ->
    Env1 = demand(QualifiedName, Env),
    Referent = #own_declaration{member_of = undefined, name = lists:last(QualifiedName)},
    {maps:get(QualifiedName, Env1#env.globals), Referent, Env1}.

%% Report §11.2: a declaration of an earlier input, another module.
session_global(QualifiedName, Name, Env) ->
    Env1 = demand(QualifiedName, Env),
    {maps:get(QualifiedName, Env1#env.globals),
     qualified_referent(lists:droplast(QualifiedName), Name, Env1), Env1}.

lookup_global(Span, Namespace, Name, #env{globals = Globals} = Env) ->
    QualifiedName = Namespace ++ [Name],
    case Globals of
        #{QualifiedName := Scheme} ->
            Referent = case lookup_type(QualifiedName, Env) =:= undefined
                            andalso lists:keymember(QualifiedName, 1, ern_prelude:values()) of
                           true -> {prelude, QualifiedName};
                           false -> qualified_referent(Namespace, Name, Env)
                       end,
            {Scheme, Referent, Env};
        _ ->
            unknown_value(Span, QualifiedName, Env)
    end.

%% Report §4.2, §11.5: a qualified name nothing declares is unknown, its
%% namespace one the shell may offer to load; a private function or binding
%% of another module, whose interface carries it (§11.1), is refused as
%% private, as a private type is (unknown_type/3).
-spec unknown_value(ern_diagnostic:span(), [atom()], env()) -> no_return().
unknown_value(Span, QualifiedName, #env{private_values = PrivateValues} = Env) ->
    case PrivateValues of
        #{QualifiedName := {Kind, Module}} ->
            %% a derived `compare` is a function no name reaches; report
            %% §11.5: a foreign function is exported as a foreign
            %% declaration
            {Keyword, Word} = case {Kind, identity(QualifiedName, Env)} of
                                  {binding, _} -> {"let", "binding"};
                                  {_, foreign} -> {"foreign fn", "function"};
                                  _ -> {"fn", "function"}
                              end,
            fail(Span, 'private-name', [ern_namespace:text(QualifiedName), " is a ", Word, " ",
                        ern_namespace:text(Module), " keeps private"], [],
                 export_help(Keyword, QualifiedName, Module));
        _ ->
            unknown(Span, "name", QualifiedName, Env)
    end.

%% Report §4.2, §11.2: the declaration a qualified name names, the value
%% Name of the module Namespace, `M.T.f` the module M.T's f, a member's
%% qualified name being no value's (Appendix H).
qualified_referent(Namespace, Name, #env{namespace = Namespace}) ->
    #own_declaration{member_of = undefined, name = Name};
qualified_referent(Namespace, Name, _Env) ->
    #remote_declaration{namespace = Namespace, member_of = undefined, name = Name}.

%% A constructor as a name written at Span, `C` or `M.C`, names it (report
%% §4.2, §4.4): the error for one unknown or not visible here is thrown.
-spec lookup_constructor(ern_diagnostic:span(), [atom()], atom(), env()) ->
          #constructor_info{}.
lookup_constructor(Span, Namespace, Name, Env) ->
    lookup_constructor(Span, Namespace, Name, pattern, Env).

%% The same, Site where the constructor stands, for the help of one
%% unknown (unknown_plain_constructor/4): `whole`, the whole pattern of a
%% block's `let`, a `<-` or a parameter, without arguments; `{expression,
%% Args}`, a construction with its arguments; and `pattern` anywhere else.
-spec lookup_constructor(ern_diagnostic:span(), [atom()], atom(),
                         whole | {expression, term()} | pattern, env()) ->
          #constructor_info{}.
lookup_constructor(Span, [], Name, Site,
                   #env{local_constructors = LocalConstructors,
                        constructors = Constructors} = Env) ->
    case LocalConstructors of
        #{Name := QualifiedName} -> maps:get(QualifiedName, Constructors);
        _ ->
            case session_name(constructors, Name, Env) of
                {ok, QualifiedName} -> session_constructor(Span, QualifiedName, Env);
                error ->
                    case Constructors of
                        #{[Name] := ConstructorInfo} -> ConstructorInfo;
                        _ -> unknown_plain_constructor(Span, Name, Site, Env)
                    end
            end
    end;
lookup_constructor(Span, ['Prelude'], Name, _Site, #env{constructors = Constructors} = Env) ->
    %% report §4.2: `Prelude.C` is the prelude's C, where the module hides it
    case Constructors of
        #{[Name] := ConstructorInfo} ->
            hidden(Span, [Name], is_prelude_hidden("constructor", Name, Env)),
            ConstructorInfo;
        _ ->
            unknown_constructor(Span, ['Prelude', Name], Env)
    end;
lookup_constructor(Span, ['Prelude' | _] = Namespace, Name, _Site, _Env) ->
    prelude_one(Span, Namespace, Name);
lookup_constructor(Span, Namespace, Name, _Site,
                   #env{constructors = Constructors, types = Types,
                        local_types = LocalTypes} = Env) ->
    ernest_qualified(Span, "constructor", Namespace, Name, Env),
    QualifiedName = Namespace ++ [Name],
    case Constructors of
        #{QualifiedName := ConstructorInfo} ->
            #constructor_info{type_qualified_name = TypeQualifiedName} = ConstructorInfo,
            %% report §4.4: an abstract type's constructor is its module's alone
            Local = maps:get(lists:last(TypeQualifiedName), LocalTypes, undefined),
            IsLocal = Local =:= TypeQualifiedName,
            case Types of
                #{TypeQualifiedName := #type_info{abstract = true}} when not IsLocal ->
                    fail(Span, 'abstract-constructor',
                         ern_namespace:text(QualifiedName)
                         ++ " is the constructor of an abstract type and is not visible"
                         " outside its module");
                _ -> ConstructorInfo
            end;
        _ -> unknown_constructor(Span, QualifiedName, Env)
    end.

%% Report §4.2, §11.5: a qualified constructor nothing declares is unknown,
%% its namespace one the shell may offer to load; one of a type another
%% module keeps private, which that module's interface carries (§11.1), is
%% refused as the private type's, as the type itself is (unknown_type/3).
-spec unknown_constructor(ern_diagnostic:span(), [atom()], env()) -> no_return().
unknown_constructor(Span, QualifiedName, #env{private_types = PrivateTypes,
                                               private_names = PrivateNames} = Env) ->
    Named = case PrivateNames of
                #{{constructor, QualifiedName} := Of} -> [Of];
                _ -> []
            end,
    case Named ++ [TypeQualifiedName
                   || TypeQualifiedName := #type_info{constructors = Constructors} <- PrivateTypes,
                      lists:keymember(QualifiedName, #constructor_info.qualified_name,
                                      Constructors)] of
        [TypeQualifiedName | _] ->
            Module = lists:droplast(TypeQualifiedName),
            fail(Span, 'private-name',
                 ern_namespace:text(QualifiedName) ++ " is a constructor of "
                 ++ ern_namespace:text(TypeQualifiedName) ++ ", a type "
                 ++ ern_namespace:text(Module) ++ " keeps private", [],
                 export_help("type", TypeQualifiedName, Module));
        [] ->
            Namespace = lists:droplast(QualifiedName),
            Kind = case Namespace =:= Env#env.namespace of
                       true -> declared;
                       false -> other
                   end,
            TypeQualifiedName = keyed_namespace(Namespace) ++ [lists:last(QualifiedName)],
            Written = ern_namespace:text(QualifiedName),
            Help = case no_constructor_help(Written, {Kind, TypeQualifiedName}, Env) of
                       undefined ->
                           alias_constructor_help(Written,
                                                  maps:get(TypeQualifiedName, Env#env.aliases,
                                                           none), Env);
                       NoConstructor ->
                           NoConstructor
                   end,
            case Help of
                undefined -> unknown(Span, "constructor", QualifiedName, Env);
                Help -> fail(Span, 'unknown-name',
                             "unknown constructor " ++ ern_namespace:text(QualifiedName), [],
                             Help)
            end
    end.

%% Report §3.5, §11.5: the help of an unknown constructor whose name, as
%% the message writes it, Written, names a type with no constructor, given
%% with `declared` where the module or the session declares the type and
%% `other` where it does not (named_type/2): a declared one has the help
%% that writes a type of one value, and any other, the prelude's Never
%% among them, the help that says it has none; undefined where the name
%% names no such type.
no_constructor_help(Written, {Kind, TypeQualifiedName}, #env{types = Types} = Env) ->
    case is_map_key(TypeQualifiedName, Types)
         andalso is_no_constructor({tcon, TypeQualifiedName, []}, Env) of
        true when Kind =:= declared ->
            Name = atom_to_list(lists:last(TypeQualifiedName)),
            Written ++ " is a type with no constructor; a type of one value is declared `type "
                ++ Name ++ " = " ++ Name ++ "`";
        true ->
            Written ++ " is a type with no constructor, and has no value";
        false ->
            undefined
    end;
no_constructor_help(_Written, none, _Env) ->
    undefined.

%% Report §4.2, §11.2: the type a name written alone names, the module's
%% own hiding the session's and the session's the prelude's, `declared`
%% for the module's or the session's and `other` for the prelude's; none
%% where it names no type.
named_type(Name, #env{local_types = LocalTypes, types = Types} = Env) ->
    case LocalTypes of
        #{Name := QualifiedName} ->
            {declared, QualifiedName};
        _ ->
            case session_name(types, Name, Env) of
                {ok, QualifiedName} -> {declared, QualifiedName};
                error when is_map_key([Name], Types) -> {other, [Name]};
                error -> none
            end
    end.

%% Report §4.2, §11.5: a plain constructor nothing declares is unknown,
%% with the help that writes it qualified where exactly one type in scope,
%% the prelude's, the standard library's or a module's the module names,
%% has a constructor of its name that another module can write: one of an
%% abstract type is its module's alone (§4.4), and a namespace that holds
%% a `$`, a previous version's or the session's (§11.2), is written by no
%% source.
%%
%% Report §11.5, §2.3: a constructor with a help of its own name has that
%% help (named_help/2). One that stands where Site says a name was meant,
%% the whole pattern of a block's `let`, a `<-` or a parameter, or a
%% construction without arguments where a local of its name with its first
%% letter in lowercase is in scope, has the help that writes that name,
%% where it is no reserved word, in place of the help that writes a
%% constructor qualified. Report §3.5: where none of these stands, a name
%% of a type with no constructor has the help that says so
%% (no_constructor_help/3), and report §3.12: the name of an alias the
%% help that says what it names (alias_constructor_help/3). Report §11.5:
%% where none of these stands either, the help names the nearest of the
%% constructors a name written unqualified may name (plain_names/2).
-spec unknown_plain_constructor(ern_diagnostic:span(), atom(),
                                whole | {expression, term()} | pattern, env()) -> no_return().
unknown_plain_constructor(Span, Name, Site, #env{constructors = Constructors, types = Types,
                                                 locals = Locals} = Env) ->
    Writable = [QualifiedName
                || [_, _ | _] = QualifiedName := #constructor_info{type_qualified_name = Type}
                       <- Constructors,
                   lists:last(QualifiedName) =:= Name,
                   not (maps:get(Type, Types))#type_info.abstract,
                   not lists:any(fun(Segment) -> lists:member($$, atom_to_list(Segment)) end,
                                 QualifiedName)],
    Lowercase = lowercase_name(Name),
    IsNamed = Lowercase =/= none
        andalso case Site of
                    whole -> true;
                    {expression, none} -> is_local_named(Lowercase, Locals);
                    _ -> false
                end,
    Help = case {named_help("constructor", [Name]), Writable} of
               {undefined, _} when IsNamed ->
                   "a value's name begins with a lowercase letter, `" ++ Lowercase ++ "`";
               {undefined, [QualifiedName]} ->
                   "write `" ++ ern_namespace:text(QualifiedName) ++ "`";
               {undefined, _} ->
                   case no_constructor_help(atom_to_list(Name), named_type(Name, Env), Env) of
                       undefined ->
                           Alias = case own_alias(Name, Env) of
                                       {ok, AliasInfo} -> AliasInfo;
                                       error -> none
                                   end,
                           case alias_constructor_help(atom_to_list(Name), Alias, Env) of
                               undefined ->
                                   plain_nearest_help(Name, plain_names(constructors, Env));
                               AliasHelp ->
                                   AliasHelp
                           end;
                       NoConstructor ->
                           NoConstructor
                   end;
               {Named, _} ->
                   Named
           end,
    fail(Span, 'unknown-name', "unknown constructor " ++ atom_to_list(Name), [], Help).

%% Report §3.12, §11.5: an alias's name is no constructor, and the help of
%% one written as a value or a pattern, Written as the message writes it,
%% says what the alias names, its parameters' variables under their
%% declared names; undefined where the name names no alias, or one whose
%% declaration has an error.
alias_constructor_help(Written, #alias_info{params = Params, param_names = Names, body = Body},
                       #env{type_state = TypeState}) when Body =/= failed ->
    Ids = [Id || {tvar, Id} <- Params],
    Scheme = #scheme{quantified = [{Id, []} || Id <- Ids], type = Body,
                     names = maps:from_list(lists:zip(Ids, Names))},
    Written ++ " is an alias of " ++ ern_types:format_scheme(Scheme, TypeState)
        ++ ", and has no constructor";
alias_constructor_help(_, _, _) ->
    undefined.

%% Report §11.5: the help an unknown name of What's kind has by the name
%% alone, QualifiedName as it resolved, in place of any other: another
%% language's name for what Ernest writes otherwise; undefined for any
%% other. `Ok` and `Error` are a result's constructors there (§9.3),
%% `True` and `False` a Bool's values (§3.1), `Nil` `Unit` or an empty list
%% (§3.1, §3.2), `take` a text's or the bytes' first part (Appendix E.5,
%% E.20), `takeWhile` and `dropWhile` a list's prefix or the rest (E.2),
%% `flatten` and `concat` a list of lists joined, a composition the
%% library leaves out (E.0), a bare `show` a value as the language writes
%% it (E.1), a bare `todo` or `panic` a fault (§7.3), and `Process.send` a
%% send (§6.2). No program's module is `String`, `Bytes`, `List` or
%% `Process`, each a taken namespace (§4.2), so a name qualified by one is
%% the standard library's.
-spec named_help(string(), [atom()]) -> string() | undefined.
named_help("constructor", [Either]) when Either =:= 'Ok'; Either =:= 'Error' ->
    "Either's constructors are `Right` for a result and `Left` for an error";
named_help("constructor", [Bool]) when Bool =:= 'True'; Bool =:= 'False' ->
    "a Bool is written `true` or `false`";
named_help("constructor", ['Nil']) ->
    "there is no `Nil`: the value that says nothing is `Unit`, and an empty list is `[]`";
named_help("name", ['String', take]) ->
    "String has no take: `String.slice(text, 0, count)` is the first count graphemes";
named_help("name", ['Bytes', take]) ->
    "Bytes has no take: `Bytes.slice(bytes, 0, count)` is the first count octets";
named_help("name", ['List', Name]) when Name =:= takeWhile; Name =:= dropWhile ->
    "List has no " ++ atom_to_list(Name)
        ++ ": `List.splitWhile(list, test)` answers the prefix and the rest";
named_help("name", ['List', Name]) when Name =:= flatten; Name =:= concat ->
    "`List.flatMap(xss, fn(xs) = xs)` joins a list of lists, and `xs <> ys` two lists";
named_help("name", [show]) ->
    "a value as Ernest writes it is `Io.show`";
named_help("name", [Fault]) when Fault =:= todo; Fault =:= panic ->
    "a fault is written `fault(\"...\")`";
named_help("name", ['Process', send]) ->
    send_help();
named_help(_What, _QualifiedName) ->
    undefined.

send_help() ->
    "a send is written `send(address, message)`".

%% Report §11.5, Appendix E.0's shape rule 2: Diagnostic, the refusal of
%% the name `length` unknown under a namespace, with the help that names
%% the namespace's `size` in place of any other, the namespace as the
%% source writes it, where the namespace exports one; as it is otherwise.
length_helped(#diagnostic{unknown_namespace = Namespace} = Diagnostic,
              #e_var{written = Written}, Env) ->
    case lists:member(size, candidates("name", Namespace, Env)) of
        true ->
            Text = ern_namespace:text(Written),
            Diagnostic#diagnostic{help = Text ++ " has no length: `" ++ Text ++ ".size` counts"};
        false ->
            Diagnostic
    end.

%% Report §11.5, Appendix E.0's shape rule 3: Diagnostic, the refusal of an
%% unknown name that names a conversion where the rule does not place it,
%% with the help that names the conversion in place of the nearest name's,
%% giving way where that one does, and beginning no help under a `use` as
%% the nearest name's does. Of `T.fromX` or `T.ofX`, where the namespace X
%% exports `toT`, or of `T.parse`, where `String` does, it is the
%% conversion the rule places in its argument's module, ``the conversion
%% from String to Int is `String.toInt` `` for `Int.parse`; of `X.toT`,
%% where the namespace T exports `fromX`, the one it places in the type
%% built, ``the conversion from Option to Either is `Either.fromOption` ``
%% for `Option.toEither`.
%%
%% The namespace the name is written under is T or X whole, as the source
%% writes it, and its last segment names the function; the other is the
%% one segment the name writes, and the function is in its shortest form.
%% The namespace that exports it is looked for among the namespaces of the
%% standard library and those the module or the session names, whose
%% interfaces the environment holds, as the one whose shortest form where
%% the error stands is that segment. Any other is as it is.
conversion_helped(Diagnostic, #e_var{written = [_ | _] = Written, name = Name}, Env) ->
    Text = ern_namespace:text(Written),
    Last = atom_to_list(lists:last(Written)),
    case conversion_named(atom_to_list(Name)) of
        {from, Source} ->
            conversion_helped(Diagnostic, Source, Text, conversion(Source, "to" ++ Last, Env));
        {to, Built} ->
            conversion_helped(Diagnostic, Text, Built, conversion(Built, "from" ++ Last, Env));
        none ->
            Diagnostic
    end;
conversion_helped(Diagnostic, _Expr, _Env) ->
    Diagnostic.

%% Diagnostic with the help that names Code, the conversion from From to
%% To, in place of the nearest name's; as it is where there is none.
conversion_helped(Diagnostic, From, To, {ok, Code}) ->
    Diagnostic#diagnostic{nearest_help = "the conversion from " ++ From ++ " to " ++ To
                                         ++ " is `" ++ Code ++ "`",
                          near_name_help = undefined};
conversion_helped(Diagnostic, _From, _To, none) ->
    Diagnostic.

%% The function Conversion of the namespace Segment names where the error
%% stands, as code there writes it, or none where it exports none.
conversion(Segment, Conversion, #env{modules = Modules, type_state = TypeState} = Env) ->
    case [ern_namespace:text(code_name("name", Module, Function, Env))
          || Module <- maps:keys(Modules), atom_to_list(lists:last(Module)) =:= Segment,
             Function <- candidates("name", Module, Env), atom_to_list(Function) =:= Conversion,
             ern_types:code_namespace(Module, TypeState) =:= [lists:last(Module)]] of
        [Code | _] -> {ok, Code};
        [] -> none
    end.

%% The namespace other than its own that a conversion's name names, as
%% text, and whether the conversion is from it or to it: from X of `fromX`
%% and of `ofX`, from `String` of `parse`, and to T of `toT`.
conversion_named("parse") -> {from, "String"};
conversion_named("from" ++ Source) when Source =/= [] -> {from, Source};
conversion_named("of" ++ Source) when Source =/= [] -> {from, Source};
conversion_named("to" ++ Built) when Built =/= [] -> {to, Built};
conversion_named(_) -> none.

%% Report §11.5: the help of an unknown name Name under Namespace, `[]` for
%% one unqualified, that with its first letter in uppercase is a
%% constructor visible where it stands, `Counter.inc` beside `Counter.Inc`:
%% the constructor as code there writes it; undefined for any other, a name
%% that so is a type and no constructor among them. Visible is what a
%% construction written there names (lookup_constructor/4), and a name no
%% atom spells names no constructor.
lowercase_constructor_help(Span, Namespace, Name, Env) ->
    try lookup_constructor(Span, Namespace, list_to_existing_atom(capitalized(Name)), Env) of
        ConstructorInfo -> "the constructor is `" ++ constructor_code(ConstructorInfo, Env) ++ "`"
    catch
        error:badarg -> undefined;
        throw:{type_error, _} -> undefined
    end.

%% A name with its first letter in uppercase, as text: `Inc` of `inc`.
capitalized(Name) ->
    [First | Rest] = atom_to_list(Name),
    [string:to_upper(First) | Rest].

%% Report §2.3: a type name with its first letter in lowercase, where that
%% makes a name and no reserved word, `total` of `Total`; none where not.
lowercase_name(Name) ->
    [First | Rest] = atom_to_list(Name),
    Lower = [First - $A + $a | Rest],
    case ern_lexer:tokenize(Lower, [no_new_names]) of
        {ok, [{ident, _, _}, {eof, _}]} -> Lower;
        _ -> none
    end.

%% Whether a local of the name Text is in scope: a name no atom spells
%% names no local.
is_local_named(Text, Locals) ->
    try is_map_key(list_to_existing_atom(Text), Locals)
    catch error:badarg -> false
    end.

%% A constructor by its qualified name, one a checked pattern or a type's
%% own list of constructors gave, so known and not a name to resolve.
-spec constructor_info([atom()], env()) -> #constructor_info{}.
constructor_info(QualifiedName, #env{constructors = Constructors}) ->
    maps:get(QualifiedName, Constructors).

%%
%% Abstract types (report §4.4)
%%

%% An abstract type hides its constructors from every other module, so one
%% the module keeps private hides nothing.
check_abstract(Declarations) ->
    [#diagnostic{span = abstract_word(ern_diagnostic:span(Span)), code = 'private-abstract-type',
                 message = atom_to_list(Name) ++ " is an abstract type the module keeps"
                           " private, which hides its constructors from no module",
                 help = "export it, or declare it `type`"}
     || #abstract_declaration{export = false, span = Span,
                              declaration = #type_declaration{name = Name}} <- Declarations].

%% The word `abstract`, where the declaration begins.
abstract_word({Line, Column, _}) -> {Line, Column, {Line, Column + length("abstract")}}.

%%
%% Interface
%%

interface_of(Declarations, #env{namespace = Namespace, types = Types, globals = Globals} = Env) ->
    ExportedTypes = maps:from_list([{QualifiedName, maps:get(QualifiedName, Types)}
                                    || Declaration <- Declarations,
                                       {true, QualifiedName} <- [exported_type(Declaration, Env)]]),
    ExportedValues = maps:from_list([{QualifiedName, maps:get(QualifiedName, Globals)}
                                     || Declaration <- Declarations,
                                        {true, QualifiedName}
                                            <- [exported_value(Declaration, Env)]]),
    %% report §4.6: a `let` is a value, and the emitter reaches it through
    %% its getter even where its type is a function
    Lets = [QualifiedName || #let_declaration{} = Declaration <- Declarations,
                             {true, QualifiedName} <- [exported_value(Declaration, Env)]],
    Derived = [Name || #type_declaration{name = Name, derives = {compare, _}}
                           <- declared_types(Declarations)],
    %% report §3.12, §11.1: an exported alias with its expansion, which
    %% names no alias
    ExportedAliases = maps:from_list([{QualifiedName, maps:get(QualifiedName, Env#env.aliases)}
                                      || #alias_declaration{export = true, name = Name}
                                             <- Declarations,
                                         QualifiedName <- [Namespace ++ [Name]]]),
    PrivateTypes = private_types(ExportedTypes, ExportedValues, ExportedAliases, Env),
    #interface{namespace = Namespace, types = ExportedTypes, values = ExportedValues, lets = Lets,
               private_types = PrivateTypes,
               private_values = maps:from_list(lists:append([private_value(Declaration, Derived,
                                                                           Env)
                                                             || Declaration <- Declarations])),
               params = maps:with(maps:keys(ExportedValues), Env#env.declared_params),
               aliases = ExportedAliases,
               private_names = private_names(Declarations, PrivateTypes, Env)}.

%% Report §11.1, §11.5: the names of the module's private types and aliases
%% its interface does not carry, and of the constructors of each private
%% type it does not carry whole, a type it carries in private_types/4
%% among them, whose constructors are its module's alone; by these a
%% dependent and the prompt refuse such a name as private.
private_names(Declarations, PrivateTypes, #env{namespace = Namespace, types = Types}) ->
    Private = [Namespace ++ [Name]
               || Declaration <- Declarations,
                  {false, Name} <- [type_exported(Declaration)]],
    Foreign = [Namespace ++ [Name]
               || #foreign_type_declaration{export = false, name = Name} <- Declarations],
    maps:from_list(
      [{{type, QualifiedName}, case lists:member(QualifiedName, Foreign) of
                                   true -> foreign;
                                   false -> type
                               end}
       || QualifiedName <- Private, not is_map_key(QualifiedName, PrivateTypes)]
      ++ [{{constructor, ConstructorName}, QualifiedName}
          || QualifiedName <- Private,
             #type_info{constructors = Constructors} <- [maps:get(QualifiedName, Types, undefined)],
             #constructor_info{qualified_name = ConstructorName} <- Constructors]
      ++ [{{type, Namespace ++ [Name]}, alias} || #alias_declaration{export = false, name = Name}
                                                     <- Declarations]).

%% Whether a type's declaration exports it, and its name; none for any
%% other declaration.
type_exported(#type_declaration{export = Export, name = Name}) -> {Export, Name};
type_exported(#abstract_declaration{export = Export,
                                     declaration = #type_declaration{name = Name}}) ->
    {Export, Name};
type_exported(#foreign_type_declaration{export = Export, name = Name}) -> {Export, Name};
type_exported(_) -> none.

%% Report §11.5: the names the module's own functions' declarations give
%% their parameters, by qualified name, as §11.4 names them (param_names/1).
declared_params(Declarations, Env) ->
    maps:from_list([{value_qualified_name(Env, MemberOf, Name), param_names(Params)}
                    || Declaration <- Declarations,
                       {MemberOf, Name, Params} <- [function_params(Declaration)]]).

function_params(#fn_declaration{member_of = MemberOf, name = Name, params = Params}) ->
    {MemberOf, Name, Params};
function_params(#foreign_fn_declaration{member_of = MemberOf, name = Name, params = Params}) ->
    {MemberOf, Name, Params};
function_params(_) ->
    none.

%% Report §11.5: the module's own top-level functions' and types'
%% declarations as written, by qualified name, a `fn`'s and a `foreign
%% fn`'s; an abstract type's is the type's declaration it holds.
own_declarations(Declarations, Env) ->
    maps:from_list([{value_qualified_name(Env, MemberOf, Name), Declaration}
                    || Declaration <- Declarations,
                       {MemberOf, Name, _} <- [function_params(Declaration)]]
                   ++ [{Env#env.namespace ++ [Name], Declaration}
                       || Declared <- Declarations,
                          #type_declaration{name = Name} = Declaration
                              <- [type_declared(Declared)]]).

type_declared(#abstract_declaration{declaration = Declaration}) -> Declaration;
type_declared(Declaration) -> Declaration.

%% Report §11.4, §5.10: a parameter's name as written, one written as a
%% pattern by the name its `as` gives the whole, and `_` where it has none,
%% which the help of a call short of arguments names (§11.5) and a page, a
%% member's form and the documentation chunk write (ern_docs). Parentheses
%% make no node, so `(Set(list) as set)` is the `as` itself.
-spec param_names([#param{}]) -> [atom()].
param_names(Params) ->
    [case Pattern of
         #p_var{name = Name} -> Name;
         #p_as{name = Name} -> Name;
         _ -> '_'
     end || #param{pattern = Pattern} <- Params].

%% Report §11.1, §11.5: a private function or binding, whose form the
%% compiled form carries, by its qualified name and its kind, so that a
%% dependent or the shell's prompt naming it is refused as private.
private_value(#fn_declaration{export = false, member_of = MemberOf, name = Name}, Derived,
              Env) ->
    Kind = case Name =:= compare andalso lists:member(MemberOf, Derived) of
               true -> derived;
               false -> function
           end,
    [{value_qualified_name(Env, MemberOf, Name), {Kind, Env#env.namespace}}];
private_value(#foreign_fn_declaration{export = false, member_of = MemberOf, name = Name},
              _Derived, Env) ->
    [{value_qualified_name(Env, MemberOf, Name), {function, Env#env.namespace}}];
private_value(#let_declaration{export = false, name = Name}, _Derived, Env) ->
    [{value_qualified_name(Env, undefined, Name), {binding, Env#env.namespace}}];
private_value(_, _, _) ->
    [].

%% Report §4.2, §8.4, §11.1: the module's private types an exported
%% declaration names, and those theirs name, which a dependent describes a
%% value of by and cannot name: a type an exported abstract type's fields
%% name, and a mailbox type, wherever an arrow's effect in an exported
%% value's type or in an exported type's field names it, since a spawn of
%% the function makes an address of it (§6.2).
private_types(ExportedTypes, ExportedValues, ExportedAliases,
              #env{local_types = LocalTypes, types = Types} = Env) ->
    OwnTypes = maps:values(LocalTypes),
    Private = fun(QualifiedName) ->
                  lists:member(QualifiedName, OwnTypes)
                      andalso not is_map_key(QualifiedName, ExportedTypes)
              end,
    Named = lists:append([tcons(scheme_type(Scheme, Env), among)
                          || Scheme <- maps:values(ExportedValues)]
                         ++ [constructor_tcons(TypeInfo, Env, among)
                             || TypeInfo <- maps:values(ExportedTypes)]
                         ++ [tcons(Body, among)
                             || #alias_info{body = Body} <- maps:values(ExportedAliases)]),
    reached_private(Named, Private, Types, Env, #{}).

reached_private([], _Private, _Types, _Env, Acc) ->
    Acc;
reached_private([QualifiedName | Rest], Private, Types, Env, Acc) ->
    case Private(QualifiedName) andalso not is_map_key(QualifiedName, Acc) of
        true ->
            TypeInfo = maps:get(QualifiedName, Types),
            reached_private(constructor_tcons(TypeInfo, Env, among) ++ Rest, Private, Types, Env,
                            Acc#{QualifiedName => TypeInfo});
        false ->
            reached_private(Rest, Private, Types, Env, Acc)
    end.

%% Report §4.2: an exported declaration is made of the types that cross the
%% boundary with it. A private type in an exported signature would leave a
%% dependent module holding a value it cannot build or lay out; a type whose
%% values cross but whose constructors do not is an abstract type (§4.4).
%% A function's effect names no value and is not part of this.
check_exports(Declarations,
              #env{local_types = LocalTypes, globals = Globals, types = Types} = Env) ->
    Exported = [QualifiedName || Declaration <- Declarations,
                                 {true, QualifiedName} <- [exported_type(Declaration, Env)]],
    OwnTypes = maps:values(LocalTypes),
    Private = fun(QualifiedName) ->
                  lists:member(QualifiedName, OwnTypes)
                      andalso not lists:member(QualifiedName, Exported)
              end,
    lists:append([[private_type_diagnostic(Declaration, Type, Types)
                   || Type <- lists:usort(named_types(Declaration, Globals, Types, Env)),
                      Private(Type)]
                  || Declaration <- Declarations]).

%% The types an exported declaration names, which cross the boundary with
%% it; an exported alias's, those of its expansion (report §3.12, §4.2).
named_types(#alias_declaration{export = true, name = Name}, _Globals, _Types,
            #env{namespace = Namespace, aliases = Aliases}) ->
    case maps:get(Namespace ++ [Name], Aliases) of
        #alias_info{body = failed} -> [];
        #alias_info{body = Body} -> tcons(Body, aside)
    end;
named_types(Declaration, Globals, Types, Env) ->
    case {exported_value(Declaration, Env), exported_type(Declaration, Env)} of
        {{true, QualifiedName}, _} ->
            tcons(scheme_type(maps:get(QualifiedName, Globals, undefined), Env), aside);
        %% report §4.2: an abstract type's constructors do not cross, so its
        %% fields may name a private type
        {false, {true, _}} when is_record(Declaration, abstract_declaration) ->
            [];
        {false, {true, TypeQualifiedName}} ->
            constructor_tcons(maps:get(TypeQualifiedName, Types, undefined), Env, aside);
        {false, false} ->
            []
    end.

%% Report §4.2, §4.4, §11.5: the help exports the type, or, where it is a
%% declared type with constructors, exports it abstract, which keeps them;
%% an abstract type is exported (§4.4), so both fixes export it. A type
%% with no constructor has none to keep (§3.5).
private_type_diagnostic(Declaration, QualifiedName, Types) ->
    Text = atom_to_list(lists:last(QualifiedName)),
    Help = case maps:get(QualifiedName, Types) of
               #type_info{foreign = true} -> "export " ++ Text;
               #type_info{constructors = []} -> "export " ++ Text;
               #type_info{} -> "export " ++ Text ++ ", or export it as `export abstract type "
                               ++ Text ++ "` so that its constructors stay private"
           end,
    #diagnostic{span = ern_diagnostic:span(ern_ast:span(Declaration)),
                code = 'exposed-private-type',
                message = declared_text(Declaration) ++ " is exported and its type names "
                          ++ Text ++ ", which this module keeps private",
                help = Help}.

declared_text(#type_declaration{name = Name}) -> atom_to_list(Name);
declared_text(#abstract_declaration{declaration = #type_declaration{name = Name}}) ->
    atom_to_list(Name);
declared_text(#foreign_type_declaration{name = Name}) -> atom_to_list(Name);
declared_text(#alias_declaration{name = Name}) -> atom_to_list(Name);
declared_text(Declaration) -> declaration_name(Declaration).

scheme_type(#scheme{type = Type}, Env) -> resolve_type(Type, Env);
scheme_type(_, _) -> none.

constructor_tcons(#type_info{constructors = Constructors}, Env, Effects) ->
    lists:append([tcons(scheme_type(Scheme, Env), Effects)
                  || #constructor_info{scheme = Scheme} <- Constructors]);
constructor_tcons(_, _, _) ->
    [].

%% The type constructors a type names, its arrows' effects aside, the
%% types its values hold, or among them, the types a value of it may lead
%% a dependent to describe: a spawn of a function makes an address of its
%% mailbox type (report §6.2, §8.4).
tcons({tcon, QualifiedName, Args}, Effects) ->
    [QualifiedName | lists:append([tcons(Arg, Effects) || Arg <- Args])];
tcons({ttuple, Elements}, Effects) ->
    lists:append([tcons(Element, Effects) || Element <- Elements]);
tcons({tfn, Params, _Effect, Result}, aside) ->
    lists:append([tcons(Type, aside) || Type <- Params ++ [Result]]);
tcons({tfn, Params, Effect, Result}, among) ->
    lists:append([tcons(Type, among) || Type <- [Effect | Params] ++ [Result]]);
tcons(_, _) ->
    [].

%% The qualified names of the types and values the declarations export.
exported(Declarations, Env) ->
    [QualifiedName || Declaration <- Declarations,
                      {true, QualifiedName} <- [exported_type(Declaration, Env),
                                                exported_alias(Declaration, Env),
                                                exported_value(Declaration, Env)]].

exported_type(#type_declaration{export = true, name = Name}, Env) ->
    {true, Env#env.namespace ++ [Name]};
exported_type(#abstract_declaration{export = true, declaration = #type_declaration{name = Name}},
              Env) ->
    {true, Env#env.namespace ++ [Name]};
exported_type(#foreign_type_declaration{export = true, name = Name}, Env) ->
    {true, Env#env.namespace ++ [Name]};
exported_type(_, _) -> false.

%% Report §3.12: an alias the declaration exports, by its qualified name.
exported_alias(#alias_declaration{export = true, name = Name}, Env) ->
    {true, Env#env.namespace ++ [Name]};
exported_alias(_, _) -> false.

exported_value(#fn_declaration{export = true, member_of = MemberOf, name = Name}, Env) ->
    {true, value_qualified_name(Env, MemberOf, Name)};
exported_value(#let_declaration{export = true, name = Name}, Env) ->
    {true, value_qualified_name(Env, undefined, Name)};
exported_value(#foreign_fn_declaration{export = true, member_of = MemberOf, name = Name}, Env) ->
    {true, value_qualified_name(Env, MemberOf, Name)};
exported_value(_, _) -> false.

%%
%% A name's value, a type resolved, a node's type and a unification (report
%% §3.9, §4.6)
%%

%% Report §4.6, §8.5: a name declared with `let` is a value, whatever its
%% type, and the emitter reaches it through the getter of its module. A
%% name declared with `fn` is a function.
-spec is_value([atom()], env()) -> boolean().
is_value(QualifiedName, #env{lets = Lets}) ->
    maps:is_key(QualifiedName, Lets).

%% A type, or an effect, which may be none, as the substitution makes it.
-spec resolve_type(ern_types:type() | none, env()) -> ern_types:type() | none.
resolve_type(Type, #env{type_state = TypeState}) -> ern_types:substitute(Type, TypeState).

-spec node_type(tuple()) -> ern_types:type().
node_type(Node) ->
    lists:last(tuple_to_list(Node)).

unify_at(Span, Expected, Actual, Env, Rule) ->
    unify_at(Span, Expected, Actual, Env, Rule, undefined).

%% A unification that cannot fail, of a fresh variable or of a type with
%% its own constructor applied to fresh variables: a failure would be the
%% checker's defect and no program's error, so it has no words.
bound(Expected, Actual, #env{type_state = TypeState} = Env) ->
    {ok, TypeState1} = ern_types:unify(Expected, Actual, TypeState),
    Env#env{type_state = TypeState1}.

%%
%% A mismatch: its message and its help (report §3.9, §11.5)
%%

%% Report §11.5: a mismatch is reported at Span, the leaf, with Origin, the
%% span that fixed the expectation, as its label. An annotation variable is
%% rigid (§3.9), so a unification that binds one to a type, or two to one
%% another, is the mismatch.
%% Rule, which the message opens with, may carry its own help line,
%% {help, Text, Help}, as a recursive call's does, the names a pattern
%% binds, {pattern, Text, Bound}, which the types printed do not use and
%% which marks the found type a pattern's (found/1), or
%% the names a callee's declaration gives the variables of its instance,
%% {named, Rule, Named}, under which the types print (callee_signature/4).
%% Rule may stand in {annotated, Rule, Annotated}, the annotation that fixed
%% the expected type, which a help writes before any other where a function
%% that receives is found (annotated_help/5).
unify_at(Span, Expected, Actual, #env{type_state = TypeState, rigid = Rigid} = Env, Rule,
         Origin) ->
    {RuleText, RuleHelp, Taken, Named} = rule_parts(Rule),
    case ern_types:unify(Expected, Actual, TypeState) of
        {ok, TypeState1} ->
            case {rigid_kept(Rigid, TypeState), rigid_kept(Rigid, TypeState1)} of
                {true, false} ->
                    Reason = rigid_reason(Rigid, Expected, Actual, TypeState, TypeState1),
                    Help = case annotated_help(annotated(Rule), Reason, Expected, Actual, Env) of
                               undefined when RuleHelp =:= undefined ->
                                   rigid_help(Rigid, TypeState1);
                               undefined -> RuleHelp;
                               Written -> Written
                           end,
                    {ErrorCode, Message} =
                        unify_message(RuleText, Reason, Expected, Actual, Taken,
                                      ern_types:named_as_declared(Named, TypeState)),
                    fail(Span, ErrorCode, Message, labels(Origin), Help);
                _ ->
                    settle(Span, TypeState, Env#env{type_state = TypeState1})
            end;
        {error, Reason} ->
            Printing = ern_types:named_as_declared(Named, TypeState),
            Help = case annotated_help(annotated(Rule), Reason, Expected, Actual, Env) of
                       undefined when RuleHelp =:= undefined ->
                           mismatch_help(Reason, found(Rule), Expected, Actual, Printing, Env);
                       undefined -> RuleHelp;
                       Written -> Written
                   end,
            {ErrorCode, Message} =
                unify_message(RuleText, Reason, Expected, Actual, Taken, Printing),
            fail(Span, ErrorCode, Message, labels(Origin), Help)
    end.

rule_parts({annotated, Rule, _Annotated}) ->
    rule_parts(Rule);
rule_parts({named, Rule, Named}) ->
    {Text, Help, Taken, _} = rule_parts(Rule),
    {Text, Help, Taken, Named};
rule_parts({help, Text, Help}) -> {Text, Help, [], #{}};
rule_parts({pattern, Text, Bound}) -> {Text, undefined, Bound, #{}};
rule_parts(Text) -> {Text, undefined, [], #{}}.

%% What a mismatch's found type is the type of: a pattern's, where Rule is
%% a pattern's, and else a value's.
found({pattern, _, _}) -> pattern;
found(_) -> value.

%% The annotation that fixed the expected type of Rule's mismatch, where
%% Rule carries it, and else undefined.
annotated({annotated, _Rule, Annotated}) -> Annotated;
annotated(_) -> undefined.

%% Report §11.5: the names a pattern binds, which a type the message prints
%% beside it does not give its variables.
bound_names(Pattern) ->
    [atom_to_list(Name) || {Name, _, _} <- ern_ast:pattern_binders(Pattern)].

%% Whether the rigid variables are still distinct variables.
rigid_kept(Rigid, TypeState) ->
    Resolved = [ern_types:resolve(Variable, TypeState) || {_, Variable} <- Rigid],
    Ids = [Id || {tvar, Id} <- Resolved],
    length(Ids) =:= length(Resolved) andalso length(lists:usort(Ids)) =:= length(Ids).

%% Report §3.9, §11.5: what a unification that bound an annotation's
%% variable forgot, Before and After it: an effect variable bound to none
%% is a function that receives nothing against one that receives, the
%% variable's id kept so that the types print it; any other binding is a
%% mismatch of the two types.
rigid_reason(Rigid, Expected, Actual, Before, After) ->
    case [Variable || {_, Variable} <- Rigid, ern_types:resolve(Variable, After) =:= none] of
        [] ->
            {mismatch, Expected, Actual};
        [Variable | _] ->
            {tvar, Id} = ern_types:resolve(Variable, Before),
            {rigid_mailbox, Id}
    end.

%% Report §3.9, §11.5: an annotation's variable stands for every type, which
%% a unification that bound one to a type, or two to one another, forgot.
rigid_help(Rigid, TypeState) ->
    Resolved = [{Name, ern_types:resolve(Variable, TypeState)} || {Name, Variable} <- Rigid],
    case [{Name, Type} || {Name, Type} <- Resolved, element(1, Type) =/= tvar] of
        [{Name, Type} | _] ->
            "type variable " ++ atom_to_list(Name) ++ " stands for every type a caller may choose,"
            " not for " ++ ern_types:format(Type, TypeState) ++ " alone";
        [] ->
            case [{First, Second} || {First, {tvar, Id}} <- Resolved,
                                     {Second, {tvar, OtherId}} <- Resolved,
                                     Id =:= OtherId, First < Second] of
                [{First, Second} | _] ->
                    "type variables " ++ atom_to_list(First) ++ " and " ++ atom_to_list(Second)
                    ++ " stand for types a caller chooses apart, which may differ";
                [] ->
                    undefined
            end
    end.

%% Report §11.5: a mismatch's help line, the part in which the types
%% differ, or, where they differ whole, the constructor that mends it, or,
%% where Found says the found type is a value's, the `Right` or the `Some`
%% the value is in.
mismatch_help({none_vs_mailbox, _}, _Found, Expected, Actual, TypeState, _Env) ->
    effect_help(Expected, Actual, TypeState);
mismatch_help(Reason, Found, Expected, Actual, TypeState, Env) ->
    case differing_help(Reason, Expected, Actual, TypeState) of
        undefined ->
            case {constructor_help(Reason, Expected, Actual, Env), Found} of
                {undefined, value} -> inside_help(Reason, Expected, Actual, Env);
                {Help, _} -> Help
            end;
        Help ->
            Help
    end.

%% Report §11.5, §3.9: where the types differ inside another type only at
%% a function type's mailbox, which the expected type gives and the found
%% one does not, the help names the first such function type as expected:
%% the found type with each such mailbox put in unifies with the expected.
effect_help(Expected, Actual, TypeState) ->
    Substituted = ern_types:substitute(Expected, TypeState),
    Lost = fun(inside, ExpectedEffect, none) when ExpectedEffect =/= none -> {true, ExpectedEffect};
              (_Depth, _ExpectedEffect, _ActualEffect) -> false
           end,
    case differing_effects(Substituted, ern_types:substitute(Actual, TypeState), Lost, whole) of
        {[First | _], Mended} ->
            case ern_types:unify(Substituted, Mended, TypeState) of
                {ok, _} -> "a function inside another type keeps its effect: give it the type "
                           ++ ern_types:format(First, TypeState);
                {error, _} -> undefined
            end;
        {[], _} ->
            undefined
    end.

%% The function types of the expected type Expected, Depth whole at the top
%% and inside below it, whose mailbox and the found type Actual's at their
%% place Differs tells apart, in order, and Actual with each such mailbox
%% the one Differs gives: Differs(Depth, ExpectedEffect, ActualEffect) is
%% {true, Effect} or false.
differing_effects({tcon, Name, ExpectedArgs}, {tcon, Name, ActualArgs}, Differs, _Depth)
  when length(ExpectedArgs) =:= length(ActualArgs) ->
    {Differing, Mended} = differing_effects_list(ExpectedArgs, ActualArgs, Differs),
    {Differing, {tcon, Name, Mended}};
differing_effects({ttuple, ExpectedElements}, {ttuple, ActualElements}, Differs, _Depth)
  when length(ExpectedElements) =:= length(ActualElements) ->
    {Differing, Mended} = differing_effects_list(ExpectedElements, ActualElements, Differs),
    {Differing, {ttuple, Mended}};
differing_effects({tfn, ExpectedParams, ExpectedEffect, ExpectedResult} = Expected,
                  {tfn, ActualParams, ActualEffect, ActualResult}, Differs, Depth)
  when length(ExpectedParams) =:= length(ActualParams) ->
    {Differing, Mended} = differing_effects_list(ExpectedParams ++ [ExpectedResult],
                                                 ActualParams ++ [ActualResult], Differs),
    {Params, [Result]} = lists:split(length(ActualParams), Mended),
    case Differs(Depth, ExpectedEffect, ActualEffect) of
        {true, Effect} -> {[Expected | Differing], {tfn, Params, Effect, Result}};
        false -> {Differing, {tfn, Params, ActualEffect, Result}}
    end;
differing_effects(_Expected, Actual, _Differs, _Depth) ->
    {[], Actual}.

differing_effects_list(ExpectedParts, ActualParts, Differs) ->
    Pairs = [differing_effects(Expected, Actual, Differs, inside)
             || {Expected, Actual} <- lists:zip(ExpectedParts, ActualParts)],
    {lists:append([Differing || {Differing, _} <- Pairs]), [Mended || {_, Mended} <- Pairs]}.

%% Report §11.5, §3.9: the function types of Expected whose mailbox the
%% found type Actual gives at their place, at the top as inside, where
%% Expected gives none (is_gained/3), and Actual with those mailboxes taken
%% out; the two types substituted.
gained_effects(Expected, Actual, #env{type_state = TypeState} = Env) ->
    Gained = fun(_Depth, ExpectedEffect, ActualEffect) ->
                 is_gained(ExpectedEffect, ActualEffect, Env) andalso {true, none}
             end,
    differing_effects(ern_types:substitute(Expected, TypeState),
                      ern_types:substitute(Actual, TypeState), Gained, whole).

%% Report §3.9: whether a function type receives nothing where it is
%% expected, ExpectedEffect none, and receives where it is found: its
%% mailbox ActualEffect a type, or a variable that none cannot bind or that
%% an annotation keeps rigid.
is_gained(none, ActualEffect, #env{type_state = TypeState, rigid = Rigid})
  when ActualEffect =/= none ->
    case ern_types:unify(none, ActualEffect, TypeState) of
        {ok, TypeState1} -> not rigid_kept(Rigid, TypeState1);
        {error, _} -> true
    end;
is_gained(_ExpectedEffect, _ActualEffect, _Env) ->
    false.

%% Report §11.5: whether Expected and Actual differ only at mailboxes that
%% function types of Actual give and Expected's do not: Actual with those
%% taken out unifies with Expected, binding no annotation's variable.
is_gained_alone(Expected, Actual, #env{type_state = TypeState, rigid = Rigid} = Env) ->
    case gained_effects(Expected, Actual, Env) of
        {[], _} ->
            false;
        {_, Mended} ->
            case ern_types:unify(Expected, Mended, TypeState) of
                {ok, TypeState1} -> rigid_kept(Rigid, TypeState1);
                {error, _} -> false
            end
    end.

%% Report §11.5: where the types differ only at a function type's mailbox,
%% which the found type gives and the expected one does not, the help of a
%% mismatch whose rule carries the annotation that fixed the expected type,
%% Annotated, writes that annotation so that it takes a function that
%% receives (written_help/4); none for any other mismatch, nor where the
%% annotation cannot be so written.
annotated_help(undefined, _Reason, _Expected, _Actual, _Env) ->
    undefined;
annotated_help(Annotated, {Kind, _}, Expected, Actual, Env)
  when Kind =:= none_vs_mailbox; Kind =:= rigid_mailbox ->
    case is_gained_alone(Expected, Actual, Env) of
        true -> written_help(Annotated, Expected, Actual, Env);
        false -> undefined
    end;
annotated_help(_Annotated, _Reason, _Expected, _Actual, _Env) ->
    undefined.

%% Report §11.5: the help that writes the annotation Annotated, a
%% function's parameter, a constructor's field, a `let`'s or a result's,
%% so that it takes a function that receives. A function's result not
%% annotated is not written, since the function's type is then inferred
%% with the parameter's effect.
written_help(#declared_parameter{declaration = Declaration, around = Around, index = Index},
             Expected, Actual, Env) ->
    {Params, Result, Effect} = declared_signature(Declaration),
    Mailbox = case Effect of
                  undefined ->
                      {_, Own} = declaration_key(Declaration),
                      Annotations = [Written || #param{annotation = Written} <- Params],
                      Bound = lists:append([binder_names(Written)
                                            || #param{pattern = Written} <- Params]),
                      mailbox_letter([Own | Around] ++ Bound
                                     ++ named_variables([Result | Annotations]));
                  _ -> Effect
              end,
    #param{pattern = Pattern, annotation = Annotation} = lists:nth(Index, Params),
    Parameter = case {Mailbox, Annotation} of
                    {undefined, _} ->
                        undefined;
                    {_, undefined} ->
                        [];
                    _ ->
                        case gained_annotation(Annotation, Expected, Actual, Mailbox, Env) of
                            undefined -> undefined;
                            Gained -> [ern_parser:pattern_text(Pattern) ++ " : "
                                       ++ ern_ast:type_text(Gained, written)]
                        end
                end,
    Written = case Effect of
                  undefined when Result =/= undefined -> [result_written(Result, Mailbox)];
                  _ -> []
              end,
    case Parameter of
        undefined -> undefined;
        _ -> declaration_help(declaration_name(Declaration), Parameter ++ Written, "take")
    end;
written_help({field, #type_declaration{name = Name, params = Params,
                                        constructors = Constructors}, Annotation},
             Expected, Actual, Env) ->
    Fields = [Field || #constructor{fields = {named, Named}} <- Constructors,
                       #field{name = Field} <- Named],
    case mailbox_letter(Params ++ Fields) of
        undefined ->
            undefined;
        #t_var{name = Letter} = Mailbox ->
            case gained_annotation(Annotation, Expected, Actual, Mailbox, Env) of
                undefined ->
                    undefined;
                Gained ->
                    Written = [constructor_written(Constructor, Annotation, Gained)
                               || Constructor <- Constructors],
                    "`" ++ declared_words(Name, Env) ++ "type " ++ atom_to_list(Name) ++ "("
                        ++ lists:append(lists:join(", ", [atom_to_list(Param)
                                                          || Param <- Params ++ [Letter]]))
                        ++ ") = " ++ lists:append(lists:join(" | ", Written))
                        ++ "` lets it hold a function that receives"
            end
    end;
written_help({'let', Bound, Annotation}, Expected, Actual, Env) ->
    case gained_annotation(Annotation, Expected, Actual, found, Env) of
        undefined -> undefined;
        Gained -> "`" ++ Bound ++ " : " ++ ern_ast:type_text(Gained, written)
                  ++ "` lets it hold a function that receives"
    end;
written_help({result, Function}, Expected, Actual, Env) ->
    {Where, Result, Effect} = result_annotation(Function),
    case gained_annotation(Result, Expected, Actual, found, Env) of
        undefined -> undefined;
        Gained -> declaration_help(Where, [result_written(Gained, Effect)], "answer")
    end.

%% Report §11.5: the words before `type` in the declaration of the
%% module's own type Name, its own `export` and `abstract`.
declared_words(Name, #env{namespace = Namespace, exported = Exported, types = Types}) ->
    QualifiedName = Namespace ++ [Name],
    #{QualifiedName := #type_info{abstract = Abstract}} = Types,
    lists:flatten([["export " || lists:member(QualifiedName, Exported)],
                   ["abstract " || Abstract]]).

%% Where a function's result annotation stands, its declaration or a
%% lambda, with the result and the mailbox type it writes.
result_annotation(#fn_declaration{result_type = Result, effect = Effect} = Declaration) ->
    {declaration_name(Declaration), Result, Effect};
result_annotation(#e_lambda{result_type = Result, effect = Effect}) ->
    {lambda, Result, Effect}.

%% The parameters, the result and the mailbox type a function's
%% declaration writes.
declared_signature(#fn_declaration{params = Params, result_type = Result, effect = Effect}) ->
    {Params, Result, Effect};
declared_signature(#foreign_fn_declaration{params = Params, result_type = Result,
                                           effect = Effect}) ->
    {Params, Result, Effect}.

%% The names of the type variables the annotations under Syntax write.
named_variables(Syntax) ->
    [Name || #t_var{name = Name} <- variable_nodes(Syntax)].

%% Report §11.5: the type variable a help writes for a mailbox type, `e`,
%% or the first letter after it that is not among Named, the names a
%% declaration and those around it write; undefined where every one is.
mailbox_letter(Named) ->
    case [Letter || Letter <- [list_to_atom([Char]) || Char <- lists:seq($e, $z)],
                    not lists:member(Letter, Named)] of
        [Letter | _] -> #t_var{name = Letter};
        [] -> undefined
    end.

%% A function's result as its declaration writes it, with the mailbox type
%% Effect: a function-typed result under a `receiving` in parentheses, so
%% that the `receiving` is the function's (report §3.4).
result_written(Result, undefined) ->
    ": " ++ ern_ast:type_text(Result, written);
result_written(#t_fn{} = Result, Effect) ->
    ": (" ++ ern_ast:type_text(Result, written) ++ ") receiving "
        ++ ern_ast:type_text(Effect, written);
result_written(Result, Effect) ->
    ": " ++ ern_ast:type_text(Result, written) ++ " receiving "
        ++ ern_ast:type_text(Effect, written).

%% The help that names what to write in a function's declaration, or in a
%% lambda, Parts, so that it may Verb a function that receives.
declaration_help(_Where, [], _Verb) ->
    undefined;
declaration_help(Where, [One], Verb) ->
    "`" ++ One ++ "` in " ++ where_text(Where) ++ " lets it " ++ Verb
        ++ " a function that receives";
declaration_help(Where, Parts, Verb) ->
    code_list(Parts) ++ " in " ++ where_text(Where) ++ " let it " ++ Verb
        ++ " a function that receives".

where_text(lambda) -> "the lambda";
where_text(Name) -> Name ++ "'s declaration".

%% A constructor as its type's declaration writes it, its field Annotation
%% written as Gained.
constructor_written(#constructor{name = Name, fields = none}, _Annotation, _Gained) ->
    atom_to_list(Name);
constructor_written(#constructor{name = Name, fields = {positional, Field}}, Annotation,
                    Gained) ->
    atom_to_list(Name) ++ "(" ++ field_written(Field, Annotation, Gained) ++ ")";
constructor_written(#constructor{name = Name, fields = {named, Fields}}, Annotation, Gained) ->
    atom_to_list(Name) ++ "("
        ++ lists:append(lists:join(", ", [atom_to_list(FieldName) ++ " : "
                                          ++ field_written(Field, Annotation, Gained)
                                          || #field{name = FieldName, annotation = Field}
                                                 <- Fields]))
        ++ ")".

field_written(Annotation, Annotation, Gained) -> ern_ast:type_text(Gained, written);
field_written(Field, _Annotation, _Gained) -> ern_ast:type_text(Field, written).

%% Report §11.5: Annotation, the annotation of the expected type Expected,
%% with a `receiving` on each function type in it whose mailbox the found
%% type Actual gives where Expected gives none (is_gained/3): Mailbox, a
%% type as written, or, where it is found, the mailbox type Actual gives
%% there as the message prints it. Undefined where such a function type
%% stands where the annotation does not write it, in an alias's expansion
%% or in what a type variable stands for.
gained_annotation(Annotation, Expected, Actual, Mailbox, #env{type_state = TypeState} = Env) ->
    gained_written(Annotation, ern_types:substitute(Expected, TypeState),
                   ern_types:substitute(Actual, TypeState), Mailbox, Env).

gained_written(#t_fn{params = Params, result_type = Result} = Annotation,
               {tfn, ExpectedParams, ExpectedEffect, ExpectedResult},
               {tfn, ActualParams, ActualEffect, ActualResult}, Mailbox, Env)
  when length(Params) =:= length(ExpectedParams), length(Params) =:= length(ActualParams) ->
    Parts = gained_written_list(Params ++ [Result], ExpectedParams ++ [ExpectedResult],
                                ActualParams ++ [ActualResult], Mailbox, Env),
    Effect = case is_gained(ExpectedEffect, ActualEffect, Env) of
                 true -> mailbox_written(Mailbox, ActualEffect, Env);
                 false -> {written, Annotation#t_fn.effect}
             end,
    case {lists:member(undefined, Parts), Effect} of
        {false, {written, Written}} ->
            {Params1, [Result1]} = lists:split(length(Params), Parts),
            Annotation#t_fn{params = Params1, result_type = Result1, effect = Written};
        _ ->
            undefined
    end;
gained_written(#t_tuple{elements = Elements} = Annotation, {ttuple, ExpectedElements},
               {ttuple, ActualElements}, Mailbox, Env)
  when length(Elements) =:= length(ExpectedElements),
       length(Elements) =:= length(ActualElements) ->
    Parts = gained_written_list(Elements, ExpectedElements, ActualElements, Mailbox, Env),
    case lists:member(undefined, Parts) of
        true -> undefined;
        false -> Annotation#t_tuple{elements = Parts}
    end;
gained_written(#t_named{span = Span, namespace = Namespace, name = Name, args = Args} = Annotation,
               {tcon, QualifiedName, ExpectedArgs} = Expected,
               {tcon, QualifiedName, ActualArgs} = Actual, Mailbox, Env)
  when length(Args) =:= length(ExpectedArgs), length(Args) =:= length(ActualArgs) ->
    %% report §3.12: an alias's arguments are not its expansion's
    case lookup_type_name(Span, Namespace, Name, Env) of
        {QualifiedName, _} ->
            Parts = gained_written_list(Args, ExpectedArgs, ActualArgs, Mailbox, Env),
            case lists:member(undefined, Parts) of
                true -> undefined;
                false -> Annotation#t_named{args = Parts}
            end;
        _ ->
            unwritten(Annotation, Expected, Actual, Env)
    end;
gained_written(Annotation, Expected, Actual, _Mailbox, Env) ->
    unwritten(Annotation, Expected, Actual, Env).

gained_written_list(Annotations, ExpectedParts, ActualParts, Mailbox, Env) ->
    [gained_written(Annotation, Expected, Actual, Mailbox, Env)
     || {Annotation, Expected, Actual} <- lists:zip3(Annotations, ExpectedParts, ActualParts)].

%% An annotation the help writes as it stands, where no function type its
%% type holds gains a mailbox, and undefined otherwise.
unwritten(Annotation, Expected, Actual, Env) ->
    case gained_effects(Expected, Actual, Env) of
        {[], _} -> Annotation;
        _ -> undefined
    end.

%% The mailbox type a gained `receiving` writes, {written, Type}: Mailbox
%% as written, or the found one, ActualEffect, read as the message prints
%% it; undefined where that holds a variable no annotation in scope names,
%% which an annotation cannot write, or does not read as a type.
mailbox_written(found, ActualEffect, #env{type_state = TypeState, rigid = Rigid}) ->
    Named = [Id || {_, Variable} <- Rigid, {tvar, Id} <- [ern_types:resolve(Variable, TypeState)]],
    case ern_types:free_variables(ActualEffect, TypeState) -- Named of
        [] ->
            case ern_parser:parse_type(ern_types:format(ActualEffect, TypeState)) of
                {ok, Syntax} -> {written, Syntax};
                _ -> undefined
            end;
        _ ->
            undefined
    end;
mailbox_written(Mailbox, _ActualEffect, _Env) ->
    {written, Mailbox}.

%% The message shows the whole types; when they differ inside, the help
%% line names the differing part, and none where the two parts print
%% alike, as two variables printed apart both print `a`.
differing_help({mismatch, _, _}, Expected, Actual, TypeState) ->
    {ExpectedPart, ActualPart} = ern_types:mismatch_pair(Expected, Actual, TypeState),
    ExpectedText = ern_types:format(ExpectedPart, TypeState),
    ActualText = ern_types:format(ActualPart, TypeState),
    case ExpectedText =:= ern_types:format(Expected, TypeState)
         orelse ActualText =:= ern_types:format(Actual, TypeState)
         orelse ExpectedText =:= ActualText of
        true -> undefined;
        false -> "the types differ at " ++ ExpectedText ++ " and " ++ ActualText
    end;
differing_help(_, _, _, _) -> undefined.

%% Report §11.5: where the whole types differ, and the expected type has
%% one constructor, visible where the mismatch stands, whose one positional
%% field is of the found type, the help writes the constructor as the site
%% would, write `Path(...)`: an abstract type's is its module's alone
%% (§4.4), and a type no name in scope reaches, another module's private
%% one, has none. The field is of the found type where it unifies with it
%% at the type expected and binds no annotation's variable (§3.9).
constructor_help({mismatch, _, _}, Expected, Actual,
                 #env{type_state = TypeState, types = Types, local_types = LocalTypes,
                      rigid = Rigid} = Env) ->
    Whole = {ern_types:substitute(Expected, TypeState), ern_types:substitute(Actual, TypeState)},
    case {ern_types:mismatch_pair(Expected, Actual, TypeState), Whole} of
        {Whole, {{tcon, QualifiedName, _}, _}} ->
            case maps:get(QualifiedName, Types, undefined) of
                #type_info{constructors = [#constructor_info{fields = positional,
                                                             scheme = Scheme} = Constructor],
                           abstract = Abstract} ->
                    IsVisible = not Abstract
                        orelse maps:get(lists:last(QualifiedName), LocalTypes, undefined)
                                   =:= QualifiedName,
                    case IsVisible andalso is_wrapped(Scheme, Expected, Actual, Rigid, TypeState) of
                        true -> "write `" ++ constructor_code(Constructor, Env) ++ "(...)`";
                        false -> undefined
                    end;
                _ ->
                    undefined
            end;
        _ ->
            undefined
    end;
constructor_help(_, _, _, _) -> undefined.

%% Report §11.5: where the whole types differ, and the found type is an
%% `Either` whose second argument, or an `Option` whose argument, is the
%% expected type, the help says where the value is: in the `Right`, to be
%% taken out with a `match` or with `<-` in a function that answers an
%% `Either`, and in the `Some` the same. The argument is the expected type
%% where it unifies with it and binds no annotation's variable (§3.9); an
%% expected type that is a variable alone, an `Either` or an `Option` has
%% no such help, and neither has an argument that is a variable alone,
%% `None`'s or `Left(e)`'s, which holds no value.
inside_help({mismatch, _, _}, Expected, Actual, #env{type_state = TypeState, rigid = Rigid}) ->
    Whole = {ern_types:substitute(Expected, TypeState), ern_types:substitute(Actual, TypeState)},
    case {ern_types:mismatch_pair(Expected, Actual, TypeState), inside(Whole)} of
        {Whole, {Value, Constructor, Sum}} ->
            IsInside = case ern_types:unify(Value, Expected, TypeState) of
                           {ok, TypeState1} -> rigid_kept(Rigid, TypeState1);
                           {error, _} -> false
                       end,
            case IsInside of
                true -> "the value is in the `" ++ Constructor ++ "`: take it out with a `match`,"
                        " or with `<-` in a function that answers an `" ++ Sum ++ "`";
                false -> undefined
            end;
        _ ->
            undefined
    end;
inside_help(_, _, _, _) -> undefined.

%% The value a found type holds where an expected one is wanted, of the
%% whole types substituted: the `Either`'s second argument, with its
%% constructor and its type's name, and the `Option`'s argument; none
%% where the expected type is a variable alone, an `Either` or an
%% `Option`, or the argument a variable alone.
inside({{tvar, _}, _}) -> none;
inside({{tcon, ['Either'], _}, _}) -> none;
inside({{tcon, ['Option'], _}, _}) -> none;
inside({_, {tcon, ['Either'], [_, {tvar, _}]}}) -> none;
inside({_, {tcon, ['Either'], [_, Value]}}) -> {Value, "Right", "Either"};
inside({_, {tcon, ['Option'], [{tvar, _}]}}) -> none;
inside({_, {tcon, ['Option'], [Value]}}) -> {Value, "Some", "Option"};
inside(_) -> none.

%% Whether the constructor of Scheme, a function of one field, makes the
%% type Expected of a value of the type Actual.
is_wrapped(Scheme, Expected, Actual, Rigid, TypeState) ->
    case ern_types:instantiate(Scheme, TypeState) of
        {{tfn, [Field], none, Result}, TypeState1} ->
            case ern_types:unify(Result, Expected, TypeState1) of
                {ok, TypeState2} ->
                    case ern_types:unify(Field, Actual, TypeState2) of
                        {ok, TypeState3} -> rigid_kept(Rigid, TypeState3);
                        {error, _} -> false
                    end;
                {error, _} ->
                    false
            end;
        _ ->
            false
    end.

%% Report §11.5: a failed unification's error code and message; a type that
%% would contain itself is the one that does not say what was expected.
unify_message(Rule, {mismatch, _, _}, Expected, Actual, Taken, TypeState) ->
    {ExpectedText, ActualText} = ern_types:format_pair(Expected, Actual, Taken, TypeState),
    {'type-mismatch', lists:flatten([Rule, ": expected ", ExpectedText, ", found ", ActualText])};
unify_message(Rule, {rigid_mailbox, Id}, Expected, Actual, Taken, TypeState) ->
    {'type-mismatch', none_vs_mailbox(Rule, Expected, Actual, Taken, [Id], TypeState)};
unify_message(Rule, {none_vs_mailbox, _}, Expected, Actual, Taken, TypeState) ->
    {'type-mismatch', none_vs_mailbox(Rule, Expected, Actual, Taken, [], TypeState)};
unify_message(Rule, Reason, Expected, Actual, _Taken, TypeState) ->
    ErrorCode = case Reason of
                    {occurs, _, _} -> 'infinite-type';
                    {arity, _, _} -> 'type-mismatch'
                end,
    {ErrorCode, lists:flatten([Rule, ": ", ern_types:format_error(Reason), " (",
                               ern_types:format(Expected, TypeState), " against ",
                               ern_types:format(Actual, TypeState), ")"])}.

%% Report §11.5: both types printed, an annotation's effect variable whose
%% binding the mismatch is printed though lone.
none_vs_mailbox(Rule, Expected, Actual, Taken, Kept, TypeState) ->
    {ExpectedText, ActualText} = ern_types:format_pair(Expected, Actual, Taken, Kept, TypeState),
    lists:flatten([Rule, ": expected ", ExpectedText, ", found ", ActualText,
                   " (a function that receives nothing and one that receives do not"
                   " match)"]).

plural(1) -> "";
plural(_) -> "s".

%%
%% A refusal, and a name that names nothing (report §4.2, §11.2, §11.5)
%%

%% Report §11.5: each refusal with its error code, one of Appendix I's.
-spec fail(ern_diagnostic:position() | ern_diagnostic:span(), ern_error_code:code(),
           io_lib:chars()) -> no_return().
fail(Span, ErrorCode, Message) ->
    fail(Span, ErrorCode, Message, [], undefined).

-spec fail(ern_diagnostic:position() | ern_diagnostic:span(), ern_error_code:code(),
           io_lib:chars(), [{ern_diagnostic:span(), string()}], string() | undefined) ->
          no_return().
fail(Span, ErrorCode, Message, Labels, Help) ->
    throw({type_error, #diagnostic{span = ern_diagnostic:span(Span), code = ErrorCode,
                                   message = lists:flatten(Message),
                                   labels = Labels, help = Help}}).

%% A program the checks before would have refused: a defect of the
%% toolchain, not of the program, raised as the emitter raises its own for
%% `ern` to report as its own failure, with no error code.
-spec defect(ern_diagnostic:position() | ern_diagnostic:span(), io_lib:chars()) -> no_return().
defect(Span, Message) ->
    erlang:error({checker_defect, ern_diagnostic:span(Span), lists:flatten(Message)}).

%% Report §11.2: an unqualified name that names nothing, kept for the
%% shell, which says when a reload forgot it.
-spec unknown_name(ern_diagnostic:position() | ern_diagnostic:span(), atom(),
                   string() | undefined) -> no_return().
unknown_name(Span, Name, Help) ->
    throw({type_error, #diagnostic{span = ern_diagnostic:span(Span), code = 'unknown-name',
                                   message = "unknown name " ++ atom_to_list(Name),
                                   help = Help, unknown_name = Name}}).

%% Report §11.2: a qualified name that names nothing in scope, its
%% namespace kept for the shell, which names the `:load` that would put
%% its module in scope. Report §11.5: a name that with its first letter in
%% uppercase is a constructor there has the help that writes the
%% constructor (lowercase_constructor_help/4), and else a name with a help
%% of its own has it (named_help/2), which no job's or shell's help
%% replaces, since each stands where no help does; the help that names the
%% nearest name of What's kind its namespace exports is kept beside, for
%% where no other help stands. Report §3.12: a first segment that names an
%% alias and no module is refused as no namespace (alias_segment/3).
-spec unknown(ern_diagnostic:position() | ern_diagnostic:span(), string(), [atom()], env()) ->
          no_return().
unknown(Span, What, QualifiedName, Env) ->
    alias_segment(Span, QualifiedName, Env),
    Namespace = lists:droplast(QualifiedName),
    Name = lists:last(QualifiedName),
    Help = case What =:= "name" andalso lowercase_constructor_help(Span, Namespace, Name, Env) of
               Constructor when is_list(Constructor) -> Constructor;
               _ -> named_help(What, QualifiedName)
           end,
    {NearestHelp, NearName} = nearest_help(What, Namespace, Name, Env),
    throw({type_error,
           #diagnostic{span = ern_diagnostic:span(Span), code = 'unknown-name',
                       message = "unknown " ++ What ++ " " ++ ern_namespace:text(QualifiedName),
                       help = Help, unknown_namespace = Namespace,
                       unknown_qualified_name = QualifiedName,
                       nearest_help = NearestHelp, near_name_help = NearName}}).

%% Report §11.5: the help that names the name of What's kind Namespace
%% exports that is nearest to Name (nearest/2), beside it again where one
%% is near; undefined where none is.
%%
%% The names are those another module writes: neither a private one, in
%% the module's own namespace too, nor a member, nor an abstract type's
%% constructor, and none under a namespace no source writes, which holds a
%% `$` (§11.2). The namespace prints whole, and the name as it is
%% declared, in its shortest resolving form where the error stands.
nearest_help(What, Namespace, Name, Env) ->
    IsWritten = not lists:any(fun(Segment) -> lists:member($$, atom_to_list(Segment)) end,
                              Namespace),
    Candidates = [Candidate || IsWritten, Candidate <- candidates(What, Namespace, Env)],
    case nearest(Name, Candidates) of
        none ->
            %% report §11.5: else the one to three names that begin with
            %% the one written, so compared, in order by code point
            Written = compared(Name),
            case lists:usort([atom_to_list(Candidate) || Candidate <- Candidates,
                                                         lists:prefix(Written,
                                                                      compared(Candidate))]) of
                [] ->
                    {undefined, undefined};
                Beginning when length(Beginning) =< 3 ->
                    Codes = [ern_namespace:text(code_name(What, Namespace,
                                                          list_to_existing_atom(Text), Env))
                             || Text <- Beginning],
                    Exports = ern_namespace:text(Namespace) ++ " exports that begin"
                        ++ [$s || length(Codes) =:= 1] ++ " with `" ++ atom_to_list(Name)
                        ++ "` ",
                    case Codes of
                        [One] -> {"the name " ++ Exports ++ "is `" ++ One ++ "`", undefined};
                        _ -> {"the names " ++ Exports ++ "are " ++ code_list(Codes), undefined}
                    end;
                _ ->
                    {undefined, undefined}
            end;
        Nearest ->
            Help = "the nearest name " ++ ern_namespace:text(Namespace) ++ " exports is `"
                ++ ern_namespace:text(code_name(What, Namespace, Nearest, Env)) ++ "`",
            {Help, Help}
    end.

%% Report §11.5, §4.2: the help of an unknown type written unqualified,
%% Name, that is the last segment of a `use`, the module's or the
%% session's, whose target names a type the code there may write, the
%% module's own or one another module exports, which Env's types hold:
%% the help that writes that type in its shortest form there. A type
%% another module keeps private, an alias, which §11.5 names apart from
%% the types, and a target that names no type keep the help of the
%% nearest name (plain_nearest_help/2).
used_type_help(Name, #env{use_namespaces = UseNamespaces, types = Types} = Env) ->
    case UseNamespaces of
        #{Name := Target} when is_map_key(Target, Types) ->
            "write `" ++ ern_namespace:text(code_name("type", lists:droplast(Target), Name, Env))
            ++ "`; the `use` names the module";
        _ ->
            plain_nearest_help(Name, plain_names(types, Env))
    end.

%% Report §11.5: the help that names after `the nearest name is` the name
%% of Names nearest to Written (nearest/2), of an unknown type or
%% constructor written unqualified and of a first segment found nowhere
%% (ern_build:found_nowhere/4); undefined where none is.
-spec plain_nearest_help(atom(), [atom()]) -> string() | undefined.
plain_nearest_help(Written, Names) ->
    case nearest(Written, Names) of
        none -> undefined;
        Nearest -> "the nearest name is `" ++ atom_to_list(Nearest) ++ "`"
    end.

%% Report §11.5: the name of Names nearest to Written, never Written
%% itself: the most similar by the host's `string:jaro_similarity/2` of
%% the two as compared/1 writes them, of two as similar the later by code
%% point, where its similarity is 0.85 or above; none where none is. The
%% bar is Ernest's (the log's *The Unknown Name's Refusal, Whole*): at the
%% host compiler's 0.66, over the library's exports, the nearest name was
%% more often a wrong function than the one meant, and at 0.85 it is a
%% name misspelled or spelled another way.
%%
%% Report §11.2: Written is a text where it is no name, an error code a
%% doc example's `// refused: c` writes that Appendix I does not list,
%% which no atom is made of (ern_examples); it is then none of Names, the
%% codes the appendix lists, and the test that leaves Written out leaves
%% out nothing.
-spec nearest(atom() | unicode:unicode_binary(), [atom()]) -> atom() | none.
nearest(Written, Names) ->
    case [{Similarity, atom_to_list(Name), Name}
          || Name <- Names, Name =/= Written,
             Similarity <- [string:jaro_similarity(compared(Written), compared(Name))],
             Similarity >= 0.85] of
        [] -> none;
        Near -> element(3, lists:max(Near))
    end.

%% A name as the measure compares it, in lower case with each `_` left out
%% (report §11.5).
compared(Name) when is_atom(Name) ->
    compared(atom_to_binary(Name));
compared(Name) ->
    string:lowercase([Char || Char <- unicode:characters_to_list(Name), Char =/= $_]).

%% Report §11.5, §4.2, §11.2: the names a type, for `types`, or a
%% constructor, for `constructors`, written unqualified is looked for
%% among: the module's own, its aliases among the types, the session's at
%% the prompt, and the prelude's, which are keyed by their name alone. The
%% constructor of an abstract type the session declares is visible in its
%% own input alone (session_constructor/3), and is not among them.
plain_names(types, #env{local_types = LocalTypes, local_aliases = LocalAliases, types = Types,
                        session_scope = SessionScope}) ->
    maps:keys(LocalTypes) ++ maps:keys(LocalAliases)
        ++ maps:keys(maps:get(types, SessionScope, #{})) ++ [Name || [Name] := _ <- Types];
plain_names(constructors, #env{local_constructors = LocalConstructors,
                               constructors = Constructors, types = Types,
                               session_scope = SessionScope}) ->
    Session = [Name || Name := QualifiedName <- maps:get(constructors, SessionScope, #{}),
                       #constructor_info{type_qualified_name = Type}
                           <- [maps:get(QualifiedName, Constructors, none)],
                       #type_info{abstract = false} <- [maps:get(Type, Types, none)]],
    maps:keys(LocalConstructors) ++ Session ++ [Name || [Name] := _ <- Constructors].

%% The names of What's kind Namespace exports: the module's own, whose
%% names are those its declarations export, a later one among them, and
%% the prelude's, which are keyed by their name alone.
candidates("name", Own, #env{namespace = Own, exported = Exported, types = Types}) ->
    [lists:last(QualifiedName) || QualifiedName <- Exported, lists:droplast(QualifiedName) =:= Own,
                                  not is_map_key(QualifiedName, Types),
                                  ern_canonical:member_of(QualifiedName) =:= none];
candidates("name", Namespace, #env{globals = Globals}) ->
    Keyed = keyed_namespace(Namespace),
    [lists:last(QualifiedName) || QualifiedName := _ <- Globals,
                                  lists:droplast(QualifiedName) =:= Keyed,
                                  ern_canonical:member_of(QualifiedName) =:= none];
candidates("type", Namespace, #env{types = Types} = Env) ->
    Keyed = keyed_namespace(Namespace),
    [lists:last(QualifiedName) || QualifiedName := _ <- Types,
                                  lists:droplast(QualifiedName) =:= Keyed,
                                  is_exported(Namespace, QualifiedName, Env)];
candidates("constructor", Namespace, #env{constructors = Constructors, types = Types} = Env) ->
    Keyed = keyed_namespace(Namespace),
    [lists:last(QualifiedName)
     || QualifiedName := #constructor_info{type_qualified_name = Type} <- Constructors,
        lists:droplast(QualifiedName) =:= Keyed, is_exported(Namespace, Type, Env),
        #type_info{abstract = false} <- [maps:get(Type, Types, undefined)]].

keyed_namespace(['Prelude']) -> [];
keyed_namespace(Namespace) -> Namespace.

%% Whether a type of Namespace is one another module writes: every type of
%% another namespace the environment holds, and of the module's own the
%% exported.
is_exported(Own, QualifiedName, #env{namespace = Own, exported = Exported}) ->
    lists:member(QualifiedName, Exported);
is_exported(_Namespace, _QualifiedName, _Env) ->
    true.

%% Namespace.Name in its shortest resolving form where the error stands,
%% as ern_types:code_namespace/2 writes a type's: the module's own name
%% plain, but where a local hides it, the prelude's plain, but where the
%% module hides it (§4.2), and another module's in its namespace's
%% shortest form (report §11.5).
code_name(_What, Own, Name, #env{namespace = Own, shortest = Shortest, locals = Locals}) ->
    case is_map_key(Name, Locals) of
        true -> Shortest ++ [Name];
        false -> [Name]
    end;
code_name(What, ['Prelude'] = Namespace, Name, Env) ->
    case is_prelude_hidden(What, Name, Env) of
        true -> Namespace ++ [Name];
        false -> [Name]
    end;
code_name(_What, Namespace, Name, #env{type_state = TypeState}) ->
    ern_types:code_namespace(Namespace, TypeState) ++ [Name].
