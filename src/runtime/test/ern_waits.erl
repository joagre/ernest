%% The waits the tests share, each on what it means rather than on a time
%% (the log's *The Tests Wait on What They Mean*): a process in a state
%% (until/2), waiting in a receive, running, waiting in a call, watching
%% another or no longer (waiting/1, running/1, calling/1, watching/2,
%% unwatched/2); holding no large binary (freed/2); with messages in its
%% mailbox (queued/2); having called or returned from a function
%% (called/3, returned/3); the reaper having looked (looked/1); the
%% deliveries to a process delivered (delivered/1); processes ended
%% (ended/1). All but the last two trace the process (traced/3) and stop
%% as they return. Beside them: a heap with room (with_room/1), whether a
%% process holds a large binary (references/2), the timers a process arms
%% and cancels (timers/3), a wait as an Ernest process waits (forever/0),
%% a wait for a message with a limit (wait/1), and a process's trace
%% messages taken out (flushed/1).
%%
%% A program's process waits here too, through a foreign function, for the
%% faults that stand in its mailbox (standing/1).
-module(ern_waits).

-export([with_room/1, until/2, freed/2, references/2, waiting/1, running/1, calling/1,
         watching/2, unwatched/2, queued/2, called/3, returned/3, looked/1, delivered/1,
         ended/1, timers/3, forever/0, wait/1, flushed/1, standing/1]).

%% What Work answers, every process it starts given a heap with room. The
%% host collects a process when its heap fills, which a new process's small
%% heap does at once, and a test of what a process holds while it waits would
%% pass by that collection, where a process that has lived a while has room
%% and holds on (report §10). The room is less than a megabyte's words.
-spec with_room(fun(() -> Result)) -> Result.
with_room(Work) ->
    Before = erlang:system_flag(min_heap_size, 20000),
    try
        Work()
    after
        erlang:system_flag(min_heap_size, Before)
    end.

%% Until Test, asked of Pid's state, holds, or Pid has ended: Test is asked
%% at first and again each time the host schedules Pid out, which is when
%% what Pid itself does has changed, and the wait ends once the host no
%% longer runs Pid for Test's reads (let_go/2). The trace shows no end, so a
%% monitor beside it does; a process that has ended cannot be traced, nor
%% its trace turned off.
-spec until(pid(), fun(() -> boolean())) -> ok | ended.
until(Pid, Test) ->
    traced(Pid, [running], fun(MonitorRef) -> held(Pid, MonitorRef, Test) end).

held(Pid, MonitorRef, Test) ->
    case erlang:is_process_alive(Pid) andalso Test() of
        true ->
            let_go(Pid, MonitorRef);
        false ->
            case scheduled_out(Pid, MonitorRef) of
                ok -> held(Pid, MonitorRef, Test);
                ended -> ended
            end
    end.

%% Until the host schedules Pid out, or Pid has ended. Pid's `in` and `out`
%% are taken in the order they came, so that an `in` left in the mailbox is
%% always of a run whose `out` has not come.
scheduled_out(Pid, MonitorRef) ->
    receive
        {trace, Pid, in, _} -> scheduled_out(Pid, MonitorRef);
        {trace, Pid, out, _} -> ok;
        {'DOWN', MonitorRef, process, Pid, _} -> ended
    end.

%% Report Appendix E.21: ok once the host no longer runs Pid for Test's
%% reads. The host answers a read of Pid's dictionary, its monitors and
%% most else in Pid itself, so such a read has the host run Pid, and a
%% trace turned off while that run lasts leaves Pid running a moment
%% longer, when `Process.status` read straight after says Running. Once
%% every trace message Pid made before now is in the mailbox, which the
%% host tells, an `in` the last of them is of that run, and its `out` is
%% waited for first.
let_go(Pid, MonitorRef) ->
    Delivered = erlang:trace_delivered(Pid),
    receive {trace_delivered, Pid, Delivered} -> ok end,
    case last_trace(Pid, none) of
        in ->
            receive
                {trace, Pid, out, _} -> ok;
                {'DOWN', MonitorRef, process, Pid, _} -> ok
            end;
        _ ->
            ok
    end.

%% The last of Pid's `in` and `out` in the mailbox, each taken out, or Last
%% where there is none.
last_trace(Pid, Last) ->
    receive
        {trace, Pid, Event, _} when Event =:= in; Event =:= out -> last_trace(Pid, Event)
    after 0 ->
        Last
    end.

%% What Wait answers, given the monitor's reference, while Pid is traced by
%% Flags and monitored, the trace turned off, its messages taken out and
%% the monitor gone as it returns; ended where Pid had ended before, which
%% can be neither traced nor have its trace turned off.
traced(Pid, Flags, Wait) ->
    MonitorRef = erlang:monitor(process, Pid),
    try erlang:trace(Pid, true, Flags) of
        _ ->
            try
                Wait(MonitorRef)
            after
                untraced(Pid, Flags),
                flushed(Pid)
            end
    catch
        error:badarg -> ended
    after
        erlang:demonitor(MonitorRef, [flush])
    end.

untraced(Pid, Flags) ->
    try erlang:trace(Pid, false, Flags)
    catch error:badarg -> 0
    end.

%% Report §10: until Pid references no binary of Size bytes or more, or has
%% ended. Its references are read at first and again after each collection of
%% Pid and each hibernation, which the host traces, so that no read waits in a
%% loop.
-spec freed(pid(), non_neg_integer()) -> ok | ended.
freed(Pid, Size) ->
    traced(Pid, [garbage_collection, running],
           fun(MonitorRef) -> unreferenced(Pid, Size, MonitorRef) end).

unreferenced(Pid, Size, MonitorRef) ->
    case references(Pid, Size) of
        ended ->
            ended;
        false ->
            ok;
        true ->
            receive
                {trace, Pid, Collection, _} when Collection =:= gc_minor_end;
                                                 Collection =:= gc_major_end ->
                    unreferenced(Pid, Size, MonitorRef);
                {trace, Pid, out, {_, Hibernation, _}} when Hibernation =:= hibernate;
                                                            Hibernation =:= loop_hibernate ->
                    unreferenced(Pid, Size, MonitorRef);
                {'DOWN', MonitorRef, process, Pid, _} -> ended
            end
    end.

%% Whether Pid references a binary of Size bytes or more.
-spec references(pid(), non_neg_integer()) -> boolean() | ended.
references(Pid, Size) ->
    case erlang:process_info(Pid, binary) of
        undefined -> ended;
        {binary, Binaries} -> lists:any(fun({_, Bytes, _}) -> Bytes >= Size end, Binaries)
    end.

%% Until Pid waits in a receive, which the host shows as the status
%% `waiting`, or has ended.
-spec waiting(pid()) -> ok | ended.
waiting(Pid) ->
    until(Pid, fun() -> erlang:process_info(Pid, status) =:= {status, waiting} end).

%% Until Pid runs rather than waits, at work it was given, or has ended.
-spec running(pid()) -> ok | ended.
running(Pid) ->
    until(Pid, fun() -> erlang:process_info(Pid, status) =/= {status, waiting} end).

%% Report §6.6, §8.6: until Pid waits for a call's answer, which the host
%% shows as the status `waiting` with the call under its CALL key, or has
%% ended.
-spec calling(pid()) -> ok | ended.
calling(Pid) ->
    until(Pid, fun() ->
                   case erlang:process_info(Pid, [status, {dictionary, '$ern_call'}]) of
                       [{status, waiting}, {_, Call}] when Call =/= undefined -> true;
                       _ -> false
                   end
               end).

%% Report §6.9: until Pid monitors Watched, or has ended.
-spec watching(pid(), pid()) -> ok | ended.
watching(Pid, Watched) ->
    until(Pid, fun() -> is_watching(Pid, Watched) end).

%% Until Pid no longer monitors Watched, or has ended. Where Watched has
%% ended, the host has then put its `DOWN` in Pid's mailbox, ahead of every
%% message sent to Pid after.
-spec unwatched(pid(), pid()) -> ok | ended.
unwatched(Pid, Watched) ->
    until(Pid, fun() -> not is_watching(Pid, Watched) end).

is_watching(Pid, Watched) ->
    case erlang:process_info(Pid, monitors) of
        {monitors, Monitors} -> lists:member({process, Watched}, Monitors);
        undefined -> false
    end.

%% Until Pid's mailbox holds Count messages or more, or Pid has ended. The
%% count is read at first and again each time the host traces a message
%% put in the mailbox. The host traces it only as the process next runs,
%% so of a process the host has suspended the first read alone tells: a
%% message that comes after it is not seen until the process runs again.
-spec queued(pid(), pos_integer()) -> ok | ended.
queued(Pid, Count) ->
    traced(Pid, ['receive'], fun(MonitorRef) -> holding(Pid, Count, MonitorRef) end).

holding(Pid, Count, MonitorRef) ->
    case erlang:process_info(Pid, message_queue_len) of
        undefined ->
            ended;
        {message_queue_len, Queued} when Queued >= Count ->
            ok;
        {message_queue_len, _} ->
            receive
                {trace, Pid, 'receive', _} -> holding(Pid, Count, MonitorRef);
                {'DOWN', MonitorRef, process, Pid, _} -> ended
            end
    end.

%% Until Pid has called Module:Function/Arity Count times from now, which
%% the host shows by tracing its calls, local ones among them, or has ended.
-spec called(pid(), mfa(), pos_integer()) -> ok | ended.
called(Pid, {Module, Function, _} = MFA, Count) ->
    1 = erlang:trace_pattern(MFA, true, [local]),
    try
        traced(Pid, [call], fun(MonitorRef) -> calls(Pid, Module, Function, Count, MonitorRef) end)
    after
        erlang:trace_pattern(MFA, false, [local])
    end.

calls(_, _, _, 0, _) -> ok;
calls(Pid, Module, Function, Count, MonitorRef) ->
    receive
        {trace, Pid, call, {Module, Function, _}} ->
            calls(Pid, Module, Function, Count - 1, MonitorRef);
        {'DOWN', MonitorRef, process, Pid, _} ->
            ended
    end.

%% Until Pid has returned from Module:Function called with Arguments, a
%% call made after Action, which runs once the call is traced, or Pid has
%% ended, Action then not run where it had ended before.
-spec returned(pid(), {module(), atom(), list()}, fun(() -> term())) -> ok | ended.
returned(Pid, {Module, Function, Arguments}, Action) ->
    MFA = {Module, Function, length(Arguments)},
    1 = erlang:trace_pattern(MFA, [{Arguments, [], [{return_trace}]}], [local]),
    try
        traced(Pid, [call], fun(MonitorRef) ->
                                _ = Action(),
                                receive
                                    {trace, Pid, return_from, MFA, _} -> ok;
                                    {'DOWN', MonitorRef, process, Pid, _} -> ended
                                end
                            end)
    after
        erlang:trace_pattern(MFA, false, [local])
    end.

%% Report §8.6: until the runtime's reaper has looked for a deadlock Count
%% times, or has ended with its run. A process of the run that waits here
%% waits in a module of the host's, a test's, which the look reads as
%% foreign code in progress, so it never seems deadlocked.
-spec looked(pos_integer()) -> ok | ended.
looked(Count) ->
    called(ern_rt:launch_reaper(), {ern_rt, look, 0}, Count).

%% Report §6.9: until every delivery the runtime started to Recipient, of a
%% monitor's Down, an alarm or a subscriber's telling, has delivered, each
%% whose row stands waited for until it ends. A delivery sends, then takes
%% its row, and then ends, so what it delivered is in Recipient's mailbox
%% then; one that has taken its row may not yet have ended.
-spec delivered(pid()) -> ok.
delivered(Recipient) ->
    ended([Pid || {{Target, _, _, Pid}} <- ets:tab2list(ern_deliveries), Target =:= Recipient]).

%% Until each of Pids has ended.
-spec ended([pid()]) -> ok.
ended(Pids) ->
    lists:foreach(fun(Pid) ->
                      MonitorRef = erlang:monitor(process, Pid),
                      receive {'DOWN', MonitorRef, process, Pid, _} -> ok end
                  end, Pids).

%% Report Appendix E.18, E.23: what Work answers, with the timers Pid arms
%% while Work runs and those of them it has canceled once Done answers,
%% each the host's reference, so that a timer left armed shows without a
%% wait for its time. Pid's calls of the host's start_timer/3, send_after/3
%% and cancel_timer/2 are traced to a collector of their own, so that a
%% wait of Done's that traces Pid and takes its trace messages out takes
%% none of these.
-spec timers(pid(), fun(() -> Result), fun(() -> ok)) ->
          {Result, [reference()], [reference()]}.
timers(Pid, Work, Done) ->
    Collector = erlang:spawn(fun() -> timers_traced(Pid, [], []) end),
    Of = fun(Body) -> [{'_', [{'=:=', {self}, Pid}], Body}] end,
    Cancel = {erlang, cancel_timer, 2},
    Arms = [{erlang, start_timer, 3}, {erlang, send_after, 3}],
    1 = erlang:trace_pattern(Cancel, Of([]), [{meta, Collector}]),
    [1 = erlang:trace_pattern(Arm, Of([{return_trace}]), [{meta, Collector}]) || Arm <- Arms],
    try
        Result = Work(),
        ok = Done(),
        untraced_timers([Cancel | Arms]),
        %% each trace message Pid gave before is with the collector then
        Delivered = erlang:trace_delivered(Pid),
        receive {trace_delivered, Pid, Delivered} -> ok end,
        Collector ! {timers, erlang:self()},
        receive {timers, Collector, Armed, Canceled} -> {Result, Armed, Canceled} end
    after
        untraced_timers([Cancel | Arms]),
        exit(Collector, kill)
    end.

untraced_timers(MFAs) ->
    [erlang:trace_pattern(MFA, false, [meta]) || MFA <- MFAs].

timers_traced(Pid, Armed, Canceled) ->
    receive
        {trace_ts, Pid, return_from, {erlang, _, 3}, Timer, _} ->
            timers_traced(Pid, [Timer | Armed], Canceled);
        {trace_ts, Pid, call, {erlang, cancel_timer, [Timer, _]}, _} ->
            timers_traced(Pid, Armed, [Timer | Canceled]);
        {trace_ts, Pid, call, _, _} ->
            timers_traced(Pid, Armed, Canceled);
        {timers, From} ->
            From ! {timers, erlang:self(), lists:reverse(Armed), lists:reverse(Canceled)}
    end.

%% Report §8.6, §6.6: waits for ever as an Ernest process waits with
%% nothing in flight, in a callForever nothing answers, its own, which the
%% look reads as a wait of Ernest's. A test's own receive is a wait in a
%% module of the host's, foreign code's to the look, and never a deadlock.
-spec forever() -> no_return().
forever() ->
    ern_rt:call_forever(ern_rt:self(), fun(Reply) -> {forever, Reply} end).

%% The value of the next `{Tag, Value}` the calling process is sent, or
%% `timeout` where none has come in five seconds, a limit that only a
%% failing test meets.
-spec wait(term()) -> term().
wait(Tag) ->
    receive {Tag, Value} -> Value after 5000 -> timeout end.

%% The trace messages of Pid still in the mailbox, taken out.
-spec flushed(pid()) -> ok.
flushed(Pid) ->
    receive
        {trace, Pid, _, _} -> flushed(Pid);
        {trace, Pid, _, _, _} -> flushed(Pid)
    after 0 -> ok
    end.

%% Report §6.3: until Count faults stand in the calling process's mailbox,
%% which a program calls as a foreign function, so that it waits for a fault
%% made on a message's way, a wrap's or a bad message's, without meeting it.
%% Each is taken as it comes and put back, in the order they came, behind
%% any other message. A process of the run that waits here waits in a
%% module of the host's, which the look reads as foreign code.
-spec standing(pos_integer()) -> 'Unit'.
standing(Count) ->
    Standing = [receive {'$ern_fault', _} = Fault -> Fault end || _ <- lists:seq(1, Count)],
    lists:foreach(fun(Fault) -> erlang:self() ! Fault end, Standing),
    'Unit'.
