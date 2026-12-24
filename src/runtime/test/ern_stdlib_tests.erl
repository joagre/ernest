%% The stdlib modules of Appendix E, by module, and the operations of
%% report §9.6 that live in them.
-module(ern_stdlib_tests).

-export([taken/0]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%% The size of a text whose function's heap a test bounds, 1 MB.
-define(STRING_SIZE, 1000000).

%% report Appendix E.2
list_test() ->
    List = ern_named:functions('ern@list'),
    ?assertEqual(3, List(size)([1, 2, 3])),
    ?assertEqual(true, List(isEmpty)([])),
    ?assertEqual({'Some', 2}, List(last)([1, 2])),
    ?assertEqual('None', List(last)([])),
    ?assertEqual({'Some', 2}, List(get)([1, 2, 3], 1)),
    ?assertEqual('None', List(get)([1, 2, 3], 3)),
    ?assertEqual('None', List(get)([1, 2, 3], -1)),
    ?assertEqual([2, 1], List(reverse)([1, 2])),
    ?assertEqual([1, 2], List(take)([1, 2, 3], 2)),
    ?assertEqual([1, 2, 3], List(take)([1, 2, 3], 5)),
    ?assertEqual([], List(take)([1, 2, 3], -1)),
    ?assertEqual([3], List(drop)([1, 2, 3], 2)),
    ?assertEqual([], List(drop)([1, 2, 3], 5)),
    ?assertEqual([1, 2, 3], List(drop)([1, 2, 3], -1)),
    ?assertEqual([1, 2], List(dropLast)([1, 2, 3], 1)),
    ?assertEqual([], List(dropLast)([], 1)),
    %% report Appendix E.2: a count, as drop takes one, a regression test of the
    %% rule; one past the length leaves none, one below 0 all
    ?assertEqual([1], List(dropLast)([1, 2, 3], 2)),
    ?assertEqual([], List(dropLast)([1, 2], 5)),
    ?assertEqual([1, 2], List(dropLast)([1, 2], -1)),
    %% report Appendix E.2, E.0 rule 2: takeLast beside dropLast, the last n,
    %% all where there are fewer, none for a count below 0. A regression test
    ?assertEqual([2, 3], List(takeLast)([1, 2, 3], 2)),
    ?assertEqual([1, 2, 3], List(takeLast)([1, 2, 3], 5)),
    ?assertEqual([], List(takeLast)([1, 2, 3], -1)),
    ?assertEqual([], List(takeLast)([], 1)),
    ?assertEqual(true, List(contains)([1, 2], 2)),
    ?assertEqual({'Some', 2}, List(find)([1, 2, 3], fun(X) -> X > 1 end)),
    ?assertEqual('None', List(find)([1], fun(X) -> X > 1 end)),
    %% report Appendix E.2, E.0 rule 2: findIndex, the index from 0 of the
    %% first element that satisfies, the test called on the elements in
    %% order and on none after it
    put(seen, []),
    Above = fun(X) -> put(seen, [X | get(seen)]), X > 1 end,
    ?assertEqual({'Some', 1}, List(findIndex)([1, 2, 3, 2], Above)),
    ?assertEqual([1, 2], lists:reverse(get(seen))),
    ?assertEqual('None', List(findIndex)([1, 0], fun(X) -> X > 1 end)),
    ?assertEqual('None', List(findIndex)([], fun(X) -> X > 1 end)),
    ?assertEqual(true, List(any)([1, 2], fun(X) -> X > 1 end)),
    ?assertEqual(false, List(all)([1, 2], fun(X) -> X > 1 end)),
    ?assertEqual([2, 4], List(map)([1, 2], fun(X) -> X * 2 end)),
    ?assertEqual([2], List(filter)([1, 2], fun(X) -> X > 1 end)),
    ?assertEqual([20], List(filterMap)([1, 2], fun(1) -> 'None'; (X) -> {'Some', X * 10} end)),
    ?assertEqual(6, List(foldLeft)([1, 2, 3], 0, fun(A, X) -> A + X end)),
    ?assertEqual('Unit', List(forEach)([1], fun(_) -> 'Unit' end)),
    ?assertEqual({[1, 2], [3, 1]}, List(splitWhile)([1, 2, 3, 1], fun(X) -> X < 3 end)),
    ?assertEqual({[1, 2, 1], [3]}, List(partition)([1, 2, 3, 1], fun(X) -> X < 3 end)),
    %% the predicate meets the elements in order; a regression test, it met
    %% them from the last
    Seen = fun(X) -> put(seen, [X | get(seen)]), X > 1 end,
    put(seen, []),
    _ = List(partition)([1, 2, 3], Seen),
    ?assertEqual([1, 2, 3], lists:reverse(get(seen))),
    ?assertEqual([2, 1, 3], List(unique)([2, 1, 2, 3, 1])),
    ?assertEqual([{0, a}, {1, b}], List(indexed)([a, b])),
    ?assertEqual([x, x], List(repeat)(x, 2)),
    ?assertEqual([], List(repeat)(x, -1)),
    ?assertEqual({[1, 2], [a, b]}, List(unzip)([{1, a}, {2, b}])),
    ?assertEqual({'Right', [2, 4]}, List(tryMap)([1, 2], fun(X) -> {'Right', X * 2} end)),
    Even = fun(X) when X rem 2 =:= 0 -> {'Right', X}; (_) -> {'Left', odd} end,
    ?assertEqual({'Left', odd}, List(tryMap)([2, 3, 4], Even)),
    ?assertEqual({'Right', 3}, List(tryFold)([1, 2], 0, fun(A, X) -> {'Right', A + X} end)),
    Bounded = fun(A, X) when A + X > 2 -> {'Left', big}; (A, X) -> {'Right', A + X} end,
    ?assertEqual({'Left', big}, List(tryFold)([1, 2, 3], 0, Bounded)),
    %% tryForEach answers Right(Unit) for the empty list and where every step
    %% does, and the first Left ends it, the steps after it never called
    ?assertEqual({'Right', 'Unit'}, List(tryForEach)([], fun(_) -> {'Left', never} end)),
    ?assertEqual({'Right', 'Unit'}, List(tryForEach)([1, 2], fun(_) -> {'Right', 'Unit'} end)),
    put(seen, []),
    Visit = fun(X) when X > 2 -> {'Left', X};
               (X) -> put(seen, [X | get(seen)]), {'Right', 'Unit'}
            end,
    ?assertEqual({'Left', 3}, List(tryForEach)([1, 2, 3, 4], Visit)),
    ?assertEqual([1, 2], lists:reverse(get(seen))),
    %% report Appendix E.2: foldRight's step takes the accumulator first, as
    %% foldLeft's does. A regression test: the element came first
    ?assertEqual(<<"ab">>, List(foldRight)([<<"a">>, <<"b">>], <<>>,
                                          fun(Acc, X) -> <<X/binary, Acc/binary>> end)),
    ?assertEqual([1, 2, 3], List(sort)([3, 1, 2], ern_named:function('ern@int', ['Int', compare]))),
    %% report Appendix E.2: sort is stable, and orders a long list as
    %% Erlang's does
    ByFirst = fun({A, _}, {B, _}) -> (ern_named:function('ern@int', ['Int', compare]))(A, B) end,
    ?assertEqual([{1, a}, {1, b}, {2, c}],
                 List(sort)([{1, a}, {2, c}, {1, b}], ByFirst)),
    Many = [(N * 7919) rem 1009 || N <- lists:seq(1, 2000)],
    ?assertEqual(lists:sort(Many),
                 List(sort)(Many, ern_named:function('ern@int', ['Int', compare]))),
    %% report Appendix E.2, E.0 rule 2: removeAt takes the index get takes,
    %% and leaves the list as it was where there is no element there. A
    %% regression test: it took an element and removed its first occurrence
    ?assertEqual([1, 3, 2], List(removeAt)([1, 2, 3, 2], 1)),
    ?assertEqual([2, 3], List(removeAt)([1, 2, 3], 0)),
    ?assertEqual([1, 2], List(removeAt)([1, 2, 3], 2)),
    ?assertEqual([1, 2], List(removeAt)([1, 2], 2)),
    ?assertEqual([1, 2], List(removeAt)([1, 2], -1)),
    ?assertEqual([], List(removeAt)([], 0)),
    ?assertEqual([{1, a}, {2, b}], List(zip)([1, 2, 3], [a, b])),
    ?assertEqual([1, 1, 2, 2], List(flatMap)([1, 2], fun(X) -> [X, X] end)),
    ?assertEqual([2, 3, 4], List(range)(2, 4)),
    ?assertEqual([], List(range)(3, 2)).

%% report Appendix E.2: `map`, `filter`, `partition`, `forEach`, `flatMap`,
%% `any`, `all` and `splitWhile` call their function on the elements in the
%% list's order, once each, and `any`, `all` and `splitWhile` on none after
%% the one that decides. Written after the code
callback_order_test() ->
    List = ern_named:functions('ern@list'),
    Called = fun(Run, Answer) ->
                 put(seen, []),
                 _ = Run(fun(X) -> put(seen, [X | get(seen)]), Answer(X) end),
                 lists:reverse(get(seen))
             end,
    Whole = [1, 2, 3, 4],
    ?assertEqual(Whole, Called(fun(F) -> List(map)(Whole, F) end, fun(X) -> X end)),
    ?assertEqual(Whole, Called(fun(F) -> List(filter)(Whole, F) end, fun(X) -> X > 2 end)),
    ?assertEqual(Whole, Called(fun(F) -> List(partition)(Whole, F) end, fun(X) -> X > 2 end)),
    ?assertEqual(Whole, Called(fun(F) -> List(forEach)(Whole, F) end, fun(_) -> 'Unit' end)),
    ?assertEqual(Whole, Called(fun(F) -> List(flatMap)(Whole, F) end, fun(X) -> [X] end)),
    %% `any` decides at the first it holds for, `all` and `splitWhile` at the
    %% first they do not
    ?assertEqual([1, 2], Called(fun(F) -> List(any)(Whole, F) end, fun(X) -> X >= 2 end)),
    ?assertEqual([1, 2], Called(fun(F) -> List(all)(Whole, F) end, fun(X) -> X < 2 end)),
    ?assertEqual([1, 2], Called(fun(F) -> List(splitWhile)(Whole, F) end, fun(X) -> X < 2 end)).

%% report Appendix E.2: mapFold answers the accumulator after the last
%% element and what step maps each element to, in order, and for the empty
%% list the accumulator and no element; step is called in the caller's
%% process on each element in order, so that one that receives takes the
%% caller's messages as they came, the effect carried. A regression test,
%% written after the code
map_fold_test() ->
    List = ern_named:functions('ern@list'),
    Running = fun(Sum, X) -> {Sum + X, Sum} end,
    ?assertEqual({0, []}, List(mapFold)([], 0, Running)),
    ?assertEqual({6, [0, 1, 3]}, List(mapFold)([1, 2, 3], 0, Running)),
    self() ! {taken, 10},
    self() ! {taken, 20},
    Received = fun(Acc, X) -> receive {taken, Count} -> {Acc + Count, X * Count} end end,
    ?assertEqual({30, [10, 40]}, List(mapFold)([1, 2], 0, Received)).

%% report Appendix E.2, §4.9: minimumBy and maximumBy answer the element
%% whose key is least or greatest by the key type's compare, which the
%% compiler supplies after the arguments the program writes, None for the
%% empty list, and the first of the elements whose keys are equal; the key
%% is called once for each element, in order. A key that is a tuple's field
%% picks the tuple. Written after the code
minimum_and_maximum_by_test() ->
    List = ern_named:functions('ern@list'),
    Compare = ern_named:function('ern@int', ['Int', compare]),
    Itself = fun(X) -> X end,
    ?assertEqual({'None', 'None'},
                 {List(minimumBy)([], Itself, Compare), List(maximumBy)([], Itself, Compare)}),
    ?assertEqual({{'Some', 7}, {'Some', 7}},
                 {List(minimumBy)([7], Itself, Compare), List(maximumBy)([7], Itself, Compare)}),
    Ages = [{bo, 3}, {ann, 1}, {cy, 3}, {di, 1}],
    Age = fun({_, Years}) -> Years end,
    ?assertEqual({{'Some', {ann, 1}}, {'Some', {bo, 3}}},
                 {List(minimumBy)(Ages, Age, Compare), List(maximumBy)(Ages, Age, Compare)}),
    Seen = fun(X) -> put(keyed, [X | get(keyed)]), X end,
    put(keyed, []),
    ?assertEqual({'Some', 1}, List(minimumBy)([3, 1, 2], Seen, Compare)),
    ?assertEqual([3, 1, 2], lists:reverse(get(keyed))).

%% report Appendix E.2, E.0 rule 2, §4.9: minimum and maximum answer the
%% element that is least or greatest by its type's compare, which the
%% compiler supplies after the list, None for the empty list, and the first
%% of the elements the order calls Equal. A regression test, written with
%% the code
minimum_and_maximum_test() ->
    List = ern_named:functions('ern@list'),
    Compare = ern_named:function('ern@int', ['Int', compare]),
    ?assertEqual({'None', 'None'}, {List(minimum)([], Compare), List(maximum)([], Compare)}),
    ?assertEqual({{'Some', 7}, {'Some', 7}},
                 {List(minimum)([7], Compare), List(maximum)([7], Compare)}),
    ?assertEqual({{'Some', 1}, {'Some', 3}},
                 {List(minimum)([3, 1, 2], Compare), List(maximum)([3, 1, 2], Compare)}),
    %% an order by the years alone, which calls bo and cy Equal, and ann and di
    ByYears = fun({_, Years}, {_, Others}) -> Compare(Years, Others) end,
    Ages = [{bo, 3}, {ann, 1}, {cy, 3}, {di, 1}],
    ?assertEqual({{'Some', {ann, 1}}, {'Some', {bo, 3}}},
                 {List(minimum)(Ages, ByYears), List(maximum)(Ages, ByYears)}).

%% report §12.2: foreign code receives a Map as a map from each key's term to
%% its value's term, and a Set as a version 2 set, which is a map from each
%% element to []. A regression test, written after the report gave the terms
map_set_terms_test() ->
    in_run(fun() ->
               Map = ern_named:functions('ern@map'),
               Set = ern_named:functions('ern@set'),
               ?assertEqual(#{a => 1}, Map(put)(Map(empty)(), a, 1)),
               ?assertEqual(#{a => []}, Set(put)(Set(empty)(), a)),
               ?assertEqual(#{a => [], b => []}, Set(fromList)([b, a, b]))
           end).

%% Body run as a program's entry point, so that the standard library's
%% bindings have their values, the system processes their initializers
%% name among them, as a run's start gives them (report §8.5), and what it
%% raised, a failed assertion among them, raised again in the test's own
%% process.
in_run(Body) ->
    Self = self(),
    ok = ern_rt:run_main(fun() ->
                             Outcome = try {returned, Body()}
                                       catch Class:Error:Stack -> {raised, Class, Error, Stack}
                                       end,
                             Self ! {in_run, Outcome}
                         end, <<"in_run">>, ern_helpers:quiet()),
    receive
        {in_run, {returned, Value}} -> Value;
        {in_run, {raised, Class, Error, Stack}} -> erlang:raise(Class, Error, Stack)
    end.

%% report Appendix E.3, §3.10
map_test() ->
    %% report §8.5: Map.empty is a top-level let, evaluated at program start
    in_run(fun map_operations/0).

map_operations() ->
    Map = ern_named:functions('ern@map'),
    Empty = Map(empty)(),
    ?assertEqual(true, Map(isEmpty)(Empty)),
    Filled = Map(put)(Map(put)(Empty, a, 1), b, 2),
    ?assertEqual(2, Map(size)(Filled)),
    ?assertEqual(true, Map(contains)(Filled, a)),
    ?assertEqual({'Some', 2}, Map(get)(Filled, b)),
    ?assertEqual('None', Map(get)(Filled, c)),
    ?assertEqual(1, Map(size)(Map(remove)(Filled, a))),
    Count = fun({'Some', V}) -> V + 1; ('None') -> 0 end,
    ?assertEqual({'Some', 2}, Map(get)(Map(update)(Filled, a, Count), a)),
    ?assertEqual({'Some', 0}, Map(get)(Map(update)(Filled, z, Count), z)),
    ?assertEqual([a, b], lists:sort(Map(keys)(Filled))),
    ?assertEqual([1, 2], lists:sort(Map(values)(Filled))),
    ?assertEqual({'Some', 20}, Map(get)(Map(map)(Filled, fun(_, V) -> V * 10 end), b)),
    ?assertEqual(3, Map(fold)(Filled, 0, fun(A, _, V) -> A + V end)),
    ?assert(Map(put)(Map(put)(Empty, a, 1), b, 2) =:= Map(put)(Map(put)(Empty, b, 2), a, 1)),
    ?assertEqual([{b, 2}], Map(toList)(Map(filter)(Filled, fun(_, V) -> V > 1 end))),
    ?assertEqual([{b, 20}], Map(toList)(Map(filterMap)(Filled, fun(_, 1) -> 'None';
                                                               (_, V) -> {'Some', V * 10} end))),
    ?assertEqual('Unit', Map(forEach)(Filled, fun(_, _) -> 'Unit' end)),
    ?assertEqual(true, Map(any)(Filled, fun(K, _) -> K =:= a end)),
    ?assertEqual(false, Map(all)(Filled, fun(_, V) -> V > 1 end)),
    ?assertEqual({'Some', {b, 2}}, Map(find)(Filled, fun(_, V) -> V =:= 2 end)),
    ?assertEqual('None', Map(find)(Filled, fun(_, V) -> V =:= 3 end)),
    ?assertEqual(Filled, Map(fromList)([{a, 0}, {a, 1}, {b, 2}])),
    ?assertEqual([{a, 1}, {b, 3}],
                 lists:sort(Map(toList)(Map(merge)(Filled, Map(fromList)([{b, 3}]))))),
    ?assertEqual([{a, 1}, {b, 2}], lists:sort(Map(toList)(Filled))).

%% report Appendix E.4, §3.10
set_test() ->
    in_run(fun set_operations/0).

set_operations() ->
    Set = ern_named:functions('ern@set'),
    ?assertEqual(true, Set(isEmpty)(Set(empty)())),
    Filled = Set(put)(Set(put)(Set(put)(Set(empty)(), 1), 2), 2),
    ?assertEqual(2, Set(size)(Filled)),
    ?assertEqual(true, Set(contains)(Filled, 2)),
    ?assertEqual(false, Set(contains)(Set(remove)(Filled, 2), 2)),
    ?assertEqual([1, 2, 3], lists:sort(Set(toList)(Set(union)(Filled, Set(fromList)([3]))))),
    ?assertEqual([2], Set(toList)(Set(intersection)(Filled, Set(fromList)([2, 3])))),
    ?assertEqual([1], Set(toList)(Set(difference)(Filled, Set(fromList)([2, 3])))),
    ?assertEqual(true, Set(isSubset)(Set(fromList)([2]), Filled)),
    ?assertEqual(false, Set(isSubset)(Filled, Set(fromList)([2]))),
    ?assert(Set(fromList)([1, 2]) =:= Set(fromList)([2, 1])),
    ?assertEqual([2, 4], lists:sort(Set(toList)(Set(map)(Filled, fun(X) -> X * 2 end)))),
    ?assertEqual([2], Set(toList)(Set(filter)(Filled, fun(X) -> X > 1 end))),
    ?assertEqual([20], Set(toList)(Set(filterMap)(Filled, fun(1) -> 'None';
                                                           (X) -> {'Some', X * 10}
                                                        end))),
    ?assertEqual('Unit', Set(forEach)(Filled, fun(_) -> 'Unit' end)),
    ?assertEqual(3, Set(fold)(Filled, 0, fun(A, X) -> A + X end)),
    ?assertEqual(true, Set(any)(Filled, fun(X) -> X > 1 end)),
    ?assertEqual(false, Set(all)(Filled, fun(X) -> X > 1 end)),
    ?assertEqual({'Some', 2}, Set(find)(Filled, fun(X) -> X > 1 end)),
    ?assertEqual('None', Set(find)(Filled, fun(X) -> X > 2 end)).

%% report Appendix E.3, E.4: `Map`'s and `Set`'s `any`, `all` and `find`,
%% answered by the first entry met, `all` again over every entry, and
%% `Map.forEach`, `Set.fold` and `Set.forEach` over every entry, of
%% 300,000, each in a process under `fullsweep_after` 0 that holds under a
%% tenth of the words of the list of the entries as each of its
%% collections begins. The map and the set are persistent terms, which the
%% process reads without a copy. A search answered by the first entry holds
%% under 200 words, and a walk of every entry about 14,000, as the host's
%% `maps:foreach/2` beneath `Map.forEach` does. A regression test: each made
%% the list of the entries before it looked, and held it whole, 1,500,000
%% words for the map and 600,000 for the set
map_set_walks_hold_no_list_test() ->
    Map = ern_named:functions('ern@map'),
    Set = ern_named:functions('ern@set'),
    Count = 300000,
    Entries = maps:from_list([{N, N} || N <- lists:seq(1, Count)]),
    Elements = sets:from_list(lists:seq(1, Count)),
    {First, First, _} = maps:next(maps:iterator(Entries)),
    {Element, [], _} = maps:next(maps:iterator(Elements)),
    persistent_term:put({?MODULE, entries}, Entries),
    persistent_term:put({?MODULE, elements}, Elements),
    Walk = fun(Key, Function, Args) ->
                   fun() -> apply(Function, [persistent_term:get({?MODULE, Key}) | Args]) end
           end,
    Holds = fun(_) -> true end,
    Fails = fun(_) -> false end,
    HoldsForEntry = fun(_, _) -> true end,
    MapWords = erts_debug:flat_size(maps:to_list(Entries)),
    SetWords = erts_debug:flat_size(sets:to_list(Elements)),
    Runs = [{'Map.any', Walk(entries, Map(any), [HoldsForEntry]), true, MapWords},
            {'Map.all', Walk(entries, Map(all), [fun(_, _) -> false end]), false, MapWords},
            {'Map.all every', Walk(entries, Map(all), [HoldsForEntry]), true, MapWords},
            {'Map.find', Walk(entries, Map(find), [HoldsForEntry]), {'Some', {First, First}},
             MapWords},
            {'Map.forEach', Walk(entries, Map(forEach), [fun(_, _) -> 'Unit' end]), 'Unit',
             MapWords},
            {'Set.any', Walk(elements, Set(any), [Holds]), true, SetWords},
            {'Set.all', Walk(elements, Set(all), [Fails]), false, SetWords},
            {'Set.all every', Walk(elements, Set(all), [Holds]), true, SetWords},
            {'Set.find', Walk(elements, Set(find), [Holds]), {'Some', Element}, SetWords},
            {'Set.fold', Walk(elements, Set(fold), [0, fun(Sum, N) -> Sum + N end]),
             Count * (Count + 1) div 2, SetWords},
            {'Set.forEach', Walk(elements, Set(forEach), [fun(_) -> 'Unit' end]), 'Unit',
             SetWords}],
    try
        ?assertEqual([], [{Name, Held, Words, Answer}
                          || {Name, Run, Expected, Words} <- Runs,
                             {Held, Answer} <- [held(Run)],
                             Answer =/= Expected orelse 10 * Held >= Words])
    after
        persistent_term:erase({?MODULE, entries}),
        persistent_term:erase({?MODULE, elements})
    end.

%% The most words a process of its own held in its heaps, its heap
%% fragments and its stack as any of its collections began, which the
%% host's trace of them reads, a collection after Run among them, and what
%% Run answers there, which the process sends after that collection.
held(Run) ->
    Self = self(),
    Pid = spawn_opt(fun() ->
                            receive
                                run ->
                                    Answer = Run(),
                                    erlang:garbage_collect(),
                                    Self ! {answered, self(), Answer}
                            end
                    end, [{fullsweep_after, 0}]),
    1 = erlang:trace(Pid, true, [garbage_collection]),
    Pid ! run,
    most_held(Pid, 0).

%% The most words the trace of Pid's collections shows as one began, and
%% then its answer.
most_held(Pid, Most) ->
    receive
        {trace, Pid, Begun, Info} when Begun =:= gc_minor_start; Begun =:= gc_major_start ->
            Words = lists:sum([Size || {Kind, Size} <- Info,
                                       lists:member(Kind, [heap_size, old_heap_size, mbuf_size,
                                                           stack_size])]),
            most_held(Pid, max(Most, Words));
        {trace, Pid, _, _} ->
            most_held(Pid, Most);
        {answered, Pid, Answer} ->
            {Most, Answer}
    end.

%% report Appendix E.5, E.0 rule 1: the searches written over indexOf match
%% whole graphemes, so a letter under a combining mark is not found alone;
%% an empty part is at the start and the end; the trims strip White_Space
%% by Char.isSpace, U+00A0 and U+3000 among it and U+200E not; case mapping
%% is full, without the rules of a language or a context (the log's *A
%% Search Begins Where a Grapheme Does*).
string_graphemes_test() ->
    String = ern_named:functions('ern@string'),
    Composed = <<"e\x{301}"/utf8>>,
    ?assertEqual(false, String(contains)(Composed, <<"e">>)),
    ?assertEqual([Composed], String(split)(Composed, <<"e">>)),
    ?assertEqual(false, String(startsWith)(Composed, <<"e">>)),
    ?assertEqual(false, String(endsWith)(<<"ae\x{301}"/utf8>>, <<"\x{301}"/utf8>>)),
    ?assertEqual(Composed, String(replace)(Composed, <<"e">>, <<"x">>)),
    ?assertEqual([<<"a">>, <<"b">>, <<>>], String(split)(<<"a,b,">>, <<",">>)),
    ?assertEqual(true, String(contains)(<<"abc">>, <<>>)),
    ?assertEqual(true, String(startsWith)(<<"abc">>, <<>>)),
    ?assertEqual(true, String(endsWith)(<<"abc">>, <<>>)),
    ?assertEqual(<<"a">>, String(trim)(<<"\x{a0}a\x{3000}"/utf8>>)),
    ?assertEqual(<<"\x{200e}a"/utf8>>, String(trimStart)(<<" \x{200e}a"/utf8>>)),
    ?assertEqual(<<"a ">>, String(trimStart)(<<"\r\n a ">>)),
    ?assertEqual(<<" a">>, String(trimEnd)(<<" a \r\n">>)),
    %% report Appendix E.5, E.0 rule 1: a grapheme is removed by its first
    %% code point, a space that a combining mark joins among them, and one a
    %% prepended code point begins is kept; `trimEnd` is Ernest over the
    %% private `lastGrapheme`, which splits from an ASCII byte near the end
    %% and steps back to the one before where that leaves one grapheme: a
    %% line feed after a carriage return, a long cluster, flags and a joined
    %% emoji before a space, and text with no ASCII, split whole. A
    %% regression test (the log's *Three Scans on a Value*, *What Erlang
    %% Held, Moved*)
    ?assertEqual(<<"a">>, String(trimEnd)(<<"a \x{301}\t"/utf8>>)),
    ?assertEqual(<<"a\x{600} "/utf8>>, String(trimEnd)(<<"a\x{600} \n"/utf8>>)),
    ?assertEqual(<<"é"/utf8>>, String(trimEnd)(<<"é\x{3000}"/utf8>>)),
    ?assertEqual(<<>>, String(trimEnd)(<<" \r\n\x{2028}"/utf8>>)),
    ?assertEqual(<<>>, String(trimEnd)(<<>>)),
    ?assertEqual(<<"a">>, String(trimEnd)(<<"a\r\n\r\n">>)),
    ?assertEqual(<<>>, String(trimEnd)(<<"\r\n">>)),
    Cluster = unicode:characters_to_binary([$a | lists:duplicate(300, 16#301)]),
    ?assertEqual(Cluster, String(trimEnd)(<<Cluster/binary, " \x{301} "/utf8>>)),
    ?assertEqual(<<"\x{1F1F8}\x{1F1EA}\x{1F1F8}"/utf8>>,
                 String(trimEnd)(<<"\x{1F1F8}\x{1F1EA}\x{1F1F8} "/utf8>>)),
    ?assertEqual(<<"\x{1F468}\x{200D}\x{1F469}"/utf8>>,
                 String(trimEnd)(<<"\x{1F468}\x{200D}\x{1F469}\x{3000} \n"/utf8>>)),
    ?assertEqual(<<"éé"/utf8>>, String(trimEnd)(<<"éé\x{3000}\x{2003}"/utf8>>)),
    ?assertEqual(<<"\x{915}\x{94D}\x{937}"/utf8>>,
                 String(trimEnd)(<<"\x{915}\x{94D}\x{937} \x{A0}"/utf8>>)),
    ?assertEqual(<<"SS">>, String(toUpper)(<<"ß"/utf8>>)),
    ?assertEqual(<<"σασ"/utf8>>, String(toLower)(<<"ΣΑΣ"/utf8>>)),
    ?assertEqual('Less', String(['String', compare])(<<"z">>, <<"é"/utf8>>)).

%% report Appendix E.5: a search matches whole graphemes, beginning where
%% the string's own graphemes begin as well as ending where they end, so
%% `split` and `replace` keep every grapheme whole; `lines` ends a line at
%% a carriage return with a line feed, one grapheme, as at a line feed. A
%% regression test: a part that began inside a grapheme, a lone combining
%% mark, the line feed of a carriage return's, one person of a joined emoji,
%% was found there, and splitting at it lost the grapheme's first part
string_searches_begin_at_a_grapheme_test() ->
    String = ern_named:functions('ern@string'),
    Mark = <<"\x{301}"/utf8>>,
    Family = <<"x\x{1F468}\x{200D}\x{1F469}y"/utf8>>,
    ?assertEqual('None', String(indexOf)(<<"e\x{301}x"/utf8>>, Mark)),
    ?assertEqual([<<"e\x{301}x"/utf8>>], String(split)(<<"e\x{301}x"/utf8>>, Mark)),
    ?assertEqual([<<"a\r\nb">>], String(split)(<<"a\r\nb">>, <<"\n">>)),
    ?assertEqual(Family, String(replace)(Family, <<"\x{1F469}"/utf8>>, <<"X">>)),
    ?assertEqual({'Some', 2}, String(lastIndexOf)(<<"aa\x{301}a"/utf8>>, <<"a">>)),
    ?assertEqual([<<"a">>, <<"b">>], String(lines)(<<"a\r\nb\r\n">>)),
    ?assertEqual([<<"a">>, <<"b">>], String(lines)(<<"a\nb">>)).

%% report Appendix E.5: `words` splits at runs of White_Space, the Unicode
%% property, a no-break space and a line separator among them, and gives
%% no empty word. Written with the code
string_words_test() ->
    String = ern_named:functions('ern@string'),
    ?assertEqual([], String(words)(<<>>)),
    ?assertEqual([<<"a">>], String(words)(<<"a">>)),
    ?assertEqual([<<"a">>, <<"b">>, <<"c">>],
                 String(words)(<<" a\x{A0}b\x{2028}\r\n c "/utf8>>)),
    ?assertEqual([<<"e\x{301}"/utf8>>], String(words)(<<"e\x{301}"/utf8>>)).

%% report Appendix E.5: `words` at the edges of its walk of the graphemes.
%% A space with a combining mark is one grapheme, whitespace by its first
%% code point; a prepend code point joins the space after it into a
%% grapheme that is no whitespace, and at the text's end the host answers
%% the rest of the text in another form than a binary
string_words_edges_test() ->
    String = ern_named:functions('ern@string'),
    Words = String(words),
    ?assertEqual([], Words(<<" \t\n">>)),
    ?assertEqual([<<"a">>, <<"b">>], Words(<<"a\t\n\r\n \x{A0}\x{3000}b"/utf8>>)),
    ?assertEqual([], Words(<<" \x{301}"/utf8>>)),
    ?assertEqual([<<"a">>, <<"b">>], Words(<<"a \x{301}b"/utf8>>)),
    ?assertEqual([<<"e\x{301}"/utf8>>, <<"x\x{301}y"/utf8>>],
                 Words(<<"\re\x{301} x\x{301}y\r\n"/utf8>>)),
    ?assertEqual([<<"a\x{600} b"/utf8>>], Words(<<"a\x{600} b"/utf8>>)),
    ?assertEqual([<<"a">>, <<"\x{600}"/utf8>>], Words(<<"a \x{600}"/utf8>>)),
    ?assertEqual([<<"a\x{600}\x{600}"/utf8>>], Words(<<"a\x{600}\x{600}"/utf8>>)),
    ?assertEqual([<<"\x{600}"/utf8>>, <<"b">>], Words(<<"\x{600}\r\nb"/utf8>>)),
    ?assertEqual([<<"one">>, <<"two">>], Words(<<"one two">>)).

%% report Appendix E.5: `words` of 1 MB that holds one word, and of 1 MB of
%% whitespace alone, each within four times the text. A regression test:
%% the text was made a list of every grapheme before any word was read
string_words_bounded_test() ->
    String = ern_named:functions('ern@string'),
    Word = binary:copy(<<"a">>, ?STRING_SIZE),
    ?assertEqual([Word], bounded(String(words), Word)),
    ?assertEqual([], bounded(String(words), binary:copy(<<" ">>, ?STRING_SIZE))).

%% report Appendix E.5: `toAsciiLower` and `toAsciiUpper` of 1 MB, each
%% within four times the text. A regression test: the text was made a list
%% of every code point, and the answer built from a second
string_ascii_cases_bounded_test() ->
    String = ern_named:functions('ern@string'),
    Mixed = binary:copy(<<"ÅbC\x{3000}d"/utf8>>, ?STRING_SIZE div 8),
    ?assertEqual(binary:copy(<<"Åbc\x{3000}d"/utf8>>, ?STRING_SIZE div 8),
                 bounded(String(toAsciiLower), Mixed)),
    ?assertEqual(binary:copy(<<"ÅBC\x{3000}D"/utf8>>, ?STRING_SIZE div 8),
                 bounded(String(toAsciiUpper), Mixed)).

%% report Appendix E.24: a failing `equal` of two strings of 1 MB that
%% part near the end, near the start, and where one is the other's prefix,
%% each within 200 times the text. `Io.show` of the two texts alone needs
%% about 153 times, and `equal` beside it no more. A regression test: the
%% two texts were made a list of every grapheme each to find where they
%% part, which needed about 284 times
test_equal_parting_bounded_test() ->
    Test = ern_named:functions('ern@test'),
    Text = binary:copy(<<"a">>, ?STRING_SIZE),
    Parted = fun(Actual, Expected) ->
                     parted(within(fun() -> Test(equal)(Actual, Expected, string) end,
                                   200 * ?STRING_SIZE))
             end,
    ?assertEqual(?STRING_SIZE + 2, Parted(<<Text/binary, "x">>, <<Text/binary, "y">>)),
    ?assertEqual(2, Parted(<<"x", Text/binary>>, <<"y", Text/binary>>)),
    ?assertEqual(?STRING_SIZE + 2, Parted(Text, <<Text/binary, "z">>)).

%% Where a failure of `equal` says its texts part, `unparted` where it
%% says nothing of it, or what came instead of a failure, `killed` among
%% it.
parted({'Failed', Failure}) ->
    case binary:split(Failure, <<", differing at character ">>) of
        [_, At] -> binary_to_integer(At);
        [_] -> unparted
    end;
parted(Other) ->
    Other.

%% report Appendix E.2: `repeat`, `range`, `partition`, `splitWhile` and
%% `tryMap` of 100,000 elements, each in a process whose stack holds under
%% a tenth of its answer's words at every collection, as the host's
%% `lists:duplicate/2`, `lists:seq/2`, `lists:partition/2` and
%% `lists:splitwith/2` hold. A regression test: each recursed in the body,
%% a frame for each element, which held half to twice its answer's words
%% on the stack here, and at 10 million elements 1.5 to 5 times what the
%% host's counterpart held
list_builders_loop_test() ->
    List = ern_named:functions('ern@list'),
    Count = 100000,
    Whole = lists:seq(1, Count),
    Even = fun(N) -> N rem 2 =:= 0 end,
    Runs = [{repeat, fun() -> List(repeat)(7, Count) end, lists:duplicate(Count, 7)},
            {range, fun() -> List(range)(1, Count) end, Whole},
            {partition, fun() -> List(partition)(Whole, Even) end, lists:partition(Even, Whole)},
            {splitWhile, fun() -> List(splitWhile)(Whole, fun(N) -> N > 0 end) end, {Whole, []}},
            {tryMap, fun() -> List(tryMap)(Whole, fun(N) -> {'Right', N} end) end,
             {'Right', Whole}}],
    ?assertEqual([], [{Name, Stack, erts_debug:flat_size(Answer), Answer =:= Expected}
                      || {Name, Run, Expected} <- Runs,
                         {Stack, Answer} <- [stacked(Run)],
                         Answer =/= Expected orelse 10 * Stack >= erts_debug:flat_size(Answer)]).

%% What Function answers for Text, run where its heap and the binaries it
%% refers to may not pass four times the text. The four are the text, an
%% answer no larger, room for the answer to grow into as it is appended
%% to, and the collector's copies of a heap that holds a few terms at once.
bounded(Function, Text) ->
    within(fun() -> Function(Text) end, 4 * byte_size(Text)).

%% What Run answers, run in a process of its own that the host ends where
%% its heap and the binaries it refers to pass Bytes, or why the process
%% ended otherwise, `killed` where the host ended it.
within(Run, Bytes) ->
    Limit = #{size => Bytes div erlang:system_info(wordsize),
              kill => true, error_logger => false, include_shared_binaries => true},
    {Pid, Monitor} = spawn_opt(fun() -> exit({answered, Run()}) end,
                               [monitor, {max_heap_size, Limit}]),
    receive
        {'DOWN', Monitor, process, Pid, {answered, Answer}} -> Answer;
        {'DOWN', Monitor, process, Pid, Reason} -> Reason
    end.

%% The most words a process of its own held on its stack at any of its
%% collections, which the host's trace of them reads, and what Run answers
%% there, which the process sends after them.
stacked(Run) ->
    Self = self(),
    Pid = spawn(fun() -> receive run -> Self ! {answered, self(), Run()} end end),
    1 = erlang:trace(Pid, true, [garbage_collection]),
    Pid ! run,
    most_stacked(Pid, 0).

%% The most words on the stack the trace of Pid's collections shows, and
%% then its answer.
most_stacked(Pid, Most) ->
    receive
        {trace, Pid, _, Info} ->
            {stack_size, Stack} = lists:keyfind(stack_size, 1, Info),
            most_stacked(Pid, max(Most, Stack));
        {answered, Pid, Answer} ->
            {Most, Answer}
    end.

%% report Appendix E.5: `split`, `lines` and `replace` read the string
%% once, so that 64,000 parts take a fraction of EUnit's five seconds. A
%% regression test (the log's *The Release Review's Wrong Results*)
string_split_reads_once_test() ->
    String = ern_named:functions('ern@string'),
    Text = iolist_to_binary(lists:duplicate(64000, <<"abcd,">>)),
    ?assertEqual(64001, length(String(split)(Text, <<",">>))),
    ?assertEqual(64000, length(String(lines)(binary:replace(Text, <<",">>, <<"\n">>, [global])))),
    ?assertEqual(byte_size(Text), byte_size(String(replace)(Text, <<",">>, <<";">>))).

%% report Appendix E.5: `splitOnce` is `split`'s first part and the rest:
%% where it answers the two strings, `split` gives the first followed by the
%% parts of the second, and where it answers None, the text alone. It
%% matches whole graphemes as `split` does, and an empty separator answers
%% None. Written with the function
string_split_once_test() ->
    String = ern_named:functions('ern@string'),
    Composed = <<"e\x{301},x"/utf8>>,
    ?assertEqual({'Some', {<<"a">>, <<"b=c">>}}, String(splitOnce)(<<"a=b=c">>, <<"=">>)),
    ?assertEqual({'Some', {<<>>, <<>>}}, String(splitOnce)(<<"=">>, <<"=">>)),
    ?assertEqual('None', String(splitOnce)(<<"abc">>, <<"=">>)),
    ?assertEqual('None', String(splitOnce)(<<>>, <<"=">>)),
    ?assertEqual('None', String(splitOnce)(<<"abc">>, <<>>)),
    ?assertEqual('None', String(splitOnce)(<<"a\r\nb">>, <<"\n">>)),
    ?assertEqual('None', String(splitOnce)(<<"e\x{301}x"/utf8>>, <<"\x{301}"/utf8>>)),
    ?assertEqual({'Some', {<<"e\x{301}"/utf8>>, <<"x">>}}, String(splitOnce)(Composed, <<",">>)),
    [?assertEqual(String(split)(Text, Separator),
                  case String(splitOnce)(Text, Separator) of
                      {'Some', {Before, After}} -> [Before | String(split)(After, Separator)];
                      'None' -> [Text]
                  end)
     || Text <- [<<>>, <<"a">>, <<"a,b">>, <<",a,,b,">>, <<"a\r\nb">>, Composed],
        Separator <- [<<",">>, <<"\n">>, <<>>, <<"a,">>]].

%% report Appendix E.5: `drop` is a slice to the end, in graphemes, and walks
%% only what it drops, so that a scan by it costs what the text's size does
string_drop_test() ->
    String = ern_named:functions('ern@string'),
    Drop = String(drop),
    ?assertEqual(<<"llo">>, Drop(<<"hello">>, 2)),
    ?assertEqual(<<"hello">>, Drop(<<"hello">>, 0)),
    ?assertEqual(<<"hello">>, Drop(<<"hello">>, -1)),
    ?assertEqual(<<>>, Drop(<<"hello">>, 5)),
    ?assertEqual(<<>>, Drop(<<"hello">>, 9)),
    ?assertEqual(<<>>, Drop(<<>>, 1)),
    ?assertEqual(<<"x">>, Drop(<<"e\x{301}x"/utf8>>, 1)),
    ?assertEqual(<<"x">>, Drop(<<"\r\nx">>, 1)),
    [?assertEqual(String(slice)(Text, Index, String(size)(Text)), Drop(Text, Index))
     || Text <- [<<"héllo"/utf8>>, <<"e\x{301}\r\n😀x"/utf8>>, <<>>],
        Index <- lists:seq(-1, 7)].

%% report Appendix E.5: the text after a prefix and before a suffix, each
%% found as whole graphemes, as `startsWith` and `endsWith` find it
string_strip_test() ->
    String = ern_named:functions('ern@string'),
    Prefix = String(stripPrefix),
    Suffix = String(stripSuffix),
    ?assertEqual({'Some', <<"value">>}, Prefix(<<"key=value">>, <<"key=">>)),
    ?assertEqual('None', Prefix(<<"value">>, <<"key=">>)),
    ?assertEqual({'Some', <<>>}, Prefix(<<"key">>, <<"key">>)),
    ?assertEqual({'Some', <<"key">>}, Prefix(<<"key">>, <<>>)),
    ?assertEqual('None', Prefix(<<"ke">>, <<"key">>)),
    ?assertEqual('None', Prefix(<<"e\x{301}x"/utf8>>, <<"e">>)),
    ?assertEqual({'Some', <<"x">>}, Prefix(<<"e\x{301}x"/utf8>>, <<"e\x{301}"/utf8>>)),
    %% a prefix whose bytes begin the text and which ends inside a grapheme
    %% of it, after a pair of regional indicators, a virama and a carriage
    %% return, and one that ends where a grapheme does; the cases of
    %% docs/otp_bugs.md's report 21, written with the walk made once
    ?assertEqual({'Some', <<"\x{1F1F8}"/utf8>>},
                 Prefix(<<"\x{1F1EA}\x{1F1EA}\x{1F1F8}"/utf8>>, <<"\x{1F1EA}\x{1F1EA}"/utf8>>)),
    ?assertEqual('None', Prefix(<<"\x{1F1EA}\x{1F1EA}\x{1F1EA}\x{1F1F8}"/utf8>>,
                                <<"\x{1F1EA}\x{1F1EA}\x{1F1EA}"/utf8>>)),
    ?assertEqual('None', Prefix(<<"\x{915}\x{94D}\x{915}"/utf8>>, <<"\x{915}\x{94D}"/utf8>>)),
    ?assertEqual('None', Prefix(<<"line\r\nnext">>, <<"line\r">>)),
    ?assertEqual({'Some', <<"next">>}, Prefix(<<"line\r\nnext">>, <<"line\r\n">>)),
    ?assertEqual({'Some', <<"page">>}, Suffix(<<"page.md">>, <<".md">>)),
    ?assertEqual('None', Suffix(<<"page">>, <<".md">>)),
    ?assertEqual({'Some', <<>>}, Suffix(<<"key">>, <<"key">>)),
    ?assertEqual({'Some', <<"key">>}, Suffix(<<"key">>, <<>>)),
    ?assertEqual('None', Suffix(<<"ey">>, <<"key">>)),
    ?assertEqual('None', Suffix(<<"xe\x{301}"/utf8>>, <<"\x{301}"/utf8>>)),
    ?assertEqual('None', Suffix(<<"a\r\n">>, <<"\n">>)).

%% report Appendix E.5, and CLAUDE.md's *What the user wants of Ernest*:
%% `stripSuffix` compares the bytes and finds once whether a grapheme
%% begins where its suffix does, so that on a text with no ASCII its work
%% grows with the text, not with the text times the suffix's graphemes. The
%% work is the host's count of the caller's reductions, for a text whose
%% last tenth is the suffix and for one four times as long: the product
%% grows sixteen times, the text four, and the bound is eight. A regression
%% test, seen failing on the code that counted the suffix back a grapheme
%% at a time, each split from the text's start (the log's *What Got Slower,
%% and the Bench's Row*)
string_strip_suffix_reads_once_test_() ->
    {timeout, 60, fun() ->
                      One = strip_suffix_reductions(2000),
                      ?assert(strip_suffix_reductions(8000) < 8 * One)
                  end}.

%% The reductions of `stripSuffix` over Count ideographs, the last tenth of
%% them the suffix.
strip_suffix_reductions(Count) ->
    Strip = (ern_named:functions('ern@string'))(stripSuffix),
    Text = binary:copy(<<"日"/utf8>>, Count),
    Suffix = binary:copy(<<"日"/utf8>>, Count div 10),
    {reductions, Before} = erlang:process_info(self(), reductions),
    {'Some', _} = Strip(Text, Suffix),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% report Appendix E.5: `lines` splits the bytes over a function of the
%% host's, and `stripSuffix` finds where its suffix begins from the text's
%% end over a private primitive, and each answers as it did when `lines`
%% split the graphemes and `stripSuffix` sliced the text from its start,
%% the old definitions written here over `split`, `slice` and `size`: for
%% the cases named, and for every text of up to three pieces from places
%% text is hard, with each of its tails by code point and a few strings
%% beside as the suffix. Written with the change (the log's *The Round's
%% Library Functions Family*)
string_lines_and_strip_suffix_as_before_test() ->
    String = ern_named:functions('ern@string'),
    {Lines, Strip, Ends} = {String(lines), String(stripSuffix), String(endsWith)},
    Old = #{split => String(split), slice => String(slice), size => String(size)},
    Named = [<<"a\nb\n">>, <<"a\r\nb">>, <<"a\n\n">>, <<"\n">>, <<"\r\r\n">>, <<"a\r">>,
             <<"\r\n\r\n">>, <<"é\x{301}\nx"/utf8>>, <<>>, <<"\n\x{301}x\r\n\x{301}"/utf8>>],
    ?assertEqual([<<"a">>, <<>>], Lines(<<"a\n\n">>)),
    ?assertEqual([<<"\r">>], Lines(<<"\r\r\n">>)),
    Pieces = [<<"a">>, <<" ">>, <<"\r">>, <<"\n">>, <<"\x{301}"/utf8>>, <<"é"/utf8>>,
              <<"\x{1F1F8}"/utf8>>, <<"\x{1F1EA}"/utf8>>, <<"\x{1100}"/utf8>>,
              <<"\x{1161}"/utf8>>, <<"\x{11A8}"/utf8>>, <<"\x{600}"/utf8>>,
              <<"\x{200D}"/utf8>>, <<"\x{1F468}"/utf8>>, <<"\x{915}"/utf8>>, <<"\x{94D}"/utf8>>],
    Texts = Named ++ [iolist_to_binary(Chosen)
                      || Count <- [1, 2, 3], Chosen <- chosen(Pieces, Count)],
    [?assertEqual({Text, old_lines(Old, Text)}, {Text, Lines(Text)}) || Text <- Texts],
    NamedSuffixes =
        [{<<"e\x{301}"/utf8>>, <<"\x{301}"/utf8>>},
         {<<"a\r\n">>, <<"\n">>},
         {<<"\x{1F1F8}\x{1F1EA}\x{1F1F8}\x{1F1EA}"/utf8>>, <<"\x{1F1F8}\x{1F1EA}"/utf8>>},
         {<<"\x{1F1F8}\x{1F1EA}\x{1F1F8}\x{1F1EA}"/utf8>>, <<"\x{1F1EA}\x{1F1F8}\x{1F1EA}"/utf8>>},
         {<<"\x{1100}\x{1161}\x{11A8}"/utf8>>, <<"\x{11A8}"/utf8>>},
         {<<"\x{1100}\x{1161}\x{11A8}"/utf8>>, <<"\x{1100}\x{1161}\x{11A8}"/utf8>>},
         {<<"中文字"/utf8>>, <<"文字"/utf8>>},
         {<<"中文字"/utf8>>, <<"字字"/utf8>>},
         {<<"page">>, <<"page.md">>},
         {<<"page.md">>, <<"page.md">>},
         {<<"page.md">>, <<>>},
         {<<>>, <<>>}],
    ?assertEqual({'Some', <<"中"/utf8>>}, Strip(<<"中文字"/utf8>>, <<"文字"/utf8>>)),
    ?assertEqual('None', Strip(<<"\x{1100}\x{1161}\x{11A8}"/utf8>>, <<"\x{11A8}"/utf8>>)),
    Pairs = NamedSuffixes
        ++ [{Text, Suffix} || Text <- Texts,
                              Suffix <- tails(Text) ++ [<<"\n">>, <<"\x{301}"/utf8>>, <<"aa">>,
                                                        <<"\x{1F1F8}\x{1F1EA}"/utf8>>]],
    [?assertEqual({Text, Suffix, old_strip_suffix(Old, Text, Suffix)},
                  {Text, Suffix, Strip(Text, Suffix)})
     || {Text, Suffix} <- Pairs],
    [?assertEqual(Strip(Text, Suffix) =/= 'None', Ends(Text, Suffix)) || {Text, Suffix} <- Pairs].

%% Every list of Count of the pieces, a piece chosen again among them.
chosen(_, 0) -> [[]];
chosen(Pieces, Count) -> [[Piece | Rest] || Piece <- Pieces, Rest <- chosen(Pieces, Count - 1)].

%% The text after each of its code points, the whole and the empty among
%% them.
tails(Text) ->
    Chars = unicode:characters_to_list(Text),
    [unicode:characters_to_binary(lists:nthtail(Count, Chars))
     || Count <- lists:seq(0, length(Chars))].

%% `lines` as it was written over the graphemes' split.
old_lines(_, <<>>) ->
    [];
old_lines(#{split := Split}, Text) ->
    Parts = lists:append([Split(Part, <<"\n">>) || Part <- Split(Text, <<"\r\n">>)]),
    case lists:last(Parts) of
        <<>> -> lists:droplast(Parts);
        _ -> Parts
    end.

%% `stripSuffix` as it was written, the text sliced from its start to as
%% many graphemes before its end as the suffix holds.
old_strip_suffix(#{slice := Slice, size := Size}, Text, Suffix) ->
    case binary:longest_common_suffix([Text, Suffix]) =:= byte_size(Suffix) of
        true ->
            Before = Slice(Text, 0, Size(Text) - Size(Suffix)),
            case byte_size(Before) + byte_size(Suffix) =:= byte_size(Text) of
                true -> {'Some', Before};
                false -> 'None'
            end;
        false ->
            'None'
    end.

%% report Appendix E.5: a search finds no carriage return in a carriage
%% return and a line feed, and a code point is found through `toList`
string_code_point_test() ->
    String = ern_named:functions('ern@string'),
    List = ern_named:functions('ern@list'),
    ?assertEqual(false, String(contains)(<<"\r\n">>, <<"\r">>)),
    ?assertEqual(true, List(contains)(String(toList)(<<"\r\n">>), $\r)).

%% report Appendix E.5: each byte that begins no character is one U+FFFD,
%% and a cut character shows byte by byte where nothing can finish it
from_utf8_lossy_test() ->
    String = ern_named:functions('ern@string'),
    Stray = <<16#FFFD/utf8>>,
    Lossy = String(fromUtf8Lossy),
    ?assertEqual(<<"héllo"/utf8>>, Lossy(<<"héllo"/utf8>>)),
    ?assertEqual(<<>>, Lossy(<<>>)),
    ?assertEqual(<<"h", Stray/binary, "i">>, Lossy(<<104, 255, 105>>)),
    ?assertEqual(<<Stray/binary, Stray/binary, "i">>, Lossy(<<226, 130, 105>>)),
    ?assertEqual(<<Stray/binary, Stray/binary>>, Lossy(<<226, 130>>)),
    %% a surrogate's encoding and an overlong one are not characters
    ?assertEqual(binary:copy(Stray, 3), Lossy(<<237, 160, 128>>)),
    ?assertEqual(binary:copy(Stray, 2), Lossy(<<192, 128>>)),
    ?assertEqual(<<"é"/utf8, Stray/binary, "é"/utf8, Stray/binary>>,
                 Lossy(<<"é"/utf8, 128, "é"/utf8, 245>>)),
    %% what a stray byte costs is what the input's size does
    Long = binary:copy(<<255>>, 100000),
    ?assertEqual(binary:copy(Stray, 100000), Lossy(Long)).

%% report Appendix E.5: a piece's text and the bytes of a character it ends
%% inside, for the next piece; cut at every place, the pieces read as the
%% whole does
from_utf8_piece_test() ->
    String = ern_named:functions('ern@string'),
    Stray = <<16#FFFD/utf8>>,
    Piece = String(fromUtf8Piece),
    ?assertEqual({<<"hi">>, <<>>}, Piece(<<"hi">>)),
    ?assertEqual({<<>>, <<>>}, Piece(<<>>)),
    ?assertEqual({<<"h">>, <<226>>}, Piece(<<104, 226>>)),
    ?assertEqual({<<"h">>, <<226, 130>>}, Piece(<<104, 226, 130>>)),
    ?assertEqual({<<"h">>, <<240, 159, 152>>}, Piece(<<104, 240, 159, 152>>)),
    ?assertEqual({<<"h", Stray/binary>>, <<226>>}, Piece(<<104, 255, 226>>)),
    ?assertEqual({<<"€"/utf8>>, <<>>}, Piece(<<226, 130, 172>>)),
    %% a byte's form asks for more, though no character can follow it
    ?assertEqual({<<>>, <<245>>}, Piece(<<245>>)),
    ?assertEqual({<<>>, <<192>>}, Piece(<<192>>)),
    ?assertEqual({binary:copy(Stray, 4), <<>>}, Piece(<<245, 128, 128, 128>>)),
    %% a byte no form has does not wait
    ?assertEqual({Stray, <<>>}, Piece(<<255>>)),
    Whole = <<"a€b"/utf8, 255, "😀é"/utf8, 245, 65, 226, 130>>,
    Read = fun(Left, Right) ->
                   {Text, Cut} = Piece(Left),
                   {After, End} = Piece(<<Cut/binary, Right/binary>>),
                   <<Text/binary, After/binary, (String(fromUtf8Lossy)(End))/binary>>
           end,
    [?assertEqual(String(fromUtf8Lossy)(Whole),
                  Read(binary:part(Whole, 0, At), binary:part(Whole, At, byte_size(Whole) - At)))
     || At <- lists:seq(0, byte_size(Whole))].

%% report Appendix E.5, §9.6
string_test() ->
    String = ern_named:functions('ern@string'),
    ?assertEqual(2, String(size)(<<"hé"/utf8>>)),
    ?assertEqual(true, String(isEmpty)(<<>>)),
    ?assertEqual(true, String(contains)(<<"hello">>, <<"ell">>)),
    ?assertEqual({'Some', 2}, String(indexOf)(<<"hello">>, <<"ll">>)),
    ?assertEqual('None', String(indexOf)(<<"hello">>, <<"x">>)),
    ?assertEqual({'Some', 3}, String(lastIndexOf)(<<"hello">>, <<"l">>)),
    ?assertEqual(true, String(startsWith)(<<"hello">>, <<"he">>)),
    ?assertEqual(false, String(startsWith)(<<"hello">>, <<"lo">>)),
    ?assertEqual(true, String(endsWith)(<<"héllo"/utf8>>, <<"llo">>)),
    ?assertEqual(false, String(endsWith)(<<"he">>, <<"hello">>)),
    ?assertEqual(<<"hella wald">>, String(replace)(<<"hello wold">>, <<"o">>, <<"a">>)),
    ?assertEqual(<<"abc">>, String(replace)(<<"abc">>, <<>>, <<"x">>)),
    %% report Appendix E.5: an end index, not a count
    ?assertEqual(<<"éll"/utf8>>, String(slice)(<<"héllo"/utf8>>, 1, 4)),
    ?assertEqual(<<"el">>, String(slice)(<<"hello">>, 1, 3)),
    ?assertEqual(<<>>, String(slice)(<<"hello">>, 2, 2)),
    ?assertEqual(<<"lo">>, String(slice)(<<"hello">>, 3, 10)),
    ?assertEqual(<<>>, String(slice)(<<"hello">>, -1, -1)),
    ?assertEqual(<<"007">>, String(padStart)(<<"7">>, 3, <<"0">>)),
    ?assertEqual(<<"7  ">>, String(padEnd)(<<"7">>, 3, <<" ">>)),
    ?assertEqual(<<"hello">>, String(padStart)(<<"hello">>, 3, <<"0">>)),
    %% report Appendix E.5: the pad is text, its copies cut to fit, and an
    %% empty pad adds none
    ?assertEqual(<<"ab-7">>, String(padStart)(<<"7">>, 4, <<"ab-">>)),
    ?assertEqual(<<"7éaé"/utf8>>, String(padEnd)(<<"7">>, 4, <<"éa"/utf8>>)),
    ?assertEqual(<<"7">>, String(padStart)(<<"7">>, 3, <<>>)),
    ?assertEqual(<<"ababab">>, String(repeat)(<<"ab">>, 3)),
    ?assertEqual(<<>>, String(repeat)(<<"ab">>, -1)),
    ?assertEqual(<<"a b">>, String(trim)(<<" \ta b\n">>)),
    ?assertEqual(<<"abc">>, String(toLower)(<<"AbC">>)),
    ?assertEqual({'Some', -12}, String(toInt)(<<"-12">>)),
    ?assertEqual('None', String(toInt)(<<"1a">>)),
    ?assertEqual('None', String(toInt)(<<"-">>)),
    ?assertEqual('None', String(toInt)(<<>>)),
    %% report Appendix E.5: an integer the host cannot hold is None. A
    %% regression test: the host's system_limit faulted the caller
    Huge = binary:copy(<<"9">>, 1300000),
    ?assertEqual('None', String(toInt)(Huge)),
    ?assertEqual('None', String(toIntBase)(<<"-", Huge/binary>>, 16)),
    %% report Appendix E.5, E.0 rule 1: the digits are read in Ernest, a long
    %% numeral in halves joined by a power of the base, so its value is the
    %% host's at every length past the forty digits read in one pass; a `+`
    %% and a sign alone read as nothing. A regression test of the reading
    %% that replaced the host's, which covers no length past a few thousand
    ?assertEqual('None', String(toIntBase)(<<"+5">>, 10)),
    ?assertEqual('None', String(toIntBase)(<<"-">>, 16)),
    ?assertEqual('None', String(toIntBase)(<<"z">>, 35)),
    ?assertEqual({'Some', 35}, String(toIntBase)(<<"Z">>, 36)),
    [?assertEqual({'Some', binary_to_integer(Numeral, Base)}, String(toIntBase)(Numeral, Base))
     || Length <- [40, 41, 81, 1000, 3001],
        Base <- [2, 10, 16, 36],
        Sign <- [<<>>, <<"-">>],
        Numeral <- [<<Sign/binary,
                      (list_to_binary([lists:nth(Index rem Base + 1,
                                                 "0123456789abcdefghijklmnopqrstuvwxyz")
                                       || Index <- lists:seq(1, Length)]))/binary>>]],
    ?assertEqual({'Some', -1.5}, String(toFloat)(<<"-1.5">>)),
    ?assertEqual({'Some', 1.0e-9}, String(toFloat)(<<"1.0e-9">>)),
    ?assertEqual('None', String(toFloat)(<<"1">>)),
    %% report §2.5, Appendix E.5: an exponent alone is a float's literal
    %% form
    ?assertEqual({'Some', 1.0e5}, String(toFloat)(<<"1e5">>)),
    ?assertEqual({'Some', -2.0e-3}, String(toFloat)(<<"-2E-3">>)),
    ?assertEqual('None', String(toFloat)(<<"1e">>)),
    ?assertEqual('None', String(toFloat)(<<"1.0e999">>)),
    %% the form read by a scan of its own, which a pattern once checked; a
    %% regression test for the edges of the form
    ?assertEqual({'Some', 150.0}, String(toFloat)(<<"1.5E+2">>)),
    ?assertEqual({'Some', 0.0}, String(toFloat)(<<"-0.0">>)),
    [?assertEqual('None', String(toFloat)(Text))
     || Text <- [<<"1.">>, <<".5">>, <<"1.5e">>, <<"1.5e+">>, <<"1.5.3">>, <<"--1.5">>,
                 <<"+1.5">>, <<"1.5 ">>, <<"-">>, <<>>]],
    ?assertEqual(<<"ABC">>, String(toUpper)(<<"abC">>)),
    %% the ASCII case: the 26 letters each way, every other code point as
    %% written, the Kelvin sign that toLower gives as k among them
    ?assertEqual(<<"abcdefghijklmnopqrstuvwxyz">>,
                 String(toAsciiLower)(<<"ABCDEFGHIJKLMNOPQRSTUVWXYZ">>)),
    ?assertEqual(<<"ABCDEFGHIJKLMNOPQRSTUVWXYZ">>,
                 String(toAsciiUpper)(<<"abcdefghijklmnopqrstuvwxyz">>)),
    ?assertEqual(<<"Åb"/utf8>>, String(toAsciiLower)(<<"ÅB"/utf8>>)),
    ?assertEqual(<<"åB"/utf8>>, String(toAsciiUpper)(<<"åb"/utf8>>)),
    ?assertEqual(<<"0-9; ß"/utf8>>, String(toAsciiUpper)(<<"0-9; ß"/utf8>>)),
    ?assertEqual(<<"chun", 16#212A/utf8, "ed">>,
                 String(toAsciiLower)(<<"CHUN", 16#212A/utf8, "ED">>)),
    ?assertEqual(<<"chunked">>, String(toLower)(<<"CHUN", 16#212A/utf8, "ED">>)),
    ?assertEqual(<<>>, String(toAsciiLower)(<<>>)),
    ?assertEqual(<<>>, String(toAsciiUpper)(<<>>)),
    ?assertEqual([$a, $b], String(toList)(<<"ab">>)),
    ?assertEqual(<<"ab">>, String(fromList)([$a, $b])),
    ?assertEqual({'Some', <<"ab">>}, String(fromUtf8)(<<"ab">>)),
    ?assertEqual('None', String(fromUtf8)(<<255>>)),
    ?assertEqual(<<"ab">>, String(toUtf8)(<<"ab">>)),
    ?assertEqual([<<"a">>, <<"b">>], String(lines)(<<"a\nb\n">>)),
    ?assertEqual([<<"a">>, <<>>, <<"b">>], String(lines)(<<"a\n\nb">>)),
    ?assertEqual([], String(lines)(<<>>)),
    ?assertEqual([<<"a">>, <<>>, <<"b">>], String(split)(<<"a,,b">>, <<",">>)),
    ?assertEqual([<<>>], String(split)(<<>>, <<",">>)),
    ?assertEqual(<<"a, b">>, String(join)([<<"a">>, <<"b">>], <<", ">>)),
    ?assertEqual(<<>>, String(join)([], <<", ">>)),
    ?assertEqual({'Some', true}, String(toBool)(<<"true">>)),
    ?assertEqual({'Some', false}, String(toBool)(<<"false">>)),
    ?assertEqual('None', String(toBool)(<<"yes">>)),
    ?assertEqual({'Some', 255}, String(toIntBase)(<<"ff">>, 16)),
    ?assertEqual({'Some', 255}, String(toIntBase)(<<"FF">>, 16)),
    ?assertEqual('None', String(toIntBase)(<<"fg">>, 16)),
    ?assertEqual('None', String(toIntBase)(<<"1">>, 40)),
    ?assertEqual(<<"hel">>, String(slice)(<<"hello">>, -1, 3)),
    ?assertEqual(<<>>, String(slice)(<<"hello">>, 1, -1)),
    ?assertEqual({'Some', 7}, String(toInt)(<<"007">>)),
    ?assertEqual('None', String(toInt)(<<"-">>)),
    ?assertEqual({'Some', -255}, String(toIntBase)(<<"-ff">>, 16)),
    ?assertEqual([<<"a">>], String(split)(<<"a">>, <<>>)),
    ?assertEqual('Less', String(['String', compare])(<<"a">>, <<"b">>)),
    ?assertEqual('Equal', String(['String', compare])(<<"a">>, <<"a">>)).

%% report Appendix E.5, §2.5: String.toFloat reads the float literal form
%% without `_` grouping; an exponent below the smallest Float gives 0.0, one
%% beyond the largest gives None. A regression test, written after the
%% code; it does not cover a form without a digit on each side of the point
string_to_float_edges_test() ->
    String = ern_named:functions('ern@string'),
    ?assertEqual('None', String(toFloat)(<<"3.141_592">>)),
    ?assertEqual({'Some', 0.0}, String(toFloat)(<<"1.0e-400">>)),
    ?assertEqual('None', String(toFloat)(<<"1.0e400">>)).

%% report Appendix E.6, §9.6
char_test() ->
    Char = ern_named:functions('ern@char'),
    ?assertEqual(true, Char(isDigit)($7)),
    ?assertEqual(true, Char(isDigit)(16#663)),
    ?assertEqual(false, Char(isDigit)($a)),
    %% the digits String.toInt reads, and no other script's
    ?assertEqual(true, Char(isAsciiDigit)($7)),
    ?assertEqual(false, Char(isAsciiDigit)(16#663)),
    ?assertEqual(false, Char(isAsciiDigit)($a)),
    %% the letters A to Z and a to z, and no other script's
    ?assertEqual(true, Char(isAsciiLetter)($A)),
    ?assertEqual(true, Char(isAsciiLetter)($z)),
    ?assertEqual(false, Char(isAsciiLetter)($[)),
    ?assertEqual(false, Char(isAsciiLetter)($`)),
    ?assertEqual(false, Char(isAsciiLetter)($7)),
    ?assertEqual(false, Char(isAsciiLetter)(16#C5)),
    ?assertEqual(false, Char(isAsciiLetter)(16#212A)),
    ?assertEqual(true, Char(isAlpha)($z)),
    ?assertEqual(true, Char(isAlpha)(16#4E2D)),
    ?assertEqual(false, Char(isAlpha)($1)),
    ?assertEqual(false, Char(isAlpha)(16#663)),
    ?assertEqual(true, Char(isSpace)($\n)),
    ?assertEqual(true, Char(isSpace)($\s)),
    ?assertEqual(false, Char(isSpace)($a)),
    ?assertEqual(true, Char(isSpace)(16#85)),
    ?assertEqual(true, Char(isSpace)(16#3000)),
    ?assertEqual(false, Char(isSpace)(16#200E)),
    %% the host's own tables, which its string module follows: White_Space
    %% as Unicode has it, and a letter Unicode 17 added. A regression test
    %% for the regular expression the properties were once read by, whose
    %% tables were older than the host's
    ?assertEqual(true, Char(isSpace)(16#2028)),
    ?assertEqual(false, Char(isSpace)(16#180E)),
    ?assertEqual(false, Char(isSpace)(16#200B)),
    ?assertEqual(true, Char(isUpper)(16#A7CE)),
    ?assertEqual(true, Char(isUpper)($A)),
    ?assertEqual(false, Char(isUpper)($a)),
    ?assertEqual(true, Char(isLower)(16#E9)),
    ?assertEqual(false, Char(isLower)(16#C9)),
    %% the six classes beside a letter and a digit, each read from the
    %% host's table: M, N, P, S, Z and Cc
    ?assertEqual(true, Char(isMark)(16#301)),
    ?assertEqual(true, Char(isMark)(16#903)),
    ?assertEqual(false, Char(isMark)(16#E9)),
    ?assertEqual(true, Char(isNumber)($7)),
    ?assertEqual(true, Char(isNumber)(16#663)),
    ?assertEqual(true, Char(isNumber)(16#2163)),
    ?assertEqual(true, Char(isNumber)(16#BD)),
    ?assertEqual(false, Char(isNumber)($a)),
    ?assertEqual(true, Char(isPunctuation)($!)),
    ?assertEqual(true, Char(isPunctuation)($_)),
    ?assertEqual(true, Char(isPunctuation)(16#2014)),
    ?assertEqual(false, Char(isPunctuation)($+)),
    ?assertEqual(true, Char(isSymbol)($+)),
    ?assertEqual(true, Char(isSymbol)($^)),
    ?assertEqual(true, Char(isSymbol)(16#20AC)),
    ?assertEqual(false, Char(isSymbol)($!)),
    ?assertEqual(true, Char(isSeparator)($\s)),
    ?assertEqual(true, Char(isSeparator)(16#3000)),
    ?assertEqual(true, Char(isSeparator)(16#2029)),
    ?assertEqual(false, Char(isSeparator)($\n)),
    ?assertEqual(false, Char(isSeparator)(16#200B)),
    ?assertEqual(true, Char(isControl)($\n)),
    ?assertEqual(true, Char(isControl)(16#7F)),
    ?assertEqual(true, Char(isControl)(16#85)),
    ?assertEqual(false, Char(isControl)(16#200E)),
    ?assertEqual(false, Char(isControl)($a)),
    ?assertEqual($A, Char(toUpper)($a)),
    ?assertEqual(16#C9, Char(toUpper)(16#E9)),
    ?assertEqual(16#DF, Char(toUpper)(16#DF)),
    ?assertEqual($a, Char(toLower)($A)),
    ?assertEqual($1, Char(toLower)($1)),
    %% the ASCII case: each of the 26 letters each way, and a digit,
    %% punctuation, a letter of another script and the Kelvin sign, which
    %% toLower gives as k, unchanged
    ?assertEqual(lists:seq($a, $z), [Char(toAsciiLower)(Letter) || Letter <- lists:seq($A, $Z)]),
    ?assertEqual(lists:seq($A, $Z), [Char(toAsciiUpper)(Letter) || Letter <- lists:seq($a, $z)]),
    ?assertEqual(lists:seq($a, $z), [Char(toAsciiLower)(Letter) || Letter <- lists:seq($a, $z)]),
    ?assertEqual(lists:seq($A, $Z), [Char(toAsciiUpper)(Letter) || Letter <- lists:seq($A, $Z)]),
    [?assertEqual({Other, Other}, {Char(toAsciiLower)(Other), Char(toAsciiUpper)(Other)})
     || Other <- [$7, $;, $@, $[, $`, ${, 16#C5, 16#E5, 16#212A]],
    ?assertEqual($k, Char(toLower)(16#212A)),
    ?assertEqual({'Some', 16#E9}, Char(fromCodePoint)(16#E9)),
    ?assertEqual('None', Char(fromCodePoint)(16#D800)),
    ?assertEqual('None', Char(fromCodePoint)(16#110000)),
    ?assertEqual('None', Char(fromCodePoint)(-1)),
    ?assertEqual(<<"é"/utf8>>, Char(toString)(16#E9)),
    ?assertEqual(16#E9, Char(toCodePoint)(16#E9)),
    ?assertEqual('Greater', Char(['Char', compare])($b, $a)).

%% report Appendix E.20
bytes_test() ->
    Bytes = ern_named:functions('ern@bytes'),
    ?assertEqual(3, Bytes(size)(<<1, 2, 3>>)),
    ?assertEqual(true, Bytes(isEmpty)(<<>>)),
    ?assertEqual({'Some', 8}, Bytes(get)(<<7, 8>>, 1)),
    ?assertEqual('None', Bytes(get)(<<7, 8>>, 2)),
    ?assertEqual('None', Bytes(get)(<<7, 8>>, -1)),
    %% report Appendix E.20: all but the first n octets
    ?assertEqual(<<2, 3>>, Bytes(drop)(<<1, 2, 3>>, 1)),
    ?assertEqual(<<1, 2>>, Bytes(drop)(<<1, 2>>, -1)),
    ?assertEqual(<<>>, Bytes(drop)(<<1, 2>>, 2)),
    ?assertEqual(<<>>, Bytes(drop)(<<1, 2>>, 5)),
    %% report Appendix E.20: an end index, not a count
    ?assertEqual(<<2>>, Bytes(slice)(<<1, 2, 3>>, 1, 2)),
    ?assertEqual(<<2, 3>>, Bytes(slice)(<<1, 2, 3>>, 1, 5)),
    ?assertEqual(<<>>, Bytes(slice)(<<1, 2, 3>>, 3, 1)),
    ?assertEqual(<<>>, Bytes(slice)(<<1, 2, 3>>, 0, -1)),
    ?assertEqual([104, 105], Bytes(toList)(<<"hi">>)),
    ?assertEqual({'Some', <<104, 105>>}, Bytes(fromList)([104, 105])),
    ?assertEqual('None', Bytes(fromList)([256])),
    ?assertEqual(<<1, 2>>, Bytes(['Bytes', '<>'])(<<1>>, <<2>>)).

%% report Appendix E.20: the text functions over octets, at their edges: an
%% empty second is at 0 for `indexOf` and at the end for `lastIndexOf`, is
%% in every `Bytes`, begins and ends every one, splits nothing and
%% replaces nothing; a count below 0 repeats nothing; hexadecimal is
%% lower-case out and either case in, and an odd count or another
%% character is None. A regression test: the ten functions were tested only
%% by their pages' examples, and `lastIndexOf` was missing
bytes_text_test() ->
    in_run(fun() ->
        Bytes = ern_named:functions('ern@bytes'),
        ?assertEqual(true, Bytes(contains)(<<1, 2>>, <<>>)),
        ?assertEqual(false, Bytes(contains)(<<1, 2>>, <<2, 1>>)),
        ?assertEqual({'Some', 0}, Bytes(indexOf)(<<1>>, <<>>)),
        ?assertEqual({'Some', 1}, Bytes(indexOf)(<<0, 1, 2, 1, 2>>, <<1, 2>>)),
        ?assertEqual({'Some', 3}, Bytes(lastIndexOf)(<<0, 1, 2, 1, 2>>, <<1, 2>>)),
        ?assertEqual({'Some', 2}, Bytes(lastIndexOf)(<<1, 2>>, <<>>)),
        ?assertEqual('None', Bytes(lastIndexOf)(<<1>>, <<1, 1>>)),
        ?assertEqual(true, Bytes(startsWith)(<<1>>, <<>>)),
        ?assertEqual(true, Bytes(endsWith)(<<1>>, <<>>)),
        ?assertEqual(false, Bytes(endsWith)(<<1>>, <<0, 1>>)),
        ?assertEqual([<<1, 2>>], Bytes(split)(<<1, 2>>, <<>>)),
        ?assertEqual([<<>>, <<1>>, <<>>], Bytes(split)(<<0, 1, 0>>, <<0>>)),
        ?assertEqual(<<1, 2>>, Bytes(replace)(<<1, 2>>, <<>>, <<9>>)),
        ?assertEqual(<<9, 2, 9>>, Bytes(replace)(<<1, 2, 1>>, <<1>>, <<9>>)),
        ?assertEqual(<<1, 0, 2>>, Bytes(join)([<<1>>, <<2>>], <<0>>)),
        ?assertEqual(<<>>, Bytes(join)([], <<0>>)),
        ?assertEqual(<<1, 1, 1>>, Bytes(repeat)(<<1>>, 3)),
        ?assertEqual(<<>>, Bytes(repeat)(<<1>>, -2)),
        ?assertEqual(<<"00ff1a">>, Bytes(toHex)(<<0, 255, 26>>)),
        ?assertEqual({'Some', <<0, 255, 26>>}, Bytes(fromHex)(<<"00ff1A">>)),
        ?assertEqual('None', Bytes(fromHex)(<<"0">>)),
        ?assertEqual('None', Bytes(fromHex)(<<"0g">>))
    end).

%% report Appendix E.20: `splitOnce` answers the octets before the
%% separator's first occurrence and those after it, the later occurrences
%% left in the second, and None where the separator is not there and for an
%% empty one. Written with the function
bytes_split_once_test() ->
    Bytes = ern_named:functions('ern@bytes'),
    SplitOnce = Bytes(splitOnce),
    ?assertEqual({'Some', {<<1>>, <<2>>}}, SplitOnce(<<1, 0, 2>>, <<0>>)),
    ?assertEqual({'Some', {<<1>>, <<2, 0, 3>>}}, SplitOnce(<<1, 0, 2, 0, 3>>, <<0>>)),
    ?assertEqual({'Some', {<<>>, <<1>>}}, SplitOnce(<<0, 1>>, <<0>>)),
    ?assertEqual({'Some', {<<1>>, <<>>}}, SplitOnce(<<1, 0>>, <<0>>)),
    ?assertEqual({'Some', {<<>>, <<>>}}, SplitOnce(<<0>>, <<0>>)),
    ?assertEqual('None', SplitOnce(<<1, 2>>, <<0>>)),
    ?assertEqual('None', SplitOnce(<<1, 2>>, <<>>)),
    ?assertEqual('None', SplitOnce(<<>>, <<0>>)),
    ?assertEqual('None', SplitOnce(<<>>, <<>>)),
    ?assertEqual({'Some', {<<1>>, <<4, 2, 3>>}}, SplitOnce(<<1, 2, 3, 4, 2, 3>>, <<2, 3>>)),
    ?assertEqual('None', SplitOnce(<<1, 2, 4, 3>>, <<2, 3>>)).

%% report Appendix E.5, E.20: `String.split` and `Bytes.split` answer one
%% part at least, at every edge: an empty first, an empty second, both, and
%% a first that is the separator alone. Written with the report's sentence
split_one_part_at_least_test() ->
    in_run(fun() ->
        String = ern_named:functions('ern@string'),
        Bytes = ern_named:functions('ern@bytes'),
        ?assertEqual([<<>>], String(split)(<<>>, <<>>)),
        ?assertEqual([<<>>, <<>>], String(split)(<<",">>, <<",">>)),
        ?assertEqual([<<>>, <<>>], String(split)(<<"ab">>, <<"ab">>)),
        ?assertEqual([<<>>], Bytes(split)(<<>>, <<0>>)),
        ?assertEqual([<<>>], Bytes(split)(<<>>, <<>>)),
        ?assertEqual([<<>>, <<>>], Bytes(split)(<<0>>, <<0>>)),
        ?assertEqual([<<>>, <<>>], Bytes(split)(<<1, 2>>, <<1, 2>>)),
        Texts = [<<>>, <<",">>, <<"a">>, <<",,">>, <<"ab">>],
        [?assertNotEqual([], Split(Text, Separator))
         || Split <- [String(split), Bytes(split)],
            Text <- Texts,
            Separator <- [<<>>, <<",">>, <<"ab">>]]
    end).

%% report Appendix E.12: `Foreign.atom`
foreign_atom_test() ->
    ?assertEqual(ready, (ern_named:function('ern@foreign', atom))(<<"ready">>)).

%% report Appendix E.15, E.0 shape rule 4: `Clock.toString` writes a time
%% of the years -9999 to 9999 as the host writes it, a year before 0 with its
%% sign, and faults with a cause of its own outside them, before the host is
%% called. The module's bindings are evaluated in a run. Written with the
%% bounds; before them the host's refusal faulted as a foreign function's
%% raise
clock_to_string_test() ->
    Self = self(),
    ToString = ern_named:function('ern@clock', toString),
    Times = [1792833663512, -62167219200001, 253402300799999, -377705116800000,
             253402300800000, -377705116800001],
    ok = ern_rt:run_main(
           fun() ->
               Self ! {written, [try ToString(Time) catch throw:{ern, fault, Cause} -> Cause end
                                 || Time <- Times]}
           end, <<"clock_to_string_test">>, #{}),
    ?assertEqual([<<"2026-10-24T09:21:03.512Z">>, <<"-0001-12-31T23:59:59.999Z">>,
                  <<"9999-12-31T23:59:59.999Z">>, <<"-9999-01-01T00:00:00.000Z">>,
                  <<"the time is past the year 9999">>, <<"the time is before the year -9999">>],
                 receive {written, Written} -> Written end).

%% report Appendix E.7, §9.6, §3.10: `false` before `true`
bool_test() ->
    ?assertEqual(<<"true">>, (ern_named:function('ern@bool', toString))(true)),
    Compare = ern_named:function('ern@bool', ['Bool', compare]),
    ?assertEqual(['Less', 'Equal', 'Greater'],
                 [Compare(false, true), Compare(true, true), Compare(true, false)]).

%% report Appendix E.8, §7.4: a shift whose result is beyond the host's
%% integers faults as `*` does at that limit, a limit of the host met. A
%% regression test: it faulted as a foreign function's raise, naming
%% erlang:bsl/2, which no program wrote
int_shift_limit_test() ->
    ShiftLeft = ern_named:function('ern@int', shiftLeft),
    ?assertThrow({ern, fault, <<"error:system_limit">>}, ShiftLeft(1, 1 bsl 40)).

%% report Appendix E.8, §3.1, §7.4, §9.6
int_test() ->
    Int = ern_named:functions('ern@int'),
    ?assertEqual(3, Int(abs)(-3)),
    ?assertEqual(1, Int(min)(1, 2)),
    ?assertEqual(2, Int(max)(1, 2)),
    ?assertEqual(2, Int(bitAnd)(6, 3)),
    ?assertEqual(7, Int(bitOr)(6, 3)),
    ?assertEqual(5, Int(bitXor)(6, 3)),
    ?assertEqual(-7, Int(bitNot)(6)),
    ?assertEqual(12, Int(shiftLeft)(3, 2)),
    ?assertEqual(-2, Int(shiftRight)(-7, 2)),
    ?assertEqual(<<"-7">>, Int(toString)(-7)),
    ?assertEqual(7.0, Int(toFloat)(7)),
    ?assertThrow({ern, fault, <<"Int out of Float range">>}, Int(toFloat)(1 bsl 2000)),
    ?assertEqual({'Some', -2}, Int('div')(-7, 3)),
    ?assertEqual({'Some', -1}, Int('rem')(-7, 3)),
    ?assertEqual('None', Int('div')(1, 0)),
    ?assertEqual('Less', Int(['Int', compare])(1, 2)),
    ?assertEqual(-1, Int(['Int', negate])(1)),
    ?assertEqual({'Some', 1024}, Int(pow)(2, 10)),
    ?assertEqual({'Some', 1}, Int(pow)(7, 0)),
    ?assertEqual({'Some', -8}, Int(pow)(-2, 3)),
    ?assertEqual('None', Int(pow)(2, -1)),
    ?assertEqual(<<"FF">>, Int(toStringBase)(255, 16)),
    ?assertEqual(<<"-11">>, Int(toStringBase)(-3, 2)),
    ?assertEqual(<<"Z">>, Int(toStringBase)(35, 36)),
    %% report §7.4, Appendix E.8: a base outside 2 to 36 faults, with the
    %% cause E.8 gives
    ?assertThrow({ern, fault, <<"a base is from 2 to 36">>}, Int(toStringBase)(5, 37)),
    ?assertThrow({ern, fault, <<"a base is from 2 to 36">>}, Int(toStringBase)(5, 1)).

%% report Appendix E.8, §3.1, §7.4: Int.toFloat rounds to the nearest
%% Float and faults only where the rounding gives no finite Float, which
%% its comparison against the bound finds: the largest finite Float as an
%% Int, plus 2^970 - 1, the integer just below the bound, rounds down to
%% it, and plus 2^970 faults, of either sign. Int.pow(0, 0) is 1, and a
%% count below 0 shifts by none. A regression test, written after the
%% code; it does not cover the rounding of an Int within the range
int_edges_test() ->
    Int = ern_named:functions('ern@int'),
    Max = (1 bsl 53 - 1) bsl 971,
    ?assertEqual(1.7976931348623157e308, Int(toFloat)(Max)),
    ?assertEqual(1.7976931348623157e308, Int(toFloat)(Max + (1 bsl 970) - 1)),
    ?assertEqual(-1.7976931348623157e308, Int(toFloat)(-(Max + (1 bsl 970) - 1))),
    ?assertThrow({ern, fault, <<"Int out of Float range">>}, Int(toFloat)(Max + (1 bsl 970))),
    ?assertThrow({ern, fault, <<"Int out of Float range">>}, Int(toFloat)(-(Max + (1 bsl 970)))),
    ?assertEqual({'Some', 1}, Int(pow)(0, 0)),
    %% report §7.4, E.8: a count below 0 is none; a regression test of the rule,
    %% before which it shifted the other way
    ?assertEqual(8, Int(shiftLeft)(8, -2)),
    ?assertEqual(8, Int(shiftRight)(8, -2)).

%% report Appendix E.9, §3.1, §7.4, §9.6: in a run, where `Float.pi`, a
%% top-level let, has its value (§8.5)
float_test() ->
    in_run(fun float_operations/0).

float_operations() ->
    Float = ern_named:functions('ern@float'),
    %% E.0 rule 3: a constant of the type, the host's own nearest Float
    ?assertEqual(math:pi(), Float(pi)()),
    ?assertEqual(3.5, Float(['Float', '+'])(Float(['Float', '*'])(1.5, 2.0), 0.5)),
    ?assertEqual(-1.0, Float(['Float', '-'])(1.0, 2.0)),
    ?assertEqual(0.5, Float(['Float', '/'])(1.0, 2.0)),
    %% report §3.1: the host's own operation, whose badarith the runtime
    %% reads as the float fault
    ?assertEqual(<<"float arithmetic error">>,
                 fault_cause(fun() -> Float(['Float', '/'])(1.0, 0.0) end)),
    ?assertEqual(<<"float arithmetic error">>,
                 fault_cause(fun() -> Float(['Float', '*'])(1.0e308, 10.0) end)),
    %% report Appendix E.9, E.0 rule 2: div is `/` answered as an Option,
    %% None where `/` faults, a zero divisor or a quotient past the range,
    %% and no negative zero (§3.1). A regression test
    ?assertEqual({'Some', 0.25}, Float('div')(1.0, 4.0)),
    ?assertEqual({'Some', -2.0}, Float('div')(1.0, -0.5)),
    ?assertEqual('None', Float('div')(1.0, 0.0)),
    ?assertEqual('None', Float('div')(0.0, 0.0)),
    ?assertEqual('None', Float('div')(1.0e300, 1.0e-300)),
    {'Some', Zero} = Float('div')(-1.0e-300, 1.0e300),
    ?assertEqual(<<0:64>>, <<Zero/float>>),
    ?assertEqual(1.5, Float(abs)(-1.5)),
    ?assertEqual(0.0, Float(abs)(0.0)),
    ?assertEqual(2.0, Float(abs)(2.0)),
    ?assertEqual(1.0, Float(min)(1.0, 2.0)),
    ?assertEqual(2.0, Float(max)(1.0, 2.0)),
    ?assertEqual(<<"0.1">>, Float(toString)(0.1)),
    ?assertEqual(<<"100.0">>, Float(toString)(100.0)),
    ?assertEqual(2, Float(round)(2.5)),
    ?assertEqual(4, Float(round)(3.5)),
    ?assertEqual(-2, Float(round)(-2.5)),
    ?assertEqual(3, Float(round)(2.7)),
    ?assertEqual(-3, Float(floor)(-2.5)),
    ?assertEqual(-2, Float(ceil)(-2.5)),
    ?assertEqual('Greater', Float(['Float', compare])(2.0, 1.0)),
    ?assertEqual(-1.0, Float(['Float', negate])(1.0)),
    ?assertEqual(-2, Float(truncate)(-2.7)),
    ?assertEqual({'Some', 3.0}, Float(sqrt)(9.0)),
    ?assertEqual('None', Float(sqrt)(-1.0)),
    ?assertEqual({'Some', 1024.0}, Float(pow)(2.0, 10.0)),
    %% Appendix E.9: the domain is None, as for sqrt and log, and an
    %% integral exponent keeps a negative base in it; overflow still faults
    ?assertEqual('None', Float(pow)(-8.0, 0.5)),
    ?assertEqual('None', Float(pow)(0.0, -1.0)),
    ?assertEqual({'Some', -8.0}, Float(pow)(-2.0, 3.0)),
    ?assertEqual({'Some', 1.0}, Float(pow)(0.0, 0.0)),
    ?assertThrow({ern, fault, <<"float arithmetic error">>}, Float(pow)(10.0, 400.0)),
    ?assertEqual(1.0, Float(exp)(0.0)),
    ?assertThrow({ern, fault, <<"float arithmetic error">>}, Float(exp)(1000.0)),
    ?assertEqual({'Some', 0.0}, Float(log)(1.0)),
    ?assertEqual('None', Float(log)(0.0)),
    ?assertEqual({0.0, 1.0, 0.0}, {Float(sin)(0.0), Float(cos)(0.0), Float(tan)(0.0)}),
    ?assertEqual({'Some', 0.0}, Float(asin)(0.0)),
    ?assertEqual('None', Float(acos)(-2.0)),
    ?assertEqual(0.0, Float(atan2)(0.0, 1.0)).

%% The cause of the fault Call meets, as the runtime reads what it raised
%% where a process ends with it (ern_rt:met/3).
fault_cause(Call) ->
    try Call() of
        Value -> {returned, Value}
    catch
        Class:Error:Stack ->
            #fault{cause = Cause} = ern_rt:met(Class, Error, Stack),
            Cause
    end.

%% report §3.1, §3.10: there is no negative zero, so a negative result too
%% small for the range is the one zero, which `==` and `Float.compare` both
%% call equal to `0.0`. A regression test: `Float.atan2` and `Float.pow`
%% answered the host's `-0.0`, which printed as `0.0`, compared `Equal` to
%% it and was not `==` to it, so a `Map` held both as keys
float_has_one_zero_test() ->
    Float = ern_named:functions('ern@float'),
    Small = Float(atan2)(-1.0e-300, 1.0e300),
    {'Some', Power} = Float(pow)(-1.0e-200, 3.0),
    ?assert(Small =:= +0.0),
    ?assert(Power =:= +0.0),
    ?assertEqual('Equal', Float(['Float', compare])(Small, 0.0)).

%% report Appendix E.9, §3.1: `Float.atan2` is 0.0 at the origin, the
%% host's answer, and `-0.0` written is that point too. A regression test,
%% written after the code; that no negative zero enters is
%% float_has_one_zero_test's and the boundary's
float_atan2_origin_test() ->
    Float = ern_named:functions('ern@float'),
    ?assert(Float(atan2)(0.0, 0.0) =:= +0.0),
    ?assert(Float(atan2)(0.0, Float(['Float', negate])(0.0)) =:= +0.0).

%% report Appendix E.10
option_test() ->
    Option = ern_named:functions('ern@option'),
    ?assertEqual(true, Option(isSome)({'Some', 1})),
    ?assertEqual(true, Option(isNone)('None')),
    ?assertEqual(1, Option(withDefault)({'Some', 1}, 0)),
    ?assertEqual(0, Option(withDefault)('None', 0)),
    ?assertEqual({'Some', 2}, Option(map)({'Some', 1}, fun(X) -> X + 1 end)),
    ?assertEqual('None', Option(andThen)({'Some', 1}, fun(_) -> 'None' end)).

%% report Appendix E.10, E.0 shape rule 2: `Option.forEach` calls its
%% function once with the value of a `Some` and answers `Unit`, and calls
%% it not at all for `None`
option_for_each_test() ->
    Option = ern_named:functions('ern@option'),
    Called = fun(Value) ->
                 put(seen, []),
                 Seen = fun(X) -> put(seen, [X | get(seen)]), 'Unit' end,
                 Answer = Option(forEach)(Value, Seen),
                 {Answer, get(seen)}
             end,
    ?assertEqual({'Unit', [1]}, Called({'Some', 1})),
    ?assertEqual({'Unit', []}, Called('None')).

%% report Appendix E.11
either_test() ->
    Either = ern_named:functions('ern@either'),
    ?assertEqual(true, Either(isLeft)({'Left', e})),
    ?assertEqual(true, Either(isRight)({'Right', 1})),
    ?assertEqual(1, Either(withDefault)({'Right', 1}, 0)),
    ?assertEqual(0, Either(withDefault)({'Left', e}, 0)),
    ?assertEqual({'Right', 2}, Either(map)({'Right', 1}, fun(X) -> X + 1 end)),
    ?assertEqual({'Left', f}, Either(mapLeft)({'Left', e}, fun(e) -> f end)),
    ?assertEqual({'Left', e}, Either(andThen)({'Left', e}, fun(X) -> {'Right', X} end)),
    ?assertEqual({'Some', 1}, Either(toOption)({'Right', 1})),
    ?assertEqual({'Left', e}, Either(fromOption)('None', e)).

%% report Appendix E.11, E.0 shape rule 2: `Either.forEach` calls its
%% function once with the value of a `Right` and answers `Unit`, and calls
%% it not at all for a `Left`
either_for_each_test() ->
    Either = ern_named:functions('ern@either'),
    Called = fun(Value) ->
                 put(seen, []),
                 Seen = fun(X) -> put(seen, [X | get(seen)]), 'Unit' end,
                 Answer = Either(forEach)(Value, Seen),
                 {Answer, get(seen)}
             end,
    ?assertEqual({'Unit', [1]}, Called({'Right', 1})),
    ?assertEqual({'Unit', []}, Called({'Left', e})).

%% report Appendix E.1, §8.2: print and println write to Io's stdout,
%% printError, printlnError and debug to its stderr, each as a message;
%% report §4.9, Appendix E.1: debug, a function of io.ern under `needs
%% a.show`, takes its requirement's member, the descriptor of the value's
%% type, after the value, as any requirement's member is taken
io_test() ->
    Self = self(),
    Sink = fun(Tag) -> fun(Bytes) -> Self ! {Tag, Bytes} end end,
    Result = ern_rt:run_main(fun() ->
                                 (ern_named:function('ern@io', print))(<<"a">>),
                                 (ern_named:function('ern@io', println))(<<"b">>),
                                 (ern_named:function('ern@io', printError))(<<"c">>),
                                 (ern_named:function('ern@io', printlnError))(<<"d">>),
                                 (ern_named:function('ern@io', debug))(42, int)
                             end, <<"io_test">>,
                             #{stdout => Sink(out), stderr => Sink(err)}),
    ?assertEqual(ok, Result),
    ?assertEqual([<<"a">>, <<"b\n">>], ern_helpers:taken(out)),
    ?assertEqual([<<"c">>, <<"d\n">>, <<"42\n">>], ern_helpers:taken(err)).

%% report Appendix E.1, §12.1: readLine gives the next line without its line
%% feed, and None at end of input
io_read_line_test() ->
    Self = self(),
    Lines = ern_rt_tests:queued_input(["one\n", "two"], fun() -> eof end),
    Result = ern_rt:run_main(fun() ->
                                 Self ! {read, (ern_named:function('ern@io', readLine))()},
                                 Self ! {read, (ern_named:function('ern@io', readLine))()},
                                 Self ! {read, (ern_named:function('ern@io', readLine))()}
                             end, <<"io_read_line_test">>, #{stdin => Lines}),
    ?assertEqual(ok, Result),
    ?assertEqual([{'Some', <<"one">>}, {'Some', <<"two">>}, 'None'], ern_helpers:taken(read)).

%% report Appendix E.1: errorText is each error in its words, the fourteen
%% constructors that hold no text in their order, and the text of
%% NotLoaded and of Other
io_error_text_test() ->
    ErrorText = ern_named:function('ern@io', errorText),
    ?assertEqual([<<"no such file or directory">>, <<"permission denied">>,
                  <<"connection refused">>, <<"closed">>, <<"timed out">>, <<"not a terminal">>,
                  <<"the wrong kind of file">>, <<"already exists">>, <<"not UTF-8">>,
                  <<"invalid argument">>, <<"not listed">>, <<"unreachable">>,
                  <<"not offered">>, <<"offered at another type">>,
                  <<"the binding M.limit has no value here">>, <<"address already in use">>],
                 lists:map(ErrorText,
                           ['NotFound', 'Denied', 'Refused', 'Closed', 'Timeout', 'NotATerminal',
                            'NotAFile', 'Exists', {'NotUtf8', <<104, 105, 255>>}, 'Invalid',
                            'NotListed', 'Unreachable', 'NotOffered', 'OtherType',
                            {'NotLoaded', <<"the binding M.limit has no value here">>},
                            {'Other', <<"address already in use">>}])).

%% report Appendix E.1: NotUtf8's words hold none of its bytes
io_error_text_without_bytes_test() ->
    Text = (ern_named:function('ern@io', errorText))({'NotUtf8', <<"secret", 255>>}),
    ?assertEqual(nomatch, binary:match(Text, [<<"secret">>, <<"255">>, <<"<<">>])).

%% report Appendix E.17, E.23: an entry holds its file's permission bits,
%% as Fs.setMode takes them and without the host's type bits, and the
%% host's number for the user it belongs to, which is Os.user for a file
%% the program made; Fs.stat follows a link, and Fs.list describes it as
%% it is. A regression test, written after the code; it does not cover a
%% file of another user, which a test cannot make
entry_mode_and_user_test() ->
    Self = self(),
    scratch("ern_owned_", fun(Dir) ->
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', 'Unit'} = Fs(write)(InDir("private.txt"), <<"secret">>, 5000),
                   {'Right', 'Unit'} = Fs(setMode)(InDir("private.txt"), 8#640, 5000),
                   {'Right', 'Unit'} = Fs(makeSymlink)(InDir("link"), InDir("private.txt"), 5000),
                   Self ! {owned, {Fs(stat)(InDir("private.txt"), 5000),
                                   Fs(stat)(InDir("link"), 5000),
                                   Fs(list)({'Path', unicode:characters_to_binary(Dir)}, 5000),
                                   (ern_named:function('ern@os', user))()}}
               end, <<"entry_mode_and_user_test">>, #{}),
        {Stat, ThroughLink, {'Right', Listed}, User} = receive {owned, Owned} -> Owned end,
        {ok, #file_info{uid = Uid}} = file:read_file_info(filename:join(Dir, "private.txt")),
        ?assertEqual(Uid, User),
        ?assertMatch({'Right', {'Entry', _, _, 6, 'File', 8#640, User}}, Stat),
        ?assertMatch({'Right', {'Entry', _, _, 6, 'File', 8#640, User}}, ThroughLink),
        [{'Entry', _, _, _, 'Link', LinkMode, User}] =
            [Entry || {'Entry', {'Path', Path}, _, _, _, _, _} = Entry <- Listed,
                      filename:basename(Path) =:= <<"link">>],
        ?assert(LinkMode =< 8#7777)
    end).

%% report Appendix E.17, §8.2: the file system through Fs's reference, each answer
%% Right or Left(Io.Error), and Left(Timeout) when the wait runs out
fs_test() ->
    Self = self(),
    scratch("ern_fs_", fun(Dir) ->
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        Result = ern_rt:run_main(
                   fun() ->
                       Self ! {fs, Fs(write)(InDir("a.txt"), <<"hello">>, 5000)},
                       Self ! {fs, Fs(read)(InDir("a.txt"), 5000)},
                       Self ! {fs, Fs(append)(InDir("a.txt"), <<"!">>, 5000)},
                       Self ! {fs, Fs(read)(InDir("a.txt"), 5000)},
                       Self ! {fs, Fs(stat)(InDir("a.txt"), 5000)},
                       Self ! {fs, Fs(rename)(InDir("a.txt"), InDir("b.txt"), 5000)},
                       Self ! {fs, Fs(copy)(InDir("b.txt"), InDir("c.txt"), 5000)},
                       Self ! {fs, Fs(makeDir)(InDir("d/e"), 5000)},
                       Self ! {fs, Fs(list)({'Path', unicode:characters_to_binary(Dir)}, 5000)},
                       Self ! {fs, Fs(remove)(InDir("c.txt"), 5000)},
                       Self ! {fs, Fs(read)(InDir("c.txt"), 5000)}
                   end, <<"fs_test">>, #{}),
        ?assertEqual(ok, Result),
        [Write, Read, Append, ReadAppended, Stat, Rename, Copy, MakeDir, List, Remove, Gone] =
            ern_helpers:taken(fs),
        ?assertEqual({'Right', 'Unit'}, Write),
        ?assertEqual({'Right', <<"hello">>}, Read),
        ?assertEqual({'Right', 'Unit'}, Append),
        ?assertEqual({'Right', <<"hello!">>}, ReadAppended),
        ?assertMatch({'Right', {'Entry', _, _, 6, 'File', _, _}}, Stat),
        ?assertEqual({'Right', 'Unit'}, Rename),
        ?assertEqual({'Right', 'Unit'}, Copy),
        ?assertEqual({'Right', 'Unit'}, MakeDir),
        {'Right', Entries} = List,
        ?assertEqual([<<"b.txt">>, <<"c.txt">>, <<"d">>],
                     lists:sort([filename:basename(Path)
                                 || {'Entry', {'Path', Path}, _, _, _, _, _} <- Entries])),
        ?assertEqual({'Right', 'Unit'}, Remove),
        ?assertEqual({'Left', 'NotFound'}, Gone)
    end).

%% report Appendix E.17, E.23: a temporary directory is made in the one
%% TMPDIR names, or in /tmp where TMPDIR is empty or not set, named `ern-`
%% and sixteen hexadecimal digits, a new name at each call, and of mode
%% 0o700; a TMPDIR that names nothing answers NotFound. A regression test,
%% written after the code; it does not cover a name drawn again because an
%% entry had it, or because the directory held something once its mode was
%% set, which a test cannot make happen (make_temp_dir_held_test)
make_temp_dir_test() ->
    Self = self(),
    Before = os:getenv("TMPDIR"),
    Fs = ern_named:functions('ern@fs'),
    Made = fun(Tmpdir) ->
               case Tmpdir of
                   false -> os:unsetenv("TMPDIR");
                   _ -> os:putenv("TMPDIR", Tmpdir)
               end,
               ok = ern_rt:run_main(fun() -> Self ! {made, Fs(makeTempDir)(5000)} end,
                                    <<"make_temp_dir_test">>, #{}),
               receive {made, Answer} -> Answer end
           end,
    %% a directory made in /tmp is removed at once, and its parent kept
    Parent = fun(Tmpdir) ->
                 case Made(Tmpdir) of
                     {'Right', {'Path', Path}} -> ok = file:del_dir(Path), filename:dirname(Path);
                     Answer -> Answer
                 end
             end,
    scratch("ern_temp_", fun(Dir) ->
        try
            {'Right', {'Path', First}} = Made(Dir),
            {'Right', {'Path', Second}} = Made(Dir),
            ?assertEqual({'Left', 'NotFound'}, Made(filename:join(Dir, "missing"))),
            ?assertEqual([<<"/tmp">>, <<"/tmp">>], [Parent(""), Parent(false)]),
            ?assertNotEqual(First, Second),
            [?assertEqual(unicode:characters_to_binary(Dir), filename:dirname(Path))
             || Path <- [First, Second]],
            [?assertMatch({match, _}, re:run(filename:basename(Path), "^ern-[0-9a-f]{16}$"))
             || Path <- [First, Second]],
            [?assertMatch({ok, #file_info{type = directory, mode = Mode}}
                              when Mode band 8#7777 =:= 8#700,
                          file:read_file_info(Path)) || Path <- [First, Second]]
        after
            case Before of
                false -> os:unsetenv("TMPDIR");
                _ -> os:putenv("TMPDIR", Before)
            end
        end
    end).

%% report Appendix E.17: a directory makeTempDir makes is answered where it
%% holds nothing once its mode is `0o700`; one that holds an entry then is
%% `held`, left as it stands with its entry, and a name is drawn again. A
%% regression test of the check alone, through the function temp_dir/1
%% asks: a test cannot put an entry in the directory between its making
%% and the setting of its mode, so the draw again is not covered
make_temp_dir_held_test() ->
    scratch("ern_temp_held_", fun(Dir) ->
        Empty = filename:join(Dir, "empty"),
        Held = filename:join(Dir, "held"),
        ok = file:make_dir(Empty),
        ok = file:make_dir(Held),
        ok = file:make_symlink("/nowhere", filename:join(Held, "planted")),
        ok = file:change_mode(Held, 8#777),
        ?assertEqual({ok, held}, {ern_fs:private(Empty), ern_fs:private(Held)}),
        [?assertMatch({ok, #file_info{mode = Mode}} when Mode band 8#7777 =:= 8#700,
                      file:read_file_info(Path)) || Path <- [Empty, Held]],
        ?assertEqual({ok, ["planted"]}, file:list_dir(Held)),
        ?assertEqual({error, enoent}, ern_fs:private(filename:join(Dir, "none")))
    end).

%% report Appendix E.17: a copy made where nothing was has the source's
%% permission bits less the program's mask, as cp(1) makes it, and one
%% made over a file keeps that file's. A regression test: a copy of a
%% file only its owner could read was made as the mask leaves `0o666`, so
%% every user could read it
fs_copy_mode_test() ->
    Self = self(),
    scratch("ern_copy_mode_", fun(Dir) ->
        Name = fun(File) -> filename:join(Dir, File) end,
        InDir = fun(File) -> {'Path', unicode:characters_to_binary(Name(File))} end,
        ok = file:write_file(Name("private"), <<"secret">>),
        ok = file:change_mode(Name("private"), 8#600),
        ok = file:write_file(Name("script"), <<"run">>),
        ok = file:change_mode(Name("script"), 8#755),
        ok = file:write_file(Name("kept"), <<"old">>),
        ok = file:change_mode(Name("kept"), 8#640),
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(copy)(InDir("private"), InDir("private_copy"), 5000)},
                               Self ! {fs, Fs(copy)(InDir("script"), InDir("script_copy"), 5000)},
                               Self ! {fs, Fs(copy)(InDir("script"), InDir("kept"), 5000)}
                           end, <<"fs_copy_mode_test">>, #{})),
        ?assertEqual(lists:duplicate(3, {'Right', 'Unit'}), ern_helpers:taken(fs)),
        Mask = list_to_integer(string:trim(os:cmd("umask")), 8),
        ModeOf = fun(File) ->
                     {ok, #file_info{mode = Mode}} = file:read_file_info(Name(File)),
                     Mode band 8#7777
                 end,
        ?assertEqual(8#600 band bnot Mask, ModeOf("private_copy")),
        ?assertEqual(8#755 band bnot Mask, ModeOf("script_copy")),
        ?assertEqual(8#640, ModeOf("kept")),
        ?assertEqual({ok, <<"secret">>}, file:read_file(Name("private_copy"))),
        ?assertEqual({ok, <<"run">>}, file:read_file(Name("kept")))
    end).

%% report Appendix E.17: a file copied onto itself keeps its content, by
%% its own path, by a hard link to it and by a path through `..`, and each
%% copy answers `Right(Unit)`; a copy onto a longer file leaves none of its
%% old tail, and one between two files copies. Where the test does not run
%% as root, a destination that may be written and not read is copied onto,
%% keeping its bits, and one that may be read and not written is `Denied`
%% and keeps its bytes. A regression test, written after the code: a copy
%% onto itself left the file empty
fs_copy_onto_itself_test() ->
    Self = self(),
    scratch("ern_copy_itself_", fun(Dir) ->
        ok = filelib:ensure_path(filename:join(Dir, "sub")),
        Name = fun(File) -> filename:join(Dir, File) end,
        InDir = fun(File) -> {'Path', unicode:characters_to_binary(Name(File))} end,
        Bytes = binary:copy(<<"twelve bytes">>, 10000),
        ok = file:write_file(Name("kept"), Bytes),
        ok = file:make_link(Name("kept"), Name("linked")),
        ok = file:write_file(Name("short"), <<"short">>),
        ok = file:write_file(Name("longer"), <<"a longer file">>),
        ok = file:write_file(Name("other"), <<"old">>),
        ok = file:write_file(Name("unreadable"), <<"cannot be read">>),
        ok = file:change_mode(Name("unreadable"), 8#200),
        ok = file:write_file(Name("unwritable"), <<"cannot be written">>),
        ok = file:change_mode(Name("unwritable"), 8#400),
        %% root reads and writes every file, and each copy of its copies
        {Denied, Unwritable} = case string:trim(os:cmd("id -u")) of
                                   "0" -> {{'Right', 'Unit'}, <<"short">>};
                                   _ -> {{'Left', 'Denied'}, <<"cannot be written">>}
                               end,
        Copy = (ern_named:functions('ern@fs'))(copy),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Copy(InDir("kept"), InDir("kept"), 5000)},
                               Self ! {fs, Copy(InDir("kept"), InDir("linked"), 5000)},
                               Self ! {fs, Copy(InDir("sub/../kept"), InDir("kept"), 5000)},
                               Self ! {fs, Copy(InDir("short"), InDir("longer"), 5000)},
                               Self ! {fs, Copy(InDir("kept"), InDir("other"), 5000)},
                               Self ! {fs, Copy(InDir("short"), InDir("unreadable"), 5000)},
                               Self ! {fs, Copy(InDir("short"), InDir("unwritable"), 5000)}
                           end, <<"fs_copy_onto_itself_test">>, #{})),
        ?assertEqual(lists:duplicate(6, {'Right', 'Unit'}) ++ [Denied], ern_helpers:taken(fs)),
        ?assertEqual({ok, Bytes}, file:read_file(Name("kept"))),
        ?assertEqual({ok, <<"short">>}, file:read_file(Name("longer"))),
        ?assertEqual({ok, Bytes}, file:read_file(Name("other"))),
        {ok, #file_info{mode = Unreadable}} = file:read_file_info(Name("unreadable")),
        ?assertEqual(8#200, Unreadable band 8#7777),
        ok = file:change_mode(Name("unreadable"), 8#600),
        ?assertEqual({ok, <<"short">>}, file:read_file(Name("unreadable"))),
        ?assertEqual({ok, Unwritable}, file:read_file(Name("unwritable")))
    end).

%% report Appendix E.17: `write`, `append` and `copy` read each path's kind
%% by one stat, whose answer decides, and a copy onto a file that exists
%% copies between handles of its own, around the host's file server, so it
%% completes while that server is suspended. A regression test: `append`
%% read one path three times and `write` twice, and such a copy went
%% through the server
fs_one_stat_and_raw_copy_test() ->
    Self = self(),
    scratch("ern_one_stat_", fun(Dir) ->
        Name = fun(File) -> unicode:characters_to_binary(filename:join(Dir, File)) end,
        InDir = fun(File) -> {'Path', Name(File)} end,
        ok = file:write_file(Name("source"), <<"new">>),
        ok = file:write_file(Name("kept"), <<"old">>),
        Fs = ern_named:functions('ern@fs'),
        [Write, Append, Copy] = [Fs(Function) || Function <- [write, append, copy]],
        %% the runtime's own modules, which a wait's look reads a stack against,
        %% found before the server is held, as a run's start finds them; finding
        %% them asks the server
        _ = ern_code:own_modules(),
        Stat = {file, read_file_info, 2},
        1 = erlang:trace_pattern(Stat, true, [global]),
        try
            ?assertEqual(ok, ern_rt:run_main(
                               fun() ->
                                   FsPid = ern_rt:process_of(ern_rt:system_process(fs)),
                                   1 = erlang:trace(FsPid, true,
                                                    [call, set_on_spawn, {tracer, Self}]),
                                   Self ! {fs, Write(InDir("written"), <<"a">>, 5000)},
                                   Self ! {fs, Write(InDir("written"), <<"b">>, 5000)},
                                   Self ! {fs, Append(InDir("written"), <<"c">>, 5000)},
                                   Self ! {fs, Append(InDir("appended"), <<"d">>, 5000)},
                                   Self ! {fs, Copy(InDir("source"), InDir("copied"), 5000)},
                                   Server = whereis(file_server_2),
                                   true = erlang:suspend_process(Server),
                                   Copied = try Copy(InDir("source"), InDir("kept"), 2000)
                                            after erlang:resume_process(Server)
                                            end,
                                   Self ! {fs, Copied},
                                   erlang:trace(FsPid, false, [call, set_on_spawn])
                               end, <<"fs_one_stat_and_raw_copy_test">>, #{})),
            Delivered = erlang:trace_delivered(all),
            receive {trace_delivered, all, Delivered} -> ok end,
            ?assertEqual(lists:duplicate(6, {'Right', 'Unit'}), ern_helpers:taken(fs)),
            %% the paths each request's process read, a request a process
            ?assertEqual(lists:sort([["written"], ["written"], ["written"], ["appended"],
                                     ["copied", "source"], ["kept", "source"]]),
                         lists:sort(maps:values(stats(Dir, #{})))),
            ?assertEqual({ok, <<"bc">>}, file:read_file(Name("written"))),
            ?assertEqual({ok, <<"new">>}, file:read_file(Name("kept")))
        after
            erlang:trace_pattern(Stat, false, [global])
        end
    end).

%% The stats the host traced, by the process that made them, each a name
%% under Dir, sorted.
stats(Dir, Acc) ->
    receive
        {trace, Pid, call, {file, read_file_info, [Path, _]}} ->
            File = binary_to_list(filename:basename(Path)),
            Dir = binary_to_list(filename:dirname(Path)),
            stats(Dir, Acc#{Pid => lists:sort([File | maps:get(Pid, Acc, [])])})
    after 0 ->
        Acc
    end.

%% report Appendix E.17: read, write and copy work on regular files, and
%% append on a regular file and a device; each refuses a named pipe and a
%% directory at once. A regression test: a
%% named pipe's read waited for a writer in the host's file server, which
%% then answered no other request of the node's, the read of a plain file
%% after it among them
fs_named_pipe_test() ->
    Self = self(),
    scratch("ern_fifo_", fun(Dir) ->
        "" = os:cmd("mkfifo " ++ filename:join(Dir, "pipe")),
        ok = file:write_file(filename:join(Dir, "plain"), <<"hi">>),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(read)(InDir("pipe"), 1000)},
                               Self ! {fs, Fs(write)(InDir("pipe"), <<"x">>, 1000)},
                               Self ! {fs, Fs(append)(InDir("pipe"), <<"x">>, 1000)},
                               Self ! {fs, Fs(copy)(InDir("pipe"), InDir("copy"), 1000)},
                               Self ! {fs, Fs(copy)(InDir("plain"), InDir("pipe"), 1000)},
                               Self ! {fs, Fs(read)(InDir("."), 1000)},
                               Self ! {fs, Fs(read)(InDir("plain"), 1000)}
                           end, <<"fs_named_pipe_test">>, #{})),
        Refused = {'Left', 'NotAFile'},
        ?assertEqual(lists:duplicate(6, Refused) ++ [{'Right', <<"hi">>}], ern_helpers:taken(fs))
    end).

%% report Appendix E.17: sync answers Right(Unit) for a regular file and a
%% directory, and for a link to each, its links followed; NotFound for a
%% path that names nothing and for the empty path, Invalid for one that
%% holds U+0000, Timeout for a time of 0, and NotAFile for a device and a
%% named pipe, which it answers without waiting for a writer, the time
%% given far longer than the answer takes. No test here can hold that the
%% bytes reached the disk: the host's sync answers the same where they are
%% in the kernel's cache alone
fs_sync_test() ->
    Self = self(),
    scratch("ern_sync_", fun(Dir) ->
        "" = os:cmd("mkfifo " ++ filename:join(Dir, "pipe")),
        ok = file:write_file(filename:join(Dir, "plain"), <<"hi">>),
        ok = file:make_dir(filename:join(Dir, "shelf")),
        ok = file:make_symlink("plain", filename:join(Dir, "to_plain")),
        ok = file:make_symlink("shelf", filename:join(Dir, "to_shelf")),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Sync = ern_named:function('ern@fs', sync),
        Paths = [InDir("plain"), InDir("shelf"), InDir("to_plain"), InDir("to_shelf"),
                 {'Path', unicode:characters_to_binary(Dir)}, InDir("missing"), {'Path', <<>>},
                 {'Path', <<"a", 0>>}, {'Path', <<"/dev/null">>}, InDir("pipe")],
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {synced, [Sync(Path, 60000) || Path <- Paths]
                                               ++ [Sync(InDir("plain"), 0)]}
                           end, <<"fs_sync_test">>, #{})),
        ?assertEqual(lists:duplicate(5, {'Right', 'Unit'})
                     ++ [{'Left', 'NotFound'}, {'Left', 'NotFound'}, {'Left', 'Invalid'},
                         {'Left', 'NotAFile'}, {'Left', 'NotAFile'}, {'Left', 'Timeout'}],
                     ern_waits:wait(synced))
    end).

%% report Appendix E.17: an empty path names no file, and each function
%% answers NotFound for it, each of the two paths of rename, copy,
%% makeSymlink and makeHardLink among them, the other naming a file that is
%% there or a name that is free. Written after the code
fs_empty_path_test() ->
    Self = self(),
    scratch("ern_empty_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "plain"), <<"hi">>),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Empty = {'Path', <<>>},
        Plain = InDir("plain"),
        Free = InDir("free"),
        Fs = ern_named:functions('ern@fs'),
        Calls = [fun() -> Fs(read)(Empty, 1000) end,
                 fun() -> Fs(open)(Empty, 1000) end,
                 fun() -> Fs(write)(Empty, <<"x">>, 1000) end,
                 fun() -> Fs(append)(Empty, <<"x">>, 1000) end,
                 fun() -> Fs(list)(Empty, 1000) end,
                 fun() -> Fs(stat)(Empty, 1000) end,
                 fun() -> Fs(makeDir)(Empty, 1000) end,
                 fun() -> Fs(remove)(Empty, 1000) end,
                 fun() -> Fs(rename)(Empty, Free, 1000) end,
                 fun() -> Fs(rename)(Plain, Empty, 1000) end,
                 fun() -> Fs(copy)(Empty, Free, 1000) end,
                 fun() -> Fs(copy)(Plain, Empty, 1000) end,
                 fun() -> Fs(makeSymlink)(Empty, Plain, 1000) end,
                 fun() -> Fs(makeSymlink)(Free, Empty, 1000) end,
                 fun() -> Fs(makeHardLink)(Empty, Plain, 1000) end,
                 fun() -> Fs(makeHardLink)(Free, Empty, 1000) end,
                 fun() -> Fs(readLink)(Empty, 1000) end,
                 fun() -> Fs(makeFile)(Empty, <<"x">>, 1000) end,
                 fun() -> Fs(setModified)(Empty, 0, 1000) end,
                 fun() -> Fs(setMode)(Empty, 8#644, 1000) end],
        ?assertEqual(ok, ern_rt:run_main(
                           fun() -> Self ! {fs, [Call() || Call <- Calls]} end,
                           <<"fs_empty_path_test">>, #{})),
        ?assertEqual(lists:duplicate(length(Calls), {'Left', 'NotFound'}),
                     ern_waits:wait(fs)),
        ?assertEqual([], [Name || Name <- ["free"], filelib:is_file(filename:join(Dir, Name))]),
        ?assertEqual({ok, <<"hi">>}, file:read_file(filename:join(Dir, "plain")))
    end).

%% report Appendix E.0 shape rule 8, E.17: a wait given 0, or less, has
%% run out as it begins, the host given nothing: `write`, `remove` and
%% `rename` given 0 or -1 answer `Left(Timeout)` while the file system's
%% process is held, which is asked nothing, and change nothing. A
%% regression test: the request was made, and a write given 0 wrote its
%% file while it answered `Left(Timeout)`
fs_given_no_time_test() ->
    Self = self(),
    scratch("ern_no_time_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "kept"), <<"k">>),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        [Write, Remove, Rename] = [Fs(Name) || Name <- [write, remove, rename]],
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               System = ern_rt:system_process(fs),
                               true = erlang:suspend_process(System),
                               Answers = [Write(InDir("written"), <<"x">>, Ms)
                                          || Ms <- [0, -1]]
                                   ++ [Remove(InDir("kept"), Ms) || Ms <- [0, -1]]
                                   ++ [Rename(InDir("kept"), InDir("renamed"), Ms)
                                       || Ms <- [0, -1]],
                               {message_queue_len, Queued} =
                                   erlang:process_info(System, message_queue_len),
                               true = erlang:resume_process(System),
                               Self ! {fs, {Answers, Queued}}
                           end, <<"fs_given_no_time_test">>, #{})),
        ?assertEqual([{lists:duplicate(6, {'Left', 'Timeout'}), 0}], ern_helpers:taken(fs)),
        ?assertEqual({ok, ["kept"]}, file:list_dir(Dir))
    end).

%% report Appendix E.17, E.1: a path whose segment before its last names a
%% regular file leads to nothing, and every function answers NotFound for
%% it, where the host says "not a directory"; `list` of a regular file,
%% which names something, is NotAFile. A regression test: the server's
%% build read Other("not a directory") from stat
fs_path_through_file_test() ->
    Self = self(),
    scratch("ern_through_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "plain"), <<"hi">>),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        Through = InDir("plain/x"),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(stat)(Through, 1000)},
                               Self ! {fs, Fs(read)(Through, 1000)},
                               Self ! {fs, Fs(open)(Through, 1000)},
                               Self ! {fs, Fs(write)(Through, <<"x">>, 1000)},
                               Self ! {fs, Fs(append)(Through, <<"x">>, 1000)},
                               Self ! {fs, Fs(list)(Through, 1000)},
                               Self ! {fs, Fs(makeDir)(Through, 1000)},
                               Self ! {fs, Fs(remove)(Through, 1000)},
                               Self ! {fs, Fs(rename)(Through, InDir("other"), 1000)},
                               Self ! {fs, Fs(rename)(InDir("plain"), Through, 1000)},
                               Self ! {fs, Fs(copy)(Through, InDir("other"), 1000)},
                               Self ! {fs, Fs(copy)(InDir("plain"), Through, 1000)},
                               Self ! {fs, Fs(makeSymlink)(Through, InDir("plain"), 1000)},
                               Self ! {fs, Fs(makeHardLink)(Through, InDir("plain"), 1000)},
                               Self ! {fs, Fs(readLink)(Through, 1000)},
                               Self ! {fs, Fs(makeFile)(Through, <<"x">>, 1000)},
                               Self ! {fs, Fs(setModified)(Through, 0, 1000)},
                               Self ! {fs, Fs(setMode)(Through, 8#644, 1000)},
                               Self ! {fs, Fs(list)(InDir("plain"), 1000)}
                           end, <<"fs_path_through_file_test">>, #{})),
        ?assertEqual(lists:duplicate(18, {'Left', 'NotFound'}) ++ [{'Left', 'NotAFile'}],
                     ern_helpers:taken(fs)),
        ?assertEqual({ok, <<"hi">>}, file:read_file(filename:join(Dir, "plain")))
    end).

%% report Appendix E.17, E.1: a path through a loop of links leads to
%% nothing and is NotFound, as a link that leads nowhere is; a name longer
%% than the host holds is Other in the host's words. A regression test:
%% the server's build read a loop as Other with the host's words
fs_loop_and_long_name_test() ->
    Self = self(),
    scratch("ern_loop_", fun(Dir) ->
        ok = file:make_symlink("loop", filename:join(Dir, "loop")),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        Long = InDir(lists:duplicate(300, $a)),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(stat)(InDir("loop"), 1000)},
                               Self ! {fs, Fs(read)(InDir("loop/x"), 1000)},
                               Self ! {fs, Fs(stat)(Long, 1000)},
                               Self ! {fs, Fs(write)(Long, <<"x">>, 1000)}
                           end, <<"fs_loop_and_long_name_test">>, #{})),
        TooLong = {'Left', {'Other', <<"file name too long">>}},
        ?assertEqual([{'Left', 'NotFound'}, {'Left', 'NotFound'}, TooLong, TooLong],
                     ern_helpers:taken(fs))
    end).

%% report Appendix E.17: append writes a device, a terminal among them, and
%% read, write and copy refuse one, as append refuses a directory; the
%% device here is the null device, which every host has. A regression test
%% of the change that let the shell's `:output` append through Fs
%% (report §11.2), which covers no terminal, since a test has none
fs_append_device_test() ->
    Self = self(),
    Null = {'Path', <<"/dev/null">>},
    scratch("ern_device_", fun(Dir) ->
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(append)(Null, <<"x">>, 1000)},
                               Self ! {fs, Fs(write)(Null, <<"x">>, 1000)},
                               Self ! {fs, Fs(read)(Null, 1000)},
                               Self ! {fs, Fs(copy)(Null, {'Path', <<"/dev/null">>}, 1000)},
                               Self ! {fs, Fs(append)({'Path', unicode:characters_to_binary(Dir)},
                                                     <<"x">>, 1000)}
                           end, <<"fs_append_device_test">>, #{})),
        Refused = {'Left', 'NotAFile'},
        ?assertEqual([{'Right', 'Unit'}, Refused, Refused, Refused, Refused], ern_helpers:taken(fs))
    end).

%% report Appendix E.17: `setMode` sets a file's and a directory's
%% permission bits to the mode, a path that names nothing is NotFound, and a
%% mode beyond the bits, or with 0o1000, which the host does not write, is
%% Invalid. A regression test of the rule that replaced `makePrivate` with
%% it, and of 0o1777, which set 0o777 and answered Right(Unit)
fs_set_mode_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    scratch("ern_private_", fun(Dir) ->
        File = filename:join(Dir, "notes"),
        ok = file:write_file(File, <<"x">>),
        ok = file:change_mode(Dir, 8#755),
        ok = file:change_mode(File, 8#664),
        AsPath = fun(Name) -> {'Path', unicode:characters_to_binary(Name)} end,
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(setMode)(AsPath(File), 8#600, 1000)},
                               Self ! {fs, Fs(setMode)(AsPath(Dir), 8#700, 1000)},
                               Self ! {fs, Fs(setMode)(AsPath(Dir ++ "/none"), 8#700, 1000)},
                               Self ! {fs, Fs(setMode)(AsPath(File), 8#10000, 1000)},
                               Self ! {fs, Fs(setMode)(AsPath(Dir), 8#1777, 1000)}
                           end, <<"fs_set_mode_test">>, #{})),
        ?assertEqual([{'Right', 'Unit'}, {'Right', 'Unit'}, {'Left', 'NotFound'},
                      {'Left', 'Invalid'}, {'Left', 'Invalid'}], ern_helpers:taken(fs)),
        {ok, FileInfo} = file:read_file_info(File),
        {ok, DirInfo} = file:read_file_info(Dir),
        ?assertEqual({8#600, 8#700}, {FileInfo#file_info.mode band 8#777,
                                      DirInfo#file_info.mode band 8#777})
    end).

%% report Appendix E.17: a file is created with the permission bits the
%% host's mask leaves of 0o666, by `makeFile`, `write` and `append` alike.
%% Written with the sentence, after the code
fs_created_mode_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    scratch("ern_mask_", fun(Dir) ->
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(makeFile)(InDir("made"), <<"x">>, 1000)},
                               Self ! {fs, Fs(write)(InDir("written"), <<"x">>, 1000)},
                               Self ! {fs, Fs(append)(InDir("appended"), <<"x">>, 1000)}
                           end, <<"fs_created_mode_test">>, #{})),
        ?assertEqual(lists:duplicate(3, {'Right', 'Unit'}), ern_helpers:taken(fs)),
        Mask = list_to_integer(string:trim(os:cmd("umask")), 8),
        [?assertEqual(8#666 band bnot Mask, Mode band 8#777)
         || Name <- ["made", "written", "appended"],
            {ok, #file_info{mode = Mode}} <- [file:read_file_info(filename:join(Dir, Name))]]
    end).

%% report Appendix E.17: `list` describes each entry as it is, a link as
%% the link itself, a link to nothing among them. A regression test: a link
%% to nothing failed the list of the whole directory with NotFound
fs_list_dangling_link_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    scratch("ern_links_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "plain"), <<"four">>),
        ok = file:make_symlink("plain", filename:join(Dir, "to_plain")),
        ok = file:make_symlink("nowhere", filename:join(Dir, "to_nothing")),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(list)({'Path', unicode:characters_to_binary(Dir)},
                                                    1000)}
                           end, <<"fs_list_dangling_link_test">>, #{})),
        [{'Right', Entries}] = ern_helpers:taken(fs),
        Described = lists:sort([{filename:basename(Name), Kind, Size}
                                || {'Entry', {'Path', Name}, _, Size, Kind, _, _} <- Entries]),
        %% a link is the link itself, whose size is its target's name
        ?assertEqual([{<<"plain">>, 'File', 4}, {<<"to_nothing">>, 'Link', 7},
                      {<<"to_plain">>, 'Link', 5}], Described)
    end).

%% report Appendix E.17: a link made to a path is read back as it was
%% written; `stat` follows it and `list` does not; `remove` takes the link
%% and leaves what it leads to; a link where something is is answered
%% `Exists`, and a read of what is no link with None. Written with the code;
%% a link's target that is not UTF-8 is not covered, since a test cannot
%% make one where the host's names are UTF-8
fs_links_test() ->
    Self = self(),
    scratch("ern_links_", fun(Dir) ->
        ok = filelib:ensure_path(filename:join(Dir, "shelf")),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(makeSymlink)(InDir("to_shelf"), {'Path', <<"shelf">>},
                                                          1000)},
                               Self ! {fs, Fs(readLink)(InDir("to_shelf"), 1000)},
                               Self ! {fs, Fs(stat)(InDir("to_shelf"), 1000)},
                               Self ! {fs, Fs(list)({'Path', unicode:characters_to_binary(Dir)},
                                                    1000)},
                               Self ! {fs, Fs(makeSymlink)(InDir("to_shelf"), InDir("elsewhere"),
                                                           1000)},
                               Self ! {fs, Fs(readLink)(InDir("shelf"), 1000)},
                               Self ! {fs, Fs(remove)(InDir("to_shelf"), 1000)},
                               Self ! {fs, Fs(list)({'Path', unicode:characters_to_binary(Dir)},
                                                    1000)}
                           end, <<"fs_links_test">>, #{})),
        [Made, Read, Stat, Listed, Again, NotLink, Removed, After] = ern_helpers:taken(fs),
        ?assertEqual({'Right', 'Unit'}, Made),
        ?assertEqual({'Right', {'Some', {'Path', <<"shelf">>}}}, Read),
        ?assertMatch({'Right', {'Entry', _, _, _, 'Directory', _, _}}, Stat),
        {'Right', Entries} = Listed,
        ?assertEqual([{<<"shelf">>, 'Directory'}, {<<"to_shelf">>, 'Link'}],
                     lists:sort([{filename:basename(Path), Kind}
                                 || {'Entry', {'Path', Path}, _, _, Kind, _, _} <- Entries])),
        ?assertEqual({'Left', 'Exists'}, Again),
        ?assertEqual({'Right', 'None'}, NotLink),
        ?assertEqual({'Right', 'Unit'}, Removed),
        {'Right', Kept} = After,
        ?assertEqual([<<"shelf">>],
                     [filename:basename(Path) || {'Entry', {'Path', Path}, _, _, _, _, _} <- Kept])
    end).

%% report Appendix E.17: a hard link is a second name for a regular file,
%% which outlives the first; a path that names something is `Exists`, and
%% a target that is a directory, a link or nothing is `NotAFile` or
%% `NotFound`. Written with the code
fs_hard_links_test() ->
    Self = self(),
    scratch("ern_hard_", fun(Dir) ->
        ok = filelib:ensure_path(filename:join(Dir, "shelf")),
        ok = file:write_file(filename:join(Dir, "orig"), <<"o">>),
        ok = file:make_symlink("orig", filename:join(Dir, "to_orig")),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(makeHardLink)(InDir("twin"), InDir("orig"), 1000)},
                               Self ! {fs, Fs(stat)(InDir("twin"), 1000)},
                               Self ! {fs, Fs(makeHardLink)(InDir("twin"), InDir("orig"), 1000)},
                               Self ! {fs, Fs(makeHardLink)(InDir("dir"), InDir("shelf"), 1000)},
                               Self ! {fs, Fs(makeHardLink)(InDir("link"), InDir("to_orig"), 1000)},
                               Self ! {fs, Fs(makeHardLink)(InDir("none"), InDir("missing"), 1000)},
                               Self ! {fs, Fs(remove)(InDir("orig"), 1000)},
                               Self ! {fs, Fs(read)(InDir("twin"), 1000)}
                           end, <<"fs_hard_links_test">>, #{})),
        [Made, Stat, Again, OfDir, OfLink, OfNone, Removed, Read] = ern_helpers:taken(fs),
        ?assertEqual({'Right', 'Unit'}, Made),
        ?assertMatch({'Right', {'Entry', _, _, 1, 'File', _, _}}, Stat),
        ?assertEqual({'Left', 'Exists'}, Again),
        ?assertEqual({'Left', 'NotAFile'}, OfDir),
        ?assertEqual({'Left', 'NotAFile'}, OfLink),
        ?assertEqual({'Left', 'NotFound'}, OfNone),
        ?assertEqual({'Right', 'Unit'}, Removed),
        ?assertEqual({'Right', <<"o">>}, Read)
    end).

%% report Appendix E.17: `makeDir` alone of the functions that make an entry
%% answers `Right(Unit)` where its path names a directory; where it names a
%% file it answers `Left(Exists)`, as `makeFile`, `makeSymlink` and
%% `makeHardLink` answer where theirs names a directory, and the file is
%% left as it was. Written after the code
fs_make_dir_test() ->
    Self = self(),
    scratch("ern_make_dir_", fun(Dir) ->
        ok = filelib:ensure_path(filename:join(Dir, "shelf")),
        ok = file:write_file(filename:join(Dir, "note"), <<"n">>),
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(makeDir)(InDir("shelf"), 1000)},
                               Self ! {fs, Fs(makeDir)(InDir("note"), 1000)},
                               Self ! {fs, Fs(makeFile)(InDir("shelf"), <<"x">>, 1000)},
                               Self ! {fs, Fs(makeSymlink)(InDir("shelf"), {'Path', <<"note">>},
                                                          1000)},
                               Self ! {fs, Fs(makeHardLink)(InDir("shelf"), InDir("note"), 1000)},
                               Self ! {fs, Fs(read)(InDir("note"), 1000)}
                           end, <<"fs_make_dir_test">>, #{})),
        ?assertEqual([{'Right', 'Unit'}, {'Left', 'Exists'}, {'Left', 'Exists'},
                      {'Left', 'Exists'}, {'Left', 'Exists'}, {'Right', <<"n">>}],
                     ern_helpers:taken(fs))
    end).

%% report Appendix E.17: `makeFile` makes a new file or none; `setModified`
%% sets the time a `stat` then reads, to the second. Written with the code;
%% a write that fails after the file is made is not covered,
%% since a test cannot make one fail there
fs_create_modified_test() ->
    Self = self(),
    scratch("ern_fs3_", fun(Dir) ->
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        Fs = ern_named:functions('ern@fs'),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(makeFile)(InDir("new.txt"), <<"a">>, 1000)},
                               Self ! {fs, Fs(makeFile)(InDir("new.txt"), <<"b">>, 1000)},
                               Self ! {fs, Fs(read)(InDir("new.txt"), 1000)},
                               Self ! {fs, Fs(setModified)(InDir("new.txt"), 86400999, 1000)},
                               Self ! {fs, Fs(stat)(InDir("new.txt"), 1000)}
                           end, <<"fs_create_modified_test">>, #{})),
        [Made, Taken, Kept, Set, Stat] = ern_helpers:taken(fs),
        ?assertEqual({'Right', 'Unit'}, Made),
        ?assertEqual({'Left', 'Exists'}, Taken),
        ?assertEqual({'Right', <<"a">>}, Kept),
        ?assertEqual({'Right', 'Unit'}, Set),
        ?assertMatch({'Right', {'Entry', _, 86400000, 1, 'File', _, _}}, Stat)
    end).

%% report Appendix E.17, E.1: `setModified` with a time the host cannot
%% hold answers Invalid, an argument the host cannot take. A regression
%% test: it answered Other("bad argument")
fs_set_modified_past_the_host_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    scratch("ern_fs6_", fun(Dir) ->
        File = filename:join(Dir, "f"),
        ok = file:write_file(File, <<>>),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Path = {'Path', unicode:characters_to_binary(File)},
                               Self ! {fs, Fs(setModified)(Path, 1 bsl 80, 1000)},
                               Self ! {fs, Fs(setModified)(Path, -(1 bsl 80), 1000)}
                           end, <<"fs_set_modified_past_the_host_test">>, #{})),
        ?assertEqual([{'Left', 'Invalid'}, {'Left', 'Invalid'}], ern_helpers:taken(fs))
    end).

%% report Appendix E.17: an entry's `modified` before the year 1902 or past
%% the year 9999 reads as the first second of 1902 or the last of 9999, as
%% the host reads it, at a time just past each bound and at one far past
%% it, each set by `setModified`, and the times at the bounds as they are.
%% What the file system holds is read apart, by `stat(1)`, and is what the
%% bound is applied to: a file system that keeps a time within its own
%% range, as ext4 keeps one past the year 2446, leaves that time within
%% the bounds, and the test then holds that `stat` reads it as it is. The
%% temporary directory of `make test` is tmpfs on Linux, which holds every
%% time here. Written after the code
fs_modified_within_the_hosts_bounds_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    First = -2145916800,
    Last = 253402300799,
    Times = [-5364662400, First - 1, First, Last, Last + 1, 300000000000],
    scratch("ern_fs7_", fun(Dir) ->
        Files = [{Time, filename:join(Dir, integer_to_list(Time))} || Time <- Times],
        [ok = file:write_file(File, <<>>) || {_, File} <- Files],
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               [begin
                                    Path = {'Path', unicode:characters_to_binary(File)},
                                    {'Right', 'Unit'} = Fs(setModified)(Path, Time * 1000, 1000),
                                    {'Right', {'Entry', _, Modified, _, _, _, _}} =
                                        Fs(stat)(Path, 1000),
                                    Self ! {fs, Modified}
                                end || {Time, File} <- Files]
                           end, <<"fs_modified_within_the_hosts_bounds_test">>, #{})),
        Held = [list_to_integer(string:trim(os:cmd("stat -c %Y " ++ File)))
                || {_, File} <- Files],
        ?assertEqual([{Time, min(max(Kept, First), Last) * 1000}
                      || {Time, Kept} <- lists:zip(Times, Held)],
                     lists:zip(Times, ern_helpers:taken(fs)))
    end).

%% report Appendix E.17: `remove` answers `Left(Exists)` for a directory
%% that is not empty, and removes nothing of it; an empty one it removes.
%% Written after the code
fs_remove_a_directory_not_empty_test() ->
    Self = self(),
    Fs = ern_named:functions('ern@fs'),
    scratch("ern_fs8_", fun(Dir) ->
        InDir = fun(Name) -> {'Path', unicode:characters_to_binary(filename:join(Dir, Name))} end,
        ok = file:make_dir(filename:join(Dir, "full")),
        ok = file:write_file(filename:join(Dir, "full/kept"), <<"k">>),
        ok = file:make_dir(filename:join(Dir, "empty")),
        ?assertEqual(ok, ern_rt:run_main(
                           fun() ->
                               Self ! {fs, Fs(remove)(InDir("full"), 1000)},
                               Self ! {fs, Fs(read)(InDir("full/kept"), 1000)},
                               Self ! {fs, Fs(remove)(InDir("empty"), 1000)},
                               Self ! {fs, Fs(stat)(InDir("empty"), 1000)}
                           end, <<"fs_remove_a_directory_not_empty_test">>, #{})),
        ?assertEqual([{'Left', 'Exists'}, {'Right', <<"k">>}, {'Right', 'Unit'},
                      {'Left', 'NotFound'}],
                     ern_helpers:taken(fs))
    end).

%% report Appendix E.18, §8.2: a listener and a socket are processes, a
%% write arrives at the peer's read, and a closed socket answers Left(Closed)
tcp_test() ->
    Self = self(),
    Tcp = ern_named:functions('ern@tcp'),
    Result = ern_rt:run_main(
               fun() ->
                   {'Right', Listener} = Tcp(listen)(<<"127.0.0.1">>, 0),
                   {'Right', Port} = Tcp(port)(Listener),
                   {'Right', Client} = Tcp(connect)(<<"127.0.0.1">>, Port, 1000),
                   {'Right', Server} = Tcp(accept)(Listener, 1000),
                   Tcp(write)(Client, <<"ping">>, 5000),
                   Self ! {tcp, Tcp(read)(Server, 1000)},
                   Tcp(write)(Server, <<"pong">>, 5000),
                   Self ! {tcp, Tcp(read)(Client, 1000)},
                   Tcp(close)(Client),
                   Self ! {tcp, Tcp(read)(Server, 1000)}
               end, <<"tcp_test">>, #{}),
    ?assertEqual(ok, Result),
    ?assertEqual([{'Right', <<"ping">>}, {'Right', <<"pong">>}, {'Left', 'Closed'}],
                 ern_helpers:taken(tcp)).

%% report §8.6, Appendix E.18: a listener ends with the program, so the
%% port is free for the next. A regression test: listeners and sockets
%% were started outside the runtime's reach and outlived their program,
%% and a second program listening on the port was refused `eaddrinuse`.
%% The first listens on a port the host chooses, which the second asks for.
tcp_ends_with_program_test() ->
    Self = self(),
    Tcp = ern_named:functions('ern@tcp'),
    First = fun() ->
                {'Right', Listener} = Tcp(listen)(<<"127.0.0.1">>, 0),
                Self ! {listened, Tcp(port)(Listener)}
            end,
    ?assertEqual(ok, ern_rt:run_main(First, <<"first">>, #{})),
    [{'Right', Port}] = ern_helpers:taken(listened),
    Second = fun() ->
                 {Side, _} = Tcp(listen)(<<"127.0.0.1">>, Port),
                 Self ! {listened, Side}
             end,
    ?assertEqual(ok, ern_rt:run_main(Second, <<"second">>, #{})),
    ?assertEqual(['Right'], ern_helpers:taken(listened)).

%% report Appendix E.18: `ipAddress` is the bytes of the address a text
%% writes: 4 for an IPv4 address, 16 for an IPv6 address compressed, whole
%% or ending in IPv4's numbers, in either case; `None` for another text, a
%% short or an octal IPv4 form, brackets, a name, a space and U+0000 among
%% them, and for each zone and sign the host reads: a link-local zone, one
%% of digits the host folds into the address, an empty one, U+0000 in one,
%% a `%` a combining mark follows, and a sign before an IPv4 number. E.0
%% rule 1: the refusals are Ernest's, the host's reading beneath them
%% exact. It reads what `remote` and `local` write, inet:ntoa/1. Written
%% before the code, its zones and signs with the code that refuses them
tcp_ip_address_test() ->
    IpAddressOf = ern_named:function('ern@tcp', ipAddress),
    ?assertEqual([{'Some', <<1, 2, 3, 4>>},
                  {'Some', <<0:120, 1>>},
                  {'Some', <<0:128>>},
                  {'Some', <<1:16, 2:16, 3:16, 4:16, 5:16, 6:16, 7:16, 8:16>>},
                  {'Some', <<0:80, 16#ffff:16, 1, 2, 3, 4>>},
                  {'Some', <<16#fe80:16, 0:96, 16#ab:16>>}],
                 [IpAddressOf(Text) || Text <- [<<"1.2.3.4">>, <<"::1">>, <<"::">>,
                                                <<"1:2:3:4:5:6:7:8">>, <<"::FFFF:1.2.3.4">>,
                                                <<"FE80::aB">>]]),
    Refused = [<<"127.1">>, <<"010.1.1.1">>, <<"1.2.3.256">>, <<"[::1]">>, <<"localhost">>,
               <<"1.2.3.4 ">>, <<>>, <<"1::2::3">>, <<"1.2.3.4", 0>>],
    Zoned = [<<"fe80::1%eth0">>, <<"ff02::1%eth0">>, <<"::1%eth0">>, <<"2001:db8::1%eth0">>,
             <<"fe81::1%eth0">>, <<"ff05::1%eth0">>, <<"1:2:3:4:5:6:7:8%eth0">>,
             <<"::ffff:1.2.3.4%eth0">>, <<"fe80::1%01">>, <<"ff02::1%02">>,
             <<"fe80::1%065536">>, <<"fe80::1%">>, <<"fe80::1% x">>, <<"fe80::1%a", 0>>,
             <<"fe80::1%", 16#cc, 16#81, "eth0">>],
    Signed = [<<"+1.2.3.4">>, <<"1.+2.3.4">>, <<"-0.1.1.1">>, <<"1.2.3.-0">>, <<"::1.2.3.+4">>],
    ?assertEqual([{Text, 'None'} || Text <- Refused ++ Zoned ++ Signed],
                 [{Text, IpAddressOf(Text)} || Text <- Refused ++ Zoned ++ Signed]),
    ?assertEqual([{'Some', <<16#fe80:16, 0:96, 1:16>>}, {'Some', <<1, 2, 3, 4>>}],
                 [ern_tcp:strict_address(Text) || Text <- [<<"fe80::1%eth0">>, <<"+1.2.3.4">>]]),
    Written = [{127, 0, 0, 1}, {0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0, 1},
               {0, 0, 0, 0, 0, 16#ffff, 16#c000, 16#0201}, {16#2001, 16#db8, 0, 0, 1, 0, 0, 1},
               {16#fe80, 0, 0, 0, 16#a, 0, 0, 0}],
    ?assertEqual([{'Some', address_bytes(IpAddress)} || IpAddress <- Written],
                 [IpAddressOf(unicode:characters_to_binary(inet:ntoa(IpAddress)))
                  || IpAddress <- Written]).

%% report Appendix E.18: `ipAddress` answers `None` for a decimal number with
%% a leading zero, in an IPv4 address and in the IPv4 numbers that end an
%% IPv6 one, and reads a number that is a zero alone, and an IPv6 group's
%% leading zeros, which are hexadecimal's. E.0 rule 1: the refusal is
%% Ernest's own check, the host's documentation leaving unstated whether
%% its reader beneath takes a leading zero. Written after the code; it
%% fails where the check is taken out and the reader beneath is the host's
%% lax one, which reads `192.0.2.07` as octal
tcp_ip_address_leading_zero_test() ->
    IpAddressOf = ern_named:function('ern@tcp', ipAddress),
    Refused = [<<"192.0.2.07">>, <<"01.2.3.4">>, <<"000.0.0.0">>, <<"::ffff:1.2.3.04">>,
               <<"1:2:3:4:5:6:1.2.3.010">>],
    ?assertEqual([{Text, 'None'} || Text <- Refused],
                 [{Text, IpAddressOf(Text)} || Text <- Refused]),
    ?assertEqual([{'Some', <<0, 0, 0, 0>>}, {'Some', <<1:16, 0:96, 1:16>>},
                  {'Some', <<16#2001:16, 16#db8:16, 0:80, 1:16>>}],
                 [IpAddressOf(Text) || Text <- [<<"0.0.0.0">>, <<"0001::1">>, <<"2001:0db8::1">>]]).

%% The bytes of an IP address as the host holds one: IPv4's four numbers a
%% byte each, and IPv6's eight two bytes each.
address_bytes({_, _, _, _} = IpAddress) -> list_to_binary(tuple_to_list(IpAddress));
address_bytes(IpAddress) -> << <<Part:16>> || Part <- tuple_to_list(IpAddress) >>.

%% report Appendix E.12, §3.8, §8.4, §12.2
foreign_test() ->
    Foreign = ern_named:functions('ern@foreign'),
    ?assertEqual(42, Foreign(term)(42)),
    ?assertEqual({'Some', 0.0}, Foreign(toFloat)(-0.0)),
    ?assertEqual({'Some', 3}, Foreign(toInt)(3)),
    ?assertEqual('None', Foreign(toInt)(3.0)),
    ?assertEqual({'Some', 1.5}, Foreign(toFloat)(1.5)),
    ?assertEqual('None', Foreign(toFloat)(1)),
    ?assertEqual({'Some', <<"s">>}, Foreign(toString)(<<"s">>)),
    ?assertEqual('None', Foreign(toString)(<<255>>)),
    ?assertEqual('None', Foreign(toString)("s")),
    ?assertEqual({'Some', true}, Foreign(toBool)(true)),
    ?assertEqual('None', Foreign(toBool)(1)),
    ?assertEqual({'Some', [1, x]}, Foreign(toList)([1, x])),
    ?assertEqual('None', Foreign(toList)(<<>>)),
    %% an improper list is no List; a regression test, it was answered as one
    ?assertEqual('None', Foreign(toList)([1 | x])).

%% report Appendix E.9: the shortest digits, plain from 0.0001 to below
%% 1.0e16 and with an exponent beyond, its sign only when negative, each
%% reading back as the same value. A regression test: 1.0e15 was written with
%% an exponent, as the host writes it.
float_to_string_test() ->
    Float = ern_named:functions('ern@float'),
    String = ern_named:functions('ern@string'),
    Cases = [{1.0e15, <<"1000000000000000.0">>},
             {9.999999999999998e15, <<"9999999999999998.0">>},
             {1.0e16, <<"1.0e16">>}, {1.0e-5, <<"1.0e-5">>}, {0.0001, <<"0.0001">>},
             {1.5e-7, <<"1.5e-7">>}, {123.0, <<"123.0">>}, {0.1, <<"0.1">>},
             {1.2345e20, <<"1.2345e20">>}, {0.0, <<"0.0">>}, {-2.5, <<"-2.5">>},
             {-1.0e-9, <<"-1.0e-9">>}, {12.5, <<"12.5">>}],
    [?assertEqual({Number, Text}, {Number, Float(toString)(Number)}) || {Number, Text} <- Cases],
    [?assertEqual({'Some', Number}, String(toFloat)(Float(toString)(Number)))
     || {Number, _} <- Cases].

%% report Appendix E.13: the same seed gives the same sequence, the seed
%% answered first and moved, and every draw from 0 to below the bound, each
%% of them met; a bound of 1 draws 0
random_test() ->
    Random = ern_named:functions('ern@random'),
    Draw = fun Draw(_, _, 0) -> [];
               Draw(Seed, Bound, Count) ->
                   {Next, Drawn} = Random(nextInt)(Seed, Bound),
                   [Drawn | Draw(Next, Bound, Count - 1)]
           end,
    Draws = Draw(Random(seed)(42), 6, 200),
    ?assertEqual(Draws, Draw(Random(seed)(42), 6, 200)),
    ?assertEqual([0, 1, 2, 3, 4, 5], lists:usort(Draws)),
    ?assertEqual([0, 0], Draw(Random(seed)(1), 1, 2)),
    {Next, _} = Random(nextInt)(Random(seed)(7), 1),
    ?assertNotEqual(Random(seed)(7), Next),
    {Moved, Fraction} = Random(nextFloat)(Random(seed)(7)),
    ?assertNotEqual(Random(seed)(7), Moved),
    ?assert(Fraction > 0.0 andalso Fraction < 1.0).

%% report Appendix E.13, §7.4: a bound below 1 faults with its cause, 0 and
%% a negative bound alike, where a negative bound drew from the bound to 0.
%% A regression test, written with the bound excluded
random_bound_below_one_test() ->
    Random = ern_named:functions('ern@random'),
    [?assertThrow({ern, fault, <<"a bound is 1 or above">>},
                  Random(nextInt)(Random(seed)(42), Bound))
     || Bound <- [0, -1, -3]].

%% report Appendix E.13: the generator is SplitMix64, so a seed's draws are
%% the reference sequence: from 0, a draw below 2^64, the whole 64-bit
%% range, is the reference output itself, and a seed names its number's
%% low 64 bits. A regression test, written with the move from the host's
%% `exsss`, whose sequence no report could promise.
random_splitmix64_test() ->
    Random = ern_named:functions('ern@random'),
    Whole = 1 bsl 64,
    {Seed1, First} = Random(nextInt)(Random(seed)(0), Whole),
    {Seed2, Second} = Random(nextInt)(Seed1, Whole),
    {_, Third} = Random(nextInt)(Seed2, Whole),
    ?assertEqual([16#E220A8397B1DCDAF, 16#6E789E6AA1B965F4, 16#06C45D188009454F],
                 [First, Second, Third]),
    ?assertEqual(Random(seed)(5), Random(seed)(5 + (1 bsl 64))),
    {_, Fraction} = Random(nextFloat)(Random(seed)(0)),
    ?assertEqual((float(16#E220A8397B1DCDAF bsr 12) + 0.5) / 4503599627370496.0, Fraction),
    %% a bound beyond 64 bits draws from as many words as it needs
    {_, Big} = Random(nextInt)(Random(seed)(1), 1 bsl 100),
    ?assert(Big >= 0 andalso Big < 1 bsl 100).

%% report Appendix E.13: the two mappings, by known answers from seed 1,
%% whose first draw is 16#910A2DEC89025CC1. `nextInt` answers the draw's
%% remainder by the bound, at 10, 3, 7 and 100; at 2^64 the draw itself;
%% at 2^63 + 1, above whose largest multiple below 2^64 the first three
%% draws lie, the fourth; and at 2^64 + 1 two draws read as one number, the
%% first its highest 64 bits. `nextFloat` answers the draw's highest 52
%% bits and 0.5, divided by 2^52. Written after the code, with the
%% mappings' sentences
random_mappings_test() ->
    Random = ern_named:functions('ern@random'),
    Drawn = fun(Bound) ->
                {_, Number} = Random(nextInt)(Random(seed)(1), Bound),
                Number
            end,
    ?assertEqual([5, 2, 2, 65], [Drawn(Bound) || Bound <- [10, 3, 7, 100]]),
    ?assertEqual([16#910A2DEC89025CC1, 8196980753821780235, 3306028831865606054],
                 [Drawn(Bound) || Bound <- [1 bsl 64, (1 bsl 63) + 1, (1 bsl 64) + 1]]),
    {_, Fraction} = Random(nextFloat)(Random(seed)(1)),
    ?assertEqual(0.5665615751722809, Fraction).

%% report Appendix E.14: the edge cases of Path, Ernest over String and its
%% primitives: a trailing separator, an absolute second operand, the root
%% alone, a name with an empty extension, and a dot file (the log's *A Shim
%% Reaches the Representation*).
path_edges_test() ->
    in_run(fun() ->
        Path = ern_named:functions('ern@path'),
        AsPath = fun(Text) -> {'Path', Text} end,
        ?assertEqual({'Some', <<"b">>}, Path(name)(AsPath(<<"a/b/">>))),
        ?assertEqual([<<"a">>, <<"b">>], Path(split)(AsPath(<<"a//b/">>))),
        ?assertEqual({'Some', AsPath(<<"a">>)}, Path(parent)(AsPath(<<"a/b/">>))),
        ?assertEqual(AsPath(<<"/var">>),
                     Path(['Path', '<>'])(AsPath(<<"/etc">>), AsPath(<<"/var">>))),
        ?assertEqual(AsPath(<<"/etc/hosts">>),
                     Path(['Path', '<>'])(AsPath(<<"/etc/">>), AsPath(<<"hosts">>))),
        ?assertEqual(AsPath(<<"b">>), Path(['Path', '<>'])(AsPath(<<"">>), AsPath(<<"b">>))),
        ?assertEqual([<<"/">>], Path(split)(AsPath(<<"/">>))),
        %% report Appendix E.14: a segment is written as given, one that holds a
        %% separator read as the segments it holds, and `under` refuses the path
        %% where it would leave the root. A regression test: the server's build
        %% showed the escape through `<>`
        ?assertEqual(AsPath(<<"/x/etc">>), Path(join)([<<"/x">>, <<"etc">>])),
        ?assertEqual(AsPath(<<"root//x">>), Path(join)([<<"root">>, <<"/x">>])),
        ?assertEqual(AsPath(<<"a//b">>), Path(join)([<<"a">>, <<"">>, <<"b">>])),
        ?assertEqual('None', Path(under)(AsPath(<<"root">>), Path(join)([<<"/x">>, <<"etc">>]))),
        ?assertEqual('None', Path(under)(AsPath(<<"root">>), Path(join)([<<"a/..">>, <<"b">>]))),
        ?assertEqual({'Some', AsPath(<<"root/a/b">>)},
                     Path(under)(AsPath(<<"root">>), Path(join)([<<"a/b">>]))),
        %% report Appendix E.14: the root has no name, a regression test of the
        %% rule, before which it was ""
        ?assertEqual('None', Path(name)(AsPath(<<"/">>))),
        ?assertEqual({'Some', <<>>}, Path(extension)(AsPath(<<"a.">>))),
        ?assertEqual('None', Path(extension)(AsPath(<<"a.d/b">>))),
        ?assertEqual(AsPath(<<"a/b/">>), Path(withoutExtension)(AsPath(<<"a/b.txt/">>))),
        %% report Appendix E.14: an empty extension leaves the dot, and removing
        %% one is withoutExtension's
        ?assertEqual(AsPath(<<"a/b.">>), Path(withExtension)(AsPath(<<"a/b.txt">>), <<>>)),
        ?assertEqual(AsPath(<<"a.d/b.md">>), Path(withExtension)(AsPath(<<"a.d/b">>), <<"md">>)),
        %% a dot that begins a name begins no extension, and the root has no name
        %% to extend; a regression test, `.bashrc`'s extension was `bashrc`, so
        %% removing it left an empty path
        ?assertEqual('None', Path(extension)(AsPath(<<".profile">>))),
        %% report Appendix E.14: an empty path, a `.` between separators and a
        %% trailing separator under a root, which the laws do not draw, the last
        %% joined as `<>` joins it; written with `under`
        ?assertEqual('None', Path(under)(AsPath(<<"/srv">>), AsPath(<<"">>))),
        ?assertEqual('None', Path(under)(AsPath(<<"/srv">>), AsPath(<<"a/./b">>))),
        ?assertEqual({'Some', AsPath(<<"/srv/a">>)},
                     Path(under)(AsPath(<<"/srv">>), AsPath(<<"a/">>))),
        ?assertEqual({'Some', <<"bak">>}, Path(extension)(AsPath(<<".profile.bak">>))),
        ?assertEqual(AsPath(<<".bashrc">>), Path(withoutExtension)(AsPath(<<".bashrc">>))),
        ?assertEqual(AsPath(<<"dir/.bashrc.txt">>),
                     Path(withExtension)(AsPath(<<"dir/.bashrc">>), <<"txt">>)),
        ?assertEqual(AsPath(<<"/">>), Path(withExtension)(AsPath(<<"/">>), <<"txt">>)),
        %% the dots that begin a name begin no extension, `..` is left as it is,
        %% and the rest of a path stays as written; a regression test, `..` had
        %% the extension "", which removing turned into `.`, and a doubled
        %% separator was made one
        ?assertEqual('None', Path(extension)(AsPath(<<"..">>))),
        ?assertEqual('None', Path(extension)(AsPath(<<"...">>))),
        ?assertEqual({'Some', <<"b">>}, Path(extension)(AsPath(<<"..a.b">>))),
        ?assertEqual(AsPath(<<"a/..">>), Path(withoutExtension)(AsPath(<<"a/..">>))),
        ?assertEqual(AsPath(<<"a/..">>), Path(withExtension)(AsPath(<<"a/..">>), <<"md">>)),
        ?assertEqual(AsPath(<<"a//b.md">>), Path(withExtension)(AsPath(<<"a//b.txt">>), <<"md">>)),
        ?assertEqual(AsPath(<<"a/b/c">>), Path(['Path', '<>'])(AsPath(<<"a//b">>), AsPath(<<"c">>)))
    end).

%% report Appendix E.14: `from`'s edge cases, which the laws draw seldom or
%% never: the directory itself, a path that does not begin with the
%% directory's segments, a step after them, a step inside them, the
%% separators as `split` reads them, and the empty directory
path_from_test() ->
    in_run(fun() ->
        Path = ern_named:functions('ern@path'),
        From = fun(Text, Directory) -> Path(from)({'Path', Text}, {'Path', Directory}) end,
        Some = fun(Text) -> {'Some', {'Path', Text}} end,
        %% the directory itself, which `under` would place no path to give
        ?assertEqual('None', From(<<"a/b">>, <<"a/b">>)),
        ?assertEqual('None', From(<<"/srv">>, <<"/srv/">>)),
        ?assertEqual('None', From(<<"/">>, <<"/">>)),
        %% a path that does not begin with the directory's segments, by
        %% segment and not by text, and either absolute alone
        ?assertEqual('None', From(<<"a/c">>, <<"a/b">>)),
        ?assertEqual('None', From(<<"ab/c">>, <<"a">>)),
        ?assertEqual('None', From(<<"a">>, <<"a/b">>)),
        ?assertEqual('None', From(<<"srv/a">>, <<"/srv">>)),
        ?assertEqual('None', From(<<"/srv/a">>, <<"srv">>)),
        %% a `.` or `..` after the directory's segments, which leaves it
        ?assertEqual('None', From(<<"/srv/../etc">>, <<"/srv">>)),
        ?assertEqual('None', From(<<"/srv/./a">>, <<"/srv">>)),
        ?assertEqual('None', From(<<"/srv/a/..">>, <<"/srv">>)),
        %% a `.` or `..` among the directory's own segments refuses nothing
        ?assertEqual(Some(<<"b">>), From(<<"./a/b">>, <<"./a">>)),
        ?assertEqual(Some(<<"y/z">>), From(<<"../x/y/z">>, <<"../x">>)),
        %% doubled and trailing separators read as `split` reads them
        ?assertEqual(Some(<<"a/b">>), From(<<"/srv//a/b/">>, <<"/srv/">>)),
        ?assertEqual(Some(<<"etc/hosts">>), From(<<"/etc/hosts">>, <<"/">>)),
        %% the empty directory: an absolute path is none of its, a relative
        %% one is itself
        ?assertEqual('None', From(<<"/a">>, <<"">>)),
        ?assertEqual(Some(<<"a/b">>), From(<<"a/b">>, <<"">>)),
        ?assertEqual('None', From(<<"">>, <<"">>))
    end).

%% report Appendix E.16, E.5: columns counts by grapheme, by its first code
%% point that counts: a combining mark adds none, alone it takes none; an
%% emoji sequence joined by ZWJ and a flag are one wide grapheme; a
%% pictograph is wide only with U+FE0F; a fullwidth letter is wide; a tab
%% and an escape sequence take none. Written with the code
columns_test() ->
    Terminal = ern_named:functions('ern@terminal'),
    Columns = fun(Chars) -> Terminal(width)(unicode:characters_to_binary(Chars)) end,
    ?assertEqual(1, Columns([$e, 16#301])),
    ?assertEqual(0, Columns([16#301])),
    ?assertEqual(2, Columns([16#1F468, 16#200D, 16#1F469, 16#200D, 16#1F467])),
    ?assertEqual(2, Columns([16#1F1F8, 16#1F1EA])),
    ?assertEqual(1, Columns([16#2764])),
    ?assertEqual(2, Columns([16#2764, 16#FE0F])),
    ?assertEqual(2, Columns([16#FF21])),
    ?assertEqual(0, Columns("\t")),
    ?assertEqual(2, Columns("\e[1;31mab\e[0m")),
    ?assertEqual(1, Columns("\e7a")),
    ?assertEqual([<<"a">>, <<"e", 16#301/utf8>>], ern_string:graphemes(<<"ae", 16#301/utf8>>)).

%% report Appendix E.14, §9.3
path_test() ->
    in_run(fun() ->
        Path = ern_named:functions('ern@path'),
        ?assertEqual({'Path', <<"a/b">>},
                     Path(['Path', '<>'])({'Path', <<"a">>}, {'Path', <<"b">>})),
        ?assertEqual({'Path', <<"a/b">>},
                     Path(['Path', '<>'])({'Path', <<"a/">>}, {'Path', <<"b">>})),
        ?assertEqual({'Path', <<"/b">>},
                     Path(['Path', '<>'])({'Path', <<"a">>}, {'Path', <<"/b">>})),
        %% report Appendix E.14: join is split's inverse, a root first staying
        %% one; a regression test of the rule, before which join took two paths,
        %% which `<>` now does
        ?assertEqual({'Path', <<"/etc/hosts">>}, Path(join)([<<"/">>, <<"etc">>, <<"hosts">>])),
        ?assertEqual({'Path', <<"a/b">>}, Path(join)(Path(split)({'Path', <<"a//b/">>}))),
        ?assertEqual({'Path', <<>>}, Path(join)([])),
        ?assertEqual([<<"/">>, <<"a">>, <<"b">>], Path(split)({'Path', <<"/a/b">>})),
        ?assertEqual([<<"a">>, <<"b">>], Path(split)({'Path', <<"a/b">>})),
        ?assertEqual({'Some', {'Path', <<"a">>}}, Path(parent)({'Path', <<"a/b">>})),
        ?assertEqual({'Some', {'Path', <<"/">>}}, Path(parent)({'Path', <<"/a">>})),
        ?assertEqual('None', Path(parent)({'Path', <<"a">>})),
        ?assertEqual('None', Path(parent)({'Path', <<"/">>})),
        ?assertEqual({'Some', <<"b.txt">>}, Path(name)({'Path', <<"a/b.txt">>})),
        ?assertEqual({'Some', <<"txt">>}, Path(extension)({'Path', <<"a/b.txt">>})),
        ?assertEqual('None', Path(extension)({'Path', <<"a/b">>})),
        ?assertEqual({'Path', <<"a/b.md">>},
                     Path(withExtension)({'Path', <<"a/b.txt">>}, <<"md">>)),
        ?assertEqual({'Path', <<"a/b.md">>}, Path(withExtension)({'Path', <<"a/b">>}, <<"md">>)),
        ?assertEqual({'Path', <<"a/b">>}, Path(withoutExtension)({'Path', <<"a/b.txt">>})),
        ?assertEqual(true, Path(isAbsolute)({'Path', <<"/a">>})),
        ?assertEqual(false, Path(isAbsolute)({'Path', <<"a">>})),
        ?assertEqual(<<"a">>, Path(toString)({'Path', <<"a">>}))
    end).

%% report §7.4: `fault(c)` faults with the cause
fault_test() ->
    ?assertThrow({ern, fault, <<"x">>}, ern_rt:fault(<<"x">>)).

%% Test run in a directory of its own, named for it by Prefix and made
%% under the run's, which `make` removes when the run ends, or under the
%% host's temporary directory where no run's is given; the directory goes
%% when Test ends, whatever its outcome, since the flake hunt runs a test
%% again in the same host.
scratch(Prefix, Test) ->
    ern_helpers:tmp(Prefix, Test).

%% report Appendix E.25, §4.9: the ordered set, a sorted list, each function
%% that needs the order taking it after the arguments the program writes, as
%% the compiler supplies it; `put` and `fromList` keep the element already
%% there; written after the code
ordered_set_test() ->
    Set = ern_named:functions('ern@ordered_set'),
    Compare = ern_named:function('ern@int', ['Int', compare]),
    Small = Set(fromList)([3, 1, 3], Compare),
    ?assertEqual([1, 3], Set(toList)(Small)),
    ?assertEqual({2, false, true},
                 {Set(size)(Small), Set(isEmpty)(Small), Set(isEmpty)(Set(empty)())}),
    ?assertEqual({true, false},
                 {Set(contains)(Small, 3, Compare), Set(contains)(Small, 2, Compare)}),
    ?assertEqual([1, 2, 3], Set(toList)(Set(put)(Small, 2, Compare))),
    ?assertEqual([3], Set(toList)(Set(remove)(Small, 1, Compare))),
    ?assertEqual([1, 3], Set(toList)(Set(remove)(Small, 2, Compare))),
    Other = Set(fromList)([2, 3], Compare),
    ?assertEqual([1, 2, 3], Set(toList)(Set(union)(Small, Other, Compare))),
    ?assertEqual([3], Set(toList)(Set(intersection)(Small, Other, Compare))),
    ?assertEqual([1], Set(toList)(Set(difference)(Small, Other, Compare))),
    ?assertEqual({true, false}, {Set(isSubset)(Set(fromList)([3], Compare), Small, Compare),
                                 Set(isSubset)(Other, Small, Compare)}),
    ?assertEqual({{'Some', 1}, {'Some', 3}, 'None', 'None'},
                 {Set(minimum)(Small), Set(maximum)(Small), Set(minimum)(Set(empty)()),
                  Set(maximum)(Set(empty)())}),
    %% map and filterMap take the result's order
    ?assertEqual([0, 1], Set(toList)(Set(map)(Small, fun(X) -> X div 2 end, Compare))),
    Tens = fun(1) -> 'None'; (X) -> {'Some', X * 10} end,
    ?assertEqual([30], Set(toList)(Set(filterMap)(Small, Tens, Compare))),
    ?assertEqual([3], Set(toList)(Set(filter)(Small, fun(X) -> X > 1 end))),
    ?assertEqual(4, Set(foldLeft)(Small, 0, fun(Acc, X) -> Acc + X end)),
    ?assertEqual({true, false, {'Some', 3}},
                 {Set(any)(Small, fun(X) -> X > 2 end), Set(all)(Small, fun(X) -> X > 2 end),
                  Set(find)(Small, fun(X) -> X > 1 end)}),
    %% two elements the order calls Equal are one, the first kept
    ByKey = fun({Key, _}, {OtherKey, _}) ->
                    (ern_named:function('ern@int', ['Int', compare]))(Key, OtherKey)
            end,
    Kept = Set(fromList)([{1, first}, {1, second}], ByKey),
    ?assertEqual([{1, first}], Set(toList)(Kept)),
    ?assertEqual([{1, first}], Set(toList)(Set(put)(Kept, {1, third}, ByKey))).

%% report Appendix E.26, §4.9: the ordered map, a sorted list of pairs, each
%% function that needs the keys' order taking it after the arguments the
%% program writes; `put` and `fromList` keep the later value; written after
%% the code
ordered_map_test() ->
    Map = ern_named:functions('ern@ordered_map'),
    Compare = ern_named:function('ern@int', ['Int', compare]),
    Ages = Map(fromList)([{2, b}, {1, a}, {2, c}], Compare),
    ?assertEqual([{1, a}, {2, c}], Map(toList)(Ages)),
    ?assertEqual({[1, 2], [a, c]}, {Map(keys)(Ages), Map(values)(Ages)}),
    ?assertEqual({2, false, true},
                 {Map(size)(Ages), Map(isEmpty)(Ages), Map(isEmpty)(Map(empty)())}),
    ?assertEqual({{'Some', a}, 'None'}, {Map(get)(Ages, 1, Compare), Map(get)(Ages, 3, Compare)}),
    ?assertEqual({true, false}, {Map(contains)(Ages, 2, Compare), Map(contains)(Ages, 3, Compare)}),
    ?assertEqual([{1, z}, {2, c}], Map(toList)(Map(put)(Ages, 1, z, Compare))),
    ?assertEqual([{2, c}], Map(toList)(Map(remove)(Ages, 1, Compare))),
    Counted = Map(update)(Map(empty)(), 7, fun('None') -> 1; ({'Some', N}) -> N + 1 end, Compare),
    ?assertEqual([{7, 1}], Map(toList)(Counted)),
    ?assertEqual([{1, b}, {3, d}],
                 Map(toList)(Map(merge)(Map(fromList)([{1, a}], Compare),
                                      Map(fromList)([{1, b}, {3, d}], Compare), Compare))),
    ?assertEqual([{1, 3}],
                 Map(toList)(Map(mergeWith)(Map(fromList)([{1, 1}], Compare),
                                          Map(fromList)([{1, 2}], Compare),
                                          fun(_, Mine, Theirs) -> Mine + Theirs end, Compare))),
    ?assertEqual([{1, 1}, {2, 2}],
                 Map(toList)(Map(map)(Ages, fun(Key, _) -> Key end))),
    ?assertEqual([{2, c}], Map(toList)(Map(filter)(Ages, fun(Key, _) -> Key > 1 end))),
    ?assertEqual(3, Map(foldLeft)(Ages, 0, fun(Acc, Key, _) -> Acc + Key end)),
    ?assertEqual({'Some', {2, c}}, Map(find)(Ages, fun(Key, _) -> Key > 1 end)),
    %% report Appendix E.26: the entries of the least and the greatest key,
    %% None for the empty map. A regression test, written with the code
    ?assertEqual({{'Some', {1, a}}, {'Some', {2, c}}, 'None', 'None'},
                 {Map(minimum)(Ages), Map(maximum)(Ages), Map(minimum)(Map(empty)()),
                  Map(maximum)(Map(empty)())}).

%%
%% Programs run as the runner runs them (ern_program)
%%

%% report §3.9, §4.6, §5.9, §6.5, §6.9, Appendix E.15: `Clock.sleep` takes
%% no message, so a function that sleeps receives nothing and runs where
%% one that receives nothing is expected: in an initializer, at `Never`; in
%% a match guard; in a monitor's wrap and an alarm's, which a delivery
%% applies; and in an adapted address's function, which the send applies
%% in the sender. Each sleep is the one under test, its time immaterial. A
%% regression test, written after the code; the delivery of a peer's
%% message is sleep_on_delivery_test's
sleep_receives_nothing_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Died(Down) | Rang | Got(Int)\n"
        "let ready : Int = { Clock.sleep(1); 5 }\n"
        "fn positive(n : Int) : Bool =\n"
        "    match n { k when { Clock.sleep(1); k > 0 } -> true | _ -> false }\n"
        "fn short() : Process = Process.fromAddress(spawn(fn() = Unit))\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    Io.println(Int.toString(ready));\n"
        "    Io.println(Bool.toString(positive(1)));\n"
        "    monitor(short(), fn(d) = { Clock.sleep(1); Died(d) });\n"
        "    receive { Died(_) -> Io.println(\"wrapped\") };\n"
        "    let _ = Clock.alarm(0, fn(_) = { Clock.sleep(1); Rang });\n"
        "    receive { Rang -> Io.println(\"rang\") };\n"
        "    send(adapted(self(), fn(n : Int) = { Clock.sleep(1); Got(n) }), 3);\n"
        "    receive { Got(n) -> Io.println(Int.toString(n)) }\n"
        "}\n"),
    ?assertEqual(<<"5\ntrue\nwrapped\nrang\n3\n">>, Output).

%% report §3.9, §6.3, §6.5, §6.6, §6.9, §8.6, Appendix E.15: a sleep takes no
%% message. A fault that an adapted address's function gives a process
%% while it waits for a call's answer stands in its mailbox through that
%% wait and through the sleep after it, and the process faults at the
%% `receive` that reaches it; the fault is sent before the call is
%% answered, by the process that answers it. A restart a supervisor asks
%% for reaches a sibling that sleeps, which runs its function again. The
%% sibling sleeps past the host's longest wait, 2^32 - 1 ms, which a sleep
%% waits as any other time (§6.3), and the restart does not wait for the
%% time. A regression test, written after the code, and again as the fault
%% left every wait but a `receive`'s; it does not cover a restart a
%% supervisor of another node asks for
sleep_meets_a_fault_and_a_restart_test() ->
    {ok, Faulted} = ern_program:run(
        "type Msg = Ready(Reply(Unit)) | Slept | Died(Down)\n"
        "fn napping(main : Address(Msg)) : Unit receiving Int = {\n"
        "    Address.callForever(main, Ready);\n"
        "    Clock.sleep(1);\n"
        "    send(main, Slept);\n"
        "    receive { _ -> Unit }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let me = self();\n"
        "    let napper = spawnMonitored(fn() = napping(me), Died);\n"
        "    receive {\n"
        "        Ready(reply) -> {\n"
        "            send(adapted(napper, fn(n : Int) = 10 / n), 0);\n"
        "            answer(reply, Unit)\n"
        "        }\n"
        "    };\n"
        "    receive { Slept -> Io.println(\"slept\") };\n"
        "    receive { Died(d) -> Io.println(Io.show(d.reason)) }\n"
        "}\n"),
    ?assertEqual(<<"slept\nFault(\"division by zero\")\n">>, Faulted),
    {ok, Restarted} = ern_program:run(
        "type Msg = Began(String) | Boom\n"
        "let sup : Address(Supervisor.GroupMsg) = spawn(Supervisor.group(Supervisor.OneForAll,"
        " RestartLimit(restarts = 3, within = 60000)))\n"
        "fn booms() : Unit receiving Msg = receive {"
        " Boom -> { let z = List.size([]); let _ = 1 / z; Unit } }\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let me = self();\n"
        "    let a = spawn(Supervisor.child(sup, fn() = { send(me, Began(\"a\")); booms() }));\n"
        "    let _ = spawn(Supervisor.child(sup, fn() = {\n"
        "        send(me, Began(\"b\"));\n"
        "        Clock.sleep(5000000000)\n"
        "    }));\n"
        "    let began = fn(_) = receive { Began(name) -> name };\n"
        "    let first = List.map([1, 2], began);\n"
        "    send(a, Boom);\n"
        "    let again = List.map([1, 2], began);\n"
        "    Io.println(String.join(List.sort(first), \" \") <> \", \""
        " <> String.join(List.sort(again), \" \"))\n"
        "}\n"),
    ?assertEqual(<<"a b, a b\n">>, Restarted).

%% report §6.8, §6.3, §6.9, Appendix E.15: a process whose function
%% receives `Never`, with a `monitor` whose wrap faults, sleeps and calls
%% on, its sleep and its wait for the call's answer meeting no fault, and
%% faults with the wrap's cause where it calls a function whose mailbox
%% type is a variable and which receives. The monitor is of a process that
%% has ended, so its Down, and the wrap's fault, come at once. Written with
%% the code
never_receiving_meets_a_fault_at_a_receive_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Gone(Down) | Ended(Down) | Ask(Reply(Int))\n"
        "fn drained() = receive { _ -> Unit }\n"
        "fn quiet(victim : Process, main : Address(Msg)) : Unit receiving Never = {\n"
        "    monitor(victim, fn(_) = fault(\"the wrap faulted\"));\n"
        "    Clock.sleep(1);\n"
        "    let n = Address.callForever(main, Ask);\n"
        "    Io.println(\"slept and called: \" <> Int.toString(n));\n"
        "    drained()\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let victim = Process.fromAddress(spawnMonitored(fn() = Unit, Gone));\n"
        "    receive { Gone(_) -> Unit };\n"
        "    let me = self();\n"
        "    let _ = spawnMonitored(fn() = quiet(victim, me), Ended);\n"
        "    receive { Ask(reply) -> answer(reply, 7) };\n"
        "    receive { Ended(down) -> Io.println(Io.show(down.reason)) }\n"
        "}\n"),
    ?assertEqual(<<"slept and called: 7\nFault(\"the wrap faulted\")\n">>, Output).

%% report §3.9, §6.5, Appendix E.15: an adapted address's function that
%% sleeps, and so receives nothing, is applied on delivery by the process
%% the node keeps for the address and a peer that sends to it, handed the
%% message as a peer's worker hands it one, and what it answers reaches the
%% target. A regression test, written after the code; the peer is stood in
%% for, as the runtime's tests stand in for it (ern_rt_tests:kept_applied/1)
sleep_on_delivery_test() ->
    Text = "export fn doubled(n : Int) : Int = { Clock.sleep(1); n * 2 }\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Text),
    Build = #{source_hash => <<>>, deps => [], standard => false},
    {ok, ErlangModule, Beam} = ern_compile:compile(['M'], Typed, Interface, Env, Build),
    {module, ErlangModule} = code:load_binary(ErlangModule, "test", Beam),
    Doubled = ern_named:function(ErlangModule, doubled),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Kept = ern_rt:kept(ern_rt:adapted(ern_rt:self(), Doubled)),
               Kept ! {apply, 21},
               receive {applied, Kept} -> Kept ! stop end,
               receive Delivered -> Self ! {delivered, Delivered} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(42, receive {delivered, Delivered} -> Delivered end).

%% report Appendix E.15, §8.6, §6.9: `Clock.cancel` ends an alarm that has
%% neither fired nor ended and answers true, and any process of the node
%% may cancel it; an alarm canceled already, one that fired, and one its
%% process's restart canceled it leaves and answers false, and a fired
%% alarm's message is delivered, its wrap having told the caller it fired.
%% No message comes of a canceled alarm, which is no source then: a
%% `receive` for it alone is a deadlock
cancel_test() ->
    {{fault, <<"deadlock">>, _}, Output} = ern_program:run(
        "type Msg = Rang | Fired | Canceled(Bool)\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let me = self();\n"
        "    let alarm = Clock.alarm(60000, fn(_) = Rang);\n"
        "    Io.println(Bool.toString(Clock.cancel(alarm)));\n"
        "    Io.println(Bool.toString(Clock.cancel(alarm)));\n"
        "    let other = Clock.alarm(60000, fn(_) = Rang);\n"
        "    let _ = spawn(fn() = send(me, Canceled(Clock.cancel(other))));\n"
        "    receive { Canceled(done) -> Io.println(Bool.toString(done)) };\n"
        "    let fired = Clock.alarm(0, fn(_) = { send(me, Fired); Rang });\n"
        "    receive { Fired -> Unit };\n"
        "    Io.println(Bool.toString(Clock.cancel(fired)));\n"
        "    receive { Rang -> Io.println(\"rang\") };\n"
        "    receive { Rang -> Io.println(\"rang again\") }\n"
        "}\n"),
    ?assertEqual(<<"true\nfalse\ntrue\nfalse\nrang\n">>, Output),
    {ok, Restarted} = ern_program:run(
        "type SetterMsg = Arm | Crash | Rang\n"
        "type Msg = Began | Armed(Clock.Alarm)\n"
        "fn setter(me : Address(Msg)) : Unit receiving SetterMsg = {\n"
        "    send(me, Began);\n"
        "    receive {\n"
        "        Arm -> {\n"
        "            send(me, Armed(Clock.alarm(60000, fn(_) = Rang)));\n"
        "            receive { Crash -> fault(\"crash\") }\n"
        "        }\n"
        "    }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let me = self();\n"
        "    let limit = RestartLimit(restarts = 1, within = 60000);\n"
        "    let s = spawn(restarting(limit, fn() = setter(me)));\n"
        "    receive { Began -> send(s, Arm) };\n"
        "    let alarm = receive { Armed(alarm) -> alarm };\n"
        "    send(s, Crash);\n"
        "    receive { Began -> Io.println(Bool.toString(Clock.cancel(alarm))) };\n"
        "    kill(Process.fromAddress(s))\n"
        "}\n"),
    ?assertEqual(<<"false\n">>, Restarted).

%% report Appendix E.3, E.4, §3.10: Map and Set end to end, with
%% structural equality
maps_sets_test() ->
    {ok, Output} = ern_program:run(
        "export fn main() : Unit = {\n"
        "    let m = Map.put(Map.put(Map.empty, \"a\", 1), \"b\", 2);\n"
        "    let s = Set.put(Set.fromList([1, 2]), 3);\n"
        "    Io.println(Int.toString(Option.withDefault(Map.get(m, \"b\"), 0)));\n"
        "    Io.println(Int.toString(Map.fold(m, 0, fn(acc, _, v) = acc + v)));\n"
        "    Io.println(Bool.toString(Set.contains(s, 3)));\n"
        "    Io.println(Int.toString(Set.size(Set.union(s, Set.fromList([3, 4])))));\n"
        "    Io.println(Bool.toString(Set.fromList([1, 2]) == Set.fromList([2, 1])))\n"
        "}\n"),
    ?assertEqual(<<"2\n3\ntrue\n4\ntrue\n">>, Output).

%% report Appendix E.13, §4.2, §3.8: a standard library foreign type in its
%% namespace, and every draw within its bound, which it is below
random_seed_in_its_namespace_test() ->
    {ok, Output} = ern_program:run(
        "fn draw(s : Random.Seed, n : Int) : List(Int) = if n == 0 then [] else {\n"
        "    let #(s1, x) = Random.nextInt(s, 5);\n"
        "    x :: draw(s1, n - 1)\n"
        "}\n"
        "export fn main() : Unit = {\n"
        "    let xs = draw(Random.seed(42), 50);\n"
        "    Io.println(Bool.toString(List.all(xs, fn(x) = x >= 0 && x < 5)))\n"
        "}\n"),
    ?assertEqual(<<"true\n">>, Output).

%% report Appendix E.15, E.14, §9.3: Clock.alarm delivers the wrapped Unit to
%% the caller, Clock.now is a time, Path is the prelude's
clock_path_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Tick\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let t0 = Clock.now();\n"
        "    let _ = Clock.alarm(10, fn(_) = Tick);\n"
        "    receive { Tick -> Unit };\n"
        "    Io.println(Bool.toString(Clock.now() >= t0 + 10));\n"
        "    Io.println(Path.toString(Path(\"a\") <> Path(\"b\")))\n"
        "}\n"),
    ?assertEqual(<<"true\na/b\n">>, Output).

%% report §12.1: a write to standard output returns once the stream has taken
%% it, so a program writing to a slow stream goes at its pace: after each
%% write the stream has taken it and every write before it, which the
%% stream counts and the program reads
io_write_waits_test() ->
    Self = self(),
    Taken = counters:new(1, []),
    persistent_term:put({?MODULE, taken}, Taken),
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'],
        "foreign fn taken() : Int = \"ern_stdlib_tests:taken/0\"\n"
        "export fn main() : Unit = {\n"
        "    let kept = List.all(List.range(1, 10), fn(n) = {\n"
        "        Io.println(Int.toString(n));\n"
        "        taken() >= n\n"
        "    });\n"
        "    Io.printlnError(Io.show(kept))\n"
        "}\n"),
    {ok, ErlangModule, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    {module, ErlangModule} = code:load_binary(ErlangModule, "test", Beam),
    ok = ern_rt:run_main(fun() -> (ern_named:main(ErlangModule))() end, <<"main">>,
                         #{stdout => fun(_) -> counters:add(Taken, 1, 1) end,
                           stderr => fun(Text) -> Self ! {err, Text} end}),
    persistent_term:erase({?MODULE, taken}),
    ?assertEqual(<<"true\n">>, receive {err, Text} -> Text after 0 -> none end).

%% The writes io_write_waits_test's standard output has taken.
-spec taken() -> non_neg_integer().
taken() ->
    counters:get(persistent_term:get({?MODULE, taken}), 1).

%% report Appendix E.1: Io.writeError writes its bytes to standard error as
%% they are, a byte that is not UTF-8 among them, and nothing to standard
%% output. Written with the code
io_write_error_test() ->
    Self = self(),
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'],
        "export fn main() : Unit = Io.writeError(<<104, 105, 255>>)\n"),
    {ok, ErlangModule, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    {module, ErlangModule} = code:load_binary(ErlangModule, "test", Beam),
    ok = ern_rt:run_main(fun() -> (ern_named:main(ErlangModule))() end, <<"main">>,
                         #{stdout => fun(Text) -> Self ! {out, Text} end,
                           stderr => fun(Text) -> Self ! {err, Text} end}),
    ?assertEqual(<<104, 105, 255>>, receive {err, Text} -> Text after 0 -> none end),
    ?assertEqual(none, receive {out, Written} -> Written after 0 -> none end).
