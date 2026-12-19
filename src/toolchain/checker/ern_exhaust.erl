%% Match exhaustiveness, report §5.9: the unguarded clauses of every
%% `match` must cover the scrutinee's type, and no clause of a `match` or
%% a `receive` may be redundant. Maranget's usefulness algorithm; a
%% witness for the missing case goes into the message. `receive` is exempt
%% from coverage (report §6.3), not from redundancy.
-module(ern_exhaust).

-export([check/2]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Simplified patterns: wild | {con, key(), [pattern()]}
%%   key(): {constructor, QualifiedName} | {tuple, Size} | nil | cons | {bool, Bool}
%%        | {lit, Value} | bits
%% QualifiedName is the constructor's, as the checker keeps it, so a
%% constructor is read back by it with no name to resolve (report §4.2).

%% Rows grouped by the key of their first column: under each key its rows,
%% the key's sub-patterns in place of the column, and the default rows,
%% those whose first column is a wildcard, without it. No answer of
%% useful/3 depends on the order of its rows, so each group is newest first.
-record(grouped_rows, {by_key = #{}, default = []}).

-spec check(tuple(), ern_typecheck:env()) -> ok.
check(Node, Env) ->
    walk(fun(#e_match{span = Span, scrutinee = Scrutinee, clauses = Clauses}) ->
                 redundant(Clauses, Env),
                 exhaustive(Span, Scrutinee, Clauses, Env);
            (#e_receive{clauses = Clauses}) ->
                 redundant(Clauses, Env);
            (_) -> ok
         end, Node).

%% Report §5.9: the unguarded clauses of a `match` cover its scrutinee's
%% type; where they do not, the message names up to three patterns none of
%% them matches, in the order the check finds them, each found added as a
%% clause before the next is looked for, and says where there are more.
exhaustive(Span, Scrutinee, Clauses, Env) ->
    Rows = lists:append([alternative_rows(Pattern, Env)
                         || #clause{pattern = Pattern, guard = undefined} <- Clauses]),
    case witnesses(Rows, 4, Env) of
        [] -> ok;
        Witnesses ->
            Type = ern_typecheck:resolve_type(ern_typecheck:node_type(Scrutinee), Env),
            Shown = ern_types:format(Type, ern_typecheck:type_state(Env)),
            throw({type_error,
                   #diagnostic{span = ern_diagnostic:span(Span), code = 'non-exhaustive-match',
                               message = lists:flatten(["match on ", Shown,
                                                        " is not exhaustive; missing ",
                                                        listed([show(Witness, Env)
                                                                || Witness <- Witnesses])])}})
    end.

%% Up to Count patterns no row matches, each added as a row before the
%% next is looked for.
witnesses(_Rows, 0, _Env) ->
    [];
witnesses(Rows, Count, Env) ->
    case useful(Rows, [wild], Env) of
        no -> [];
        {yes, [Witness]} -> [Witness | witnesses(Rows ++ [[Witness]], Count - 1, Env)]
    end.

%% Report §5.9: two joined by `and`, and a fourth found said as `and more`.
listed([Only]) -> Only;
listed([First, Second]) -> [First, " and ", Second];
listed([First, Second, Third]) -> [First, ", ", Second, " and ", Third];
listed([First, Second, Third | _]) -> [First, ", ", Second, ", ", Third, " and more"].

%% Report §5.9: a clause, or an alternative of one, that can match no value
%% the clauses before it leave is an error. The label names the earliest
%% clause with which the cover is complete.
redundant(Clauses, Env) ->
    lists:foldl(fun(Clause, Earlier) -> rows_through(Clause, Earlier, Env) end,
                {[], #grouped_rows{}}, Clauses),
    ok.

%% Report §5.9: the rows the clauses before this one cover, and this
%% one's own, once each of its alternatives is judged: newest first, each
%% beside its pattern, and grouped, so that a clause is judged without a
%% walk of the rows under other keys. A guard is not read: a guarded clause
%% is judged by its pattern and adds no row, since its guard may fail; the
%% alternatives before one in its own clause cover what they match.
rows_through(#clause{pattern = Pattern, guard = Guard}, Earlier, Env) ->
    Alternatives = alternatives(Pattern),
    IsAlternative = length(Alternatives) > 1,
    Own = lists:foldl(fun(Alternative, {Entries, Grouped} = Before) ->
                          judge(Alternative, IsAlternative, Before, Env),
                          Row = [simplify(Alternative, Env)],
                          {[{Row, Alternative} | Entries], added(Row, Grouped)}
                      end, Earlier, Alternatives),
    case Guard of
        undefined -> Own;
        _ -> Earlier
    end.

alternatives(#p_or{alternatives = Alternatives}) -> Alternatives;
alternatives(Pattern) -> [Pattern].

judge(Alternative, IsAlternative, {Entries, Grouped}, Env) ->
    Candidate = [relax(simplify(Alternative, Env))],
    case grouped_useful(Grouped, Candidate, Env) of
        {yes, _} -> ok;
        no ->
            What = case IsAlternative of
                       true -> "alternative";
                       false -> "clause"
                   end,
            {Last, Covering} = cover(lists:reverse(Entries), Candidate, Env),
            Label = case useful([Last], Candidate, Env) of
                        no -> "this pattern matches every value it would";
                        {yes, _} -> "with those before it, this one matches every value it would"
                    end,
            throw({type_error,
                   #diagnostic{span = ern_diagnostic:span(ern_ast:span(Alternative)),
                               code = 'unreachable-clause',
                               message = "this " ++ What ++ " can never match",
                               labels = [{ern_diagnostic:span(ern_ast:span(Covering)), Label}],
                               help = "remove it, or move it above the patterns that cover it"}})
    end.

%% The entry, a row and its pattern, that ends the shortest run of entries
%% from the first that leaves Candidate useless. A row added never makes a
%% candidate useful again, so the run is found by halving: the first Low
%% entries leave Candidate useful, and the first High do not.
cover(Entries, Candidate, Env) ->
    cover(Entries, Candidate, 0, length(Entries), Env).

cover(Entries, _Candidate, Low, High, _Env) when High =:= Low + 1 ->
    lists:nth(High, Entries);
cover(Entries, Candidate, Low, High, Env) ->
    Middle = (Low + High) div 2,
    case useful([Row || {Row, _} <- lists:sublist(Entries, Middle)], Candidate, Env) of
        no -> cover(Entries, Candidate, Low, Middle, Env);
        {yes, _} -> cover(Entries, Candidate, Middle, High, Env)
    end.

%% A bitstring pattern counts as matching nothing among the rows that
%% cover, and as matching anything in the pattern judged, so that no
%% bitstring clause is called redundant for what its size may decide
%% (report §5.9, §5.11).
relax({con, bits, []}) -> wild;
relax({con, Key, SubPatterns}) -> {con, Key, [relax(SubPattern) || SubPattern <- SubPatterns]};
relax(wild) -> wild.

walk(Visit, Node) ->
    ern_ast:walk(fun(Child, ok) -> Visit(Child), ok end, Node, ok).

%%
%% Simplification
%%

%% Report §5.9: a clause with alternatives covers what each alternative covers.
alternative_rows(Pattern, Env) ->
    [[simplify(Alternative, Env)] || Alternative <- alternatives(Pattern)].

simplify(#p_wildcard{}, _) -> wild;
simplify(#p_var{}, _) -> wild;
simplify(#p_as{pattern = Pattern}, Env) -> simplify(Pattern, Env);
simplify(#p_literal{kind = bool, value = Value}, _) -> {con, {bool, Value}, []};
simplify(#p_literal{value = Value}, _) -> {con, {lit, Value}, []};
simplify(#p_tuple{elements = Elements}, Env) ->
    {con, {tuple, length(Elements)}, [simplify(Element, Env) || Element <- Elements]};
simplify(#p_list{elements = []}, _) -> {con, nil, []};
simplify(#p_list{elements = [Element | Elements]} = Pattern, Env) ->
    {con, cons, [simplify(Element, Env), simplify(Pattern#p_list{elements = Elements}, Env)]};
simplify(#p_cons{head = Head, tail = Tail}, Env) ->
    {con, cons, [simplify(Head, Env), simplify(Tail, Env)]};
simplify(#p_constructor{span = Span, namespace = Namespace, name = Name, args = Args}, Env) ->
    #constructor_info{qualified_name = QualifiedName, fields = Fields} =
        ern_typecheck:lookup_constructor(Span, Namespace, Name, Env),
    SubPatterns = case {Fields, Args} of
                      {none, _} -> [];
                      {positional, {positional, Pattern}} -> [simplify(Pattern, Env)];
                      {{named, Names}, none} -> [wild || _ <- Names];
                      {{named, Names}, {named, FieldPatterns}} ->
                          [field_pattern(FieldName, FieldPatterns, Env) || FieldName <- Names]
                  end,
    {con, {constructor, QualifiedName}, SubPatterns};
simplify(#p_bitstring{}, _) -> {con, bits, []}.

%% Report §5.10: a field a pattern omits matches any value.
field_pattern(FieldName, FieldPatterns, Env) ->
    case [Pattern || #field_pattern{name = Name, pattern = Pattern} <- FieldPatterns,
                     Name =:= FieldName] of
        [Pattern] -> simplify(Pattern, Env);
        [] -> wild
    end.

%%
%% Usefulness with a witness. useful(Rows, Vector, Env) is no when every
%% value matching Vector is matched by some row, else {yes, Witness}, a
%% pattern for each column of a value no row matches.
%%

useful([], Vector, _Env) ->
    {yes, [wild || _ <- Vector]};
useful(_Rows, [], _Env) ->
    no;
useful(Rows, [{con, Key, SubPatterns} | Vector], Env) ->
    Arity = length(SubPatterns),
    under(Key, Arity, useful(specialize(Rows, Key, Arity), SubPatterns ++ Vector, Env));
useful(Rows, [wild | _] = Vector, Env) ->
    %% a wildcard may try every key, so the rows are grouped by key once
    grouped_useful(grouped(Rows), Vector, Env).

%% useful/3 over rows grouped by their first column, so that the rows of
%% one key are found without a walk of the others'.
grouped_useful(Grouped, [{con, Key, SubPatterns} | Vector], Env) ->
    Arity = length(SubPatterns),
    under(Key, Arity, useful(key_rows(Grouped, Key, Arity), SubPatterns ++ Vector, Env));
grouped_useful(#grouped_rows{by_key = ByKey, default = Default} = Grouped, [wild | Vector],
               Env) ->
    case complete(lists:sort(maps:keys(ByKey)), Env) of
        {true, AllKeys} ->
            try_keys(AllKeys, Grouped, Vector, Env);
        {false, Missing} ->
            case useful(Default, Vector, Env) of
                no -> no;
                {yes, Witnesses} ->
                    Witness = case Missing of
                                  any -> wild;
                                  Key -> {con, Key, [wild || _ <- lists:seq(1, arity(Key, Env))]}
                              end,
                    {yes, [Witness | Witnesses]}
            end
    end.

try_keys([], _Grouped, _Vector, _Env) ->
    no;
try_keys([Key | Keys], Grouped, Vector, Env) ->
    Arity = arity(Key, Env),
    case useful(key_rows(Grouped, Key, Arity), [wild || _ <- lists:seq(1, Arity)] ++ Vector, Env) of
        no -> try_keys(Keys, Grouped, Vector, Env);
        Useful -> under(Key, Arity, Useful)
    end.

%% A witness found for a key's sub-patterns and the columns after them,
%% with the sub-patterns' put back under the key.
under(_Key, _Arity, no) ->
    no;
under(Key, Arity, {yes, Witnesses}) ->
    {SubWitnesses, RestWitnesses} = lists:split(Arity, Witnesses),
    {yes, [{con, Key, SubWitnesses} | RestWitnesses]}.

specialize(Rows, Key, Arity) ->
    lists:append([case Row of
                      [{con, Key, SubPatterns} | Rest] -> [SubPatterns ++ Rest];
                      [wild | Rest] -> [[wild || _ <- lists:seq(1, Arity)] ++ Rest];
                      _ -> []
                  end || Row <- Rows]).

grouped(Rows) ->
    lists:foldl(fun added/2, #grouped_rows{}, Rows).

added([wild | Rest], #grouped_rows{default = Default} = Grouped) ->
    Grouped#grouped_rows{default = [Rest | Default]};
added([{con, Key, SubPatterns} | Rest], #grouped_rows{by_key = ByKey} = Grouped) ->
    Grouped#grouped_rows{by_key = ByKey#{Key => [SubPatterns ++ Rest
                                                 | maps:get(Key, ByKey, [])]}}.

%% specialize/3 of grouped rows: the rows of the key, and the default rows
%% with a wildcard for each of its sub-patterns.
key_rows(#grouped_rows{by_key = ByKey, default = Default}, Key, Arity) ->
    Wilds = [wild || _ <- lists:seq(1, Arity)],
    maps:get(Key, ByKey, []) ++ [Wilds ++ Rest || Rest <- Default].

%% Is the set of keys a complete signature? Returns {true, AllKeys} or
%% {false, MissingKey | any}.
complete([], _Env) ->
    {false, any};
complete([{lit, _} | _], _Env) ->
    {false, any};
complete([bits | _], _Env) ->
    %% report §5.11, §6.3: a bitstring pattern can fail to match
    {false, any};
complete([{bool, _} | _] = Keys, _Env) ->
    All = [{bool, true}, {bool, false}],
    missing(All, Keys);
complete([{tuple, _} = Key | _], _Env) ->
    {true, [Key]};
complete([Key | _] = Keys, _Env) when Key =:= nil; Key =:= cons ->
    missing([nil, cons], Keys);
complete([{constructor, QualifiedName} | _] = Keys, Env) ->
    #constructor_info{type_qualified_name = TypeQualifiedName} =
        ern_typecheck:constructor_info(QualifiedName, Env),
    #type_info{constructors = Constructors} = ern_typecheck:lookup_type(TypeQualifiedName, Env),
    missing([{constructor, ConstructorQualifiedName}
             || #constructor_info{qualified_name = ConstructorQualifiedName} <- Constructors],
            Keys).

missing(All, Keys) ->
    case All -- Keys of
        [] -> {true, All};
        [First | _] -> {false, First}
    end.

arity({constructor, QualifiedName}, Env) ->
    (ern_typecheck:constructor_info(QualifiedName, Env))#constructor_info.tag_arity;
arity({tuple, Size}, _) -> Size;
arity(cons, _) -> 2;
arity(_, _) -> 0.

%%
%% Witness printing. A witness holds only the constructors of a type whose
%% values complete/2 can list, so no literal and no bitstring. A witness is
%% code, each constructor in its shortest resolving form where the `match`
%% stands (report §11.5).
%%

show(wild, _) -> "_";
show({con, {bool, Bool}, []}, _) -> atom_to_list(Bool);
show({con, {tuple, _}, SubPatterns}, Env) ->
    ["#(", join([show(SubPattern, Env) || SubPattern <- SubPatterns]), ")"];
show({con, nil, []}, _) -> "[]";
show({con, cons, [Head, Tail]}, Env) -> [show_head(Head, Env), " :: ", show(Tail, Env)];
show({con, {constructor, QualifiedName}, SubPatterns}, Env) ->
    #constructor_info{fields = Fields} = ConstructorInfo =
        ern_typecheck:constructor_info(QualifiedName, Env),
    Name = ern_typecheck:constructor_code(ConstructorInfo, Env),
    case {Fields, SubPatterns} of
        {none, []} -> Name;
        {positional, [SubPattern]} -> [Name, "(", show(SubPattern, Env), ")"];
        {{named, Names}, _} ->
            Shown = [[atom_to_list(FieldName), " = ", show(SubPattern, Env)]
                     || {FieldName, SubPattern} <- lists:zip(Names, SubPatterns),
                        SubPattern =/= wild],
            %% report §5.10: `Circle()` matches any `Circle`, and a bare
            %% `Circle` is no pattern
            [Name, "(", join(Shown), ")"]
    end.

%% A cons's head, in parentheses where it is a cons itself, since `::`
%% groups to the right.
show_head({con, cons, _} = Pattern, Env) -> ["(", show(Pattern, Env), ")"];
show_head(Pattern, Env) -> show(Pattern, Env).

join(Parts) -> lists:join(", ", Parts).
