%% Report §8.2, Appendix E.15: the process behind Clock's reference, which
%% holds the alarms. Its messages are clock.ern's: AlarmAfter(ms, address,
%% reply), AlarmAt(time, address, reply) and Cancel(alarm, reply); `now`
%% reads the host's clock without them, and a test's `time` moves the
%% alarms alone. Alarms are delivered through the clock itself, so each is
%% counted as a source while it is pending (report §8.6).
-module(ern_clock).

-export([loop/1]).

-include_lib("runtime/include/ern_rt.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [clock_loop/1]}).

%% The clock holds each pending alarm by the reference it answered for it, the
%% alarm, with its timer, its moment, where it goes and the process behind
%% that; each timer's alarm, since a timer is set again before its moment
%% and the alarm keeps its reference; each process's alarms, so that a
%% restart of that process cancels its own and reads no other's (report
%% §6.9); and its monitor of each process it holds an alarm of, one for
%% each, so that the end of that process forgets its alarms too
%% (alarms_canceled/2).
%%
%% An alarm after milliseconds is held by its deadline on the monotonic
%% clock, `{monotonic, Deadline}`, which a clock that is set does not move;
%% one at a time by the time, `{time, Time}`, which the host's clock is read
%% against. The host's timers count monotonic time, so the clock asks the
%% host to be told of each change of its time offset, and sets every alarm
%% at a time again then. `read_time` reads the host's clock, or a test's.
-record(clock, {alarms = #{}, timers = #{}, by_recipient = #{}, monitor_refs = #{}, read_time}).

%% Report §6.5, E.15: the clock holds each alarm's delivery, a process of
%% its own linked to it (fired/2), and traps their exits, as the reaper
%% does its own (ern_rt:reaper/1).
-spec loop(fun(() -> integer())) -> no_return().
loop(ReadTime) ->
    erlang:process_flag(trap_exit, true),
    %% Report §10: its mailbox kept off its heap, so that no collection of the
    %% heap copies a burst of the alarms' messages that wait in it (the log's
    %% *The Rows That Grew*).
    erlang:process_flag(message_queue_data, off_heap),
    _ = erlang:monitor(time_offset, clock_service),
    clock_loop(#clock{read_time = ReadTime}).

clock_loop(Clock) ->
    receive
        {'AlarmAfter', Ms, Address, Reply} ->
            clock_loop(alarm({monotonic, ern_rt:deadline(Ms)}, Address, Reply, Clock));
        {'AlarmAt', At, Address, Reply} ->
            clock_loop(alarm({time, At}, Address, Reply, Clock));
        {'Cancel', Alarm, Reply} ->
            clock_loop(canceled(Alarm, Reply, Clock));
        {timeout, Timer, deadline} ->
            clock_loop(fired(Timer, Clock));
        {'CHANGE', _, time_offset, clock_service, _} ->
            clock_loop(set_again(Clock));
        {new_run, Pid, Ref} ->
            Clock1 = alarms_canceled(Pid, Clock),
            Pid ! {Ref, fresh},
            clock_loop(Clock1);
        {'DOWN', _MonitorRef, process, Pid, _} ->
            clock_loop(alarms_canceled(Pid, Clock));
        {'EXIT', Pid, ExitReason} ->
            _ = ern_rt:undelivered(Pid, ExitReason),
            clock_loop(Clock)
    end.

%% An alarm, answered once it is counted, so that the caller goes on
%% waiting only on what is counted (report §8.6), with the reference that
%% names it to a cancel (Appendix E.15).
alarm(Moment, Address, Reply, Clock) ->
    ern_rt:source_begin(),
    Alarm = erlang:make_ref(),
    Armed = armed(Alarm, Moment, Address, Clock),
    ern_rt:answer(Reply, Alarm),
    Armed.

%% Appendix E.15: a cancel, asked by any process of the node: an alarm the
%% clock still holds, which has neither fired nor ended, is forgotten with
%% its timer and its source, and the cancel answered true; any other is
%% left as it is and the cancel answered false, a timer stopped too late
%% firing as one forgotten does (fired/2).
canceled(Alarm, Reply, #clock{alarms = Alarms} = Clock) ->
    case Alarms of
        #{Alarm := {Timer, _, _, Recipient}} ->
            erlang:cancel_timer(Timer),
            ern_rt:source_end(),
            Canceled = without_alarm(Alarm, Recipient, Clock),
            ern_rt:answer(Reply, true),
            Canceled;
        #{} ->
            ern_rt:answer(Reply, false),
            Clock
    end.

%% A timer that fired: its alarm delivered once its moment has come, and
%% set again before; one a restart or a cancel ended as it fired, or a
%% change of the clock set again, is gone.
%% Report §6.5, E.15: the alarm's address may be an address seen through a
%% function, and it is sent the time it fired, from a process of its own,
%% so that a function that does not finish holds up no other alarm; the
%% alarm is a source until it is delivered.
fired(Timer, #clock{alarms = Alarms, timers = Timers, read_time = ReadTime} = Clock) ->
    case Timers of
        #{Timer := Alarm} ->
            #{Alarm := {Timer, Moment, Address, Recipient}} = Alarms,
            case wait(Moment, ReadTime) of
                0 ->
                    Now = ReadTime(),
                    ern_rt:counted_link(Address, fun() -> ern_rt:deliver(Address, Now) end),
                    ern_rt:source_end(),
                    without_alarm(Alarm, Recipient, Clock);
                _ ->
                    timed_alarm(Alarm, Moment, Address, Recipient,
                                Clock#clock{timers = maps:remove(Timer, Timers)})
            end;
        #{} ->
            Clock
    end.

%% Appendix E.15: the host's clock was set. An alarm at a time is set again
%% against the clock as it now reads: one whose time has come fires at
%% once, and one whose time is further off waits the longer.
set_again(#clock{alarms = Alarms} = Clock) ->
    maps:fold(fun(Alarm, {Timer, {time, _} = Moment, Address, Recipient},
                  #clock{timers = Timers} = Acc) ->
                      erlang:cancel_timer(Timer),
                      timed_alarm(Alarm, Moment, Address, Recipient,
                                  Acc#clock{timers = maps:remove(Timer, Timers)});
                 (_Alarm, {_, {monotonic, _}, _, _}, Acc) ->
                      Acc
              end, Clock, Alarms).

%% Report §6.9: a restart cancels the process's alarms, and those on their
%% way to it. Report §8.6, Appendix E.15: so does its end, which the
%% clock's monitor of it tells, since an alarm that fires after its process
%% has ended delivers nothing, so that none is a source the deadlock count
%% waits on.
alarms_canceled(Pid, #clock{alarms = Alarms, timers = Timers, by_recipient = ByRecipient,
                            monitor_refs = MonitorRefs} = Clock) ->
    {Own, ByRecipient1} = case maps:take(Pid, ByRecipient) of
                              {OwnSet, Others} -> {maps:keys(OwnSet), Others};
                              error -> {[], ByRecipient}
                          end,
    OwnTimers = [Timer || Alarm <- Own, #{Alarm := {Timer, _, _, _}} <- [Alarms]],
    lists:foreach(fun(Timer) -> erlang:cancel_timer(Timer), ern_rt:source_end() end, OwnTimers),
    ern_rt:abandoned(Pid),
    Clock#clock{alarms = maps:without(Own, Alarms), timers = maps:without(OwnTimers, Timers),
                by_recipient = ByRecipient1, monitor_refs = without_monitor(Pid, MonitorRefs)}.

%% A new alarm held, the process it goes to monitored from its first.
armed(Alarm, Moment, Address, #clock{by_recipient = ByRecipient,
                                     monitor_refs = MonitorRefs} = Clock) ->
    Recipient = ern_rt:process_of(Address),
    MonitorRefs1 = case MonitorRefs of
                       #{Recipient := _} -> MonitorRefs;
                       #{} -> MonitorRefs#{Recipient => erlang:monitor(process, Recipient)}
                   end,
    timed_alarm(Alarm, Moment, Address, Recipient,
                Clock#clock{by_recipient = ern_rt:added(Recipient, Alarm, ByRecipient),
                            monitor_refs = MonitorRefs1}).

%% Appendix E.0 rule 8: a time has no upper bound, and the host's timers
%% have one, so an alarm's timer is set for the next wait towards its
%% moment, and set again until the moment has come.
timed_alarm(Alarm, Moment, Address, Recipient,
            #clock{alarms = Alarms, timers = Timers, read_time = ReadTime} = Clock) ->
    Timer = erlang:start_timer(wait(Moment, ReadTime), erlang:self(), deadline),
    Clock#clock{alarms = Alarms#{Alarm => {Timer, Moment, Address, Recipient}},
                timers = Timers#{Timer => Alarm}}.

%% An alarm forgotten with its timer, and the monitor of its process with
%% its last.
without_alarm(Alarm, Recipient, #clock{alarms = Alarms, timers = Timers,
                                       by_recipient = ByRecipient,
                                       monitor_refs = MonitorRefs} = Clock) ->
    {{Timer, _, _, _}, Alarms1} = maps:take(Alarm, Alarms),
    ByRecipient1 = ern_rt:forgotten(Recipient, Alarm, ByRecipient),
    MonitorRefs1 = case ByRecipient1 of
                       #{Recipient := _} -> MonitorRefs;
                       #{} -> without_monitor(Recipient, MonitorRefs)
                   end,
    Clock#clock{alarms = Alarms1, timers = maps:remove(Timer, Timers),
                by_recipient = ByRecipient1, monitor_refs = MonitorRefs1}.

%% The clock's monitor of Pid gone, and a DOWN it sent with it.
without_monitor(Pid, MonitorRefs) ->
    case maps:take(Pid, MonitorRefs) of
        {MonitorRef, MonitorRefs1} ->
            erlang:demonitor(MonitorRef, [flush]),
            MonitorRefs1;
        error ->
            MonitorRefs
    end.

%% The next wait towards an alarm's moment, at most ?SLICE; 0 once it has
%% come.
wait({monotonic, Deadline}, _Time) -> ern_rt:remaining(Deadline);
wait({time, At}, ReadTime) -> min(?SLICE, max(0, At - ReadTime())).
