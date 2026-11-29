%% A let-go's delete and purge, timed with N processes alive, each waiting
%% in a receive of this module's, and the let-go unit holding a literal of
%% 1,000 terms, which the literal area collector reads each process's heap
%% for. OTP alone:
%%   erlc purge_cost.erl && erl -noshell -run purge_cost main literal 0 10000 100000
%% and `none` in place of `literal` for a unit with no literal.
-module(purge_cost).
-export([main/1, wait/0]).

main([Kind | Counts]) ->
    Body = case Kind of
               "literal" -> erl_parse:abstract(lists:seq(1, 1000));
               "none" -> {atom, 1, ok}
           end,
    Forms = [{attribute, 1, module, letgo}, {attribute, 1, export, [{f, 0}]},
             {function, 1, f, 0, [{clause, 1, [], [], [Body]}]}],
    {ok, letgo, Beam} = compile:forms(Forms, []),
    lists:foreach(fun(Count) -> run(list_to_integer(Count), Beam) end, Counts),
    halt().

run(Count, Beam) ->
    Pids = [spawn(?MODULE, wait, []) || _ <- lists:seq(1, Count)],
    Times = [cycle(Beam) || _ <- lists:seq(1, 20)],
    io:format("~7w processes alive: delete and purge ~.2f ms (median of 20)~n",
              [erlang:system_info(process_count), lists:nth(10, lists:sort(Times)) / 1000]),
    [exit(Pid, kill) || Pid <- Pids],
    ok.

cycle(Beam) ->
    {module, letgo} = code:load_binary(letgo, "letgo", Beam),
    _ = letgo:f(),
    {Us, false} = timer:tc(fun() -> true = code:delete(letgo), code:purge(letgo) end),
    Us.

wait() ->
    receive stop -> ok end.
