%% The waits the tests share, each on what it means rather than on a time
%% (the log's *The Tests Wait on What They Mean*): a process in a state
%% (until/2), waiting in a receive, running, waiting in a call, watching
%% another or no longer (waiting/1, running/1, calling/1, watching/2,
%% unwatched/2); holding no large binary (freed/2); with messages in its
%% mailbox (queued/2); having called or returned from a function
%% (called/3, returned/3); the reaper having looked (looked/1); the
%% deliveries to a process delivered (delivered/1); processes ended
%% (ended/1); a process of the operating system's ended, by its number
%% (number_ended/1, number_watched/1). All but the last three trace the
%% process (traced/3) and stop as they return.
%%
%% Beside them: a heap with room (with_room/1), whether a process holds a
%% large binary (references/2), the timers a process arms and cancels
%% (timers/3), a wait as an Ernest process waits (forever/0), a wait for a
%% message with a limit (wait/1), a process's trace messages taken out
%% (flushed/1), and the reaper read while the host holds it at rest
%% (reaper_held/2).
%%
%% A wait that reads a process's state asks again only as a run of the
%% process ends in which the process may have changed, which the host's
%% trace of what it takes in, its links and its runs tells (until/2). The
%% host answers a read of a process's dictionary, its monitors, its links
%% or its function in the process itself, so such a read runs it, and a
%% wait that asked again as each run ended would run it without end.
%%
%% A program's process waits here too, through a foreign function, for the
%% faults that stand in its mailbox (standing/1), for a peer's telling
%% (told/1), and for a program's end (number_ended/1).
-module(ern_waits).

-export([with_room/1, until/2, freed/2, references/2, waiting/1, running/1, calling/1,
         watching/2, unwatched/2, queued/2, called/3, returned/3, looked/1, delivered/1,
         ended/1, number_ended/1, number_watched/1, timers/3, forever/0, wait/1, flushed/1,
         reaper_held/2, told/1, standing/1]).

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

%% Until Test, asked of Pid's own state, holds, or Pid has ended. A Test
%% of one argument is given Pid's status as well, read by the wait: the
%% host answers a read of the status made in Pid itself, beside its
%% dictionary, say, with `running` while another process's signal waits
%% there, in a run that shows no event. Test is asked at first and again
%% as each run of Pid ends in which Pid may have changed (woken/4), so
%% that a run Test's own read made asks nothing again, and the wait ends
%% once the host no longer runs Pid for Test's reads (let_go/2). What
%% another process changes while Pid runs nothing is not asked again for.
%% The trace shows no end, so a monitor beside it does; a process that has
%% ended cannot be traced, nor its trace turned off.
-spec until(pid(), fun(() -> boolean()) | fun((atom()) -> boolean())) -> ok | ended.
until(Pid, Test) ->
    asked(Pid, [], Test).

%% until/2, the host tracing Pid by Flags besides, each of whose events is
%% of a change Test reads.
asked(Pid, Flags, Test) ->
    traced(Pid, [running, 'receive', procs | Flags],
           fun(MonitorRef) -> held(Pid, MonitorRef, Test) end).

%% A Test given a status that holds of a process that waits or is
%% suspended is asked again where an event shows that the process may have
%% run since the status was read, so that, of one that waits, the two are
%% of one moment; woken/4 says what is seen of one suspended.
held(Pid, MonitorRef, Test) ->
    Status = erlang:process_info(Pid, status),
    case Status =/= undefined andalso holds(Test, Status) of
        true ->
            case is_function(Test, 1) andalso is_resting(Status) andalso has_woken(Pid) of
                true -> held(Pid, MonitorRef, Test);
                false -> let_go(Pid, MonitorRef)
            end;
        false ->
            case woken(Pid, MonitorRef, Status, false) of
                ok -> held(Pid, MonitorRef, Test);
                ended -> ended
            end
    end.

holds(Test, _) when is_function(Test, 0) -> Test();
holds(Test, {status, Status}) -> Test(Status).

%% Whether Pid has taken in a message or a time out, linked or unlinked, or
%% what the wait traces besides, by what the trace shows once every trace
%% message Pid made before now is in the mailbox, each such message taken
%% out.
has_woken(Pid) ->
    ok = traces_arrived(Pid),
    events(Pid, false).

events(Pid, Woken) ->
    receive
        {trace, Pid, Event, _} when Event =/= in, Event =/= out -> events(Pid, true);
        {trace, Pid, _, _, _} -> events(Pid, true)
    after 0 ->
        Woken
    end.

%% Until a run of Pid has ended in which Pid may have changed since its
%% status was Status, or Pid has ended. What changes Pid comes with an
%% event the host traces before the run's `out`, Woken once one has: a
%% message or a receive's time out taken, all that starts a process that
%% waits in a receive, a link made or ended, or what the wait traces
%% besides. A process neither waiting nor suspended may change in any run.
%%
%% Of one waiting, a suspension changes only the status, read again as the
%% run ends, when the host reads it without running Pid, and any other run
%% answered a read, Test's own among them, and changed nothing. Of one
%% suspended, the trace shows a read, a resume with no code run and a
%% resume in which it ran and was suspended again alike: such a run is
%% seen only where an event came in it, or where the host no longer holds
%% Pid as the run ends.
woken(Pid, MonitorRef, Status, Woken) ->
    receive
        {trace, Pid, in, _} ->
            woken(Pid, MonitorRef, Status, Woken);
        {trace, Pid, out, _} ->
            case Woken orelse not is_resting(Status)
                     orelse erlang:process_info(Pid, status) =/= Status of
                true -> ok;
                false -> woken(Pid, MonitorRef, Status, false)
            end;
        {trace, Pid, _, _} ->
            woken(Pid, MonitorRef, Status, true);
        {trace, Pid, _, _, _} ->
            woken(Pid, MonitorRef, Status, true);
        {'DOWN', MonitorRef, process, Pid, _} ->
            ended
    end.

%% Whether a process of Status runs none of its code until something starts
%% it that the host traces or that changes its status: one that waits in a
%% receive, or one suspended.
is_resting(Status) ->
    Status =:= {status, waiting} orelse Status =:= {status, suspended}.

%% Report Appendix E.21: ok once the host no longer runs Pid for Test's
%% reads. The host answers a read of Pid's dictionary, its monitors and
%% most else in Pid itself, so such a read has the host run Pid, and a
%% trace turned off while that run lasts leaves Pid running a moment
%% longer, when `Process.status` read straight after says Running. Once
%% every trace message Pid made before now is in the mailbox, an `in` the
%% last of them is of that run, and its `out` is waited for first.
let_go(Pid, MonitorRef) ->
    ok = traces_arrived(Pid),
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

%% Until every trace message Pid made before now is in the mailbox, which
%% the host tells.
traces_arrived(Pid) ->
    Delivered = erlang:trace_delivered(Pid),
    receive {trace_delivered, Pid, Delivered} -> ok end.

%% What Wait answers, given the monitor's reference, while Pid is traced by
%% Flags and monitored, the trace turned off, its messages taken out and
%% the monitor gone as it returns; ended where Pid had ended before, which
%% can be neither traced nor have its trace turned off. The messages are
%% taken out once all have come, so that none is left for a trace of Pid's
%% the caller turns on next.
traced(Pid, Flags, Wait) ->
    MonitorRef = erlang:monitor(process, Pid),
    try erlang:trace(Pid, true, Flags) of
        _ ->
            try
                Wait(MonitorRef)
            after
                untraced(Pid, Flags),
                ok = traces_arrived(Pid),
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
%% ended. Its references are read as until/2 reads its test, a collection
%% of Pid, which the host traces, among what changes them. A hibernation's
%% compaction, which the host does not trace, comes in a run of Pid's own
%% code, after what started it.
-spec freed(pid(), non_neg_integer()) -> ok | ended.
freed(Pid, Size) ->
    asked(Pid, [garbage_collection], fun() -> references(Pid, Size) =:= false end).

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
    until(Pid, fun(Status) -> Status =:= waiting end).

%% Until Pid runs rather than waits, at work it was given, or has ended.
-spec running(pid()) -> ok | ended.
running(Pid) ->
    until(Pid, fun(Status) -> Status =/= waiting end).

%% Report §6.6, §8.6: until Pid waits for a call's answer, which the host
%% shows as the status `waiting` with the call under its CALL key, or has
%% ended.
-spec calling(pid()) -> ok | ended.
calling(Pid) ->
    until(Pid, fun(Status) ->
                   Status =:= waiting
                       andalso case erlang:process_info(Pid, {dictionary, '$ern_call'}) of
                                   {_, Call} -> Call =/= undefined;
                                   undefined -> false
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

%% Until the process of the operating system's of Number, a string, has
%% ended, a zombie its parent has yet to reap or gone, or the process a
%% watcher watches (number_watched/1): `ended`, or `running` where it has
%% not within the 10 seconds that bound a failure, when it is killed. The
%% watcher says which on its own pipe, and is closed then. A program calls
%% it as a foreign function with the number as a String, which it read
%% from the program it started (Appendix E.23).
-spec number_ended(string() | binary() | port()) -> ended | running.
number_ended(Number) when is_binary(Number) ->
    number_ended(binary_to_list(Number));
number_ended(Number) when is_list(Number) ->
    number_ended(number_watched(Number));
number_ended(Watcher) ->
    receive
        {Watcher, {data, {eol, <<"ended">>}}} -> closed(Watcher), ended;
        {Watcher, {data, {eol, <<"running">>}}} -> closed(Watcher), running;
        {Watcher, {exit_status, Status}} -> erlang:error({unwatched, Status})
    end.

%% The port of a watcher of the process of the operating system's of
%% Number, a string, once it watches: on Linux a pidfd of the process,
%% which the kernel turns readable once the process is a zombie or gone,
%% and which names that process alone, whatever process later takes its
%% number; on the BSDs and macOS a kqueue with the process's NOTE_EXIT, as
%% ern_exec.c watches a node.
%%
%% The watcher says `ended` once the process has ended, at once where the
%% number names none, or kills it and says `running` where it has not
%% ended within the 10 seconds that bound a failure. Each is a line on its
%% pipe, which reaches the caller while the host's forker of programs is
%% stopped, as an exit status, which the forker reports, would not.
%% Nothing else tells a process of the host's of another program's end.
%% The kqueue's watch is written and not yet run, since no machine here
%% runs macOS.
-spec number_watched(string()) -> port().
number_watched(Number) ->
    Script = <<"import os, select, signal, sys\n"
               "number = int(sys.argv[1])\n"
               "def pidfd():\n"
               "    try:\n"
               "        watcher = os.pidfd_open(number)\n"
               "    except ProcessLookupError:\n"
               "        return None, lambda: True\n"
               "    return (lambda: signal.pidfd_send_signal(watcher, signal.SIGKILL),\n"
               "            lambda: bool(select.select([watcher], [], [], 10)[0]))\n"
               "def kqueue():\n"
               "    queue = select.kqueue()\n"
               "    exit = select.kevent(number, filter=select.KQ_FILTER_PROC,\n"
               "                         flags=select.KQ_EV_ADD, fflags=select.KQ_NOTE_EXIT)\n"
               "    try:\n"
               "        queue.control([exit], 0)\n"
               "    except ProcessLookupError:\n"
               "        return None, lambda: True\n"
               "    return (lambda: os.kill(number, signal.SIGKILL),\n"
               "            lambda: bool(queue.control(None, 1, 10)))\n"
               "kill, ended = pidfd() if hasattr(os, 'pidfd_open') else kqueue()\n"
               "print('watching', flush=True)\n"
               "if ended():\n"
               "    print('ended', flush=True)\n"
               "else:\n"
               "    kill()\n"
               "    print('running', flush=True)\n">>,
    Watcher = open_port({spawn_executable, os:find_executable("python3")},
                        [{args, [<<"-c">>, Script, Number]}, {line, 16}, exit_status, binary]),
    receive
        {Watcher, {data, {eol, <<"watching">>}}} -> Watcher;
        {Watcher, {exit_status, Status}} -> erlang:error({unwatched, Status})
    end.

%% Watcher unlinked and closed, its exit status and its exit, where either
%% had come, taken out.
closed(Watcher) ->
    true = erlang:unlink(Watcher),
    try erlang:port_close(Watcher) catch error:badarg -> true end,
    receive {Watcher, {exit_status, _}} -> ok after 0 -> ok end,
    receive {'EXIT', Watcher, _} -> ok after 0 -> ok end.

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

%% Report §6.9, §8.6: what Read answers of Reaper, the runtime's reaper,
%% run while the host holds the reaper at rest in its loop's wait for a
%% message, by its suspension, so that Read's steps, a collection and a
%% reading, are of one moment: at rest, the reaper looks for a deadlock
%% ten times a second, and a look that ran between the two steps left its
%% words in the heap. The reaper is traced from its reading at rest to its
%% hold, and where it took a message or its time out in between, the hold
%% is let go and the reaper waited for at rest again; or ended where the
%% reaper has.
-spec reaper_held(pid(), fun((pid()) -> Result)) -> Result | ended.
reaper_held(Reaper, Read) ->
    traced(Reaper, [running, 'receive'],
           fun(MonitorRef) -> rested(Reaper, Read, MonitorRef) end).

rested(Reaper, Read, MonitorRef) ->
    Status = erlang:process_info(Reaper, status),
    case Status =:= {status, waiting} andalso is_at_rest(Reaper) of
        true ->
            true = erlang:suspend_process(Reaper),
            case has_woken(Reaper) of
                false ->
                    try Read(Reaper)
                    after erlang:resume_process(Reaper)
                    end;
                true ->
                    true = erlang:resume_process(Reaper),
                    rested(Reaper, Read, MonitorRef)
            end;
        false ->
            case woken(Reaper, MonitorRef, Status, false) of
                ok -> rested(Reaper, Read, MonitorRef);
                ended -> ended
            end
    end.

%% Whether the reaper is in its loop's wait for a message, the receive of
%% reaper_loop/2, with none in its mailbox: the host answers the reading
%% in the reaper, which takes no event.
is_at_rest(Reaper) ->
    erlang:process_info(Reaper, [current_function, message_queue_len])
        =:= [{current_function, {ern_rt, reaper_loop, 2}}, {message_queue_len, 0}].

%% Report Appendix E.27: until Check holds, which a program calls as a
%% foreign function with a check of what Peer.utilizations answers. Check
%% is asked at first and again each time the node's gateway has held a
%% peer's telling, which the host's trace of the gateway's call shows once
%% the row is written (ern_peer:hold_utilization/3). A telling is the
%% runtime's frame and no program's, so no message of the program's shows
%% it. A process of the run that waits here waits in a module of the
%% host's, which the look reads as foreign code.
-spec told(fun(() -> boolean())) -> 'Unit'.
told(Check) ->
    Gateway = erlang:whereis(ern_gateway),
    MFA = {ern_peer, hold_utilization, 3},
    1 = erlang:trace_pattern(MFA, [{'_', [], [{return_trace}]}], [local]),
    try
        ok = traced(Gateway, [call], fun(MonitorRef) -> heard(Gateway, Check, MonitorRef) end)
    after
        erlang:trace_pattern(MFA, false, [local])
    end,
    'Unit'.

heard(Gateway, Check, MonitorRef) ->
    case Check() of
        true ->
            ok;
        false ->
            receive
                {trace, Gateway, return_from, {ern_peer, hold_utilization, 3}, _} ->
                    heard(Gateway, Check, MonitorRef);
                {'DOWN', MonitorRef, process, Gateway, _} ->
                    ended
            end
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
