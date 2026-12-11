%% Whether a send of nothing waits while the host's socket holds bytes, by
%% the host's busy state under the documented watermarks: a socket whose
%% far end reads nothing for 300 ms is given 4 MB, its watermarks set to
%% 1 and 0... then a helper sends nothing twice and says when it returned,
%% beside when send_pend first read 0. OTP alone:
%%   erlc drained.erl && erl -noshell -eval 'drained:main(), halt().'
-module(drained).
-export([main/0]).

main() ->
    [try_marks(High, Low) || {High, Low} <- [{1, 0}, {1, 1}, {2, 1}]],
    ok.

try_marks(High, Low) ->
    {ok, L} = gen_tcp:listen(0, [binary, {active, false}, {recbuf, 8192}, {ip, loopback}]),
    {ok, Port} = inet:port(L),
    Self = self(),
    Start = erlang:monotonic_time(millisecond),
    spawn(fun() ->
              {ok, A} = gen_tcp:accept(L),
              timer:sleep(300),
              Self ! {reading, erlang:monotonic_time(millisecond) - Start},
              drain(A)
          end),
    {ok, S} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}, {sndbuf, 16384},
                                                      {high_watermark, 1 bsl 30},
                                                      {low_watermark, 1 bsl 29}]),
    %% the far end takes 8 KB and its kernel some more; the rest waits in the host
    ok = gen_tcp:send(S, binary:copy(<<1>>, 4 bsl 20)),
    {ok, [{send_pend, Pend}]} = inet:getstat(S, [send_pend]),
    Busy = erlang:port_info(S, queue_size),
    io:format("queue_size before the marks: ~p~n", [Busy]),
    Set = inet:setopts(S, [{high_watermark, High}, {low_watermark, Low}]),
    Helper = spawn(fun() ->
                       gen_tcp:send(S, <<>>),
                       R1 = erlang:monotonic_time(millisecond) - Start,
                       gen_tcp:send(S, <<>>),
                       R2 = erlang:monotonic_time(millisecond) - Start,
                       {ok, [{send_pend, P}]} = inet:getstat(S, [send_pend]),
                       Self ! {helper, R1, R2, P, erlang:monotonic_time(millisecond) - Start}
                   end),
    Reading = receive {reading, T} -> T end,
    {helper, R1, R2, P, Returned} = receive {helper, _, _, _, _} = H -> H after 10000 -> {helper, x, x, x, timeout} end,
    io:format("marks ~p/~p set ~p: send_pend before ~B; far end reads from ~B ms; "
              "the sends of nothing returned at ~p and ~p ms, the helper at ~p ms, send_pend then ~p~n",
              [High, Low, Set, Pend, Reading, R1, R2, Returned, P]),
    exit(Helper, kill),
    gen_tcp:close(S), gen_tcp:close(L).

drain(A) ->
    case gen_tcp:recv(A, 0) of
        {ok, _} -> drain(A);
        _ -> ok
    end.
