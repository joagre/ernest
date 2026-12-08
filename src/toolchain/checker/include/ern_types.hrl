%% Semantic types for the Ernest type checker, report §3 and §6.1. These are
%% what inference computes and what the compiler reads off the AST; they are
%% distinct from the syntactic #t_named{}/#t_fn{} records the parser builds.
%%
%%   type() ::
%%       {tvar, id()}                          a unification variable
%%     | {tcon, qualified_name(), [type()]}    a named type applied to arguments
%%     | {ttuple, [type()]}                    #(A, B)
%%     | {tfn, [type()], effect(), type()}     (A, B) -> C receiving M
%%
%%   effect() :: none | type()     the mailbox slot of an arrow, none where
%%                                 the function receives nothing; a type()
%%                                 here is a mailbox type or a variable
%%
%%   qualified_name() :: [atom()]  ['Int'], ['List'], ['Net', 'Http', 'Request']
%%
%% Every variable has an entry in the checker's variable table keyed by id().
%% Its restrictions are the two inferred restrictions of report §3.9:
%% `equality` (the variable was compared with ==) and `process_only` (it
%% may not bind to none). A bound variable's binding lives in the
%% substitution, not in the term, so a type is read through
%% ern_types:resolve/2 before inspection.
%%
%% A scheme quantifies variables together with their restrictions, which is
%% what makes the restrictions travel with a function value (report §3.9).

-ifndef(ERN_TYPES_HRL).
-define(ERN_TYPES_HRL, true).

-record(type_variable, {id, level, restrictions = [], name, value_position = false,
                        unknown = false}).
%% level: the let-nesting depth at creation, for generalization; name: the
%% annotation's name for the variable, if any (report §11.5)
%% value_position: whether the variable, an effect variable, stands in a
%% value position of a type the definition under inference holds, so that
%% it ranges over types alone and none does not bind it while the
%% definition is inferred (report §3.9); no scheme holds the mark, and an
%% instance marks it again from its type (ern_types:value_positions_marked/2)
%% unknown: whether the variable stands, at a use of a definition whose
%% check failed, for what the definition's signature leaves open, so that
%% the use draws no error of its own from it (report §11.5,
%% ern_types:is_unknown/2)

-record(scheme, {quantified = [], type, names = #{}, requirement = []}).
%% quantified: [{id(), restrictions()}]; a monomorphic type is a scheme with
%% quantified = []; names: #{id() => atom()}, the annotation's names of
%% quantified variables; requirement: a declaration's requirement (report
%% §4.9), [{id(), Member}] over its variables, which travels with its name
%% and no further: it is no part of the type, an instance has none, and a
%% value bound from the declaration has none

%% What a requirement is supplied with (report §4.9), which the checker
%% resolves once the enclosing definition is inferred and records in the
%% typed AST, and the emitter writes as an argument the program does not
%% write:
-record(known_member, {qualified_name, member, supplies = []}).
%% the member of a known type, `Int.compare`, its own requirement supplied
%% in turn (members supplying members)
-record(required_member, {variable, member}).
%% the member the enclosing declaration's requirement names at the type
%% variable, which the declaration was given
-record(tuple_compare, {supplies = []}).
%% a tuple's compare, which has no namespace and is the language's: its
%% components' compares in order, each a supply (report §3.10, Appendix H)
-record(shown_type, {type, member = show}).
%% `show` at a type known whole, written by its descriptor (Appendix E.1),
%% or, where member is `exposed`, the type `Foreign.term` gives its value
%% at (Appendix E.12)
-record(service_type, {type}).
%% a service's message type, known whole, whose hash the service carries
%% beside its name (report §8.7, Appendix E.27, Appendix H)
-record(pending_member, {span, type, member, need, parameters = []}).
%% before the enclosing definition ends: the member at the type, and what
%% needs it, for the error that names it (report §11.5); parameters: the
%% parameters of the lambdas in scope at the use, the nearest lambda's
%% first, each its pattern and its type, {Pattern, Type}, of which the help
%% of a variable no requirement can name writes the first whose type holds
%% it (report §4.9)

%% What the checker knows about a declared type, from this module or a
%% compiled interface.
-record(type_info, {qualified_name, params = [], param_names = [], constructors = [],
                    abstract = false, foreign = false, equality = [], derives = undefined}).
%% derives: what a declared type's declaration derives, undefined, compare or
%% equality (report §3.5, §4.4), by which another module compares an
%% abstract type (§3.10)
%% params: a type variable for each of the type's parameters, in order, of
%% every kind of type, a declared type's those its constructors' schemes
%% are over; param_names: the names a declaration writes for them, [] for
%% a built-in type
%% equality: for a foreign or built-in type, whether each parameter requires
%% equality, as `k=` declares it (report §4.7, §9.2); [] when none does
%% constructors: [#constructor_info{}]

%% What the checker knows about a type alias, from this module or a
%% compiled interface (report §3.12): body, the alias's expansion over its
%% parameters' variables, params, in which each alias the body names stands
%% as its own expansion; failed where the declaration has an error, whose
%% uses draw no error of their own (§11.5).
-record(alias_info, {qualified_name, params = [], param_names = [], body}).

-record(constructor_info, {name, qualified_name, type_qualified_name, fields = none, tag_arity,
                           scheme}).
%% fields: none | positional | {named, [atom()]} in declared order (report
%% §3.5); scheme: the constructor as a value, quantified over the type's
%% parameters: the result type for a nullary constructor, else a function
%% that receives nothing from the field types (in declared order) to the
%% result type

%% The declaration a name refers to, which the checker records in its
%% #e_var{} for the emitter (report §4.2): this module's, member_of a type
%% or undefined, and another module's, in its namespace.
-record(own_declaration, {member_of, name}).
-record(remote_declaration, {namespace, member_of, name}).

%% The compiled interface of a module: what other modules see (report §4.2,
%% §11.1). Produced by the checker, consumed by the checker of a dependent
%% module and by the compiler.
-record(interface, {namespace, types = #{}, values = #{}, lets = [], private_types = #{},
                    back_end = #{}, private_values = #{}, params = #{}, aliases = #{},
                    private_names = #{}}).
%% aliases: the module's exported aliases, #{qualified_name() =>
%% #alias_info{}}, each body an expansion that names no alias (report §3.12,
%% §11.1)
%% private_names: the names of the module's private types and aliases its
%% interface does not carry, #{{type, qualified_name()} => type | foreign |
%% alias}, foreign for a foreign type, and of the constructors of each
%% private type, #{{constructor, qualified_name()} => qualified_name()},
%% each naming its type, by which a dependent and the shell's prompt refuse
%% such a name as private (§11.5); no hash reads it
%% private_types: the module's private types an exported declaration names,
%% a mailbox type an exported function receives wherever an arrow's effect
%% names it, or a type an exported abstract type's fields name, and those
%% theirs name, #{qualified_name() => #type_info{}}, by which a dependent
%% describes a value of each (report §8.4, §11.1) and which it cannot name
%% (§4.2)
%% private_values: the module's private functions and bindings, whose
%% forms its compiled form carries (§11.1), #{qualified_name() =>
%% {function | binding, namespace()}}, by which a dependent and the shell's
%% prompt refuse such a name as private (§11.5); no dependent's code
%% reaches one; a derived `compare`'s kind is derived, since it is exported
%% with its type (§11.5)
%% params: the names each exported function's declaration gives its
%% parameters, as §11.4 names them, #{qualified_name() => [atom()]}, by which
%% a dependent's call short of arguments names those it lacks (§11.5)
%% lets: the qualified names among `values` that were declared with `let`,
%% which the emitter calls through their getter (report §4.6, §8.5)
%% namespace: qualified_name(); types: #{qualified_name() => #type_info{}};
%% values: #{qualified_name() => #scheme{}} for exported fn, let, and foreign fn
%% back_end: #{qualified_name() => #back_end{}}, the back end's facts of
%% each of the module's definitions and foreign declarations, by which a
%% dependent's forms name it and its code calls or reads it (report §8.7,
%% §11.1, Appendix H); the compiler fills it in, and the checker's interface
%% has none

%% The back end's facts of one definition or foreign declaration of a
%% compiled module, each at its default where the definition has none, so
%% that a fact is one field and an interface replaces a name's facts whole.
-record(back_end, {identity, reach = {[], []}, position, term = none, shim = none}).
%% identity: binary() | foreign, the definition's hash, by which a
%% dependent's canonical forms name it, `foreign` for a foreign declaration,
%% which has none (report §11.1, Appendix H)
%% reach: ern_canonical:reach(), a function's reach where it names a binding
%% or a foreign declaration, which a dependent's reaches take in (§8.7,
%% §11.1)
%% position: pos_integer(), the number of a function of the module's unit,
%% a definition's or a foreign function's, by which its unit names it,
%% '$3' (§11.1), and a dependent calls it
%% term: {term, term()}, the value of a binding of `lets` whose initializer
%% is a ground term, which a dependent's code holds where it reads the
%% binding (§11.1)
%% shim: {module(), atom()}, the host's module and function an exported
%% foreign declaration of a module of the standard library names, which a
%% dependent's code calls in place of the declaration's function (§11.1),
%% and none for any other module

-endif.
