%% The Ernest runtime, report sections 6, 7, 8, and 10, for one node. What
%% generated code calls, and the runner.
%%
%% Values follow the ABI of report §12.2: Unit is 'Unit', a nullary constructor
%% is its quoted name, Some(v) is {'Some', V}, Down(process, reason, site) is
%% {'Down', Pid, Reason, Site} in declared field order.
%%
%% An Address is a pid, or {adapted, Function, Target, Maker, Launch} for an
%% address seen through a function (report §6.5), Maker the process that
%% made it and Launch the reference of the launch that made it, which
%% send/2 applies (kept/1, §12.6), or {foreign, Pid, Process, Descriptor,
%% Bound} for an address foreign code gave (report §8.4), whose messages
%% cross into foreign code, Process the process behind it (held/4).
%%
%% A Reply(a) is {Alias, Pid}: the alias of the call's monitor of its
%% callee, as gen_server's call makes one, which deactivates when the call
%% is over and so drops a late answer (report §6.6), and the caller's
%% process, which Process.fromReply answers (reply_process/1). The answer
%% goes to the alias: Ernest answers {Alias, answered, Value}, or, on the
%% node that keeps a remote call's note, {Alias, unnoted, Value}, which says
%% the note is gone (§12.6); foreign code {Alias, Value}, so that a call
%% checks the second only, as §8.4 says; a Reply foreign code gave back is
%% {foreign_reply, Reply, Descriptor, Bound}, answered in the second form
%% with the answer exposed. Beside an answer, a call's wait takes {Alias,
%% restarted, How} from a callee that restarts, {Alias, fault, Cause} from a
%% system process that refuses, and {Alias, restart, Outermost, Number}, a
%% restart a supervisor asks of the caller (ask_restart/1).
%%
%% Every process body runs under run/1, which turns an exception into an
%% exit reason that Down reports as a Fault, and meets a fault that stands
%% in the mailbox as the body returns. All spawns go through the
%% reaper process, which spawn_monitors each process; a monitor placed
%% after the death reports Unknown (report §6.9), and every monitor is the
%% reaper's. The reaper also detects deadlock (report §8.6, look/0).
%%
%% The tables tables/0 lists hold a launch's state, each described
%% where it is defined: `ern_processes` has a row per process the runtime
%% started or adopted, #process_row{} (ern_rt.hrl), and `ern_launch` holds
%% the launch itself, #launch{}.
%%
%% The shape is docs/design/runtime.md's, and an adapted address's
%% docs/design/nodes.md's.
-module(ern_rt).

-export([send/2, faulted/3, fault_ended/1, kept/1, acting_for/1, launch_reaper/0, process_of/1,
         held/4, is_never_given/1, is_started/1, is_address/1, spawn/2, caller_site/0,
         spawn_monitored/3, spawn_root/2, spawn_monitored_root/3, self/0,
         current/0, adapted/2, call/3, call/4, call_timed/3, call_forever/2, call_forever/3,
         call_limited/2, call_unlimited/2, take_limited/2, take_unlimited/2, call_until_ended/2,
         close_until_ended/1, finished_by/2,
         compute/4, answer/2, refuse/2,
         reply_process/1, is_reply/1,
         monitor/2, monitor_restarts/2, demonitor/1, kill/1, killed/2,
         peer_restarted/1, waiting/1, left_waiting/1, wait_for_deliveries/0, started_by/1,
         kill_started/1, processes/0, own/1, own_input/1,
         screen/2, drop_screens/1, root_of/1, capture_writes/0, captured/1, log_stamp/0,
         tracing_begun/2, next_answer/1, tracing_ended/1, end_settled/2, status/1,
         writes_through/1, faults/1, termination/1, optional/1,
         expected/2, is_ernest/1, checker_for/3, source_begin/0, source_begin/1, source_end/0,
         source_dropped/1, end_source/2,
         opened/3, opened_file/2, opened_listener/3, opened_now/1, given_owner/1,
         forget_opened/1, spent/1, timed/0, untimed/0,
         at_receive/0, peer_wait/1,
         peer_waited/0,
         deadline/1, deadline/2, remaining/1, sleep/1,
         now/0, monotonic/0, monotonic_micros/0, entered_foreign/0, left_foreign/0,
         undefined_function/3, undefined_lambda/3, met_at_return/0, met/3, host_cause/2,
         host_term/1, host_term/2,
         fault/1, fault/2, trace/1, failure_trace/2, system_process/1, hold_terminal/1,
         shell_holds/0,
         is_kept_from_terminal/1, own_terminal/1, disown_terminal/0,
         input_not_utf8/0, input_unreadable/1, terminal_gone/0, by_input/1, read_input/1,
         input_opened/1, input_taken/1,
         run_main/3, say/2,
         say_later/2, later_sayer/0, wait_for_later/0, tables/0, arguments/0,
         exit_program/1, refused/1, deadlock_victim/1, entry_process/0, signal/1, ended_at_once/0,
         stream_gone/1, initializing/1,
         evaluate/3, evaluate_load/2, made_table/1, ends_with_caller/1, owned/1, owned_tables/1,
         withdraw_load/2,
         binding/1, binding_value/2, is_initialized/1,
         restarting/2, restart_now/0, ask_before/0, ask_restart/1,
         start_cause/0, is_restarting/0, on_this_node/1, spawn_order/1, run_kept/2, gateways/0,
         stdlib_modules/0, init_modules/1, initialized/1, uninitialized/1, offer/2, offered/2,
         set_utilization/1, program_utilization/0, asked_of_run/1, note_call/3, drop_note/1,
         note_compute/2, computed/2, is_program_live/0, drop_notes/1, ordered/1, stop/1,
         let_go/1]).

-export_type([address/0, outcome/0, optional/1]).

-include_lib("runtime/include/ern_rt.hrl").

-compile({no_auto_import, [spawn/2, self/0, monitor/2, demonitor/1, now/0]}).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({foreign_wait, [computed_answer/2, exit_program/1, refused/1, captures_ended/1,
                          tracers_ended/1,
                          opened_ended/1, new_run_told/1, end_with_program/0,
                          waited_deliveries/1,
                          waited_reports/0, tell_restart_monitors/0,
                          say/2, waited_settler/2]}).
-receives({ernest_wait, [waited_answer/3, forever_answer/2, until_ended/2, finisher_ended/1,
                         waited_end/4, evaluated_lives/1, slept/1, sleep_until/2,
                         tracer_answer/1, waited_down/3, reaper_deliveries/1]}).
-receives({answered_at_once, [spawn_with_monitors/4, faults/1, ask_monitor/2, demonitor/1,
                              spawned/7, kill_all/1, opened/3, asked_of_run/1, unwatched/2,
                              evaluator_ended/2, captured/1, checker_for/3, ask_before/0]}).
-receives({own_process, [said_later/0, wait_for_later/0, kept_loop/2, reaper_loop/2, settler/4,
                         killer_loop/0, wait_for_ends/1, ended_program/0, counted_link/3,
                         delivery_ended/1, fault_courier/0, courier_ended/1,
                         write_loop/2, stream_loop/2, is_captured/3, collect/3,
                         tracing/1, held_still/3,
                         written_back/3, dropping/0, stdin_loop/2, input_taken/1,
                         first_arrival/3, clock_loop/1, waited/4, told_how/3, entry_end/2,
                         end_program/3,
                         wait_for_collectors/0, sink_flushed/1, stop/1, stopped_in_order/1]}).

-define(UNIT, 'Unit').
%% Report §8.6: the look's keys, which a process keeps in its own
%% dictionary for the deadlock look, so that no operation writes a shared
%% row for it (look/0). FOREIGN while the process is inside foreign code
%% where its stack cannot show it, called back from foreign code or waiting
%% on what the runtime cannot see deliver, a peer, a port or the program's
%% end (entered_foreign/0); TIMED while it waits in a receive with a
%% deadline (timed/0); CALL while it makes a call, its #call{} (pending/1);
%% LOAD while it waits for a load's evaluator, the evaluator, which a
%% deadlock then faults in its place (evaluate/3, deadlock/0), and the
%% moment the wait began.
%%
%% Report §6.6, §6.9, §8.7: CALL is the call's record in the caller too,
%% which its end of the call reads (uncalled/0), Process.status reads
%% (status/1), a kill reads before it kills (killed/2), a deadlock's report
%% reads for the callee (waiting/1, §12.4), and a supervisor's ask reads for
%% the reference the wait takes the ask by (ask_restart/1); a process makes
%% one call at a time, since a call that a request or an adapted address's
%% function makes ends before the call it is made for is noted (call/4).
-define(FOREIGN, '$ern_foreign').
-define(TIMED, '$ern_timed').
-define(CALL, '$ern_call').
-define(LOAD, '$ern_load').
%% Report §6.6, Appendix E.21: a call's mark under its caller's CALL key:
%% the callee, a process or, for a compute, the peer's gateway; the reply,
%% the reference its wait takes the answer and a restart's ask by, which a
%% close's wait for its callee's finisher replaces with its own
%% (finished/2); the moment the call was made, where §6.6 starts its clock,
%% as Clock.monotonic counts it; and whether a time ends its wait, the
%% caller's or one the request gives the callee (call_limited/2).
-record(call, {callee, reply, since, limited}).
%% Appendix E.21, E.27: while a process waits for a peer's answer to a
%% find, a spawn or a utilization, or its restart for its watchers, the
%% moment its wait began, which Process.status reads (peer_wait/1).
-define(PEER_WAIT, '$ern_peer_wait').
%% Report §6.9, Appendix E.22: while a restarting function runs, its
%% outermost's #restartable{} (ern_rt.hrl), kept in the process's own
%% dictionary, which the process reads (start_cause/0, is_restarting/0,
%% ask_before/0) and a supervisor reads of it, a process_info at its ask
%% (ask_restart/1), so that no row is written for a reader that asks seldom
%% (restartable/0).
-define(START, '$ern_start').
%% Report §6.9, Appendix E.15, E.24: while a process waits in a wait that
%% is no call, a sleep in a process that runs a restarting function or a
%% wait of Test's (next_answer/1, end_settled/2), the alias the wait takes
%% a restart's ask by, which a supervisor's ask reads beside the CALL key
%% (ask_restart/1). Such a wait is no call: a kill and the look read
%% nothing of the key.
-define(ASK_ALIAS, '$ern_ask_alias').
%% Report Appendix E.24, §6.9: in a process that waits in Test.reaches,
%% each tracer it began, with the order it began in, which a restart of
%% the run that began it ends (tracing_begun/2, tracers_ended/1).
-define(TRACERS, '$ern_tracers').
%% Report Appendix G.1, E.28, §11.2: in every process that made a table, the
%% tables it made, newest first, which it owns until it ends or a table is
%% closed, so that what it owns is known without reading every table of the
%% node: by a load's evaluator at its end (evaluate/3), and by
%% `Ets.ownedCount` of another (owned_tables/1). Report Appendix E.21: in
%% a process that started a process to end with it, that process
%% (ends_with_caller/1, owned/1). Each is owned_listed/3's.
-define(TABLES, '$ern_tables').
-define(ENDING, '$ern_ending').
%% Report §11.2: in a shell's load's evaluator until it begins its first
%% binding, its caller and the reference of its outcome, which the
%% evaluator tells it begins then, or `interrupted`, where an interrupt came
%% before it was spawned, which kills it then (initializing/1, evaluate/3).
-define(BEGINNING, '$ern_beginning').

%% A socket's process and a running program's keep their writer, the
%% process that does their writes, under this key, which Process.status
%% reads (writes_through/1).
-define(WRITER, '$ern_writer').

%% Report Appendix E.17: an open file's site, with no line (opened_file/2).
-define(OPEN_FILE_SITE, <<"Fs.open">>).

%% What Process.status asks the host of a process for its memory, in this order
%% (held_bytes/1).
-define(HOLDS, [memory, garbage_collection_info]).
%% What Process.status asks the host of a process beside its status, in this
%% order (status_of/2).
-define(STATUS_ASKED, [message_queue_len, {dictionary, ?CALL}, {dictionary, ?LOAD},
                       {dictionary, ?PEER_WAIT}, {dictionary, ?WRITER} | ?HOLDS]).
%% Report §11.2: the fewest entries a list owned_listed/3 keeps before it
%% drops those no longer held, so that a process that holds few reads none
%% again.
-define(LISTED_FLOOR, 8).
%% Report §12.5, §11.2: the registered name of the process that says the
%% lines given it to say later, in order (say_later/2).
-define(SAY_LATER, ern_say_later).
-define(PROCESSES, ern_processes).
%% report §6.6, §6.9, §8.7: each pending call, {{Callee, Caller}, Reply},
%% Callee a process of this node or another, or for a compute the peer's
%% gateway, ordered, so that a restart reads its own callers and no other
%% process's calls (restarted/1); every call writes one, so the table is
%% made with the host's write concurrency (table_options/1). A caller the
%% host ends while it waits, which keeps its CALL key no longer, is found
%% here, its call dropped and the peer told (left_call/1).
-define(CALLEES, ern_callees).
%% Appendix E.21: each subscription to faults, {Subscriber, Address}, in a table
%% of its own, so that a fault reads the subscriptions and not every
%% process's row
-define(FAULTS, ern_faults).
%% Appendix E.23: each subscription to the program's end, {Subscriber,
%% Address, Told}, by the subscriber, the latest of each, which the end
%% reads; Told is false until the end tells the subscriber's run, and then
%% the reference of that telling, which the telling's delivery reads
%% (told_run/4), and goes with the row at a restart (report §6.9)
-define(TERMINATING, ern_terminating).
%% report §8.6: what a system process, a listener, a socket or a running
%% program holds that can still deliver, {{source, Holder}, Count}, and the
%% processes the system modules opened, {{opened, Pid}, Owner, Moment}: few
%% rows, so that the deadlock check reads them without reading every
%% process's; Appendix E.21, E.28: an opened process's owner, which
%% Process.owned and an evaluator read (owned/1); report §6.9: the moment
%% it opened, `opening` until it has and `given` once it is given to
%% another, which a restart of its owner reads (opened_since/1); Appendix
%% E.17: and of those, each open file, {{open_file, Pid}}, which a kill
%% reads (killing/2); Appendix E.18: and each listener, {{listener, Pid}},
%% which a restart closes (opened_ended/1)
-define(HELD, ern_held).
%% report §6.9: each delivery a process started to a recipient,
%% {{Recipient, Starter, Pid}}, ordered, so that a restart of the recipient
%% reads its own deliveries and no other process's
-define(DELIVERIES, ern_deliveries).
%% report §8.4: each checker, {{checker, Key}, Checker}, Key the address
%% and the hash of the type it crossed at, and what it stands in front of,
%% {{behind, Checker}, Pid, Address, Key}, written as
%% the reaper makes the checker (started_checker/3) and taken by it as the
%% checker ends (unchecked/1), read where an address foreign code gave is
%% held (held/4) and a pid is taken back to its process (process_of/1),
%% and, report §8.6, by the deadlock look,
%% which reads each checker as it reads a process of the program
-define(CHECKERS, ern_checkers).
%% report §12.1, §8.6: the launch, #launch{}, the way the terminal is read,
%% {reading, Kind}, the entry process, {entry_process, Pid}, the process a
%% deadlock faults, {deadlock_victim, Pid}, while the end looks for its
%% subscribers and waits for them, the runner that tells them, {ending,
%% Runner, Launch}, once the wait is over, {wait_over}, each termination's
%% word the runner took before then, {{taken, Word}}, the utilization the
%% program set with `Peer.setUtilization`, {utilization, Utilization}
%% (Appendix E.27), report §11.2, each root whose chain a case's end or a
%% refused load kills, {{chain_killed, Root}} (kill_started/1), and,
%% report §8.7, from the moment the end ends the program's processes,
%% {program_ended} (ended_program/2)
-define(LAUNCH, ern_launch).
%% Report §12.1, §11.2: each root of a session's on a node a shell is
%% attached to, {Root, Sink}, Sink the function its processes' writes to
%% standard output and standard error go through, as the launch's options
%% give the node's own (started_system/1); written by the session and by
%% an evaluator its chain started (screen/2, evaluate/3), which keeps its
%% row past its own end, since what it started is the session's until the
%% session ends; dropped by the session as it detaches and by a load
%% withdrawn (drop_screens/1, drop_screen/1), and read by the standard streams at
%% each write, by standard input and the terminal at each request, and by
%% Os.exit (screen_of/1)
-define(SCREENS, ern_screens).
%% Report Appendix E.24: the captures that run, {{Head, Order}, Collector,
%% Caller}, by the head of the chain whose writes each takes and the order
%% the captures began in, so that the chain's last is found by one step
%% back (capture_of/1), written as a capture begins and deleted by its
%% collector as the capture ends, or as its caller ends or restarts
%% (capture_writes/0, captures_ended/1)
-define(CAPTURES, ern_captures).
%% Report Appendix E.24, §8.6: each collector that has not ended,
%% {Collector}, written as its capture begins and deleted by the collector
%% as its last act, once it has answered its capture or written back what
%% it took, so that the run's end waits for every one before it flushes
%% the streams (wait_for_collectors/0)
-define(COLLECTORS, ern_collectors).
%% Report Appendix E.27: the offers of the node, {{Name, Hash}, Address,
%% Process} by the service's name and its type's hash, ordered so that one
%% name's are read together
-define(OFFERS, ern_offers).
%% report Appendix E.27: each process's own services, {Process, Service}, by
%% the process, so that its end ends its offers
-define(OFFERED, ern_offered).
%% report §8.7: the modules whose initializers have run, {ErlangModule},
%% whose bindings a spawn from a peer asks for
-define(INITIALIZED, ern_initialized).
%% Report §8.7, §12.6: the notes of calls from other nodes on this node's
%% processes, {{CallerNode, Reply}, Callee, Caller}, by the caller's node,
%% so that a loss drops a peer's together; each beside its row of CALLEES,
%% which a restart reads. A compute's note, its frame, is {{CallerNode,
%% Alias}, none, Caller} until its process is started, and then names the
%% process, whose row of CALLEES, {{Callee, Caller}, {compute, Alias}},
%% says it is a compute's, which a restart does not end and whose end its
%% caller is told of.
-define(NOTES, ern_notes).
%% Report §9.3: the descriptor of the prelude's Reason, by which a
%% compute's answer writes the Reason of a process that ended before it
%% answered as `Io.show` writes it (Appendix E.27).
-define(REASON, {con, none, [{'Returned', []}, {'Killed', []}, {'ProgramEnd', []},
                             {'Fault', [string]}, {'Unknown', []}, {'Unreachable', []},
                             {'Restarted', []}]}).
%% The longest wait the host's `receive ... after` takes, in milliseconds.
-define(SLICE, 16#FFFFFFFF).
%% How long the reaper waits without a message before it looks for a
%% deadlock, in milliseconds (report §8.6): soon after a message and while
%% nothing can deliver but a process still runs, which may be about to
%% wait; later while something can still deliver, since a deadlock can
%% begin only once that has ended. A program at rest pays for each look
%% with a wake-up of the host, so there the look comes seldom.
-define(LOOK_SOON, 100).
-define(LOOK_LATER, 1000).

%% Report §6.9, §6.5, §8.4, Appendix E.18, E.21, E.23: what stands for a row
%% in a process of the runtime's own that runs a program's function for
%% another process, a delivery, a courier, the process kept for an adapted
%% address and the checker in front of an address exposed to foreign code,
%% held in its dictionary under ?ACTING (acting_for/1): the process it acts
%% for, its recipient, which Process.current answers, whose address self
%% answers, whose monitor a monitor there is, which its spawns are chained
%% to, and which owns what the function opens; or none, where the recipient
%% is on another node, and the process acts for itself. Under either, a
%% restart is refused there (restarting/2).
-define(ACTING, '$ern_acting').
%% Report §6.5, §6.9: the mark of a process kept for an adapted address
%% (kept/1), which has no row: the address's target, to which a fault sent
%% to the kept process goes straight, while the address's function runs on
%% (faulted/3).
-define(KEPT, '$ern_kept').

%% An adapted address holds the process that made it, whose node is the
%% one its function runs on (report §6.5), and the reference of the launch
%% that made it, which is dead once that launch has ended, by an earlier
%% start of the node or as an earlier run of `ern test` over a directory
%% (§8.7, §11.2), or none where no launch was in progress.
-type address() :: pid() | adapted() | {foreign, pid(), pid(), term(), map()}.
-type adapted() :: {adapted, fun((term()) -> term()), address(), pid(), reference() | none}.

%% Report §8.2: the system processes, by the names the runtime keeps them
%% under.
-type system() :: stdout | stderr | stdin | clock | fs | terminal | tcp | os.
-type reply() :: {reference(), pid()} | {foreign_reply, {reference(), pid()}, term(), map()}.
%% What a program's answer from foreign code is checked by: its descriptor
%% and the fault's cause, or none for the runtime's own calls.
-type check() :: none | {term(), binary()}.
%% Report §12.2: an `Optional(a)` as Ernest's values are written.
-type optional(Value) :: {'Some', Value} | 'None'.
%% Appendix E.21: a `Process.Status`.
-type status() :: {'Status', binary(), non_neg_integer(), activity(), non_neg_integer()}.

%% Report §6.9: a monitor as the reaper holds it. wrap: Wrap, whose
%% Wrap(Down) is sent to the caller, or for the runner, whose monitor is
%% made with the spawn so that no race can take the entry process's cause,
%% {raw, Tag}, which sends {Tag, Site, ExitReason}; asker: the process of
%% the runtime's own that asked for it for the process it acts for, or
%% none (monitor_asked/5); restarts: whether it is a restart monitor, which
%% a restart of the process tells too (delivered_restart/2).
-record(monitor, {wrap, asker = none, restarts = false}).

%% The reaper's state. monitors: #{Pid => #{Caller => [#monitor{}]}}, the
%% monitors of each process by the process that made them.
%% monitoring: #{Caller => #{Pid => true}}, the processes each caller
%% monitors, so that a caller's death takes its monitors with it: nothing
%% is left to deliver them to. Each is read and written by its key alone,
%% so that a monitor, an end and a caller's death cost the same however
%% many monitors other processes hold.
%%
%% monitor_refs: #{Pid => MonitorRef}, a process the runtime did not
%% start, monitored here only while a monitor of it stands. watched:
%% #{Pid => true}, a process the runtime did not start that holds an offer
%% or a call's note (report §8.7, Appendix E.27), watched once until it
%% ends, so that they end with it.
%%
%% askers: #{Asker => {MonitorRef, [{Pid, Caller}]}}, a process of the
%% runtime's own that asked for a monitor for the process it acts for, a
%% delivery among them, monitored here until it ends, so that one that
%% ends otherwise than it returns, ended with its recipient's run
%% (abandoned/1), takes the monitors it asked for with it (asker_ended/3).
%%
%% ends: #{Pid => [{Asker, Alias, MonitorRef}]}, the requests of
%% Test.ends for the deliveries of Pid's end that wait for the step that
%% starts them, each asker monitored here until it is answered
%% (ends_asked/4).
-record(reaper, {monitors = #{}, monitoring = #{}, monitor_refs = #{}, watched = #{},
                 askers = #{}, ends = #{}}).

%% Report §8.5, §8.6, §11.2: the launch in progress, a row of its own
%% table, made as it begins and gone with the table at its end
%% (launched/1, end_program/3): its runner; the reference that tags it,
%% which the runner's messages carry; its reaper, none until it is started;
%% its killer, which carries out every kill (killed/2), none
%% until it is started; its standard error process while it takes the
%% toolchain's own lines, none before it starts and once the end has
%% written the program's output (say/2, §12.5); and what the options give
%% the run.
%%
%% The launch is a row and not a persistent term, since each update of one
%% waits for every scheduler of the host, and the end's erase of one of
%% more than a word sets every process scanning its heap, which the next
%% launch's updates wait for (the log's *The Sitting on §8.6's
%% Bookkeeping*, its *Measured* paragraphs on the launch's start).
-record(launch, {runner, tag, reaper = none, killer = none, stderr = none, reporter = none,
                 unasked = none, arguments = [], exit = program, node = false}).

%% Report Appendix E.24: the tracer of a Test.reaches (tracer/3): its
%% monitor of its caller, the processes it follows in the order the caller
%% gave them, the trace session they are traced in, its own, so that two
%% waits on one process, or a test's trace, refuse neither, each traced
%% process's #followed{}, the moment the milliseconds end, and the alias of
%% the ask not yet answered, or none. Changed is whether a run of one of
%% the processes may have changed it since the statuses were last read,
%% Read whether they were read once, and Gone whether one has no status.
-record(tracing, {caller_ref, pids, session, followed, deadline, asked = none,
                  changed = false, read = false, gone = false}).
%% A followed process's: the host's status of it at its last read; whether
%% the trace showed an event, a message or a receive's time out taken or a
%% link made or ended, in its run that has not ended (woken), or since its
%% last read (moved).
-record(followed, {status = none, woken = false, moved = false}).

%% A subscriber the end has told and waits for (report §8.6): its spawn
%% order and its spawn site, which the end's lines name it by (§11.2), its
%% teller, and the runner's monitor of the teller.
-record(waited_for, {order, site, teller, monitor_ref}).

%%
%% Report §6.2, §9.4
%%

-spec send(address(), term()) -> 'Unit'.
send(Address, Message) ->
    deliver(Address, Message),
    ?UNIT.

%% Report §6.5: an address seen through a function is the target and the
%% function, not a process of its own, so sending applies the function here
%% and the message goes straight into the target's mailbox. A fault in the
%% function is the target's, on one node and across nodes alike: it takes
%% the message's place in the target's mailbox, but that it goes straight to
%% the target and can pass a message that takes the one step more on another
%% node, and the target faults where it meets it (§6.3), as at a bad
%% message's fault (§8.4), which `restarting` restarts at a receive (§6.9);
%% a target with no wait of Ernest's takes it otherwise: a resource's
%% process ends at it as at a kill (fault_ended/1), and a foreign process of
%% this node is sent it as an exit signal (faulted/3); the sender goes on.
%%
%% Report §8.7, §11.2: an address made by an earlier start of this node, or
%% by an earlier run of `ern test` over a directory, is dead, and a message
%% to it is dropped, its function not applied, wherever the function would
%% be applied: a send here, and a peer's frame as it arrives (kept/1).
deliver(Address, Message) ->
    sent(adapted_way(Address, Message)).

%% The way a message goes, an adapted address's functions of this node
%% applied first, in the sender, so that a call that one of them makes ends
%% before the call it is applied for begins (call/4): the address and the
%% message that reach it, a fault for the target, or nothing where the
%% address is of a launch that has ended.
%%
%% Report §8.7, §11.2: such an address reaches the node again inside a
%% peer's message, and a process here may then send to it, so the send
%% compares too. A maker that lives is of the launch in progress, since
%% every process the runtime started ended with its launch (§8.6), so the
%% common send pays the host's liveness check alone, and only a dead
%% maker's address compares its launch (is_of_this_launch/1). The one
%% exception is a process the runtime did not start that outlives its
%% launch, which keeps its addresses alive while it lives, and which only
%% an Erlang test can be.
adapted_way({adapted, Function, Target, Maker, Launch}, Message) when node(Maker) =:= node() ->
    case erlang:is_process_alive(Maker) orelse is_of_this_launch(Launch) of
        true ->
            try Function(Message) of
                Adapted -> adapted_way(Target, Adapted)
            catch
                Class:Error:Stack ->
                    %% report §7.3: the trace is where the fault was met,
                    %% here, though the target faults
                    {fault, process_of(Target), met(Class, Error, Stack)}
            end;
        false ->
            dropped
    end;
adapted_way(Address, Message) ->
    {Address, Message}.

sent(dropped) ->
    ok;
%% report §6.5: a fault met on the message's way, its trace and its moment
%% where it was met, which a process that meets it at a receive keeps
sent({fault, Pid, #fault{cause = Cause, trace = Trace} = Fault}) ->
    faulted(Pid, {ern, Fault}, {ern, fault, Cause, Trace});
%% report §6.5, §12.6: a message to an adapted address made on another node
%% is carried, unconverted, to that node's gateway, where the process kept
%% for the address and this node applies the function (kept/1)
sent({{adapted, _, _, Maker, _} = Address, Message}) ->
    erlang:send({ern_gateway, node(Maker)},
                {ern_frame, erlang:self(), {adapted, Address, Message}});
%% report §8.4: a message to a foreign address crosses into foreign code
sent({{foreign, Pid, _, Descriptor, Bound}, Message}) ->
    Pid ! ern_boundary:expose(Descriptor, Message, Bound);
sent({Pid, Message}) ->
    Pid ! Message.

%% Report §6.5, §8.4, §6.3: a fault sent to Pid, a fault in an adapted
%% address's function, a wrap's, a delivery's or a bad message's. A process
%% of this node the program spawned, with a row, takes Thrown as a message,
%% which stands in its mailbox until a receive reaches it, or its function
%% returns (run/1), and raises it there as at a fault of its own; no other
%% wait takes it. A resource's process, with a row but no wait of Ernest's,
%% ends at Thrown in its own loop as at a kill (fault_ended/1). A process of
%% another node takes Thrown as a message, which one the runtime started
%% there raises at the receive that reaches it or at its function's return,
%% or, a resource's process, ends at.
%%
%% A process of this node with no row: one kept for an adapted address
%% passes the fault on, the address's target's, sent from here with the
%% trace and the moment it was met with, and the address's function runs
%% on (kept_target/1); one the runtime did not start, with no wait of
%% Ernest's, is sent ExitReason, the host's term of a fault's end (§12.2),
%% as an exit signal from the process that sends the fault.
-spec faulted(pid(), {ern, #fault{}} | {ern, fault, binary()},
              {ern, fault, binary(), binary()}) -> ok.
faulted(Pid, Thrown, ExitReason) when node(Pid) =:= node() ->
    case ets_lookup(?PROCESSES, Pid) =/= [] of
        true ->
            Pid ! {'$ern_fault', Thrown};
        false ->
            case kept_target(Pid) of
                none -> exit(Pid, ExitReason);
                Target -> sent({fault, Target, met(throw, Thrown, [])})
            end
    end,
    ok;
faulted(Pid, Thrown, _) ->
    %% report §3.9, §6.5: none is a process kept for an adapted address,
    %% whose function receives nothing, so that nothing is sent to its
    %% address, and a fault given it is made on its own node
    Pid ! {'$ern_fault', Thrown},
    ok.

%% Report §6.5, §8.4, §12.2: the host's term of the end that a fault sent to
%% the calling process, a resource's process (faulted/3), gives it, ending
%% it as a kill does but with the reason `Fault(cause)`: the fault in its
%% row, which the reaper reports (died/2), its trace and its moment those
%% it was met with, and a bad message's, met in no code of the program's,
%% with an empty trace. Report §8.6, §11.2: one met once the end's wait is
%% over ends it with the program, and is not reported.
-spec fault_ended({ern, #fault{}} | {ern, fault, binary()}) ->
          {ern, fault, binary(), binary()} | {ern, program_end}.
fault_ended(Thrown) ->
    case is_program_ending(erlang:self()) of
        true -> {ern, program_end};
        false -> ended_with(erlang:self(), met(throw, Thrown, []))
    end.

%% Report §6.5, §6.9: the target of Pid, a process of this node with no
%% row, where it is one kept for an adapted address, which marks itself so
%% with its address's target as it starts (kept/1), the host reading that
%% one key of its dictionary; none for any other, and for one that has
%% ended.
kept_target(Pid) ->
    case erlang:process_info(Pid, {dictionary, ?KEPT}) of
        {_, Target} when is_pid(Target) -> Target;
        _ -> none
    end.

%% Report §6.5, §12.6: the process this node keeps for an adapted address it
%% made and a peer that sends to it, started by the gateway's worker for
%% the peer, the caller, as a message to the address arrives
%% (ern_gateway:work/2), so that a function that calls, or never finishes,
%% holds the peer's messages to that address and nothing else. It applies
%% each message handed to it, {apply, Message}, in the order handed, as a
%% send here applies it (deliver/2), a fault in the function being the
%% target's, and tells the worker {applied, Pid} after each; it ends when
%% the worker tells it to, `stop`, which the worker does once none waits,
%% so that no message handed to it is lost, a loss of the peer's
%% connection ending nothing (§8.7).
%%
%% The process is the runtime's, as a Down's delivery is (wrapped/3), and
%% has no row, since Process.live lists what a program spawned and what a
%% system module opened (Appendix E.21); the reaper holds it
%% (reaper_held/2). Report §6.5: it acts for the address's target where the
%% target is on this node, so that what the function opens, spawns or asks
%% of the runtime is the target's, as a wrap's is its recipient's
%% (acting_for/1). It is no delivery to its target, and the target's end
%% does not end it (abandoned/1).
%%
%% Report §6.9, §6.5: where the target is on another node, a monitor the
%% function makes is the kept process's own, and a fault in its wrap, or a
%% delivery's the runtime had no room for (§7.4), sent to the kept process
%% (faulted/3), goes straight to the target as a fault in the function
%% does, and takes no message's place; the function runs on, and no order
%% is promised between the fault and the function's result.
%%
%% None is kept where no run is in progress to apply the function in,
%% between two runs of `ern test` over a directory, in one host, and before
%% the first, and report §8.7, §11.2: where the address is of a launch that
%% has ended, an earlier start's of the node or an earlier run's
%% (is_of_this_launch/1); the message is dropped then, its function not
%% applied. A process whose run ends as it starts ends at once, the
%% messages handed to it dropped so.
%%
%% Report §6.5, §7.3, §12.5: where the host's table of processes is full,
%% none can be kept, and the fault is met on the message's way: the target
%% faults with the host's class and reason, `Fault("error:system_limit")`,
%% as at a fault in the address's function, and the message is dropped.
%%
%% Report §6.5, §8.7: the target may be on a third node, whose full buffer
%% would hold the worker in the fault's send, and its own peer's frames
%% behind it. The worker sets the host's `async_dist` around that one send,
%% so that the host places the fault whatever the buffer holds, and gives
%% the flag back as it was; every other send of the worker's that leaves the
%% node goes to its own peer (the nodes' note's *The gateway and its
%% workers*).
-spec kept(address()) -> pid() | none.
kept({adapted, _, _, _, Launch} = Address) ->
    Worker = erlang:self(),
    Reaper = launch_reaper(),
    case is_pid(Reaper) andalso erlang:is_process_alive(Reaper)
         andalso is_of_this_launch(Launch) of
        false ->
            none;
        true ->
            try reaper_held(Reaper, fun() ->
                                        Target = process_of(Address),
                                        _ = erlang:put(?KEPT, Target),
                                        acting_for(Target),
                                        kept_loop(Address, Worker)
                                    end)
            catch
                error:system_limit:Stack ->
                    Fault = {fault, process_of(Address), met(error, system_limit, Stack)},
                    Async = erlang:process_flag(async_dist, true),
                    sent(Fault),
                    _ = erlang:process_flag(async_dist, Async),
                    none
            end
    end.

%% Report §6.5, §6.9, §8.6: a process of the runtime's own that runs Work,
%% held by the reaper as its deliveries are: linked to it, which lives as
%% long as the run, so that the process ends with the program as the
%% reaper is stopped (end_program/3), and which traps its exit, so that its
%% end, however it comes, ends nothing else (reaper/1). It runs nothing
%% where the reaper has gone. Its error handler is this module, as every
%% process's the runtime starts is (run/1).
reaper_held(Reaper, Work) ->
    erlang:spawn(fun() ->
                     try link(Reaper) of
                         true ->
                             erlang:process_flag(error_handler, ?MODULE),
                             Work()
                     catch
                         error:noproc -> ok
                     end
                 end).

kept_loop(Address, Worker) ->
    receive
        {apply, Message} ->
            deliver(Address, Message),
            Worker ! {applied, erlang:self()},
            kept_loop(Address, Worker);
        stop ->
            ok
    end.

%% Report §6.9, §6.5, §8.4: the calling process of the runtime's own, a
%% delivery, a courier (ern_tty, fault_courier/0), a process kept for an
%% adapted address or a checker (started_checker/3), made to act for
%% Recipient, the process it delivers to, where Recipient is on this node:
%% what the function it runs opens, spawns or asks of the runtime is
%% Recipient's, as if Recipient had done it itself (?ACTING). Where
%% Recipient is on another node, as an adapted address's target may be, it
%% acts for none, as §6.5 says: a resource the function opens is the
%% calling process's and ends with it, and a process it spawns heads a chain
%% of its own.
-spec acting_for(pid()) -> ok.
acting_for(Recipient) when node(Recipient) =:= node() ->
    _ = erlang:put(?ACTING, Recipient),
    ok;
acting_for(_Recipient) ->
    _ = erlang:put(?ACTING, none),
    ok.

%% Report §8.7, §11.2: the launch in progress, which tags the adapted
%% addresses its processes make, or none between two launches, while
%% none runs (launched/1).
launch() ->
    launch_field(#launch.tag, none).

%% A field of the launch in progress (#launch{}), or Default between two
%% launches and before the first.
launch_field(Position, Default) ->
    try ets:lookup_element(?LAUNCH, launch, Position)
    catch error:badarg -> Default
    end.

%% The launch's runner and the reference that tags it, which the runner's
%% messages carry, read by a process the launch's end ends before the
%% launch's row goes, a program's process or a system process; one that
%% can outlive it, the keys' reader, or that runs outside a run, asks
%% told_runner/2, which says whether a run is in progress.
launch_runner() ->
    [#launch{runner = Runner, tag = Launch}] = ets:lookup(?LAUNCH, launch),
    {Runner, Launch}.

%% The launch's reaper, or none before it is started and between two
%% launches.
-spec launch_reaper() -> pid() | none.
launch_reaper() ->
    launch_field(#launch.reaper, none).

%% Report §8.7, §11.2: whether an adapted address's launch is the one in
%% progress, asked of an address a frame names as it arrives (kept/1) and
%% of a dead maker's as it is sent here (adapted_way/2). A launch's
%% reference holds its node's start, which the host tells apart
%% (erlang:system_info(creation)), so one of an earlier start is never this
%% one, and neither is one of an earlier run of `ern test` over a
%% directory.
is_of_this_launch(Launch) ->
    Launch =:= launch().

%% The process an address names, through any number of adaptations and
%% through the checker of §8.4: an address that has crossed into
%% foreign code comes back as the checker in front of it, and what the
%% runtime holds of a process, its terminal, its monitors, its death,
%% must be the process itself.
%%
%% Report §8.4, Appendix E.21: "through every adapted address and every
%% check". A checker foreign code gives back is held foreign where it comes
%% back at another type than it crossed at, or is in front of a process of
%% this node with no row, and the process behind it is still the one its
%% address names, which the held address carries (held/4), since only the
%% checker's node holds the row that leads there and the address is as good
%% on any node it is sent to (§8.7). A send to it goes to the checker, which
%% checks what is sent at the other type (sent/1); everything else the
%% runtime holds is the process's. A `Process` foreign code gives may be a
%% checker too, which its row takes to the process as the `Process` crosses
%% (ern_boundary), on the checker's node alone.
-spec process_of(address()) -> pid().
process_of({adapted, _, Target, _, _}) -> process_of(Target);
process_of({foreign, _, Process, _, _}) -> Process;
process_of(Pid) -> behind(Pid).

behind(Pid) ->
    case ets_lookup(?CHECKERS, {behind, Pid}) of
        [{_, Real, _, _}] -> Real;
        _ -> Pid
    end.

%% Report §8.4: an address foreign code gave, whose messages Descriptor
%% describes inside the mu bindings Bound, at the type whose hash is Hash,
%% as the program holds it: where it is the checker in front of one of the
%% program's processes, the address that went out, the checker undone and
%% an adapted address kept (§6.5), and otherwise foreign, carrying the
%% process behind it, the checker's process or Pid itself (process_of/1).
%% A checker comes back as the address that went out only at the type it
%% went out at, the type whose hash its key holds (§8.7); at another it
%% stays foreign, so that what is sent through it is checked against the
%% process's own type.
%%
%% A type has one hash whatever module and types around it write it, so an
%% address of a recursive type that went out alone comes back inside a
%% value of that type as the address that went out, and one that went out
%% from one module comes back through another.
%%
%% A process of this node is the program's where it has a row, which a
%% foreign process the runtime did not start has not; one of another node
%% is taken for the program's, as a send to it is, since this node holds no
%% row of another's. A process of the program's with no checker in front of
%% it reaches here only as an `Address(Never)`, the check refusing it at
%% any other type (is_never_given/1), and is held foreign, nothing passing
%% through it.
-spec held(pid(), term(), map(), binary()) -> address().
held(Pid, Descriptor, Bound, Hash) ->
    case ets_lookup(?CHECKERS, {behind, Pid}) of
        [{_, Process, Exposed, {_, Hash}}] when node(Process) =/= node() ->
            Exposed;
        [{_, Process, Exposed, {_, Hash}}] ->
            case ets_lookup(?PROCESSES, Process) of
                [_] -> Exposed;
                [] -> {foreign, Pid, Process, Descriptor, Bound}
            end;
        [{_, Process, _, _}] ->
            {foreign, Pid, Process, Descriptor, Bound};
        [] ->
            {foreign, Pid, Pid, Descriptor, Bound}
    end.

%% Report §8.4: whether foreign code gives as an address a process of the
%% program's whose address it was never given: one the program runs, with
%% no checker, which every address that crossed into foreign code has.
-spec is_never_given(term()) -> boolean().
is_never_given(Pid) when is_pid(Pid) ->
    ets_lookup(?CHECKERS, {behind, Pid}) =:= [] andalso ets_lookup(?PROCESSES, Pid) =/= [];
is_never_given(_) ->
    false.

%% Report §6.9, §12.6: whether the runtime started or adopted a process of
%% this node, one with a row, which a peer's kill frame alone reaches
%% (ern_peer:frame/2); a process of the runtime's own, a foreign one and
%% one that has ended have none.
-spec is_started(pid()) -> boolean().
is_started(Pid) ->
    ets_lookup(?PROCESSES, Pid) =/= [].

%% Whether a term is an address in one of the forms the runtime holds.
-spec is_address(term()) -> boolean().
is_address(Pid) when is_pid(Pid) -> true;
is_address({adapted, Function, Target, Maker, Launch})
  when is_function(Function, 1), is_pid(Maker), is_reference(Launch) ->
    is_address(Target);
is_address({foreign, Pid, Process, _, _}) -> is_pid(Pid) andalso is_pid(Process);
is_address(_) -> false.

%% Site names the spawning function for Down (report §6.9); the compiler
%% supplies it, so this is spawn/2 where the report's spawn takes one.
-spec spawn(fun(() -> term()), binary()) -> address().
spawn(Function, Site) ->
    spawn_with_monitors(Function, Site, [], chained).

%% Appendix E.21: the site of a call of Process.run or Process.runEach,
%% which the compiler passes each and reads in place of this function in
%% its body (ern_emitter:caller_sited/1), so that it is never called.
-spec caller_site() -> no_return().
caller_site() ->
    erlang:error(caller_site_outside_run).

%% Report §6.2, §6.9: a process monitored by the caller from its start, the
%% wait made with the spawn, so that no end comes before it; the caller is
%% the process a process of the runtime's own acts for (current/0).
-spec spawn_monitored(fun(() -> term()), fun((term()) -> term()), binary()) -> pid().
spawn_monitored(Function, Wrap, Site) ->
    spawn_with_monitors(Function, Site, [{current(), #monitor{wrap = Wrap}}], chained).

%% Report §11.2: a process the head of a spawn chain of its own, monitored
%% by none, so that the processes it starts, directly or through one it
%% started, are known by it (started_by/1): the shell runs its file's
%% entry point in one (ern_shell:spawn_program/0). An input is chained to
%% its session's root instead (ern_shell's spawn_input/4), and a process of
%% the shell's own is known by its mark (own/1), not by its root.
-spec spawn_root(fun(() -> term()), binary()) -> pid().
spawn_root(Function, Site) ->
    spawn_with_monitors(Function, Site, [], root).

%% Report §11.2, §11.8: the same, monitored by the caller from its start,
%% as spawn_monitored/3 monitors: `ern test` runs each case in one, so that
%% a fault of a process the case started, directly or through one it
%% started, is known as the case's by the process's root (root_of/1).
-spec spawn_monitored_root(fun(() -> term()), fun((term()) -> term()), binary()) -> pid().
spawn_monitored_root(Function, Wrap, Site) ->
    spawn_with_monitors(Function, Site, [{current(), #monitor{wrap = Wrap}}], root).

%% Chain: chained, where the process's root is its spawner's, sent with the
%% process the root is read from, the spawner or the process a process of
%% the runtime's own acts for (current/0); root, where it is its own; or
%% evaluator, where it is its own and the process is a load's evaluator
%% (evaluate/3).
%%
%% Report §7.4, §12.5: a spawn beyond the host's limit of processes faults
%% the spawner with the host's class and reason, `Fault("error:system_limit")`,
%% the reaper living on (spawned/7).
spawn_with_monitors(Function, Site, Monitors, chained) ->
    spawn_with_monitors(Function, Site, Monitors, {chained, current()});
spawn_with_monitors(Function, Site, Monitors, Chain) ->
    Ref = make_ref(),
    launch_reaper() ! {spawn, erlang:self(), Ref, Function, Site, Monitors, Chain},
    receive
        {Ref, system_limit} -> erlang:error(system_limit);
        {Ref, Pid} -> Pid
    end.

%% Report §6.5, §6.9: the prelude's self, the address of the running
%% process, or of the process a process of the runtime's own acts for, a
%% delivery's recipient or an adapted address's target, which a process
%% kept for the address or a checker applies its function for
%% (acting_for/1), as Process.current reads it.
-spec self() -> pid().
self() ->
    current().

%% Appendix E.21, report §6.9: Process.current, the running process, or the
%% process a delivery, a courier, a process kept for an adapted address or
%% a checker acts for (acting_for/1).
-spec current() -> pid().
current() ->
    case erlang:get(?ACTING) of
        Recipient when is_pid(Recipient) -> Recipient;
        _ -> erlang:self()
    end.

%%
%% Report §6.5, §9.5
%%

%% Report §6.5, §8.7, §11.2: the address holds the calling process, its
%% maker, whose node applies its function, and the launch in progress,
%% whose end ends the address (adapted_way/2, kept/1).
-spec adapted(address(), fun((term()) -> term())) -> adapted().
adapted(Target, Function) ->
    {adapted, Function, Target, erlang:self(), launch()}.

%%
%% Report §6.6
%%

%% Report §6.6: the runtime's own call, whose answer is not checked (§8.4).
-spec call(address(), fun((reply()) -> term()), integer()) -> 'None' | {'Some', term()}.
call(Address, Request, Ms) ->
    call(Address, Request, Ms, none).

%% Report §6.6, §8.4: a program's call, whose answer from foreign code is
%% checked by Check.
%%
%% Report §10, §12.9: a call's wait reads none of the messages that wait in
%% the caller's mailbox as it begins. The host's receive skips them where
%% the reference every clause carries is made in the function that waits,
%% and the wait is reached by direct calls of this module's, never through
%% a fun: so each call makes its monitor itself, its reply's alias, and
%% calls its wait directly, and the settling's flush is skipped so too.
-spec call(address(), fun((reply()) -> term()), integer(), check()) ->
          'None' | {'Some', term()}.
call(Address, Request, Ms, Check) ->
    %% report §6.6: the clock starts at the call, before the request is
    %% made and delivered, and the call's mark keeps the moment (Appendix
    %% E.21)
    Since = monotonic(),
    Deadline = deadline(Since, Ms),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = true},
    Answer = try
                 noted(Address, Request, Call),
                 timed(),
                 waited_answer(Reply, Deadline, Check)
             after
                 untimed(),
                 settled(Reply)
             end,
    case Answer of
        restart -> restart_by_reference();
        {ended, _} -> 'None';
        _ -> Answer
    end.

%% Report Appendix E.17, E.21: a call private to Fs, which `readAt` and
%% `statOpen` make of an open file, with a time of its own, Ms, above 0,
%% whose wait Process.status reads as limited: its answer, an Either;
%% `Left(Timeout)` once the milliseconds pass; or `Left(Closed)` where its
%% callee had ended, its monitor's Down then `noproc`, or ends before it
%% answers, however it ends. The request is left with the callee, which
%% makes it in its turn. Report §3.11: an open file is of the caller's
%% node; one that ended with the program ends its caller with it, as
%% callForever's callee does.
%%
%% Report §6.6: its `'None'` takes a callee's `restarted` too, which an
%% open file never sends and an adapted `Address(Fs.FileMsg)` whose target
%% restarts does, the call answering `Left(Timeout)` at once.
-spec call_timed(address(), fun((reply()) -> term()), integer()) -> term().
call_timed(Address, Request, Ms) ->
    Since = monotonic(),
    Deadline = deadline(Since, Ms),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = true},
    Answer = try
                 noted(Address, Request, Call),
                 timed(),
                 waited_answer(Reply, Deadline, none)
             after
                 untimed(),
                 settled(Reply)
             end,
    case Answer of
        {'Some', Answered} -> Answered;
        'None' -> {'Left', 'Timeout'};
        {ended, ExitReason} -> timed_ended(reason(ExitReason));
        restart -> restart_by_reference()
    end.

timed_ended('ProgramEnd') -> end_with_program();
timed_ended(_) -> {'Left', 'Closed'}.

%% Report §6.6: the answer, or None after the deadline or at once when the
%% callee restarts before it answers, or how the callee ended where it ends
%% before it answers. Report §6.9: a restart asked of the caller, through
%% the reply (is_ask_current/2). Report §6.3: a fault that stands in the
%% mailbox is no message of the reply's, and the wait does not meet it.
waited_answer(Reply, Deadline, Check) ->
    receive
        {Reply, answered, Value} -> {'Some', Value};
        {Reply, unnoted, Value} -> closed(), {'Some', Value};
        {Reply, Value} -> {'Some', foreign_answer(Check, Value)};
        {Reply, restarted, _} -> closed(), 'None';
        {Reply, fault, Cause} -> fault(Cause);
        {Reply, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart;
                false -> waited_answer(Reply, Deadline, Check)
            end;
        {'DOWN', Reply, process, _, CalleeExitReason} -> closed(), {ended, CalleeExitReason}
    after remaining(Deadline) ->
        case remaining(Deadline) of
            0 -> 'None';
            _ -> waited_answer(Reply, Deadline, Check)
        end
    end.

%% Report §6.6: the runtime's own callForever (§8.4).
-spec call_forever(address(), fun((reply()) -> term())) -> term().
call_forever(Address, Request) ->
    call_forever(Address, Request, none).

%% Report §6.6, §8.4: a program's callForever, whose answer from foreign
%% code is checked by Check, the call that waits for its answer however
%% long it takes. Report §6.6: the callee's site, as a Down names it
%% (§6.9), is read as the call begins, while the callee's row stands, so
%% that the fault of the callee's it carries names it. Report §12.1, §6.9:
%% a restart after the request was sent, at the wait or at the ask counted
%% before it (ask_before/0), is told standard input's process, Io's
%% reads of which are callForever's, and no other callee (left/3).
-spec call_forever(address(), fun((reply()) -> term()), check()) -> term().
call_forever(Address, Request, Check) ->
    Since = monotonic(),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Site = callee_site(Callee),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = false},
    Answer = try
                 noted(Address, Request, Call),
                 forever_answer(Reply, Check)
             catch
                 throw:'$ern_restart' -> restart
             after
                 settled(Reply)
             end,
    case Answer of
        {answered, Answered} -> Answered;
        {fault, Cause} -> fault(Cause);
        {restarted, asked} -> callee_ended(<<"callee was restarted">>, Site);
        {restarted, {fault, Cause}} -> callee_fault(Callee, Cause, Site);
        {ended, ExitReason} -> ended(Callee, Site, reason(ExitReason));
        restart -> left(Callee, Reply, Callee =:= system_process(stdin))
    end.

%% Report Appendix E.18, E.23, E.21: a call private to Tcp and Os, a call
%% without a time of its own, whose request carries the time its callee
%% answers within, and whose wait Process.status reads as limited; its
%% answer, or None where the callee had ended or ends before it answers
%% (until_answered/4).
-spec call_limited(address(), fun((reply()) -> term())) -> 'None' | {'Some', term()}.
call_limited(Address, Request) ->
    until_answered(Address, Request, true, false).

%% Report Appendix E.18, E.23, E.21: the same for a request that takes no
%% time, whose wait Process.status reads as not limited.
-spec call_unlimited(address(), fun((reply()) -> term())) -> 'None' | {'Some', term()}.
call_unlimited(Address, Request) ->
    until_answered(Address, Request, false, false).

%% Report Appendix E.18, E.23, §6.9: the same call for a read and an
%% accept, a request that takes what it is answered, whose callee is told
%% where a restart ends the wait (left/3).
-spec take_limited(address(), fun((reply()) -> term())) -> 'None' | {'Some', term()}.
take_limited(Address, Request) ->
    until_answered(Address, Request, true, true).

%% Report Appendix E.18, E.23, §6.9: the same for a request that takes no
%% time.
-spec take_unlimited(address(), fun((reply()) -> term())) -> 'None' | {'Some', term()}.
take_unlimited(Address, Request) ->
    until_answered(Address, Request, false, true).

%% Report Appendix E.18, E.23, §6.6: the call of a socket, a listener or a
%% running program, which waits as callForever's does and answers None
%% where its callee had ended, its monitor's Down then `noproc`, or ends
%% before it answers, however it ends, as Address.call answers for a callee
%% that ends; a fault its callee gives the caller is the caller's, as a
%% system process's is (§12.1). Report §3.11: such a callee is of the
%% caller's node, and one that ended with the program ends its caller with
%% it, as callForever's callee does. Taking is whether the request takes
%% what it is answered, and a restart after the request was sent, at the
%% wait or at the ask counted before it (ask_before/0), is told its
%% callee (left/3).
until_answered(Address, Request, Limited, Taking) ->
    Since = monotonic(),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = Limited},
    Answer = try
                 noted(Address, Request, Call),
                 forever_answer(Reply, none)
             catch
                 throw:'$ern_restart' -> restart
             after
                 settled(Reply)
             end,
    case Answer of
        {answered, Answered} -> {'Some', Answered};
        {fault, Cause} -> fault(Cause);
        {ended, ExitReason} -> ended_answer(reason(ExitReason));
        {restarted, _} -> 'None';
        restart -> left(Callee, Reply, Taking andalso is_opened(Callee))
    end.

ended_answer('ProgramEnd') -> end_with_program();
ended_answer(_) -> 'None'.

%% Report Appendix E.18, E.23, §12.1, §6.9: a read or an accept whose
%% caller restarts before it is answered is dropped before the new run
%% begins: the callee is told by the request's reply, which it holds, in a
%% message the host orders after the request and before anything the new
%% run sends. The callee drops the request as one whose caller has ended,
%% and a message that names no request it holds, one answered or timed out
%% first, or one an adapted address's function never sent, does nothing.
%% The callee is told where Told: a resource a system module opened, of a
%% read or an accept (until_answered/4), and standard input's process, all
%% of whose requests are reads (call_forever/3), so that a process of the
%% program's whose mailbox is of a library's message type takes no message
%% outside it (§6.1).
-spec left(pid(), reference(), boolean()) -> no_return().
left(Callee, Reply, true) ->
    Callee ! {'$ern_left', {Reply, current()}},
    restart_by_reference();
left(_Callee, _Reply, false) ->
    restart_by_reference().

%% Report Appendix E.18, E.21, §8.6: the other call private to Tcp, which
%% Tcp.close and Tcp.closeListener make. Its callee never answers it: it
%% answers `Unit` once the callee has ended, however it ends, and at once
%% where it has ended already, its monitor's Down then `noproc`; where the
%% callee tells it that its end is finished by a process it made as it
%% ends, a socket's closer, once that process has ended too
%% (finished_by/2). It waits as a call does, noted as one on its callee
%% and read by Process.status as a call without a limit, so that the look
%% reads it as callForever's wait. Report §3.11: a listener and a socket
%% are of the caller's node; one that ended with the program ends its
%% caller with it, as callForever's callee does.
-spec call_until_ended(address(), fun((reply()) -> term())) -> 'Unit'.
call_until_ended(Address, Request) ->
    Since = monotonic(),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = false},
    Answer = try
                 noted(Address, Request, Call),
                 until_ended(Reply, Call)
             after
                 settled(Reply)
             end,
    case Answer of
        {ended, 'ProgramEnd'} -> end_with_program();
        {ended, _} -> ?UNIT;
        restart -> restart_by_reference()
    end.

%% Report Appendix E.17, E.21, §8.6: the call private to Fs that `close`
%% makes. It ends the open file at Address from outside, by an exit signal
%% the open file does not trap, which ends it as a return does, `Returned`
%% for a monitor (reason/1), so that the close waits behind no read the
%% host is making for it; and it answers `Unit` once the open file has
%% ended, however it ends, and at once where it had ended already, its
%% monitor's Down then `noproc`. It waits as call_until_ended/2 does, noted
%% as a call on the open file and read by Process.status as a call without
%% a limit. Report §3.11: an open file is of the caller's node; one that
%% ended with the program ends its caller with it.
-spec close_until_ended(address()) -> 'Unit'.
close_until_ended(Address) ->
    Since = monotonic(),
    Callee = process_of(Address),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Call = #call{callee = Callee, reply = Reply, since = Since, limited = false},
    Answer = try
                 pending(Call),
                 exit(Callee, {ern, closed}),
                 ask_before(),
                 until_ended(Reply, Call)
             after
                 settled(Reply)
             end,
    case Answer of
        {ended, 'ProgramEnd'} -> end_with_program();
        {ended, _} -> ?UNIT;
        restart -> restart_by_reference()
    end.

%% The wait of call_until_ended/2 and close_until_ended/1, Call noted, on
%% its callee's end or its word that a process it made finishes the end;
%% or report §6.9, a restart asked of the caller (is_ask_current/2).
until_ended(Reply, Call) ->
    receive
        {'DOWN', Reply, process, _, CalleeExitReason} ->
            closed(),
            {ended, reason(CalleeExitReason)};
        {Reply, finished_by, Finisher} ->
            finished(Finisher, Call);
        {Reply, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart;
                false -> until_ended(Reply, Call)
            end
    end.

%% Report Appendix E.18, E.21, §8.6: the wait for Finisher, which finishes
%% the callee's end, until it has ended. The callee told the call so before
%% it ended, and the host orders the two, so the callee's Down comes after,
%% and is let go with the call (settled/1). The call stays noted on the
%% callee: Process.status reads it as a call on the callee, and the look,
%% once the reaper has taken the callee's end, as a call on a process with
%% no row, which may deliver (calling_the_foreign/1).
%%
%% Report §6.9, §10: the reply's alias goes with the callee's Down, so the
%% wait takes a restart's ask by its own monitor's, which the call's mark
%% names from then on, read again for an ask counted meanwhile.
finished(Finisher, Call) ->
    Finishing = erlang:monitor(process, Finisher, [{alias, demonitor}]),
    try
        _ = erlang:put(?CALL, Call#call{reply = Finishing}),
        ask_before(),
        finisher_ended(Finishing)
    after
        erlang:demonitor(Finishing, [flush]),
        flushed(Finishing)
    end.

finisher_ended(Finishing) ->
    receive
        {'DOWN', Finishing, process, _, _} ->
            {ended, 'Returned'};
        {Finishing, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart;
                false -> finisher_ended(Finishing)
            end
    end.

%% Report Appendix E.18: the callee of a call_until_ended/2 tells its caller,
%% before it ends, that its end is finished by Finisher, a process it made
%% as it ends, so that the call answers once Finisher has ended too.
-spec finished_by(reply(), pid()) -> 'Unit'.
finished_by({Alias, _}, Finisher) ->
    Alias ! {Alias, finished_by, Finisher},
    ?UNIT.

%% The wait of call_forever/3 and until_answered/4, on the answer or the
%% callee's end; or report §6.9, a restart asked of the caller
%% (is_ask_current/2).
forever_answer(Reply, Check) ->
    receive
        {Reply, answered, Value} -> {answered, Value};
        {Reply, unnoted, Value} -> closed(), {answered, Value};
        {Reply, Value} -> {answered, foreign_answer(Check, Value)};
        {Reply, restarted, How} ->
            closed(),
            {restarted, How};
        %% report §12.1: a system process faults the caller it answers
        {Reply, fault, SystemCause} -> {fault, SystemCause};
        {Reply, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart;
                false -> forever_answer(Reply, Check)
            end;
        {'DOWN', Reply, process, _, CalleeExitReason} ->
            closed(),
            {ended, CalleeExitReason}
    end.

%% Report §6.6: a call, Call, to the process behind Address, whose reply
%% the caller made as the alias of its monitor of that process: its request
%% made, and the adapted address's functions applied, before the call is
%% noted, so that a call either makes, printing among them, ends first
%% (§6.5); the request sent; and report §6.9, an ask counted before the
%% call was noted, taken (ask_before/0). The caller then waits, and settles
%% the call however it ends, a fault of the message's function or of the
%% callee among the ways, which a process restarted in place outlives.
noted(Address, Request, #call{reply = Reply} = Call) ->
    Way = adapted_way(Address, Request({Reply, current()})),
    pending(Call),
    sent(Way),
    ask_before().

%% Report §6.9: the spawn site of a process the runtime started, as its
%% Down names it, and the empty text for any other, a process of another
%% node among them.
callee_site(Callee) ->
    case ets_lookup(?PROCESSES, Callee) of
        [#process_row{site = Site}] -> Site;
        _ -> <<>>
    end.

%% Report §6.6, §11.2: a callee's fault carried to its caller, which
%% faults with the callee's cause unchanged, the callee's site beside it
%% for its report's line, `Faulted` of it (Appendix E.21), `, the fault of
%% the callee Ledger.start:6`, and none where the site is not known; for a
%% callee of another node, whose site this node does not know, the name its
%% peer is listed under as the fault is carried, `, on the peer foo`, and
%% none where the configuration lists it no more (Appendix E.21); its trace
%% the caller's stack (met/3).
-spec callee_fault(pid(), binary(), binary()) -> no_return().
callee_fault(Callee, Cause, _Site) when node(Callee) =/= node() ->
    case ern_peer:peer_of(Callee) of
        {'Some', Name} -> throw({ern, #fault{cause = Cause, peer = Name}});
        'None' -> fault(Cause)
    end;
callee_fault(_Callee, Cause, <<>>) -> fault(Cause);
callee_fault(_Callee, Cause, Site) ->
    throw({ern, #fault{cause = Cause, callee = {'Faulted', Site}}}).

%% Report §6.6, §11.2, Appendix E.21: a caller's fault whose cause says how
%% its callee ended, the callee's site beside it as a Down gives it,
%% `Ended` of it, `, the callee Ledger.start:6`, and none where the site
%% is empty, as a callee's of another node is (§6.9); its trace the
%% caller's stack (met/3).
-spec callee_ended(binary(), binary()) -> no_return().
callee_ended(Cause, <<>>) -> fault(Cause);
callee_ended(Cause, Site) -> throw({ern, #fault{cause = Cause, callee = {'Ended', Site}}}).

%% Report §8.4: an answer foreign code gave, checked against the reply's
%% type as a foreign function's return is.
foreign_answer(none, Value) -> Value;
foreign_answer({Descriptor, Cause}, Value) -> ern_boundary:value(Descriptor, Value, Cause).

%% Report §6.6: a callForever whose callee ended faults the caller with
%% the callee's cause, or says how it ended, its site beside either; with
%% the program the caller ends too.
-spec ended(pid(), binary(), term()) -> no_return().
ended(Callee, Site, {'Fault', Cause}) -> callee_fault(Callee, Cause, Site);
ended(_Callee, Site, 'Killed') -> callee_ended(<<"callee was killed">>, Site);
ended(_Callee, Site, 'Returned') -> callee_ended(<<"callee returned without answering">>, Site);
ended(_Callee, Site, 'Unknown') -> callee_ended(<<"callee had ended">>, Site);
%% report §8.7: the callee's node was lost, and the callee may live on
ended(_Callee, _, 'Unreachable') -> fault(<<"callee is unreachable">>);
ended(Callee, _, 'ProgramEnd') when node(Callee) =:= node() ->
    end_with_program();
%% report §6.6, §8.7: a callee of another node ended with its program, its
%% node stopping in order, and the caller's program runs on
ended(_Callee, _, 'ProgramEnd') ->
    fault(<<"callee ended with its program">>).

%% Report §8.6: the caller ended with the program, by a signal, not an
%% exception, which run/1 would take for a fault. The signal ends a process
%% that traps no exits before exit/2 returns; one that traps them takes it
%% as a message, and waits for the end the program brings, inside foreign
%% code for the look, as exit_program/1's caller does.
-spec end_with_program() -> no_return().
end_with_program() ->
    exit(erlang:self(), {ern, program_end}),
    entered_foreign(),
    receive after infinity -> ok end.

%% Once the request is made, the call noted against its callee: the
%% caller's CALL key put first, so that whatever row or note the call has,
%% a kill finds by it (killed/2); then the callee's row, by which a restart
%% of a callee of this node ends the call, and by which the reaper finds
%% the call of a caller the host ends (left_call/1); and report §12.6: for a
%% process of another node, a note to its gateway, which that node keeps
%% beside its own row of the callee, sent before the request so that it
%% arrives first.
pending(#call{callee = Callee, reply = Reply} = Call) ->
    called(Call),
    case node(Callee) =:= node() of
        true ->
            true;
        false ->
            erlang:send({ern_gateway, node(Callee)},
                        {ern_frame, erlang:self(), {call_waits, Callee, Reply}})
    end.

%% The calling process's CALL key, and then its row of the callees, the
%% callee a process or, for a compute, the peer's gateway (compute/4).
called(#call{callee = Callee, reply = Reply} = Call) ->
    _ = erlang:put(?CALL, Call),
    ets:insert(?CALLEES, {{Callee, erlang:self()}, Reply}).

%% The call is over: its records go (uncalled/0), its monitor and with it
%% the alias go, and every answer that came before them, after a restart's
%% word, say, or a restart's ask, is not left in the caller's mailbox.
settled(Reply) ->
    uncalled(),
    erlang:demonitor(Reply, [flush]),
    flushed(Reply).

%% The calling process's call, if it has one, over: its records dropped
%% (uncalled/2), and then its CALL key, so that a kill that finds the key
%% finds what the call has left (killed/2).
uncalled() ->
    case erlang:get(?CALL) of
        undefined ->
            true;
        Call ->
            uncalled(erlang:self(), Call),
            erlang:erase(?CALL)
    end.

%% Report §6.6, §12.6: the records of Caller's call, Call its CALL key,
%% dropped: the callee's row; and where its callee is of another node,
%% whose note no answer there, restart or end has let go, the second note
%% tells that node the call is over, and so it tells the peer a compute
%% waits on. A row dropped twice, or a second note for a note let go, does
%% nothing, since a kill may read the key between the two (killed/2). The
%% table goes with the program's end, which a kill under way may meet.
uncalled(_Caller, undefined) ->
    true;
uncalled(Caller, #call{callee = Callee, reply = Reply}) ->
    try ets:delete(?CALLEES, {Callee, Caller}) catch error:badarg -> true end,
    case gateway_of(Callee) of
        none -> true;
        Gateway -> erlang:send(Gateway, {ern_frame, Caller, {call_over, Reply}})
    end.

%% Report §6.6, §6.9, §12.6: the call of a process the host ended while it
%% waited, killed by foreign code or by the end of a process it was linked
%% to, which ran no `after` and keeps its CALL key no longer: its rows,
%% found among every pending call's, a read that such an end alone pays,
%% dropped as its own end of the call drops them (uncalled/2), the peer
%% told where its callee is of another node. An end the runtime gives
%% dropped them first (killed/2), and a fault or a restart ended the call
%% as the process left its wait.
left_call(Pid) ->
    lists:foreach(fun({{Callee, _}, Reply}) ->
                      uncalled(Pid, #call{callee = Callee, reply = Reply})
                  end,
                  matching_rows(?CALLEES, {{'_', Pid}, '_'})).

%% Whether an end is the host's, none the runtime gives and not the
%% process's own: a return, a fault, a kill, the program's end and a close
%% are the runtime's, and any other reason the host gave (§6.9).
is_host_end(normal) -> false;
is_host_end({ern, _}) -> false;
is_host_end({ern, _, _, _}) -> false;
is_host_end(_) -> true.

%% The gateway a call's second note goes to: the peer's a compute waits on
%% (compute/4), the node's of a callee of another node, or none.
gateway_of({ern_gateway, _} = Gateway) -> Gateway;
gateway_of(Callee) when node(Callee) =:= node() -> none;
gateway_of(Callee) -> {ern_gateway, node(Callee)}.

%% Report §8.7, §12.6, §6.6, Appendix E.27: a compute on a peer, whose wait
%% is a call's: the caller's CALL key and its row, its callee the peer's
%% gateway, so that the call's second note follows where its time runs out,
%% where it is asked to restart, where it is killed while it waits
%% (killed/2), and where the host ends it (left_call/1); and a watch of the
%% peer's gateway, as a find keeps one, whose end is a loss, which drops
%% the peer's notes, so that no second note follows it. The frame, which
%% Frame makes of the watch's alias, is the call's first note.
%%
%% Report §10, §12.9: the alias is the watch's, so that the wait is marked
%% as a call's is (call/4), one reference in every clause. It takes one
%% answer: the caller lets it go as the wait ends, and a late answer is
%% dropped. A restart's ask through it is told from an answer by its shape.
%%
%% The answer is the value, the caller's fault with the cause, the trace
%% and the callee that crossed, the peer's name beside them and the
%% trace followed by the compute's site, {Peer, Site} being the two (§8.7,
%% §11.2), `Other` with the Reason of a process that ended before it
%% answered, or the failure the peer answered or the wait met.
-spec compute(node(), fun((reference()) -> term()), integer(), {binary(), binary()}) ->
          {'Right', term()} | {'Left', term()}.
compute(Node, Frame, Deadline, {Peer, Site}) ->
    Gateway = {ern_gateway, Node},
    Alias = erlang:monitor(process, Gateway, [{alias, demonitor}]),
    called(#call{callee = Gateway, reply = Alias, since = monotonic(), limited = true}),
    erlang:send(Gateway, {ern_frame, erlang:self(), Frame(Alias)}),
    %% report §8.6: a peer's answer is none the look sees coming
    entered_foreign(),
    Answer = try
                 ask_before(),
                 computed_answer(Alias, Deadline)
             after
                 left_foreign(),
                 erlang:demonitor(Alias, [flush]),
                 flushed(Alias),
                 uncalled()
             end,
    case Answer of
        {'Right', _} = Value -> Value;
        {'Left', _} = Failure -> Failure;
        {faulted, Cause, Trace, Callee} ->
            throw({ern, #fault{cause = Cause, trace = computed_trace(Trace, Site),
                               callee = Callee, peer = Peer}});
        {ended, Reason} -> {'Left', {'Other', ern_show:show(?REASON, Reason)}};
        restart -> restart_by_reference()
    end.

%% The compute's answer through the alias, which lets the caller's key go
%% with no second note, the peer having let its note go; a loss, after
%% which none comes; or the time run out, after which an answer that came
%% first is taken, and otherwise the second note sent. Report §6.9: a
%% restart asked of the caller (is_ask_current/2), which ends the compute
%% with its second note as any other end of the wait does that leaves the
%% caller's key (compute/4).
computed_answer(Alias, Deadline) ->
    receive
        {Alias, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart;
                false -> computed_answer(Alias, Deadline)
            end;
        {Alias, _, _} = Message ->
            erlang:unalias(Alias),
            answer_taken(Message);
        {'DOWN', Alias, process, _, _} ->
            closed(),
            {'Left', 'Unreachable'}
    after remaining(Deadline) ->
        case remaining(Deadline) of
            0 ->
                erlang:unalias(Alias),
                receive
                    {Alias, _, _} = Message -> answer_taken(Message)
                after 0 ->
                    uncalled(),
                    {'Left', 'Timeout'}
                end;
            _ ->
                computed_answer(Alias, Deadline)
        end
    end.

%% Report §8.7, Appendix E.21: the trace that crossed followed by the
%% caller's frame, its compute's site, which joins a run of identical lines
%% the trace ends with: a function written on the compute's line and its
%% caller have one line. A trace cut short ends with the line that counts
%% the frames it leaves out, which is no frame, and the caller's follows it.
computed_trace(Trace, Site) ->
    case lists:last([<<>> | binary:split(Trace, <<"\n">>, [global, trim_all])]) of
        Site -> Trace;
        _ -> <<Trace/binary, Site/binary, "\n">>
    end.

%% Report §8.7, Appendix E.27: the peer's answer as the caller takes it. A
%% fault crosses as the peer's #fault{}, of which the caller takes the
%% cause, the trace and the callee, each text, and only where each is
%% UTF-8, since the caller's fault is reported as text (§11.2); a failure's
%% text, `NotLoaded`'s and `Other`'s, so too, as a spawn's answer is read
%% (ern_peer:frame/2); an answer of another shape, or a fault or a failure
%% that is not text, is none a peer's runtime writes, and answers `Other`
%% with this node's reason. The answer comes through the caller's alias and
%% not through the gateway, which ends the connection of a peer whose frame
%% it cannot read.
answer_taken(Message) ->
    closed(),
    case Message of
        {_, computed, Value} ->
            {'Right', Value};
        {_, failed, 'Unreachable'} ->
            {'Left', 'Unreachable'};
        {_, failed, {Error, Text}} when Error =:= 'NotLoaded'; Error =:= 'Other' ->
            case is_text(Text) of
                true -> {'Left', {Error, Text}};
                false -> unreadable_answer()
            end;
        {_, ended, Reason} ->
            {ended, Reason};
        {_, faulted, #fault{cause = Cause, trace = Trace, callee = Callee}} ->
            case is_text(Cause) andalso is_text(Trace) andalso is_callee(Callee) of
                true -> {faulted, Cause, Trace, Callee};
                false -> unreadable_answer()
            end;
        _ ->
            unreadable_answer()
    end.

unreadable_answer() ->
    {'Left', {'Other', <<"the peer's answer could not be read">>}}.

%% Appendix E.21: a fault's callee as a peer's runtime writes it, none or
%% the callee's site, text, under the kind of what the cause says of it.
is_callee(none) -> true;
is_callee({Kind, Site}) when Kind =:= 'Faulted'; Kind =:= 'Ended' -> is_text(Site);
is_callee(_) -> false.

is_text(Text) ->
    is_binary(Text) andalso ern_fs:is_utf8(Text).

%% Report §12.6: the calling process's call over where its callee's node has
%% already let its note go: by an answer given there, by the restart it
%% told, or by the callee's end or the connection's, so that no second note
%% follows; the callee's row, which a callee's end leaves to its callers,
%% goes, and then the CALL key (uncalled/0).
closed() ->
    case erlang:get(?CALL) of
        #call{callee = Callee} -> ets:delete(?CALLEES, {Callee, erlang:self()});
        undefined -> true
    end,
    erlang:erase(?CALL).

%% What came through Reply's alias before it went, an answer, a callee's
%% word or a restart's ask, taken.
flushed(Reply) ->
    receive
        {Reply, _} -> flushed(Reply);
        {Reply, _, _} -> flushed(Reply);
        {Reply, _, _, _} -> flushed(Reply)
    after 0 ->
        ok
    end.

%% Report §6.6, §8.4: an answer in Ernest's form, or in foreign code's for a
%% Reply foreign code gave back, which the caller checks and which crosses
%% into foreign code.
-spec answer(reply(), term()) -> 'Unit'.
answer({foreign_reply, {Alias, _}, Descriptor, Bound}, Value) ->
    Alias ! {Alias, ern_boundary:expose(Descriptor, Value, Bound)},
    ?UNIT;
answer({Alias, _}, Value) when node(Alias) =:= node() ->
    Alias ! {Alias, answered, Value},
    ?UNIT;
%% report §12.6: a reply of a call from another node, whose note this node may
%% keep: an answer given here lets it go, and tells the caller so
answer({Alias, _}, Value) ->
    case dropped_note(Alias) of
        true -> Alias ! {Alias, unnoted, Value};
        false -> Alias ! {Alias, answered, Value}
    end,
    ?UNIT.

%% Report §12.1, §7.4: a system process faults the caller it answers.
-spec refuse(reply(), binary()) -> 'Unit'.
refuse({foreign_reply, Reply, _, _}, Cause) ->
    refuse(Reply, Cause);
refuse({Alias, _}, Cause) ->
    Alias ! {Alias, fault, Cause},
    ?UNIT.

%% Report §6.6, Appendix E.21: Process.fromReply, the caller's process the
%% reply carries beside its alias, or the one foreign code put in a reply it
%% made (§12.2), which is a `Process` foreign code gives (§8.4,
%% ern_boundary).
-spec reply_process(reply()) -> pid().
reply_process({foreign_reply, {_, Pid}, _, _}) -> process_of(Pid);
reply_process({_, Pid}) -> Pid.

%% Report §12.2: whether a term has a Reply's shape, an alias and a process.
-spec is_reply(term()) -> boolean().
is_reply({Alias, Pid}) -> is_reference(Alias) andalso is_pid(Pid);
is_reply(_) -> false.

%%
%% Report §6.9
%%

%% Every monitor is the reaper's: it holds the wrap and delivers the cause,
%% at once if the process is already dead. A process the runtime did not
%% start, a system process, a socket, a running program or an open file, is
%% monitored from there too, so a monitor costs no process of its own
%% (report §6.9). The monitor is made when the reaper says so, so that a
%% process killed just after it is seen to die rather than found already
%% ended. Report §6.5, §6.9: the monitor is the caller's, or that of the
%% process a process of the runtime's own acts for (current/0), which the
%% wrap delivers to and whose restart and end cancel it; the calling
%% process is told it is made.
-spec monitor(pid(), fun((term()) -> term())) -> 'Unit'.
monitor(Process, Wrap) ->
    ask_monitor(Process, #monitor{wrap = Wrap}).

%% Report §6.9: the prelude's monitorRestarts, a monitor the reaper keeps
%% marked, which a restart of the process tells as well as its end
%% (delivered_restart/2); report §8.7: a restart of a process of another
%% node too, which that node tells this one of (peer_restarted/1).
-spec monitor_restarts(pid(), fun((term()) -> term())) -> 'Unit'.
monitor_restarts(Process, Wrap) ->
    ask_monitor(Process, #monitor{wrap = Wrap, restarts = true}).

%% Report §6.9: the process monitored is the one given, whose `Down` names
%% it; report §8.4: a `Process` foreign code gives that names a check's
%% process is taken to the process behind the check as it crosses
%% (ern_boundary), so one that is a check's here was given on another node,
%% and is the check's.
ask_monitor(Process, Monitor) ->
    Ref = make_ref(),
    Reaper = launch_reaper(),
    Reaper ! {monitor, Process, current(), erlang:self(), Monitor, Ref},
    receive {Ref, monitored} -> ?UNIT end.

%% Report §6.9: the prelude's demonitor, every monitor the caller holds on
%% the process ended by the reaper, which answers once none can deliver
%% (demonitored/5); the caller is the process a process of the runtime's
%% own acts for, as at a monitor (current/0).
-spec demonitor(pid()) -> 'Unit'.
demonitor(Process) ->
    Ref = make_ref(),
    launch_reaper() ! {demonitor, Process, current(), erlang:self(), Ref},
    receive {Ref, demonitored} -> ?UNIT end.

%% Report §6.9, §8.7, §12.6: the prelude's kill. A process of this node is
%% ended by killed/2; one of another node by its own node, asked by a frame
%% to that node's gateway, which is sent as a send is and vanishes where
%% the node is out of reach, and which that node carries out as its own
%% kill (ern_peer:frame/2).
%%
%% Report §6.9, §6.5: a process of the runtime's own that kills the process
%% it acts for ends there, as that process would had it killed itself, so
%% that nothing its function does after the kill is done, a delivery's
%% message delivered among it, a checker's message sent on among it (§8.4);
%% it ends as one that returned, so that what it is linked to goes on, and
%% the recipient's end takes what it held (abandoned/1).
-spec kill(pid()) -> 'Unit'.
kill(Pid) when node(Pid) =:= node() ->
    %% report §8.2: no program can name a system process, whose reference is
    %% private to its module, so a `Process` a program gives here is a
    %% program's
    killed(Pid, {ern, killed}),
    case erlang:get(?ACTING) of
        Pid -> exit(erlang:self(), normal);
        _ -> ok
    end,
    ?UNIT;
kill(Pid) ->
    %% report §12.6: a peer's frame is carried out only for a process the
    %% runtime started (ern_peer:frame/2)
    erlang:send({ern_gateway, node(Pid)}, {ern_frame, erlang:self(), {kill, Pid}}),
    ?UNIT.

%% Report §6.9, §6.6, §8.6, §8.7: Pid, a process of this node, ended from
%% outside it, How its exit reason, or {found, Cause}, a fault the runtime
%% finds in it, whose trace is its stack as it is found (§7.3). Every end
%% the runtime gives from outside to a process that may be in a call comes
%% here but the program's end, which ends every process and the tables with
%% them: the prelude's kill and a peer's (kill/1, ern_peer:frame/2), a
%% delivery ended with its recipient (abandoned/1), an end's teller cut
%% short (cut_short/2), a compute's process its second note ends
%% (drop_note/1), a courier (ern_tty, courier_ended/1), what a refused load
%% started (kill_all/1), and a deadlock's fault or a system process's
%% given to the entry process (found_fault/2).
%%
%% A process ended so runs no `after`, so the call it waits in is ended
%% first (killing/2), by a process no process can name, and so none can
%% suspend: two processes that kill each other at once would otherwise each
%% be suspended by the other for ever, a hang the look cannot see. It is
%% the launch's killer, which carries the kills out one after another and
%% is there from the run's start, so that a full table of the host's stops
%% none of them, a program's kill that makes room and the end's among them
%% (killer/0, §12.9). Report §8.6: the kill is a source until it is done,
%% since the look sees neither the killer's work nor the end it brings.
%%
%% A process that kills itself, by the prelude's kill, waits in no call as
%% it kills, since a call's request and an adapted address's functions are
%% made before the call is noted (call/4), so it ends at once.
-spec killed(pid(), term()) -> ok.
killed(Pid, {ern, killed} = ExitReason) when Pid =:= erlang:self() ->
    exit(Pid, ExitReason),
    ok;
killed(Pid, How) ->
    %% report §6.9: a kill of a process that has ended does nothing
    case {erlang:is_process_alive(Pid), launch_field(#launch.killer, none)} of
        {false, _} ->
            ok;
        {true, none} ->
            %% no run is in progress, and so no call's records are there to
            %% drop: a spawn's answer that comes between two runs ends the
            %% process it names so (ern_peer)
            exit(Pid, How),
            ok;
        {true, Killer} ->
            Kill = make_ref(),
            source_begin(Kill),
            Killer ! {kill, Pid, How, Kill},
            ok
    end.

%% Report §6.9, §8.6, §12.9: the launch's killer, a process of the runtime's
%% own that no process can name, which carries out every kill, one after
%% another (killed/2). It is started with the run and held by the reaper,
%% so that it ends with the run (reaper_held/2). Report §8.7: it waits on no
%% peer, the host placing a call's second note however much waits for the
%% callee's node.
killer() ->
    _ = erlang:process_flag(async_dist, true),
    killer_loop().

killer_loop() ->
    receive
        {kill, Pid, How, Kill} ->
            try killing(Pid, How) after source_end(Kill) end,
            killer_loop()
    end.

%% A kill carried out: Pid suspended, so that it cannot end its call and
%% begin another meanwhile, its CALL key read, the call's records dropped
%% as its own end of the call drops them (uncalled/2), and then ended; the
%% suspension ends once the exit is on its way, which Pid takes before it
%% runs again.
%%
%% Report Appendix E.17, §6.9: an open file makes no call, and the host
%% suspends no process while it makes a read of the host's for it, which
%% may never return, so an open file is ended at once, unsuspended, and is
%% dead to every process from then on.
killing(Pid, How) ->
    case is_open_file(Pid) of
        true ->
            exit(Pid, How),
            ok;
        false ->
            suspended_kill(Pid, How)
    end.

suspended_kill(Pid, How) ->
    try erlang:suspend_process(Pid) of
        true ->
            case erlang:process_info(Pid, [{dictionary, ?CALL} | stack_asked(How)]) of
                [{_, Call} | Stack] ->
                    uncalled(Pid, Call),
                    exit(Pid, exit_reason(Pid, How, Call, Stack));
                undefined ->
                    ok
            end,
            _ = try erlang:resume_process(Pid) catch error:badarg -> false end,
            ok
    catch
        %% it had ended, or ended as it was being suspended, killed by
        %% another kill among the ways
        error:badarg -> ok;
        error:exited -> ok
    end.

stack_asked({found, _}) -> [current_stacktrace];
stack_asked(_) -> [].

exit_reason(Pid, {found, Cause}, Call, [{current_stacktrace, Stack}]) ->
    ended_with(Pid, #fault{cause = Cause, trace = called_on(trace(Stack), Call), time = now()});
exit_reason(_Pid, ExitReason, _Call, []) ->
    ExitReason.

%% Report §12.4: the trace of a fault found in a process that waits in a
%% call, a deadlock's, its first line naming the callee's spawn site after
%% it as a waiting process's line does (left_waiting_line/2), `Forgot.main:21
%% on Forgot.main:19`; as it is where the process waits in no call, or in
%% one whose callee has no site.
called_on(Trace, Call) ->
    case {waited_on(Call), binary:split(Trace, <<"\n">>)} of
        {none, _} -> Trace;
        {_, [<<>>]} -> Trace;
        {Callee, [First, Rest]} ->
            <<First/binary, " on ", (ern_show:controls(Callee, line))/binary, "\n", Rest/binary>>
    end.

-spec reason(term()) -> term().
reason(normal) -> 'Returned';
%% report §6.9, §6.6, Appendix E.17, E.18: a socket, a listener or an open
%% file the program closed returned, for a monitor and for a callForever
reason({ern, closed}) -> 'Returned';
reason({ern, killed}) -> 'Killed';
reason({ern, program_end}) -> 'ProgramEnd';
%% report §7.3, §11.2: the trace is the fault's report's, never the cause's
reason({ern, fault, Cause, _Trace}) -> {'Fault', Cause};
%% report §6.9: a monitor made after the end cannot say how it ended
reason(noproc) -> 'Unknown';
%% report §6.9, §8.7: the process's node went out of reach, and the process
%% may live on
reason(noconnection) -> 'Unreachable';
reason(Other) -> {'Fault', host_term(Other)}.

%% The reaper: spawns on request with a monitor of its own, keeps each live
%% process's row, and tells each process that monitors another how it
%% ended. Report §6.9: of a process that has ended it keeps nothing, so a
%% monitor made after the end answers Unknown, and the deliveries to it
%% end with it (abandoned/1). Report §6.5, §6.9, §8.4, §8.6, §12.6: it holds
%% the runtime's own processes, each delivery it starts, each process kept
%% for an adapted address (kept/1), each checker, which it makes
%% (started_checker/3), and each of the end's tellers (tell_all/4), linked
%% to it, so that each ends with the run as the reaper is stopped
%% (end_program/3); it traps their exits, so that one that ends otherwise
%% than it returns, killed from foreign code among the ways, ends nothing
%% but itself (held_ended/3).
%%
%% Report §8.6: it monitors the launch's Runner and ends with it, the
%% processes it holds with it, so that a launch whose runner was killed
%% before its end, as a test's harness kills one at its time limit, looks
%% at no later launch's tables.
%%
%% Report §8.7: it waits on no peer, the host placing what it sends one, a
%% monitor, a demonitor, a call's second note (left_call/1) and how a
%% compute's process ended (drop_callee_notes/2), however much waits for
%% that peer.
reaper(Runner) ->
    erlang:process_flag(trap_exit, true),
    _ = erlang:process_flag(async_dist, true),
    _ = erlang:monitor(process, Runner, [{tag, 'RUNNER_DOWN'}]),
    reaper_loop(#reaper{}).

reaper_loop(Reaper) ->
    reaper_loop(Reaper, ?LOOK_SOON).

reaper_loop(Reaper, Wait) ->
    receive
        {spawn, From, Ref, Function, Site, SpawnMonitors, Chain} ->
            reaper_loop(spawned(From, Ref, Function, Site, SpawnMonitors, Chain, Reaper));
        %% report §8.7: a peer's question, answered until the end ends the
        %% program's processes (asked_of_run/1, ended_program/0): a spawn
        %% starts where every binding its function's reach names has its
        %% value, as the code of the unit that runs it reads it
        %% (ern_code:absent_binding/2)
        {asked, From, Ref, {spawn, Function, Unit, Bindings, Site, Peer}} ->
            reaper_loop(peer_spawned(From, Ref, Unit, Bindings, Function, Site, {peer, Peer},
                                     Reaper));
        %% report §8.7: a compute starts as a spawn does, its process
        %% running the function for its caller (computing/2)
        {asked, From, Ref, {compute, Function, Unit, Bindings, Site, Peer, Caller, Alias}} ->
            reaper_loop(peer_spawned(From, Ref, Unit, Bindings, computing(Function, Alias), Site,
                                     {compute, Peer, Caller, Alias}, Reaper));
        %% report §6.9, §8.7: a restart of a process of another node,
        %% which its node tells this one, told to the restart monitors held
        %% of it here (peer_restarted/1)
        {asked, From, Ref, {restarted, Pid}} ->
            From ! {Ref, delivered_restart(Pid, Reaper)},
            reaper_loop(Reaper);
        {asked, From, Ref, {offered, Name, Hash}} ->
            From ! {Ref, offered(Name, Hash)},
            reaper_loop(Reaper);
        {adopt, Pid, Site, Owner, From, Ref} ->
            adopted(Pid, Site, Owner, From, Ref),
            reaper_loop(Reaper);
        {monitor, Pid, Caller, From, Monitor, Ref} ->
            reaper_loop(monitored(Pid, Caller, From, Monitor, Ref, Reaper));
        {demonitor, Pid, Caller, From, Ref} ->
            reaper_loop(demonitored(Pid, Caller, From, Ref, Reaper));
        {report, Pid, Site, #fault{} = Fault} ->
            case ets:lookup(?PROCESSES, Pid) of
                [#process_row{peer = Peer, expected = false, own = Own}] ->
                    report(Pid, Site, Peer, Fault, true, Own);
                [#process_row{}] -> ok;
                [] -> report(Pid, Site, none, Fault, true, none)
            end,
            reaper_loop(Reaper);
        {new_run, Pid, Ref} ->
            reaper_loop(new_run(Pid, Ref, Reaper));
        {faults, From, Ref, Address} ->
            subscribed_to_faults(From, Ref, Address),
            reaper_loop(Reaper);
        {reports_flushed, From, Ref} ->
            reports_flushed(From, Ref),
            reaper_loop(Reaper);
        {tell_restart_monitors, Pid, Ref} ->
            Pid ! {Ref, told, delivered_restart(Pid, Reaper)},
            reaper_loop(Reaper);
        {ends, Pid, Asker, Alias} ->
            reaper_loop(ends_asked(Pid, Asker, Alias, Reaper));
        {'ENDS_ASKER_DOWN', _MonitorRef, process, Asker, _ExitReason} ->
            reaper_loop(ends_dropped(Asker, Reaper));
        {end_program, From, Ref} ->
            ended_program(From, Ref);
        {'DOWN', _MonitorRef, process, Pid, ExitReason} ->
            reaper_loop(down(Pid, ExitReason, Reaper));
        %% report §8.7, Appendix E.27: an offer of a process the runtime
        %% does not watch, a foreign one, and a call's note on it end with
        %% it as any other process's do
        {watch, Pid} ->
            reaper_loop(watched(Pid, Reaper));
        %% report §8.6: the runner ended before the program's end, and the
        %% reaper ends with it (reaper/1)
        {'RUNNER_DOWN', _MonitorRef, process, _Runner, _ExitReason} ->
            exit({ern, runner_ended});
        {'ASKER_DOWN', _MonitorRef, process, Asker, ExitReason} ->
            reaper_loop(asker_ended(Asker, ExitReason, Reaper));
        {'WATCHED_DOWN', _MonitorRef, process, Pid, ExitReason} ->
            unoffered(Pid),
            drop_callee_notes(Pid, ExitReason),
            abandoned(Pid),
            reaper_loop(Reaper#reaper{watched = maps:remove(Pid, Reaper#reaper.watched)});
        %% report §8.4: a checker asked for, made here so that it is held
        %% from its start (started_checker/3)
        {checker, From, Ref, Key, Behind, Check} ->
            From ! {Ref, started_checker(Key, Behind, Check)},
            reaper_loop(Reaper);
        {'EXIT', Pid, ExitReason} ->
            reaper_loop(held_ended(Pid, ExitReason, Reaper))
    after Wait ->
        case look() of
            deadlock ->
                deadlock(),
                reaper_loop(Reaper);
            running ->
                reaper_loop(Reaper);
            delivering ->
                reaper_loop(Reaper, ?LOOK_LATER)
        end
    end.

%% A process the runtime did not start, watched from here until it ends,
%% once however many offers and notes it holds.
watched(Pid, #reaper{watched = Watched} = Reaper) when is_map_key(Pid, Watched) ->
    Reaper;
watched(Pid, #reaper{watched = Watched} = Reaper) ->
    _ = erlang:monitor(process, Pid, [{tag, 'WATCHED_DOWN'}]),
    Reaper#reaper{watched = Watched#{Pid => true}}.

%% A process spawned on request, which starts once its row is in the
%% table, since what it does first may write its row, its site
%% (initializing/1) among it. A monitor made with the spawn,
%% spawnMonitored's, stands as monitor's does.
%%
%% Its root is its spawner's, where Chain says so and the spawner is a
%% process of the runtime's or acts for one, and else itself (current/0); a
%% load's evaluator heads a chain of its own, its row marked expected and
%% the runtime's own as it is written, so that its fault is reported to no
%% one, Process.live() never lists it and Process.status knows it not
%% (evaluate/3); a peer's spawn, {peer,
%% Node}, heads a chain of its own, and its row keeps the peer's node,
%% which its fault's line names (§11.2), and so does a peer's compute,
%% {compute, Node, Caller, Alias}, whose process starts only once its note
%% names it (is_noted/2), and otherwise never runs, answered `over`.
%%
%% Report §7.4, §12.5: where the host's table of processes is full, nothing
%% is spawned, and the asker is answered `system_limit`, which faults a
%% spawner of this node (spawn_with_monitors/4) and answers a peer's spawn
%% or compute `Other` (ern_peer:spawned_here/5); the reaper lives on.
spawned(From, Ref, Function, Site, SpawnMonitors, Chain, Reaper) ->
    Started = fun() -> receive Ref -> run(Function) end end,
    try erlang:spawn_monitor(Started) of
        {Pid, _MonitorRef} -> rowed(Pid, From, Ref, Site, SpawnMonitors, Chain, Reaper)
    catch
        error:system_limit ->
            From ! {Ref, system_limit},
            Reaper
    end.

%% Report §8.7: a process a peer's spawn or compute asked for, spawned as
%% Function where every binding its function's reach names has its value,
%% as the code of the unit that runs it reads it (ern_code:absent_binding/2),
%% and else the first binding without one answered.
peer_spawned(From, Ref, Unit, Bindings, Function, Site, Chain, Reaper) ->
    case ern_code:absent_binding(Unit, Bindings) of
        none ->
            spawned(From, Ref, Function, Site, [], Chain, Reaper);
        Absent ->
            From ! {Ref, {absent, Absent}},
            Reaper
    end.

%% A process spawned on request given its row, let go where its spawn
%% stands and its chain lets it run (is_standing/3, is_noted/2); else
%% ended, as killed, before it runs, and so reported to no one, told to a
%% monitor made with the spawn as `Killed`, and dead before an end counts
%% the processes it ends (ended_program/2). A spawner of this node that
%% lives is answered its address all the same. It is monitored as the
%% spawn asked (spawned/7).
rowed(Pid, From, Ref, Site, SpawnMonitors, Chain, Reaper) ->
    {Root, Peer, Expected, Own} = case Chain of
                                      {chained, Parent} -> {root(Parent, Pid), none, false, none};
                                      root -> {Pid, none, false, none};
                                      evaluator -> {Pid, none, true, evaluator};
                                      {peer, Node} -> {Pid, Node, false, none};
                                      {compute, Node, _, _} -> {Pid, Node, false, none}
                                  end,
    ets:insert(?PROCESSES, #process_row{pid = Pid, site = Site, spawn_order = next_spawn_order(),
                                        root = Root, peer = Peer, expected = Expected,
                                        own = Own}),
    case is_standing(Chain, From, Root) andalso is_noted(Chain, Pid) of
        true ->
            Pid ! Ref,
            From ! {Ref, Pid};
        false ->
            exit(Pid, {ern, killed}),
            From ! {Ref, case Chain of
                             {compute, _, _, _} -> over;
                             _ -> Pid
                         end}
    end,
    lists:foldl(fun({Caller, Monitor}, Acc) -> monitor_asked(Pid, Caller, From, Monitor, Acc) end,
                Reaper, SpawnMonitors).

%% Report §11.2, §6.9: whether a spawn of this node stands, asked once the
%% process's row is written and before it runs. A case's end and a refused
%% load mark each root before they look for its chain (kill_started/1), so
%% that a process given a marked root never runs, and one given it before
%% the mark is found by the first look and killed: a spawn on its way as
%% the kill begins, its spawner killed or ending of itself, starts nothing.
%%
%% Nor does a spawn whose asker has ended, since no one holds the
%% process's address: a spawner killed while its spawn was on its way, the
%% asker of a chain's head or of a load's evaluator, and a delivery ended
%% with its recipient (abandoned/1), whose spawn heads a chain of its own
%% once the reaper has taken the recipient's end, which no mark reaches. A
%% peer's spawn runs on where the worker that asked has gone, as where its
%% connection was lost (Appendix E.27), and a compute where its note stands
%% (is_noted/2).
is_standing({chained, _}, From, Root) ->
    erlang:is_process_alive(From) andalso not ets:member(?LAUNCH, {chain_killed, Root});
is_standing(root, From, _) -> erlang:is_process_alive(From);
is_standing(evaluator, From, _) -> erlang:is_process_alive(From);
is_standing({peer, _}, _, _) -> true;
is_standing({compute, _, _, _}, _, _) -> true.

%% Report Appendix E.17, E.18, E.23: a listener, a socket, a running
%% program or an open file, which its system process starts, is a process
%% of the program's as one spawned is, monitored here and listed, its root
%% its owner's, the process that opened it.
adopted(Pid, Site, Owner, From, Ref) ->
    _ = erlang:monitor(process, Pid),
    ets:insert(?PROCESSES, #process_row{pid = Pid, site = Site, spawn_order = next_spawn_order(),
                                        root = root(Owner, Pid)}),
    From ! {Ref, adopted}.

%% The root of Pid, started by Parent: Parent's where the runtime started
%% or adopted Parent, and else Pid itself, the head of its chain.
root(Parent, Pid) ->
    case ets:lookup(?PROCESSES, Parent) of
        [#process_row{root = Root}] -> Root;
        [] -> Pid
    end.

%% A monitor of Pid that Caller made, From the process told it is made, a
%% process of the runtime's own where it acts for Caller (monitor/2).
monitored(Pid, Caller, From, Monitor, Ref, Reaper) ->
    Reaper1 = monitor_asked(Pid, Caller, From, Monitor, Reaper),
    From ! {Ref, monitored},
    Reaper1.

%% Report §6.9: a monitor of Pid that From asked for Caller, by monitor or
%% with a spawn, standing where the ask is live. A process asks for its
%% own, and its end comes after its ask. A process of the runtime's own
%% that acts for Caller asks for Caller's (current/0), and Caller's end or
%% restart has no order with that ask: a delivery the restart or the end
%% has ended (abandoned/1), or a Caller that has ended, asks for none;
%% otherwise Caller's restart or end, which the reaper learns of after the
%% ask, cancels the monitor as it cancels Caller's own.
%%
%% The asker is kept beside the monitor, and one that ends otherwise than
%% it returns, a delivery ended with its recipient's run among them, takes
%% the monitor with it (asker_ended/3). One that returns leaves it standing
%% as Caller's, which Caller's restart cancels: the clock and the terminal
%% take a restart, ending their deliveries to the process, before the
%% reaper takes it (fresh_run/1), so that no delivery of theirs asks for a
%% monitor once the reaper has taken it; and a delivery an end's teller
%% starts after that applies no wrap, the subscription it was to tell
%% having gone with the restart (told_run/4).
monitor_asked(Pid, Caller, Caller, Monitor, Reaper) ->
    monitor_stood(Pid, Caller, Monitor, Reaper);
monitor_asked(Pid, Caller, From, Monitor, Reaper) ->
    case erlang:is_process_alive(From) andalso erlang:is_process_alive(Caller) of
        true ->
            Reaper1 = monitor_stood(Pid, Caller, Monitor#monitor{asker = From}, Reaper),
            asked_by(From, Pid, Caller, Reaper1);
        false ->
            Reaper
    end.

%% Caller's monitor of Pid standing, beside those it made of Pid before:
%% each monitor call is one message (report §6.9). A process the runtime
%% did not start is monitored from here; report §8.6: its death would
%% deliver a message, which is a source while a monitor of it stands.
monitor_stood(Pid, Caller, Monitor, #reaper{monitors = Monitors, monitoring = Monitoring,
                                            monitor_refs = MonitorRefs} = Reaper) ->
    MonitorRefs1 = case ets:lookup(?PROCESSES, Pid) of
                       [] when not is_map_key(Pid, MonitorRefs) ->
                           source_begin(),
                           MonitorRefs#{Pid => erlang:monitor(process, Pid)};
                       _ ->
                           MonitorRefs
                   end,
    Monitors1 = case Monitors of
                    #{Pid := #{Caller := Stood} = ByCaller} ->
                        Monitors#{Pid := ByCaller#{Caller := [Monitor | Stood]}};
                    #{Pid := ByCaller} ->
                        Monitors#{Pid := ByCaller#{Caller => [Monitor]}};
                    #{} ->
                        Monitors#{Pid => #{Caller => [Monitor]}}
                end,
    Reaper#reaper{monitors = Monitors1, monitoring = added(Caller, Pid, Monitoring),
                  monitor_refs = MonitorRefs1}.

%% The asker of a monitor for Caller noted, and monitored from here until
%% it ends, once however many it asks for.
asked_by(Asker, Pid, Caller, #reaper{askers = Askers} = Reaper) ->
    Askers1 = case Askers of
                  #{Asker := {MonitorRef, Asked}} ->
                      Askers#{Asker := {MonitorRef, [{Pid, Caller} | Asked]}};
                  #{} ->
                      MonitorRef = erlang:monitor(process, Asker, [{tag, 'ASKER_DOWN'}]),
                      Askers#{Asker => {MonitorRef, [{Pid, Caller}]}}
              end,
    Reaper#reaper{askers = Askers1}.

%% Report §6.9: an asker that ended. One that returned leaves the monitors
%% it asked for standing, which are Caller's; one that ended otherwise
%% delivered nothing, and the monitors it asked for go, each that still
%% stands, as a caller's go at its end (unmonitored/4).
asker_ended(Asker, normal, #reaper{askers = Askers} = Reaper) ->
    Reaper#reaper{askers = maps:remove(Asker, Askers)};
asker_ended(Asker, _ExitReason, #reaper{askers = Askers} = Reaper) ->
    {_, Asked} = maps:get(Asker, Askers),
    lists:foldl(fun({Pid, Caller}, Acc) -> withdrawn(Pid, Caller, Asker, Acc) end,
                Reaper#reaper{askers = maps:remove(Asker, Askers)}, Asked).

%% Caller's monitors of Pid without those Asker asked for.
withdrawn(Pid, Caller, Asker, #reaper{monitors = Monitors, monitoring = Monitoring,
                                      monitor_refs = MonitorRefs} = Reaper) ->
    case Monitors of
        #{Pid := #{Caller := Stood} = ByCaller} ->
            case [Monitor || #monitor{asker = Asked} = Monitor <- Stood, Asked =/= Asker] of
                [] ->
                    {Monitors1, MonitorRefs1} = unmonitored(Caller, [Pid], Monitors, MonitorRefs),
                    Reaper#reaper{monitors = Monitors1,
                                  monitoring = forgotten(Caller, Pid, Monitoring),
                                  monitor_refs = MonitorRefs1};
                Left ->
                    Reaper#reaper{monitors = Monitors#{Pid := ByCaller#{Caller := Left}}}
            end;
        #{} ->
            Reaper
    end.

%% Report §6.9: Caller's monitors of Pid ended, its restart monitors and
%% those asked for it among them, the host's monitor of a process the
%% runtime did not start, of another node among them, demonitored where no
%% other stands; and each Down of Pid on its way to Caller ended before it
%% is placed, waited for, so that none comes after the answer, and one
%% placed already stays: but the delivery that asks, whose wrap is the
%% caller's own code at work, which places its message as it returns. A
%% process Caller does not monitor changes nothing.
demonitored(Pid, Caller, From, Ref, #reaper{monitors = Monitors, monitoring = Monitoring,
                                             monitor_refs = MonitorRefs} = Reaper) ->
    Reaper1 = case Monitors of
                  #{Pid := #{Caller := _}} ->
                      {Monitors1, MonitorRefs1} = unmonitored(Caller, [Pid], Monitors,
                                                              MonitorRefs),
                      Reaper#reaper{monitors = Monitors1,
                                    monitoring = forgotten(Caller, Pid, Monitoring),
                                    monitor_refs = MonitorRefs1};
                  #{} ->
                      Reaper
              end,
    lists:foreach(fun delivery_ended/1,
                  [Key || {_, _, _, Delivery} = Key <- deliveries({{Caller, {Pid, '_'}, '_', '_'}}),
                          Delivery =/= From]),
    From ! {Ref, demonitored},
    Reaper1.

%% Report §6.9: a restarted process's monitors and its subscriptions to
%% faults and to the program's end are canceled, with what is on its way
%% to it; the monitors of it stand, since a restart is not a death. The
%% subscriptions go before the deliveries to the process are read, so that
%% a delivery of the end's telling this read does not find finds its
%% subscription gone (told_run/4). The process is answered, and once it has
%% emptied its mailbox and ended the calls waiting on it, it asks for its
%% restart monitors to be told (tell_restart_monitors/0). A subscription to
%% the end its new run makes is a new one, which the end tells if it waits
%% (told/3).
new_run(Pid, Ref, Reaper) ->
    faults_ended(Pid),
    ets:delete(?TERMINATING, Pid),
    Reaper1 = ends_dropped(Pid, monitors_canceled(Pid, Reaper)),
    abandoned(Pid),
    Pid ! {Ref, fresh},
    Reaper1.

%% Report §6.9: each restart monitor of a process that restarts told, the
%% reason Restarted and the site the process's spawn site, as at its end,
%% and left standing, the delivery of each answered, which the process
%% asks for once its mailbox is emptied (tell_restart_monitors/0), its own
%% monitors canceled before (new_run/3); a monitor that is no restart
%% monitor is told nothing. Report §8.7: so too for a process of another
%% node, which its node tells this one of (peer_restarted/1), its site
%% empty, since a process's site is its node's record (§6.9). The answer is
%% the deliveries made, none for one a full table kept from being made,
%% whose watcher faults instead (counted_link/3).
delivered_restart(Pid, #reaper{monitors = Monitors}) ->
    case restart_monitors_of(Pid, Monitors) of
        [] ->
            [];
        RestartMonitors ->
            Site = case ets:lookup(?PROCESSES, Pid) of
                       [#process_row{site = SpawnSite}] -> SpawnSite;
                       [] -> <<>>
                   end,
            Down = {'Down', Pid, 'Restarted', Site},
            [Delivery || {Caller, Wrap} <- RestartMonitors,
                         Delivery <- [wrapped(Caller, Wrap, Down)], is_pid(Delivery)]
    end.

%% Report §6.9, §8.7: a restart of Pid, a process of another node, which
%% Pid's node tells this one by a frame (ern_peer:frame/2): each restart
%% monitor the run in progress holds of it told, as at a restart of a
%% process of this node (delivered_restart/2), and the deliveries made,
%% which the gateway's worker that reads the frame waits for in its own
%% state before it answers Pid's node, so that a wrap that does not finish
%% holds up the restart on Pid's node and no frame here, and the wait
%% needs no process; none where no run is in progress (asked_of_run/1).
%% The deliveries end at the latest with the run, or at Pid's end, a loss
%% of the peer among the ends (restarts_ended/2).
-spec peer_restarted(pid()) -> [pid()].
peer_restarted(Pid) ->
    case asked_of_run({restarted, Pid}) of
        {answered, Started} -> Started;
        none -> []
    end.

%% A caller's own monitors canceled, taken from the processes it
%% monitored: at its restart (new_run/3), and at the end of a process of
%% the runtime's own the reaper holds, a teller's (held_ended/3).
monitors_canceled(Caller, #reaper{monitors = Monitors, monitoring = Monitoring,
                                  monitor_refs = MonitorRefs} = Reaper) ->
    {Monitors1, MonitorRefs1} = unmonitored(Caller, maps:keys(maps:get(Caller, Monitoring, #{})),
                                            Monitors, MonitorRefs),
    Reaper#reaper{monitors = Monitors1, monitoring = maps:remove(Caller, Monitoring),
                  monitor_refs = MonitorRefs1}.

%% A process that ended: its deliveries of Restarted ended first
%% (restarts_ended/2), each monitor of it told, the requests of Test.ends
%% that wait for this step answered (ends_answered/3), the monitors of it,
%% and its own, gone, and the deliveries to it ended (abandoned/1).
down(Pid, ExitReason, #reaper{monitors = Monitors} = Reaper) ->
    unoffered(Pid),
    drop_callee_notes(Pid, ExitReason),
    restarts_ended(Pid, Monitors),
    Delivering = delivered_down(Pid, ExitReason, Reaper),
    abandoned(Pid),
    unmonitored_at_end(Pid, ends_answered(Pid, Delivering, Reaper)).

unmonitored_at_end(Pid, #reaper{monitors = Monitors, monitoring = Monitoring,
                                monitor_refs = MonitorRefs} = Reaper) ->
    case is_map_key(Pid, Monitors) orelse is_map_key(Pid, Monitoring)
        orelse is_map_key(Pid, MonitorRefs) of
        false ->
            %% nothing monitored it, and it monitored nothing
            Reaper;
        true ->
            Monitoring1 = lists:foldl(fun(Caller, Acc) -> forgotten(Caller, Pid, Acc) end,
                                      maps:remove(Pid, Monitoring),
                                      maps:keys(maps:get(Pid, Monitors, #{}))),
            {Monitors1, MonitorRefs1} = unmonitored(Pid, maps:keys(maps:get(Pid, Monitoring, #{})),
                                                    maps:remove(Pid, Monitors),
                                                    maps:remove(Pid, MonitorRefs)),
            Reaper#reaper{monitors = Monitors1, monitoring = Monitoring1,
                          monitor_refs = MonitorRefs1}
    end.

%% Report §6.9: "Where `p` dies while its restart waits, each delivery of
%% `Restarted` not yet placed ends with it, so no `Restarted` follows the
%% `Down` of `p`'s death"; report §8.7, *A restart*: "the node that lost
%% the connection ends its deliveries of `Restarted` for the peer's
%% processes not yet placed, as it ends the monitors they deliver for, so
%% no `Down` follows the loss's". At each end of Pid, a death on this node,
%% the end of a process of another node that the host's monitor gives and a
%% loss alike, each delivery of Restarted of Pid to a caller that holds a
%% restart monitor of it is ended, waited for, before the end's Down is
%% given. A delivery that has placed its message has placed it before the
%% end's delivery begins.
%%
%% No other delivery is ended: a monitor made after Pid's end gives the
%% reaper a second end of it while the first end's Down may still be on
%% its way, and each monitor call is one message (§6.9). A delivery's row
%% says whether its Down tells of a restart or of an end (wrapped/3).
%%
%% The rows are read for each caller as one range, the caller's deliveries
%% of Restarted of Pid (counted_link/3), so that a restart pays nothing for
%% it, the end of a process that no restart monitor stands of reads none,
%% and any other end reads its own deliveries of Restarted and no other.
%% The worker that waits for these deliveries to answer the peer
%% (peer_restarted/1) answers into nothing: its frame goes on no
%% connection, or reaches a node whose restarting process has ended, and
%% the alias it names was let go with the restart's wait.
restarts_ended(Pid, Monitors) ->
    Callers = lists:usort([Caller || {Caller, _} <- restart_monitors_of(Pid, Monitors)]),
    lists:foreach(fun delivery_ended/1,
                  [Delivery || Caller <- Callers,
                               Delivery <- deliveries({{Caller, {Pid, restarted}, '_', '_'}})]).

%% Each monitor of a process that ended told how. A process that ended
%% leaves no call: one that faulted or restarted while it waited ended its
%% call as it left the wait, one the runtime killed had it ended first
%% (killed/2), and one the host ended has it ended here (left_call/1); a
%% caller learns of a callee's end by its own monitor, and removes its own.
%% Report §6.9: the spawn site of a process the runtime did not start, or
%% of one that had ended, is not known. The row goes once the fault is
%% reported, so that the reporter reads the process's root (root_of/1),
%% `ern test`'s telling a case's processes so (§11.8). The answer is the
%% deliveries it started (ends_answered/3).
delivered_down(Pid, ExitReason, #reaper{monitors = Monitors, monitor_refs = MonitorRefs}) ->
    Started = case ets:lookup(?PROCESSES, Pid) of
                  [#process_row{site = Site} = Row] ->
                      is_host_end(ExitReason) andalso left_call(Pid),
                      died(Row, ExitReason),
                      ets:delete(?PROCESSES, Pid),
                      Down = {'Down', Pid, reason(ExitReason), Site},
                      [case Wrap of
                           {raw, Tag} -> Caller ! {Tag, Site, ExitReason};
                           _ -> wrapped(Caller, Wrap, Down)
                       end || {Caller, Wrap} <- monitors_of(Pid, Monitors)];
                  [] ->
                      Down = {'Down', Pid, reason(ExitReason), <<>>},
                      Wrapped = [wrapped(Caller, Wrap, Down)
                                 || {Caller, Wrap} <- monitors_of(Pid, Monitors)],
                      is_map_key(Pid, MonitorRefs) andalso source_end(),
                      Wrapped
              end,
    [Delivery || Delivery <- Started, is_pid(Delivery)].

%% Report Appendix E.24, §6.9: Test.ends's request, of Asker, for the
%% deliveries of the Downs Pid's end gave. One for a process the reaper
%% holds a row of, which it started or adopted, or monitors for a monitor
%% of it, waits for the step that starts every Down of that end (down/3),
%% and is answered then with the deliveries the step started
%% (ends_answered/3). One for a process it holds no row of, whose end it
%% has taken or never watched, is answered at once with that end's
%% deliveries still on their way, read across every recipient's, but those
%% of a monitor made once the process had ended (wrapped/3). Asker is
%% monitored while it waits, and its end or its restart (new_run/3) takes
%% the request with it.
ends_asked(Pid, Asker, Alias, #reaper{monitor_refs = MonitorRefs, ends = Ends} = Reaper) ->
    case ets:member(?PROCESSES, Pid) orelse is_map_key(Pid, MonitorRefs) of
        true ->
            MonitorRef = erlang:monitor(process, Asker, [{tag, 'ENDS_ASKER_DOWN'}]),
            Reaper#reaper{ends = Ends#{Pid => [{Asker, Alias, MonitorRef}
                                                | maps:get(Pid, Ends, [])]}};
        false ->
            Ended = deliveries({{'_', {Pid, ended}, '_', '_'}}),
            Alias ! {Alias, delivering, [Delivery || {_, _, _, Delivery} <- Ended]},
            Reaper
    end.

%% The requests of Test.ends that waited for the step of Pid's end
%% answered with the deliveries it started, Delivering.
ends_answered(Pid, Delivering, #reaper{ends = Ends} = Reaper) ->
    case maps:take(Pid, Ends) of
        error ->
            Reaper;
        {Asked, Ends1} ->
            lists:foreach(fun({_, Alias, MonitorRef}) ->
                              erlang:demonitor(MonitorRef, [flush]),
                              Alias ! {Alias, delivering, Delivering}
                          end, Asked),
            Reaper#reaper{ends = Ends1}
    end.

%% Asker's requests of Test.ends gone, at its end or its restart.
ends_dropped(_Asker, #reaper{ends = Ends} = Reaper) when map_size(Ends) =:= 0 ->
    Reaper;
ends_dropped(Asker, #reaper{ends = Ends} = Reaper) ->
    Kept = maps:filtermap(fun(_, Asked) ->
                              [erlang:demonitor(MonitorRef, [flush])
                               || {Of, _, MonitorRef} <- Asked, Of =:= Asker],
                              case [Ask || {Of, _, _} = Ask <- Asked, Of =/= Asker] of
                                  [] -> false;
                                  Standing -> {true, Standing}
                              end
                          end, Ends),
    Reaper#reaper{ends = Kept}.

%% Report §8.6: "Once the wait is over, and from the entry process's death
%% where no subscriber waits", a process that faults before it is ended
%% dies with the reason ProgramEnd, and its fault is not reported (§11.2);
%% while the end waits, a fault is the process's own. Whether a fault of
%% Pid is so: the entry process's own fault is its own; the runner marks
%% the wait over once the end's wait has returned (run_main/3); and a
%% subscription's row stands while its subscriber's run lives (died/2,
%% new_run/3), so that with none standing no subscriber waits.
%%
%% The process that faults asks it as it meets the fault, so that the
%% answer is the fault's moment's: a process's body (run/1), a restarting
%% process before it restarts (restarts/4), a compute's process before it
%% answers (answered_compute/2) and a resource's process at a fault sent
%% it (fault_ended/1). Report §11.2: a fault met before the entry's end is
%% reported however late the reaper learns of it, behind the entry's end
%% among them, and one the entry's end causes is met after it.
is_program_ending(Pid) ->
    case ets_lookup(?LAUNCH, entry_process) of
        [{_, Pid}] ->
            false;
        [{_, Entry}] ->
            is_wait_over() orelse
                (ets:info(?TERMINATING, size) =:= 0 andalso not erlang:is_process_alive(Entry));
        [] ->
            is_wait_over()
    end.

is_wait_over() ->
    ets_lookup(?LAUNCH, wait_over) =/= [].

%% Report §8.6, §11.2, Appendix E.28: a deadlock is the fault of a load's
%% evaluator while its caller waits for it (loading/0), whose load it
%% refuses, the load's answer its one report (spawned/7); else the entry
%% process's fault, or under `ern test` the fault of the test that runs,
%% the processes it leaves waiting kept for its report beside it
%% (left_waiting/1).
deadlock() ->
    case loading() of
        {evaluator, Evaluator} ->
            found_fault(Evaluator, <<"deadlock">>);
        none ->
            case ets:take(?LAUNCH, deadlock_victim) of
                [{_, Victim}] ->
                    ets:insert(?LAUNCH, {{left_waiting, Victim}, left_waiting_lines(Victim)}),
                    found_fault(Victim, <<"deadlock">>);
                [] ->
                    Entry = entry_process(),
                    ets:insert(?LAUNCH, {{left_waiting, Entry}, left_waiting_lines(Entry)}),
                    {Runner, Launch} = launch_runner(),
                    Runner ! {deadlock, Launch}
            end
    end.

%% Report §8.6, Appendix E.28: the evaluator of a load whose caller waits
%% for it, under its LOAD key (evaluate/3), the one spawned last where
%% several wait, so that a load called in a load's evaluation is refused
%% before the load it is called in; or none. Read once a deadlock is found,
%% from the live processes' dictionaries, so that no load writes a row for
%% it.
loading() ->
    Rows = live_rows(),
    Waited = [Evaluator || #process_row{pid = Pid} <- Rows,
                           {_, {Evaluator, _}} <- [erlang:process_info(Pid, {dictionary, ?LOAD})]],
    case lists:sort([{Order, Pid} || #process_row{pid = Pid, spawn_order = Order} <- Rows,
                                     lists:member(Pid, Waited)]) of
        [] -> none;
        Ordered -> {evaluator, element(2, lists:last(Ordered))}
    end.

%% Report §12.4, §11.2: the processes a deadlock leaves waiting but the one
%% it faults, whose trace says where it waits, and the entry process,
%% which under `ern test` is the toolchain's own and runs the tests, the
%% one faulted being a test's: a line for each group with one spawn site,
%% one waiting frame and one callee's site, with their count, ordered by
%% their sites, then by their frames and then by their callees' sites, each
%% by its name's code points and then by its line as a number (by_line/1),
%% `1 process of Mutual.main:6 waits in Mutual.firstLoop:20 on
%% Mutual.main:7`. The frame is the first of the program's in the process's
%% stack, as its trace would begin (trace/1); the callee is the one under
%% the process's CALL key, by its spawn site (waiting/1).
%%
%% The stacks and the calls are read once the look has found the deadlock,
%% while every process still waits, so that nothing is added to any
%% operation's path: who waits on whom is read here alone.
left_waiting_lines(Victim) ->
    Entry = entry_process(),
    Waiting = [{Site, Frame, Callee} || #process_row{pid = Pid, site = Site} <- live_rows(),
                                        Pid =/= Victim, Pid =/= Entry,
                                        {Frame, Callee} <- [waiting(Pid)]],
    Counted = lists:foldl(fun(Group, Acc) -> maps:update_with(Group, fun(Count) -> Count + 1 end,
                                                             1, Acc)
                          end, #{}, Waiting),
    Ordered = lists:sort(fun(Group, Other) -> by_line(Group) =< by_line(Other) end,
                         maps:keys(Counted)),
    [left_waiting_line(maps:get(Group, Counted), Group) || Group <- Ordered].

%% Report §12.4: a group of a site, a frame and a callee's site as the lines
%% are ordered by it, each by its name, whose bytes are in the order of its
%% code points, and then by its line as a number; one without a line, no
%% frame and no callee first.
by_line({Site, Frame, Callee}) ->
    {numbered(Site), numbered(Frame), numbered(Callee)}.

numbered(none) ->
    {<<>>, 0};
numbered(Text) ->
    case string:split(Text, ":", trailing) of
        [Name, Line] when Line =/= <<>> ->
            case lists:all(fun(Char) -> Char >= $0 andalso Char =< $9 end, binary_to_list(Line)) of
                true -> {Name, binary_to_integer(Line)};
                false -> {Text, 0}
            end;
        _ ->
            {Text, 0}
    end.

%% Report §12.4, §6.6, §8.6: where a waiting process waits, its frame and
%% its callee's spawn site, the stack and the CALL key read in one ask; none
%% for a frame the stack does not show, and for the callee of a process
%% that waits in a receive. A callee in a deadlock has a row, since a call
%% to a process with none is one that may deliver (calling_the_foreign/1).
%% Report §11.2: the shell's interrupt reads it too (ern_shell:waiting/1).
-spec waiting(pid()) -> {binary() | none, binary() | none}.
waiting(Pid) ->
    case erlang:process_info(Pid, [current_stacktrace, {dictionary, ?CALL}]) of
        [{current_stacktrace, Stack}, {_, Call}] ->
            {waiting_frame(Stack), waited_on(Call)};
        undefined ->
            {none, none}
    end.

waiting_frame(Stack) ->
    case binary:split(trace(Stack), <<"\n">>) of
        [<<>> | _] -> none;
        [Frame | _] -> Frame
    end.

waited_on(undefined) ->
    none;
waited_on(#call{callee = Callee}) ->
    case callee_site(Callee) of
        <<>> -> none;
        Site -> Site
    end.

left_waiting_line(Count, {Site, Frame, Callee}) ->
    Waits = case Count of
                1 -> [<<"1 process of ">>, Site, <<" waits">>];
                _ -> [integer_to_binary(Count), <<" processes of ">>, Site, <<" wait">>]
            end,
    In = case Frame of
             none -> [];
             _ -> [<<" in ">>, Frame]
         end,
    On = case Callee of
             none -> [];
             _ -> [<<" on ">>, Callee]
         end,
    ern_show:controls(iolist_to_binary([Waits, In, On]), line).

%% Report §12.4, §11.2: the lines of the processes the deadlock that faulted
%% Pid left waiting, taken, which its report writes beneath its trace; none
%% for any other fault.
-spec left_waiting(pid()) -> [binary()].
left_waiting(Pid) ->
    try ets:take(?LAUNCH, {left_waiting, Pid}) of
        [{_, Lines}] -> Lines;
        [] -> []
    catch error:badarg ->
        []
    end.

%% Appendix E.22: the spawn order of the next process the reaper starts or
%% adopts, which grows with each, so that processes are in the order they
%% were spawned.
next_spawn_order() ->
    erlang:unique_integer([monotonic, positive]).

%% Report §8.6: the program's end ends every process the runtime started.
%% The reaper spawns each, so it ends them: every one it has spawned, and
%% none after, since a spawn it is asked for then was asked by a process
%% that is itself ending. It answers with how many lived to be ended, which
%% `--verbose` says (§11.2), and then only a peer's question, that the
%% program has ended (ended_program/0), until it is stopped, or its runner
%% ends (reaper/1).
%%
%% Report §8.7: the launch's row that the program has ended is written
%% before the first process is ended, so that whoever sees a death finds it
%% (is_program_live/0).
ended_program(From, Ref) ->
    true = ets:insert(?LAUNCH, {program_ended}),
    Ended = [Pid || #process_row{pid = Pid} <- live_rows()],
    Living = length([Pid || Pid <- Ended, erlang:is_process_alive(Pid)]),
    lists:foreach(fun(Pid) -> exit(Pid, {ern, program_end}) end, Ended),
    %% report §8.6, §8.7: the end waits for the deaths of every process
    %% but those that trap exits, the runtime's own resources, so that no
    %% process of this launch faults, restarts or reports into the next
    %% one; a death is the host's word that the process is gone, which
    %% comes before its exit has placed the rest of a message or its Downs
    %% for other nodes, so on a node the end waits for no send, and what is
    %% not placed when the node tells its peers it ends may be dropped
    %% (ern_carrier:depart/0)
    wait_for_ends(maps:from_keys([Pid || Pid <- Ended, not traps_exits(Pid)], true)),
    From ! {Ref, ended, Living},
    ended_program().

traps_exits(Pid) ->
    erlang:process_info(Pid, trap_exit) =:= {trap_exit, true}.

%% The deaths of the processes still waited for, each a Down the reaper's
%% monitor gives, in the order they come: a compute's told to its caller
%% (Appendix E.27). A process already dead has its Down in the mailbox or on
%% its way.
wait_for_ends(Waiting) when map_size(Waiting) =:= 0 ->
    ok;
wait_for_ends(Waiting) ->
    receive
        {'DOWN', _, process, Pid, ExitReason} when is_map_key(Pid, Waiting) ->
            drop_callee_notes(Pid, ExitReason),
            wait_for_ends(maps:remove(Pid, Waiting))
    end.

%% Report §8.7: a peer's question that comes once the program's processes
%% have been ended, or that waited for their deaths, is answered that the
%% program has ended, so that its asker waits for no flush (asked_of_run/1);
%% anything else is dropped.
ended_program() ->
    receive
        {'RUNNER_DOWN', _MonitorRef, process, _Runner, _ExitReason} -> exit({ern, runner_ended});
        {asked, From, Ref, _Question} -> From ! {program_ended, Ref}, ended_program();
        _ -> ended_program()
    end.

%% Sets, a map to sets, each a map to true, with Value put in Key's set:
%% a process a caller monitors, among the processes it monitors; the
%% clock's alarm, among its recipient's.
added(Key, Value, Sets) ->
    case Sets of
        #{Key := Set} -> Sets#{Key := Set#{Value => true}};
        #{} -> Sets#{Key => #{Value => true}}
    end.

%% Sets, with Gone taken from Key's set, and Key gone with the set's last:
%% a process that ended, from the processes its caller monitors; the
%% clock's alarm that fired or was canceled, from its recipient's.
forgotten(Key, Gone, Sets) ->
    case Sets of
        #{Key := #{Gone := _} = Set} when map_size(Set) =:= 1 -> maps:remove(Key, Sets);
        #{Key := Set} -> Sets#{Key := maps:remove(Gone, Set)};
        #{} -> Sets
    end.

%% The monitors of Pid, each {Caller, Wrap}.
monitors_of(Pid, Monitors) ->
    [{Caller, Wrap} || Caller := Stood <- maps:get(Pid, Monitors, #{}),
                       #monitor{wrap = Wrap} <- Stood].

%% The restart monitors of Pid, each {Caller, Wrap}.
restart_monitors_of(Pid, Monitors) ->
    [{Caller, Wrap} || Caller := Stood <- maps:get(Pid, Monitors, #{}),
                       #monitor{wrap = Wrap, restarts = true} <- Stood].

%% The monitors of a caller that died, taken from the processes it
%% monitored. A process the runtime did not start that no monitor stands of
%% any longer is no longer monitored, and no longer a source (report
%% §8.6).
unmonitored(_Caller, [], Monitors, MonitorRefs) ->
    {Monitors, MonitorRefs};
unmonitored(Caller, [Pid | Rest], Monitors, MonitorRefs) ->
    Left = maps:remove(Caller, maps:get(Pid, Monitors, #{})),
    case map_size(Left) of
        0 when is_map_key(Pid, MonitorRefs) ->
            erlang:demonitor(maps:get(Pid, MonitorRefs), [flush]),
            source_end(),
            unmonitored(Caller, Rest, maps:remove(Pid, Monitors), maps:remove(Pid, MonitorRefs));
        0 ->
            unmonitored(Caller, Rest, maps:remove(Pid, Monitors), MonitorRefs);
        _ ->
            unmonitored(Caller, Rest, Monitors#{Pid => Left}, MonitorRefs)
    end.

%% Report §6.9, §6.5: a monitor's wrap is applied as `adapted`'s function is, a
%% fault in it being the fault of the process it delivers to, and in a
%% process of its own, so that a wrap that does not finish holds up no
%% other delivery. The message counts as a source until it is delivered
%% (§8.6). Linked, so that one that never finishes ends with the program.
%% Its row names the process the Down is of, and whether it tells of a
%% restart or of an end (counted_link/3).
wrapped(Caller, Wrap, {'Down', Pid, Reason, _} = Down) ->
    Of = case Reason of
             'Restarted' -> {Pid, restarted};
             'Unknown' -> {Pid, unknown};
             _ -> {Pid, ended}
         end,
    counted_link(Caller, fun() -> deliver(adapted(Caller, Wrap), Down) end, Of).

%% Report §8.6: a process that will deliver a message to the process behind
%% Address, counted as a source from before it starts until its work is done,
%% and linked, so that one that never finishes ends with the process that
%% started it, the reaper, the clock or the end's teller, each of which
%% traps its exit (reaper/1, clock/1, tell/4), and the first two of which
%% live the run long. Report §6.9: it acts for its recipient (acting_for/1),
%% so that what the function it applies opens, spawns or asks of the
%% runtime is the recipient's, and Process.current there is the recipient.
%%
%% The delivery is noted against its recipient and the process that
%% started it, and ended when the recipient restarts or ends (abandoned/1);
%% one whose recipient has ended already, an alarm's that fires after its
%% process's end among them, ends before it starts with every delivery to
%% that recipient, the row written first, so that an end the reaper learns
%% of after the look finds it.
%%
%% Its row's key is the recipient, Of, the starter and the delivery. A
%% delivery of a Down has for Of the process that ended or restarted and
%% which of the two, `{Pid, ended}` or `{Pid, restarted}`, or `{Pid,
%% unknown}` for the Down of a monitor made once the process had ended,
%% which tells of no end it saw, and any other none, so that the ordered
%% table reads as one range a recipient's deliveries (abandoned/1), its
%% Downs of one process (demonitored/5) and its Restarted of one process
%% (restarts_ended/2), and Test.ends reads an end's (ends_asked/4).
%%
%% Report §7.3, §7.4, §12.5: where the host's table of processes is full,
%% the delivery cannot be made, and the fault is met on the message's way:
%% the recipient faults with the host's class and reason,
%% `Fault("error:system_limit")`, where it meets the fault, as at a fault
%% in an adapted address's function (§6.3, §6.5), its starter living on.
%% The delivery is then none.
counted_link(Address, Work) ->
    counted_link(Address, Work, none).

counted_link(Address, Work, Of) ->
    Recipient = process_of(Address),
    Starter = erlang:self(),
    try erlang:spawn_link(fun() ->
                              acting_for(Recipient),
                              receive go -> Work(), delivered(Recipient, Of, Starter) end
                          end) of
        Pid ->
            try ets:insert(?DELIVERIES, {{Recipient, Of, Starter, Pid}}) catch _:_ -> true end,
            source_begin(Pid),
            case node(Recipient) =:= node() andalso not erlang:is_process_alive(Recipient) of
                true -> abandoned(Recipient);
                false -> Pid ! go
            end,
            Pid
    catch
        error:system_limit:Stack ->
            sent({fault, Recipient, met(error, system_limit, Stack)}),
            none
    end.

delivered(Recipient, Of, Starter) ->
    try ets:delete(?DELIVERIES, {Recipient, Of, Starter, erlang:self()}) catch _:_ -> true end,
    source_end().

%% Report §8.6: a process of the runtime's own that the calling process
%% holds, ended, and whether it was a delivery that delivered nothing. One
%% that returned, a delivery done, a process kept for an address told to
%% stop or a teller with its word, has taken its own rows. One that ended
%% otherwise, killed from foreign code, delivered nothing: it is no source
%% any more, and its row of deliveries goes. The row is found by a read of
%% the deliveries on their way, which an end of this kind alone pays; one a
%% delivery's recipient ended, or a restart of it, has had its rows taken
%% already (abandoned/1), and one that is no delivery has none, which its
%% source's row says.
%%
%% Report §6.6, §8.7: a call its function was making where the host ended
%% it goes with it, as a call of a program's process the host ends does
%% (left_call/1); one the runtime ended, a delivery ended with its
%% recipient among them, had its call dropped first (killed/2).
undelivered(_Pid, normal) ->
    false;
undelivered(Pid, ExitReason) ->
    is_host_end(ExitReason) andalso left_call(Pid),
    try ets:take(?HELD, {source, Pid}) of
        [] ->
            false;
        _ ->
            ets:match_delete(?DELIVERIES, {{'_', '_', erlang:self(), Pid}}),
            true
    catch _:_ ->
        false
    end.

%% Report §6.9, §8.6: a process of the runtime's own the reaper holds that
%% ended (reaper_held/2, started_checker/3): what it delivered nothing of is
%% no source any more (undelivered/2), the deliveries to it end with it, a
%% checker's rows go (unchecked/1, §8.4), and the monitors it made go, as a
%% caller's go at its end, a teller's of its subscriber. A call it was
%% making the runtime ended as it killed it (killed/2), or ends here where
%% the host ended it (undelivered/2).
%%
%% Report §6.5, Appendix E.21, E.23: a subscription to faults or to the
%% program's end it holds ends with it, as a process's ends at its end
%% (died/2): a process kept for an adapted address whose target is on
%% another node, or a checker in its place, acts for none, and what its
%% function asks for is its own. Any other holds none, and pays a lookup in
%% each table.
held_ended(Pid, ExitReason, Reaper) ->
    _ = undelivered(Pid, ExitReason),
    abandoned(Pid),
    _ = unchecked(Pid),
    faults_ended(Pid),
    %% the table is gone once the program has ended (report §8.6)
    _ = try ets:delete(?TERMINATING, Pid) catch error:badarg -> true end,
    monitors_canceled(Pid, Reaper).

%% Report §6.9: every delivery to Recipient, whichever process started it,
%% the reaper, the clock or one of the end's tellers, ended, each waited
%% for: once Recipient has ended, since a delivery to a process that has
%% ended ends with it, one whose wrap does not finish among them, and when
%% it restarts, so that none reaches the new run. The reaper ends them where
%% it learns of an end, of a process it started, adopted, monitors or
%% watches, or holds, and where it is asked at a restart (new_run/3); the
%% clock ends them too where it is asked, so that a delivery it started as
%% the reaper was asked is ended (alarms_canceled/2). A process kept for an
%% adapted address (kept/1) is no delivery to its target, and runs on.
%%
%% The deliveries' rows are read by their key's prefix, the recipient,
%% which the ordered table reads as one range, and each delivery's rows are
%% taken first, so that the process that started it, told of its end, finds
%% none to take (undelivered/2); it is unlinked first where this process
%% started it, so that it is told nothing. Report §6.6: a call the
%% delivery's function was making ends with it, as a killed process's does
%% (killed/2).
abandoned(Recipient) ->
    lists:foreach(fun delivery_ended/1, deliveries({{Recipient, '_', '_', '_'}})).

%% The keys of the deliveries whose rows match Pattern, which names their
%% recipient, and Of where it names one, so that the ordered table reads
%% them as one range (counted_link/3).
deliveries(Pattern) ->
    try ets:select(?DELIVERIES, [{Pattern, [], [{element, 1, '$_'}]}])
    catch _:_ -> []
    end.

%% A delivery ended and waited for, its rows taken first, by the runtime's
%% kill, which drops the call it was making (killed/2), so that the process
%% that started it, told of the end, reads no call of it (undelivered/2).
delivery_ended({_, _, Starter, Pid} = Delivery) ->
    try
        ets:delete(?DELIVERIES, Delivery),
        ets:delete(?HELD, {source, Pid})
    catch _:_ ->
        true
    end,
    MonitorRef = erlang:monitor(process, Pid),
    Starter =:= erlang:self() andalso erlang:unlink(Pid),
    killed(Pid, {ern, killed}),
    receive {'DOWN', MonitorRef, process, Pid, _} -> ok end.

%% Report §11.2: the shell writes, before it ends, every fault reported to
%% it until then, which its subscription's courier carries to it
%% (report/6), and every other message a delivery of the runtime's own
%% carries. The calling process waits until each delivery to it on its
%% way as the wait begins has ended, each its rows name then monitored and
%% its end waited for, and until its courier has delivered what it was
%% given by then (waited_reports/0).
%%
%% A delivery and a courier send their message before they answer or end,
%% so that every message they carried
%% is in the caller's mailbox when the wait returns (§6.4). What is on its
%% way after the wait began is not waited for, so that a process faulting
%% again and again as the shell ends, under `restarting(Unlimited, f)`,
%% does not hold up its end.
%% Report §8.6: the caller waits on what the look cannot see deliver, a
%% process of the runtime's own, and is marked so (entered_foreign/0).
-spec wait_for_deliveries() -> ok.
wait_for_deliveries() ->
    entered_foreign(),
    try
        waited_deliveries(deliveries({{erlang:self(), '_', '_', '_'}})),
        waited_reports()
    after
        left_foreign()
    end.

%% The reports of the caller's subscription to faults the reaper had given
%% its courier as the wait began, delivered: the courier answers once it
%% has delivered them, and its end, the program's, ends the wait too.
waited_reports() ->
    Ref = make_ref(),
    launch_reaper() ! {reports_flushed, erlang:self(), Ref},
    receive
        {Ref, none} ->
            ok;
        {Ref, {flushing, Courier}} ->
            MonitorRef = erlang:monitor(process, Courier),
            receive
                {Ref, flushed} -> erlang:demonitor(MonitorRef, [flush]), ok;
                {'DOWN', MonitorRef, process, Courier, _} -> ok
            end
    end.

waited_deliveries(Deliveries) ->
    lists:foreach(fun({_, _, _, Pid}) ->
                      MonitorRef = erlang:monitor(process, Pid),
                      receive {'DOWN', MonitorRef, process, Pid, _} -> ok end
                  end, Deliveries).

%% Report §11.2, §6.9: the live processes Root started, directly or through
%% one it started, whether that one lives or not, each with its spawn site,
%% in the order they were spawned: those whose root is Root, which a
%% refused load and a case's end kill (kill_started/1). Root itself is not
%% among them.
-spec started_by(pid()) -> [{pid(), binary()}].
started_by(Root) ->
    Rows = try ets:match_object(?PROCESSES, #process_row{root = Root, _ = '_'})
           catch error:badarg -> []
           end,
    [{Pid, Site} || {_, Pid, Site} <- lists:sort([{Order, Pid, Site}
                                                  || #process_row{pid = Pid, site = Site,
                                                                  spawn_order = Order} <- Rows]),
                    Pid =/= Root, erlang:is_process_alive(Pid)].

%% Report §11.2, §6.9, Appendix E.28: the processes each of Roots started,
%% directly or through one it started (started_by/1), killed and waited for,
%% each root's in the order they were spawned, and their spawn sites; asked
%% again once they have ended, until none is left. A refused load undoes
%% what its evaluators started so (withdraw_load/2), and `ern test` what a
%% case started as the case's process ends (ern_cli:run_test/3).
%%
%% Each root is marked first, for the launch's life, so that a spawn the
%% reaper takes once the mark is written, which a look may miss, is ended
%% before it runs, whoever asked for it, and every process given the root
%% before is found by the first look (is_standing/3).
-spec kill_started([pid()]) -> [binary()].
kill_started(Roots) ->
    try ets:insert(?LAUNCH, [{{chain_killed, Root}} || Root <- Roots])
    catch error:badarg -> true
    end,
    started_killed(Roots).

started_killed(Roots) ->
    case [Process || Root <- Roots, Process <- started_by(Root)] of
        [] ->
            [];
        Started ->
            kill_all([Pid || {Pid, _} <- Started]),
            [Site || {_, Site} <- Started] ++ started_killed(Roots)
    end.

%% Report §6.9: each process killed, and waited for, so that a refused
%% load answers, and a case has ended, once what it killed has ended
%% (§11.2).
-spec kill_all([pid()]) -> ok.
kill_all(Pids) ->
    MonitorRefs = [erlang:monitor(process, Pid) || Pid <- Pids],
    lists:foreach(fun(Pid) -> killed(Pid, {ern, killed}) end, Pids),
    lists:foreach(fun(MonitorRef) -> receive {'DOWN', MonitorRef, process, _, _} -> ok end end,
                  MonitorRefs).

%% Appendix E.21: Process.live, the live processes the runtime started or
%% adopted, the system processes excepted, which are the runtime's. Report
%% §11.2: each session's own processes are left out, those marked so
%% (own/1), and Appendix E.28: so is every load's evaluator, the runtime's
%% own, marked as it is spawned (spawned/7). A row stands until the reaper
%% has taken its process's end, so a process that has ended is left out by
%% the host's answer, read as the rows are.
-spec processes() -> [pid()].
processes() ->
    Rows = try ets:select(?PROCESSES, [{#process_row{pid = '$1', own = none, _ = '_'}, [],
                                        ['$1']}])
           catch error:badarg -> []
           end,
    [Pid || Pid <- Rows, erlang:is_process_alive(Pid)].

%% Report §11.2, Appendix E.21: each of Processes marked as a session's
%% own, a process of the shell's own, the session, its reader, its screen
%% and its local half, which Process.live() leaves out until it ends, its
%% row going with it; one the runtime did not start has no row to mark, and
%% is never listed.
-spec own([pid()]) -> 'Unit'.
own(Processes) ->
    lists:foreach(fun(Pid) ->
                      _ = ets:update_element(?PROCESSES, Pid, {#process_row.own, session})
                  end, Processes),
    ?UNIT.

%% Report §11.2, Appendix E.21, E.23: the process of an input, marked as a
%% session's own, which Process.live() leaves out, and as one a session
%% started, whose Os.exit faults it (exit_program/1).
-spec own_input(pid()) -> 'Unit'.
own_input(Pid) ->
    _ = ets:update_element(?PROCESSES, Pid, {#process_row.own, input}),
    ?UNIT.

%% Report §11.2, Appendix E.23: whether Pid is a process of the shell's own,
%% a session's own process (own/1) on the shell's own node, whose Os.exit
%% ends the shell. One of a session attached from another node stands in
%% the chain its root heads, which that node's spawn started (rowed/7):
%% from the node it attached to it faults as a process the session started
%% does, its screen read (exit_program/1).
is_shells_own(Pid) ->
    case ets_lookup(?PROCESSES, Pid) of
        [#process_row{own = session, root = Root}] ->
            case ets_lookup(?PROCESSES, Root) of
                [#process_row{peer = Peer}] -> Peer =:= none;
                [] -> true
            end;
        _ ->
            false
    end.

%% Report §12.1, §11.2: the screen of a session's root on a node a shell
%% is attached to, its row written, so that what a process of the root's
%% chain sends standard output or standard error goes through Sink, and
%% that process is kept from the terminal and standard input and faulted
%% by Os.exit as in any shell: the session writes the row of its own root,
%% which its inputs are chained to, and an evaluator started in a chain
%% with a screen writes its own (evaluate/3); the session drops them all
%% as it detaches (drop_screens/1).
-spec screen(pid(), fun((binary()) -> term())) -> 'Unit'.
screen(Root, Sink) ->
    true = ets:insert(?SCREENS, {Root, Sink}),
    ?UNIT.

%% Report §12.1, §11.2: a root's screen dropped, so that its chain writes to
%% the node's own standard output and standard error from then on: an
%% evaluator's once its load is withdrawn, which killed what it started
%% (withdraw_load/2).
drop_screen(Root) ->
    try ets:delete(?SCREENS, Root) catch error:badarg -> true end,
    ok.

%% Report §12.1, §11.2: every row of a session's screen dropped as it
%% detaches, each root's whose writes go through Sink: its own root's and
%% each of its evaluators', those of the loads its inputs called among
%% them, so that what they started writes to the node's own standard output
%% and standard error from then on. The table holds a row for each root a
%% session heads, few, read here once at a detach.
-spec drop_screens(fun((binary()) -> term())) -> 'Unit'.
drop_screens(Sink) ->
    true = ets:match_delete(?SCREENS, {'_', Sink}),
    ?UNIT.

%% Report §12.1, §11.2: the sink of the session's screen whose root heads
%% the chain of Pid, or none for a process of no session's: two lookups,
%% the process's row and its root's screen.
screen_of(Pid) ->
    root_screen(root_of(Pid)).

%% The sink of Root's screen, or none for no root or a root of no session's.
root_screen(none) ->
    none;
root_screen(Root) ->
    try ets:lookup(?SCREENS, Root) of
        [{_, Sink}] -> Sink;
        [] -> none
    catch
        error:badarg -> none
    end.

%% Report §11.2, §6.9: the process at the head of Pid's spawn chain, or
%% none for a process the runtime did not start: the shell's front end
%% finds the session a process of it acts in by this.
-spec root_of(pid()) -> pid() | none.
root_of(Pid) ->
    try ets:lookup_element(?PROCESSES, Pid, #process_row.root, none)
    catch error:badarg -> none
    end.

%% Report Appendix E.24: what the caller's chain writes taken from now on by
%% a collector, a process of the runtime's own and of no chain's, so that no
%% kill of the chain's ends it before its capture does. The collector
%% watches the caller, and where the caller ends or restarts before its
%% capture ends, it lets the chain's writes go and writes what it took where
%% it would have gone: through the streams again as the head of the
%% chain's, which the chain's earlier capture or its session's screen then
%% takes. The run's end waits for the collector (wait_for_collectors/0), so
%% that what it writes back is not lost to the streams' stop.
-spec capture_writes() -> {'Writes', pid()}.
capture_writes() ->
    Caller = erlang:self(),
    Key = {chain_head(Caller), erlang:unique_integer([monotonic])},
    Collector = erlang:spawn(fun() -> collect(erlang:monitor(process, Caller), Key, []) end),
    true = ets:insert(?COLLECTORS, {Collector}),
    true = ets:insert(?CAPTURES, {Key, Collector, Caller}),
    {'Writes', Collector}.

%% Report Appendix E.24: the capture ended, and what its collector took, by
%% stream, in the order it was written. Report §7.4: a collector that has
%% ended without answering, which foreign code can kill, is the runtime's
%% own failure, which faults the caller.
-spec captured({'Writes', pid()}) -> {'Captured', binary(), binary()}.
captured({'Writes', Collector}) ->
    Alias = erlang:monitor(process, Collector, [{alias, demonitor}]),
    Collector ! {collect, Alias},
    receive
        {Alias, Captured} ->
            erlang:demonitor(Alias, [flush]),
            Captured;
        {'DOWN', Alias, process, _, _} ->
            fault(<<"the capture's collector has ended">>)
    end.

%% Report Appendix E.1, E.24, §11.2: what a line of `Io.log` begins with:
%% the time now where the job's own lines carry one and no capture of the
%% caller's chain runs, and nothing otherwise, so that a captured line is
%% one text wherever standard error goes. The caller is the process its
%% write's reply names (current/0), whose chain the stream reads.
%%
%% The check is made here and the stream finds the capture again as it
%% writes (is_taken/3). For the caller that began the capture the two
%% agree: the capture ends by the caller's own act, or at its end or
%% restart, after which the line goes where it would have gone as the
%% capture took it; for another process of the chain, a capture begun or
%% ended between them is a race of which capture takes the line anyway.
-spec log_stamp() -> binary().
log_stamp() ->
    Stamped = ern_job_line:is_stamped() andalso capture_of(chain_head(current())) =:= none,
    iolist_to_binary(ern_job_line:stamp(Stamped)).

collect(Monitor, Key, Taken) ->
    receive
        {written, Alias, Name, Bytes} ->
            Alias ! {Alias, taken},
            collect(Monitor, Key, [{Name, Bytes} | Taken]);
        {collect, Alias} ->
            true = ets:delete(?CAPTURES, Key),
            Alias ! {Alias, {'Captured', taken(stdout, Taken), taken(stderr, Taken)}},
            true = ets:delete(?COLLECTORS, erlang:self());
        {'DOWN', Monitor, process, _, _} ->
            uncollected(Key, Taken);
        %% report §6.9: the caller restarts, which ends the captures its run
        %% began as its end does (captures_ended/1)
        restarted ->
            uncollected(Key, Taken);
        %% report §8.6: the run ends, which stops its streams once every
        %% collector has ended (wait_for_collectors/0)
        ending ->
            uncollected(Key, Taken)
    end.

%% The chain's writes let go, and what the collector took, which no capture
%% collected, written where it would have gone, the collector's last act.
uncollected({Head, _} = Key, Taken) ->
    true = ets:delete(?CAPTURES, Key),
    written_back(Head, lists:reverse(Taken)),
    true = ets:delete(?COLLECTORS, erlang:self()).

%% Report Appendix E.24, §6.9: a restart of a capture's caller ends the
%% captures its run began, those begun after Begun, as the caller's end
%% does: the fault, or the ask, that restarts the run has left each before
%% it could collect what it took. A capture begun before the run, around a
%% restarting function the caller calls, stands. Each collector is told,
%% the one begun last first, so that what it took is written into the
%% capture begun before it, and waited for, so that the old run's writes
%% come before the new run's.
captures_ended(Begun) ->
    Self = erlang:self(),
    Head = chain_head(Self),
    Ended = [{{{Head, '$2'}, '$1', Self}, [{'>', '$2', Begun}], ['$1']}],
    Collectors = try ets:select(?CAPTURES, Ended)
                 catch error:badarg -> []
                 end,
    lists:foreach(fun(Collector) ->
                      MonitorRef = erlang:monitor(process, Collector),
                      Collector ! restarted,
                      receive {'DOWN', MonitorRef, process, _, _} -> ok end
                  end, lists:reverse(Collectors)).

taken(Name, Taken) ->
    iolist_to_binary(lists:reverse([Bytes || {Stream, Bytes} <- Taken, Stream =:= Name])).

%% What a collector took written again, each piece answered before the
%% next goes; a write a stream gave it meanwhile, which it began before
%% the capture ended, is taken and written after them, since the stream
%% waits on the collector as the collector waits on the stream. A stream
%% whose process has ended takes nothing more, and the rest goes with it,
%% so that the run's end, which waits for the collector, is not held
%% (sink_flushed/1).
written_back(_Head, []) ->
    ok;
written_back(Head, [{Name, Bytes} | Rest]) ->
    Stream = system_process(Name),
    Alias = erlang:monitor(process, Stream, [{alias, demonitor}]),
    Stream ! {'Write', Bytes, {Alias, Head}},
    written_back(Head, Alias, Rest).

written_back(Head, Alias, Rest) ->
    receive
        {Alias, answered, _} ->
            erlang:demonitor(Alias, [flush]),
            written_back(Head, Rest);
        {'DOWN', Alias, process, _, _} ->
            ok;
        {written, Taker, Name, Bytes} ->
            Taker ! {Taker, taken},
            written_back(Head, Alias, Rest ++ [{Name, Bytes}])
    end.

%% Report Appendix E.24: the row of the last capture that runs of the chain
%% Head heads, or none: the chain's keys sort before {Head, []}, since a
%% number sorts before a list, the last just before it. A row its collector
%% deleted between the two reads leaves the one before it the last.
capture_of(Head) ->
    try ets:prev(?CAPTURES, {Head, []}) of
        {Head, _} = Key ->
            case ets:lookup(?CAPTURES, Key) of
                [Capture] -> Capture;
                [] -> capture_of(Head)
            end;
        _ ->
            none
    catch
        error:badarg -> none
    end.

%% The head of Pid's chain, or Pid where the runtime did not start it.
chain_head(Pid) ->
    chain_head(Pid, root_of(Pid)).

%% The same, of Pid whose root is Root.
chain_head(Pid, none) -> Pid;
chain_head(_Pid, Root) -> Root.

%% Report Appendix E.24: Test.reaches's trace of Pids begun, by a tracer,
%% a process of the runtime's own and of no chain's, as a capture's
%% collector is (capture_writes/0), so that the host's trace messages
%% reach no process of the program's. It keeps the moment the milliseconds
%% end; the caller keeps the moment of its call, which Process.status
%% gives while it waits (next_answer/1). The tracer ends with the call
%% (tracing_ended/1), where the caller ends, and where the caller restarts
%% the run that began it (tracers_ended/1), which reads it in the caller's
%% own dictionary by the order it began in.
-spec tracing_begun([pid()], integer()) -> {'Tracing', {pid(), integer()}}.
tracing_begun(Pids, Ms) ->
    Since = monotonic(),
    Caller = erlang:self(),
    Tracer = erlang:spawn(fun() -> tracer(Caller, Pids, deadline(Since, Ms)) end),
    _ = erlang:put(?TRACERS, [{erlang:unique_integer([monotonic]), Tracer} | tracers()]),
    {'Tracing', {Tracer, Since}}.

%% Report Appendix E.24: the tracer's next answer: the statuses of the
%% processes in their list's order, read at once for the first ask and
%% then once a run of one of them may have changed them; `NoStatus` where
%% one has no status; or `TimeOver` once the milliseconds have passed. The
%% wait is marked as a wait on a peer is, so that Process.status reads it
%% as Calling with no callee and a limit since the call (peer_wait/1),
%% and holds TIMED for the look (timed/0), the tracer keeping its time.
%%
%% Report §10, §12.9, §6.9: it waits as a call's wait does, reading none
%% of the messages in the caller's mailbox: every clause carries the alias
%% of its monitor of the tracer, made here, through which a restart's ask
%% reaches it too (ask_restart/1), and an ask counted before is taken
%% (ask_before/0). Report §7.4: a tracer that ended without answering,
%% which foreign code can kill, is the runtime's own failure, which faults
%% the caller.
-spec next_answer({'Tracing', {pid(), integer()}}) ->
          {'Read', [status()]} | 'NoStatus' | 'TimeOver'.
next_answer({'Tracing', {Tracer, Since}}) ->
    Alias = erlang:monitor(process, Tracer, [{alias, demonitor}]),
    Tracer ! {next, Alias},
    _ = erlang:put(?ASK_ALIAS, Alias),
    peer_wait(Since),
    timed(),
    try
        ask_before(),
        tracer_answer(Alias)
    after
        untimed(),
        peer_waited(),
        erlang:erase(?ASK_ALIAS),
        erlang:demonitor(Alias, [flush]),
        flushed(Alias)
    end.

tracer_answer(Alias) ->
    receive
        {Alias, answered, Answer} ->
            Answer;
        {Alias, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart_by_reference();
                false -> tracer_answer(Alias)
            end;
        {'DOWN', Alias, process, _, _} ->
            fault(<<"the tracer of Test.reaches has ended">>)
    end.

%% Report Appendix E.24: Test.reaches's trace ended with its call, its
%% tracer told to end and no longer noted in the caller.
-spec tracing_ended({'Tracing', {pid(), integer()}}) -> 'Unit'.
tracing_ended({'Tracing', {Tracer, _}}) ->
    case lists:keydelete(Tracer, 2, tracers()) of
        [] -> erlang:erase(?TRACERS);
        Standing -> erlang:put(?TRACERS, Standing)
    end,
    Tracer ! ended,
    ?UNIT.

%% The tracers the calling process noted, each with the order it began in.
tracers() ->
    case erlang:get(?TRACERS) of
        undefined -> [];
        Tracers -> Tracers
    end.

%% Report Appendix E.24, §6.9: a restart of a caller of Test.reaches ends
%% the tracers its run began, those begun after Begun, as its end does,
%% each told and waited for; one begun before the run, around a
%% restarting function the caller calls, stands. A tracer answers only
%% through the alias of a wait, which the wait let go as it left, so
%% nothing of it reaches the new run.
tracers_ended(Begun) ->
    {Ended, Standing} = lists:partition(fun({Order, _}) -> Order > Begun end, tracers()),
    case Standing of
        [] -> erlang:erase(?TRACERS);
        _ -> erlang:put(?TRACERS, Standing)
    end,
    lists:foreach(fun({_, Tracer}) ->
                      MonitorRef = erlang:monitor(process, Tracer),
                      Tracer ! ended,
                      receive {'DOWN', MonitorRef, process, _, _} -> ok end
                  end, Ended).

%% Report Appendix E.24: the tracer, which traces each process's runs,
%% what it takes in and its links, and monitors each, so that one that
%% ends is told at once; one that had ended, or is of another node, cannot
%% be traced and has no status. It ends where Caller ends, where it is told
%% to (tracing_ended/1, tracers_ended/1), and with the run, Caller's end.
tracer(Caller, Pids, Deadline) ->
    CallerRef = erlang:monitor(process, Caller),
    Session = trace:session_create(ern_reaches, erlang:self(), []),
    Unique = lists:usort(Pids),
    Traced = [Pid || Pid <- Unique, is_traced(Session, Pid)],
    Followed = maps:from_list([{Pid, #followed{}} || Pid <- Traced]),
    tracing(#tracing{caller_ref = CallerRef, pids = Pids, session = Session,
                     followed = Followed, deadline = Deadline,
                     gone = length(Traced) < length(Unique)}),
    trace:session_destroy(Session).

is_traced(Session, Pid) when node(Pid) =:= node() ->
    _ = erlang:monitor(process, Pid),
    try trace:process(Session, Pid, true, [running, 'receive', procs]) of
        _ -> true
    catch
        error:badarg -> false
    end;
is_traced(_, _) ->
    false.

tracing(#tracing{caller_ref = CallerRef, followed = Followed} = Tracing) ->
    receive
        {next, Alias} ->
            tracing(answered(Tracing#tracing{asked = Alias}));
        {trace, Pid, Event, _} ->
            tracing(answered(traced_event(Pid, Event, Tracing)));
        {trace, Pid, Event, _, _} ->
            tracing(answered(traced_event(Pid, Event, Tracing)));
        {'DOWN', CallerRef, process, _, _} ->
            ok;
        {'DOWN', _, process, Pid, _} when is_map_key(Pid, Followed) ->
            tracing(answered(Tracing#tracing{gone = true}));
        ended ->
            ok
    after waiting_time(Tracing) ->
        tracing(answered(Tracing))
    end.

%% How long the tracer waits for a message: until the milliseconds end,
%% where an ask waits, and else for the next message.
waiting_time(#tracing{asked = none}) -> infinity;
waiting_time(#tracing{deadline = Deadline}) -> remaining(Deadline).

%% The ask answered where it can be: `NoStatus` once a process has none;
%% the statuses read at the first ask, at once; `TimeOver` once the
%% milliseconds have passed; and the statuses read again once a run may
%% have changed them. Otherwise it waits.
answered(#tracing{asked = none} = Tracing) ->
    Tracing;
answered(#tracing{asked = Alias, gone = true} = Tracing) ->
    Alias ! {Alias, answered, 'NoStatus'},
    Tracing#tracing{asked = none};
answered(#tracing{read = false} = Tracing) ->
    statuses_answered(Tracing);
answered(#tracing{asked = Alias, deadline = Deadline, changed = Changed} = Tracing) ->
    case remaining(Deadline) of
        0 ->
            Alias ! {Alias, answered, 'TimeOver'},
            Tracing#tracing{asked = none};
        _ when Changed ->
            statuses_answered(Tracing);
        _ ->
            Tracing
    end.

statuses_answered(#tracing{asked = Alias, pids = Pids} = Tracing) ->
    case statuses_read(Tracing#tracing{changed = false, read = true}) of
        {gone, Tracing1} ->
            Alias ! {Alias, answered, 'NoStatus'},
            Tracing1#tracing{asked = none, gone = true};
        {Read, Tracing1} ->
            Alias ! {Alias, answered, {'Read', [maps:get(Pid, Read) || Pid <- Pids]}},
            Tracing1#tracing{asked = none}
    end.

%% Report Appendix E.24: each process's status read, one after another,
%% and read again where one shown waiting has taken an event since its
%% read or no longer has the host's status it was read with, until a
%% reading finds none such: each process the statuses show Receiving or
%% Calling, which the host shows waiting, was still so when the last was
%% read. What the trace showed before now is taken first.
statuses_read(#tracing{followed = Followed} = Tracing) ->
    held_still(maps:keys(Followed), #{}, Tracing).

held_still([], Read, #tracing{session = Session} = Tracing) ->
    Delivered = trace:delivered(Session, all),
    receive {trace_delivered, all, Delivered} -> ok end,
    #tracing{followed = Followed} = Tracing1 = traces_taken(Tracing),
    case [Pid || Pid := #followed{status = {status, waiting}, moved = Moved} <- Followed,
                 Moved orelse erlang:process_info(Pid, status) =/= {status, waiting}] of
        [] -> {Read, Tracing1};
        Again -> held_still(Again, Read, Tracing1)
    end;
held_still([Pid | Pids], Read, #tracing{followed = Followed} = Tracing) ->
    case read_directly(Pid) of
        {_, 'None'} ->
            {gone, Tracing};
        {Direct, {'Some', Status}} ->
            Each = maps:get(Pid, Followed),
            Followed1 = Followed#{Pid := Each#followed{status = Direct, moved = false}},
            held_still(Pids, Read#{Pid => Status}, Tracing#tracing{followed = Followed1})
    end.

%% The trace messages in the tracer's mailbox taken.
traces_taken(Tracing) ->
    receive
        {trace, Pid, Event, _} -> traces_taken(traced_event(Pid, Event, Tracing));
        {trace, Pid, Event, _, _} -> traces_taken(traced_event(Pid, Event, Tracing))
    after 0 ->
        Tracing
    end.

%% Report Appendix E.24: what an event the trace shows of Pid tells. A run's
%% end may have changed Pid where Pid was neither waiting nor held when it
%% was read. Where it was waiting, it may where an event came in the run,
%% and where the host now holds it or it has ended. Where the host only
%% runs it again, the end of that run tells, since a waiting process runs
%% its code only once it has taken a message or a time out, which the
%% trace shows.
%%
%% Where Pid was held, it may have changed where the host no longer holds
%% it, whatever the trace showed in the run: a read of a held process, a
%% resume with no code run and a resume in which it sends and is held
%% again look alike in the trace. Any other run only answered a read, the
%% tracer's own or another process's, which asks nothing again.
traced_event(Pid, Event, #tracing{followed = Followed, changed = Changed} = Tracing) ->
    case Followed of
        #{Pid := #followed{status = Status, woken = Woken} = Each} when Event =:= out ->
            Tracing#tracing{followed = Followed#{Pid := Each#followed{woken = false}},
                            changed = Changed orelse has_moved(Pid, Status, Woken)};
        #{Pid := _} when Event =:= in ->
            Tracing;
        #{Pid := Each} ->
            Tracing#tracing{followed = Followed#{Pid := Each#followed{woken = true, moved = true}}};
        #{} ->
            Tracing
    end.

%% Whether a run of Pid that ended may have changed it, Status the host's
%% status it was read with and Woken whether an event came in the run.
has_moved(_, {status, waiting}, true) ->
    true;
has_moved(Pid, {status, waiting}, false) ->
    case erlang:process_info(Pid, status) of
        {status, suspended} -> true;
        {status, exiting} -> true;
        undefined -> true;
        _ -> false
    end;
has_moved(Pid, {status, suspended}, _) ->
    erlang:process_info(Pid, status) =/= {status, suspended};
has_moved(_, _, _) ->
    true.

%% Report Appendix E.24, §6.9: Test.ends's wait, which answers `Settled`
%% once Pid has ended and every delivery of a Down its end gave a watcher
%% on this node has ended, its Down placed, as the fault where its wrap
%% faulted, or dropped where its watcher ended or restarted first; `Unended`
%% where the milliseconds pass before Pid ends, `Unplaced` where they pass
%% before a delivery ends, and `OfAnotherNode` for a process of another
%% node. A delivery places its message before it ends, so a message the
%% caller sends a watcher after the answer arrives behind its Down. Each
%% wait is marked as next_answer/1's is.
-spec end_settled(pid(), integer()) -> 'Settled' | 'Unended' | 'Unplaced' | 'OfAnotherNode'.
end_settled(Pid, _) when node(Pid) =/= node() ->
    'OfAnotherNode';
end_settled(Pid, Ms) ->
    Since = monotonic(),
    Deadline = deadline(Since, Ms),
    peer_wait(Since),
    timed(),
    try
        case end_waited(Pid, Deadline) of
            ended -> deliveries_waited(end_deliveries(Pid), Deadline);
            running -> 'Unended'
        end
    after
        untimed(),
        peer_waited()
    end.

deliveries_waited([], _) ->
    'Settled';
deliveries_waited([Delivery | Deliveries], Deadline) ->
    case end_waited(Delivery, Deadline) of
        ended -> deliveries_waited(Deliveries, Deadline);
        running -> 'Unplaced'
    end.

%% Report §10, §12.9, §6.9: Pid's end waited for until Deadline, as a
%% call's wait waits, every clause carrying the alias of the monitor made
%% here, through which a restart's ask reaches the wait too (ask_restart/1).
%% Report Appendix E.24: once Deadline has passed, Pid has ended where the
%% host no longer holds it alive, read in the order of the signals between
%% the two, and its Down, which the host sends as the monitor is made but
%% need not have placed yet, is waited for without a limit.
end_waited(Pid, Deadline) ->
    MonitorRef = erlang:monitor(process, Pid, [{alias, demonitor}]),
    _ = erlang:put(?ASK_ALIAS, MonitorRef),
    try
        ask_before(),
        waited_down(MonitorRef, Pid, Deadline)
    after
        erlang:erase(?ASK_ALIAS),
        erlang:demonitor(MonitorRef, [flush]),
        flushed(MonitorRef)
    end.

waited_down(MonitorRef, Pid, Deadline) ->
    receive
        {'DOWN', MonitorRef, process, _, _} ->
            ended;
        {MonitorRef, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart_by_reference();
                false -> waited_down(MonitorRef, Pid, Deadline)
            end
    after downs_time(Deadline) ->
        case remaining(Deadline) of
            0 ->
                case erlang:is_process_alive(Pid) of
                    true -> running;
                    false -> waited_down(MonitorRef, Pid, infinity)
                end;
            _ ->
                waited_down(MonitorRef, Pid, Deadline)
        end
    end.

%% The next wait for a Down: towards Deadline, or without a limit once the
%% process is known to have ended.
downs_time(infinity) -> infinity;
downs_time(Deadline) -> remaining(Deadline).

%% Report Appendix E.24, §6.9: the deliveries of the Downs Pid's end gave,
%% which the reaper answers once it has started them all (ends_asked/4).
%% It waits as end_waited/2 does; a reaper that has ended, with its run,
%% started none that can still be placed.
end_deliveries(Pid) ->
    Alias = erlang:monitor(process, launch_reaper(), [{alias, demonitor}]),
    launch_reaper() ! {ends, Pid, erlang:self(), Alias},
    _ = erlang:put(?ASK_ALIAS, Alias),
    try
        ask_before(),
        reaper_deliveries(Alias)
    after
        erlang:erase(?ASK_ALIAS),
        erlang:demonitor(Alias, [flush]),
        flushed(Alias)
    end.

reaper_deliveries(Alias) ->
    receive
        {Alias, delivering, Deliveries} ->
            Deliveries;
        {Alias, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart_by_reference();
                false -> reaper_deliveries(Alias)
            end;
        {'DOWN', Alias, process, _, _} ->
            []
    end.

%% Appendix E.21: Process.status, a snapshot of a live process, None once it
%% has ended, for a process on another node, and for one of the runtime's
%% own, which has no row but a load's evaluator (E.28). A socket's memory
%% counts its writer's, which it keeps under its WRITER key.
-spec status(pid()) -> 'None' | {'Some', status()}.
status(Pid) when node(Pid) =:= node() ->
    status_of(Pid, erlang:process_info(Pid, [status | ?STATUS_ASKED]));
status(_) ->
    'None'.

%% Appendix E.24, E.21: the status of Pid, a process of this node, as
%% status/1 answers it, but its activity read from the host's status read
%% directly, before the reads the host answers in Pid itself, which run it:
%% so a read's own run never shows Pid `Running`. The host's status is
%% answered with it, undefined once Pid has ended (watched_read/2).
read_directly(Pid) ->
    case erlang:process_info(Pid, status) of
        undefined ->
            {undefined, 'None'};
        Direct ->
            case erlang:process_info(Pid, ?STATUS_ASKED) of
                undefined -> {undefined, 'None'};
                Asked -> {Direct, status_of(Pid, [Direct | Asked])}
            end
    end.

%% The status of Pid made of its row and of what the host answered of it,
%% Info, its status first and then ?STATUS_ASKED; None for a process with
%% no row, an evaluator's, or one that has ended.
status_of(Pid, Info) ->
    case {ets_lookup(?PROCESSES, Pid), Info} of
        {[#process_row{own = evaluator}], _} ->
            'None';
        {[#process_row{site = Site}],
         [{status, HostStatus}, {message_queue_len, Queued}, {_, Call}, {_, Load},
          {_, PeerWait}, {_, Writer} | Holds]} ->
            Activity = activity(HostStatus, Call, Load, PeerWait),
            {'Some', {'Status', Site, Queued, Activity, held_bytes(Holds) + writer_bytes(Writer)}};
        _ ->
            'None'
    end.

%% Appendix E.21: what a process does, which the host's status does not
%% tell of a wait: one that waits with a call's mark, a load's or a wait's
%% on a peer or a restart's is Calling, read from the mark, and one that
%% waits with none is Receiving.
%%
%% One the host holds, its status suspended, is Suspended whatever mark it
%% carries: in a send to another node, while a kill of it is under way, or
%% at a port of the node's own that takes no more, which the status does
%% not tell apart. Every other status of the host's is Running, its work in
%% a process that waits among them, which no item of the host's tells from
%% the process's own.
-type activity() :: 'Running' | 'Receiving'
                  | {'Calling', 'None' | {'Some', pid()}, boolean(), integer()}
                  | 'Suspended'.

activity(waiting, #call{callee = Callee, limited = Limited, since = Since}, _, _) ->
    {'Calling', callee(Callee), Limited, Since};
activity(waiting, undefined, {_Evaluator, Since}, _) ->
    {'Calling', 'None', false, Since};
activity(waiting, undefined, undefined, Since) when is_integer(Since) ->
    {'Calling', 'None', true, Since};
activity(waiting, _, _, _) ->
    'Receiving';
activity(suspended, _, _, _) ->
    'Suspended';
activity(_, _, _, _) ->
    'Running'.

%% Appendix E.21: a call's callee as Process.Calling gives it, the process
%% itself, or None for a compute's peer, whose gateway the mark holds, for a
%% system process, and for a load's evaluator, the runtime's own, of which
%% no Process is given.
callee({ern_gateway, _}) ->
    'None';
callee(Callee) when node(Callee) =/= node() ->
    {'Some', Callee};
callee(Callee) ->
    case lists:member(Callee, system_pids()) orelse is_evaluator(Callee) of
        true -> 'None';
        false -> {'Some', Callee}
    end.

is_evaluator(Pid) ->
    case ets_lookup(?PROCESSES, Pid) of
        [#process_row{own = evaluator}] -> true;
        _ -> false
    end.

%% Appendix E.21: the bytes the host counts for a process. Its `memory` leaves
%% out the binaries the process references, which its collector counts in
%% words, young and old, without a scan of them.
held_bytes([{memory, Memory}, {garbage_collection_info, Collection}]) ->
    {_, Young} = lists:keyfind(bin_vheap_size, 1, Collection),
    {_, Old} = lists:keyfind(bin_old_vheap_size, 1, Collection),
    Memory + (Young + Old) * erlang:system_info(wordsize).

%% A socket's or a running program's writer, which has ended where the
%% socket has closed or the program has ended, and no other process has
%% one.
writer_bytes(undefined) ->
    0;
writer_bytes(Writer) ->
    case erlang:process_info(Writer, ?HOLDS) of
        undefined -> 0;
        Holds -> held_bytes(Holds)
    end.

%% Appendix E.18, E.21, E.23: the calling socket's process or running
%% program's names its writer, the process that does its writes, which
%% holds a write that waits, and has no row of its own, so that
%% Process.status counts it as the caller's. A socket's writer is collected
%% before it waits, and holds none of the bytes it sent (ern_tcp:sending/5);
%% a program's holds those it gave the helper until it is next collected.
-spec writes_through(pid()) -> ok.
writes_through(Writer) ->
    _ = erlang:put(?WRITER, Writer),
    ok.

ets_lookup(Table, Key) ->
    try ets:lookup(Table, Key) catch _:_ -> [] end.

%% The rows of Table that match Pattern, none where the table has gone.
matching_rows(Table, Pattern) ->
    try ets:match_object(Table, Pattern) catch _:_ -> [] end.

%% Appendix E.21: Process.subscribeFaults, the caller subscribed to every
%% fault of every process the runtime started, Address being the caller seen
%% through its wrap. A process holds one subscription, the latest, which
%% ends when it dies or restarts (died/2, new_run/3). The reaper makes the
%% subscription's courier, so that a kill of the caller as it subscribes
%% leaves none behind. Report §7.4, §12.5: where the host's table of
%% processes has no room for the courier, the caller faults with the host's
%% class and reason, `Fault("error:system_limit")`, as a spawn does.
-spec faults(address()) -> 'Unit'.
faults(Address) ->
    Ref = make_ref(),
    launch_reaper() ! {faults, erlang:self(), Ref, Address},
    receive
        {Ref, system_limit} -> erlang:error(system_limit);
        {Ref, subscribed} -> ?UNIT
    end.

%% Appendix E.21: a subscription to faults made in the reaper, its row the
%% subscriber, its address and its courier: the subscriber's own courier
%% where it holds a subscription, its address the new one, and else one
%% made now, held by the reaper and acting for the subscriber (§6.5,
%% reaper_held/2). A subscriber that has ended before its row is written
%% holds none.
subscribed_to_faults(From, Ref, Address) ->
    Subscriber = process_of(Address),
    case ets_lookup(?FAULTS, Subscriber) of
        [_] ->
            ets:update_element(?FAULTS, Subscriber, {2, Address}),
            From ! {Ref, subscribed};
        [] ->
            try reaper_held(erlang:self(), fun() ->
                                               acting_for(Subscriber),
                                               fault_courier()
                                           end) of
                Courier ->
                    ets:insert(?FAULTS, {Subscriber, Address, Courier}),
                    erlang:is_process_alive(Subscriber) orelse faults_ended(Subscriber),
                    From ! {Ref, subscribed}
            catch
                error:system_limit -> From ! {Ref, system_limit}
            end
    end.

%% Appendix E.21: a subscription's courier, which delivers each report the
%% reaper gives it in turn, a source from the moment the reaper counts it
%% until it is delivered (report/6), and answers a flush once it has
%% delivered every report given it before (reports_flushed/2).
fault_courier() ->
    receive
        {report, Address, Report} ->
            deliver(Address, Report),
            source_end(),
            fault_courier();
        {flush, From, Ref} ->
            From ! {Ref, flushed},
            fault_courier()
    end.

%% Report §6.9: a subscription to faults ended, at its subscriber's end or
%% restart, its courier ended with the reports on their way, which are no
%% source any more.
faults_ended(Subscriber) ->
    case try ets:take(?FAULTS, Subscriber) catch _:_ -> [] end of
        [{_, _, Courier}] -> courier_ended(Courier);
        [] -> ok
    end.

%% A courier ended and waited for by the runtime's kill, which drops the
%% call its wrap was making (killed/2), its reports' count taken first and
%% its link to the reaper let go, so that its end ends nothing else.
courier_ended(Courier) ->
    try ets:delete(?HELD, {source, Courier}) catch _:_ -> true end,
    MonitorRef = erlang:monitor(process, Courier),
    erlang:unlink(Courier),
    killed(Courier, {ern, killed}),
    receive {'DOWN', MonitorRef, process, Courier, _} -> ok end.

%% Report §11.2: the courier of From's subscription to faults asked, after
%% every report the reaper gave it before, to answer From; From is answered
%% with the courier it waits on, or none where it holds no subscription.
reports_flushed(From, Ref) ->
    case ets_lookup(?FAULTS, From) of
        [{_, _, Courier}] ->
            Courier ! {flush, From, Ref},
            From ! {Ref, {flushing, Courier}};
        [] ->
            From ! {Ref, none}
    end.

%% Appendix E.23, report §8.6: Os.subscribeTermination, the caller
%% subscribed to the program's end, Address being the caller seen through
%% its wrap. A process holds one subscription, the latest, which ends when
%% it dies or restarts (died/2, new_run/3); a later one in the same run
%% takes the place of the first and keeps the end's telling of the run,
%% where the end has told it. One made while the end waits is told at once:
%% the runner that waits is told of it, and tells it.
-spec termination(address()) -> 'Unit'.
termination(Address) ->
    Subscriber = process_of(Address),
    try ets:update_element(?TERMINATING, Subscriber, {2, Address})
            orelse ets:insert(?TERMINATING, {Subscriber, Address, false})
    catch _:_ -> true
    end,
    case ets_lookup(?LAUNCH, ending) of
        [{ending, Runner, Launch}] -> Runner ! {subscribed, Launch, Subscriber};
        [] -> ok
    end,
    ?UNIT.

%% Report §11.2, Appendix E.21: a fault, which each subscriber is sent as a
%% FaultReport through its subscription's courier, counted as a source
%% before it is sent, and which `ern run`'s reporter, the runtime's own
%% subscriber, is given as it happens, before the process's end reaches
%% anyone who waits on it, with the node of the peer whose spawn started
%% the process, which its line names (§8.7), or none. The fields are in
%% declared order: process, site, cause, restarted, trace, the peer's name
%% as the configuration lists it (§8.7), the callee by its site, of the
%% kind its cause gives (§6.6, callee_fault/3, callee_ended/2), the name
%% of the peer a compute, or a call of a callee on that peer, carried it
%% from (§6.6, §8.7), and the moment it was met (Appendix E.15).
%%
%% The reaper reports, so that the reports reach each courier in the order
%% they were met; a process that restarts sends it its fault. A courier
%% that has ended, which no subscriber's end ended, ends its subscription.
%%
%% Appendix E.21: the fault of a session's own process, Own `session`, a
%% process of the shell's own on its node, is told no subscriber, so that
%% no session says another's; the node's reporter, `ern run`'s on a node a
%% session is attached to, reports it as any fault (§11.2).
report(Pid, Site, Peer, #fault{cause = Cause, trace = Trace, callee = Callee, peer = FaultPeer,
                               time = Time}, Restarted, Own) ->
    Report = {'FaultReport', Pid, Site, Cause, Restarted, Trace, ern_peer:name(Peer),
              optional(Callee), optional(FaultPeer), Time},
    case launch_field(#launch.reporter, none) of
        none -> ok;
        Reporter -> Reporter(Report, Peer)
    end,
    Own =:= session orelse subscribers_told(Report).

%% Report Appendix E.21: Report given each subscription's courier, counted
%% as a source before it is sent.
subscribers_told(Report) ->
    lists:foreach(fun({Subscriber, Address, Courier}) ->
                      case erlang:is_process_alive(Courier) of
                          true ->
                              source_begin(Courier),
                              Courier ! {report, Address, Report};
                          false ->
                              ets:delete(?FAULTS, Subscriber)
                      end
                  end, matching_rows(?FAULTS, '_')).

%% Report §12.2: a value or none written as an `Optional`, which the
%% runtime's reports and the shell's host halves give Ernest.
-spec optional(Value | none) -> optional(Value).
optional(none) -> 'None';
optional(Value) -> {'Some', Value}.

%% The live processes' rows (#process_row{}).
live_rows() ->
    ets:tab2list(?PROCESSES).

%% Report §8.7, Appendix E.27: a compute's process named by its note before
%% it runs, its row of CALLEES first, so that the call's second note, which
%% the gateway may read meanwhile, finds the process by the note and kills
%% it; where the note has gone, the second note read or the connection lost,
%% or was never written, the compute having come between two launches, the
%% process does not run. Any other process runs.
is_noted({compute, _, Caller, Alias}, Pid) ->
    ets:insert(?CALLEES, {{Pid, Caller}, {compute, Alias}}),
    case ets:update_element(?NOTES, {node(Alias), Alias}, {2, Pid}) of
        true ->
            true;
        false ->
            ets:delete(?CALLEES, {Pid, Caller}),
            false
    end;
is_noted(_, _) ->
    true.

%% Report §8.7: what a compute's process runs: the function, whose value
%% goes to the caller through its alias once the process has let its note
%% go, as an answer given here does; a fault in it goes there too, its
%% #fault{}, and the process dies of it, its row marking the fault carried,
%% so that this node reports nothing of it (died/2). Where the
%% note has gone already, the call over or the connection lost, no caller
%% waits: nothing is answered, and a fault is this node's, reported as any
%% process's is. Report §8.6: a fault as the program ends ends the process
%% with the program, whose end tells the caller (ended_program/2).
computing(Function, Alias) ->
    fun() ->
        Answer = try {computed, Function()}
                 catch Class:Error:Stack -> {faulted, met(Class, Error, Stack)}
                 end,
        answered_compute(Answer, Alias)
    end.

answered_compute({computed, Value}, Alias) ->
    dropped_note(Alias) andalso erlang:send(Alias, {Alias, computed, Value}),
    ok;
answered_compute({faulted, Fault}, Alias) ->
    is_program_ending(erlang:self()) andalso end_with_program(),
    case dropped_note(Alias) of
        true ->
            Alias ! {Alias, faulted, Fault},
            throw({ern, carried, Fault});
        false ->
            throw({ern, Fault})
    end.

%% Report §6.9, §11.2: a process that ended faulting is reported, and a
%% subscription to faults or to the program's end it held ends with it.
%% Report Appendix E.24: a process `Test.faults` started, whose fault is
%% expected, is reported to no job and told no subscriber, since the
%% test's answer carries it; a fault of another cause than the one asked
%% for gives its trace to the launch's `unasked`, for the case's line.
%% Appendix E.21: a session's own process, its row's Own, is told no
%% subscriber (report/6).
died(#process_row{pid = Pid, site = Site, peer = Peer, expected = Expected, fault = Fault,
                  own = Own}, ExitReason) ->
    faults_ended(Pid),
    ets:delete(?TERMINATING, Pid),
    case {Fault, reason(ExitReason), Expected} of
        %% report §8.7: a fault a compute carried to its caller is reported
        %% once, on the caller's node, and told no subscriber here
        {carried, _, _} -> ok;
        {_, {'Fault', Cause}, false} ->
            report(Pid, Site, Peer, ended_fault(Fault, Cause), false, Own);
        {_, {'Fault', Cause}, {asked, Asked}} when Cause =/= Asked ->
            unasked(Pid, ended_fault(Fault, Cause));
        _ -> ok
    end.

%% Report Appendix E.24, §11.2: the trace of a fault that met a
%% `Test.faults` asking for another, given to the launch's `unasked`
%% with the process that met it, before its end reaches the process
%% that waits on it, so that the test's answer finds it.
unasked(Pid, #fault{trace = Trace}) ->
    case launch_field(#launch.unasked, none) of
        none -> ok;
        Unasked -> Unasked(Pid, Trace)
    end.

%% The fault a process ended with, its row's, written as it ended
%% (ended_with/2); and report §6.9: one the host ended met no fault, its
%% cause the host's reason, its trace empty, and its moment the reaper's.
ended_fault(#fault{} = Fault, _) -> Fault;
ended_fault(none, Cause) -> #fault{cause = Cause, trace = <<>>, time = now()}.

%% Report Appendix E.24: the function `Test.faults` hands `Process.run`,
%% which marks the row of the process it runs in expected, with the cause
%% asked for, before it runs Function, so that its fault reaches no job's
%% report and no subscriber, and one of another cause gives its trace to
%% the case's line (died/2): the mark the runtime's, set as the process
%% begins, and no text of its site.
-spec expected(fun(() -> term()), binary()) -> fun(() -> term()).
expected(Function, Cause) ->
    fun() ->
        true = ets:update_element(?PROCESSES, erlang:self(),
                                  {#process_row.expected, {asked, Cause}}),
        Function()
    end.

%% Report §8.6. Two reads of the status and reduction count of every live
%% process and every checker, equal, with every status waiting, prove that
%% nothing ran between them; what can still deliver is read between them,
%% so that it is what held while nothing ran, and not what held before a
%% process ran on. A source held by a system process, a subscription to the
%% program's end, a call waiting on a system process or on a foreign
%% process, and a process or a checker that does not wait as Ernest waits
%% are what can still deliver.
%%
%% The check runs when the reaper has been idle a while, and what can still
%% deliver is read first, the cheapest first: an idle program that waits on
%% something, a socket or an alarm, is answered from a few rows; then the
%% status and reductions of each process and each checker, which the host
%% reads without asking them; and only where every one waits is each asked
%% where it waits and what it keeps under the look's keys (still/1), the
%% live processes first, so that one of them that can still deliver answers
%% before a checker is asked. The host counts that question as a reduction
%% of the process once it has answered it, so it is the second read, and
%% its reductions are compared with the first's.
%%
%% A system process is not in the table, so its mailbox and status are read
%% as well: between taking a message out and counting the source it holds,
%% it is running rather than waiting, and the check sees that. A request a
%% program sends to it is a call, which the sender keys before it sends the
%% request (calling_the_system/2), since a request still in transit is not
%% seen at its receiver. The reaper is the process making the check, so its
%% own mailbox is what is read of it. §8.6 leaves a foreign process that
%% can deliver to the runtime.
%%
%% Report §8.4, §6.9: a checker in front of an exposed address, which its
%% table's rows name, is read as a process of the program is. What foreign
%% code sent waits in its mailbox. While the checker passes a message on it
%% runs, or waits where the function of an adapted address it applies
%% waits, a wait of the checker's own, which keeps the look's keys in the
%% checker. It passes the message on by a local send, which makes its
%% receiver no longer waiting, so a message passed on after the first read
%% is seen at the second, in its receiver and in the checker's reductions.
%%
%% A checker that has ended holds nothing. The reaper takes its rows as it
%% takes its end (unchecked/1), which the look, made in the reaper, comes
%% after; but a checker may end while a look reads, so one the first read
%% finds ended is left out.
%%
%% Report §11.2: nothing is a deadlock while a shell holds the terminal;
%% and report §8.6, nothing on a node, which can be reached from outside.
%% Report §8.6, Appendix E.23: a subscription to the program's end can
%% still deliver while it stands, since a termination tells it, as a system
%% process's subscription can; while the end waits for a subscriber, that
%% subscriber's stands, so nothing is a deadlock then either.
%%
%% What the look finds: `delivering`, where something can still deliver, a
%% shell holds the terminal, or the node was started with `--config-dir`,
%% so that no deadlock can begin before that ends; `running`, where nothing
%% can and a process or a checker is not waiting, or no process is left;
%% `deadlock`, where nothing can and every process and every checker waits
%% as Ernest waits.
look() ->
    case terminal_holder() =:= undefined andalso not launch_field(#launch.node, false)
         andalso nothing_delivers() of
        false ->
            delivering;
        true ->
            Live = [Pid || #process_row{pid = Pid} <- live_rows()],
            First = snapshot(Live)
                ++ [Read || {_, Status, _} = Read <- snapshot(checkers()), Status =/= dead],
            Waits = Live =/= []
                andalso lists:all(fun({_, Status, _}) -> Status =:= waiting end, First)
                andalso nothing_delivers(),
            case Waits of
                true -> still(First);
                false -> running
            end
    end.

nothing_delivers() ->
    sources() =:= 0
        andalso ets:info(?TERMINATING, size) =:= 0
        andalso quiet_system().

%% Report §8.6, §6.3, §6.6, §8.4: each process and each checker asked, the
%% second read, whether it still waits as the first read found it and waits
%% as Ernest waits: in a function of Ernest's own code (is_ernest/1), with
%% nothing under the look's keys that can still deliver, no deadline, no
%% foreign code, no call to a system process, a listener, a socket, a
%% running program or an open file (calling_the_system/2), whose processes
%% are read once for the look, and no call to a foreign process, which the
%% call's monitor makes one that may deliver (calling_the_foreign/1); a key
%% read here held between the two reads, since the process has not run since
%% the first. A function of the host's on top is a receive inside foreign
%% code. The first that cannot be a deadlock's answers for the look.
still(First) ->
    still(First, system_pids() ++ opened()).

still([], _) ->
    deadlock;
still([{Pid, _, Reductions} | First], Held) ->
    case erlang:process_info(Pid, [status, reductions, current_function, {dictionary, ?FOREIGN},
                                   {dictionary, ?TIMED}, {dictionary, ?CALL}]) of
        [{status, waiting}, {reductions, Reductions}, {current_function, {Module, _, _}},
         {_, undefined}, {_, undefined}, {_, Call}] ->
            case not calling_the_system(Call, Held) andalso not calling_the_foreign(Call)
                 andalso is_ernest(Module) of
                true -> still(First, Held);
                false -> delivering
            end;
        [{status, waiting}, {reductions, Reductions} | _] ->
            delivering;
        _ ->
            running
    end.

%% Report §8.6, §12.3: whether a module is Ernest's own code: a unit, which
%% exports '$code'/0 as every unit the toolchain makes does, and by which
%% the code table takes one (ern_code:loaded/3), or a module of the
%% toolchain's own Erlang (ern_code:own_modules/0). Every other module is
%% the host's, foreign code's and a standard library function's host work
%% among them. The boundary reads a raise's innermost frame by it
%% (ern_boundary:shim_raised/6).
-spec is_ernest(module()) -> boolean().
is_ernest(Module) ->
    erlang:function_exported(Module, '$code', 0) orelse is_map_key(Module, ern_code:own_modules()).

%% A call waiting on a system process, a listener, a socket, a running
%% program or an open file, Held, is a pending I/O from before its request,
%% or a close's exit signal (close_until_ended/1), is sent, as the caller's
%% CALL key is (pending/1): signals from two senders are not ordered, so a
%% request still in transit is not seen at its receiver.
calling_the_system(undefined, _Held) ->
    false;
calling_the_system(#call{callee = Callee}, Held) ->
    lists:member(Callee, Held).

%% Report §8.6, §6.6: a call waiting on a process with no row, a foreign
%% process the runtime did not start among them: a foreign process counts
%% as one that may deliver while a monitor of it stands, and a call that
%% waits on it is such a monitor. The row is read here alone, once the
%% first read has found every process waiting, so that no call pays for it.
calling_the_foreign(undefined) ->
    false;
calling_the_foreign(#call{callee = Callee}) ->
    ets:lookup(?PROCESSES, Callee) =:= [].

quiet_system() ->
    erlang:process_info(erlang:self(), message_queue_len) =:= {message_queue_len, 0}
        andalso lists:all(fun quiet/1, system_pids() ++ opened()).

%% Report §8.2: the run's system processes that have been started.
system_pids() ->
    [Pid || Name <- [stdout, stderr, stdin, clock, fs, terminal, tcp, os],
            Pid <- [persistent_term:get({?MODULE, Name}, undefined)], Pid =/= undefined].

%% Report §8.4, §8.6: the checkers in front of the addresses exposed to
%% foreign code, each of which holds what foreign code sent until it has
%% passed it on, and which the look reads among the processes (look/0).
checkers() ->
    try [Pid || [Pid] <- ets:match(?CHECKERS, {{checker, '_'}, '$1'})] catch _:_ -> [] end.

%% A system process, or one a system module opened, that has died can
%% deliver nothing.
quiet(Pid) ->
    case erlang:process_info(Pid, [status, message_queue_len]) of
        [{status, waiting}, {message_queue_len, 0}] -> true;
        undefined -> true;
        _ -> false
    end.

snapshot(Pids) ->
    [case erlang:process_info(Pid, [status, reductions]) of
         [{status, Status}, {reductions, Reductions}] -> {Pid, Status, Reductions};
         undefined -> {Pid, dead, 0}
     end || Pid <- Pids].

%% Report §8.4: the checker in front of an address exposed to foreign
%% code, one per address and type it crosses at, Key, the address and the
%% type's hash (ern_boundary:checker/5), not one per call: two checkers
%% checking the same messages for the same process are two of the same
%% thing. One that stands is used where the caller finds it; otherwise the
%% reaper is asked for it, which makes it unless one was made since
%% (started_checker/3), so that two callers make no two.
%%
%% Report §8.4: "an address that crosses again once its check has ended
%% gains a new one": a checker whose rows stand once it has ended, foreign
%% code having ended it before the reaper took its end (unchecked/1), is
%% none (living_checker/1).
%%
%% Report §7.4, §12.5: where the host's table of processes is full, the
%% checker cannot be made, and what crosses faults the process it crosses
%% from with the host's class and reason, `Fault("error:system_limit")`, a
%% failure of the runtime's and not the foreign function's, which never ran
%% (ern_boundary:raised/6).
-spec checker_for(term(), address(), fun((pid()) -> term())) -> pid().
checker_for(Key, Behind, Check) ->
    case living_checker(Key) of
        Pid when is_pid(Pid) ->
            Pid;
        none ->
            Ref = make_ref(),
            launch_reaper() ! {checker, erlang:self(), Ref, Key, Behind, Check},
            receive
                {Ref, system_limit} ->
                    {current_stacktrace, Stack} =
                        erlang:process_info(erlang:self(), current_stacktrace),
                    throw({ern, met(error, system_limit, Stack)});
                {Ref, Pid} ->
                    Pid
            end
    end.

%% Report §8.4, §6.5, §6.9: the checker for Key, made in the reaper, which
%% holds it as it holds the deliveries it starts: linked to it from its
%% start, so that the reaper takes its end however it comes, a kill of its
%% target in a function it applies and foreign code's among the ways, and
%% its rows with it (held_ended/3), which are written before the reaper
%% takes its next message. It acts for the process behind the address,
%% Target, as a process kept for an adapted address does (kept/1), so that a
%% function it applies as on arrival does what the target would, and runs
%% Check, given Target.
started_checker(Key, Behind, Check) ->
    case living_checker(Key) of
        Pid when is_pid(Pid) ->
            Pid;
        none ->
            Target = process_of(Behind),
            try erlang:spawn_link(fun() ->
                                      erlang:process_flag(error_handler, ?MODULE),
                                      acting_for(Target),
                                      Check(Target)
                                  end) of
                Pid ->
                    %% what the checker stands before, and the key, which
                    %% holds the hash of the type it checks (held/4)
                    ets:insert(?CHECKERS, [{{checker, Key}, Pid},
                                           {{behind, Pid}, Target, Behind, Key}]),
                    Pid
            catch
                error:system_limit -> system_limit
            end
    end.

%% The checker for Key where one stands and lives, and else none; a
%% checker is of this node, whose host answers whether it lives.
living_checker(Key) ->
    case ets:lookup(?CHECKERS, {checker, Key}) of
        [{_, Pid}] ->
            case erlang:is_process_alive(Pid) of
                true -> Pid;
                false -> none
            end;
        [] ->
            none
    end.

%% Report §8.4: a process the reaper holds that has ended, its rows of
%% checkers taken where it is a checker, so that the next exposure of its
%% address makes another (checker_for/3). The reaper alone writes and takes
%% them; the key's row goes only where it names this checker still, since
%% one made in its place before its end was taken holds the key since
%% (started_checker/3).
unchecked(Pid) ->
    %% the table is gone once the program has ended (report §8.6)
    try ets:take(?CHECKERS, {behind, Pid}) of
        [{_, _, _, Key}] -> ets:delete_object(?CHECKERS, {{checker, Key}, Pid});
        [] -> true
    catch error:badarg ->
        true
    end.

%% Report §8.6: what a system process, a listener, or a socket holds that
%% can still deliver, a timer, a subscription, or a request in progress.
%% Each is counted while it is held, since a process that is inside a read
%% cannot answer a question, and counted against its holder, whose row goes
%% when its count is 0 or when it is forgotten (forget_opened/1). A holder
%% may be counted by the process that starts it, before it runs, so that
%% no answer comes before its count.
-spec source_begin() -> ok.
source_begin() ->
    source_begin(erlang:self()).

%% Holder is the process that holds the source, or a reference for one no
%% process holds, a kill under way (killed/2).
-spec source_begin(pid() | reference()) -> ok.
source_begin(Holder) ->
    Key = {source, Holder},
    try ets:update_counter(?HELD, Key, {2, 1}, {Key, 0}) catch _:_ -> 0 end,
    ok.

-spec source_end() -> ok.
source_end() ->
    source_end(erlang:self()).

source_end(Holder) ->
    Key = {source, Holder},
    %% the delete inside the try with the count, since the table goes with
    %% the node's end at any moment between the two
    try
        case ets:update_counter(?HELD, Key, {2, -1}) of
            0 -> ets:delete_object(?HELD, {Key, 0});
            _ -> true
        end
    catch _:_ ->
        true
    end,
    ok.

%% Report §8.6: Holder's count ended by another process, which may run as
%% Holder ends its own count: the row deleted, which Holder's end then
%% finds gone, so that the two cannot take the count below 0. A listener
%% ends so the count of the worker of an accept it drops, one, as it kills
%% the worker (ern_tcp).
-spec source_dropped(pid()) -> ok.
source_dropped(Holder) ->
    try ets:delete(?HELD, {source, Holder}) catch _:_ -> true end,
    ok.

%% The answer to a request counted as a source, given before its count
%% ends, so that no deadlock is found between the two (report §8.6), a
%% socket's, a listener's or a program's; report §7.4, Appendix E.23: where
%% the runtime's helper failed, its caller faulted with Cause.
-spec end_source(reply(), {fault, binary()} | term()) -> ok.
end_source(Reply, {fault, Cause}) ->
    refuse(Reply, Cause),
    source_end();
end_source(Reply, Answer) ->
    answer(Reply, Answer),
    source_end().

sources() ->
    try
        lists:sum([Count || [Count] <- ets:match(?HELD, {{source, '_'}, '$1'})])
    catch _:_ ->
        1
    end.

%% Report §8.6, Appendix E.17, E.18, E.23: a listener, a socket, a running
%% program or an open file, which a system module's functions open, is
%% checked as a system process is, a request in its mailbox being a message
%% in flight. It is recorded by the process that starts it, before its
%% address is given out, and forgotten with its sources when it ends, which
%% the process it is linked to learns. Report Appendix E.21: it is a process
%% of the program's too, listed by Process.live, known to Process.status and
%% reported by Process.subscribeFaults, under Site, the function that opened
%% it, and started by Owner, the process that asked for it (started_by/1),
%% which owns it until it is given to another (given_owner/1). Report
%% §6.9: its row stands `opening` until the moment it opened is written
%% (opened_now/1).
-spec opened(pid(), binary(), pid()) -> ok.
opened(Pid, Site, Owner) ->
    try ets:insert(?HELD, {{opened, Pid}, Owner, opening}) catch _:_ -> true end,
    case launch_reaper() of
        none ->
            ok;
        Reaper ->
            Ref = make_ref(),
            Reaper ! {adopt, Pid, Site, Owner, erlang:self(), Ref},
            receive {Ref, adopted} -> ok end
    end.

%% Report Appendix E.17: an open file, opened under its site (opened/3) and
%% marked as one, by which a kill knows it (killing/2).
-spec opened_file(pid(), pid()) -> ok.
opened_file(Pid, Owner) ->
    try ets:insert(?HELD, {{open_file, Pid}}) catch _:_ -> true end,
    opened(Pid, ?OPEN_FILE_SITE, Owner).

%% Report Appendix E.18, §6.9: a listener, opened under its site (opened/3)
%% and marked as one, by which a restart of its owner knows to close it
%% (opened_ended/1), its mark written before its row, so that no restart
%% reads the row without it.
-spec opened_listener(pid(), binary(), pid()) -> ok.
opened_listener(Pid, Site, Owner) ->
    try ets:insert(?HELD, {{listener, Pid}}) catch _:_ -> true end,
    opened(Pid, Site, Owner).

%% Report §6.9: Pid, a resource a system module opened, opens now, once
%% it watches its owner and its row stands (opened/3), and before its open
%% answers, so that a run its owner begins once the open has answered is
%% not the run that opened it, however late Pid runs then.
%%
%% The row takes the moment, a restart of the owner ending it where the
%% run that restart ends began before it. A restart takes its new run's
%% start before it reads its watchers and their rows (fresh_run/2), and
%% ends a row it reads `opening`, so that one it does not read opens after
%% the new run's start, and the restart that ends the new run ends it: no
%% resource falls between two runs.
-spec opened_now(pid()) -> ok.
opened_now(Pid) ->
    Moment = erlang:unique_integer([monotonic]),
    try ets:update_element(?HELD, {opened, Pid}, {3, Moment}) catch _:_ -> true end,
    ok.

%% Report Appendix E.18, E.23, E.21: the calling process, a socket or a
%% running program, given to Owner, which owns it from now on: its row
%% names Owner, where it stands, for Process.owned and an evaluator to
%% read (owned/1). Report §6.9: and is marked given, which no restart of
%% its owner ends; a give to its own owner changes nothing, and does not
%% come here.
-spec given_owner(pid()) -> ok.
given_owner(Owner) ->
    try ets:update_element(?HELD, {opened, erlang:self()}, [{2, Owner}, {3, given}])
    catch _:_ -> true
    end,
    ok.

-spec forget_opened(pid()) -> ok.
forget_opened(Pid) ->
    try
        ets:delete(?HELD, {opened, Pid}),
        ets:delete(?HELD, {open_file, Pid}),
        ets:delete(?HELD, {listener, Pid}),
        ets:delete(?HELD, {spent, Pid}),
        ets:delete(?HELD, {source, Pid})
    catch _:_ ->
        true
    end,
    ok.

%% Report Appendix E.28: the calling process, a running program's whose
%% program has exited or a socket's whose connection has closed, is spent:
%% it lives on, owned by Owner, as E.18 and E.23 say, but keeps Owner's
%% evaluator alive no longer, so that the two do not keep each other alive
%% until the program's end. It is marked so, and an evaluator that owns it
%% is told, which reads what it owns again (evaluated_lives/1).
-spec spent(pid()) -> ok.
spent(Owner) ->
    Self = erlang:self(),
    try ets:insert(?HELD, {{spent, Self}}) catch _:_ -> true end,
    case ets_lookup(?PROCESSES, Owner) of
        [#process_row{own = evaluator}] -> Owner ! {spent, Self};
        _ -> ok
    end,
    ok.

opened() ->
    try [Pid || [Pid] <- ets:match(?HELD, {{opened, '$1'}, '_', '_'})] catch _:_ -> [] end.

%% Whether Pid is a listener, a socket, a running program or an open file
%% a system module opened (opened/3).
is_opened(Pid) ->
    try ets:member(?HELD, {opened, Pid}) catch error:badarg -> false end.

%% The owner of Pid, a process a system module opened, as its row names it
%% (opened/3, given_owner/1), and none where it has no row.
owner_of(Pid) ->
    try ets:lookup_element(?HELD, {opened, Pid}, 2, none) catch error:badarg -> none end.

%% Whether Pid is spent (spent/1).
is_spent(Pid) ->
    try ets:member(?HELD, {spent, Pid}) catch error:badarg -> false end.

%% Whether Pid is an open file (opened_file/2).
is_open_file(Pid) ->
    try ets:member(?HELD, {open_file, Pid}) catch error:badarg -> false end.

%% Whether Pid is a listener (opened_listener/3).
is_listener(Pid) ->
    try ets:member(?HELD, {listener, Pid}) catch error:badarg -> false end.

%% Report §8.6, §6.3: a receive with a deadline, the compiler's, a call's
%% and a sleep's, puts TIMED in the process's dictionary before it waits
%% and takes it away as the wait ends: the compiler's first in every body,
%% so tail position holds, the compiler emitting the calls, and a call's
%% and a sleep's as it returns or raises. Two never nest, since nothing
%% runs while one waits.
-spec timed() -> ok.
timed() ->
    _ = erlang:put(?TIMED, true),
    ok.

-spec untimed() -> ok.
untimed() ->
    _ = erlang:erase(?TIMED),
    ok.

%% Appendix E.21: the call the compiler writes before a receive without an
%% `after`, at the receive's line, which does nothing: the host's wait holds
%% no line, and gives a process that waits the line of the last call before
%% it, so that a waiting frame names the receive's own line.
-spec at_receive() -> ok.
at_receive() ->
    ok.

%% Appendix E.21, E.27: a wait for a peer's answer that is no call, a
%% find's, a spawn's or a utilization's, or a restart's for its watchers
%% (tell_restart_monitors/0), begun at Since, put under the PEER_WAIT key
%% while it waits and taken away as it ends, so that Process.status reads
%% it as a call with a limit and no callee.
-spec peer_wait(integer()) -> ok.
peer_wait(Since) ->
    _ = erlang:put(?PEER_WAIT, Since),
    ok.

-spec peer_waited() -> ok.
peer_waited() ->
    _ = erlang:erase(?PEER_WAIT),
    ok.

%% Report §6.3, §6.6, Appendix E.0 rule 8: a time has no upper bound, and a
%% time below 0 is 0. The host waits at most ?SLICE at once, so a wait is
%% made against the moment its time ends, on the monotonic clock, in waits
%% of at most ?SLICE each; the compiler emits the same loop for `after`.
-spec deadline(integer()) -> integer().
deadline(Ms) ->
    deadline(monotonic(), Ms).

%% The same, from the moment Since, which a wait that keeps its start reads
%% once for both (call/4).
-spec deadline(integer(), integer()) -> integer().
deadline(Since, Ms) ->
    Since + max(0, Ms).

%% The next wait towards the deadline; 0 once it has passed.
-spec remaining(integer()) -> 0..?SLICE.
remaining(Deadline) ->
    min(?SLICE, max(0, Deadline - monotonic())).

%% Appendix E.15: Clock.sleep, the one wait for a time alone (§6.3, §6.8),
%% which takes no message and leaves the mailbox as it was; a fault that
%% stands in the mailbox does not reach it (§6.3). Report §8.6: it holds
%% TIMED while it waits, as a call's wait does (call/4).
%%
%% Report §6.9, §10, §12.9: in a process that runs no restarting function
%% no restart can be asked, and the sleep reads no message. In one that
%% does, a restart asked for reaches it as it reaches a receive: the sleep
%% makes an alias of its own, notes it under the ASK_ALIAS key, takes an ask
%% counted before (ask_before/0), and waits for an ask through the alias,
%% a wait the host marks as a call's (call/4), so that it reads none of the
%% messages that wait as it begins.
-spec sleep(integer()) -> 'Unit'.
sleep(Ms) ->
    Deadline = deadline(Ms),
    timed(),
    try
        case erlang:get(?START) of
            undefined -> slept(Deadline);
            _ -> asked_sleep(Deadline)
        end
    after
        untimed()
    end.

slept(Deadline) ->
    receive
    after remaining(Deadline) ->
        case remaining(Deadline) of
            0 -> ?UNIT;
            _ -> slept(Deadline)
        end
    end.

asked_sleep(Deadline) ->
    Alias = erlang:alias(),
    try
        _ = erlang:put(?ASK_ALIAS, Alias),
        ask_before(),
        sleep_until(Alias, Deadline)
    after
        erlang:erase(?ASK_ALIAS),
        erlang:unalias(Alias),
        flushed(Alias)
    end.

sleep_until(Alias, Deadline) ->
    receive
        {Alias, restart, Outermost, Number} ->
            case is_ask_current(Outermost, Number) of
                true -> restart_by_reference();
                false -> sleep_until(Alias, Deadline)
            end
    after remaining(Deadline) ->
        case remaining(Deadline) of
            0 -> ?UNIT;
            _ -> sleep_until(Alias, Deadline)
        end
    end.

%% Appendix E.15: Clock.now, milliseconds since the epoch by the host's
%% clock, read here and not through the clock's process, which an operation
%% the host makes without a message needs no more than this.
-spec now() -> integer().
now() ->
    erlang:system_time(millisecond).

%% Appendix E.15: Clock.monotonic, milliseconds since a moment the runtime
%% chose, which never go back.
-spec monotonic() -> integer().
monotonic() ->
    erlang:monotonic_time(millisecond).

%% Appendix E.15: Clock.monotonicMicros, the same clock in microseconds.
-spec monotonic_micros() -> integer().
monotonic_micros() ->
    erlang:monotonic_time(microsecond).

%% Report §8.6, §8.4: a process inside foreign code is not waiting, and
%% where its stack cannot show it, it says so under FOREIGN: while a
%% function given to foreign code runs, called by foreign code through the
%% wrapper the compiler writes around it (ern_emitter's called/1), which a
%% tail call of foreign code leaves alone on the stack; and while the
%% runtime waits for the process on what the look cannot see deliver, a
%% peer, a port, the code table's holder, a restart's answers, Code.load's
%% placing and evaluation (ern_code_load:load/1) or the program's end. One
%% may come inside another, a callback that calls foreign code that calls
%% back, so the key counts them, and the last to leave takes it away.
-spec entered_foreign() -> ok.
entered_foreign() ->
    _ = erlang:put(?FOREIGN, case erlang:get(?FOREIGN) of
                                 undefined -> 1;
                                 Count -> Count + 1
                             end),
    ok.

-spec left_foreign() -> ok.
left_foreign() ->
    _ = case erlang:get(?FOREIGN) of
            1 -> erlang:erase(?FOREIGN);
            Count -> erlang:put(?FOREIGN, Count - 1)
        end,
    ok.

%% Report §8.6: the host loads a module at the first call into it, and the
%% caller waits on the code server meanwhile, which is the host's work and
%% not a receive of the caller's: the host's function on top of its stack
%% says so to the look (still/1). A process the runtime starts for a
%% program, one it keeps for an adapted address and a checker have this
%% module as their error handler (run/1, reaper_held/2,
%% started_checker/3), which leaves the call itself to the host's handler.
%% A delivery's process (counted_link/3), a terminal's courier (ern_tty)
%% and a job's own process have the host's; a job's own reaches a unit
%% through ern_code:function/2. Report §11.2: a unit of the toolchain's own
%% is loaded from its `.erc` at that first call, as the host loads a module
%% of its own (load/1).
-spec undefined_function(module(), atom(), [term()]) -> term().
undefined_function(ErlangModule, Function, Arguments) ->
    load(ErlangModule),
    error_handler:undefined_function(ErlangModule, Function, Arguments).

-spec undefined_lambda(module(), fun(), [term()]) -> term().
undefined_lambda(ErlangModule, Function, Arguments) ->
    load(ErlangModule),
    error_handler:undefined_lambda(ErlangModule, Function, Arguments).

%% Report §8.7, §11.2: a unit of the toolchain's own loaded on demand from
%% its `.erc`, in the code table as it loads, the host's work as the load
%% is; any other module is left to the host's handler, which loads it as
%% the host does, so that a module whose load fails is tried once at the
%% call, and its on_load function runs once there, the run's load of the
%% unit having run it once before (§12, §12.3, ern_code:own_loaded/1).
%% The code table's own module the host loads, since its first call would
%% come back here.
load(ErlangModule) ->
    {module, ern_code} = code:ensure_loaded(ern_code),
    ern_code:own_loaded(ErlangModule).

%%
%% Report §7: a process body; an exception is a fault
%%

%% Report §6.3: a fault that stands as the process's function returns is
%% met there (met_at_return/0).
run(Function) ->
    erlang:process_flag(error_handler, ?MODULE),
    try
        Function(),
        met_at_return()
    catch
        %% report §8.7: a compute's process ends with the fault it carried
        %% to its caller (answered_compute/2), its row saying so
        throw:{ern, carried, Fault} ->
            exit(ended_as(erlang:self(), carried, Fault));
        Class:Error:Stack ->
            Fault = met(Class, Error, Stack),
            %% report §8.6, §11.2: a fault met as the program ends ends the
            %% process with the program, and is not reported
            is_program_ending(erlang:self()) andalso end_with_program(),
            exit(ended_with(erlang:self(), Fault))
    end.

%% Report §6.3, §6.9, §12.9: as a process's function returns (run/1), the
%% messages that wait in its mailbox are read once, for a fault that stands
%% there (faulted/3). The first that stands is raised here, so that the
%% process ends by it whatever the function returned, and no `restarting`
%% function restarts it, every one having returned; with none standing the
%% process returns.
-spec met_at_return() -> ok.
met_at_return() ->
    receive {'$ern_fault', Standing} -> throw(Standing) after 0 -> ok end.

%% Report §12.2, §11.2: the host's term of the end of Pid, which met Fault,
%% its cause and its trace, and the fault whole in Pid's row, which the
%% reaper reports (died/2); a row gone with the program's end holds
%% nothing.
ended_with(Pid, Fault) ->
    ended_as(Pid, Fault, Fault).

%% The host's term of a fault's end, its row holding Held: the fault, or
%% report §8.7: `carried` for one a compute carried to its caller.
ended_as(Pid, Held, #fault{cause = Cause, trace = Trace}) ->
    _ = try ets:update_element(?PROCESSES, Pid, {#process_row.fault, Held})
        catch error:badarg -> false
        end,
    {ern, fault, Cause, Trace}.

%% Report §7.3, §7.4: what a host error is as an Ernest fault, with its
%% trace, the host's stack where it was met (Appendix E.21): a fault a
%% process meets in its own code has the stack the raise kept, a throw of
%% the prelude's `fault` and the runtime's among them, whose stack is the
%% throw's, and the host's badarith, whose cause the stack tells
%% (arithmetic_cause/1); one raised with its trace, a foreign function's
%% raise and a fault met on a message's way (§6.5), keeps it, and one a
%% compute carried keeps the peer's (§8.7); one a call carried from its
%% callee (§6.6) takes the stack where it is raised. A failure of the
%% runtime is the host's class and reason, its trace a failure's
%% (failure_trace/2).
%%
%% Every place a host error becomes a fault reads it here, as a #fault{}
%% met then, at the moment it is met, which a fault raised again keeps.
-spec met(error | exit | throw, term(), list()) -> #fault{}.
met(error, badarith, Stack) ->
    case arithmetic_cause(Stack) of
        failure -> failure_met(error, badarith, Stack);
        Cause -> #fault{cause = Cause, trace = trace(Stack), time = now()}
    end;
met(throw, {ern, fault, Cause}, Stack) ->
    #fault{cause = Cause, trace = trace(Stack), time = now()};
met(throw, {ern, #fault{trace = none} = Fault}, Stack) ->
    met(throw, {ern, Fault#fault{trace = trace(Stack)}}, Stack);
met(throw, {ern, #fault{time = none} = Fault}, _) ->
    Fault#fault{time = now()};
met(throw, {ern, #fault{} = Fault}, _) ->
    Fault;
met(Class, Error, Stack) ->
    failure_met(Class, Error, Stack).

failure_met(Class, Error, Stack) ->
    #fault{cause = host_cause(Class, Error), trace = failure_trace(Error, Stack), time = now()}.

%% Report §3.1: the cause of the host's badarith, read from its stack
%% where it was met. An Int `/` or `%` by zero is the host's `div` or `rem`,
%% whose frame holds its integer operands. A Float operation whose result
%% is not finite is the host's operation on floats: its frame holds them
%% where the host's compiler did not know they were floats, and where it
%% knew, the host computed in its float registers and raised in the
%% program's own frame, with no frame of its own. Any other badarith is no
%% operation of the program's, a failure of the runtime.
arithmetic_cause([{erlang, Operator, [Left, Right], _} | _])
  when is_integer(Left), is_integer(Right), (Operator =:= 'div' orelse Operator =:= 'rem') ->
    <<"division by zero">>;
arithmetic_cause([{erlang, Operator, [Left, Right], _} | _])
  when is_float(Left), is_float(Right),
       (Operator =:= '+' orelse Operator =:= '-' orelse Operator =:= '*' orelse Operator =:= '/') ->
    <<"float arithmetic error">>;
arithmetic_cause([Frame | _]) ->
    case is_program_frame(Frame) of
        true -> <<"float arithmetic error">>;
        false -> failure
    end;
arithmetic_cause([]) ->
    failure.

%% A failure of the runtime's as a cause, the host's class and reason, the
%% cause a system process faults its caller with where the host's table of
%% processes is full, `error:system_limit` (report §7.4, §12.5).
-spec host_cause(error | exit | throw, term()) -> binary().
host_cause(Class, Error) ->
    <<(atom_to_binary(Class))/binary, ":", (host_term(Error))/binary>>.

%% Report §11.2, §7.4, §12.3, Appendix E.1: a term of the host's as a cause
%% or an `Other(text)` holds it, the host's reason among them: as `~0tp`
%% writes it, on one line, a binary of UTF-8 as its text, which a fault's
%% line then escapes (ern_show:controls/2). Every cause and every `Other`
%% that writes a host's term writes it here.
-spec host_term(term()) -> binary().
host_term(Term) ->
    format("~0tp", [Term]).

%% Report §12.3: a term of the host's as host_term/1 writes it, the host
%% bounding its length by Limit, which ends what it cuts with `...` and may
%% pass the limit by a few characters, so that a large term is never
%% written whole.
-spec host_term(term(), pos_integer()) -> binary().
host_term(Term, Limit) ->
    unicode:characters_to_binary(io_lib:format("~0tp", [Term], [{chars_limit, Limit}])).

%% Report §7.4, §9.6: a fault with the cause given, every fault the
%% runtime raises and the prelude's `fault` taken as a value, whose trace
%% is the stack of the throw (met/3); a call of `fault` the
%% code raises through this, in a try that keeps the caller's frame (ern_emitter:raised/2).
-spec fault(binary()) -> no_return().
fault(Cause) ->
    throw({ern, fault, Cause}).

%% A fault with the trace of where it was met beside its cause, a foreign
%% function's raise (§12.3).
-spec fault(binary(), binary()) -> no_return().
fault(Cause, Trace) ->
    throw({ern, #fault{cause = Cause, trace = Trace}}).

%% Report §7.3, §8.6, §12.1: a fault the runtime gives a process from
%% outside it, a deadlock, or the end a system process asks for, the
%% process's end, its trace the process's stack where the runtime finds it
%% waiting (killed/2).
found_fault(Pid, Cause) ->
    killed(Pid, {found, Cause}).

%% Appendix E.21: the trace of a fault the runtime raises by design, a
%% cause stated with its rule (§7.4) or a library function's, the deadlock
%% and a failed check among them: a frame of the runtime's is left out wherever it
%% stands, the twelve counted without it, and a frame of the host's above
%% the program's stays. A frame of the runtime's is one of the toolchain's
%% own Erlang (ern_code:own_modules/0), which a run's start found, or one
%% of a unit that names no definition of the program's, a helper the
%% compiler writes into the unit, the boundary's wrapper, a spawn's entry
%% or an arrival's lacked function among them (ern_code:function_text/2).
-spec trace([tuple()]) -> binary().
trace(Stack) ->
    Own = ern_code:own_modules(),
    traced([Entry || {ErlangModule, _, _, _} = Entry <- Stack, not is_map_key(ErlangModule, Own),
                     not is_helper_frame(Entry)]).

%% Appendix E.21, report §7.4, §12.3: the trace of a fault whose cause names a
%% host error, Error, a failure in the runtime or a foreign function's raise,
%% which keeps the runtime's frames above the program's outermost frame,
%% where the host error was met in the runtime's own code. Its first line
%% names after its frame what the host says of the raise (described/2).
-spec failure_trace(term(), [tuple()]) -> binary().
failure_trace(Error, Stack) ->
    traced(Stack, described(Error, Stack)).

%% Appendix E.21, report §12.3: what the host says of the raise of Error, read
%% from the first frame's error_info by the module and function it names, as
%% the host's own printer reads it: each argument it describes, `argument 1:`
%% and its words, in the arguments' order, then what it says of no argument,
%% each after `, `; the reason it gives is the cause's, and is not written.
%% Nothing where the frame names no error_info, the host describes nothing,
%% or its describing raises.
described(Error, [{_, _, _, Info} | _] = Stack) when is_list(Info) ->
    case proplists:get_value(error_info, Info) of
        #{module := Module} = ErrorInfo ->
            Function = maps:get(function, ErrorInfo, format_error),
            try Module:Function(Error, Stack) of
                Described when is_map(Described) -> description(Described);
                _ -> <<>>
            catch
                _:_ -> <<>>
            end;
        _ ->
            <<>>
    end;
described(_, _) ->
    <<>>.

description(Described) ->
    Arguments = lists:sort([{Position, Text} || Position := Text <- Described,
                                                is_integer(Position)]),
    General = [Text || general := Text <- Described],
    Said = [[", argument ", integer_to_binary(Position), ": ", Text]
            || {Position, Text} <- Arguments]
        ++ [[", ", Text] || Text <- General],
    try unicode:characters_to_binary(Said) of
        Binary when is_binary(Binary) -> Binary;
        _ -> <<>>
    catch
        _:_ -> <<>>
    end.

%% Appendix E.21: a trace, the stack given, the innermost first, a frame a
%% line, a run of identical lines one line, its innermost twelve lines,
%% and a thirteenth that counts the frames the cut leaves out, `... 6 more
%% frames`, where it cuts any; the frames beneath the outermost frame of
%% the program's code are left out and not counted, and a stack with no
%% frame of the program's has an empty trace. A frame of Ernest code is
%% written as a spawn site is (§6.9), by the name the unit's sites write
%% its function by (ern_code:function_text/2) and its line,
%% `Counter.worker:23`; a frame of the host's or the runtime's by the
%% function as the host writes it, quoted where the host quotes it, and its
%% line, `lists:nth/2:213`, `erlang:'div'/2` (ern_namespace:host_function_text/3);
%% either without a line where the host gives none. Report §11.2: the
%% printer indents it.
traced(Stack) ->
    traced(Stack, <<>>).

%% The same, Described written after the first line's frame (failure_trace/2).
traced(Stack, Described) ->
    Program = lists:reverse(lists:dropwhile(fun(Entry) -> not is_program_frame(Entry) end,
                                            lists:reverse(Stack))),
    Lines = case [trace_line(Entry) || {_, _, _, _} = Entry <- Program] of
                [First | Rest] ->
                    [<<First/binary, (ern_show:controls(Described, line))/binary>> | Rest];
                [] ->
                    []
            end,
    {Kept, Cut} = kept_lines(runs(Lines)),
    unicode:characters_to_binary([[[Line, $\n] || {Line, _} <- Kept]
                                  | more_frames(lists:sum([Count || {_, Count} <- Cut]))]).

%% The lines, each a run of identical lines as one, with the count of the
%% frames it stands for.
runs([Line | Lines]) -> runs(Lines, Line, 1);
runs([]) -> [].

runs([Line | Lines], Line, Count) -> runs(Lines, Line, Count + 1);
runs([Next | Lines], Line, Count) -> [{Line, Count} | runs(Lines, Next, 1)];
runs([], Line, Count) -> [{Line, Count}].

%% A trace's twelve lines, and the runs the cut leaves out.
kept_lines(Runs) when length(Runs) > 12 -> lists:split(12, Runs);
kept_lines(Runs) -> {Runs, []}.

%% Appendix E.21: the line that counts the frames a cut left out, and none
%% where it left none.
more_frames(0) -> [];
more_frames(1) -> "... 1 more frame\n";
more_frames(Count) -> ["... ", integer_to_list(Count), " more frames\n"].

%% Whether a frame of the host's stack is of a unit of Ernest code.
is_program_frame({ErlangModule, Function, _, _}) ->
    ern_code:function_text(ErlangModule, Function) =/= none;
is_program_frame(_) ->
    false.

%% Whether a frame is of a unit, which exports '$code'/0 as every unit
%% does (is_ernest/1), and names no definition of the program's.
is_helper_frame({ErlangModule, _, _, _} = Entry) ->
    erlang:function_exported(ErlangModule, '$code', 0) andalso not is_program_frame(Entry).

%% Report §12.7, §11.2: a frame's line, its name written with each control
%% character as its escape, since a unit an exchange made names its
%% definitions by a peer's text, which may hold any (ern_code:function_text/2),
%% and a line feed in one would forge a frame.
trace_line({ErlangModule, Function, Arguments, Info}) ->
    Line = proplists:get_value(line, Info, none),
    Name = case ern_code:function_text(ErlangModule, Function) of
               none -> ern_namespace:host_function_text(ErlangModule, Function, arity(Arguments));
               Text -> Text
           end,
    ern_show:controls(ern_namespace:site_text([Name], Line), line).

arity(Arguments) when is_list(Arguments) -> length(Arguments);
arity(Arguments) -> Arguments.

%%
%% Report §8.2: system references
%%

-spec system_process(system()) -> address().
system_process(Name) ->
    persistent_term:get({?MODULE, Name}).

%% Report §12.1: stdout and stderr each write what they receive, as bytes,
%% through the function a run was given, or to a file descriptor through a
%% port of their own, which says when the stream can no longer be written:
%% the program then ends (§8.6), and the stream's process with it. A
%% program's write, Io.OutMsg's Write(bytes, reply), is answered once the
%% bytes are taken, the port holding this process while it is busy, so that
%% the writer waits while the stream is behind; the runtime's own lines, a
%% fault's report and a test's, are bytes alone.
%%
%% The port is busy while it holds a byte it has not written, its limits
%% one byte, and the host holds a writer to a busy port until it is not, so
%% that a write waits until the stream has taken everything before it, and
%% a write of nothing returns once the port has written all it was given
%% (drained/1).
%%
%% Report §8.6, §11: a stream that is stopped writes out what its port holds
%% before it ends, as a flush does, since the job's halt flushes no port: a
%% line the stream took the moment before the stop, one said later or a
%% checker's, is written before the job ends. A stream found gone there
%% changes nothing, the end's outcome being decided.
%%
%% Report §12.1, §11.2: on a node a shell is attached to, a program's write
%% by a process of a session's, or by a process of the runtime's own that
%% acts for one, whom its reply names, goes through the sink of that
%% session's screen instead, answered once the sink has taken it
%% (screen_of/1); the runtime's own lines, which name no writer, are the
%% node's.
stream({fd, Fd}, Name) ->
    process_flag(trap_exit, true),
    stream_loop(erlang:open_port({fd, 0, Fd}, [out, binary, {busy_limits_port, {1, 1}}]), Name);
stream(Write, Name) ->
    write_loop(Write, Name).

write_loop(Write, Name) ->
    receive
        {flush, From, Ref} ->
            From ! {Ref, flushed},
            write_loop(Write, Name);
        stop ->
            ok;
        {'Write', Bytes, Reply} ->
            case is_taken(reply_process(Reply), Name, Bytes) of
                false -> Write(Bytes);
                true -> ok
            end,
            answer(Reply, ?UNIT),
            write_loop(Write, Name);
        Bytes when is_binary(Bytes) ->
            Write(Bytes),
            write_loop(Write, Name)
    end.

stream_loop(Stream, Name) ->
    receive
        stop ->
            _ = drained(Stream),
            ok;
        {flush, From, Ref} ->
            case drained(Stream) of
                ok ->
                    From ! {Ref, flushed},
                    stream_loop(Stream, Name);
                gone ->
                    %% report §8.6: the flush is told, so that it neither
                    %% waits nor takes what was lost for written
                    From ! {Ref, gone},
                    gone(Name)
            end;
        {'Write', Bytes, Reply} ->
            case is_taken(reply_process(Reply), Name, Bytes) of
                false ->
                    case written(Stream, Bytes) of
                        ok -> answer(Reply, ?UNIT), stream_loop(Stream, Name);
                        gone -> gone(Name)
                    end;
                true ->
                    answer(Reply, ?UNIT),
                    stream_loop(Stream, Name)
            end;
        Bytes when is_binary(Bytes) ->
            case written(Stream, Bytes) of
                ok -> stream_loop(Stream, Name);
                gone -> gone(Name)
            end;
        {'EXIT', Stream, _} ->
            gone(Name)
    end.

%% Report Appendix E.24, §12.1, §11.2: a program's write taken by the last
%% capture of its writer's chain, or else by the sink of its session's
%% screen, and false where neither is there and the stream writes it. A
%% capture is given the bytes and answers once it holds them, so that the
%% write returns only then; one that has ended meanwhile takes nothing, and
%% the write goes where it would have gone without it. The writer's row is
%% read once, for its root, which heads its chain and holds its screen.
is_taken(Writer, Name, Bytes) ->
    Root = root_of(Writer),
    case is_captured(chain_head(Writer, Root), Name, Bytes) of
        true ->
            true;
        false ->
            case root_screen(Root) of
                none -> false;
                Sink -> Sink(Bytes), true
            end
    end.

%% Whether the last capture of the chain Head heads took the bytes.
is_captured(Head, Name, Bytes) ->
    case capture_of(Head) of
        {_, Collector, _} = Capture ->
            Alias = erlang:monitor(process, Collector, [{alias, demonitor}]),
            Collector ! {written, Alias, Name, Bytes},
            receive
                {Alias, taken} ->
                    erlang:demonitor(Alias, [flush]),
                    true;
                {'DOWN', Alias, process, _, _} ->
                    _ = ets:delete_object(?CAPTURES, Capture),
                    is_captured(Head, Name, Bytes)
            end;
        none ->
            false
    end.

written(Stream, Bytes) ->
    try erlang:port_command(Stream, Bytes) of
        true -> ok
    catch
        error:badarg -> gone
    end.

%% What the port was given is written, or the stream has gone: a write of
%% nothing returns once the port is not busy, which it is while it holds
%% anything (stream/2), and fails where the port has ended.
drained(Stream) ->
    written(Stream, <<>>).

gone(Name) ->
    _ = told_runner(gone, Name),
    dropping().

%% Report §11: a stream that has gone writes nothing more, and the program
%% ends at once. Until it has, what is written to the stream is dropped and
%% its writer goes on, so that no writer faults for a stream that ended.
dropping() ->
    receive
        stop -> ok;
        {flush, From, Ref} -> From ! {Ref, gone}, dropping();
        {'Write', _, Reply} -> answer(Reply, ?UNIT), dropping();
        _ -> dropping()
    end.

%% Report §12.1: keys and lines are the same terminal, so a program does one
%% or the other; doing both ends the program with a fault, as Deadlock ends
%% it, since neither side can answer for the other.
%% Report §11.2: the terminal is the shell's, and the process that reads it
%% for the shell is recorded as its holder; §12.1's case then faults anything
%% else that asks for keys. The shell claims it before it runs any input.
-spec hold_terminal(address()) -> 'Unit'.
hold_terminal(Address) ->
    persistent_term:put({?MODULE, holder}, process_of(Address)),
    ?UNIT.

-spec terminal_holder() -> pid() | undefined.
terminal_holder() ->
    persistent_term:get({?MODULE, holder}, undefined).

%% Report §11.2: the cause of a process that asks for the terminal
%% while a shell holds it, a subscriber or a reader of lines alike.
-spec shell_holds() -> binary().
shell_holds() ->
    <<"the shell holds the terminal; run the program with ern run to give it the keyboard">>.

%% Report §11.2, §12.1: whether a process is kept from the terminal and
%% standard input, which fault it with shell_holds/0 as it asks, before
%% anything is read for it: while a shell holds the terminal, any process
%% but its holder; and on a node a shell is attached to, a process of a
%% session's (screen_of/1), which the node's own processes are not.
-spec is_kept_from_terminal(pid()) -> boolean().
is_kept_from_terminal(Pid) ->
    case terminal_holder() of
        undefined -> screen_of(Pid) =/= none;
        Holder -> Pid =/= Holder
    end.

%% Report §12.1: which way the terminal is being read, keys or lines; a
%% program does one or the other, and the second to ask faults, with the
%% cause returned here. The first to ask claims it in one step, so two that
%% ask at once are one claim.
-spec own_terminal(lines | keys) -> ok | {taken, binary()}.
own_terminal(Kind) ->
    case ets:insert_new(?LAUNCH, {reading, Kind}) of
        true ->
            ok;
        false ->
            case ets:lookup(?LAUNCH, reading) of
                [{reading, Kind}] ->
                    ok;
                [{reading, Other}] ->
                    {taken, format("the terminal is already read as ~s", [Other])}
            end
    end.

%% Report §12.1: the claim for keys given back by a first subscription
%% refused after it claimed, whose input or mode the host could not give
%% (ern_tty:claimed/2), so that a refused subscription claims nothing. A
%% read of a line in the moment between the claim and this faults as at a
%% granted subscription, the two having asked at once.
-spec disown_terminal() -> true.
disown_terminal() ->
    ets:delete_object(?LAUNCH, {reading, keys}).

%% Report §7.3, §12.1: a system process ends the program with a fault of
%% the entry process, the runner's to report; none where no run is in
%% progress, which the keys' reader can meet (terminal_gone/0).
end_with_fault(Cause) ->
    told_runner(fault, Cause).

%% Report §12.1: standard input, read as UTF-8 whatever the host's locale,
%% as lines and as bytes from one stream, each request taking up where the
%% one before it stopped. Open is the input (open_input/0, or fed/1 in a
%% test), opened for a request and closed once it is answered, so that no
%% more is read than a request needs and a program slower than what writes
%% to it holds the writer back. Report §7.4, §12.1: a read that
%% fails faults the process that asked for the line or the bytes with a
%% cause that names it, and a request whose input cannot be opened, the
%% host's table of ports full, faults its asker with the host's class and
%% reason, `Fault("error:system_limit")` (§12.5), this process living on
%% with what it holds in both.
%%
%% Unread is what arrived that no read has taken, its bytes and whether
%% the end of input came after them, which the next read meets. Report
%% §12.1, §6.9: a read whose caller has ended or restarted before it is
%% answered is dropped, and what arrived for it is unread.
stdin_loop(Open) ->
    erlang:process_flag(trap_exit, true),
    stdin_loop(Open, {<<>>, false}).

stdin_loop(Open, Unread) ->
    receive
        {'ReadLine', Reply} ->
            stdin_loop(Open, requested(Reply, Open, Unread, fun read_line/3));
        {'Read', Reply} ->
            stdin_loop(Open, requested(Reply, Open, Unread, fun read_bytes/3));
        %% report §12.1, §6.9: a restart's word of a read answered before it
        %% came, or dropped at its caller's end
        {'$ern_left', _} ->
            stdin_loop(Open, Unread);
        {'EXIT', _, _} ->
            %% an input closed after its answer came
            stdin_loop(Open, Unread)
    end.

%% Report §12.1: a request read by Read, and what is unread after it. A
%% claim the terminal refuses faults the process that asked, and nothing
%% is read for it; report §6.9: a read whose caller has left it (is_left/1)
%% is dropped, and nothing is read for it either.
requested(Reply, Open, Unread, Read) ->
    case read_by(Reply) of
        {taken, Cause} ->
            refuse(Reply, Cause),
            Unread;
        ok ->
            case is_left(Reply) of
                true -> Unread;
                false -> Read(Reply, Open, Unread)
            end
    end.

%% Report §12.1, §6.9: whether the caller Reply names has left its read
%% before standard input takes it, so that the input is not opened for it:
%% its restart's word stands behind the read (left/3), or it has ended. The
%% caller is of this node, standard input's address being private to Io,
%% whose functions read it where they run.
is_left(Reply) ->
    receive
        {'$ern_left', Reply} -> true
    after 0 ->
        not erlang:is_process_alive(reply_process(Reply))
    end.

%% Report §11.2, §12.1: a read asked by the process Reply names, the one a
%% process of the runtime's own acts for among them, ok where it may read:
%% one kept from the terminal (is_kept_from_terminal/1) is refused with
%% shell_holds/0, and claims nothing, and the first read claims the
%% terminal as lines (own_terminal/1).
read_by(Reply) ->
    case is_kept_from_terminal(reply_process(Reply)) of
        true -> {taken, shell_holds()};
        false -> own_terminal(lines)
    end.

%% Report §12.1: the next line answered, a source while it is read, and
%% what is unread after it; report §6.9: a read dropped answers nothing.
read_line(Reply, Open, Unread) ->
    source_begin(),
    Rest = case line(Reply, Open, Unread, 0) of
               {eof, Left} -> answer(Reply, 'None'), Left;
               {{line, Line}, Left} -> answer_line(Reply, without_return(Line)), Left;
               {{last, Line}, Left} -> answer_line(Reply, Line), Left;
               {{error, Error}, Left} -> refuse(Reply, unreadable(Error)), Left;
               {limited, Left} -> refused_limited(Reply), Left;
               {dropped, Left} -> Left
           end,
    source_end(),
    Rest.

%% Report §12.1: the bytes that have arrived answered, a source while they
%% are read, and what is unread after them: none, or the end that came
%% after them. Report §6.9: a read dropped leaves what arrived for it
%% unread.
read_bytes(Reply, Open, Unread) ->
    source_begin(),
    Rest = case Unread of
               {<<>>, false} -> bytes(Reply, watched_input(Reply, Open));
               {<<>>, true} -> answer(Reply, 'None'), {<<>>, false};
               {Buffer, Ended} -> answer(Reply, {'Some', Buffer}), {<<>>, Ended}
           end,
    source_end(),
    Rest.

%% Report §7.4, §12.5: a read whose input the host's full table of ports
%% kept from being opened, its asker faulted.
refused_limited(Reply) ->
    refuse(Reply, host_cause(error, system_limit)).

%% The next line, for the read Reply names, and what is unread after it:
%% the bytes before the first line feed at or after Offset, reading more
%% while there is none and the end has not come. A last line without a
%% line feed is a line, `last`, which meets the end.
line(Reply, Open, {Buffer, Ended}, Offset) ->
    case binary:match(Buffer, <<"\n">>, [{scope, {Offset, byte_size(Buffer) - Offset}}]) of
        {Index, 1} ->
            <<Line:Index/binary, $\n, Rest/binary>> = Buffer,
            {{line, Line}, {Rest, Ended}};
        nomatch when Ended, Buffer =:= <<>> ->
            {eof, {<<>>, false}};
        nomatch when Ended ->
            {{last, Buffer}, {<<>>, false}};
        nomatch ->
            case watched_input(Reply, Open) of
                {arrived, Bytes, Ended1} ->
                    line(Reply, Open, {<<Buffer/binary, Bytes/binary>>, Ended1}, byte_size(Buffer));
                {dropped, Bytes, Ended1} ->
                    {dropped, {<<Buffer/binary, Bytes/binary>>, Ended1}};
                {error, Error} ->
                    {{error, Error}, {Buffer, false}};
                limited ->
                    {limited, {Buffer, false}}
            end
    end.

%% Report §12.1: a line that a line feed ended, without one carriage return
%% before the line feed; a last line keeps its own.
without_return(Line) ->
    case Line of
        <<Head:(byte_size(Line) - 1)/binary, $\r>> -> Head;
        _ -> Line
    end.

%% Report §12.1: the line, or the fault of the process that asked,
%% when it is not UTF-8.
answer_line(Reply, Text) ->
    case ern_fs:is_utf8(Text) of
        true -> answer(Reply, {'Some', Text});
        false -> refuse(Reply, not_utf8())
    end.

%% Report §12.1: what has arrived, at least one byte, or None at the end,
%% and what is unread after it; report §6.9: a read dropped leaves what
%% arrived for it unread, and answers nothing.
bytes(Reply, {arrived, <<>>, true}) -> answer(Reply, 'None'), {<<>>, false};
bytes(Reply, {arrived, Bytes, Ended}) -> answer(Reply, {'Some', Bytes}), {<<>>, Ended};
bytes(_Reply, {dropped, Bytes, Ended}) -> {Bytes, Ended};
bytes(Reply, {error, Error}) -> refuse(Reply, unreadable(Error)), {<<>>, false};
bytes(Reply, limited) -> refused_limited(Reply), {<<>>, false}.

%% Report §12.1: the cause of a read of standard input that
%% failed, Error the host's reason.
unreadable(Error) ->
    <<(unreadable())/binary, (host_term(Error))/binary>>.

unreadable() ->
    <<"the standard input could not be read: ">>.

not_utf8() ->
    <<"the standard input is not UTF-8">>.

%% Report §12.1, §7.4: keys that are not UTF-8 end the program with the
%% fault of its entry process, since no process asked for them.
-spec input_not_utf8() -> ok | none.
input_not_utf8() ->
    end_with_fault(not_utf8()).

%% Report §12.1, §7.4: keys whose input cannot be opened, the host's table
%% of ports full, end the program with the fault of its entry process,
%% Error the host's reason, `system_limit` (read_input/1), since no process
%% asked for them.
-spec input_unreadable(term()) -> ok | none.
input_unreadable(Error) ->
    end_with_fault(unreadable(Error)).

%% Report §12.1, §8.6, §11.8: keys the host can no longer read, its read of
%% the terminal failing, end the program as a stream that can no longer be
%% written does, with no fault: the runner is told, and its outcome is the
%% hangup's (ern_cli:report_outcome/3); none where no run is in progress.
%% The keys' reader traps exits, and can take its read's end before the
%% end of the terminal's process that the run's end makes, once the
%% launch's row has gone (ern_tty:read_loop/2).
-spec terminal_gone() -> ok | none.
terminal_gone() ->
    told_runner(gone, terminal).

%% Report §12.1, §11.8: whether a fault's cause is one of standard input's,
%% which ends a shell as it ends a run, by its input and not by a defect.
-spec by_input(binary()) -> boolean().
by_input(Cause) ->
    Prefix = unreadable(),
    case Cause of
        <<Prefix:(byte_size(Prefix))/binary, _/binary>> -> true;
        _ -> Cause =:= not_utf8()
    end.

%% The input as it arrives, for one request: at least one byte, eof, or
%% {error, Error}. The input is open from the request to its first answer,
%% and what arrived with that answer is taken with it. An exit from a link
%% other than the input's own is the end of the process that reads. Report
%% §7.4, §12.5: `limited` where the host's table of ports, or of processes
%% for a test's input, is full, so that the input cannot be opened.
-spec read_input(fun(() -> port() | pid())) ->
          {data, binary()} | eof | {error, term()} | limited.
read_input(Open) ->
    case input_opened(Open) of
        limited -> limited;
        Input -> input_taken(Input)
    end.

%% The input opened for one request, which the keys' reader opens before
%% the terminal's mode is set (ern_tty:claimed/2), or `limited`.
-spec input_opened(fun(() -> port() | pid())) -> port() | pid() | limited.
input_opened(Open) ->
    try Open() catch error:system_limit -> limited end.

%% What arrived on an input opened for one request, as read_input/1
%% answers it, the input closed.
-spec input_taken(port() | pid()) -> {data, binary()} | eof | {error, term()}.
input_taken(Input) ->
    First = receive
                {Input, {data, Bytes}} -> {data, Bytes};
                {Input, eof} -> eof;
                {Input, {error, Error}} -> {error, Error};
                {'EXIT', Input, Error} -> {error, Error};
                {'EXIT', _, ExitReason} -> close_input(Input), exit(ExitReason)
            end,
    close_input(Input),
    case First of
        {data, Head} -> {data, arrived(Input, Head)};
        _ -> First
    end.

arrived(Input, Acc) ->
    receive
        {Input, {data, Bytes}} -> arrived(Input, <<Acc/binary, Bytes/binary>>)
    after 0 ->
        Acc
    end.

%% Report §12.1, §6.9: what arrived on the input, opened for one read of
%% the caller Reply names, as read_input/1 answers it but for the end that
%% came after the bytes, which is taken with them, {arrived, Bytes, Ended},
%% an end alone being no bytes; or the read dropped, where the caller's end
%% or its restart's word (left/3) comes first, {dropped, Bytes, Ended}, what
%% the input delivered before it closed taken for the next read. The
%% caller is watched while the input is open, and the watch goes with its
%% messages, so that neither stays in this process's mailbox.
watched_input(Reply, Open) ->
    case input_opened(Open) of
        limited ->
            limited;
        Input ->
            MonitorRef = erlang:monitor(process, reply_process(Reply)),
            Taken = first_arrival(Input, Reply, MonitorRef),
            erlang:demonitor(MonitorRef, [flush]),
            Taken
    end.

first_arrival(Input, Reply, MonitorRef) ->
    receive
        {Input, {data, Bytes}} -> input_closed(Input, arrived, Bytes);
        {Input, eof} -> close_input(Input), {arrived, <<>>, true};
        {Input, {error, Error}} -> close_input(Input), {error, Error};
        {'EXIT', Input, Error} -> close_input(Input), {error, Error};
        {'EXIT', _, ExitReason} -> close_input(Input), exit(ExitReason);
        {'DOWN', MonitorRef, process, _, _} -> input_closed(Input, dropped, <<>>);
        {'$ern_left', Reply} -> input_closed(Input, dropped, <<>>)
    end.

%% What the input delivered after Acc before it closed, taken: its bytes,
%% and whether its end came after them; How is whether they are the read's
%% or the next read's.
input_closed(Input, How, Acc) ->
    close_input(Input),
    still_arrived(Input, How, Acc).

still_arrived(Input, How, Acc) ->
    receive
        {Input, {data, Bytes}} -> still_arrived(Input, How, <<Acc/binary, Bytes/binary>>);
        {Input, eof} -> {How, Acc, true}
    after 0 ->
        {How, Acc, false}
    end.

close_input(Input) when is_port(Input) ->
    erlang:unlink(Input),
    try erlang:port_close(Input) catch error:badarg -> true end,
    flush_exit(Input);
close_input(Input) ->
    erlang:unlink(Input),
    exit(Input, kill),
    flush_exit(Input).

flush_exit(Input) ->
    receive {'EXIT', Input, _} -> ok after 0 -> ok end.

%% The host's standard input, a port on its descriptor. `bin/ern` starts
%% the host with -noinput, so that the descriptor is the runtime's alone.
%% Report §12.1: on a directory or a descriptor open for writing alone the
%% host's port sends nothing, and a read waits without end
%% (docs/otp_bugs.md, 39).
open_input() ->
    erlang:open_port({fd, 0, 1}, [in, binary, eof, stream]).

%% A test's input: Next is called once for each opening and answers what
%% arrives then, characters, bytes as they are, eof, or {error, Error}.
fed(Next) ->
    fun() ->
        Owner = erlang:self(),
        erlang:spawn_link(fun() -> Owner ! {erlang:self(), fed_message(Next())} end)
    end.

fed_message(eof) -> eof;
fed_message({error, Error}) -> {error, Error};
fed_message(Bytes) when is_binary(Bytes) -> {data, Bytes};
fed_message(Chars) -> {data, unicode:characters_to_binary(Chars)}.

%% Clock's messages, clock.ern's (report Appendix E.15): AlarmAfter(ms,
%% address, reply), AlarmAt(time, address, reply) and Cancel(alarm,
%% reply); `now` reads the host's clock without them, and a test's `time`
%% moves the alarms alone. Alarms are delivered through the clock itself,
%% so each is counted as a source while it is pending (report §8.6). The
%% clock holds each pending alarm by the reference it answered for it, the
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
%% does its own (reaper/1).
clock(ReadTime) ->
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
            clock_loop(alarm({monotonic, deadline(Ms)}, Address, Reply, Clock));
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
            _ = undelivered(Pid, ExitReason),
            clock_loop(Clock)
    end.

%% An alarm, answered once it is counted, so that the caller goes on
%% waiting only on what is counted (report §8.6), with the reference that
%% names it to a cancel (Appendix E.15).
alarm(Moment, Address, Reply, Clock) ->
    source_begin(),
    Alarm = erlang:make_ref(),
    Armed = armed(Alarm, Moment, Address, Clock),
    answer(Reply, Alarm),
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
            source_end(),
            Canceled = without_alarm(Alarm, Recipient, Clock),
            answer(Reply, true),
            Canceled;
        #{} ->
            answer(Reply, false),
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
                    counted_link(Address, fun() -> deliver(Address, Now) end),
                    source_end(),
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
    lists:foreach(fun(Timer) -> erlang:cancel_timer(Timer), source_end() end, OwnTimers),
    abandoned(Pid),
    Clock#clock{alarms = maps:without(Own, Alarms), timers = maps:without(OwnTimers, Timers),
                by_recipient = ByRecipient1, monitor_refs = without_monitor(Pid, MonitorRefs)}.

%% A new alarm held, the process it goes to monitored from its first.
armed(Alarm, Moment, Address, #clock{by_recipient = ByRecipient,
                                     monitor_refs = MonitorRefs} = Clock) ->
    Recipient = process_of(Address),
    MonitorRefs1 = case MonitorRefs of
                       #{Recipient := _} -> MonitorRefs;
                       #{} -> MonitorRefs#{Recipient => erlang:monitor(process, Recipient)}
                   end,
    timed_alarm(Alarm, Moment, Address, Recipient,
                Clock#clock{by_recipient = added(Recipient, Alarm, ByRecipient),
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
    ByRecipient1 = forgotten(Recipient, Alarm, ByRecipient),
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
wait({monotonic, Deadline}, _Time) -> remaining(Deadline);
wait({time, At}, ReadTime) -> min(?SLICE, max(0, At - ReadTime())).

%%
%% Report §8.1, §8.6: the runner
%%

-type outcome() :: ok | killed | {fault, binary(), binary()}
                 | {initializer_fault, binary(), binary(), binary()}
                 | {exit, 0..255} | {refused, binary()} | {gone, stdout | stderr | terminal}
                 | {signal, sigterm | sighup}.

%% Runs EntryPoint as the entry process. It returns ok where the entry
%% process returned, killed where it was killed, {fault, Cause, Trace}
%% where it faulted, the trace the fault's (Appendix E.21): a deadlock and
%% a system process's fault among the faults, whose trace is the process's
%% stack where the runtime found it (report §8.6: the entry process faults
%% with `Fault("deadlock")`), and an end the host gave it otherwise,
%% Cause its reason and Trace empty (§6.9).
%%
%% It returns {initializer_fault, Site, Cause, Trace} where a top-level
%% binding faulted so before EntryPoint ran, Site naming the binding
%% (report §8.5); {exit, Status} where a process called Os.exit, {refused,
%% Text} where the run could not start, a node whose carrier did not
%% (refused/1), {gone, Stream} where standard output or standard error,
%% the run's own or the job's (stream_gone/1), could no longer be written,
%% {gone, terminal} where the keys could no longer be read
%% (terminal_gone/0), or {signal, Signal} where the host's
%% termination or hangup ended the program (entry_end/2). Every local
%% process is then ended with ProgramEnd, and standard output and standard
%% error are flushed, however the run ended.
%%
%% Options of the program and its run: init => a function run in the entry
%% process before EntryPoint, after the system references are bound and the
%% standard library's lets evaluated, for the program's own top-level lets
%% (report §8.5). arguments => the program's arguments, Os.arguments, none
%% by default. exit => fault, where Os.exit faults its caller rather than
%% ending the program, as in the shell and under `ern test` (report §11.2).
%% faults => fun((FaultReport, Peer) -> any()), given every fault as it
%% happens with the node of the peer whose spawn started the process, or
%% none (report §11.2, §8.7). unasked => fun((Pid, Trace) -> any()),
%% given the trace of each fault that met a `Test.faults` asking for
%% another cause, with its process, before its end is delivered (Appendix
%% E.24).
%%
%% node => fun(() -> ok), run in the entry process after `init`, which
%% starts a node's carrier once the bindings have their values, a node
%% detecting no deadlock (report §8.6, §8.7). time => fun(() ->
%% integer()), the clock the Clock process reads in place of the host's,
%% for tests.
%%
%% Options of the streams and the screen: stdout, stderr =>
%% fun((binary()) -> any()), or {fd, N} to write to the file descriptor
%% through a port, which learns when the stream has gone (§12.1). stdin =>
%% fun(() -> eof | {error, term()} | unicode:chardata()), called for each
%% read, and keys => the same for the terminal's keys, for tests (fed/1).
%% flush => fun(() -> any()), the shell's, run once the end's wait is over
%% and stdout and stderr have taken what was sent them, which writes what
%% they passed on to its screen (passed_on/2, §8.6). Report §12.1: the
%% standard streams carry bytes for the run, whatever the host's locale.
%%
%% ended => fun((non_neg_integer()) -> any()), called once the program's end
%% has ended its processes, with how many it ended (§8.6, §11.2).
%%
%% The option of the runtime's own lines: say => fun((iodata()) -> any()),
%% which writes the runtime's own line on standard error and waits for no
%% stream to take it, since the runner calls it while the end waits
%% (told/3): ern_carrier:say/1 for `ern run` and `ern test`, and by default
%% the line through stderr (say/2, report §11.2).
-spec run_main(fun(() -> term()), binary(), map()) -> outcome().
run_main(EntryPoint, Site, Options) ->
    make_tables(),
    %% Appendix E.28, E.21, report §10: the host keeps at most the innermost
    %% 64 frames of a stack, which Code.running reads (ern_code:running/1),
    %% where its backtrace depth names as many, eight by default, and keeps
    %% consecutive frames that return to one call as one; each raise reads
    %% the stack until it has kept that many, a run of one call whole, and a
    %% fault's trace shows the innermost twelve (trace/1)
    _ = erlang:system_flag(backtrace_depth, 64),
    Launch = launched(Options),
    Runner = erlang:self(),
    Reaper = erlang:spawn(fun() -> reaper(Runner) end),
    %% report §8.6, §12.5: what the end uses is there from the run's start,
    %% so that a full table of the host's cannot stop it: the reaper, the
    %% killer of every kill, the sayer of the lines said later
    %% and the system processes (the log's *A Node's Limits*)
    Killer = reaper_held(Reaper, fun killer/0),
    true = ets:update_element(?LAUNCH, launch, [{#launch.reaper, Reaper},
                                                {#launch.killer, Killer}]),
    _ = later_sayer(),
    System = started_system(Options),
    Encodings = bytes_out(),
    %% report §11.2: the runner's own lines, through standard error's process
    %% where the run was given no function to say them with (say/2)
    Say = maps:get(say, Options,
                   fun(Text) ->
                       say(iolist_to_binary([Text, "\n"]),
                           fun(Line) -> io:put_chars(standard_error, Line) end)
                   end),
    Ended = try
                Told = told(entry_outcome(EntryPoint, Site, Options, Launch), Launch, Say),
                %% report §8.6: from here a fault is the program's end's
                %% (is_program_ending/1), and a termination ends the end at
                %% once (signal/1); one whose handler read the table before
                %% the row was there is taken here
                true = ets:insert(?LAUNCH, {wait_over}),
                receive
                    {signal, Launch, _} -> end_at_once()
                after 0 ->
                    ok
                end,
                passed_on(System, Options),
                {ended, Told}
            catch
                Class:Error:Stack -> {raised, Class, Error, Stack}
            end,
    {Gone, Living} = end_program(Reaper, System, Encodings),
    %% report §11.2: how many processes the end ended, which `ern run
    %% --verbose` says
    (maps:get(ended, Options, fun(_) -> ok end))(Living),
    Ended1 = exit_read(Ended, Launch),
    flush_launch(Launch),
    outcome_flushed(Ended1, Gone).

%% Report §8.6: before the program ends, each subscriber of
%% Os.subscribeTermination is told (Appendix E.23), and the end waits until
%% each has answered, ended or restarted, nothing of the runtime's own
%% timing the wait. While it waits, what began the end stands, but for an
%% Os.exit, which ends the program at once with its status, and a
%% termination, which ends it at once with what began the end, whoever began
%% it, a termination that did among them; no deadlock is found, a
%% subscriber's subscription standing (look/0), and a fault is the process's
%% own (is_program_ending/1). A subscription made while it waits is told at
%% once (termination/1), a restarted run's among them, since a restart ends
%% the subscription with the run (§6.9, new_run/3).
%%
%% Report §11.2: the wait is said by Say, the runner's own line on standard
%% error: once, with how many it waits for and which; each subscriber told
%% later as it is told; each as it answers, ends or restarts; and a wait
%% cut short. A subscriber is named by its spawn site, several in the order
%% their processes were spawned (Appendix E.22), so that a line is the same
%% from run to run. The outcome the program ends with.
%%
%% Report §8.6: the runner waits for no line it says (say/2), so that it
%% reads each word the wait is sent while a stream is stalled. The line
%% that names the subscribers to be told is sent before they are, so that
%% it stands before what they write once told. An Os.exit that cut the wait
%% is answered as {cut, Exit}, so that no later one is read (exit_read/2).
told(Outcome, Launch, Say) ->
    true = ets:insert(?LAUNCH, {ending, erlang:self(), Launch}),
    case untold(subscriptions(), #{}) of
        [] ->
            case last_read() of
                [] -> Outcome;
                _ -> told(Outcome, Launch, Say)
            end;
        Untold ->
            Sites = [Site || {_, _, Site} <- Untold],
            Say(["the end waits for ", counted(Sites), ": ", lists:join(", ", Sites)]),
            waited(Outcome, Launch, Say, tell_all(Launch, Say, Untold, #{}))
    end.

%% The end's wait, Waiting holding each subscriber told and not yet heard
%% of (#waited_for{}). A word, a teller's or a new subscription's, reads
%% its subscriber's row alone, so that what a word costs does not grow with
%% the subscribers. A subscriber that restarted while it was waited for may
%% subscribe again in its new run before its teller's word comes; that
%% subscription is told once the word has come, so that the old run's line
%% is said before the new run's. A teller that ends before its word, which
%% a kill of its delivery from foreign code before it arrives makes it do,
%% its wrap's fault being the subscriber's, ends the wait for its
%% subscriber, whose answer would reach no one, and the end goes on
%% without it. Where none is waited for, the
%% wait is over once a last read finds no one to tell.
waited(Outcome, Launch, Say, Waiting) when map_size(Waiting) =:= 0 ->
    case last_read() of
        [] ->
            Outcome;
        Untold ->
            true = ets:insert(?LAUNCH, {ending, erlang:self(), Launch}),
            waited(Outcome, Launch, Say, tell_late(Launch, Say, Untold, Waiting))
    end;
waited(Outcome, Launch, Say, Waiting) ->
    receive
        {said, Launch, Subscriber, How} ->
            #waited_for{site = Site, monitor_ref = MonitorRef} = maps:get(Subscriber, Waiting),
            erlang:demonitor(MonitorRef, [flush]),
            Say(["the subscriber ", Site, " ", How]),
            Waiting1 = maps:remove(Subscriber, Waiting),
            Untold = untold(subscription(Subscriber), Waiting1),
            waited(Outcome, Launch, Say, tell_late(Launch, Say, Untold, Waiting1));
        {{teller, Launch, Subscriber}, _, process, _, _} ->
            #waited_for{site = Site} = maps:get(Subscriber, Waiting),
            Say(["the subscriber ", Site, " is no longer waited for"]),
            Waiting1 = maps:remove(Subscriber, Waiting),
            Untold = untold(subscription(Subscriber), Waiting1),
            waited(Outcome, Launch, Say, tell_late(Launch, Say, Untold, Waiting1));
        {subscribed, Launch, Subscriber} ->
            Untold = untold(subscription(Subscriber), Waiting),
            waited(Outcome, Launch, Say, tell_late(Launch, Say, Untold, Waiting));
        {exit, Launch, Status} ->
            cut_short(Say, Waiting),
            {cut, {exit, Status}};
        {signal, Launch, {_, Word}} ->
            taken(Word),
            cut_short(Say, Waiting),
            Outcome
    end.

%% Report §8.6: an Os.exit once the end has begun ends the program at once
%% with its status, the first the runner reads. One the end's wait did not
%% read, which a process that outlives the wait calls while the end's flush
%% goes on (kept/1), gives its status once the flush is over, in place of
%% what began the end, as one read during the wait does; a termination
%% that ended the flush meanwhile changes nothing, since it only ends the
%% flush (end_at_once/0). After an Os.exit that cut the wait, a later one
%% is not read, as a second one during the wait is not.
exit_read({ended, {cut, Exit}}, _Launch) ->
    {ended, Exit};
exit_read({ended, Outcome}, Launch) ->
    receive
        {exit, Launch, Status} -> {ended, {exit, Status}}
    after 0 ->
        {ended, Outcome}
    end;
exit_read(Raised, _Launch) ->
    Raised.

%% The subscribers a last read finds, the mark gone first: a process that
%% subscribed after the runner's last read, while the mark stood, told a
%% runner that waits for no word, so the table is read once more now that
%% the mark has gone, and what it finds is told; a subscription made after
%% that read is too late, as a monitor made at a process's end is.
last_read() ->
    ets:delete(?LAUNCH, ending),
    untold(subscriptions(), #{}).

%% Every subscription to the end, and one subscriber's, none where it has
%% none.
subscriptions() ->
    ets:tab2list(?TERMINATING).

subscription(Subscriber) ->
    ets:lookup(?TERMINATING, Subscriber).

%% The subscribers of Subscriptions not told yet: each live process the
%% runtime started whose run the end has not told and that is not waited
%% for, with its spawn order and its spawn site, in the order the processes
%% were spawned.
untold(Subscriptions, Waiting) ->
    lists:sort([{Order, Subscriber, Site}
                || {Subscriber, _, false} <- Subscriptions,
                   not is_map_key(Subscriber, Waiting),
                   [#process_row{site = Site, spawn_order = Order}]
                       <- [ets_lookup(?PROCESSES, Subscriber)]]).

%% Each of them told, by a teller of its own, and its run marked told by
%% the telling's reference, so that no later read tells it again and the
%% telling's delivery reads whether the run it tells is the subscriber's
%% still (told_run/4). A row gone since the read, by its process's end or
%% restart, has a teller all the same, whose delivery delivers nothing, so
%% that the end hears of the end or the restart as of any subscriber's; a
%% row the subscriber's new run has written since is the one marked, and
%% that run is told.
%%
%% Report §6.9, §8.6: a teller has the subscriber's wrap applied by a
%% delivery of its own (tell/4), and the reaper holds it as it holds a
%% delivery (reaper_held/2), so that its end ends nothing else and it ends
%% with the program; the runner monitors it, so that a teller that ends
%% before its word holds up no end (waited/4).
%%
%% Report §7.3, §7.4, §12.5: where the host's table of processes is full, a
%% teller cannot be made, and its subscriber faults as a delivery's
%% recipient does (counted_link/3), the end waiting for it no longer, which
%% is said as for a teller that ends before its word (§11.2).
tell_all(Launch, Say, Untold, Waiting) ->
    Runner = erlang:self(),
    Reaper = launch_reaper(),
    lists:foldl(fun({Order, Subscriber, Site}, Acc) ->
                    Told = make_ref(),
                    _ = ets:update_element(?TERMINATING, Subscriber, {3, Told}),
                    try reaper_held(Reaper, fun() -> tell(Runner, Launch, Subscriber, Told) end) of
                        Teller ->
                            MonitorRef = erlang:monitor(process, Teller,
                                                        [{tag, {teller, Launch, Subscriber}}]),
                            Acc#{Subscriber => #waited_for{order = Order, site = Site,
                                                           teller = Teller,
                                                           monitor_ref = MonitorRef}}
                    catch
                        error:system_limit:Stack ->
                            sent({fault, Subscriber, met(error, system_limit, Stack)}),
                            Say(["the subscriber ", Site, " is no longer waited for"]),
                            Acc
                    end
                end, Waiting, Untold).

%% Report §11.2: subscribers told once the wait has been said, each said
%% as it is told.
tell_late(Launch, Say, Untold, Waiting) ->
    lists:foreach(fun({_, _, Site}) -> Say(["the end waits for ", Site, " too"]) end, Untold),
    tell_all(Launch, Say, Untold, Waiting).

%% Report §11.2: how many subscribers the sites name.
counted([_]) -> "1 subscriber";
counted(Sites) -> [integer_to_list(length(Sites)), " subscribers"].

%% Report §8.6: a subscriber told, `wrap(reply)` delivered to it as a
%% monitor's Down is, the reply's process the teller, which waits on it
%% (§6.6), by a delivery of its own that the teller starts and holds
%% (counted_link/2), which delivers where the run Told marks is the
%% subscriber's still (told_run/4), a fault in the wrap the
%% subscriber's (§6.5); the call noted first, since the wrap's own calls
%% are the delivery's. The answer is waited for as a caller waits for its
%% callee's, which the subscriber's end or its restart ends (§6.6, §6.9),
%% and either ends the delivery (abandoned/1), one whose wrap does not
%% finish among them, or the delivery finds the run left.
%%
%% Report §11.2: the subscriber's end is learned by the runtime's monitor,
%% whose Down the reaper gives once it has reported the subscriber's fault,
%% so that the fault's line comes before the line that it ended without
%% answering; a restart reports its fault before it ends the calls waiting
%% on it (restarts/4). A delivery foreign code kills before it arrives
%% gives no word: the teller ends without one, and the runner, which
%% monitors it, waits for the subscriber no longer (waited/4). Once the
%% teller has its word it ends, and its monitor goes with it, as the reaper
%% that holds it sees it end (held_ended/3), so that a subscriber that
%% restarts at each telling is told by a teller each time.
tell(Runner, Launch, Subscriber, Told) ->
    Callee = process_of(Subscriber),
    Reply = erlang:monitor(process, Callee, [{alias, demonitor}]),
    Ended = make_ref(),
    monitor(Callee, fun(_Down) -> Ended end),
    pending(#call{callee = Callee, reply = Reply, since = monotonic(), limited = false}),
    %% the delivery's end a message, as the reaper and the clock take their
    %% deliveries' (undelivered/2)
    erlang:process_flag(trap_exit, true),
    Teller = erlang:self(),
    Delivery = counted_link(Subscriber, fun() -> told_run(Subscriber, Told, Reply, Teller) end),
    How = told_how(Reply, Ended, Delivery),
    settled(Reply),
    case How of
        none -> ok;
        _ -> Runner ! {said, Launch, Subscriber, How}
    end.

%% How the subscriber was told, or none where its delivery was killed
%% before it arrived. A delivery that ended as it delivered, or that the
%% subscriber's end or restart ended, is followed by the word, and one that
%% found the run it was to tell left by a restart gives it (told_run/4).
%% The reaper's end, which ends the run, ends the teller.
told_how(Reply, Ended, Delivery) ->
    receive
        {Reply, answered, _} -> <<"answered">>;
        {Reply, _} -> <<"answered">>;
        {Reply, restarted, _} -> <<"restarted without answering">>;
        {left_run, Reply} -> <<"restarted without answering">>;
        Ended -> <<"ended without answering">>;
        {'EXIT', Delivery, ExitReason} ->
            case undelivered(Delivery, ExitReason) of
                true -> none;
                false -> told_how(Reply, Ended, Delivery)
            end;
        {'EXIT', _Reaper, ExitReason} ->
            exit(ExitReason)
    end.

%% Report §6.9, §8.6: the end's telling delivered by the teller's delivery,
%% `wrap(reply)` through the address of the subscriber's subscription, the
%% latest of its run (Appendix E.23), where the subscription's row holds
%% Told still, the run the end told being the subscriber's; and nothing
%% delivered where the row holds another telling or none, the run told
%% having been left, since a restart cancels the subscription "with what is
%% on its way to it" (§6.9). Where the subscriber lives the row went by a
%% restart, its end taking it only once the process has died (died/2), and
%% the teller is told, since a restart that read its callers before the
%% teller's call was noted tells it nothing (restarted/1); where it has
%% died, the teller's monitor tells it (tell/4).
%%
%% The check is exact by the order the reaper takes a restart in
%% (new_run/3): it deletes the subscription's row, then reads the
%% deliveries to the process and ends each, then answers. This delivery's
%% row is written before it is let go (counted_link/3), so before this
%% read. Either the reaper's read came after the delivery's row was
%% written, and the delivery had ended or ends with the old run, what it
%% placed in the mailbox the restart empties and what it asked for
%% canceled or refused (monitor_asked/5); or the row was written after
%% that read began, so after the subscription's row went, and this read
%% finds no row or one the new run wrote, which holds false or a later
%% telling. A row that holds Told here is one no restart has deleted
%% yet, and the restart that deletes it then finds this delivery's row.
told_run(Subscriber, Told, Reply, Teller) ->
    case subscription(Subscriber) of
        [{_, Address, Told}] -> deliver(Address, {Reply, Teller});
        _ -> erlang:is_process_alive(Subscriber) andalso (Teller ! {left_run, Reply})
    end.

%% Where an Os.exit or a termination cuts the wait short: the
%% subscribers still waited for said, in the order their processes were
%% spawned (report §11.2), their tellers ended, and the mark gone. The
%% host's interrupt cuts it short too, but halts the host at once (bin/ern
%% starts it with +B), so no word of it reaches the runner and nothing is
%% said.
cut_short(Say, Waiting) ->
    Unanswered = lists:sort(maps:values(Waiting)),
    Sites = [Site || #waited_for{site = Site} <- Unanswered],
    Say(["the end was cut short, ", counted(Sites), " unanswered: ", lists:join(", ", Sites)]),
    ets:delete(?LAUNCH, ending),
    lists:foreach(fun(#waited_for{teller = Teller, monitor_ref = MonitorRef}) ->
                      erlang:demonitor(MonitorRef, [flush]),
                      killed(Teller, kill)
                  end, Unanswered).

%% Report §8.6, §11.2: where the sinks pass what they are given to a
%% process of the program's, as the shell's pass it to its screen, what
%% the program wrote while the end waited is written before the end ends
%% that process: standard output and standard error first take what was
%% sent them, and then the runner's `flush` writes what they passed on.
passed_on(System, #{flush := Flush}) ->
    lists:foreach(fun(Name) -> sink_flushed(proplists:get_value(Name, System)) end,
                  [stdout, stderr]),
    Flush();
passed_on(_System, _Options) ->
    ok.

%% Report §12.1, §12.5, §11.2: a line of the toolchain's own on standard
%% error, Line, its line feed ending it. While a launch's standard error
%% process runs, from its start until its launch's end has written the
%% program's output (end_program/3), the line is written by it, as a
%% fault's line is, so that it keeps its place among what the program wrote
%% there: a write the process answers once it has taken the line, under a
%% monitor, so that a line the process never took, the end having stopped
%% it first, is written by Outside. The end stops the process in order
%% (stopped_in_order/1), so that a line it took it has answered, and none
%% is written twice. Before the first launch, between two and after the
%% last, Outside writes it on the job's own.
%%
%% Report §8.6: the wait is on standard error's port, which the look cannot
%% see take the line, and may be a program's process's, an entry process's
%% as its initializers end among them (ern_carrier:say_limits/0).
%%
%% Report §8.6, §11.2: the runner's own line, the end's wait's (told/3), is
%% sent to the process bare, as a fault's line is, and not waited for, so
%% that the runner reads every word while a stream is stalled. The end's
%% flush waits for it as for anything the process was sent (end_program/3),
%% and where the stream has gone the line goes with it.
-spec say(binary(), fun((binary()) -> term())) -> ok.
say(Line, Outside) ->
    case ets_lookup(?LAUNCH, launch) of
        [#launch{runner = Runner, stderr = Stderr}] when is_pid(Stderr), Runner =:= erlang:self() ->
            Stderr ! Line;
        [#launch{stderr = Stderr}] when is_pid(Stderr) ->
            Reply = erlang:monitor(process, Stderr, [{alias, demonitor}]),
            Stderr ! {'Write', Line, {Reply, current()}},
            entered_foreign(),
            Taken = try
                        receive
                            {Reply, answered, _} -> erlang:demonitor(Reply, [flush]);
                            {'DOWN', Reply, process, _, _} -> false
                        end
                    after
                        left_foreign()
                    end,
            Taken orelse Outside(Line);
        _ ->
            Outside(Line)
    end,
    ok.

%% Report §12.5, §11.2: a line of the toolchain's own said by a process
%% that must not wait for standard error to take it, one of the runtime's
%% own that routes frames or checks a peer, the gateway, the check of a
%% certificate and the port map, or one of the host's: the line goes, in
%% the order its caller says its lines, to a process of the runtime's own,
%% `ern_say_later`, which says each as say/2 says it, so that a slow reader
%% of standard error holds up that process alone. The job's log handler
%% says so every event the host logs through it, from whichever process
%% logs it, a program's own among them (ern_out:log/2).
%%
%% The process is started by the job's start, a run's or the first such
%% line, and lives the host's life, but where a termination ends a
%% launch's end at once (end_at_once/0); a launch's end, and the job's,
%% wait for it to have said what it was given (wait_for_later/0).
-spec say_later(binary(), fun((binary()) -> term())) -> ok.
say_later(Line, Outside) ->
    erlang:send(later_sayer(), {say, Line, Outside}),
    ok.

%% The process that says each line said later, started where none runs:
%% by the job's start (ern_out:logged/0), a run's, or the first such line.
-spec later_sayer() -> pid().
later_sayer() ->
    case erlang:whereis(?SAY_LATER) of
        undefined ->
            Started = erlang:spawn(fun said_later/0),
            try erlang:register(?SAY_LATER, Started) of
                true -> Started
            catch
                %% another caller started it first, and that one stays
                error:badarg -> exit(Started, kill), later_sayer()
            end;
        Sayer ->
            Sayer
    end.

said_later() ->
    receive
        {say, Line, Outside} -> say(Line, Outside);
        {said, From, Ref} -> From ! {Ref, said}
    end,
    said_later().

%% Report §12.5, §11.2: every line given say_later/2 before the call said,
%% or none to wait for where no such line was ever given.
-spec wait_for_later() -> ok.
wait_for_later() ->
    case erlang:whereis(?SAY_LATER) of
        undefined ->
            ok;
        Sayer ->
            MonitorRef = erlang:monitor(process, Sayer),
            Sayer ! {said, erlang:self(), MonitorRef},
            receive
                {MonitorRef, said} -> erlang:demonitor(MonitorRef, [flush]), ok;
                {'DOWN', MonitorRef, process, _, _} -> ok
            end
    end.

%% Report §8.6: a stream that could not be written as the program's output
%% was flushed is what ended the program, in place of what ended it.
outcome_flushed({raised, Class, Error, Stack}, _Gone) -> erlang:raise(Class, Error, Stack);
outcome_flushed({ended, Outcome}, []) -> Outcome;
outcome_flushed({ended, _}, [Stream | _]) -> {gone, Stream}.

%% The tables that hold a launch's state, which the module's header
%% describes and `make load` counts the rows of (docs/memory_checks.md).
-spec tables() -> [atom()].
tables() ->
    [?PROCESSES, ?CALLEES, ?FAULTS, ?TERMINATING, ?HELD, ?DELIVERIES, ?CHECKERS, ?LAUNCH,
     ?OFFERS, ?OFFERED, ?INITIALIZED, ?NOTES, ?SCREENS, ?CAPTURES, ?COLLECTORS].

make_tables() ->
    lists:foreach(fun(Table) -> ets:new(Table, [named_table, public | table_options(Table)]) end,
                  tables()).

%% The callees' and the deliveries' rows are ordered, so that a process
%% reads its own by their key's prefix. Every call writes a callee's row
%% and deletes it (pending/1, uncalled/2), so its table takes the host's
%% write concurrency, which lets calls on one node write it at once. A bag
%% by the callee, which a restart would read by one lookup, walks the
%% callee's rows at each write and delete, so that a crowd of callers
%% makes each call to it many times the host's (the log's *The Sitting on
%% §8.6's Bookkeeping*, its *Measured* paragraphs).
table_options(?CALLEES) -> [ordered_set, {write_concurrency, true}];
table_options(?DELIVERIES) -> [ordered_set];
table_options(?OFFERS) -> [ordered_set];
table_options(?OFFERED) -> [bag];
table_options(?NOTES) -> [ordered_set];
table_options(?CAPTURES) -> [ordered_set];
table_options(?PROCESSES) -> [set, {keypos, #process_row.pid}];
table_options(_) -> [set].

%% The reference that tags this launch, under which the runner is known,
%% and which tags the adapted addresses the launch's processes make
%% (launch/0), written with the runner and what the options give the run
%% in the launch's row (#launch{}). Report §11.2: `ern run` reports every
%% fault, the runtime's own subscriber, given here as a function. Report
%% §8.6: a node can be reached from outside, and detects no deadlock.
launched(Options) ->
    persistent_term:erase({?MODULE, holder}),
    persistent_term:erase({?MODULE, at_once}),
    Launch = make_ref(),
    true = ets:insert(?LAUNCH, #launch{runner = erlang:self(), tag = Launch,
                                       reporter = maps:get(faults, Options, none),
                                       unasked = maps:get(unasked, Options, none),
                                       arguments = maps:get(arguments, Options, []),
                                       exit = maps:get(exit, Options, program),
                                       node = is_map_key(node, Options)}),
    Launch.

%% Report §8.2: the system processes, each bound under its name. Keys come
%% where standard input is a terminal, and from a test's keys.
started_system(Options) ->
    Stdout = maps:get(stdout, Options, fun(Bytes) -> file:write(standard_io, Bytes) end),
    Stderr = maps:get(stderr, Options, fun(Bytes) -> file:write(standard_error, Bytes) end),
    OpenStdin = input(stdin, Options),
    OpenKeys = input(keys, Options),
    KeysCome = maps:is_key(keys, Options) orelse ern_tty:is_terminal(stdin),
    ReadTime = maps:get(time, Options, fun() -> erlang:system_time(millisecond) end),
    System = [{stdout, erlang:spawn(fun() -> stream(Stdout, stdout) end)},
              {stderr, erlang:spawn(fun() -> stream(Stderr, stderr) end)},
              {stdin, erlang:spawn(fun() -> stdin_loop(OpenStdin) end)},
              {fs, erlang:spawn(fun ern_fs:loop/0)},
              {terminal, erlang:spawn(fun() -> ern_tty:loop(OpenKeys, KeysCome) end)},
              {tcp, erlang:spawn(fun ern_tcp:loop/0)},
              {os, erlang:spawn(fun ern_os:loop/0)},
              {clock, erlang:spawn(fun() -> clock(ReadTime) end)}],
    lists:foreach(fun({Name, Pid}) -> persistent_term:put({?MODULE, Name}, Pid) end, System),
    true = ets:update_element(?LAUNCH, launch,
                              {#launch.stderr, proplists:get_value(stderr, System)}),
    System.

%% The entry process's outcome. Report §8.5: the initializers, the
%% standard library's first, run in main's process, so one that faults is
%% the program's fault; its modules are loaded here, where their order is
%% read from them. Report §6.9: the runner's monitor is made with the
%% spawn, so the entry process's cause, and the trace beside a fault
%% (§7.3, §11.2), reach it however soon the process ends.
%% Report §8.5, §11.2: an initializer's fault is reported under its
%% binding, and main's under main's site again once they have run.
entry_outcome(EntryPoint, Site, Options, Launch) ->
    Stdlib = stdlib_modules(),
    Init = maps:get(init, Options, fun() -> ok end),
    Node = maps:get(node, Options, fun() -> ok end),
    Entry = fun() ->
                %% report §8.6: the reaper asks whether it has died
                ets:insert(?LAUNCH, {entry_process, erlang:self()}),
                run_inits(Stdlib),
                Init(),
                %% report §8.7, §12.5: a node listens once its bindings
                %% have their values, a carrier that cannot start ending
                %% the run as a job that cannot start (refused/1), under
                %% the entry point's own site (§6.9)
                initializing(Site),
                Node(),
                EntryPoint()
            end,
    EntryProcess = spawn_with_monitors(Entry, Site,
                                       [{erlang:self(),
                                         #monitor{wrap = {raw, {entry_down, Launch}}}}], chained),
    case entry_end(EntryProcess, Launch) of
        {{fault, Cause, Trace}, FaultSite} when FaultSite =/= Site ->
            {initializer_fault, FaultSite, Cause, Trace};
        {Outcome, _} ->
            Outcome
    end.

%% The entry process's end, and its site then. Report §8.6, §12.1: a
%% deadlock, and a fault the runtime finds in a system process's work, fault
%% the entry process, whose end then comes as any process's does, reported
%% as every fault is (§11.2).
entry_end(EntryProcess, Launch) ->
    receive
        {{entry_down, Launch}, Site, ExitReason} ->
            {case {reason(ExitReason), ExitReason} of
                 {'Returned', _} -> ok;
                 {'Killed', _} -> killed;
                 {{'Fault', Cause}, {ern, fault, _, Trace}} -> {fault, Cause, Trace};
                 %% report §6.9: the host ended it, and no trace was kept
                 {{'Fault', Cause}, _} -> {fault, Cause, <<>>};
                 {Other, _} -> {fault, host_term(Other), <<>>}
             end, Site};
        {deadlock, Launch} ->
            found_fault(EntryProcess, <<"deadlock">>),
            entry_end(EntryProcess, Launch);
        {fault, Launch, Cause} ->
            found_fault(EntryProcess, Cause),
            entry_end(EntryProcess, Launch);
        {exit, Launch, Status} ->
            {{exit, Status}, none};
        {refused, Launch, Text} ->
            {{refused, Text}, none};
        {gone, Launch, Stream} ->
            {{gone, Stream}, none};
        {signal, Launch, {Signal, Word}} ->
            taken(Word),
            {{signal, Signal}, none}
    end.

%% Report Appendix E.23: the words after the module on `ern run`'s command
%% line, which the runner was given; none in the shell and under `ern
%% test` (§11.2).
-spec arguments() -> [binary()].
arguments() ->
    launch_field(#launch.arguments, []).

%% Report §8.6, Appendix E.23: Os.exit ends the program with its status,
%% the runner ending every process as it does at the entry process's end;
%% the caller waits for its own end there, inside foreign code for the
%% look, since the runner brings it (entered_foreign/0), and its own
%% subscription to the end goes first, since it is neither told nor
%% waited for, a caller that never returns answering nothing.
%%
%% Report §11.2: in the shell and under `ern test` it faults the caller
%% instead, and so it does in a
%% process of a session's on a node a shell is attached to, the one a
%% process of the runtime's own acts for among them (§11.2, screen_of/1);
%% but a process of the shell's own in the shell's own run, a plain shell's
%% or an attached shell's own node's, its local half among them, ends the
%% shell with the status (is_shells_own/1); on the node a session is
%% attached to, whose run is no shell's, one faults as the session's
%% processes do, and ends no node.
-spec exit_program(integer()) -> no_return().
exit_program(Status) ->
    case Status >= 0 andalso Status =< 255 of
        true -> ok;
        false -> fault(<<"an exit status is from 0 to 255">>)
    end,
    Faults = launch_field(#launch.exit, program) =:= fault,
    Ends = Faults andalso is_shells_own(current()),
    case not Ends andalso (Faults orelse screen_of(current()) =/= none) of
        true ->
            fault(format("exited with status ~B", [Status]));
        false ->
            {Runner, Launch} = launch_runner(),
            true = ets:delete(?TERMINATING, erlang:self()),
            Runner ! {exit, Launch, Status},
            entered_foreign(),
            receive after infinity -> ok end
    end.

%% Report §12.5, §8.6, §11.8: the run ended before `main` as a job that
%% cannot start, a node whose carrier did not (ern_carrier:start/1), Text
%% saying why, which the job says as its refusal once the end has told the
%% subscribers of Os.subscribeTermination and waited, as at any end
%% (told/3); the caller, the entry process, waits for its own end there, as
%% an Os.exit's caller does.
-spec refused(binary()) -> no_return().
refused(Text) ->
    {Runner, Launch} = launch_runner(),
    Runner ! {refused, Launch, Text},
    entered_foreign(),
    receive after infinity -> ok end.

input(Key, Options) ->
    case maps:find(Key, Options) of
        {ok, Next} -> fed(Next);
        error -> fun open_input/0
    end.

%% Report §12.1: standard output and standard error are written as the
%% bytes a program sends, UTF-8 text among them, so the host's streams take
%% bytes as they are while the program's streams run, from their start
%% until what was sent them is written; what they took before is put back
%% then (end_program/3).
bytes_out() ->
    lists:foldr(fun(Device, Taken) ->
                    case encoding(Device) of
                        none -> Taken;
                        Encoding ->
                            case io:setopts(Device, [{encoding, latin1}]) of
                                ok -> [{Device, Encoding} | Taken];
                                _ -> Taken
                            end
                    end
                end, [], [standard_io, standard_error]).

encoding(Device) ->
    try proplists:get_value(encoding, io:getopts(Device), none)
    catch _:_ -> none
    end.

restore_encodings(Encodings) ->
    lists:foreach(fun({Device, Encoding}) -> io:setopts(Device, [{encoding, Encoding}]) end,
                  Encodings).

%% Report §11.2: under `ern test` a deadlock is the fault of the test that
%% runs, not of the entry process; none after the test has ended.
-spec deadlock_victim(pid() | none) -> ok.
deadlock_victim(none) ->
    ets:delete(?LAUNCH, deadlock_victim),
    ok;
deadlock_victim(Pid) ->
    ets:insert(?LAUNCH, {deadlock_victim, Pid}),
    ok.

%% Report §11.2: the entry process of the launch in progress, by which
%% `ern test` knows its fault in a doc example's launch, where the
%% example's line carries it; none outside a launch.
-spec entry_process() -> pid() | none.
entry_process() ->
    case ets_lookup(?LAUNCH, entry_process) of
        [{_, Pid}] -> Pid;
        [] -> none
    end.

%% Report §8.6: the host's termination or hangup ends the run in progress
%% as the end of its entry process does; none when no run is in progress.
%% Once the end's wait is over, the runner, which writes out what the
%% streams hold, takes no word, and the signal ends the end at once here
%% (end_at_once/0). The word is sent before the table is read, and the
%% runner reads its mailbox once it has written the row (run_main/3), so
%% that a termination that comes as the wait ends is taken by one or both.
%%
%% The word carries a reference of its own, and the runner marks each word
%% it takes before the wait is over, the one that began the end or cut the
%% wait (taken/1), so that one termination never both begins or cuts the
%% wait and ends the end's flush, whatever the handler and the runner did
%% between the word and the read.
-spec signal(sigterm | sighup) -> ok | none.
signal(Signal) ->
    Word = make_ref(),
    case told_runner(signal, {Signal, Word}) of
        ok ->
            _ = is_wait_over() andalso not is_taken(Word) andalso end_at_once(),
            ok;
        none ->
            none
    end.

%% Report §8.6: a termination's word the runner took before the end's wait
%% was over, marked, and whether a word was.
taken(Word) ->
    true = ets:insert(?LAUNCH, {{taken, Word}}).

is_taken(Word) ->
    ets_lookup(?LAUNCH, {taken, Word}) =/= [].

%% Report §8.6: a termination once the end has begun ends the program at
%% once, with the status of what began the end: the processes that write
%% out what the program and the runtime said, standard output's, standard
%% error's and the sayer of the lines said later, are killed with what
%% they have not written, so that each wait of the end on them goes on at
%% their end (sink_flushed/1, wait_for_later/0, stopped_in_order/1, and the
%% shell's flush, ern_shell:flush_screen/0); the terminal's process writes
%% nothing more of its mode and gives the settings back without waiting for
%% the terminal to take what was written, so without the end of its paste
%% mode (ern_tty:at_once/1, §12.4); and the job writes out nothing more
%% (ended_at_once/0). Run by the signal's handler or by the
%% runner, either or both, so it can be run twice.
end_at_once() ->
    persistent_term:put({?MODULE, at_once}, true),
    Writers = [persistent_term:get({?MODULE, Name}, none) || Name <- [stdout, stderr]]
        ++ [erlang:whereis(?SAY_LATER)],
    lists:foreach(fun(Pid) -> is_pid(Pid) andalso exit(Pid, kill) end, Writers),
    ern_tty:at_once(persistent_term:get({?MODULE, terminal}, none)),
    true.

%% Report §8.6: whether a termination ended the last launch's end at once
%% (end_at_once/0), after which the job writes out nothing more.
-spec ended_at_once() -> boolean().
ended_at_once() ->
    persistent_term:get({?MODULE, at_once}, false).

%% Report §12.1, §8.6: a stream of the job's own that can no longer be
%% written, which ern_out finds, ends the run in progress as the run's own
%% stream that has gone ends it (stream/2); none when no run is in progress.
-spec stream_gone(stdout | stderr) -> ok | none.
stream_gone(Stream) ->
    told_runner(gone, Stream).

%% The runner of the run in progress sent {Tag, Launch, What}, ok, or none
%% where no run is in progress.
told_runner(Tag, What) ->
    case ets_lookup(?LAUNCH, launch) of
        [#launch{runner = Runner, tag = Launch}] ->
            case erlang:is_process_alive(Runner) of
                true -> Runner ! {Tag, Launch, What}, ok;
                false -> none
            end;
        [] ->
            none
    end.

%% Report §8.5, §11.2: the binding the calling process evaluates now, whose
%% site a fault while it does is reported under, as a spawn's is: the entry
%% process's as its program starts, and an evaluator's (evaluate/3), each a
%% process with a row. Outside a run there is no site to change. Report
%% §11.2: a shell's load's evaluator, as it begins its first binding, its
%% site written first, tells its caller once, so that the interrupt is
%% taken from then on, or is killed there, as `kill` kills it, where an
%% interrupt came before it was spawned (evaluate/3).
-spec initializing(binary()) -> 'Unit'.
initializing(Site) ->
    _ = try ets:update_element(?PROCESSES, erlang:self(), {#process_row.site, Site})
        catch error:badarg -> false
        end,
    case erlang:erase(?BEGINNING) of
        undefined -> ok;
        {Caller, Ref} -> Caller ! {Ref, begun};
        interrupted -> killed(erlang:self(), {ern, killed})
    end,
    ?UNIT.

%% The calling process's site, the binding it evaluates where it evaluates
%% one (initializing/1), and empty for a process the runtime did not start.
-spec site() -> binary().
site() ->
    case ets_lookup(?PROCESSES, erlang:self()) of
        [#process_row{site = Site}] -> Site;
        [] -> <<>>
    end.

%% Report §8.5, §11.2, Appendix E.28: the bindings of Units evaluated, each
%% unit's in its turn, in an evaluator spawned at Site, a process of the
%% runtime's own that heads a spawn chain of its own, so that what the
%% evaluation starts is known by it (started_by/1), while the caller waits
%% for it as a caller waits for an answer (§6.6). The evaluator's fault is
%% the load's answer and not a report's, and Process.live() leaves it out,
%% its row marked so as it is spawned (spawned/7). Report §12.1: where the
%% caller's chain has a session's screen, the evaluator writes the screen's
%% row for itself before a binding runs, so that what it starts writes
%% there too, and after a detach to the node's (drop_screens/1).
%%
%% Once the bindings have their values the evaluator ends, unless it owns
%% what a binding opened, a listener, a socket, a running program, a table
%% or a process started to end with it (Appendix D, E.18, E.21, E.23): it
%% then lives on until each process it owns has ended, until the program's
%% end where it owns a table, or until it is killed, as the entry process
%% lives through a program (§8.5) (evaluated_lives/1).
%%
%% The caller waits for an end it is told of, so that the load answers once
%% the evaluator has gone; for one that lives on the load answers at once,
%% and its later end reaches the caller no more (unwatched/2). Its screen's
%% row stays, since what the evaluation started is the session's until the
%% session ends (§12.1), which drops it.
%%
%% One whose binding faults catches the fault, answers it and ends, and one
%% ended from outside, killed or faulted by a deadlock in the caller's place
%% (deadlock/0), is told of by the caller's monitor, a raw one as the
%% runner's of the entry process is, which carries its site, the binding it
%% evaluated, and its end. `{evaluated, Evaluator}`, or `{ended, Evaluator,
%% Site, How}`, How `{faulted, Cause, Trace}`, the trace empty for one
%% ended from outside with none, or `killed`; the row of its screen
%% goes where the load is withdrawn (withdraw_load/2). A caller that meets a
%% restart asked for at its wait undoes this evaluation first, as a
%% binding's fault undoes it, and then restarts (§6.9).
%%
%% Report §11.2: Interrupt, a shell's, is the message in the caller's
%% mailbox that kills the evaluator as `kill` kills a process, so that its
%% end reads killed, or none. One that came before the evaluator is spawned
%% kills it as it begins its first binding, which its end names; one that
%% comes later is taken once the evaluator has begun its first binding, and
%% kills it wherever it runs then (initializing/1). Neither kills one that
%% begins none, its bindings all constants (§4.6). The interrupt is put back
%% once taken, so that the caller reads every interrupt that came, the one
%% that killed among them, and no later evaluation of the caller's takes it.
-spec evaluate([module()], binary(), term()) ->
          {evaluated, pid()} | {ended, pid(), binary(), {faulted, binary(), binary()} | killed}.
evaluate(Units, Site, Interrupt) ->
    Ref = make_ref(),
    Caller = erlang:self(),
    {Beginning, Phase} = beginning(Interrupt, {Caller, Ref}),
    Evaluator = evaluator(Units, Site, Caller, Ref, screen_of(current()), [{Caller, Ref}],
                          Beginning),
    case evaluation_waited(Evaluator, Ref, Interrupt, Phase) of
        evaluated ->
            {evaluated, Evaluator};
        {ended, BindingSite, How} ->
            {ended, Evaluator, BindingSite, How};
        {interrupted, _} = Interrupted ->
            evaluator_ended(Evaluator, Ref),
            words_flushed(Ref),
            _ = withdraw_load([Evaluator], Units),
            resumed(Interrupted)
    end.

%% Report §11.2: what the evaluator is given to do as it begins its first
%% binding, and the phase its caller's wait begins in (waited_end/4): with
%% no interrupt, nothing; where one came, which is put back, to be killed;
%% and else to tell Told.
beginning(none, _) ->
    {none, unbegun};
beginning(Interrupt, Told) ->
    receive
        Interrupt ->
            erlang:self() ! Interrupt,
            {interrupted, killed}
    after 0 ->
        {Told, unbegun}
    end.

%% What the evaluator told its caller under Ref and the caller did not
%% take, its outcome and that it began, taken.
words_flushed(Ref) ->
    receive {Ref, _} -> words_flushed(Ref) after 0 -> ok end.

%% Report Appendix E.28: Code.load's evaluation, evaluate/3's, settled by a
%% process of the runtime's own, its settler, which watches the caller from
%% before it spawns the evaluator, so that the load is whole or undone
%% however the caller ends. Where the caller ends before it hands the
%% settler what its wait came to, killed while it waits among the ways,
%% the settler undoes the load as a binding's fault does: the evaluator and
%% every process the evaluation started killed, the values the bindings
%% stored gone, and nothing loaded. Otherwise the settler makes the load
%% whole, its units marked initialized (§8.7), or undoes it, and answers.
%% Report §8.6: the caller's waits for the settler are on a process the
%% look cannot see deliver (entered_foreign/0); its wait for the evaluator
%% is the look's as evaluate/3's is. `evaluated`, or the binding's site and
%% how it ended.
-spec evaluate_load([module()], binary()) ->
          evaluated | {ended, binary(), {faulted, binary(), binary()} | killed}.
evaluate_load(Units, Site) ->
    Caller = erlang:self(),
    Ref = make_ref(),
    Word = make_ref(),
    Sink = screen_of(current()),
    Spawn = fun(Watchers) -> evaluator(Units, Site, Caller, Ref, Sink, Watchers, none) end,
    Settler = reaper_held(launch_reaper(),
                          fun() -> settler(Caller, {Word, Ref}, Spawn, Units) end),
    MonitorRef = erlang:monitor(process, Settler),
    entered_foreign(),
    Evaluator = try waited_settler(Word, MonitorRef) after left_foreign() end,
    %% report §7.4, §12.5: an evaluator the host's full table of processes
    %% kept the settler from spawning faults the caller as its own spawn
    %% would (spawn_with_monitors/4)
    is_pid(Evaluator) orelse erlang:error(Evaluator),
    Waited = evaluation_waited(Evaluator, Ref, none, unbegun),
    case Waited of
        {interrupted, _} -> unwatched(Evaluator, Ref);
        _ -> ok
    end,
    Settler ! {Word, Waited},
    entered_foreign(),
    Settled = try waited_settler(Word, MonitorRef) after left_foreign() end,
    erlang:demonitor(MonitorRef, [flush]),
    resumed(Settled).

%% The settler's word under Word, the evaluator it spawned or how it settled
%% the load; a settler that ended without it is a failure of the runtime's
%% (§7.4).
waited_settler(Word, MonitorRef) ->
    receive
        {Word, Said} -> Said;
        {'DOWN', MonitorRef, process, _, ExitReason} -> erlang:error({settler, ExitReason})
    end.

%% The settler: the caller watched, the evaluator spawned, watched by both,
%% and named to the caller, and the load settled as the caller's wait came
%% to, or undone where the caller ends first; or, where the host's table of
%% processes is full, `system_limit` named to the caller in the
%% evaluator's place, nothing loaded.
settler(Caller, {Word, Ref}, Spawn, Units) ->
    MonitorRef = erlang:monitor(process, Caller),
    Tag = make_ref(),
    try Spawn([{Caller, Ref}, {erlang:self(), Tag}]) of
        Evaluator ->
            Caller ! {Word, Evaluator},
            Settled = receive
                          {Word, Waited} ->
                              erlang:demonitor(MonitorRef, [flush]),
                              load_settled(Waited, Evaluator, Tag, Units);
                          {'DOWN', MonitorRef, process, Caller, _} ->
                              load_settled({interrupted, ended}, Evaluator, Tag, Units)
                      end,
            Caller ! {Word, Settled}
    catch
        error:system_limit -> Caller ! {Word, system_limit}
    end.

%% A load made whole, its units marked initialized, the settler's monitor of
%% an evaluator that lives on ended; or undone, as where a binding faults
%% (withdraw_load/2), once the evaluator has ended, killed where it
%% evaluates still (evaluator_ended/2).
load_settled(evaluated, Evaluator, Tag, Units) ->
    unwatched(Evaluator, Tag),
    lists:foreach(fun initialized/1, Units),
    evaluated;
load_settled(Undone, Evaluator, Tag, Units) ->
    evaluator_ended(Evaluator, Tag),
    _ = withdraw_load([Evaluator], Units),
    Undone.

%% Report §6.9, §11.2: the evaluator ended, killed where it runs still, and
%% its end taken from the reaper's notice under Tag, which the reaper gives
%% once it has taken every spawn the evaluator asked for before it ended,
%% so that withdraw_load/2 finds each process the evaluation started.
evaluator_ended(Evaluator, Tag) ->
    killed(Evaluator, {ern, killed}),
    receive {Tag, _, _} -> ok end.

%% Report §6.9: the restart the caller met at its wait, its priority
%% message taken there, met once the load is undone.
resumed({interrupted, restart}) -> restart_now();
resumed(Settled) -> Settled.

%% The evaluator of Units at Site, which tells Caller its outcome under Ref,
%% and whose end the reaper tells each of Watchers under its tag, as a raw
%% monitor tells it; Beginning, what it does as it begins its first
%% binding, or none (initializing/1).
%%
%% Appendix E.28, report §6.3: once every binding has its value, a fault
%% that stands in its mailbox, an initializer's wrap's among them, is met
%% before it answers, as a process meets one as its function returns
%% (met_at_return/0), and fails the load as a binding's fault does, at the
%% site of the last binding it evaluated. One that comes later, while it
%% lives on for what it owns, is not met (evaluated_lives/1).
evaluator(Units, Site, Caller, Ref, Sink, Watchers, Beginning) ->
    Evaluation = fun() ->
                     Sink =:= none orelse screen(erlang:self(), Sink),
                     Beginning =:= none orelse erlang:put(?BEGINNING, Beginning),
                     Outcome = try
                                   lists:foreach(fun(Unit) -> Unit:'$init'() end, Units),
                                   met_at_return()
                               of
                                   ok -> {evaluated, is_owner()}
                               catch
                                   Class:Error:Stack ->
                                       #fault{cause = Cause, trace = Trace} =
                                           met(Class, Error, Stack),
                                       {ended, site(), {faulted, Cause, Trace}}
                               end,
                     Caller ! {Ref, Outcome},
                     case Outcome of
                         {evaluated, true} -> evaluated_lives(#{});
                         _ -> ended
                     end
                 end,
    spawn_with_monitors(Evaluation, Site,
                        [{Watcher, #monitor{wrap = {raw, Tag}}} || {Watcher, Tag} <- Watchers],
                        evaluator).

%% The caller's wait for its evaluator, the monitor of one that lives on
%% ended (unwatched/2).
evaluation_waited(Evaluator, Ref, Interrupt, Phase) ->
    case waited_evaluation(Evaluator, Ref, Interrupt, Phase) of
        lives ->
            unwatched(Evaluator, Ref),
            evaluated;
        Waited ->
            Waited
    end.

%% Report §8.6, Appendix E.28: the caller's wait for its evaluator, an
%% Ernest wait for the look, under the LOAD key with the moment it began,
%% so that a deadlock faults the evaluator in its place (deadlock/0) and
%% Process.status reads the wait (status/1): `lives` for one that lives on;
%% `evaluated` for one that ended with its work, and the end of one whose
%% binding faulted, once its monitor tells the end; or the end of an
%% evaluator ended from outside, its site and its reason. A restart asked
%% of the caller is taken at this wait as at a call's, and interrupts the
%% load (§6.9); a fault that stands in the caller's mailbox does not reach
%% it (§6.3). Report §10, §12.9: the wait reads the messages that wait as
%% it begins, once a load.
waited_evaluation(Evaluator, Ref, Interrupt, Phase) ->
    _ = erlang:put(?LOAD, {Evaluator, monotonic()}),
    try
        waited_end(Evaluator, Ref, Interrupt, Phase)
    after
        erlang:erase(?LOAD)
    end.

%% Report §11.2: the wait in its Phase, `unbegun` until the evaluator
%% begins its first binding, `begun` once it has, when the interrupt is
%% taken, and `killed` once the interrupt has killed it or will as it
%% begins, the interrupt put back (evaluate/3). After the kill, an evaluator
%% that had finished its bindings answers as it ended: one that returned is
%% evaluated, and one the kill ended, since it lived on owning what a
%% binding opened, which ended with it, is killed.
waited_end(Evaluator, Ref, Interrupt, Phase) ->
    receive
        {Ref, begun} ->
            waited_end(Evaluator, Ref, Interrupt, begun);
        Interrupt when Phase =:= begun ->
            killed(Evaluator, {ern, killed}),
            erlang:self() ! Interrupt,
            waited_end(Evaluator, Ref, Interrupt, killed);
        {Ref, {evaluated, _}} when Phase =:= killed ->
            receive
                {Ref, _, normal} -> evaluated;
                {Ref, Site, ExitReason} -> ended_from_outside(Site, ExitReason)
            end;
        {Ref, {evaluated, true}} ->
            lives;
        {Ref, {evaluated, false}} ->
            receive {Ref, _, _} -> evaluated end;
        {Ref, {ended, _, _} = Ended} ->
            receive {Ref, _, _} -> Ended end;
        {Ref, Site, ExitReason} ->
            ended_from_outside(Site, ExitReason);
        '$ern_restart' ->
            {interrupted, restart}
    end.

%% The end of an evaluator ended from outside, at the site of the binding
%% it evaluated: killed, or faulted with its cause and its trace, empty
%% where it had none.
ended_from_outside(Site, ExitReason) ->
    Trace = case ExitReason of
                {ern, fault, _, FaultTrace} -> FaultTrace;
                _ -> <<>>
            end,
    {ended, Site, case reason(ExitReason) of
                      'Killed' -> killed;
                      {'Fault', Cause} -> {faulted, Cause, Trace};
                      Other -> {faulted, atom_to_binary(Other), Trace}
                  end}.

%% Report Appendix E.28: whether the evaluator owns what a binding opened: a
%% listener, a socket, a running program or an open file, each of which
%% watches its owner from before its address is given out, and stops when it
%% is given to another (Appendix E.17, E.18, E.23), a process it started to
%% end with it (E.21), or a table it made that it still owns (Appendix D):
%% what `Process.owned` and `Ets.ownedCount` answer of it (owned/1,
%% owned_tables/1), but a running program whose program has exited and a
%% socket whose connection has closed, which are spent (spent/1). What
%% watches it and what it keeps are its own, and whom a watcher's row names
%% its owner and what is spent the runtime's table says, so the question
%% reads no other process's state.
is_owner() ->
    Self = erlang:self(),
    kept_alive_by(Self) =/= [] orelse owned_tables(Self) > 0.

%% What the evaluator Pid owns that keeps it alive: what it owns, but what
%% is spent.
kept_alive_by(Pid) ->
    [Owned || Owned <- owned(Pid), not is_spent(Owned)].

%% Report Appendix E.28: an evaluator that owns what a binding opened,
%% which lives on until each process it owns has ended or is spent, a
%% listener, a socket, a running program, an open file or a proxy's, and
%% ends then as one that owned nothing ends; one that owns a table lives
%% until the program's end or until it is killed, since nothing tells a
%% table's end.
%%
%% Watched holds a monitor of each process it has owned, by its reference.
%% At each end among them, and as one tells it it is spent, it reads what
%% it owns again, as is_owner/0 reads it, so that a process given to it
%% meanwhile is found and watched too; a process given away from it stays
%% watched, and the evaluator learns it owns it no more at that process's
%% end or at another's.
-spec evaluated_lives(#{reference() => pid()}) -> ended.
evaluated_lives(Watched) ->
    Self = erlang:self(),
    case {kept_alive_by(Self), owned_tables(Self)} of
        {[], 0} ->
            ended;
        {Owned, 0} ->
            Watching = watching(Owned, Watched),
            receive
                {'DOWN', MonitorRef, process, _, _} when is_map_key(MonitorRef, Watching) ->
                    evaluated_lives(maps:remove(MonitorRef, Watching));
                {spent, _} ->
                    evaluated_lives(Watching)
            end;
        _ ->
            receive after infinity -> ended end
    end.

%% Watched, with a monitor of each of Owned it does not watch yet.
watching(Owned, Watched) ->
    Watching = maps:values(Watched),
    maps:merge(Watched, maps:from_list([{erlang:monitor(process, Pid), Pid}
                                        || Pid <- Owned, not lists:member(Pid, Watching)])).

%% The caller's monitor of the evaluator that lives on ended, so that no
%% end of it reaches the caller's mailbox: one the reaper told before the
%% monitor ended is taken.
unwatched(Evaluator, Ref) ->
    Asked = make_ref(),
    launch_reaper() ! {demonitor, Evaluator, erlang:self(), erlang:self(), Asked},
    receive {Asked, demonitored} -> ok end,
    receive {Ref, _, _} -> ok after 0 -> ok end.

%% Report Appendix G.1, E.28: a table the calling process made, kept among
%% the tables it made, so that what it owns is known (owned_tables/1,
%% is_owner/0). `Ets.new` tells it, and answers the table.
-spec made_table(term()) -> term().
made_table(Table) ->
    Self = erlang:self(),
    owned_listed(?TABLES, Table, fun(Made) -> ets:info(Made, owner) =:= Self end),
    Table.

%% Report Appendix E.21: Process, which the calling process started to end
%% with it, kept among such processes, so that `Process.owned` finds it
%% (owned/1). It is the function of the runtime's own by which a process is
%% started to end with another, which the report does not state and the
%% toolchain's libraries alone bind, a proxy's (G.7).
-spec ends_with_caller(pid()) -> 'Unit'.
ends_with_caller(Process) ->
    owned_listed(?ENDING, Process, fun erlang:is_process_alive/1),
    ?UNIT.

%% Item listed under Key in the calling process's own dictionary, newest
%% first, beside the count listed and the count at which those no longer
%% held, by Holds, are dropped: twice those held at the last drop, so that
%% the list stays within twice what the process holds and each listing
%% pays a constant share of the drops.
owned_listed(Key, Item, Holds) ->
    {Items, Count, Limit} = case erlang:get(Key) of
                                undefined -> {[], 0, ?LISTED_FLOOR};
                                Kept -> Kept
                            end,
    _ = case Count + 1 >= Limit of
            true ->
                Held = [Item | lists:filter(Holds, Items)],
                erlang:put(Key, {Held, length(Held), max(?LISTED_FLOOR, 2 * length(Held))});
            false ->
                erlang:put(Key, {[Item | Items], Count + 1, Limit})
        end,
    ok.

%% Report Appendix E.21, E.17, E.18, E.23: the processes that end with Pid:
%% each listener, socket, running program and open file it owns, which
%% watches its owner from before its address is given out until it is given
%% to another (opened/3), and each process it started to end with it
%% (ends_with_caller/1); none once it has ended, and none for a process of
%% another node. Such a resource watches a process too while that process
%% waits in a read or an accept of it, and the host lists a watcher once
%% for each monitor, so each watcher is read once, and kept where its row
%% in the runtime's table names Pid its owner (owner_of/1). What watches it
%% and what it keeps are its own state, and the rows the runtime's, read
%% here, and no other process's.
-spec owned(pid()) -> [pid()].
owned(Pid) when node(Pid) =:= node() ->
    case erlang:process_info(Pid, [monitored_by, {dictionary, ?ENDING}]) of
        [{monitored_by, Watchers}, {_, Ending}] ->
            [Watcher || Watcher <- lists:usort(Watchers), is_pid(Watcher),
                        owner_of(Watcher) =:= Pid]
                ++ [Process || Process <- kept_items(Ending), erlang:is_process_alive(Process)];
        undefined ->
            []
    end;
owned(_) ->
    [].

%% Report Appendix G.1: how many tables Pid made that it still owns, read
%% from what it keeps of the tables it made (made_table/1); 0 once it has
%% ended, and for a process of another node.
-spec owned_tables(pid()) -> non_neg_integer().
owned_tables(Pid) when node(Pid) =:= node() ->
    case erlang:process_info(Pid, {dictionary, ?TABLES}) of
        {_, Made} -> length([Table || Table <- kept_items(Made), ets:info(Table, owner) =:= Pid]);
        undefined -> 0
    end;
owned_tables(_) ->
    0.

kept_items({Items, _, _}) -> Items;
kept_items(undefined) -> [].

%% Report §11.2, Appendix E.28: a refused load undone: every process its
%% evaluators started, directly or through one they started, killed
%% (kill_started/1), and then each evaluator that lives on, an earlier
%% module's of a shell's load, and waited for, the row of each evaluator's
%% screen dropped; and the values the bindings of Units stored gone, so
%% that a unit the node held and had not evaluated is without them as
%% before. The units a load brought stay loaded, out of reach (§11.2). The
%% spawn sites of the processes killed.
-spec withdraw_load([pid()], [module()]) -> [binary()].
withdraw_load(Evaluators, Units) ->
    Keys = lists:append([ern_code:binding_keys(Unit) || Unit <- Units]),
    Sites = kill_started(Evaluators),
    kill_all([Evaluator || Evaluator <- Evaluators, erlang:is_process_alive(Evaluator)]),
    lists:foreach(fun drop_screen/1, Evaluators),
    lists:foreach(fun persistent_term:erase/1, Keys),
    Sites.

%% Report §8.5, §11.2: a top-level binding's value, which '$init'/0 put.
%% One that has none, since its load did not finish, a faulting reload's
%% or a refused load's, whose evaluator or caller may have been killed
%% with nothing faulting, faults its reader (§11.2).
-spec binding(term()) -> term().
binding(Key) ->
    case persistent_term:get(Key, '$unevaluated') of
        '$unevaluated' -> fault(<<"the binding has no value, since its load did not finish">>);
        Value -> Value
    end.

%% Report §8.7: a top-level binding's value, kept under Key, in the run in
%% progress, as a peer's spawn finds it (ern_code:absent_binding/2): its
%% value where the initializers of its unit have run, and absent where they
%% have not, or where its load did not finish (§8.5, §11.2).
-spec binding_value(module(), term()) -> {value, term()} | absent.
binding_value(Unit, Key) ->
    case is_initialized(Unit) of
        true ->
            case persistent_term:get(Key, '$unevaluated') of
                '$unevaluated' -> absent;
                Value -> {value, Value}
            end;
        false ->
            absent
    end.

%% Report §8.7, §11.2: whether a unit's initializers have run in the run in
%% progress, by the run's start or the shell's load or reload, so that the
%% code table answers a peer from a unit whose bindings have their values
%% (ern_code). Outside a run there is no table, and none has.
-spec is_initialized(module()) -> boolean().
is_initialized(Unit) ->
    try ets:member(?INITIALIZED, Unit) catch error:badarg -> false end.

%% Report §6.9: a function that runs F, and on a fault runs it again in the
%% same process, until the limit's restarts within its milliseconds have
%% happened, when the next fault ends the process with its cause, or after
%% every fault where the limit is Unlimited. Only a fault restarts, or a
%% restart asked for (restartable/0): a kill and the program's end are exit
%% signals, which no try catches, and F returning ends it as any process
%% ends.
%%
%% Report §6.9: called in a process of the runtime's own that applies
%% a function for another (acting_for/1), a wrap's delivery, the terminal's
%% courier, the process kept for an adapted address or a checker (§8.4),
%% it faults before anything of the restart begins, a fault of the process
%% the function delivers to, which meets it as it meets any such fault
%% (§6.3, §6.5). An adapted address's function that a send applies runs in
%% the sender, which it restarts.
-spec restarting({'RestartLimit', integer(), integer()} | 'Unlimited', fun(() -> term())) ->
          fun(() -> term()).
restarting(Limit, F) ->
    Allowed = case Limit of
                  'Unlimited' -> unlimited;
                  {'RestartLimit', Restarts, Within} -> {max(Restarts, 0), max(Within, 1)}
              end,
    fun() ->
        erlang:get(?ACTING) =:= undefined
            orelse fault(<<"restart in a function the runtime applies">>),
        Level = restartable(),
        try
            restarts(F, Allowed, [], Level)
        after
            Level =:= outer andalso unrestartable()
        end
    end.

%% Report §6.9, Appendix E.22: a restarting process can be asked to restart,
%% by a priority message to an alias of its own, taken before its other
%% messages at a receive or a load's wait, and by an ask that reaches a
%% call's wait or a sleep (ask_restart/1). The outermost restarting
%% function of the process is the one asked, and the one whose start
%% start_cause/0 tells; one nested in it is neither. The outermost puts its
%% #restartable{} in the process's own dictionary (?START), where the
%% process reads whether a restarting function runs and a supervisor finds
%% what it asks by.
restartable() ->
    case get(?START) of
        undefined ->
            _ = put(?START, #restartable{cause = 'First', alias = erlang:alias([priority]),
                                         asks = atomics:new(1, [])}),
            outer;
        _ ->
            inner
    end.

%% The outermost restarting function begins again, for Cause.
started_again(Cause) ->
    Restartable = get(?START),
    _ = put(?START, Restartable#restartable{cause = Cause}),
    ok.

%% The outermost restarting function has ended: the process is no longer
%% asked to restart, its alias gone, so that no ask reaches it after. Report
%% §10, §12.9: each request that came as the function returned is taken, so
%% that no later outermost function's receive takes it as its own, by reads
%% of the mailbox for its priority message alone, and not by the count,
%% since an ask sent as it returns may not be counted yet. A priority
%% message stands before every ordinary one, so the read that finds none
%% more is the one read of the whole mailbox.
unrestartable() ->
    #restartable{alias = Alias} = erase(?START),
    erlang:unalias(Alias),
    asks_dropped().

asks_dropped() ->
    receive '$ern_restart' -> asks_dropped() after 0 -> ok end.

%% Report §6.9: the clause every receive has for a restart asked for, its
%% priority message taken, which the process counts (#restartable{}).
-spec restart_now() -> no_return().
restart_now() ->
    ask_taken(),
    throw('$ern_restart').

%% Report §6.9: a restart asked through a wait's reference
%% (is_ask_current/2), which counts nothing: its priority message came
%% before it, and the outermost function's restart, which this begins,
%% counts that as it empties the mailbox (emptied/1).
-spec restart_by_reference() -> no_return().
restart_by_reference() ->
    throw('$ern_restart').

%% Report §6.9, §10, §12.9: a call's wait and a sleep, their reference noted
%% where an asker reads it, take an ask counted before (ask_restart/1):
%% where the asks counted pass the priority messages taken, one is sent and
%% not yet taken, and the wait takes it, by a receive of that message
%% alone, which priority places first, and restarts. A process that runs
%% no restarting function reads its dictionary once. `make bench`'s model
%% of a call reads it as call/4 does (test/bench/ern_call_costs.erl).
-spec ask_before() -> ok.
ask_before() ->
    case erlang:get(?START) of
        undefined ->
            ok;
        #restartable{asks = Asks, taken = Taken} ->
            case atomics:get(Asks, 1) > Taken of
                true -> receive '$ern_restart' -> restart_now() end;
                false -> ok
            end
    end.

%% Report §6.9: whether an ask a wait took through its reference restarts:
%% one asked of the outermost restarting function the process runs now,
%% Outermost its alias, and not of one it has returned from; whose Number
%% passes the priority messages taken, since one at or below it was met by
%% the restart that took its priority message, and the wait goes on.
is_ask_current(Outermost, Number) ->
    case erlang:get(?START) of
        #restartable{alias = Outermost, taken = Taken} -> Number > Taken;
        _ -> false
    end.

%% Appendix E.22: the supervisor's request that a child restart, and
%% whether it was made; a process that has ended, or has not yet begun to
%% run what restarts, is not asked, and the supervisor waits for none such.
%% What it asks by is read of the child's dictionary (restartable/0), a
%% question the supervisor asks only as a group restarts. A child runs on
%% its supervisor's node (§8.7).
%%
%% Report §6.9, §10, §12.9: the ask is the priority message, then one more
%% ask counted, then, where the child waits in a call, a sleep or a wait of
%% Test's, the ask's number sent through the reference its wait takes it
%% by, in that order.
%% A wait the child noted before the read here is reached through its
%% reference; one noted after it reads the count after it, which the add
%% passed, and takes the priority message the send placed first
%% (ask_before/0).
-spec ask_restart(pid()) -> boolean().
ask_restart(Pid) when node(Pid) =:= node() ->
    case erlang:process_info(Pid, {dictionary, ?START}) of
        {_, #restartable{alias = Alias, asks = Asks}} ->
            erlang:send(Alias, '$ern_restart', [priority]),
            Number = atomics:add_get(Asks, 1, 1),
            case erlang:process_info(Pid, [{dictionary, ?CALL}, {dictionary, ?ASK_ALIAS}]) of
                [{_, #call{reply = Reply}}, _] -> Reply ! {Reply, restart, Alias, Number};
                [_, {_, Waits}] when is_reference(Waits) -> Waits ! {Waits, restart, Alias, Number};
                _ -> ok
            end,
            true;
        _ ->
            false
    end.

%% Appendix E.22: why the restarting function the caller runs in began:
%% the first time, after a fault, or because it was asked.
-spec start_cause() -> 'First' | 'AfterFault' | 'Asked'.
start_cause() ->
    case get(?START) of
        undefined -> 'First';
        #restartable{cause = Cause} -> Cause
    end.

%% Appendix E.22: whether a restarting function already runs in the calling
%% process, its outermost one, which a child's function would nest in: the
%% outermost's start cause stands while it runs (restartable/0).
-spec is_restarting() -> boolean().
is_restarting() ->
    get(?START) =/= undefined.

%% Appendix E.22: whether a process runs on the caller's node, where a
%% supervisor and its children run (§8.7).
-spec on_this_node(pid()) -> boolean().
on_this_node(Pid) ->
    node(Pid) =:= node().

%% Appendix E.22: where a process stands in the order the runtime spawned
%% its processes, 0 for one it did not start, which stands first.
-spec spawn_order(pid()) -> non_neg_integer().
spawn_order(Pid) ->
    case ets_lookup(?PROCESSES, Pid) of
        [#process_row{spawn_order = SpawnOrder}] -> SpawnOrder;
        _ -> 0
    end.

%% Report Appendix E.24, §6.9: Begun is the run's start, after which a
%% capture begun and a resource opened are the run's own (captures_ended/1,
%% opened_since/1); a restart takes the next run's (fresh_run/2).
restarts(F, Allowed, Times, Level) ->
    restarts(F, Allowed, Times, Level, erlang:unique_integer([monotonic])).

restarts(F, Allowed, Times, Level, Begun) ->
    try
        F()
    catch
        throw:'$ern_restart' when Level =:= outer ->
            %% report §6.9: a restart asked for is no fault, counts against
            %% no limit, and is not reported; the calls waiting on the
            %% process end as at a fault
            started_again('Asked'),
            Begun1 = fresh_run(Begun, Level),
            restarted(asked),
            tell_restart_monitors(),
            restarts(F, Allowed, Times, Level, Begun1);
        throw:'$ern_restart' ->
            throw('$ern_restart');
        Class:Error:Stack ->
            Fault = met(Class, Error, Stack),
            %% report §8.6: a fault as the program ends is not restarted
            %% and not reported; the process ends with the program
            is_program_ending(erlang:self()) andalso end_with_program(),
            case within_limit(Allowed, Times) of
                {true, Recent} ->
                    %% report §11.2: a fault after which the process
                    %% restarts is reported as one
                    launch_reaper() ! {report, erlang:self(), site(), Fault},
                    Begun1 = fresh_run(Begun, Level),
                    restarted({fault, Fault#fault.cause}),
                    tell_restart_monitors(),
                    Level =:= outer andalso started_again('AfterFault'),
                    restarts(F, Allowed, Recent, Level, Begun1);
                false ->
                    %% raised again as the fault it is, for run/1 to end the
                    %% process with, its trace and its moment kept
                    throw({ern, Fault})
            end
    end.

%% Report §6.9: a restart begins a new run with no value of the old, and
%% answers the new run's start, taken first. The captures and the tracers
%% of Test.reaches the run began after Begun end first, as at the
%% process's end (captures_ended/1, tracers_ended/1, Appendix E.24), and
%% then what the run opened (opened_ended/1).
%%
%% What the process asked the runtime for is canceled, with what is on its
%% way to it: its alarms by the clock and its keys by the terminal, each
%% with the deliveries it started to the process, and then its monitors and
%% its subscriptions to faults and to the program's end by the reaper, with
%% the deliveries to it whoever started them; then its mailbox is emptied
%% (emptied/1), before the calls waiting on it are told they have ended
%% (restarted/1),
%% so that the request of an ended call is not taken by the new run, and
%% before its restart monitors are told (tell_restart_monitors/0), so that
%% what a watcher sends once it has its Restarted is the new run's.
%%
%% The clock, the terminal and the gateway are asked at once, and the
%% reaper once each of them has answered, so that a monitor a delivery of
%% the clock's or the terminal's asked for is canceled with the process's
%% own, or never made where the delivery had ended (monitor_asked/5); each
%% is monitored, so that one that has died holds up no restart. No end's
%% teller is asked: a delivery a teller starts once the reaper has answered
%% finds the subscription it was to tell gone, and delivers nothing to the
%% new run (told_run/4).
fresh_run(Begun, Level) ->
    %% report §6.9: the new run's start, taken before the old run's
    %% resources are read, so that one that opens after the read is the new
    %% run's (opened_now/1)
    Begun1 = erlang:unique_integer([monotonic]),
    %% report §8.6: an answer on its way from a system process is no
    %% message the look sees in flight, and a delivery waited for is a
    %% source until it ends
    entered_foreign(),
    try
        captures_ended(Begun),
        tracers_ended(Begun),
        opened_ended(Begun),
        new_run_told([system_process(clock), system_process(terminal)] ++ gateways()),
        new_run_told([launch_reaper()]),
        emptied(Level)
    after
        left_foreign()
    end,
    Begun1.

%% Report §6.9, Appendix E.17, E.18, E.23: what the calling process opened
%% during the run that began at Begun, and has given to no other process,
%% ended before the new run begins: each socket, running program and open
%% file killed as a kill ends it, and each listener closed as
%% `Tcp.closeListener` closes it, its accepts answered `Left(Closed)`; all
%% asked first, and then each waited for until its process has ended, a
%% listener once its host socket has closed and each accept's worker has
%% ended, or until a socket or a running program has answered that it was
%% given away (run_kept/2). One that has died holds up nothing. What its
%% process leaves to the host, a closer's bytes, an open file's read and a
%% program's reaping, is waited for by no restart.
opened_ended(Begun) ->
    Ending = [ending(Pid) || Pid <- opened_since(Begun)],
    lists:foreach(fun(MonitorRef) ->
                      receive
                          {'DOWN', MonitorRef, process, _, _} -> ok;
                          {MonitorRef, kept} -> erlang:demonitor(MonitorRef, [flush])
                      end
                  end, Ending).

%% Pid, a resource of the old run, watched and asked to end: a listener to
%% close, as `Tcp.closeListener` asks, its reply answered by no one, as
%% the call's is not; an open file killed (killed/2); and a socket or a
%% running program asked by a message of the calling process's own, which
%% it takes after each give the process sent it before, so that it decides
%% whether it is still the run's once those gives are taken (run_kept/2).
ending(Pid) ->
    MonitorRef = erlang:monitor(process, Pid),
    case {is_listener(Pid), is_open_file(Pid)} of
        {true, _} -> Pid ! {'CloseListener', none};
        {_, true} -> killed(Pid, {ern, killed});
        _ -> Pid ! {'$ern_run_ended', erlang:self(), MonitorRef}
    end,
    MonitorRef.

%% Report §6.9, Appendix E.18, E.23: a socket's or a running program's
%% answer to the restart of Owner, which watches it by RestartRef
%% (ending/1): false where its row still names Owner and is not given, and
%% the caller then ends as a kill ends it; true where a give took it from
%% the run, and Owner is told it is kept.
-spec run_kept(pid(), reference()) -> boolean().
run_kept(Owner, RestartRef) ->
    case ets_lookup(?HELD, {opened, erlang:self()}) of
        [{_, Owner, Moment}] when Moment =/= given ->
            false;
        _ ->
            Owner ! {RestartRef, kept},
            true
    end.

%% Report §6.9: the listeners, sockets, running programs and open files the
%% calling process opened since Begun, and has given to no other process:
%% found as owned/1 finds what a process owns, by what watches it, so that
%% a process that opened nothing pays that one read, and kept where its
%% row names the process its owner and is not given, and opened after
%% Begun or opens now (opened_now/1). One given back to the process by
%% another stays given.
opened_since(Begun) ->
    Self = erlang:self(),
    {monitored_by, Watchers} = erlang:process_info(Self, monitored_by),
    [Watcher || Watcher <- lists:usort(Watchers), is_pid(Watcher),
                is_opened_since(Watcher, Self, Begun)].

is_opened_since(Pid, Owner, Begun) ->
    case ets_lookup(?HELD, {opened, Pid}) of
        [{_, Owner, opening}] -> true;
        [{_, Owner, Moment}] -> is_integer(Moment) andalso Moment > Begun;
        _ -> false
    end.

%% Each of Pids asked to take the restart of the calling process, and
%% waited for until it has answered or ended.
new_run_told(Pids) ->
    Self = erlang:self(),
    Asked = [begin
                 MonitorRef = erlang:monitor(process, Pid),
                 Pid ! {new_run, Self, MonitorRef},
                 MonitorRef
             end || Pid <- Pids],
    lists:foreach(fun(MonitorRef) ->
                      receive
                          {MonitorRef, fresh} -> erlang:demonitor(MonitorRef, [flush]);
                          {'DOWN', MonitorRef, process, _, _} -> true
                      end
                  end, Asked).

%% Report §6.9: the restarting process's restart monitors told, once its
%% mailbox is emptied and the calls waiting on it have ended: the reaper
%% places each one's Restarted through a delivery of its own
%% (delivered_restart/2), and the process waits until each has ended before
%% the new run begins, so that the Restarted reaches its watcher before
%% anything the new run sends; a wrap that does not finish holds up the
%% restart. The reaper is monitored, so that one that has died holds up no
%% restart.
%%
%% Report §8.7, *A restart*: "A restart (§6.9) is told by the restarting
%% process's node to each other node with a process that monitors the
%% restarting one when the restart reads them, after it has ended its calls
%% (§6.9)"; each node is asked by a frame before the deliveries here are
%% waited for (ern_peer:restart_told/1), and "the restart waits for each
%% answer as it waits for a wrap on its own node; a loss, or the node's end
%% (**Its start and its end**), ends the wait" (ern_peer:watchers_told/1).
%% Report §8.6: a delivery waited for is a source until it ends, and a
%% peer's answer is none the look sees coming. Report Appendix E.21: the
%% wait is marked as a wait on a peer, which Process.status reads
%% (peer_wait/1).
tell_restart_monitors() ->
    Reaper = launch_reaper(),
    ReaperRef = erlang:monitor(process, Reaper),
    Reaper ! {tell_restart_monitors, erlang:self(), ReaperRef},
    Asked = [ern_peer:restart_told(Node) || Node <- watching_nodes()],
    entered_foreign(),
    peer_wait(monotonic()),
    try
        Deliveries = receive
                         {ReaperRef, told, Delivered} ->
                             erlang:demonitor(ReaperRef, [flush]),
                             Delivered;
                         {'DOWN', ReaperRef, process, _, _} ->
                             []
                     end,
        lists:foreach(fun(Delivery) ->
                          MonitorRef = erlang:monitor(process, Delivery),
                          receive {'DOWN', MonitorRef, process, _, _} -> ok end
                      end, Deliveries),
        lists:foreach(fun ern_peer:watchers_told/1, Asked)
    after
        peer_waited(),
        left_foreign()
    end.

%% Report §8.7, *A restart*: the other nodes with a process that monitors
%% the calling process when the restart reads them, each once, "a
%% watcher's node, whose runtime holds the watcher's monitor, and a
%% caller's whose call's end has not reached it (§6.6)": as the host lists
%% the processes that monitor this one, a node's reaper among them, which
%% holds the monitors of the node's processes, and a caller, whose call
%% monitors its callee until its end, a port and a resource that monitor
%% it left out.
watching_nodes() ->
    {monitored_by, Monitoring} = erlang:process_info(erlang:self(), monitored_by),
    lists:usort([node(Pid) || Pid <- Monitoring, is_pid(Pid), node(Pid) =/= node()]).

%% Report §6.9, Appendix E.22: the mailbox emptied as a restart begins. The
%% outermost restarting function's restart takes each priority message of a
%% restart asked for with the rest, counted as taken (#restartable{}), since
%% it meets that ask: one taken through a wait's reference
%% (restart_by_reference/0), or one the process faulted before it took. A
%% restart of one nested in it leaves each where it stands, uncounted,
%% since the restart asked for runs the outermost function again, not the
%% inner one: the next wait takes it, a receive and a load's wait by its
%% message and a call's wait and a sleep by the count (ask_before/0).
emptied(outer) ->
    receive
        '$ern_restart' -> ask_taken(), emptied(outer);
        _ -> emptied(outer)
    after 0 -> ok
    end;
emptied(inner) ->
    receive
        Message when Message =/= '$ern_restart' -> emptied(inner)
    after 0 -> ok
    end.

%% One more priority message taken by the process, a restart asked of the
%% outermost restarting function it runs.
ask_taken() ->
    case get(?START) of
        #restartable{taken = Taken} = Restartable ->
            _ = put(?START, Restartable#restartable{taken = Taken + 1}),
            ok;
        undefined ->
            ok
    end.

%% Report §8.7: a node's gateway, by the name it registers (ern_gateway),
%% the one place its process is found, as a list of it alone, or of none
%% before it starts and on a node started without `--config-dir`; a
%% restart asks it too, so that every call's note that came before it is
%% recorded when the restart reads them.
-spec gateways() -> [pid()].
gateways() ->
    case erlang:whereis(ern_gateway) of
        undefined -> [];
        Gateway -> [Gateway]
    end.

%% Report §6.9: whether a fault now is restarted, and the times of the
%% restarts within the window then; Unlimited keeps no time.
within_limit(unlimited, _) ->
    {true, []};
within_limit({Restarts, Within}, Times) ->
    Now = monotonic(),
    Recent = [Time || Time <- Times, Now - Time < Within],
    case length(Recent) < Restarts of
        true -> {true, [Now | Recent]};
        false -> false
    end.

%% Report §6.6, §6.9: a restart ends every call waiting on the process, each
%% caller told how, `asked` or `{fault, Cause}`, which a callForever faults
%% with as it says (call_forever/3). Report §8.7: a compute's process that
%% restarts runs its function again, and its caller waits on for the value,
%% so its row is no call the restart ends.
restarted(How) ->
    Self = erlang:self(),
    Callers = try ets:select(?CALLEES, [{{{Self, '$1'}, '$2'}, [{is_reference, '$2'}],
                                         [{{'$1', '$2'}}]}])
              catch _:_ -> []
              end,
    lists:foreach(fun({Caller, Reply}) ->
                      ets:delete(?CALLEES, {Self, Caller}),
                      %% report §8.7: a caller of another node's note, used
                      ets:delete(?NOTES, {node(Reply), Reply}),
                      Reply ! {Reply, restarted, How}
                  end, Callers).

%% Report §8.6: every local process ends with ProgramEnd, what each capture
%% whose caller ended took is written back (Appendix E.24), the sinks'
%% output is flushed, the system processes and the reaper are stopped, and
%% the terminal goes back as the program found it (§12.1). The answer is
%% the streams that could not be flushed, standard output's first. What
%% the run's processes sent the runner meanwhile is read after (run_main/3).
end_program(Reaper, System, Encodings) ->
    Ref = make_ref(),
    MonitorRef = erlang:monitor(process, Reaper),
    Reaper ! {end_program, erlang:self(), Ref},
    Living = receive
                 {Ref, ended, Count} ->
                     Count;
                 {'DOWN', MonitorRef, process, _, _} ->
                     Rows = live_rows(),
                     lists:foreach(fun(#process_row{pid = Pid}) ->
                                       exit(Pid, {ern, program_end})
                                   end, Rows),
                     length(Rows)
             end,
    erlang:demonitor(MonitorRef, [flush]),
    wait_for_collectors(),
    Gone = [Name || Name <- [stdout, stderr],
                    sink_flushed(proplists:get_value(Name, System)) =:= gone],
    %% report §12.1, §12.5, §11.2: the program's output written, and the
    %% lines said later during the launch (say_later/2), the host's streams
    %% take text again, and a line of the toolchain's own said from here on
    %% goes to the job's own standard error (say/2); the streams are
    %% stopped in order, so that a line sent the moment before is written
    %% by standard error's process where it came before the stop, and by
    %% its sayer where it came after
    wait_for_later(),
    restore_encodings(Encodings),
    true = ets:update_element(?LAUNCH, launch, {#launch.stderr, none}),
    {Streams, Others} = lists:partition(fun({Name, _}) -> lists:member(Name, [stdout, stderr]) end,
                                        System),
    lists:foreach(fun({_, Pid}) -> stopped_in_order(Pid) end, Streams),
    %% report §12.1: the terminal given back by its process, whose holder
    %% of the settings the program found is there from the subscription,
    %% so that the end opens nothing (ern_tty:restore/1)
    case ets:lookup(?LAUNCH, reading) of
        [{reading, keys}] -> ern_tty:restore(proplists:get_value(terminal, System));
        _ -> ok
    end,
    %% each ended before the table goes, which the reaper reads
    lists:foreach(fun stop/1, [Pid || {_, Pid} <- Others] ++ [Reaper]),
    %% the launch's row goes with its table, so that a signal after the run
    %% has nothing to end (signal/1), and an adapted address the run made
    %% is dead (adapted_way/2)
    lists:foreach(fun ets:delete/1, tables()),
    {Gone, Living}.

%% Report Appendix E.24, §8.6: each collector that has not ended told that
%% the run ends, and waited for. It writes back what it took, as at its
%% caller's end, through the streams, which run until the end stops them
%% (collect/3). Its caller may outlive the run's processes: a process kept
%% for an adapted address a peer sends to runs the address's function,
%% its target's end does not end it, and it ends only as the reaper is
%% stopped, after the streams (kept/1).
wait_for_collectors() ->
    lists:foreach(fun({Collector}) ->
                      MonitorRef = erlang:monitor(process, Collector),
                      Collector ! ending,
                      receive {'DOWN', MonitorRef, process, _, _} -> ok end
                  end, ets:tab2list(?COLLECTORS)).

%% A sink's pending output written, or the stream gone (stream/2).
sink_flushed(Sink) ->
    Ref = make_ref(),
    MonitorRef = erlang:monitor(process, Sink),
    Sink ! {flush, erlang:self(), Ref},
    %% a sink that died has nothing left to flush, and waiting for it would
    %% hold the program open
    Flushed = receive
                  {Ref, Answer} -> Answer;
                  {'DOWN', MonitorRef, process, _, _} -> flushed
              end,
    erlang:demonitor(MonitorRef, [flush]),
    Flushed.

%% The standard library's modules, loaded, in the order their initializers
%% run: one for every `.erc` of the library's directory, as the checker
%% finds them (ern_prelude:stdlib_files/0), by the Erlang name its file's
%% name gives it (report §11.1), each where the host holds none of it
%% loaded from its file and put in the code table as it loads (§8.7), so
%% that a node holds every definition of the library. The shell's modules
%% are not the standard library's; the shell initializes them as a
%% program's own (init_modules/1). A test that calls the library outside a
%% run loads it so.
-spec stdlib_modules() -> [module()].
stdlib_modules() ->
    ordered([stdlib_module(File) || File <- ern_prelude:stdlib_files()]).

%% A module of the standard library, loaded; one that cannot be loaded is a
%% broken build of the toolchain, said as such.
stdlib_module(File) ->
    ErlangModule = ern_namespace:erlang_module(
                     ern_namespace:namespace([filename:basename(File, ".erc")])),
    case ern_code:ensure_loaded(ErlangModule) of
        {module, ErlangModule} -> ErlangModule;
        {error, Error} -> error({broken_standard_library, File, Error, "rebuild it with make"})
    end.

%% Report §8.5: the top-level lets of the modules given and of the modules
%% they depend on through `'$deps'/0`, dependencies first, each module once;
%% the order of the list is kept where no dependency decides it. Report
%% §8.5, §11.2: a fault while a binding is evaluated is reported under the
%% binding's site, so the caller's own site is put back once the bindings
%% have their values (the log's *Three Test Defects Found on the Way*).
-spec init_modules([module()]) -> ok.
init_modules(ErlangModules) ->
    {Order, _} = lists:foldl(fun(ErlangModule, Acc) ->
                                 visit(ErlangModule, all, Acc)
                             end, {[], #{}}, ErlangModules),
    Site = site(),
    run_inits(lists:reverse(Order)),
    _ = initializing(Site),
    ok.

run_inits(ErlangModules) ->
    lists:foreach(fun(ErlangModule) ->
                      case erlang:function_exported(ErlangModule, '$init', 0) of
                          true -> ErlangModule:'$init'();
                          false -> ok
                      end,
                      initialized(ErlangModule)
                  end, ErlangModules).

%% Report §8.7, §11.2: a unit whose top-level bindings have been
%% evaluated, by a run's start or the shell's load, so that a peer's spawn
%% finds their values. A caller outside a run, a test's, has no table.
-spec initialized(module()) -> ok.
initialized(Unit) ->
    try ets:insert(?INITIALIZED, {Unit}) catch error:badarg -> true end,
    ok.

%% Report §8.7, §11.2: a unit unloaded, its bindings without their values,
%% its mark gone with it (ern_code:unloaded/1), so that the table holds a
%% row for no unit the host no longer holds: the shell lets a session's
%% units go as it runs and as it ends.
-spec uninitialized(module()) -> ok.
uninitialized(Unit) ->
    try ets:delete(?INITIALIZED, Unit) catch error:badarg -> true end,
    ok.

declared_dependencies(ErlangModule) ->
    case erlang:function_exported(ErlangModule, '$deps', 0) of
        true -> ErlangModule:'$deps'();
        false -> []
    end.

%% Report Appendix E.27: an offer of a service, its name and its type's
%% hash, of an address of this node's, for as long as its process lives:
%% `Right(Unit)` where it took the service, and `Left(Holder)`, the process
%% whose address is offered as it, where that process lives; an address of
%% another node's process faults the caller. The row of a holder that has
%% ended stands until the reaper learns of the end, and is taken by one
%% offer alone, so that two offers never both take a service.
-spec offer({binary(), binary()}, address()) -> {'Right', 'Unit'} | {'Left', pid()}.
offer(Service, Address) ->
    Process = process_of(Address),
    node(Process) =:= node() orelse fault(<<"a node offers only its own processes">>),
    case ets:insert_new(?OFFERS, {Service, Address, Process}) of
        true ->
            held_while_alive(Service, Process),
            {'Right', ?UNIT};
        false ->
            case ets:lookup(?OFFERS, Service) of
                [{_, _, Holder} = Row] ->
                    case erlang:is_process_alive(Holder) of
                        true ->
                            {'Left', Holder};
                        false ->
                            ets:delete_object(?OFFERS, Row),
                            offer(Service, Address)
                    end;
                [] ->
                    offer(Service, Address)
            end
    end.

%% Report Appendix E.27: the offer's process holds the service while it
%% lives, its end ending the offer (unoffered/1). A process that ended
%% before its row of services was written may have been read by the reaper
%% already, so its offer goes here.
held_while_alive(Service, Process) ->
    ets:insert(?OFFERED, {Process, Service}),
    watch(Process),
    erlang:is_process_alive(Process) orelse unoffered(Process).

%% The reaper watches every process the runtime started or opened, and is
%% asked to watch any other that holds an offer or a call's note, so that
%% they end with it.
watch(Pid) ->
    case {ets:member(?PROCESSES, Pid), launch_reaper()} of
        {false, Reaper} when is_pid(Reaper) -> Reaper ! {watch, Pid};
        _ -> ok
    end.

%% Report Appendix E.27: what this node offers under a name at a type's
%% hash: the address, or `OtherType` where it offers the name at a type of
%% another hash only, or `NotOffered`.
-spec offered(binary(), binary()) -> {found, address()} | 'OtherType' | 'NotOffered'.
offered(Name, Hash) ->
    case ets:lookup(?OFFERS, {Name, Hash}) of
        [{_, Address, _}] ->
            {found, Address};
        [] ->
            case ets:select(?OFFERS, [{{{Name, '_'}, '_', '_'}, [], [true]}], 1) of
                {[_], _} -> 'OtherType';
                '$end_of_table' -> 'NotOffered'
            end
    end.

%% Report Appendix E.27: the utilization a program set with
%% `Peer.setUtilization`, which its node tells its peers and answers them
%% until the program sets it again or its run ends: a row of the launch's,
%% so that each launch begins with none, and its node tells the run queue's
%% measure (§12.8) until the program sets one.
-spec set_utilization(float()) -> ok.
set_utilization(Utilization) ->
    true = ets:insert(?LAUNCH, {utilization, Utilization}),
    ok.

%% The utilization the program set, or none: none set, or no launch in
%% progress, between two launches of `ern test` over a directory, in one
%% host.
-spec program_utilization() -> float() | none.
program_utilization() ->
    case ets_lookup(?LAUNCH, utilization) of
        [{utilization, Utilization}] -> Utilization;
        [] -> none
    end.

%% Report §8.7, Appendix E.27: what a peer's frame asks of the run in
%% progress, answered by its reaper, which ends before the run's tables go
%% (end_program/3), so that no answer reads a table that is gone: what this
%% node offers under a name at a type's hash (offered/2), or a process
%% started on this node for the peer of node Peer, as spawn/2 starts one but
%% heading a chain of its own, where every binding of the function's reach,
%% each by its identity, has its value here as the code of the unit that
%% runs it reads it, else `{absent, Binding}`, the first that has none; or a
%% process started so for a compute, which runs the function for its caller,
%% or `over` where its note has gone (is_noted/2); or the deliveries that
%% tell this node's restart monitors of a process of another node of its
%% restart (peer_restarted/1).
%%
%% None is answered where no run is in progress: from the moment its end
%% ends the program's processes, which the reaper answers once they have
%% died (ended_program/0), so that no asker waits for the flush after them,
%% and where its reaper has ended or not yet begun, between two runs of `ern
%% test` over a directory, in one host. A question the reaper took before
%% the end is answered as at any other moment. The gateway's worker that
%% asks waits on the reaper's end as well as on its answer, since a frame
%% comes at any time.
-spec asked_of_run({offered, binary(), binary()}
                   | {spawn, fun(() -> term()), module(), [{[atom()], binary()}], binary(),
                      node()}
                   | {compute, fun(() -> term()), module(), [{[atom()], binary()}], binary(),
                      node(), pid(), reference()}
                   | {restarted, pid()}) ->
          {answered, term()} | none.
asked_of_run(Question) ->
    case launch_reaper() of
        none ->
            none;
        Reaper ->
            MonitorRef = erlang:monitor(process, Reaper),
            Ref = make_ref(),
            Reaper ! {asked, erlang:self(), Ref, Question},
            receive
                {Ref, Answer} ->
                    erlang:demonitor(MonitorRef, [flush]),
                    {answered, Answer};
                {program_ended, Ref} ->
                    erlang:demonitor(MonitorRef, [flush]),
                    none;
                {'DOWN', MonitorRef, process, _, _} ->
                    none
            end
    end.

%% Report Appendix E.27: a process's offers end with it.
unoffered(Pid) ->
    lists:foreach(fun({_, Service}) ->
                      ets:select_delete(?OFFERS, [{{Service, '_', Pid}, [], [true]}])
                  end, ets:take(?OFFERED, Pid)).

%% Report §12.6: a call's note, which the gateway records as it comes: the
%% caller of another node waits on a process of this one, with the reply,
%% beside its row of CALLEES, which a restart reads. A callee that has
%% already ended takes none, since its end, which drops its notes, came
%% before; one that ends after the row is written finds it, a process the
%% runtime did not start among them, which the reaper is asked to watch.
-spec note_call(pid(), pid(), reference()) -> ok.
note_call(Callee, Caller, Reply) ->
    ets:insert(?CALLEES, {{Callee, Caller}, Reply}),
    ets:insert(?NOTES, {{node(Reply), Reply}, Callee, Caller}),
    case erlang:is_process_alive(Callee) of
        true -> watch(Callee);
        false -> dropped_note(Reply)
    end,
    ok.

%% Report §8.7, §12.6, Appendix E.27: the second note, that the call is
%% over; a compute's process is killed by it where it still runs.
-spec drop_note(reference()) -> ok.
drop_note(Reply) ->
    case ets:take(?NOTES, {node(Reply), Reply}) of
        [{_, Callee, Caller}] ->
            case ets:take(?CALLEES, {Callee, Caller}) of
                [{_, {compute, _}}] -> killed(Callee, {ern, killed});
                _ -> true
            end;
        [] ->
            true
    end,
    ok.

%% Report §12.6: a compute's frame, which the gateway records as it comes,
%% in the order the call's notes came, as the call's first note: the caller
%% of another node waits with the alias, and the process that runs the
%% function is not yet started (is_noted/2).
-spec note_compute(pid(), reference()) -> ok.
note_compute(Caller, Alias) ->
    ets:insert(?NOTES, {{node(Alias), Alias}, none, Caller}),
    ok.

%% Report §8.7, Appendix E.27: a compute this node starts no process for
%% answered, its note let go as an answer given here lets it go:
%% `NotLoaded(text)` with what this node lacked, `Other(text)` with this
%% node's reason where the exchange brought its function and it did not run
%% it, or `Unreachable` where no run is in progress to start it
%% (asked_of_run/1). Between two launches there is no table, and no note.
-spec computed(reference(), {'NotLoaded', binary()} | 'Unreachable' | {'Other', binary()}) ->
          ok.
computed(Alias, Error) ->
    try dropped_note(Alias) catch error:badarg -> false end,
    Alias ! {Alias, failed, Error},
    ok.

%% Report §8.7, §11.2, Appendix E.27: whether the program lives, which the
%% gateway reads before it tells a peer how busy the node is and before it
%% answers a peer's utilization: from the moment the launch's reaper is
%% written, while it lives, until the end ends the program's processes
%% (ended_program/2). Between two launches of `ern test` over a directory,
%% in one host, none does.
-spec is_program_live() -> boolean().
is_program_live() ->
    case launch_reaper() of
        none ->
            false;
        Reaper ->
            ets_lookup(?LAUNCH, program_ended) =:= [] andalso erlang:is_process_alive(Reaper)
    end.

%% Report §8.7: a loss drops every note of the peer.
-spec drop_notes(node()) -> ok.
drop_notes(Node) ->
    lists:foreach(fun({_, Callee, Caller}) -> ets:delete(?CALLEES, {Callee, Caller}) end,
                  ets:select(?NOTES, [{{{Node, '_'}, '_', '_'}, [], ['$_']}])),
    ets:select_delete(?NOTES, [{{{Node, '_'}, '_', '_'}, [], [true]}]),
    ok.

%% Whether the reply's note was here, and is gone with its row.
dropped_note(Reply) ->
    case ets:take(?NOTES, {node(Reply), Reply}) of
        [{_, Callee, Caller}] -> ets:delete(?CALLEES, {Callee, Caller});
        [] -> false
    end.

%% Report §8.7, Appendix E.27: a callee's end drops the notes of its callers
%% of other nodes, whose monitors tell them; its own node's callers drop
%% their rows. A compute's process that ends before it answers, killed or
%% with the program, tells its caller how through the note, since the caller
%% watches no process of this node, whichever node the caller's is; one
%% whose note has gone tells no one. The callee's rows are read by their
%% key's prefix alone and told apart here, a read the host makes in less
%% time than one that tests each row (the log's *The Numbers Across
%% Machines*).
drop_callee_notes(Pid, ExitReason) ->
    Callers = ets:select(?CALLEES, [{{{Pid, '$1'}, '$2'}, [], [{{'$1', '$2'}}]}]),
    lists:foreach(fun({Caller, {compute, Alias}}) ->
                          ets:delete(?CALLEES, {Pid, Caller}),
                          case ets:take(?NOTES, {node(Alias), Alias}) of
                              [_] -> Alias ! {Alias, ended, reason(ExitReason)};
                              [] -> ok
                          end;
                     ({Caller, Reply}) when node(Caller) =/= node() ->
                          ets:delete(?CALLEES, {Pid, Caller}),
                          ets:delete(?NOTES, {node(Reply), Reply});
                     ({_, _}) ->
                          ok
                  end, Callers).

%% Report §8.5: dependency order, which each compiled module declares as
%% `'$deps'/0`; the order within an independent set is unspecified, and
%% is the order given, for the standard library its files' alphabetical
%% one (ern_prelude:stdlib_files/0).
-spec ordered([module()]) -> [module()].
ordered(ErlangModules) ->
    {Order, _} = lists:foldl(fun(ErlangModule, Acc) ->
                                 visit(ErlangModule, ErlangModules, Acc)
                             end, {[], #{}}, ErlangModules),
    lists:reverse(Order).

visit(ErlangModule, ErlangModules, {Order, Seen}) ->
    case Seen of
        #{ErlangModule := _} ->
            {Order, Seen};
        _ ->
            Dependencies = [Dependency || Dependency <- dependencies_of(ErlangModule),
                                          ErlangModules =:= all
                                              orelse lists:member(Dependency, ErlangModules)],
            {Order1, Seen1} = lists:foldl(fun(Dependency, Acc) ->
                                              visit(Dependency, ErlangModules, Acc)
                                          end,
                                          {Order, Seen#{ErlangModule => true}}, Dependencies),
            {[ErlangModule | Order1], Seen1}
    end.

%% A module, loaded as the error handler loads one (load/1), the host's
%% work, which the look reads on top of the stack of the entry process
%% that init_modules/1 runs in (report §8.6).
dependencies_of(ErlangModule) ->
    load(ErlangModule),
    declared_dependencies(ErlangModule).

%% A process ended: unlinked, so that its kill ends no other, killed, and
%% waited for until it has ended, so that it does nothing more; the run's
%% own processes at its end, and a socket's and a program's writer
%% (ern_tcp, ern_os).
-spec stop(pid()) -> ok.
stop(Pid) ->
    unlink(Pid),
    MonitorRef = erlang:monitor(process, Pid),
    exit(Pid, kill),
    receive {'DOWN', MonitorRef, process, Pid, _} -> ok end.

%% Report Appendix E.18, E.23: a request answered holds no timer, here a
%% socket's or a program's. One that fired as its request was answered
%% finds the request gone, and does nothing.
-spec let_go(reference() | none) -> ok.
let_go(none) ->
    ok;
let_go(Timer) ->
    erlang:cancel_timer(Timer, [{async, true}, {info, false}]).

%% A stream stopped after what was sent it before the stop, which it has
%% written or, where its stream has gone, dropped (stream/2): a write it
%% takes it answers, and one that comes after the stop finds it ended.
stopped_in_order(Pid) ->
    MonitorRef = erlang:monitor(process, Pid),
    Pid ! stop,
    receive {'DOWN', MonitorRef, process, Pid, _} -> ok end.

%% What the reaper, the system processes and a signal may still send about
%% this run after it ended.
flush_launch(Launch) ->
    receive
        {{entry_down, Launch}, _, _} -> flush_launch(Launch);
        {deadlock, Launch} -> flush_launch(Launch);
        {fault, Launch, _} -> flush_launch(Launch);
        {exit, Launch, _} -> flush_launch(Launch);
        {gone, Launch, _} -> flush_launch(Launch);
        {signal, Launch, _} -> flush_launch(Launch);
        {subscribed, Launch, _} -> flush_launch(Launch);
        {said, Launch, _, _} -> flush_launch(Launch)
    after 0 ->
        ok
    end.

format(Format, Arguments) ->
    unicode:characters_to_binary(io_lib:format(Format, Arguments)).
