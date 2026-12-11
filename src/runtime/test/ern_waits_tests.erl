%% The waits the tests share (ern_waits), each on what it means rather than
%% on a time.
-module(ern_waits_tests).

-include_lib("eunit/include/eunit.hrl").

%% The log's *The Tests Wait on What They Mean*: until/2 answers `ended` for a
%% process that ends while it waits, and for one that had ended before. A
%% regression test: the wait read only the trace of the process's
%% scheduling, which shows no end, and waited for ever; a process that had
%% ended raised as its trace was turned on
until_ended_test() ->
    Pid = spawn(fun() -> receive go -> ok end end),
    Self = self(),
    Waiter = spawn(fun() -> Self ! {until, ern_waits:until(Pid, fun() -> false end)} end),
    ok = ern_waits:waiting(Waiter),
    Pid ! go,
    ?assertEqual({until, ended}, receive {until, _} = Answer -> Answer end),
    ?assertEqual(ended, ern_waits:until(Pid, fun() -> true end)).

%% The log's *The Tests' Waits Spin*: until/2 asks a test that reads what
%% the host answers in the process itself, its dictionary here, once of a
%% process that waits, and nothing again while the process does nothing,
%% each trace message the process made taken; a message that changes the
%% process is asked of. A regression test: the wait asked again as each
%% run of the process ended, the run its own read made among them, and
%% ran the process without end
until_asks_nothing_of_a_still_process_test() ->
    Self = self(),
    Pid = spawn(fun() -> receive {put, Value} -> put(key, Value), receive stop -> ok end end end),
    ok = ern_waits:waiting(Pid),
    Test = fun() ->
               Self ! asked,
               erlang:process_info(Pid, {dictionary, key}) =:= {{dictionary, key}, set}
           end,
    Waiter = spawn(fun() -> Self ! {until, ern_waits:until(Pid, Test)} end),
    receive asked -> ok end,
    ok = settled(Waiter, Pid),
    _ = counted(asked),
    ok = settled(Waiter, Pid),
    ?assertEqual(0, counted(asked)),
    Pid ! {put, set},
    ?assertEqual({until, ok}, receive {until, _} = Answer -> Answer end),
    Pid ! stop.

%% The log's *The Tests' Waits Spin*, report §10: freed/2 reads the
%% binaries of a hibernated process that holds a large one, a read the
%% host answers in the process itself, and reads nothing again while the
%% process does nothing; it answers once the process drops the binary by
%% hibernating again, a compaction the host does not trace as a
%% collection. A trace session of the test's own counts the reads, traced
%% to a counter, so that the waits here that take a process's trace
%% messages out take none of these. A regression test: the wait read again
%% as each hibernated run ended, the run its own read made among them, and
%% ran the process without end
freed_reads_nothing_of_a_hibernated_process_test() ->
    Self = self(),
    Pid = spawn(fun() -> hibernated(binary:copy(<<1>>, 100000)) end),
    ok = ern_waits:waiting(Pid),
    Waiter = spawn(fun() -> receive go -> Self ! {freed, ern_waits:freed(Pid, 1000)} end end),
    Counter = spawn(fun() -> counter(Self) end),
    Session = trace:session_create(?MODULE, Counter, []),
    try
        1 = trace:function(Session, {erlang, process_info, 2}, [{[Pid, binary], [], []}],
                           [global]),
        1 = trace:process(Session, Waiter, true, [call]),
        Waiter ! go,
        receive {read, Counter} -> ok end,
        ok = settled(Waiter, Pid),
        _ = reads(Counter),
        ok = settled(Waiter, Pid),
        ?assertEqual(0, reads(Counter)),
        Pid ! drop,
        ?assertEqual({freed, ok}, receive {freed, _} = Answer -> Answer end)
    after
        trace:session_destroy(Session),
        exit(Counter, kill)
    end,
    Pid ! stop.

%% Holds Binary, hibernated, until told to drop it, and then hibernates
%% again without it.
hibernated(Binary) ->
    erlang:hibernate(erlang, apply,
                     [fun() ->
                          receive drop -> true = is_binary(Binary) end,
                          erlang:hibernate(erlang, apply, [fun() -> receive stop -> ok end end, []])
                      end, []]).

%% Once Waiter, which waits on Pid, waits with every trace message Pid made
%% before now taken, and every trace message Waiter made before then is
%% with its tracer.
settled(Waiter, Pid) ->
    ok = traces_arrived(Pid),
    ok = ern_waits:until(Waiter, fun(Status) ->
                                     Status =:= waiting
                                         andalso erlang:process_info(Waiter, message_queue_len)
                                                     =:= {message_queue_len, 0}
                                 end),
    traces_arrived(Waiter).

traces_arrived(Pid) ->
    Delivered = erlang:trace_delivered(Pid),
    receive {trace_delivered, Pid, Delivered} -> ok end.

%% How many messages Tag the mailbox held, each taken out.
counted(Tag) ->
    receive Tag -> 1 + counted(Tag) after 0 -> 0 end.

%% How many reads Counter was traced since it was last asked.
reads(Counter) ->
    Counter ! {reads, self()},
    receive {reads, Counter, Count} -> Count end.

%% Tells Owner of the first trace message it is sent, and then counts them
%% until Owner asks how many came.
counter(Owner) ->
    receive {trace, _, _, _} -> Owner ! {read, self()}, counter(Owner, 1) end.

counter(Owner, Count) ->
    receive
        {trace, _, _, _} -> counter(Owner, Count + 1);
        {reads, Owner} -> Owner ! {reads, self(), Count}, counter(Owner, 0)
    end.

%% The log's *The Tests Wait on What They Mean*: returned/3 answers `ended`
%% for a process that ends before the call it waits for returns, and for
%% one that had ended before, whose Action it does not run. A regression
%% test, written with the fix: the wait watched for no end, and waited for
%% ever where the process ended first, its trace pattern left on
returned_ended_test() ->
    Pid = spawn(fun() -> receive go -> exit(gone) end end),
    Traced = {lists, reverse, [[]]},
    ?assertEqual(ended, ern_waits:returned(Pid, Traced, fun() -> Pid ! go end)),
    ?assertEqual(ended, ern_waits:returned(Pid, Traced, fun() -> error(ran) end)),
    ?assertEqual({traced, false}, erlang:trace_info({lists, reverse, 1}, traced)).
