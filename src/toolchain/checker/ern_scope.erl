%% Report §5.4: the rules for a local fn, read off a definition. Its name
%% may not be one bound where it is declared (check_names/1), a breach
%% thrown as the checker's type errors are; and a block's local fns are
%% read off its statements before the block is inferred (read_block/1):
%% what each names and the first statement that reaches each, which the
%% checker infers each group of them before, and the refusal of a local fn
%% used before a `let` of its block it references, which the checker
%% throws as it reaches the statement.
-module(ern_scope).

-export([check_names/1, read_block/1]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% A block's statements as read_block/1 reads them: each with its
%% position, {Position, Statement}; its local fns' names, each a key; and
%% each local fn's dependencies, what it references directly, by its name,
%% {Named, InForce}: the local fns it names and the binding of each `let`
%% name in force at its declaration, each {Name, LetPosition} (report §5.4,
%% §4.6).
-record(block, {statements, fns, dependencies}).

%% Report §5.4: a local fn may not take the name of a parameter or a
%% variable in scope where it is declared, nor of a `let` of its block.
%% The scope is read off the declaration as written: the variables bound
%% around each local fn, with where each is bound. A local fn of an
%% enclosing block is no variable, and one of its name may be declared.
-spec check_names(tuple()) -> ok.
check_names(#fn_declaration{params = Params, body = Body}) ->
    check_fn_names(Body, param_variables(Params));
check_names(#let_declaration{body = Body}) -> check_fn_names(Body, []);
check_names(_) -> ok.

check_fn_names(#e_lambda{params = Params, body = Body}, InScope) ->
    check_fn_names(Body, param_variables(Params) ++ InScope);
check_fn_names(#clause{pattern = Pattern, guard = Guard, body = Body}, InScope) ->
    InScope1 = pattern_variables(Pattern) ++ InScope,
    check_fn_names(Guard, InScope1),
    check_fn_names(Body, InScope1);
check_fn_names(#e_block{statements = Statements}, InScope) ->
    Lets = lists:append([pattern_variables(Pattern) || #binding{pattern = Pattern} <- Statements]),
    lists:foldl(fun(#binding{pattern = Pattern, expr = Expr}, Acc) ->
                        check_fn_names(Expr, Acc),
                        pattern_variables(Pattern) ++ Acc;
                   (#fn_declaration{span = Span, name = Name, params = Params, body = Body}, Acc) ->
                        local_fn_name(Span, Name, Acc, "a variable in scope where it is declared"),
                        local_fn_name(Span, Name, Lets, "a `let` of its block"),
                        check_fn_names(Body, param_variables(Params) ++ Acc),
                        Acc;
                   (Statement, Acc) ->
                        check_fn_names(Statement, Acc),
                        Acc
                end, InScope, Statements),
    ok;
check_fn_names(Node, InScope) when is_tuple(Node) ->
    check_fn_names(tl(tuple_to_list(Node)), InScope);
check_fn_names(Nodes, InScope) when is_list(Nodes) ->
    lists:foreach(fun(Child) -> check_fn_names(Child, InScope) end, Nodes);
check_fn_names(_, _) ->
    ok.

local_fn_name(Span, Name, InScope, What) ->
    case lists:keyfind(Name, 1, InScope) of
        false ->
            ok;
        {Name, BoundSpan} ->
            fail(Span, 'local-function-shadows',
                 "local function " ++ atom_to_list(Name) ++ " has the name of " ++ What,
                 [{ern_diagnostic:span(BoundSpan), atom_to_list(Name) ++ " is bound here"}],
                 "rename the function or the variable")
    end.

param_variables(Params) ->
    lists:append([pattern_variables(Pattern) || #param{pattern = Pattern} <- Params]).

%% The variables a pattern binds, each with where it is bound.
pattern_variables(Pattern) ->
    [{Name, Span} || {Name, Span, _} <- ern_ast:pattern_binders(Pattern)].

%% Report §5.4: a block's local fns read off its statements: the local fns
%% each one names, `Name => [Named]`; by each one reached the position of
%% the first statement, a `let` or an expression, that names it or a local
%% fn that reaches it, at any depth, counted from 1 over every statement;
%% and a refusal, or none. A local fn may be used only after every `let` of
%% its block that it references, directly or through other local fns, has
%% been evaluated, so the first statement that reaches one before such a
%% `let` is refused, {Position, Diagnostic}, and the reading stops there.
%% Uses are calls and value references alike.
%%
%% Each local fn is reached once, so the reading takes time that grows
%% with the block and not with its square.
-spec read_block([tuple()]) -> {#{atom() => [atom()]}, #{atom() => pos_integer()},
                                none | {pos_integer(), ern_diagnostic:diagnostic()}}.
read_block(Statements) ->
    Positioned = lists:enumerate(Statements),
    Fns = maps:from_keys([Name || #fn_declaration{name = Name} <- Statements], true),
    Block = #block{statements = Positioned, fns = Fns,
                   dependencies = dependencies(Positioned, Fns)},
    {Reached, Refusal} = read_uses(Positioned, Block, #{}),
    {#{Name => Named || Name := {Named, _} <- Block#block.dependencies}, Reached, Refusal}.

read_uses([], _Block, Reached) ->
    {Reached, none};
read_uses([{_, #fn_declaration{}} | Rest], Block, Reached) ->
    read_uses(Rest, Block, Reached);
read_uses([{Position, Statement} | Rest], Block, Reached) ->
    Expr = case Statement of
               #binding{expr = Initializer} -> Initializer;
               _ -> Statement
           end,
    try reached(Expr, Position, Block, Reached) of
        Reached1 -> read_uses(Rest, Block, Reached1)
    catch
        throw:{type_error, Diagnostic} -> {Reached, {Position, Diagnostic}}
    end.

%% Each local fn's dependencies, what it references directly, read in one
%% pass over the statements, which holds the latest binding of each `let`
%% name so far.
dependencies(Positioned, Fns) ->
    Read = fun({Position, #binding{pattern = Pattern}}, {Acc, Latest}) ->
                   {Acc, lists:foldl(fun(Name, LatestAcc) -> LatestAcc#{Name => Position} end,
                                     Latest, names(pattern_variables(Pattern)))};
              ({_, #fn_declaration{name = Name, params = Params, body = Body}}, {Acc, Latest}) ->
                   Free = lists:usort(ern_ast:free_names(Body, names(param_variables(Params)))),
                   {Acc#{Name => {[Fn || Fn <- Free, is_map_key(Fn, Fns)],
                                  [{Let, LetPosition} || Let <- Free,
                                                         #{Let := LetPosition} <- [Latest]]}},
                    Latest};
              (_, AccAndLatest) ->
                   AccAndLatest
           end,
    {Dependencies, _} = lists:foldl(Read, {#{}, #{}}, Positioned),
    Dependencies.

%% Report §5.4: each use of a local fn of the block in the statement at
%% Position, a name free there: one a lambda's parameter, a clause's
%% pattern, a `let` or an inner block's local fn binds names another value
%% (ern_ast:free_uses/2). The local fns a use reaches for the first time
%% are reached here, and each `let` they reference must stand before; one
%% reached before was read then.
reached(Expr, Position, #block{fns = Fns} = Block, Reached) ->
    lists:foldl(fun(#e_var{name = Name} = Use, Acc) when is_map_key(Name, Fns) ->
                        reach([Name], Use, Position, Block, Acc);
                   (_, Acc) ->
                        Acc
                end, Reached, ern_ast:free_uses(Expr, [])).

reach([], _Use, _Position, _Block, Reached) ->
    Reached;
reach([Name | Names], Use, Position, Block, Reached) when is_map_key(Name, Reached) ->
    reach(Names, Use, Position, Block, Reached);
reach([Name | Names], Use, Position, #block{dependencies = Dependencies} = Block, Reached) ->
    {Named, InForce} = maps:get(Name, Dependencies),
    lists:all(fun({_, LetPosition}) -> LetPosition < Position end, InForce)
        orelse used_before_let(Use, Position, Block),
    reach(Named ++ Names, Use, Position, Block, Reached#{Name => Position}).

%% Report §5.4, §11.5: a local fn used where a `let` it references,
%% directly or through other local fns, is not yet evaluated, the latest
%% such `let` labeled, so that the use moved after it is no longer refused;
%% of two a pattern binds there, the first by name.
-spec used_before_let(#e_var{}, pos_integer(), #block{}) -> no_return().
used_before_let(#e_var{span = Span, name = FnName}, Position,
                #block{statements = Positioned} = Block) ->
    Lets = [Let || {_, Bound} = Let <- needed_lets([FnName], Block, #{}, []), Bound >= Position],
    LetPosition = lists:max([Bound || {_, Bound} <- Lets]),
    [LetName | _] = lists:sort([Name || {Name, Bound} <- Lets, Bound =:= LetPosition]),
    {LetPosition, #binding{pattern = Pattern}} = lists:keyfind(LetPosition, 1, Positioned),
    {LetName, BoundSpan} = lists:keyfind(LetName, 1, pattern_variables(Pattern)),
    LetText = atom_to_list(LetName),
    fail(Span, 'used-before-let',
         "local function " ++ atom_to_list(FnName) ++ " is used before `let " ++ LetText
         ++ "`, which it references",
         [{ern_diagnostic:span(BoundSpan), "`let " ++ LetText ++ "` is evaluated here"}],
         "use " ++ atom_to_list(FnName) ++ " after `let " ++ LetText ++ "`").

%% The `let` bindings the local fns Names reference, directly or through
%% other local fns, each local fn read once.
needed_lets([], _Block, _Seen, Acc) ->
    Acc;
needed_lets([Name | Names], Block, Seen, Acc) when is_map_key(Name, Seen) ->
    needed_lets(Names, Block, Seen, Acc);
needed_lets([Name | Names], #block{dependencies = Dependencies} = Block, Seen, Acc) ->
    {Named, InForce} = maps:get(Name, Dependencies),
    needed_lets(Named ++ Names, Block, Seen#{Name => true}, InForce ++ Acc).

%% The names of Variables, each held with where it is bound.
names(Variables) -> [Name || {Name, _} <- Variables].

%% Report §11.5: each refusal with its error code, one of Appendix I's.
-spec fail(ern_diagnostic:position() | ern_diagnostic:span(), ern_error_code:code(),
           io_lib:chars(), [{ern_diagnostic:span(), string()}], string() | undefined) ->
          no_return().
fail(Span, ErrorCode, Message, Labels, Help) ->
    throw({type_error, #diagnostic{span = ern_diagnostic:span(Span), code = ErrorCode,
                                   message = lists:flatten(Message),
                                   labels = Labels, help = Help}}).
