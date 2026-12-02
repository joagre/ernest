%% A line appended by its path, as Fs.append writes one, against a line
%% written through a file kept open, OTP alone.
%% erlc append.erl && erl -noshell -pa . -run append main DIR
%% 10,000 lines of 100 bytes each way, 5 times, the median.
-module(append).
-export([main/1]).

-define(LINES, 10000).

main([Dir]) ->
    P = filename:join(Dir, "log"),
    Line = binary:copy(<<"x">>, 99),
    Bytes = <<Line/binary, "\n">>,
    ByPath = median([time(fun() -> by_path(P, Bytes, ?LINES) end) || _ <- lists:seq(1, 5)]),
    Open = median([time(fun() -> open_file(P, Bytes) end) || _ <- lists:seq(1, 5)]),
    io:format("~s~n", [Dir]),
    io:format("appended by the path, an open and a close each line: ~.1f us a line~n",
              [ByPath / ?LINES]),
    io:format("written through a file kept open:                    ~.1f us a line~n",
              [Open / ?LINES]),
    file:delete(P),
    halt().

time(F) -> {T, _} = timer:tc(F), T.
median(L) -> lists:nth((length(L) + 1) div 2, lists:sort(L)).

by_path(_P, _Bytes, 0) -> ok;
by_path(P, Bytes, N) ->
    ok = file:write_file(P, Bytes, [raw, append]),
    by_path(P, Bytes, N - 1).

open_file(P, Bytes) ->
    {ok, F} = file:open(P, [append, raw, binary]),
    written(F, Bytes, ?LINES),
    ok = file:close(F).

written(_F, _Bytes, 0) -> ok;
written(F, Bytes, N) ->
    ok = file:write(F, Bytes),
    written(F, Bytes, N - 1).
