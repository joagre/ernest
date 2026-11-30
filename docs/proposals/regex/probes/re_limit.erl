%% What the host's limits on a match are, and what a match holds on its way
%% to one. Linux alone, which gives the node's memory at its most.
%% OTP alone: erlc re_limit.erl && erl -noshell -run re_limit main
-module(re_limit).
-export([main/0, measured/3]).

main() ->
    Nested = <<"(a+)+$">>,
    Run = fun(K) -> <<(binary:copy(<<"a">>, K))/binary, "b">> end,
    [begin
         Least = least(fun(N) ->
                               re:run(Run(K), Nested, [unicode, report_errors, {match_limit, N}])
                                   =/= {error, match_limit}
                       end, 1, 1 bsl 28),
         {Answer, Ms, _} = alone(Run(K), Nested, []),
         io:format("(a+)+$ on ~p a and a b: the least limit that answers is ~p, the host's answers ~p in ~p ms~n",
                   [K, Least, Answer, Ms])
     end || K <- [21, 22]],
    said("(a+)+$ on 20 runs of 21 a and a b", alone(binary:copy(Run(21), 20), Nested, [])),
    Text = fun(Size) -> <<(binary:copy(<<"ab">>, Size div 2))/binary, "c">> end,
    [said(io_lib:format("~s on ~p characters", [Pattern, Size]), alone(Text(Size), Pattern, []))
     || Pattern <- [<<"(a|b)*c">>, <<"(?:a|b)*c">>, <<"[ab]*c">>, <<".*c">>, <<"(\\w+\\s?)*c">>],
        Size <- [1000000, 5000000]],
    said("(*LIMIT_DEPTH=10)(a|b)*c on 100 characters", alone(Text(100), <<"(*LIMIT_DEPTH=10)(a|b)*c">>, [])),
    said("the same without report_errors", alone(Text(100), <<"(*LIMIT_DEPTH=10)(a|b)*c">>, [quiet])),
    said("(*LIMIT_HEAP=1)(a|b)*c on 100 characters", alone(Text(100), <<"(*LIMIT_HEAP=1)(a|b)*c">>, [])),
    said("(*LIMIT_HEAP=100)(a|b)*c on 400,000 characters",
         alone(Text(400000), <<"(*LIMIT_HEAP=100)(a|b)*c">>, [])),
    halt().

%% One run on a node of its own: its answer, its milliseconds, and the
%% megabytes the node's memory rose by, at its most, during it.
alone(Subject, Pattern, Options) ->
    {ok, Peer, _} = peer:start(#{name => peer:random_name(), connection => standard_io}),
    Result = peer:call(Peer, ?MODULE, measured, [Subject, Pattern, Options], infinity),
    peer:stop(Peer),
    Result.

-spec measured(binary(), binary(), [quiet]) -> {term(), integer(), integer()}.
measured(Subject, Pattern, Options) ->
    Before = memory(<<"VmRSS">>),
    Start = erlang:monotonic_time(millisecond),
    RunOptions = [unicode, {capture, none}] ++ [report_errors || not lists:member(quiet, Options)],
    {Pid, Ref} = spawn_monitor(fun() -> exit({answer, re:run(Subject, Pattern, RunOptions)}) end),
    Answer = receive
                 {'DOWN', Ref, process, Pid, {answer, Value}} -> Value;
                 {'DOWN', Ref, process, Pid, {Reason, _}} -> {the_process_died, Reason}
             end,
    {Answer, erlang:monotonic_time(millisecond) - Start, memory(<<"VmHWM">>) - Before}.

memory(Line) ->
    {ok, Status} = file:read_file("/proc/self/status"),
    {match, [Kilobytes]} = re:run(Status, <<Line/binary, ":\\s+(\\d+)">>, [{capture, all_but_first, binary}]),
    binary_to_integer(Kilobytes) div 1024.

least(_Good, Low, High) when Low >= High -> Low;
least(Good, Low, High) ->
    Middle = (Low + High) div 2,
    case Good(Middle) of
        true -> least(Good, Low, Middle);
        false -> least(Good, Middle + 1, High)
    end.

said(What, {Answer, Ms, Megabytes}) ->
    io:format("~s: ~p in ~p ms, ~p MB more held at its most~n", [What, Answer, Ms, Megabytes]).
