%% Report §6, §7, §8: the runtime, ern_rt, as the runner runs a program's
%% main: processes, calls and replies, monitors, the system processes, the
%% boundary's proxies, and the end of a program.
-module(ern_rt_tests).

-export([evaluated/0, interrupt_waited/1, constant_bound/0, kept_table/0, closed_table/0,
         kept_proxy/0, ended_proxy/0, ran_program/0, relayed_then_faulted/0, closed_listener/0,
         kept_listener/0, kept_file/1, exited_program/0, closed_connection/1, queued_input/2]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%% report §12.1: the terminal is read as lines or as keys; a claim the same
%% way stands, and one the other way is refused with the cause
own_terminal_test() ->
    ets:new(ern_launch, [named_table, public, set]),
    Owned = [ern_rt:own_terminal(keys), ern_rt:own_terminal(keys), ern_rt:own_terminal(lines)],
    ets:delete(ern_launch),
    ?assertEqual([ok, ok, {taken, <<"the terminal is already read as keys">>}], Owned).

%% report §12.1: readers of the terminal asking at once, some for lines and
%% some for keys, are one reading and refusals. A regression test: the
%% check and the claim were two steps, and both sides could pass the
%% check. The claims are made here against the table a run would have, and
%% every asker answers. A race can be won by luck, so a pass confirms the
%% order rather than proving it
own_terminal_race_test() ->
    ets:new(ern_launch, [named_table, public, set]),
    Self = self(),
    Kinds = [case Number rem 2 of 0 -> keys; 1 -> lines end || Number <- lists:seq(1, 64)],
    Askers = [spawn(fun() ->
                        receive go -> ok end,
                        Self ! {owned, Kind, ern_rt:own_terminal(Kind)}
                    end) || Kind <- Kinds],
    [Asker ! go || Asker <- Askers],
    Owned = [receive {owned, Kind, Result} -> {Kind, Result} end || _ <- Kinds],
    ets:delete(ern_launch),
    [Winner] = lists:usort([Kind || {Kind, ok} <- Owned]),
    Cause = <<"the terminal is already read as ", (atom_to_binary(Winner))/binary>>,
    ?assertEqual([], [Result || {_, Result} <- Owned, Result =/= ok, Result =/= {taken, Cause}]).

%% report §12.1, §7.4: a read of the standard input that fails
%% faults the process that asked for the line or the bytes, with a cause
%% that names it, the entry process among them, and the program goes on
%% where another asked; an empty line is the empty string. A regression
%% test: each crashed the process behind Io's stdin, and the caller waited
%% for ever; and a failed read ended the program with the entry process's
%% fault, whoever had asked
stdin_failure_test() ->
    Ask = fun(Request) -> ern_rt:call_forever(ern_rt:system_process(stdin), Request) end,
    Line = fun() -> Ask(fun(Reply) -> {'ReadLine', Reply} end) end,
    Bytes = fun() -> Ask(fun(Reply) -> {'Read', Reply} end) end,
    Asked = fun(Read) ->
                _ = ern_rt:spawn_monitored(Read, fun(Down) -> {down, Down} end, <<"asker">>),
                receive {down, Down} -> Down end
            end,
    Self = self(),
    Failing = ern_helpers:quiet(#{stdin => fun() -> {error, eio} end}),
    Cause = <<"the standard input could not be read: eio">>,
    ?assertMatch({fault, Cause, _}, ern_rt:run_main(Line, <<"main">>, Failing)),
    ?assertEqual(ok, ern_rt:run_main(fun() -> Self ! {downs, [Asked(Line), Asked(Bytes)]} end,
                                     <<"main">>, Failing)),
    ?assertMatch([{'Down', _, {'Fault', Cause}, _}, {'Down', _, {'Fault', Cause}, _}],
                 ern_waits:wait(downs)),
    ?assertEqual(ok, ern_rt:run_main(fun() -> Self ! {line, Line()} end, <<"main">>,
                                     ern_helpers:quiet(#{stdin => fun() -> "\n" end}))),
    ?assertEqual({'Some', <<>>}, ern_waits:wait(line)).

%% report §12.1: lines and bytes are one stream, each request taking
%% up where the one before it stopped; a line loses its line feed and one
%% carriage return before it, and a last line needs none; a line that is
%% not UTF-8 faults the process that asked, and the next line is read. The
%% asker is monitored from its spawn: a regression, the monitor made after
%% it, which under `make test-full`'s load came once the asker had faulted and
%% ended, and so gave `Unknown`
stdin_stream_test() ->
    Next = queued_input([<<"ab\r\ncd">>, <<"\nrest\n">>, <<"ok\n", 255, "\nnext">>],
                        fun() -> eof end),
    Line = fun() ->
               ern_rt:call_forever(ern_rt:system_process(stdin), fun(Reply) ->
                                                                     {'ReadLine', Reply}
                                                                 end)
           end,
    Bytes = fun() ->
                ern_rt:call_forever(ern_rt:system_process(stdin), fun(Reply) -> {'Read', Reply} end)
            end,
    Self = self(),
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           Self ! {got, [Line(), Bytes(), Line(), Line(), Line()]},
                           _ = ern_rt:spawn_monitored(fun() -> Line() end,
                                                      fun(Down) -> {down, Down} end,
                                                      <<"asker">>),
                           receive {down, Down} -> Self ! {down, Down} end,
                           Self ! {after_fault, [Line(), Line(), Bytes()]}
                       end, <<"main">>, ern_helpers:quiet(#{stdin => Next}))),
    ?assertEqual([{'Some', <<"ab">>}, {'Some', <<"cd">>}, {'Some', <<>>}, {'Some', <<"rest">>},
                  {'Some', <<"ok">>}], ern_waits:wait(got)),
    ?assertMatch({'Down', _, {'Fault', <<"the standard input is not UTF-8">>}, _},
                 ern_waits:wait(down)),
    ?assertEqual([{'Some', <<"next">>}, 'None', 'None'], ern_waits:wait(after_fault)).

%% report §12.1: one carriage return before a line feed is dropped, and a
%% last line without a line feed keeps its own. A regression test: the last
%% line lost it too
stdin_last_line_test() ->
    Next = queued_input([<<"a\r\nb\r">>], fun() -> eof end),
    Line = fun() ->
               ern_rt:call_forever(ern_rt:system_process(stdin), fun(Reply) ->
                                                                     {'ReadLine', Reply}
                                                                 end)
           end,
    Self = self(),
    ?assertEqual(ok, ern_rt:run_main(fun() -> Self ! {got, [Line(), Line(), Line()]} end,
                                     <<"main">>, ern_helpers:quiet(#{stdin => Next}))),
    ?assertEqual([{'Some', <<"a">>}, {'Some', <<"b\r">>}, 'None'], ern_waits:wait(got)).

%% Report §12.1, §6.9, Appendix E.22: a reader of standard input that a
%% supervisor's group restarts with a sibling, under `OneForAll`, while it
%% waits in `Io.readLine` or `Io.read`, reads every line and every byte
%% after its restart: the old run's read is dropped before the new run
%% begins, and what it would have taken is the next read's; standard input
%% then holds no watch of the reader and nothing in its mailbox. A
%% regression test: the old run's read took the first line or the first
%% bytes for no one
restarted_reader_reads_on_test_() ->
    [{timeout, 30, fun() -> ?assertEqual({Expected, {[], 0}}, restarted_reads(Reads, Given)) end}
     || {Reads, Given, Expected} <- [{fun io_lines/0, [<<"one\n">>, <<"two\n">>, <<"three\n">>],
                                     [<<"one">>, <<"two">>, <<"three">>]},
                                    {fun io_bytes/0, [<<"one">>, <<"two">>, <<"three">>],
                                     [<<"one">>, <<"two">>, <<"three">>]}]].

%% What Reads read in a supervised reader's run after its restart, each of
%% Given brought by an opening of standard input, then its end; and what
%% standard input watches and holds in its mailbox then. The restart is
%% asked once standard input has opened its input for the first run's read.
restarted_reads(Reads, Given) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               true = register(ern_rt_tests_asking, self()),
               EntryProcess = self(),
               Reader = fun() ->
                            EntryProcess ! {run, erlang:self()},
                            EntryProcess ! {reads, Reads()}
                        end,
               {_, Fault} = ern_helpers:supervised(Reader),
               Pid = receive {run, First} -> First end,
               Asked = asking(),
               Fault(),
               Pid = receive {run, Again} -> Again end,
               given_in_turn(Given ++ [eof], Asked),
               Read = receive {reads, Lines} -> Lines end,
               Self ! {reads, {Read, stdin_left()}}
           end, <<"main">>, ern_helpers:quiet(#{stdin => asked_input(),
                                                faults => ern_helpers:reporter()})),
    ern_waits:wait(reads).

%% Report §12.1, §6.9: a reader of standard input killed while it waits in
%% `Io.readLine` or `Io.read` loses nothing: its read is dropped, and the
%% line or the bytes it would have taken are the next reader's; standard
%% input then holds no watch of a reader and nothing in its mailbox. A
%% regression test: the killed reader's read took them for no one
killed_reader_loses_nothing_test_() ->
    [{timeout, 30, fun() -> ?assertEqual({Expected, {[], 0}}, killed_reads(Reads, Given)) end}
     || {Reads, Given, Expected} <- [{fun io_lines/0, [<<"one\n">>, <<"two\n">>],
                                     [<<"one">>, <<"two">>]},
                                    {fun io_bytes/0, [<<"one">>, <<"two">>],
                                     [<<"one">>, <<"two">>]}]].

%% What Reads read in a second reader, once a first was killed in its read,
%% each of Given brought by an opening of standard input, then its end; and
%% what standard input watches and holds in its mailbox then.
killed_reads(Reads, Given) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               true = register(ern_rt_tests_asking, self()),
               EntryProcess = self(),
               First = ern_rt:spawn(Reads, <<"first">>),
               Asked = asking(),
               killed_and_ended(First),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {reads, Reads()} end, <<"second">>),
               given_in_turn(Given ++ [eof], Asked),
               Read = receive {reads, Lines} -> Lines end,
               Self ! {reads, {Read, stdin_left()}}
           end, <<"main">>, ern_helpers:quiet(#{stdin => asked_input()})),
    ern_waits:wait(reads).

%% Report §12.1, §6.9: the part of a line that had arrived before its
%% reader was killed, as standard input waited for the rest, is the next
%% reader's, whole. A regression test: the killed reader's read took the
%% whole line for no one
part_of_a_line_kept_test_() ->
    {timeout, 30, fun part_of_a_line_kept/0}.

part_of_a_line_kept() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               true = register(ern_rt_tests_asking, self()),
               EntryProcess = self(),
               First = ern_rt:spawn(fun io_lines/0, <<"first">>),
               asking() ! {given, <<"par">>},
               Asked = asking(),
               killed_and_ended(First),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {reads, io_lines()} end, <<"second">>),
               given_in_turn([<<"tial\n">>, eof], Asked),
               Self ! {reads, receive {reads, Lines} -> Lines end}
           end, <<"main">>, ern_helpers:quiet(#{stdin => asked_input()})),
    ?assertEqual([<<"partial">>], ern_waits:wait(reads)).

%% Report §12.1, §6.9: a read whose caller was killed, or restarted, while
%% the read waited behind another reader's is dropped as standard input
%% takes it, though what has arrived could answer it, and the input is not
%% opened for it: the line it would have taken is the next read's. A
%% regression test: the read took the line for no one
read_left_behind_another_dropped_test_() ->
    [{timeout, 30, fun() -> ?assertEqual({<<"one">>, [<<"two">>]}, left_behind(How)) end}
     || How <- [killed, restarted]].

%% What a reader read of two lines that arrived at once, and what a later
%% reader read of what was left, the read of a reader that How left
%% between them.
left_behind(How) ->
    Self = self(),
    Line = ern_named:function('ern@io', readLine),
    ok = ern_rt:run_main(
           fun() ->
               true = register(ern_rt_tests_asking, self()),
               EntryProcess = self(),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {first, Line()} end, <<"first">>),
               Asked = asking(),
               Later = left_in_its_read(How, fun() -> EntryProcess ! {reads, io_lines()} end),
               Asked ! {given, <<"one\ntwo\n">>},
               {'Some', First} = receive {first, Answered} -> Answered end,
               Later(),
               asking() ! {given, eof},
               Self ! {reads, {First, receive {reads, Lines} -> Lines end}}
           end, <<"main">>, ern_helpers:quiet(#{stdin => asked_input(),
                                                faults => ern_helpers:reporter()})),
    ern_waits:wait(reads).

%% A reader whose read of a line waits behind another's, left as How says
%% before that read is answered, and what makes Reads read later: a second
%% reader spawned, or the restarted reader's new run let go once the
%% reader's read waits again.
left_in_its_read(killed, Reads) ->
    Reader = ern_rt:spawn(fun() -> (ern_named:function('ern@io', readLine))() end, <<"left">>),
    ok = ern_waits:calling(ern_rt:process_of(Reader)),
    killed_and_ended(Reader),
    fun() -> ern_rt:spawn(Reads, <<"later">>) end;
left_in_its_read(restarted, Reads) ->
    EntryProcess = self(),
    Reader = fun() ->
                 EntryProcess ! {run, erlang:self()},
                 case ern_rt:start_cause() of
                     'First' -> (ern_named:function('ern@io', readLine))();
                     _ -> receive go -> Reads() end
                 end
             end,
    {_, Fault} = ern_helpers:supervised(Reader),
    Pid = receive {run, First} -> First end,
    ok = ern_waits:calling(Pid),
    Fault(),
    Pid = receive {run, Again} -> Again end,
    fun() -> Pid ! go end.

%% Report §12.1, §6.9: a restart's word that names a read answered before
%% it came, as a caller that restarts after its answer has come sends it,
%% does nothing: standard input reads on, and holds neither the word nor a
%% watch of a reader. A regression test: the word stood in standard
%% input's mailbox
word_of_an_answered_read_test() ->
    Self = self(),
    Next = queued_input([<<"one\n">>, <<"two\n">>], fun() -> eof end),
    ok = ern_rt:run_main(
           fun() ->
               Stdin = ern_rt:system_process(stdin),
               Read = fun() ->
                          ern_rt:call_forever(Stdin, fun(Reply) ->
                                                         erlang:self() ! {asked_by, Reply},
                                                         {'ReadLine', Reply}
                                                     end)
                      end,
               One = Read(),
               Reply = receive {asked_by, AskedBy} -> AskedBy end,
               Stdin ! {'$ern_left', Reply},
               Two = Read(),
               Self ! {read, {[One, Two], stdin_left()}}
           end, <<"main">>, ern_helpers:quiet(#{stdin => Next})),
    ?assertEqual({[{'Some', <<"one">>}, {'Some', <<"two">>}], {[], 0}}, ern_waits:wait(read)).

%% Every line `Io.readLine` reads until the end of standard input.
io_lines() ->
    case (ern_named:function('ern@io', readLine))() of
        {'Some', Line} -> [Line | io_lines()];
        'None' -> []
    end.

%% Every piece `Io.read` reads until the end of standard input.
io_bytes() ->
    case (ern_named:function('ern@io', read))() of
        {'Some', Bytes} -> [Bytes | io_bytes()];
        'None' -> []
    end.

%% A test's input, each opening of which tells the process registered as
%% ern_rt_tests_asking that it asks, and brings what that process gives it
%% then: a line, bytes or the end.
asked_input() ->
    fun() ->
        ern_rt_tests_asking ! {asking, self()},
        receive {given, Given} -> Given end
    end.

%% The next opening of the test's input that asks, or `timeout` where none
%% has asked in five seconds, a limit that only a failing test meets.
asking() ->
    receive {asking, Opening} -> Opening after 5000 -> timeout end.

%% Each of Given brought by an opening of the input in turn, the first by
%% the next to ask or, where none asks within the limit only a failing test
%% meets, by Asked, which asked before and still reads where its read is
%% not dropped.
given_in_turn([First | Rest], Asked) ->
    Opening = receive {asking, Next} -> Next after 5000 -> Asked end,
    Opening ! {given, First},
    [asking() ! {given, Given} || Given <- Rest].

%% Address killed, once it has ended.
killed_and_ended(Address) ->
    MonitorRef = erlang:monitor(process, ern_rt:process_of(Address)),
    ern_rt:kill(Address),
    receive {'DOWN', MonitorRef, process, _, _} -> ok end.

%% What standard input's process watches and how many messages its mailbox
%% holds.
stdin_left() ->
    Stdin = ern_rt:system_process(stdin),
    [{monitors, Monitors}, {message_queue_len, Queued}] =
        erlang:process_info(Stdin, [monitors, message_queue_len]),
    {Monitors, Queued}.

%% report Appendix E.21: a snapshot says what a live process is doing, a
%% wait in a receive told from a wait for a call's answer, and nothing of
%% one that has ended; the live processes are those the runtime started.
%% A call's status names its callee, a system process's as None, whether a
%% time ends its wait, Address.call's and a library's request's that takes
%% one, call_limited/2's, and not call_unlimited/2's, a library's request
%% that takes none, and the moment it began; a wait on a peer, which
%% the runtime marks (ern_peer's on_peer/2), is limited and names none. A
%% regression test of the callee, the limit and the moment, written after
%% the code; a callee of another node is ern_nodes_tests' processes_test's,
%% a compute's wait compute_caller_test's and a load's ern_code_load_tests'
process_status_test() ->
    Self = self(),
    Gate = ern_rt_tests_stdin_gate,
    Held = fun() -> Gate ! {reading, self()}, receive {line, Line} -> Line end end,
    ok = ern_rt:run_main(
           fun() ->
               true = register(Gate, self()),
               Quiet = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.quiet:1">>),
               Server = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.s:2">>),
               Ask = fun(Reply) -> Reply end,
               Calling = fun() -> ern_rt:call_forever(Server, Ask) end,
               Began = ern_rt:monotonic(),
               Caller = ern_rt:spawn(Calling, <<"M.caller:3">>),
               Timed = ern_rt:spawn(fun() -> ern_rt:call(Server, Ask, 600000) end, <<"M.timed:4">>),
               Limited = ern_rt:spawn(fun() -> ern_rt:call_limited(Server, Ask) end,
                                      <<"M.limited:5">>),
               Unlimited = ern_rt:spawn(fun() -> ern_rt:call_unlimited(Server, Ask) end,
                                        <<"M.unlimited:8">>),
               Stdin = ern_rt:system_process(stdin),
               Reading = ern_rt:spawn(fun() ->
                                          ern_rt:call_forever(Stdin, fun(Reply) ->
                                                                         {'ReadLine', Reply}
                                                                     end)
                                      end, <<"M.reading:6">>),
               OnPeer = ern_rt:spawn(fun() ->
                                         ern_rt:peer_wait(Began),
                                         receive stop -> ern_rt:peer_waited() end
                                     end, <<"M.peer:7">>),
               ern_rt:send(Quiet, first),
               %% the snapshot reads each blocked in its wait, which this
               %% one counts as timed so that it is no deadlock (§8.6)
               ern_rt:timed(),
               ok = ern_waits:waiting(ern_rt:process_of(Quiet)),
               [ok = ern_waits:calling(ern_rt:process_of(Address))
                || Address <- [Caller, Timed, Limited, Unlimited, Reading]],
               ok = ern_waits:waiting(ern_rt:process_of(OnPeer)),
               Reader = receive {reading, From} -> From end,
               ern_rt:untimed(),
               Self ! {statuses,
                       {[ern_rt:status(ern_rt:process_of(Address))
                         || Address <- [Quiet, Caller, Timed, Limited, Unlimited, Reading,
                                        OnPeer]],
                        ern_rt:process_of(Server), Began, ern_rt:monotonic()}},
               Self ! {live, lists:sort(ern_rt:processes())
                                 =:= lists:sort([self(), Quiet, Server, Caller, Timed, Limited,
                                                 Unlimited, Reading, OnPeer])},
               Reader ! {line, "read\n"},
               QuietRef = erlang:monitor(process, ern_rt:process_of(Quiet)),
               ern_rt:kill(Quiet),
               ern_rt:timed(),
               receive {'DOWN', QuietRef, process, _, _} -> ern_rt:untimed() end,
               Self ! {gone, ern_rt:status(Quiet)},
               [ern_rt:kill(Address)
                || Address <- [Caller, Timed, Limited, Unlimited, OnPeer, Server]]
           end, <<"M.main">>, ern_helpers:quiet(#{stdin => Held})),
    {Statuses, ServerPid, Began, Read} = ern_waits:wait(statuses),
    ?assertMatch([{'Some', {'Status', <<"M.quiet:1">>, 1, 'Receiving', _}},
                  {'Some', {'Status', <<"M.caller:3">>, 0,
                            {'Calling', {'Some', ServerPid}, false, _}, _}},
                  {'Some', {'Status', <<"M.timed:4">>, 0,
                            {'Calling', {'Some', ServerPid}, true, _}, _}},
                  {'Some', {'Status', <<"M.limited:5">>, 0,
                            {'Calling', {'Some', ServerPid}, true, _}, _}},
                  {'Some', {'Status', <<"M.unlimited:8">>, 0,
                            {'Calling', {'Some', ServerPid}, false, _}, _}},
                  {'Some', {'Status', <<"M.reading:6">>, 0, {'Calling', 'None', false, _}, _}},
                  {'Some', {'Status', <<"M.peer:7">>, 0, {'Calling', 'None', true, Began}, _}}],
                 Statuses),
    %% each call's moment is when it was made, after Began and before the read
    ?assert(lists:all(fun({'Some', {'Status', _, _, {'Calling', _, _, Since}, _}}) ->
                              Began =< Since andalso Since =< Read;
                          (_) ->
                              true
                      end, Statuses)),
    ?assertEqual(true, ern_waits:wait(live)),
    ?assertEqual('None', ern_waits:wait(gone)).

%% report Appendix E.21: a process the host holds is Suspended whatever it
%% waited for: one held in a receive, one held while it carries a call's
%% mark and one held while it carries a peer wait's, which read Suspended
%% and not Calling; let go, each reads what it read before.
%%
%% The host holds each here by its own suspension, which says `suspended`
%% as it does of a send to another node that takes no more (ern_nodes_tests'
%% sender_held_in_its_send_test_). It does not cover a kill under way, which
%% the killer holds for a moment no test can choose, nor a load's mark,
%% which the same clause reads.
held_process_status_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Quiet = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.quiet:1">>),
               Server = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.s:2">>),
               Ask = fun(Reply) -> Reply end,
               Caller = ern_rt:spawn(fun() -> ern_rt:call_forever(Server, Ask) end,
                                     <<"M.caller:3">>),
               OnPeer = ern_rt:spawn(fun() ->
                                         ern_rt:peer_wait(ern_rt:monotonic()),
                                         receive stop -> ern_rt:peer_waited() end
                                     end, <<"M.peer:4">>),
               Pids = [ern_rt:process_of(Address) || Address <- [Quiet, Caller, OnPeer]],
               [QuietPid, CallerPid, OnPeerPid] = Pids,
               Waited = fun() ->
                            ok = ern_waits:waiting(QuietPid),
                            ok = ern_waits:calling(CallerPid),
                            ok = ern_waits:waiting(OnPeerPid)
                        end,
               Activities = fun() ->
                                [Activity || Pid <- Pids,
                                             {'Some', {'Status', _, _, Activity, _}}
                                                 <- [ern_rt:status(Pid)]]
                            end,
               %% each waits, which this one counts as timed so that it is
               %% no deadlock (§8.6)
               ern_rt:timed(),
               Waited(),
               Before = Activities(),
               [true = erlang:suspend_process(Pid) || Pid <- Pids],
               Held = Activities(),
               [true = erlang:resume_process(Pid) || Pid <- Pids],
               Waited(),
               After = Activities(),
               ern_rt:untimed(),
               Self ! {activities, {Before, Held, After}},
               [ern_rt:kill(Address) || Address <- [Quiet, Caller, OnPeer, Server]]
           end, <<"M.main">>, ern_helpers:quiet()),
    {Before, Held, After} = ern_waits:wait(activities),
    ?assertMatch(['Receiving', {'Calling', {'Some', _}, false, _}, {'Calling', 'None', true, _}],
                 Before),
    ?assertEqual(['Suspended', 'Suspended', 'Suspended'], Held),
    ?assertEqual(Before, After).

%% report Appendix E.21, E.18, E.23: a read whose request carries its time,
%% Tcp's and Os's, made through its module, is a call whose wait is
%% limited, its callee the socket or the running program it reads. A
%% regression test, written after the code; it does not cover the other
%% requests that make the call, Tcp's accept, write and connect and Os's
%% write, which share it (call_limited/2)
%%
%% A callee watches its reader when it takes the read, which can be after
%% the reader waits. The host takes the watch in the reader, and the
%% reader reads Running while it does (E.21). So each reader is read once
%% its callee watches it and it waits in its call again.
reads_limited_test() ->
    Self = self(),
    Tcp = ern_named:functions('ern@tcp'),
    Os = ern_named:functions('ern@os'),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = (Tcp(listen))(<<"127.0.0.1">>, 0),
               {'Right', Port} = (Tcp(port))(Listener),
               {'Right', Socket} = (Tcp(connect))(<<"127.0.0.1">>, Port, 5000),
               {'Right', Cat} = (Os(start))(command(<<"cat">>)),
               Readers = [ern_rt:spawn(fun() -> (Tcp(read))(Socket, 600000) end, <<"M.tcp:1">>),
                          ern_rt:spawn(fun() -> (Os(read))(Cat, 600000) end, <<"M.os:2">>)],
               ern_rt:timed(),
               [ok = ern_waits:watching(ern_rt:process_of(Callee), ern_rt:process_of(Reader))
                || {Reader, Callee} <- lists:zip(Readers, [Socket, Cat])],
               [ok = ern_waits:calling(ern_rt:process_of(Reader)) || Reader <- Readers],
               ern_rt:untimed(),
               Self ! {reads, {[ern_rt:status(ern_rt:process_of(Reader)) || Reader <- Readers],
                               ern_rt:process_of(Socket), ern_rt:process_of(Cat)}},
               [ern_rt:kill(Address) || Address <- Readers ++ [Cat]]
           end, <<"M.main">>, ern_helpers:quiet()),
    {Statuses, SocketPid, CatPid} = ern_waits:wait(reads),
    ?assertMatch([{'Some', {'Status', <<"M.tcp:1">>, _,
                            {'Calling', {'Some', SocketPid}, true, _}, _}},
                  {'Some', {'Status', <<"M.os:2">>, _, {'Calling', {'Some', CatPid}, true, _}, _}}],
                 Statuses).

%% report Appendix E.21, E.18, E.23: a wait without a time, Tcp's
%% acceptForever and readForever and Os's readForever, made through its
%% module, is a call whose wait is not limited, its callee the listener,
%% the socket or the running program it waits on. Written with the
%% functions; each reader is read once its callee watches it, as
%% reads_limited_test's are, and the acceptor once it calls, since a
%% listener watches no caller
waits_without_a_time_not_limited_test() ->
    Self = self(),
    Tcp = ern_named:functions('ern@tcp'),
    Os = ern_named:functions('ern@os'),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = (Tcp(listen))(<<"127.0.0.1">>, 0),
               {'Right', Port} = (Tcp(port))(Listener),
               {'Right', _} = (Tcp(connect))(<<"127.0.0.1">>, Port, 5000),
               {'Right', Socket} = (Tcp(acceptForever))(Listener),
               {'Right', Cat} = (Os(start))(command(<<"cat">>)),
               Waiters = [ern_rt:spawn(fun() -> (Tcp(acceptForever))(Listener) end,
                                       <<"M.accept:1">>),
                          ern_rt:spawn(fun() -> (Tcp(readForever))(Socket) end, <<"M.tcp:2">>),
                          ern_rt:spawn(fun() -> (Os(readForever))(Cat) end, <<"M.os:3">>)],
               [_ | Readers] = Waiters,
               ern_rt:timed(),
               [ok = ern_waits:watching(ern_rt:process_of(Callee), ern_rt:process_of(Reader))
                || {Reader, Callee} <- lists:zip(Readers, [Socket, Cat])],
               [ok = ern_waits:calling(ern_rt:process_of(Waiter)) || Waiter <- Waiters],
               ern_rt:untimed(),
               Self ! {waits, {[ern_rt:status(ern_rt:process_of(Waiter)) || Waiter <- Waiters],
                               [ern_rt:process_of(Callee) || Callee <- [Listener, Socket, Cat]]}},
               [ern_rt:kill(Address) || Address <- Waiters ++ [Cat]]
           end, <<"M.main">>, ern_helpers:quiet()),
    {Statuses, [ListenerPid, SocketPid, CatPid]} = ern_waits:wait(waits),
    ?assertMatch([{'Some', {'Status', <<"M.accept:1">>, _,
                            {'Calling', {'Some', ListenerPid}, false, _}, _}},
                  {'Some', {'Status', <<"M.tcp:2">>, _,
                            {'Calling', {'Some', SocketPid}, false, _}, _}},
                  {'Some', {'Status', <<"M.os:3">>, _,
                            {'Calling', {'Some', CatPid}, false, _}, _}}],
                 Statuses).

%% report §8.6, Appendix E.18, E.23: until it is ended a process runs on:
%% Tcp's acceptForever and readForever and Os's readForever, on a listener,
%% a socket and a running program the entry process owned, which its death
%% ends, answer `Left(Closed)`, and each caller says so and returns, though
%% no subscriber waits and the end's wait is over. The end's flush, which
%% comes before the end ends the program's processes, waits for each
%% caller's end, which a host process watches, and to which each caller
%% says its answer first; the acceptor is let go once it calls, and each
%% reader once its callee watches it. A regression test of the rule, before
%% which each faulted with `callee was killed`, as a callForever does
%% (§6.6), and died with the reason ProgramEnd unreported
waits_without_a_time_closed_at_the_end_test() ->
    Tcp = ern_named:functions('ern@tcp'),
    Os = ern_named:functions('ern@os'),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Self = self(),
    Flush = fun() -> Self ! {ends, [watched_end() || _ <- [accept, tcp, os]]} end,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = (Tcp(listen))(<<"127.0.0.1">>, 0),
               {'Right', Socket} = (Tcp(connect))(<<"127.0.0.1">>, FarPort, 5000),
               {'Right', Cat} = (Os(start))(command(<<"cat">>)),
               Waits = [{accept, fun() -> (Tcp(acceptForever))(Listener) end},
                        {tcp, fun() -> (Tcp(readForever))(Socket) end},
                        {os, fun() -> (Os(readForever))(Cat) end}],
               [Acceptor | Readers] =
                   [ern_rt:spawn(fun() ->
                                     Watcher = receive {watcher, W} -> W end,
                                     Watcher ! {answered, Wait()}
                                 end, <<"M.wait:1">>)
                    || {_, Wait} <- Waits],
               [Pid ! {watcher, watched(Self, Name, Pid)}
                || {{Name, _}, Waiter} <- lists:zip(Waits, [Acceptor | Readers]),
                   Pid <- [ern_rt:process_of(Waiter)]],
               ok = ern_waits:calling(ern_rt:process_of(Acceptor)),
               [ok = ern_waits:watching(ern_rt:process_of(Callee), ern_rt:process_of(Reader))
                || {Reader, Callee} <- lists:zip(Readers, [Socket, Cat])]
           end, <<"M.main">>,
           ern_helpers:quiet(#{faults => ern_helpers:reporter(), flush => Flush})),
    FarEnd ! done,
    gen_tcp:close(Listen),
    Closed = {{'Left', 'Closed'}, normal},
    ?assertEqual([{accept, Closed}, {os, Closed}, {tcp, Closed}],
                 lists:sort(ern_waits:wait(ends))),
    ?assertEqual([], ern_helpers:reported()).

%% A host process, once it watches Pid, which tells Tell the end of Pid, as
%% Name, with what Pid said it answered, `{answered, Answer}`, before it
%% ended, or `none`: the two come from Pid, so in order.
watched(Tell, Name, Pid) ->
    Watching = erlang:self(),
    Watcher = erlang:spawn(fun() ->
                               MonitorRef = erlang:monitor(process, Pid),
                               Watching ! watching,
                               receive
                                   {'DOWN', MonitorRef, process, Pid, ExitReason} ->
                                       Answer = receive {answered, A} -> A after 0 -> none end,
                                       Tell ! {watched_end, Name, {Answer, ExitReason}}
                               end
                           end),
    receive watching -> Watcher end.

%% The next end a host process watched/3 started tells, `alive` where none
%% comes within 5 seconds.
watched_end() ->
    receive {watched_end, Name, ExitReason} -> {Name, ExitReason} after 5000 -> alive end.

%% report §10, §8.5: the entry process begins its entry point holding none
%% of what the bindings' evaluation dropped, so that a collection there
%% frees nothing, and an entry point that waits from the start, a node's
%% server, holds what it needs alone. A regression test: the entry process
%% held what the evaluation dropped until it ran again
entry_point_begins_collected_test() ->
    Self = self(),
    Dropping = fun() -> _ = length(lists:seq(1, 200000)), ok end,
    ok = ern_rt:run_main(fun() ->
                             Begun = memory_of(self()),
                             erlang:garbage_collect(),
                             Self ! {memory, {Begun, memory_of(self())}}
                         end, <<"M.main">>, ern_helpers:quiet(#{init => Dropping})),
    {Begun, Collected} = ern_waits:wait(memory),
    ?assertEqual(Collected, Begun).

%% report Appendix E.21, §10: a process's memory is the host's count with
%% the binaries it references, in its mailbox as in its heap, each whole
%% however small the part it uses and for each reference, and a process that
%% waits still counts what it dropped, until it is collected. A regression
%% test, written after the code.
process_memory_test() ->
    Size = 1 bsl 20,
    Bytes = binary:copy(<<0>>, Size),
    Self = self(),
    ok = ern_waits:with_room(
           fun() ->
               ern_rt:run_main(fun() -> Self ! {memories, memories(Bytes)} end, <<"M.main">>,
                               ern_helpers:quiet())
           end),
    #{none := None, queued := Queued, kept := Kept, part := Part, twice := Twice,
      dropped := Dropped, collected := Collected} = ern_waits:wait(memories),
    ?assert(None > 0 andalso None < Size),
    ?assert(Queued >= Size),
    ?assert(Kept >= Size),
    ?assert(Part >= Size),
    ?assert(Twice >= 2 * Size),
    ?assert(Dropped >= Size),
    ?assert(Collected < Size).

memories(Bytes) ->
    Holding = fun(Then) ->
                  ern_rt:spawn(fun() -> receive {bytes, Taken} -> Then(Taken) end end, <<"M.h:1">>)
              end,
    Waits = fun(Held) -> receive stop -> Held end end,
    None = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.none:2">>),
    Queued = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.queued:3">>),
    Kept = Holding(Waits),
    Part = Holding(fun(Taken) -> Waits(binary:part(Taken, 0, 100)) end),
    Twice = ern_rt:spawn(fun() ->
                             receive {bytes, First} ->
                                 receive {bytes, Second} -> Waits({First, Second}) end
                             end
                         end, <<"M.twice:4">>),
    Dropped = Holding(fun(Taken) -> Waits(byte_size(Taken)) end),
    ern_rt:send(Twice, {bytes, Bytes}),
    [ern_rt:send(Address, {bytes, Bytes}) || Address <- [Queued, Kept, Part, Twice, Dropped]],
    ern_rt:timed(),
    [ok = ern_waits:waiting(ern_rt:process_of(Address))
     || Address <- [None, Queued, Kept, Part, Twice, Dropped]],
    ern_rt:untimed(),
    Memory = fun(Address) ->
                 {'Some', {'Status', _, _, _, Held}} = ern_rt:status(ern_rt:process_of(Address)),
                 Held
             end,
    Read = #{none => Memory(None), queued => Memory(Queued), kept => Memory(Kept),
             part => Memory(Part), twice => Memory(Twice), dropped => Memory(Dropped)},
    erlang:garbage_collect(ern_rt:process_of(Dropped)),
    Answer = Read#{collected => Memory(Dropped)},
    [ern_rt:kill(Address) || Address <- [None, Queued, Kept, Part, Twice, Dropped]],
    Answer.

%% report §10, Appendix E.21: a process that waits holds what it dropped
%% until it runs again, or until the host lets go a value it references
%% that lives in no process, a persistent term erased among them, when the
%% host collects that process alone. Of two processes that wait, each
%% having dropped a long list, the one that references the term falls once
%% the host has scanned every process for it, and the one that references
%% nothing keeps what it holds.
%%
%% A test of the host's behavior the sentence states, written after the
%% sentence. It does not cover a module's constants purged, the other value
%% the host lets go so.
waiting_process_collected_test() ->
    ern_waits:with_room(fun waiting_process_collected/0).

waiting_process_collected() ->
    Key = {?MODULE, waiting_process_collected},
    persistent_term:put(Key, lists:seq(1, 1000)),
    Referencing = erlang:spawn(fun() -> dropped(persistent_term:get(Key)) end),
    Alone = erlang:spawn(fun() -> dropped(none) end),
    Both = [Referencing, Alone],
    [ok = ern_waits:waiting(Pid) || Pid <- Both],
    [ReferencingBefore, AloneBefore] = [memory_of(Pid) || Pid <- Both],
    scanned(fun() -> persistent_term:erase(Key) end),
    [ReferencingAfter, AloneAfter] = [memory_of(Pid) || Pid <- Both],
    [exit(Pid, kill) || Pid <- Both],
    ?assert(ReferencingAfter < ReferencingBefore div 4),
    ?assertEqual(AloneBefore, AloneAfter).

%% A long list made and dropped, then a wait that keeps Held.
dropped(Held) ->
    _ = length(lists:seq(1, 200000)),
    receive stop -> Held end.

memory_of(Pid) ->
    {memory, Bytes} = erlang:process_info(Pid, memory),
    Bytes.

%% Until the host's collector of literal areas has none left to release,
%% Action run once its calls are traced. The collector releases an area,
%% one at a time, once every process has been scanned for references into
%% it, and asks for the next, which answers false where there is none
%% (the host's erts_literal_area_collector).
scanned(Action) ->
    [Collector] = [Pid || Pid <- erlang:processes(),
                          erlang:process_info(Pid, initial_call)
                              =:= {initial_call, {erts_literal_area_collector, start, 0}}],
    MFA = {erts_literal_area_collector, release_area_switch, 0},
    1 = erlang:trace_pattern(MFA, [{[], [], [{return_trace}]}], [local]),
    erlang:trace(Collector, true, [call]),
    try
        _ = Action(),
        released(Collector, MFA)
    after
        erlang:trace(Collector, false, [call]),
        erlang:trace_pattern(MFA, false, [local]),
        ern_waits:flushed(Collector)
    end.

released(Collector, MFA) ->
    receive
        {trace, Collector, return_from, MFA, false} -> ok;
        {trace, Collector, _, _} -> released(Collector, MFA);
        {trace, Collector, _, _, _} -> released(Collector, MFA)
    end.

%% report §12.1, §11.2, Appendix E.28: on a node a shell is attached to,
%% standard output and standard error write what a process of a session
%% sends them to that session's screen, the row of its root, a process it
%% started among them, and a load's evaluator it started and what the
%% evaluation started, the row the evaluator writes, once the evaluator has
%% ended with its work too; and a process of the runtime's own that acts
%% for one, a delivery and a kept process, writes as the one it acts for.
%% What any other process sends, the entry process's, and the session's and
%% the evaluation's once the screen's rows are dropped, goes to the node's
%% own. Written before the code, the evaluator's part with it; its end is a
%% regression test, the evaluator having lived on (the log's *Sites,
%% Sessions and Their Names*)
screen_routed_test() ->
    Self = self(),
    Sink = fun(Where) -> fun(Bytes) -> Self ! {Where, Bytes} end end,
    Unit = 'ern@zz_screen_evaluated',
    Forms = [{attribute, 1, module, Unit}, {attribute, 1, export, [{'$init', 0}]},
             {function, 1, '$init', 0,
              [{clause, 1, [], [], [{call, 1, {remote, 1, {atom, 1, ?MODULE}, {atom, 1, evaluated}},
                                     []}]}]}],
    {ok, Unit, Beam} = compile:forms(Forms),
    {module, Unit} = code:load_binary(Unit, "zz_screen_evaluated.erl", Beam),
    try
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = erlang:self(),
                   Session = ern_rt:spawn_root(fun() -> session(EntryProcess, Unit) end,
                                               <<"S.session:1">>),
                   ern_rt:screen(Session, Sink(screen)),
                   ern_rt:send(Session, go),
                   written(stdout, <<"node\n">>),
                   receive {done, Session} -> ok end,
                   ern_rt:drop_screens(Sink(screen)),
                   ern_rt:send(Session, again),
                   receive {done, Session} -> ok end
               end, <<"main">>, #{stdout => Sink(out), stderr => Sink(err)})
    after
        code:purge(Unit),
        code:delete(Unit)
    end,
    Screen = lists:sort(ern_helpers:taken(screen)),
    ?assertEqual(lists:sort([<<"session\n">>, <<"started\n">>, <<"started error\n">>,
                             <<"evaluated\n">>, <<"evaluation started\n">>,
                             <<"evaluation after its evaluator\n">>, <<"delivered\n">>,
                             <<"kept\n">>]), Screen),
    ?assertEqual(lists:sort([<<"node\n">>, <<"detached\n">>, <<"evaluation detached\n">>]),
                 lists:sort(ern_helpers:taken(out))),
    ?assertEqual([], ern_helpers:taken(err)).

%% The session of screen_routed_test: it writes, and starts a process that
%% writes to both streams, a load's evaluator of Unit, whose bindings write
%% and start processes that write (evaluated/0), and which has ended once
%% the load answers, a process the evaluation started then writing again, a
%% delivery's wrap and a kept process's function that write, then, once its
%% screen's rows are dropped, writes again, and so does a process the
%% evaluation started.
session(EntryProcess, Unit) ->
    receive go -> ok end,
    written(stdout, <<"session\n">>),
    Started = fun() ->
                  written(stdout, <<"started\n">>),
                  written(stderr, <<"started error\n">>)
              end,
    ended(ern_rt:spawn_monitored(Started, fun(Down) -> {ended, Down} end, <<"S.started:2">>)),
    {evaluated, Evaluator} = ern_rt:evaluate([Unit], <<"S.load:3">>, none),
    false = erlang:is_process_alive(Evaluator),
    Later = whereis(ern_rt_tests_later),
    Later ! {before, erlang:self()},
    receive {Later, written} -> ok end,
    Quick = ern_rt:spawn(fun() -> ok end, <<"S.quick:4">>),
    ern_rt:monitor(Quick, fun(Down) -> written(stdout, <<"delivered\n">>), {ended, Down} end),
    ended(Quick),
    Session = erlang:self(),
    Kept = ern_rt:kept(ern_rt:adapted(Session,
                                      fun(N) -> written(stdout, <<"kept\n">>), {kept, N} end)),
    Kept ! {apply, 1},
    receive {kept, 1} -> ok end,
    Kept ! stop,
    EntryProcess ! {done, Session},
    receive again -> ok end,
    written(stdout, <<"detached\n">>),
    ern_rt:monitor(Later, fun(Down) -> {ended, Down} end),
    Later ! again,
    ended(Later),
    EntryProcess ! {done, Session}.

%% The bindings of screen_routed_test's unit, which its evaluator runs: they
%% write, start a process that writes and is waited for, and one that
%% writes each time it is told, once the evaluator has ended and after the
%% screen's rows are dropped.
-spec evaluated() -> ok.
evaluated() ->
    written(stdout, <<"evaluated\n">>),
    Later = ern_rt:spawn(fun() ->
                             receive
                                 {before, Told} ->
                                     written(stdout, <<"evaluation after its evaluator\n">>),
                                     Told ! {erlang:self(), written}
                             end,
                             receive again -> written(stdout, <<"evaluation detached\n">>) end
                         end, <<"S.later:6">>),
    true = register(ern_rt_tests_later, Later),
    Started = fun() -> written(stdout, <<"evaluation started\n">>) end,
    ended(ern_rt:spawn_monitored(Started, fun(Down) -> {ended, Down} end, <<"S.evaluated:5">>)).

ended(Address) ->
    Pid = ern_rt:process_of(Address),
    receive {ended, {'Down', Pid, _, _}} -> ok end.

%% A write of Bytes to a standard stream, as Io.OutMsg's Write makes one.
written(Stream, Bytes) ->
    ern_rt:call_forever(ern_rt:system_process(Stream), fun(Reply) -> {'Write', Bytes, Reply} end).

%% report §11.2, §12.1: on a node a shell is attached to, a process of a
%% session that reads a line or bytes from standard input, or subscribes
%% to the terminal, faults as it does in any shell, and any other process
%% reads the node's own standard input. Written before the code
screen_terminal_test() ->
    Self = self(),
    Line = fun() ->
               ern_rt:call_forever(ern_rt:system_process(stdin),
                                   fun(Reply) -> {'ReadLine', Reply} end)
           end,
    Bytes = fun() ->
                ern_rt:call_forever(ern_rt:system_process(stdin), fun(Reply) -> {'Read', Reply} end)
            end,
    Subscribe = fun() ->
                    Terminal = ern_rt:system_process(terminal),
                    ern_rt:call_forever(Terminal, fun(Reply) ->
                                                      {'Subscribe', erlang:self(), Reply}
                                                  end)
                end,
    Tried = fun(Function) ->
                fun() ->
                    Self ! {tried, try Function() catch throw:{ern, fault, Cause} -> Cause end}
                end
            end,
    Next = queued_input([<<"line\n">>], fun() -> eof end),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Session = ern_rt:spawn_root(
                           fun() ->
                               receive go -> ok end,
                               [ended(ern_rt:spawn_monitored(Tried(Function),
                                                             fun(Down) -> {ended, Down} end,
                                                             <<"S.reader:2">>))
                                || Function <- [Line, Bytes, Subscribe]],
                               EntryProcess ! tried
                           end, <<"S.session:1">>),
               ern_rt:screen(Session, fun(_) -> ok end),
               ern_rt:send(Session, go),
               receive tried -> ok end,
               Self ! {node, Line()}
           end, <<"main">>, ern_helpers:quiet(#{stdin => Next,
                                                keys => fun() -> eof end})),
    Holds = ern_rt:shell_holds(),
    ?assertEqual([Holds, Holds, Holds],
                 [ern_waits:wait(tried), ern_waits:wait(tried), ern_waits:wait(tried)]),
    ?assertEqual({'Some', <<"line">>}, ern_waits:wait(node)).

%% report §11.2, Appendix E.23: Os.exit faults a process a session started,
%% directly or through one it started, as it faults one in any shell, and
%% from any other process ends the node as `ern run` ends it. Written
%% before the code
screen_exit_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    Exiting = fun() -> ern_rt:exit_program(3) end,
                    Session = ern_rt:spawn_root(
                                fun() ->
                                    receive go -> ok end,
                                    _ = ern_rt:spawn_monitored(Exiting,
                                                               fun(Down) -> {exited, Down} end,
                                                               <<"S.exiting:2">>),
                                    receive {exited, Down} -> EntryProcess ! {exited, Down} end
                                end, <<"S.session:1">>),
                    ern_rt:screen(Session, fun(_) -> ok end),
                    ern_rt:send(Session, go),
                    receive {exited, Down} -> Self ! {exited, Down} end,
                    ern_rt:exit_program(4)
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"exited with status 3">>}, <<"S.exiting:2">>},
                 ern_waits:wait(exited)),
    ?assertEqual({exit, 4}, Outcome).

%% report §8.6: the caller of an Os.exit that began the end is neither told
%% nor waited for, its subscription ending at the call. A regression test,
%% written with the sentence: the end waited for its own caller, which
%% never returns, until a second termination
exiting_subscriber_is_not_waited_for_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    ern_rt:termination(ern_rt:adapted(ern_rt:self(),
                                                      fun(Reply) -> {told, Reply} end)),
                    ern_rt:exit_program(3)
                end, <<"main">>,
                ern_helpers:quiet(#{say => fun(Line) ->
                                               Self ! {said, iolist_to_binary(Line)}
                                           end})),
    ?assertEqual({exit, 3}, Outcome),
    ?assertEqual([], ern_helpers:taken(said)).

%% report §8.6, §11.2: a termination once the end has begun cuts its wait
%% short, whoever began the end: here an Os.exit began it and a subscriber
%% holds its reply, and one termination ends the program with the exit's
%% status, the runtime saying whom the wait left unanswered. The termination
%% comes as the end says it waits, as the host's signal handler would send
%% it then. A regression test: before the rule, a first termination after an
%% Os.exit was counted and only a second cut the wait short; an end that
%% main's return began, which a termination cuts short the same way, is not
%% covered
termination_cuts_an_exit_short_test() ->
    Self = self(),
    Say = fun(Line) ->
              Said = iolist_to_binary(Line),
              Self ! {said, Said},
              case Said of
                  <<"the end waits for ", _/binary>> -> ok = ern_rt:signal(sigterm);
                  _ -> ok
              end
          end,
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    _ = ern_rt:spawn(fun() ->
                                         ern_rt:termination(
                                           ern_rt:adapted(ern_rt:self(),
                                                          fun(Reply) -> {told, Reply} end)),
                                         EntryProcess ! subscribed,
                                         receive {told, _} -> receive never -> ok end end
                                     end, <<"Main.holder:2">>),
                    receive subscribed -> ok end,
                    ern_rt:exit_program(3)
                end, <<"main">>, ern_helpers:quiet(#{say => Say})),
    ?assertEqual({exit, 3}, Outcome),
    ?assertEqual([<<"the end waits for 1 subscriber: Main.holder:2">>,
                  <<"the end was cut short, 1 subscriber unanswered: Main.holder:2">>],
                 ern_helpers:taken(said)).

%% report Appendix E.21, §11.2: Process.live() leaves out a session's own
%% processes, each marked so by the session, and lists what they start.
%% Written before the code; the unmarking went with the evaluators a
%% detach left to the node (the log's *Sites, Sessions and Their Names*)
own_left_out_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Own = ern_rt:spawn(fun() ->
                                      receive go -> ok end,
                                      Started = ern_rt:spawn(fun waiting/0, <<"S.started:2">>),
                                      EntryProcess ! {started, Started},
                                      waiting()
                                  end, <<"S.own:1">>),
               Unmarked = lists:sort(ern_rt:processes()),
               'Unit' = ern_rt:own([Own]),
               ern_rt:send(Own, go),
               Started = receive {started, Pid} -> Pid end,
               Marked = lists:sort(ern_rt:processes()),
               Self ! {live, {Unmarked =:= lists:sort([EntryProcess, Own]),
                              Marked =:= lists:sort([EntryProcess, Started])}},
               ern_rt:kill(Own),
               ern_rt:kill(Started)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({true, true}, ern_waits:wait(live)).

%% report Appendix E.28, G.1, E.21: a load's evaluator that owns a table a
%% binding made lives on, as the entry process lives through a program,
%% `Process.status` knowing it not and `Process.live()` leaving it out, and
%% the table ends with it; one whose binding made a table and closed it
%% owns nothing and has ended once the load answers. A regression test,
%% written after the code (the log's *Sites, Sessions and Their Names*):
%% every evaluator lived on
evaluator_owns_its_table_test() ->
    Self = self(),
    Units = [unit_calling('ern@zz_table_kept', kept_table),
             unit_calling('ern@zz_table_closed', closed_table)],
    try
        ok = ern_rt:run_main(
               fun() ->
                   true = register(ern_rt_tests_main, erlang:self()),
                   {evaluated, Kept} = ern_rt:evaluate(['ern@zz_table_kept'], <<"S.load:1">>, none),
                   Table = ern_waits:wait(table),
                   Seen = {erlang:is_process_alive(Kept), ern_rt:status(Kept),
                           lists:member(Kept, ern_rt:processes()), ets:info(Table, owner)},
                   {evaluated, Closed} = ern_rt:evaluate(['ern@zz_table_closed'],
                                                         <<"S.load:2">>, none),
                   MonitorRef = erlang:monitor(process, Kept),
                   ern_rt:kill(Kept),
                   receive {'DOWN', MonitorRef, process, Kept, _} -> ok end,
                   Self ! {owned, {Seen, Kept, erlang:is_process_alive(Closed),
                                   ets:info(Table, owner)}}
               end, <<"main">>, ern_helpers:quiet())
    after
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    {{Alive, Status, Listed, Owner}, Kept, ClosedAlive, After} = ern_waits:wait(owned),
    ?assertEqual({true, 'None', false, Kept}, {Alive, Status, Listed, Owner}),
    ?assertEqual({false, undefined}, {ClosedAlive, After}).

%% report Appendix E.28, G.7, E.21: a load's evaluator that owns a process
%% a binding started to end with it, a proxy's, lives on, `Process.owned`
%% of it naming that process; one whose started process has ended owns
%% nothing and has ended once the load answers. A regression test, written
%% after the code (the log's *The Input's Process*): the evaluator ended
%% with the proxy a binding started
evaluator_owns_its_proxy_test() ->
    Self = self(),
    Units = [unit_calling('ern@zz_proxy_kept', kept_proxy),
             unit_calling('ern@zz_proxy_ended', ended_proxy)],
    try
        ok = ern_rt:run_main(
               fun() ->
                   true = register(ern_rt_tests_main, erlang:self()),
                   {evaluated, Kept} = ern_rt:evaluate(['ern@zz_proxy_kept'], <<"S.load:1">>, none),
                   Proxy = ern_waits:wait(proxy),
                   Seen = {erlang:is_process_alive(Kept), ern_rt:owned(Kept)},
                   {evaluated, Ended} = ern_rt:evaluate(['ern@zz_proxy_ended'],
                                                        <<"S.load:2">>, none),
                   MonitorRef = erlang:monitor(process, Kept),
                   ern_rt:kill(Kept),
                   receive {'DOWN', MonitorRef, process, Kept, _} -> ok end,
                   Proxy ! stop,
                   Self ! {owned, {Seen, Proxy, erlang:is_process_alive(Ended)}}
               end, <<"main">>, ern_helpers:quiet())
    after
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    {{Alive, Owned}, Proxy, EndedAlive} = ern_waits:wait(owned),
    ?assertEqual({true, [Proxy], false}, {Alive, Owned, EndedAlive}).

%% report Appendix E.28, E.23, E.18, §6.9: a load's evaluator whose binding
%% ran `Os.run`, which kills the program it ran, ends once that program's
%% process has ended, the kill being asynchronous, and so does one whose
%% binding closed a listener: none of 200 loads of each leaves its
%% evaluator. A regression test: before the rule, the evaluator read what it
%% owned once, as its last binding got its value, found the process still
%% ending, and lived on for good, in 200 loads of 200 for `Os.run` and 199
%% for the listener
evaluators_outlive_no_ending_process_test_() ->
    {timeout, 60, fun evaluators_outlive_no_ending_process/0}.

evaluators_outlive_no_ending_process() ->
    Self = self(),
    Units = [unit_calling('ern@zz_program_ran', ran_program),
             unit_calling('ern@zz_listener_closed', closed_listener)],
    try
        ok = ern_rt:run_main(
               fun() ->
                   Self ! {living, [living([evaluated(Unit) || _ <- lists:seq(1, 200)])
                                    || Unit <- Units]}
               end, <<"main">>, ern_helpers:quiet())
    after
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    ?assertEqual([0, 0], receive {living, Living} -> Living end).

%% The evaluator of a load of Unit, whose bindings have their values.
evaluated(Unit) ->
    {evaluated, Evaluator} = ern_rt:evaluate([Unit], <<"S.load:1">>, none),
    Evaluator.

%% How many of Evaluators live on, each watched until it ends; 5 seconds
%% from the first wait bound a failure.
living(Evaluators) ->
    Deadline = erlang:monotonic_time(millisecond) + 5000,
    length([Evaluator || Evaluator <- Evaluators, not is_ended(Evaluator, Deadline)]).

is_ended(Evaluator, Deadline) ->
    MonitorRef = erlang:monitor(process, Evaluator),
    receive
        {'DOWN', MonitorRef, process, Evaluator, _} -> true
    after max(0, Deadline - erlang:monotonic_time(millisecond)) ->
        erlang:demonitor(MonitorRef, [flush]),
        false
    end.

%% report §11.2, §6.9, Appendix E.28: a refused load kills every process
%% its evaluation started, directly or through one it started, however
%% fast its chain spawns: a binding starts a relay, whose every process
%% starts the next and returns, and faults, and once each of ten loads
%% answers, no process of the relay lives. A spawn on its way as the kill
%% begins, its spawner killed or ended of itself, starts nothing, though a
%% look for the evaluation's chain missed it. The main process's own spawn
%% before each count is answered once the reaper has taken the spawns
%% asked before it, so that a process it took after the load answered,
%% and ended before it ran, is no longer listed. A regression test,
%% written before the fix, under which a relay outlived its load
refused_load_ends_a_relay_test() ->
    Self = self(),
    Unit = unit_calling('ern@zz_relay_refused', relayed_then_faulted),
    Relay = fun(Process) ->
                case ern_rt:status(Process) of
                    {'Some', {'Status', <<"R.relay:1">>, _, _, _}} -> true;
                    _ -> false
                end
            end,
    try
        ok = ern_rt:run_main(
               fun() ->
                   Self ! {left, [begin
                                      {ended, _, {faulted, _, _}} =
                                          ern_rt:evaluate_load([Unit], <<"S.load:1">>),
                                      _ = ern_rt:spawn(fun() -> ok end, <<"S.counts:1">>),
                                      length(lists:filter(Relay, ern_rt:processes()))
                                  end || _ <- lists:seq(1, 10)]}
               end, <<"main">>, ern_helpers:quiet())
    after
        code:purge(Unit),
        code:delete(Unit)
    end,
    ?assertEqual(lists:duplicate(10, 0), ern_waits:wait(left)).

%% report Appendix E.28, E.18, E.23: a load's evaluator that owns a listener
%% a binding opened lives on until each process it owns has ended: a running
%% program given to it meanwhile is found once the listener is closed, and
%% it ends normally once that program is killed. A regression test: before
%% the rule, it lived on until the program's end; a socket given away from
%% it, which it watches still, is not covered
evaluator_ends_with_what_it_owns_test() ->
    Self = self(),
    Units = [unit_calling('ern@zz_listener_kept', kept_listener)],
    Os = ern_named:functions('ern@os'),
    try
        ok = ern_rt:run_main(
               fun() ->
                   true = register(ern_rt_tests_main, erlang:self()),
                   {evaluated, Evaluator} = ern_rt:evaluate(['ern@zz_listener_kept'],
                                                            <<"S.load:1">>, none),
                   Listener = ern_waits:wait(listener),
                   MonitorRef = erlang:monitor(process, Evaluator),
                   {'Right', Cat} = (Os(start))(command(<<"cat">>)),
                   'Unit' = (Os(give))(Cat, Evaluator),
                   ok = ern_waits:watching(Cat, Evaluator),
                   'Unit' = ((ern_named:functions('ern@tcp'))(closeListener))(Listener),
                   %% the evaluator has read what it owns again once it
                   %% watches the program
                   ok = ern_waits:watching(Evaluator, Cat),
                   Lives = erlang:is_process_alive(Evaluator),
                   ern_rt:kill(Cat),
                   receive {'DOWN', MonitorRef, process, _, ExitReason} -> ok end,
                   Self ! {ended, {Lives, ExitReason}}
               end, <<"main">>, ern_helpers:quiet())
    after
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    ?assertEqual({true, normal}, ern_waits:wait(ended)).

%% report Appendix E.28, E.17: a load's evaluator that owns an open file a
%% binding opened lives on, an open file being never spent, watching it,
%% and ends normally once it is closed. Written with the code
evaluator_lives_with_its_open_file_test() ->
    Self = self(),
    ern_helpers:tmp("ern_kept_file_", fun(Dir) ->
        Path = filename:join(Dir, "f"),
        ok = file:write_file(Path, <<"abc">>),
        Units = [unit_calling('ern@zz_file_kept', kept_file, [Path])],
        try
            ok = ern_rt:run_main(
                   fun() ->
                       true = register(ern_rt_tests_main, erlang:self()),
                       {evaluated, Evaluator} = ern_rt:evaluate(['ern@zz_file_kept'],
                                                                <<"S.load:1">>, none),
                       File = ern_waits:wait(file),
                       MonitorRef = erlang:monitor(process, Evaluator),
                       ok = ern_waits:watching(Evaluator, File),
                       Lives = erlang:is_process_alive(Evaluator),
                       'Unit' = (ern_named:function('ern@fs', close))(File),
                       receive {'DOWN', MonitorRef, process, _, ExitReason} -> ok end,
                       Self ! {ended, {Lives, ExitReason}}
                   end, <<"main">>, ern_helpers:quiet())
        after
            [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
        end,
        ?assertEqual({true, normal}, ern_waits:wait(ended))
    end).

%% report Appendix E.28, E.23, E.18: a load's evaluator that owns a running
%% program whose program has exited, or a socket whose connection has
%% closed, owns nothing that keeps it alive, and ends; each then ends as
%% what an owner that died owned. The bindings start `true` and read its
%% `Exited`, and connect to a far end that accepts and closes and read
%% `Left(Closed)`. A regression test: before the rule, the evaluator and
%% what it owned kept each other alive until the program's end, a pair for
%% each load; what it owns that is spent once it lives on, which the same
%% word wakes, is not covered. 5 seconds from the first wait bound a
%% failure, within the run's own limit
evaluator_ends_once_what_it_owns_is_spent_test_() ->
    {timeout, 60, fun evaluator_ends_once_what_it_owns_is_spent/0}.

evaluator_ends_once_what_it_owns_is_spent() ->
    Self = self(),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() ->
                       {ok, Accepted} = gen_tcp:accept(Listen),
                       ok = gen_tcp:close(Accepted),
                       receive stop -> ok end
                   end),
    Units = [unit_calling('ern@zz_program_exited', exited_program, []),
             unit_calling('ern@zz_connection_closed', closed_connection, [Port])],
    try
        ok = ern_rt:run_main(
               fun() ->
                   true = register(ern_rt_tests_main, erlang:self()),
                   Loaded = [{evaluated(Unit),
                              receive {owned, Address} -> ern_rt:process_of(Address) end}
                             || Unit <- Units],
                   Deadline = erlang:monotonic_time(millisecond) + 5000,
                   Ended = [{is_ended(Evaluator, Deadline), is_ended(Owned, Deadline)}
                            || {Evaluator, Owned} <- Loaded],
                   Self ! {ended, Ended}
               end, <<"main">>, ern_helpers:quiet())
    after
        FarEnd ! stop,
        gen_tcp:close(Listen),
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    ?assertEqual([{true, true}, {true, true}], ern_waits:wait(ended)).

%% report §11.2: the interrupt kills a shell's load's evaluator, and its end
%% names the binding it ran: one that came before the evaluator was spawned
%% kills it as it begins its first binding, a quick one, a hundred times
%% over, and one that came while a binding ran kills it there, each put
%% back once taken; a unit whose bindings are all constants begins none,
%% and its interrupt is left where it is. Written with the code: before it
%% no wait on an evaluator took one
evaluator_killed_by_the_interrupt_test() ->
    Self = self(),
    Units = [unit_calling('ern@zz_interrupt_before', interrupt_waited, [before]),
             unit_calling('ern@zz_interrupt_during', interrupt_waited, [during]),
             unit_calling('ern@zz_interrupt_constant', constant_bound)],
    Interrupted = fun(Unit) ->
                      {ended, _, Site, How} = ern_rt:evaluate([Unit], <<"S.load:1">>, interrupt),
                      {Site, How, interrupts()}
                  end,
    try
        ok = ern_rt:run_main(
               fun() ->
                   true = register(ern_rt_tests_main, erlang:self()),
                   Before = [begin
                                 erlang:self() ! interrupt,
                                 Interrupted('ern@zz_interrupt_before')
                             end || _ <- lists:seq(1, 100)],
                   During = Interrupted('ern@zz_interrupt_during'),
                   erlang:self() ! interrupt,
                   {evaluated, _} = ern_rt:evaluate(['ern@zz_interrupt_constant'],
                                                    <<"S.load:1">>, interrupt),
                   Self ! {ended, {lists:usort(Before), During, interrupts()}}
               end, <<"main">>, ern_helpers:quiet())
    after
        [begin code:purge(Unit), code:delete(Unit) end || Unit <- Units]
    end,
    ?assertEqual({[{<<"K.first:1">>, killed, 1}], {<<"K.waited:3">>, killed, 1}, 1},
                 ern_waits:wait(ended)).

%% How many interrupts the calling process holds, each taken.
interrupts() ->
    receive interrupt -> 1 + interrupts() after 0 -> 0 end.

%% The bindings of evaluator_killed_by_the_interrupt_test's first two
%% units, each begun as the emitter begins one, the last waiting until it
%% is killed: the first's a quick one and then the waiting one, the
%% second's the waiting one alone, which sends its caller the interrupt
%% first; and the third's, whose bindings are constants, which begins none.
-spec interrupt_waited(before | during) -> ok.
interrupt_waited(before) ->
    'Unit' = ern_rt:initializing(<<"K.first:1">>),
    'Unit' = ern_rt:initializing(<<"K.waited:3">>),
    receive never -> ok end;
interrupt_waited(during) ->
    'Unit' = ern_rt:initializing(<<"K.waited:3">>),
    ern_rt_tests_main ! interrupt,
    receive never -> ok end.

-spec constant_bound() -> ok.
constant_bound() ->
    ok.

%% docs/memory_checks.md, Appendix G.1, E.21: a process that makes and
%% closes a thousand tables keeps, of the tables it made, fewer than the
%% floor at which it drops those it no longer owns, and `Ets.ownedCount` of
%% it counts the one it still owns; a process that ended owns none. A
%% regression test, written with the code
kept_tables_stay_bounded_test() ->
    Self = self(),
    Maker = spawn(fun() ->
                      [true = ets:delete(ern_rt:made_table(ets:new(ernest, [set, public])))
                       || _ <- lists:seq(1, 1000)],
                      Kept = ern_rt:made_table(ets:new(ernest, [set, public])),
                      {Tables, _, _} = erlang:get('$ern_tables'),
                      Self ! {kept, length(Tables), Kept},
                      receive stop -> ok end
                  end),
    {Count, _} = receive {kept, Length, Table} -> {Length, Table} end,
    ?assert(Count < 8),
    ?assertEqual(1, ern_rt:owned_tables(Maker)),
    MonitorRef = erlang:monitor(process, Maker),
    Maker ! stop,
    receive {'DOWN', MonitorRef, process, Maker, _} -> ok end,
    ?assertEqual({0, []}, {ern_rt:owned_tables(Maker), ern_rt:owned(Maker)}).

%% A unit whose bindings call Function of this module, with Arguments
%% where it is given them, loaded.
unit_calling(Unit, Function) ->
    unit_calling(Unit, Function, []).

unit_calling(Unit, Function, Arguments) ->
    Call = {call, 1, {remote, 1, {atom, 1, ?MODULE}, {atom, 1, Function}},
            [erl_parse:abstract(Argument) || Argument <- Arguments]},
    Forms = [{attribute, 1, module, Unit}, {attribute, 1, export, [{'$init', 0}]},
             {function, 1, '$init', 0, [{clause, 1, [], [], [Call]}]}],
    {ok, Unit, Beam} = compile:forms(Forms),
    {module, Unit} = code:load_binary(Unit, atom_to_list(Unit) ++ ".erl", Beam),
    Unit.

%% The bindings of evaluator_owns_its_table_test's units, which their
%% evaluators run, each making a table as `Ets.new` makes one: the first
%% keeps it, and tells the test's main process of it by its registered
%% name, the second closes it.
-spec kept_table() -> ok.
kept_table() ->
    Table = ern_rt:made_table(ets:new(ernest, [set, public])),
    ern_rt_tests_main ! {table, Table},
    ok.

-spec closed_table() -> ok.
closed_table() ->
    true = ets:delete(ern_rt:made_table(ets:new(ernest, [set, public]))),
    ok.

%% The bindings of evaluator_owns_its_proxy_test's units, each starting a
%% process to end with the evaluator, as `Proxy.start` starts one: the
%% first's waits and is told to the test's main process, the second's has
%% ended before the binding has its value.
-spec kept_proxy() -> ok.
kept_proxy() ->
    Proxy = spawn(fun() -> receive stop -> ok end end),
    'Unit' = ern_rt:ends_with_caller(Proxy),
    ern_rt_tests_main ! {proxy, Proxy},
    ok.

-spec ended_proxy() -> ok.
ended_proxy() ->
    Proxy = spawn(fun() -> ok end),
    MonitorRef = erlang:monitor(process, Proxy),
    receive {'DOWN', MonitorRef, process, Proxy, _} -> ok end,
    'Unit' = ern_rt:ends_with_caller(Proxy),
    ok.

%% The bindings of evaluators_outlive_no_ending_process_test_'s units: the
%% first runs a program to its end with `Os.run`, which kills its process
%% then, and the second opens a listener with `Tcp.listen` and closes it.
-spec ran_program() -> ok.
ran_program() ->
    Run = ern_named:function('ern@os', run),
    {'Right', _} = Run(command(<<"true">>), 5000),
    ok.

%% Report Appendix E.23: the command of Program alone, as `Os.command`
%% gives it with no argument: empty input, the inherited environment and
%% `Os.workingDirectory`.
command(Program) ->
    {'Command', Program, [], <<>>, {'Inherited', []}, {'Path', ern_os:working_directory()}}.

%% The binding of refused_load_ends_a_relay_test's unit: a relay started,
%% each of whose processes starts the next and returns, and a fault.
-spec relayed_then_faulted() -> no_return().
relayed_then_faulted() ->
    _ = relay(),
    erlang:error(badarith).

relay() ->
    ern_rt:spawn(fun relay/0, <<"R.relay:1">>).

-spec closed_listener() -> ok.
closed_listener() ->
    {'Right', Listener} = (ern_named:function('ern@tcp', listen))(<<"127.0.0.1">>, 0),
    'Unit' = (ern_named:function('ern@tcp', closeListener))(Listener),
    ok.

%% The binding of evaluator_ends_with_what_it_owns_test's unit: a listener
%% opened, which the evaluator owns, told to the test's main process.
-spec kept_listener() -> ok.
kept_listener() ->
    {'Right', Listener} = (ern_named:function('ern@tcp', listen))(<<"127.0.0.1">>, 0),
    ern_rt_tests_main ! {listener, Listener},
    ok.

%% The binding of evaluator_lives_with_its_open_file_test's unit: the file
%% at Path opened, which the evaluator owns, told to the test's main
%% process.
-spec kept_file(file:filename()) -> ok.
kept_file(Path) ->
    {'Right', File} =
        (ern_named:function('ern@fs', open))({'Path', unicode:characters_to_binary(Path)}, 5000),
    ern_rt_tests_main ! {file, File},
    ok.

%% The bindings of evaluator_ends_once_what_it_owns_is_spent_test's units,
%% each telling the test's main process what the evaluator owns: a running
%% program whose program has exited, `true`'s, its exit read, and a socket
%% whose connection the far end on Port has closed, its close read.
-spec exited_program() -> ok.
exited_program() ->
    Os = ern_named:functions('ern@os'),
    {'Right', True} = (Os(start))(command(<<"true">>)),
    {'Right', {'Exited', 0}} = (Os(read))(True, 5000),
    ern_rt_tests_main ! {owned, True},
    ok.

-spec closed_connection(inet:port_number()) -> ok.
closed_connection(Port) ->
    Tcp = ern_named:functions('ern@tcp'),
    {'Right', Socket} = (Tcp(connect))(<<"127.0.0.1">>, Port, 5000),
    {'Left', 'Closed'} = (Tcp(read))(Socket, 5000),
    ern_rt_tests_main ! {owned, Socket},
    ok.

%% report §8.6: a program's end ends every process the runtime started,
%% one spawned as the program ends among them. A regression test: a spawn
%% the reaper handled after the end had read its rows lived on, 176 of them
%% over five runs
end_takes_late_spawns_test_() ->
    {timeout, 60, fun end_takes_late_spawns/0}.

end_takes_late_spawns() ->
    Quiet = ern_helpers:quiet(),
    %% spawns on and never waits, so that a spawn comes as the program ends,
    %% the test's subject
    Spawner = fun Spawn() ->
                  _ = ern_rt:spawn(fun() -> receive never -> ok end end, <<"w">>),
                  Spawn()
              end,
    %% main returns once every spawner has begun, so that they spawn on as
    %% the program ends
    RunProgram = fun() ->
                     ok = ern_rt:run_main(fun() ->
                                              EntryProcess = erlang:self(),
                                              [ern_rt:spawn(fun() ->
                                                                EntryProcess ! spawning,
                                                                Spawner()
                                                            end, <<"s">>)
                                               || _ <- lists:seq(1, 8)],
                                              [receive spawning -> ok end
                                               || _ <- lists:seq(1, 8)]
                                          end, <<"main">>, Quiet)
                 end,
    %% the first run starts what the host starts once
    RunProgram(),
    %% the next runs' processes are told apart by a group leader of their
    %% own, which every process the runtime starts inherits, and each must
    %% end; the leader passes on what it is asked to the test's own
    Previous = group_leader(),
    Leader = spawn(fun Pass() -> receive Request -> Previous ! Request, Pass() end end),
    group_leader(Leader, self()),
    [RunProgram() || _ <- lists:seq(1, 5)],
    group_leader(Previous, self()),
    Started = [Pid || Pid <- erlang:processes(), Pid =/= Leader,
                      erlang:process_info(Pid, group_leader) =:= {group_leader, Leader}],
    Alive = lists:filter(fun(Pid) ->
                             MonitorRef = erlang:monitor(process, Pid),
                             receive {'DOWN', MonitorRef, process, Pid, _} -> false
                             after 5000 -> true
                             end
                         end, Started),
    exit(Leader, kill),
    ?assertEqual([], Alive).

%% report Appendix E.21, §11.2: every fault reaches each subscriber as a
%% FaultReport, a restart among them, and the runtime's reporter as it
%% happens; a second subscription replaces the first; a kill is no fault;
%% the report of a process no peer spawned names no peer, a regression
%% test of `peer`, written after the code; report §7.3, Appendix E.21:
%% the report carries its trace, empty here, where the processes run no
%% frame of a program's
fault_reports_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:faults(ern_rt:adapted(ern_rt:self(), fun(Report) -> {first, Report} end)),
               ern_rt:faults(ern_rt:adapted(ern_rt:self(), fun(Report) -> {report, Report} end)),
               Limit = {'RestartLimit', 1, 60000},
               Twice = ern_rt:restarting(Limit, fun() -> 1 div zero() end),
               %% monitored from its start: the reaper starts a fault's
               %% deliveries before the Down of the process that ended
               _ = ern_rt:spawn_monitored(Twice, fun(Down) -> {twice, Down} end,
                                          <<"M.twice:4">>),
               Killed = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.k:5">>),
               ern_rt:kill(Killed),
               Reports = [receive {report, First} -> First end,
                          receive {report, Second} -> Second end],
               Self ! {reports, lists:sort([{Site, Cause, Restarted}
                                            || {'FaultReport', _, Site, Cause, Restarted, <<>>,
                                                'None', 'None', 'None', Time} <- Reports,
                                               is_integer(Time)])},
               %% every report given the subscription's courier is
               %% delivered, so one to the first subscription would be in
               %% the mailbox
               ern_rt:timed(),
               receive {twice, _} -> ok end,
               ern_rt:wait_for_deliveries(),
               ern_rt:untimed(),
               Self ! {first, receive {first, _} -> true after 0 -> false end}
           end, <<"M.main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual([{<<"M.twice:4">>, <<"division by zero">>, false},
                  {<<"M.twice:4">>, <<"division by zero">>, true}], ern_waits:wait(reports)),
    ?assertEqual(false, ern_waits:wait(first)),
    ?assertEqual(2, length(ern_helpers:reported())).

flush() ->
    receive Message -> [Message | flush()] after 0 -> [] end.

%% report Appendix E.24, E.21, §11.2: a process whose function `Test.faults`
%% gives it, ern_rt:expected/2's, is marked in its row as it begins, with
%% the cause asked for, and its fault, a restart's among them, reaches
%% neither a subscriber nor the runtime's reporter, whatever its site says,
%% while a fault of a process beside it reaches both. One marked asking for
%% another cause gives its fault's trace to the launch's `unasked` alone,
%% before its end reaches the process that monitors it, and one that met
%% the cause asked for gives none. Written with the mark, which took the
%% place of a match on the site's text; the trace given was written with
%% the request
expected_fault_told_to_no_one_test() ->
    Self = self(),
    Given = ets:new(given, [public, bag]),
    Unasked = fun(Pid, Trace) -> ets:insert(Given, {Pid, Trace}) end,
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:faults(ern_rt:adapted(ern_rt:self(), fun(Report) -> {report, Report} end)),
               Limit = {'RestartLimit', 1, 60000},
               Twice = ern_rt:restarting(Limit, fun() -> 1 div zero() end),
               Expected = ern_rt:expected(fun() ->
                                               Self ! {row, ets:lookup(ern_processes,
                                                                       erlang:self())},
                                               Twice()
                                           end, <<"division by zero">>),
               _ = ern_rt:spawn_monitored(Expected, fun(Down) -> {expected, Down} end,
                                          <<"M.main:4">>),
               _ = ern_rt:spawn_monitored(Twice, fun(Down) -> {plain, Down} end,
                                          <<"M.main:5">>),
               Other = ern_rt:spawn_monitored(ern_rt:expected(fun() -> 1 div zero() end,
                                                              <<"bad argument">>),
                                              fun(Down) -> {other, Down} end, <<"M.main:6">>),
               ern_rt:timed(),
               receive {expected, _} -> ok end,
               receive {plain, _} -> ok end,
               receive {other, _} -> Self ! {given, ets:lookup(Given, Other)} end,
               %% every report given the subscription's courier delivered
               ern_rt:wait_for_deliveries(),
               ern_rt:untimed(),
               Self ! {heard, lists:sort([{Site, Restarted}
                                          || {report, {'FaultReport', _, Site, _, Restarted, _,
                                                       _, _, _, _}} <- flush()])}
           end, <<"M.main">>,
           ern_helpers:quiet(#{faults => ern_helpers:reporter(), unasked => Unasked})),
    ?assertMatch([#process_row{site = <<"M.main:4">>, peer = none,
                               expected = {asked, <<"division by zero">>}}],
                 ern_waits:wait(row)),
    %% its trace empty, the frames here no program's (Appendix E.21)
    ?assertMatch([{_, Trace}] when is_binary(Trace), ern_waits:wait(given)),
    ?assertEqual(1, ets:info(Given, size)),
    ets:delete(Given),
    ?assertEqual([{<<"M.main:5">>, false}, {<<"M.main:5">>, true}], ern_waits:wait(heard)),
    ?assertEqual([<<"M.main:5">>, <<"M.main:5">>],
                 [Site || {'FaultReport', _, Site, _, _, _, _, _, _, _} <- ern_helpers:reported()]).

%% report Appendix E.21, §11.2: the fault of a session's own process, its
%% row marked so, a restart's among them, reaches no subscriber, while the
%% node's reporter reports it as any fault; a fault of a process beside it
%% reaches both. Written before the code, on which it failed: the
%% subscriber heard the own process's two faults too
sessions_own_fault_told_to_no_one_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:faults(ern_rt:adapted(ern_rt:self(), fun(Report) -> {report, Report} end)),
               Limit = {'RestartLimit', 1, 60000},
               Twice = ern_rt:restarting(Limit, fun() -> 1 div zero() end),
               Own = fun() ->
                         'Unit' = ern_rt:own([erlang:self()]),
                         Twice()
                     end,
               _ = ern_rt:spawn_monitored(Own, fun(Down) -> {own, Down} end, <<"S.own:4">>),
               _ = ern_rt:spawn_monitored(Twice, fun(Down) -> {plain, Down} end,
                                          <<"M.main:5">>),
               ern_rt:timed(),
               receive {own, _} -> ok end,
               receive {plain, _} -> ok end,
               %% every report given the subscription's courier delivered
               ern_rt:wait_for_deliveries(),
               ern_rt:untimed(),
               Self ! {heard, lists:sort([{Site, Restarted}
                                          || {report, {'FaultReport', _, Site, _, Restarted, _,
                                                       _, _, _, _}} <- flush()])}
           end, <<"M.main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual([{<<"M.main:5">>, false}, {<<"M.main:5">>, true}], ern_waits:wait(heard)),
    ?assertEqual([<<"M.main:5">>, <<"M.main:5">>, <<"S.own:4">>, <<"S.own:4">>],
                 lists:sort([Site || {'FaultReport', _, Site, _, _, _, _, _, _, _}
                                         <- ern_helpers:reported()])).

%% report Appendix E.23, §11.2: where Os.exit faults its caller, as in the
%% shell, a session's own process in a chain a peer's spawn heads, a
%% session's attached from another node, faults too, as a process the
%% session started does, and the run goes on; one of the run's own chain
%% ends the run with its status. Written before the code, on which it
%% failed: the attached session's own process ended the run with status 3
attached_sessions_own_exit_faults_test() ->
    Exiting = fun(Status) ->
                  fun() ->
                      'Unit' = ern_rt:own([erlang:self()]),
                      ern_rt:exit_program(Status)
                  end
              end,
    Options = ern_helpers:quiet(#{exit => fault, faults => ern_helpers:reporter()}),
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           {answered, Attached} =
                               ern_rt:asked_of_run({spawn, Exiting(3), ern_rt_tests, [],
                                                    <<"S.attached:1">>, 'a@nowhere'}),
                           %% the reaper reports a fault before it tells a monitor
                           'Unit' = ern_rt:monitor(Attached, fun(Down) -> {down, Down} end),
                           receive {down, _} -> ok end
                       end, <<"M.main">>, Options)),
    ?assertEqual([{<<"S.attached:1">>, <<"exited with status 3">>}],
                 [{Site, Cause} || {'FaultReport', _, Site, Cause, _, _, _, _, _, _}
                                       <- ern_helpers:reported()]),
    ?assertEqual({exit, 4}, ern_rt:run_main(
                              fun() ->
                                  _ = ern_rt:spawn(Exiting(4), <<"S.own:1">>),
                                  receive after infinity -> ok end
                              end, <<"M.main">>, ern_helpers:quiet(#{exit => fault}))).

%% report Appendix E.24, §6.9: a restart of a capture's caller ends the
%% capture as its end does: its collector has written back what it took and
%% ended before the new run begins, and the chain's writes after the
%% restart go where they would have gone, in their order. A regression
%% test: the restart ended the process's subscriptions and not its
%% captures, so that the collector took every write of the chain until the
%% program's end, and grew with each; a capture of another process of the
%% chain, which the restart leaves standing, is not covered
capture_ends_at_its_callers_restart_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Worker = fun() ->
                            case get(runs) of
                                undefined ->
                                    put(runs, 1),
                                    EntryProcess ! {capture, ern_streams:capture_writes()},
                                    written(stdout, <<"captured\n">>),
                                    ern_rt:fault(<<"inside the capture">>);
                                1 ->
                                    written(stdout, <<"restarted\n">>),
                                    EntryProcess ! restarted
                            end
                        end,
               _ = ern_rt:spawn(ern_rt:restarting('Unlimited', Worker), <<"Main.main:2">>),
               {'Writes', Collector} = receive {capture, Writes} -> Writes end,
               receive restarted -> ok end,
               Self ! {collector, erlang:is_process_alive(Collector)},
               written(stdout, <<"main\n">>)
           end, <<"main">>, #{stdout => fun(Bytes) -> Self ! {out, Bytes} end,
                              faults => fun(_, _) -> ok end}),
    ?assertEqual(false, ern_waits:wait(collector)),
    ?assertEqual([<<"captured\n">>, <<"restarted\n">>, <<"main\n">>], ern_helpers:taken(out)).

%% report Appendix E.24, §6.9: a restart ends only the captures its run
%% began: a capture begun before a restarting function its caller calls,
%% around it, stands through the function's restart, and takes what both
%% runs wrote and what its caller wrote after. A regression test, written
%% after the code; a capture of another process of the chain is not
%% covered
capture_around_a_restart_stands_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Writes = ern_streams:capture_writes(),
               written(stdout, <<"before\n">>),
               Inner = fun() ->
                           case get(runs) of
                               undefined ->
                                   put(runs, 1),
                                   written(stdout, <<"faulted\n">>),
                                   ern_rt:fault(<<"inside the restarting function">>);
                               1 ->
                                   written(stdout, <<"restarted\n">>)
                           end
                       end,
               _ = (ern_rt:restarting('Unlimited', Inner))(),
               written(stdout, <<"after\n">>),
               Self ! {captured, ern_streams:captured(Writes)}
           end, <<"main">>, #{stdout => fun(Bytes) -> Self ! {out, Bytes} end,
                              faults => fun(_, _) -> ok end}),
    ?assertEqual({'Captured', <<"before\nfaulted\nrestarted\nafter\n">>, <<>>},
                 ern_waits:wait(captured)),
    ?assertEqual([], ern_helpers:taken(out)).

%% report Appendix E.24, §7.4: a capture whose collector has ended without
%% answering, killed here as foreign code could kill it, faults its caller
%% as the runtime's own failure, and the caller does not wait for ever. A
%% regression test: the caller waited with no monitor of the collector; a
%% collector that ends as the run's tables go is not covered
capture_with_an_ended_collector_faults_test() ->
    ?assertMatch({fault, <<"the capture's collector has ended">>, _},
                 ern_rt:run_main(
                   fun() ->
                       {'Writes', Collector} = Writes = ern_streams:capture_writes(),
                       MonitorRef = erlang:monitor(process, Collector),
                       exit(Collector, kill),
                       receive {'DOWN', MonitorRef, process, _, _} -> ok end,
                       ern_streams:captured(Writes)
                   end, <<"main">>, ern_helpers:quiet())).

%% report Appendix E.24: Test.reaches asks again each time the host stops
%% running one of the processes, but not where the host only worked in
%% it: its waiter, which takes each answer and asks the next, takes none
%% while two processes wait in a receive and are read a hundred times
%% each, every trace message they made taken by the tracer, and takes the
%% next once one of them takes a message. The wait's own reads never make
%% a process that waits Running: its first answer shows both Receiving. That check
%% does not hold ern_rt:read_directly/1's order, the host's status taken
%% before the reads that run the process: a read that does not take it
%% first says Running only rarely (docs/known_issues.md), and the test
%% passes with the two reads made one. Written with the code, as the log's
%% *The Tests' Waits Spin* holds the tests' own waits
reaches_asks_nothing_of_resting_processes_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Rest = fun() -> receive go -> receive stop -> ok end end end,
               First = ern_rt:spawn(Rest, <<"M.main:2">>),
               Second = ern_rt:spawn(Rest, <<"M.main:3">>),
               ok = ern_waits:waiting(First),
               ok = ern_waits:waiting(Second),
               Waiter = answering([First, Second]),
               {'Tracing', {Tracer, _, _}} = ern_waits:wait(tracing),
               {'Statuses', [{'Status', _, 0, 'Receiving', _}, {'Status', _, 0, 'Receiving', _}]} =
                   ern_waits:wait(answer),
               _ = [ern_rt:status(Pid) || _ <- lists:seq(1, 100), Pid <- [First, Second]],
               ok = settled_waits(Tracer, Waiter, [First, Second]),
               Unasked = ern_helpers:taken(answer),
               First ! go,
               Self ! {answers, {Unasked, ern_waits:wait(answer)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({[], {'Statuses', [{'Status', <<"M.main:2">>, 0, 'Receiving', _}, _]}},
                 ern_waits:wait(answers)).

%% report Appendix E.24: Test.reaches does not ask again where the host held
%% the process before the run and holds it after, whatever the trace showed
%% in the run: a held process resumed, run on a message it takes, and held
%% again as it runs gives the waiter no answer. Its tracer is held
%% meanwhile, so that it reads the process held as each of the process's
%% runs ends. Written with the code
reaches_asks_nothing_of_a_process_held_again_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Spin = fun Spin() -> Spin() end,
               Held = ern_rt:spawn(fun() -> receive spin -> Spin() end end, <<"M.main:2">>),
               ok = ern_waits:waiting(Held),
               true = erlang:suspend_process(Held),
               Waiter = answering([Held]),
               {'Tracing', {Tracer, _, _}} = ern_waits:wait(tracing),
               {'Statuses', [{'Status', _, 0, 'Suspended', _}]} = ern_waits:wait(answer),
               true = erlang:suspend_process(Tracer),
               Held ! spin,
               true = erlang:resume_process(Held),
               ok = ern_waits:until(Held, fun() ->
                                              erlang:process_info(Held, message_queue_len)
                                                  =:= {message_queue_len, 0}
                                          end),
               true = erlang:suspend_process(Held),
               true = erlang:resume_process(Tracer),
               ok = settled_waits(Tracer, Waiter, [Held]),
               Self ! {held, ern_helpers:taken(answer)},
               true = erlang:resume_process(Held)
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual([], ern_waits:wait(held)).

%% report Appendix E.24: Test.reaches asks again where the host held the
%% process before the run and no longer holds it after: a held process let
%% go, which takes a message and waits again, is read again, its tracer
%% held meanwhile as above. Written with the code
reaches_asks_again_of_a_process_let_go_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Held = ern_rt:spawn(fun() -> receive take -> receive stop -> ok end end end,
                                   <<"M.main:2">>),
               ok = ern_waits:waiting(Held),
               true = erlang:suspend_process(Held),
               _ = answering([Held]),
               {'Tracing', {Tracer, _, _}} = ern_waits:wait(tracing),
               {'Statuses', [{'Status', _, 0, 'Suspended', _}]} = ern_waits:wait(answer),
               true = erlang:suspend_process(Tracer),
               Held ! take,
               true = erlang:resume_process(Held),
               ok = ern_waits:waiting(Held),
               true = erlang:resume_process(Tracer),
               Self ! {let_go, ern_waits:wait(answer)}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({'Statuses', [{'Status', _, 0, 'Receiving', _}]}, ern_waits:wait(let_go)).

%% report Appendix E.24: where `ms` milliseconds pass from the call with no
%% ask of `check` passing, Test.reaches answers then and returns, though a
%% process it waits on takes messages faster than its tracer takes the
%% trace and the host is slow to answer the tracer's reads of it: once the
%% first ask has been answered at the call, a sender floods the process
%% with ten million messages, and the wait's 100 milliseconds pass and its
%% end returns with the sender still sending. A regression test, written
%% after the code: the tracer kept the time and read with no limit, and
%% answered once the flood had ended, seconds after its milliseconds; and
%% then the end waited for the tracer, still reading.
%%
%% The flood begins after the first ask, which E.24 makes whatever its
%% time. The host answers a read of a process the trace follows only once
%% the process has handed the trace each message sent it before the read,
%% a few hundred at a time, so a first read behind the flood took up to
%% minutes under load. The test then passed its time limit, and the
%% flooded process it left in the host held a later test, whose
%% erlang:is_process_alive/1 the host answers through that process's queue.
reaches_answers_in_its_time_under_a_flood_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Taker = ern_rt:spawn(fun Take() -> receive tick -> Take() end end, <<"M.main:2">>),
               ok = ern_waits:waiting(Taker),
               Since = erlang:monotonic_time(millisecond),
               Tracing = ern_rt:tracing_begun([Taker], 100),
               {'Statuses', [{'Status', _, 0, 'Receiving', _}]} = ern_rt:next_answer(Tracing),
               Sender = ern_rt:spawn(fun() -> ticks(Taker, 10000000) end, <<"M.main:3">>),
               Answer = last_answer(Tracing),
               ern_rt:tracing_ended(Tracing),
               Took = erlang:monotonic_time(millisecond) - Since,
               Flooding = erlang:is_process_alive(Sender),
               ern_rt:kill(Sender),
               ern_rt:kill(Taker),
               Self ! {flood, {Answer, Took >= 100, Flooding}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual({'TimeOver', true, true}, ern_waits:wait(flood)).

%% report Appendix E.24: Test.reaches returns once its `ms` have passed,
%% though a process it waits on holds a burst of messages it takes one by
%% one: the wait answers at its call, the process is sent half a million
%% messages at once, and once the wait has ended, its 100 milliseconds
%% passed, the process still holds part of them. A regression test,
%% written after the code: the end waited for the tracer, whose read of
%% the process the host answered once the process had taken every message
%% sent it before the read.
reaches_ends_in_its_time_beside_a_burst_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Taker = ern_rt:spawn(fun Take() -> receive tick -> Take() end end, <<"M.main:2">>),
               Tracing = ern_rt:tracing_begun([Taker], 100),
               {'Statuses', _} = ern_rt:next_answer(Tracing),
               ticks(Taker, 500000),
               Answer = last_answer(Tracing),
               ern_rt:tracing_ended(Tracing),
               {message_queue_len, Held} = erlang:process_info(Taker, message_queue_len),
               ern_rt:kill(Taker),
               Self ! {burst, {Answer, Held > 0}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual({'TimeOver', true}, ern_waits:wait(burst)).

%% Count ticks sent to Taker.
ticks(_, 0) ->
    ok;
ticks(Taker, Count) ->
    Taker ! tick,
    ticks(Taker, Count - 1).

%% The tracer's answers asked for until one reads no statuses, as a check
%% that never passes asks.
last_answer(Tracing) ->
    case ern_rt:next_answer(Tracing) of
        {'Statuses', _} -> last_answer(Tracing);
        Answer -> Answer
    end.

%% report Appendix E.24, §6.9, §12.9: a restart asked of a caller while it
%% waits in Test.reaches or in Test.ends reaches the wait, which reads no
%% other message, and the wait ends with the run: the tracer has ended
%% before the new run begins, and nothing of either wait reaches a later
%% run's mailbox, though the process traced runs and the process waited
%% for ends once that run has begun. Written with the code
waits_end_at_the_callers_restart_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Rest = fun() -> receive go -> receive stop -> ok end end end,
               Traced = ern_rt:spawn(Rest, <<"M.main:2">>),
               Awaited = ern_rt:spawn(Rest, <<"M.main:3">>),
               Run = fun() ->
                         Runs = case get(runs) of undefined -> 0; Count -> Count end,
                         put(runs, Runs + 1),
                         restarted_wait(Runs, EntryProcess, Traced, Awaited)
                     end,
               Caller = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.main:4">>),
               {reaches, {'Tracing', {Tracer, _, _}}} = ern_waits:wait(waits),
               ok = ern_waits:waiting(Caller),
               true = ern_rt:ask_restart(Caller),
               ends = ern_waits:wait(waits),
               TracerLives = erlang:is_process_alive(Tracer),
               Traced ! go,
               ok = ern_waits:waiting(Traced),
               ok = ern_waits:waiting(Caller),
               true = ern_rt:ask_restart(Caller),
               again = ern_waits:wait(waits),
               MonitorRef = erlang:monitor(process, Awaited),
               Awaited ! go,
               Awaited ! stop,
               receive {'DOWN', MonitorRef, process, Awaited, _} -> ok end,
               Caller ! told,
               Self ! {restarts, {TracerLives, ern_waits:wait(queued)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual({false, {message_queue_len, 0}}, ern_waits:wait(restarts)).

%% Each run of the restarting function of the test above: the first waits
%% in Test.reaches, the second in Test.ends, and the third tells what its
%% mailbox holds once it is told.
restarted_wait(0, EntryProcess, Traced, _) ->
    Tracing = ern_rt:tracing_begun([Traced], 60000),
    {'Statuses', _} = ern_rt:next_answer(Tracing),
    EntryProcess ! {waits, {reaches, Tracing}},
    ern_rt:next_answer(Tracing);
restarted_wait(1, EntryProcess, _, Awaited) ->
    EntryProcess ! {waits, ends},
    ern_rt:end_settled(Awaited, 60000);
restarted_wait(2, EntryProcess, _, _) ->
    EntryProcess ! {waits, again},
    receive told -> EntryProcess ! {queued, erlang:process_info(self(), message_queue_len)} end.

%% report Appendix E.24, §7.4: where the caller of Test.reaches ends while
%% it waits, the tracer ends with it; and a tracer that has ended without
%% answering, killed here as foreign code could kill it, faults its caller
%% as the runtime's own failure, which does not wait for ever. Written with
%% the code
tracer_ends_with_its_caller_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Traced = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.main:2">>),
               Caller = answering([Traced]),
               {'Tracing', {Tracer, _, _}} = ern_waits:wait(tracing),
               {'Statuses', _} = ern_waits:wait(answer),
               MonitorRef = erlang:monitor(process, Tracer),
               ern_rt:kill(Caller),
               Self ! {ended, receive {'DOWN', MonitorRef, process, Tracer, _} -> ok end}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual(ok, ern_waits:wait(ended)),
    ?assertMatch({fault, <<"the tracer of Test.reaches has ended">>, _},
                 ern_rt:run_main(
                   fun() ->
                       Traced = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.main:2">>),
                       Tracing = ern_rt:tracing_begun([Traced], 60000),
                       {'Tracing', {Tracer, _, _}} = Tracing,
                       {'Statuses', _} = ern_rt:next_answer(Tracing),
                       MonitorRef = erlang:monitor(process, Tracer),
                       exit(Tracer, kill),
                       receive {'DOWN', MonitorRef, process, Tracer, _} -> ok end,
                       ern_rt:next_answer(Tracing)
                   end, <<"M.main">>, ern_helpers:quiet())).

%% report Appendix E.24: a wait of Test.reaches monitors none of the
%% processes it watches, the trace telling their end, so that its end
%% sends none of them a signal: while the wait stands, after its first
%% answer, each is monitored by what monitored it before alone. A
%% regression test: the tracer monitored each, and its end left a
%% demonitor in each, which a status read just after the wait met
reaches_monitors_no_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Rest = fun() -> receive stop -> ok end end,
               Pids = [ern_rt:spawn(Rest, <<"M.main:2">>), ern_rt:spawn(Rest, <<"M.main:3">>)],
               Before = [erlang:process_info(Pid, monitored_by) || Pid <- Pids],
               Tracing = ern_rt:tracing_begun(Pids, 60000),
               {'Statuses', _} = ern_rt:next_answer(Tracing),
               During = [erlang:process_info(Pid, monitored_by) || Pid <- Pids],
               ern_rt:tracing_ended(Tracing),
               Self ! {monitored, {Before, During}}
           end, <<"M.main">>, ern_helpers:quiet()),
    {Before, During} = ern_waits:wait(monitored),
    ?assertEqual(Before, During).

%% report Appendix E.24: the waits of Test.reaches trace in one session of
%% the runtime's own, kept for the node's life: a second wait on a process
%% traces it in the session the first wait did, which stands between them,
%% the first wait's tracer ended. A regression test: each wait made a
%% session and destroyed it as its tracer ended, and the host's cleaner
%% of a destroyed session signals every process of the node
reaches_keeps_one_trace_session_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Pid = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.main:2">>),
               First = ern_rt:tracing_begun([Pid], 60000),
               {'Tracing', {Tracer, _, _}} = First,
               {'Statuses', _} = ern_rt:next_answer(First),
               [Session] = reaches_sessions(Pid),
               MonitorRef = erlang:monitor(process, Tracer),
               ern_rt:tracing_ended(First),
               receive {'DOWN', MonitorRef, process, Tracer, _} -> ok end,
               Kept = lists:member(Session, trace:session_info(all)),
               Second = ern_rt:tracing_begun([Pid], 60000),
               {'Statuses', _} = ern_rt:next_answer(Second),
               Again = reaches_sessions(Pid),
               ern_rt:tracing_ended(Second),
               Self ! {sessions, {Kept, Again =:= [Session]}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual({true, true}, ern_waits:wait(sessions)).

%% The trace sessions of Test.reaches that trace Pid.
reaches_sessions(Pid) ->
    [Session || {ern_reaches, _} = Session <- trace:session_info(Pid)].

%% report Appendix E.24, §7.4: a tracer killed while its caller waits, as
%% foreign code could kill it, ends its watch all the same: once the router
%% has taken its end, a process it alone followed is traced no longer, and
%% one another wait follows stays traced for that wait, which answers
%% again once the process takes a message. Written with the code
router_takes_a_killed_tracers_end_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Rest = fun() -> receive go -> receive stop -> ok end end end,
               Alone = ern_rt:spawn(Rest, <<"M.main:2">>),
               Shared = ern_rt:spawn(Rest, <<"M.main:3">>),
               Killed = ern_rt:tracing_begun([Alone, Shared], 60000),
               {'Tracing', {Tracer, _, _}} = Killed,
               {'Statuses', _} = ern_rt:next_answer(Killed),
               _ = answering([Shared]),
               {'Tracing', _} = ern_waits:wait(tracing),
               {'Statuses', _} = ern_waits:wait(answer),
               Router = erlang:whereis(ern_trace_router),
               MonitorRef = erlang:monitor(process, Tracer),
               exit(Tracer, kill),
               receive {'DOWN', MonitorRef, process, Tracer, _} -> ok end,
               ok = ern_waits:until(Router, fun(Status) ->
                                                   has_taken_end(Router, Tracer, Status)
                                           end),
               Traced = {reaches_sessions(Alone), reaches_sessions(Shared)},
               Shared ! go,
               Self ! {killed, {Traced, ern_waits:wait(answer)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({{[], [_]}, {'Statuses', [{'Status', <<"M.main:3">>, 0, 'Receiving', _}]}},
                 ern_waits:wait(killed)).

%% report Appendix E.24, §7.4: the router of Test.reaches's trace killed
%% while a wait stands, as foreign code could kill it, ends the wait's
%% tracer, whose caller faults as at the runtime's own failure and does not
%% wait for ever. The next two waits, begun at once, start another router
%% and share it, the process they both watch traced in one session. The
%% branch where a starter loses the race to register the router it started
%% has no test: no run here was seen to meet it. Written with the code
router_ended_ends_its_waits_test() ->
    Self = self(),
    ?assertMatch({fault, <<"the tracer of Test.reaches has ended">>, _},
                 ern_rt:run_main(
                   fun() ->
                       Pid = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.main:2">>),
                       Tracing = ern_rt:tracing_begun([Pid], 60000),
                       {'Statuses', _} = ern_rt:next_answer(Tracing),
                       Router = erlang:whereis(ern_trace_router),
                       MonitorRef = erlang:monitor(process, Router),
                       exit(Router, kill),
                       receive {'DOWN', MonitorRef, process, Router, _} -> ok end,
                       ern_rt:next_answer(Tracing)
                   end, <<"M.main">>, ern_helpers:quiet())),
    ok = ern_rt:run_main(
           fun() ->
               Pid = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.main:2">>),
               _ = [answering([Pid]) || _ <- [first, second]],
               Answers = [ern_waits:wait(answer) || _ <- [first, second]],
               Self ! {routed, {Answers, reaches_sessions(Pid)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({[{'Statuses', _}, {'Statuses', _}], [_]}, ern_waits:wait(routed)).

%% report Appendix E.24, §8.4: the router of Test.reaches's trace acts on a
%% request only where it names a watch the router holds, by the tracer and
%% the watch's tag, or for a tracer's end by the router's monitor of it.
%% Messages foreign code could send, an ask of the trace delivered, the end
%% of a tracer that lives and a watch's end under another tag or of no
%% watch, end no watch and do not end the router, which answers each end
%% asked and nothing else: the wait answers again once its process takes a
%% message. A regression test: a watch's end asked of no watch ended the
%% router, and another monitor's end ended a watch
router_acts_on_a_watch_it_holds_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Pid = ern_rt:spawn(fun() -> receive go -> receive stop -> ok end end end,
                                  <<"M.main:2">>),
               _ = answering([Pid]),
               {'Tracing', {Tracer, _, _}} = ern_waits:wait(tracing),
               {'Statuses', _} = ern_waits:wait(answer),
               Router = erlang:whereis(ern_trace_router),
               Forged = make_ref(),
               Router ! {delivered, self(), Forged},
               Router ! {'DOWN', make_ref(), process, Tracer, forged},
               Answers = [begin
                              Alias = erlang:alias(),
                              Router ! {watch_ended, Named, Forged, Alias},
                              Answer = ern_waits:wait(Alias),
                              erlang:unalias(Alias),
                              Answer
                          end || Named <- [Tracer, self()]],
               Delivered = receive {Forged, delivered} -> true after 0 -> false end,
               Pid ! go,
               Self ! {forged, {erlang:whereis(ern_trace_router) =:= Router, Answers, Delivered,
                                ern_waits:wait(answer)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({true, [watch_ended, watch_ended], false,
                  {'Statuses', [{'Status', <<"M.main:2">>, 0, 'Receiving', _}]}},
                 ern_waits:wait(forged)).

%% report Appendix E.24, §8.4: an `exit` the router is sent of a process it
%% follows that still lives, as foreign code could send one, is no end the
%% host traced and ends no wait: the wait on the process answers again
%% once it takes a message, and once the wait has ended the process is
%% traced no longer. A regression test: the router handed the exit on, the
%% wait answered that the process had no status, and the process stayed
%% traced for its life
router_takes_no_exit_of_a_live_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Pid = ern_rt:spawn(fun() -> receive go -> receive stop -> ok end end end,
                                  <<"M.main:2">>),
               Tracing = ern_rt:tracing_begun([Pid], 60000),
               {'Statuses', _} = ern_rt:next_answer(Tracing),
               ern_trace_router ! {trace, Pid, exit, forged},
               Pid ! go,
               Answer = ern_rt:next_answer(Tracing),
               ern_rt:tracing_ended(Tracing),
               Self ! {forged, {Answer, reaches_sessions(Pid)}}
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertMatch({{'Statuses', [{'Status', <<"M.main:2">>, 0, 'Receiving', _}]}, []},
                 ern_waits:wait(forged)).

%% Whether the router of Test.reaches's trace has taken the end of Tracer,
%% which it monitored: it monitors Tracer no longer, and waits with nothing
%% left to take.
has_taken_end(Router, Tracer, Status) ->
    {monitors, Monitors} = erlang:process_info(Router, monitors),
    not lists:member({process, Tracer}, Monitors) andalso is_idle(Router, Status).

%% report Appendix E.24, E.21: the wait's own reads never make a process
%% that waits Running: once Test.reaches has passed on two idle processes,
%% a status read of each at once shows it Receiving, in each of 200
%% rounds. Of a chance: where a signal of the wait's end came to a process
%% after the wait had answered, as on the code before, the read showed
%% Running in about one round of twelve. A regression test: the end of a
%% wait destroyed its trace session and its monitors of the processes
reaches_leaves_idle_processes_receiving_test() ->
    Self = self(),
    ok = ern_rt:run_main(fun() -> Self ! {rounds, running_rounds(200, 0)} end,
                         <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual(0, ern_waits:wait(rounds)).

%% The rounds of the test above, Rounds more, Running those so far in which
%% a read after the wait showed a process other than Receiving.
running_rounds(0, Running) ->
    Running;
running_rounds(Rounds, Running) ->
    Rest = fun() -> receive stop -> ok end end,
    Pids = [ern_rt:spawn(Rest, <<"M.main:2">>), ern_rt:spawn(Rest, <<"M.main:3">>)],
    Tracing = ern_rt:tracing_begun(Pids, 5000),
    {'Statuses', _} = idle_answer(Tracing),
    ern_rt:tracing_ended(Tracing),
    Read = [ern_rt:status(Pid) || Pid <- Pids],
    _ = [ern_rt:kill(Pid) || Pid <- Pids],
    case [Status || {'Some', {'Status', _, 0, 'Receiving', _}} = Status <- Read] of
        [_, _] -> running_rounds(Rounds - 1, Running);
        _ -> running_rounds(Rounds - 1, Running + 1)
    end.

%% The tracer's answers asked for until one shows each process Receiving
%% with nothing queued, the check of the test above, or one with no
%% statuses.
idle_answer(Tracing) ->
    case ern_rt:next_answer(Tracing) of
        {'Statuses', Statuses} = Answer ->
            case [Status || {'Status', _, 0, 'Receiving', _} = Status <- Statuses] of
                Statuses -> Answer;
                _ -> idle_answer(Tracing)
            end;
        Answer ->
            Answer
    end.

%% A process of the program's that begins a trace of Pids for Test.reaches,
%% tells the calling process of it, and then tells it each answer it takes,
%% asking the next.
answering(Pids) ->
    EntryProcess = self(),
    ern_rt:spawn(fun() ->
                     Tracing = ern_rt:tracing_begun(Pids, 60000),
                     EntryProcess ! {tracing, Tracing},
                     answers(EntryProcess, Tracing)
                 end, <<"M.main:9">>).

answers(EntryProcess, Tracing) ->
    EntryProcess ! {answer, ern_rt:next_answer(Tracing)},
    answers(EntryProcess, Tracing).

%% Once the tracer of Test.reaches has every trace message Pids made before
%% now and waits with none left to take, and its waiter waits too, every
%% answer it took told. The host delivers the trace to the router, which
%% hands each message on, so the router waits with none left first.
settled_waits(Tracer, Waiter, Pids) ->
    lists:foreach(fun(Pid) ->
                      Delivered = erlang:trace_delivered(Pid),
                      receive {trace_delivered, Pid, Delivered} -> ok end
                  end, Pids),
    Router = erlang:whereis(ern_trace_router),
    ok = ern_waits:until(Router, fun(Status) -> is_idle(Router, Status) end),
    ok = ern_waits:until(Tracer, fun(Status) -> is_idle(Tracer, Status) end),
    ern_waits:until(Waiter, fun(Status) -> is_idle(Waiter, Status) end).

is_idle(Pid, Status) ->
    Status =:= waiting
        andalso erlang:process_info(Pid, message_queue_len) =:= {message_queue_len, 0}.

%% report Appendix E.1, E.24, §11.2: where the job's lines carry their
%% time, a line of Io.log begins with none while a capture of its caller's
%% chain runs, for the capture's caller and for a process the caller
%% spawned, and with the time before the capture and after it. Written
%% with the code
log_stamp_inside_a_capture_test() ->
    Stamped = ern_job_line:is_stamped(),
    ern_job_line:set_stamped(true),
    try
        Self = self(),
        ok = ern_rt:run_main(
               fun() ->
                   Before = ern_streams:log_stamp(),
                   Writes = ern_streams:capture_writes(),
                   Caller = ern_streams:log_stamp(),
                   EntryProcess = erlang:self(),
                   _ = ern_rt:spawn(fun() -> EntryProcess ! {spawned, ern_streams:log_stamp()} end,
                                    <<"M.main:4">>),
                   Spawned = receive {spawned, Stamp} -> Stamp end,
                   _ = ern_streams:captured(Writes),
                   Self ! {stamps, {Before, Caller, Spawned, ern_streams:log_stamp()}}
               end, <<"M.main">>, ern_helpers:quiet()),
        {Before, Caller, Spawned, After} = ern_waits:wait(stamps),
        Time = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z $",
        ?assertMatch({match, _}, re:run(Before, Time)),
        ?assertEqual({<<>>, <<>>}, {Caller, Spawned}),
        ?assertMatch({match, _}, re:run(After, Time))
    after
        ern_job_line:set_stamped(Stamped)
    end.


%% report §6.6, §6.9, §8.6: a call ends with the key, the monitor and the
%% alias it made, and the timed wait it marked, however it ends: its message's
%% function faulting, or its callee answering with a fault, as a system
%% process does. A regression test: in a process restarted in place they
%% were left behind
call_leaves_nothing_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               Refusing = fun() ->
                              receive {ask, {Alias, _}} -> Alias ! {Alias, fault, <<"no">>} end,
                              receive never -> ok end
                          end,
               Faulting = ern_rt:spawn(Refusing, <<"M.faulting:1">>),
               Worker = fun() ->
                            case get(runs) of
                                undefined ->
                                    put(runs, 1),
                                    ern_rt:call(Faulting, fun(_) -> 1 div zero() end, 1000);
                                1 ->
                                    put(runs, 2),
                                    ern_rt:call(Faulting, fun(Reply) -> {ask, Reply} end, 1000);
                                2 ->
                                    {monitors, Monitors} = process_info(self(), monitors),
                                    Self ! {left, {get('$ern_call'), Monitors,
                                                   get('$ern_timed')}},
                                    ern_rt:send(EntryProcess, done)
                            end
                        end,
               _ = ern_rt:spawn(ern_rt:restarting({'RestartLimit', 2, 60000}, Worker),
                                <<"M.worker:2">>),
               receive done -> ok end
           end, <<"M.main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    ?assertEqual({undefined, [], undefined}, ern_waits:wait(left)).

%% report §6.6, §6.9, §8.6: a call's CALL key, and the callee's row, go
%% however the call ends: answered, its time run out, its callee ended or
%% restarted while it waits, callForever answered and its callee's end; and
%% report §12.9: a restart asked of the caller while it waits, which the
%% call's wait takes from the caller's mailbox and its new run reads.
%% A regression test, written after the code; a fault's paths are
%% call_leaves_nothing_test's, and a compute's compute_caller_test's
call_key_goes_by_every_path_test() ->
    Self = self(),
    Left = fun() -> {get('$ern_call'), [Caller || {{_, Caller}, _} <- ets:tab2list(ern_callees),
                                                  Caller =:= self()]}
           end,
    Ask = fun(Reply) -> {ask, Reply} end,
    ok = ern_rt:run_main(
           fun() ->
               Answering = ern_rt:spawn(fun Answer() ->
                                            receive {ask, Reply} -> ern_rt:answer(Reply, 1) end,
                                            Answer()
                                        end, <<"Main.main:2">>),
               Silent = ern_rt:spawn(fun waiting/0, <<"Main.main:3">>),
               Ending = fun() -> receive {ask, _} -> ok end end,
               Restarting = ern_rt:spawn(ern_rt:restarting('Unlimited',
                                                          fun() ->
                                                              receive {ask, _} -> ok end,
                                                              ern_rt:fault(<<"asked">>)
                                                          end), <<"Main.main:5">>),
               Answered = {ern_rt:call(Answering, Ask, 600000), Left()},
               TimedOut = {ern_rt:call(Silent, Ask, 0), Left()},
               Ended = {ern_rt:call(ern_rt:spawn(Ending, <<"Main.main:4">>), Ask, 600000), Left()},
               Restarted = {ern_rt:call(Restarting, Ask, 600000), Left()},
               Forever = {ern_rt:call_forever(Answering, Ask), Left()},
               ForeverEnded = {try ern_rt:call_forever(ern_rt:spawn(Ending, <<"Main.main:4">>), Ask)
                               catch throw:{ern, #fault{cause = Cause}} -> Cause
                               end, Left()},
               EntryProcess = erlang:self(),
               Asked = fun() ->
                           case get(runs) of
                               undefined ->
                                   put(runs, 1),
                                   EntryProcess ! {asking, erlang:self()},
                                   ern_rt:call(Silent, Ask, 600000);
                               1 ->
                                   EntryProcess ! {asked, Left()}
                           end
                       end,
               _ = ern_rt:spawn(ern_rt:restarting('Unlimited', Asked), <<"Main.main:6">>),
               Asking = receive {asking, Pid} -> Pid end,
               ok = ern_waits:calling(Asking),
               true = ern_rt:ask_restart(Asking),
               AskedAgain = receive {asked, AskedLeft} -> AskedLeft end,
               Self ! {left, [Answered, TimedOut, Ended, Restarted, Forever, ForeverEnded,
                              AskedAgain]},
               lists:foreach(fun ern_rt:kill/1, [Answering, Silent, Restarting])
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    None = {undefined, []},
    ?assertEqual([{{'Some', 1}, None}, {'None', None}, {'None', None}, {'None', None}, {1, None},
                  {<<"callee returned without answering">>, None}, None], ern_waits:wait(left)).

%% report §8.6: a system process that has died can deliver nothing, so it
%% does not keep a deadlock from being found. A regression test: the
%% detector read a dead one as busy, and the program waited for ever
dead_system_process_test() ->
    ?assertMatch({fault, <<"deadlock">>, _},
                 ern_rt:run_main(fun() ->
                                     exit(ern_rt:system_process(clock), kill),
                                     ern_waits:forever()
                                 end, <<"main">>, ern_helpers:quiet())).

%% report §8.6: an idle program that waits on something pending is answered
%% by the deadlock check from the counts of pending work, not by reading
%% every process. Written after the code, to hold its cost: the reaper's
%% work at each look, between two looks it is traced making, is held below
%% what reading every process once costs here, which the order that read
%% every process twice before anything cheaper exceeds.
idle_check_is_cheap_test() ->
    Quiet = ern_helpers:quiet(),
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           Pids = [ern_rt:process_of(
                                     ern_rt:spawn(fun() -> receive never -> ok end end, <<"w">>))
                                   || _ <- lists:seq(1, 2000)],
                           {reductions, Unread} = erlang:process_info(erlang:self(), reductions),
                           _ = [erlang:process_info(Pid, [status, reductions]) || Pid <- Pids],
                           {reductions, Read} = erlang:process_info(erlang:self(), reductions),
                           ern_rt:source_begin(),
                           Reaper = ern_rt:launch_reaper(),
                           ern_waits:looked(1),
                           {reductions, Before} = erlang:process_info(Reaper, reductions),
                           ern_waits:looked(2),
                           {reductions, After} = erlang:process_info(Reaper, reductions),
                           ern_rt:source_end(),
                           ?assert((After - Before) div 2 < Read - Unread)
                       end, <<"main">>, Quiet)).

%% report §8.5, §8.6: an initializer of the standard library that faults
%% ends the program with that fault, and the program is ended as one that
%% ran, so the next one starts. A regression test: such an initializer
%% raised out of run_main, and left the process table and the system
%% processes behind, so the next run failed to make its table
failed_start_test() ->
    %% the standard library is what its directory holds, here one module
    Dir = filename:join([ern_helpers:run_dir(), "ern_rt_failed_start_" ++ os:getpid(),
                         "stdlib"]),
    ok = filelib:ensure_path(Dir),
    ErlangModule = 'ern@zz_failed_start',
    Forms = [{attribute, 1, module, ErlangModule}, {attribute, 1, export, [{'$init', 0}]},
             {function, 1, '$init', 0,
              [{clause, 1, [], [], [{call, 1, {atom, 1, error}, [{atom, 1, boom}]}]}]}],
    {ok, ErlangModule, Beam} = compile:forms(Forms),
    File = filename:join(Dir, "zz_failed_start.erc"),
    ok = file:write_file(File, Beam),
    Library = ern_prelude:set_stdlib_directory(Dir),
    Quiet = ern_helpers:quiet(),
    try
        %% the fault names the host's reason, and its trace is empty, since
        %% the stack holds no frame of a unit's (Appendix E.21)
        ?assertEqual({fault, <<"error:boom">>, <<>>},
                     ern_rt:run_main(fun() -> ok end, <<"main">>, Quiet))
    after
        ern_prelude:set_stdlib_directory(Library),
        code:purge(ErlangModule),
        code:delete(ErlangModule),
        file:delete(File)
    end,
    ?assertEqual(ok, ern_rt:run_main(fun() -> ok end, <<"main">>, Quiet)).

%% report §8.6: a runner killed inside run_main, as a test's harness kills
%% one at its time limit, leaves neither its launch's reaper nor the killer
%% the reaper holds. A regression test: the reaper lived on and looked
%% every second for the host's life, and its look read a later launch's
%% tables and ended that launch's main with a deadlock that was none. It
%% does not cover the launch's other processes, its system processes and
%% its entry, which live on, nor a look already under way as the runner
%% dies.
%%
%% The killer links to the reaper as it starts, and has started once it has
%% carried out the entry's kill, so that the reaper's one link names it
%% then. The entry, which the end no longer reaches, is killed last.
killed_runner_ends_its_reaper_test() ->
    Self = self(),
    Runner = spawn(fun() ->
                       ern_rt:run_main(
                         fun() ->
                             Victim = ern_rt:spawn(fun() -> receive never -> ok end end,
                                                   <<"Main.main:3">>),
                             erlang:monitor(process, Victim),
                             ern_rt:kill(Victim),
                             receive {'DOWN', _, process, Victim, _} -> ok end,
                             Reaper = ern_rt:launch_reaper(),
                             {links, [Killer]} = erlang:process_info(Reaper, links),
                             Self ! {held, {erlang:self(), Reaper, Killer}},
                             receive never -> ok end
                         end, <<"main">>, ern_helpers:quiet())
                   end),
    {Entry, Reaper, Killer} = ern_waits:wait(held),
    exit(Runner, kill),
    ?assertEqual(ok, ern_waits:ended([Reaper, Killer])),
    exit(Entry, kill).

%% report §8.5, §11.2: a fault after the bindings a running program
%% initializes have their values is reported under the process's own site,
%% not the last binding's. A regression test: the measuring machine's
%% deadlock was reported as an initializer fault of the last library
%% binding, a Test.Case that waits on nothing
site_kept_after_init_test() ->
    ErlangModule = 'ern@zz_site_kept',
    Forms = [{attribute, 1, module, ErlangModule}, {attribute, 1, export, [{'$init', 0}]},
             {function, 1, '$init', 0,
              [{clause, 1, [], [],
                [{call, 1, {remote, 1, {atom, 1, ern_rt}, {atom, 1, initializing}},
                  [{bin, 1, [{bin_element, 1, {string, 1, "ZzSiteKept.binding:1"}, default,
                              default}]}]}]}]}],
    {ok, ErlangModule, Beam} = compile:forms(Forms),
    {module, ErlangModule} = code:load_binary(ErlangModule, "zz_site_kept.erl", Beam),
    Quiet = ern_helpers:quiet(#{stderr => fun(_) -> ok end}),
    try
        Outcome = ern_rt:run_main(fun() ->
                                      ok = ern_rt:init_modules([ErlangModule]),
                                      ern_rt:fault(<<"after the bindings">>)
                                  end, <<"main">>, Quiet),
        ?assertMatch({fault, <<"after the bindings">>, _}, Outcome)
    after
        code:purge(ErlangModule),
        code:delete(ErlangModule)
    end.

%% Compile a hand-written target module from forms, as the compiler will
%% compile its own output, and run its main, the function of its number
%% Main (report §11.1), as the runner does, collecting what reaches stdout.
run_target(File, EntryPoint) ->
    Path = "test/fixtures/target/" ++ File,
    {ok, Forms} = epp:parse_file(Path, []),
    {ok, ErlangModule, Beam} = compile:forms(Forms, [return_errors]),
    {module, ErlangModule} = code:load_binary(ErlangModule, Path, Beam),
    Self = self(),
    Result = ern_rt:run_main(fun ErlangModule:EntryPoint/0, <<"main">>,
                             #{stdout => fun(Bytes) -> Self ! {out, Bytes} end}),
    {Result, iolist_to_binary(ern_helpers:taken(out))}.

%% report §8.1, §8.6, Appendix B
hello_target_test() ->
    ?assertEqual({ok, <<"hello, world\n">>}, run_target("hello.erl", '$1')).

%% report §6.2, §6.3, §6.6, Appendix B
counter_target_test() ->
    ?assertEqual({ok, <<"count is 8\n">>}, run_target("counter.erl", '$2')).

%% report §6.6: an unanswered call times out, and an answer given after it
%% has is dropped: it reaches the caller's mailbox no more, which the
%% callee's end, ordered after the answer, shows
call_timeout_test() ->
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   Silent = ern_rt:spawn(fun() ->
                                             receive
                                                 {ask, Reply} ->
                                                     receive late -> ern_rt:answer(Reply, late) end
                                             end
                                         end, <<"s">>),
                   MonitorRef = erlang:monitor(process, Silent),
                   Answer = ern_rt:call(Silent, fun(Reply) -> {ask, Reply} end, 20),
                   Silent ! late,
                   receive {'DOWN', MonitorRef, process, Silent, _} -> ok end,
                   Left = receive Message -> Message after 0 -> none end,
                   Self ! {result, {Answer, Left}}
               end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(ok, Result),
    ?assertEqual({'None', none}, ern_waits:wait(result)).

%% report §6.6: the clock of a call starts at the call, so a request whose
%% delivery takes longer than the call's time is answered None, though the
%% callee answers soon after it. A regression test: the deadline was taken
%% after the delivery, and the call waited its whole time again
call_clock_starts_at_the_call_test() ->
    Self = self(),
    Time = 100,
    ok = ern_rt:run_main(
           fun() ->
               Caller = erlang:self(),
               %% the callee answers once the caller waits, or has gone on
               Callee = ern_rt:spawn(fun() ->
                                         receive
                                             {ask, Reply} ->
                                                 _ = ern_waits:waiting(Caller),
                                                 ern_rt:answer(Reply, done)
                                         end
                                     end, <<"callee">>),
               %% the adapting function runs in the caller, within the call,
               %% and takes the call's whole time, the deadline the call states
               Slow = ern_rt:adapted(Callee, fun(Message) -> timed_wait(Time), Message end),
               Self ! {result, ern_rt:call(Slow, fun(Reply) -> {ask, Reply} end, Time)}
           end, <<"main">>, ern_helpers:quiet()),
    receive {result, Answer} -> ?assertEqual('None', Answer) after 2000 -> ?assert(false) end.

%% report §6.6: the time of a call bounds the wait for the answer and
%% nothing before it: a request whose making outlasts the time is made in
%% the caller, uninterrupted, and sent all the same, and the wait that
%% begins after the time has passed ends at once. Written after the code,
%% a regression test of what §6.6 came to state
call_time_bounds_the_wait_alone_test() ->
    Self = self(),
    Time = 500,
    ok = ern_rt:run_main(
           fun() ->
               Callee = ern_rt:spawn(fun() ->
                                         receive {ask, _Reply} -> Self ! request_arrived end,
                                         receive after infinity -> ok end
                                     end, <<"callee">>),
               Caller = self(),
               %% the making takes the call's whole time, from within the
               %% call, whose clock has started
               Answer = ern_rt:call(Callee, fun(Reply) ->
                                                timed_wait(Time),
                                                Self ! {made, self() =:= Caller,
                                                        erlang:monotonic_time(millisecond)},
                                                {ask, Reply}
                                            end, Time),
               Self ! {result, Answer, erlang:monotonic_time(millisecond)}
           end, <<"main">>, ern_helpers:quiet()),
    Made = receive
               {made, InCaller, At} -> ?assert(InCaller), At
           after 5000 -> ?assert(false)
           end,
    receive request_arrived -> ok after 5000 -> ?assert(false) end,
    receive
        {result, Answer, Returned} ->
            ?assertEqual('None', Answer),
            %% no second wait of the call's time after the making
            ?assert(Returned - Made < Time)
    after 5000 -> ?assert(false)
    end.

%% report §8.6: a deadlock is found soon where nothing could deliver from
%% the start, and within about a second of the end of the last thing that
%% could, a timed wait here: while something can deliver, the reaper looks
%% once a second, since a program at rest pays for each look. A regression
%% test, written after the code; it does not measure what the program at
%% rest pays, which the log's *The Reaper's Look at Rest* does
deadlock_after_a_wait_test_() ->
    {timeout, 30, fun deadlock_after_a_wait/0}.

deadlock_after_a_wait() ->
    Quiet = ern_helpers:quiet(),
    Elapsed = fun(Entry) ->
                  Start = erlang:monotonic_time(millisecond),
                  ?assertMatch({fault, <<"deadlock">>, _},
                               ern_rt:run_main(Entry, <<"main">>, Quiet)),
                  erlang:monotonic_time(millisecond) - Start
              end,
    AtOnce = Elapsed(fun() -> ern_waits:forever() end),
    ?assert(AtOnce < 600),
    Waited = Elapsed(fun() ->
                         receive never -> ok after 300 -> ok end,
                         ern_waits:forever()
                     end),
    ?assert(Waited >= 300),
    ?assert(Waited < 2500).

%% report §8.6: every live process blocked in an untimed receive or in a
%% callForever, with no timed receive, clock alarm, or foreign code
%% pending, is a deadlock, the entry process's fault `deadlock` (§8.6);
%% each of those can still deliver, so the detector, looking while one is
%% pending, finds no deadlock: here the program waits as Ernest waits, for
%% the answer of a process outside it, which the detector does not read,
%% marked as a timed wait or as inside foreign code, or beside an alarm.
%% Report §7.3, Appendix E.21: the deadlock's trace is the entry process's
%% stack where it waits, empty here, where no frame of it is a program's; a
%% program's frame there is ern_reaper_tests'
deadlock_test() ->
    Quiet = ern_helpers:quiet(),
    ?assertMatch({fault, <<"deadlock">>, <<>>},
                 ern_rt:run_main(fun() -> ern_waits:forever() end, <<"main">>, Quiet)),
    ?assertMatch({fault, <<"deadlock">>, _},
                 ern_rt:run_main(fun() ->
                                     _ = ern_rt:spawn(fun() -> ern_waits:forever() end, <<"s">>),
                                     ern_waits:forever()
                                 end, <<"main">>, Quiet)),
    ?assertEqual(ok, ern_rt:run_main(fun() ->
                                         ern_rt:timed(),
                                         late = asked(late(1)),
                                         ern_rt:untimed()
                                     end, <<"main">>, Quiet)),
    ?assertEqual(ok, ern_rt:run_main(fun() ->
                                         Clock = ern_rt:system_process(clock),
                                         alarm(Clock, 10000000000000, ern_rt:self()),
                                         late = asked(late(1)),
                                         ok
                                     end, <<"main">>, Quiet)),
    ?assertEqual(ok, ern_rt:run_main(fun() ->
                                         ern_rt:entered_foreign(),
                                         late = asked(late(1)),
                                         ern_rt:left_foreign()
                                     end, <<"main">>, Quiet)).

%% report §8.6: a wait in a module of the host's is inside foreign code, so
%% that a program whose one process waits there, here in this test's own
%% module, is no deadlock, and the reaper looks while it waits
host_wait_is_no_deadlock_test() ->
    ?assertEqual(ok, ern_rt:run_main(fun() -> ern_waits:looked(2) end, <<"main">>,
                                     ern_helpers:quiet())).

%% report §8.6, §8.7: a compute's wait for a peer's answer is inside foreign
%% code for the look, since a peer's answer is none it sees coming: here
%% the peer's gateway is a process of this host's, outside the program,
%% which answers once the reaper has looked twice, and the program, its one
%% process waiting, ends with the value. The other waits of the runtime's
%% own that mark themselves so, a find's, a spawn's and a utilization's on
%% a peer, Os.host's, Code.load's, a restart's fresh run, the code table's
%% making and Os.exit's, are not covered here
compute_wait_is_no_deadlock_test() ->
    Gateway = erlang:spawn(fun() ->
                               receive {ern_frame, _, {compute, Alias}} ->
                                   ern_waits:looked(2),
                                   Alias ! {Alias, computed, 7}
                               end
                           end),
    true = register(ern_gateway, Gateway),
    Self = self(),
    Compute = fun() ->
                  Self ! {computed, ern_rt:compute(node(), fun(Alias) -> {compute, Alias} end,
                                                   ern_rt:deadline(600000),
                                                   {<<"p">>, <<"M.f:1">>})}
              end,
    try
        ?assertEqual(ok, ern_rt:run_main(Compute, <<"main">>, ern_helpers:quiet())),
        ?assertEqual({'Right', 7}, ern_waits:wait(computed))
    after
        %% the gateway's name goes with it once it has answered
        exit(Gateway, kill)
    end.

%% A process outside the program, which the deadlock detector does not
%% read, that answers the call it is asked once the reaper has looked Count
%% times, and the call, a callForever, which waits as Ernest waits.
late(Count) ->
    erlang:spawn(fun() ->
                     receive
                         {ask, {Alias, _}} ->
                             ern_waits:looked(Count),
                             Alias ! {Alias, answered, late}
                     end
                 end).

asked(Late) ->
    ern_rt:call_forever(Late, fun(Reply) -> {ask, Reply} end).

%% report §8.6: a process waiting for the host to load a module is not
%% waiting in a receive, so it is no deadlock. A regression test: the
%% detector read a process waiting on the code server as blocked, and a
%% program whose main loaded a module of the runtime at its first call, as
%% Io.debug loads ern_show after a timed call, ended with a false deadlock
%% whenever the detector looked during the load. Here the code server is
%% held until the detector has looked twice, so the test failed every time
%% before the fix. It covers a load made by a call, the only
%% way an Ernest process loads, and not code:ensure_loaded called directly
loading_is_not_deadlock_test() ->
    Dir = filename:join(ern_helpers:run_dir(), "ern_rt_loading_" ++ os:getpid()),
    ok = filelib:ensure_path(Dir),
    ErlangModule = ern_zz_loading,
    Forms = [{attribute, 1, module, ErlangModule}, {attribute, 1, export, [{f, 0}]},
             {function, 1, f, 0, [{clause, 1, [], [], [{atom, 1, loaded}]}]}],
    {ok, ErlangModule, Binary} = compile:forms(Forms),
    BeamFile = filename:join(Dir, atom_to_list(ErlangModule) ++ ".beam"),
    ok = file:write_file(BeamFile, Binary),
    true = code:add_patha(Dir),
    CodeServer = whereis(code_server),
    %% loaded before the server is held, which the holder's wait would
    %% otherwise ask to load it
    {module, ern_waits} = code:ensure_loaded(ern_waits),
    Holder = spawn(fun() ->
                       receive {hold, From} -> ok end,
                       erlang:suspend_process(CodeServer),
                       From ! held,
                       ern_waits:looked(2),
                       erlang:resume_process(CodeServer)
                   end),
    Self = self(),
    EntryPoint = fun() ->
                     %% counted as a timed wait while the holder takes the server
                     ern_rt:timed(),
                     Holder ! {hold, erlang:self()},
                     receive held -> ern_rt:untimed() end,
                     Self ! {loaded, ErlangModule:f()}
                 end,
    try
        ?assertEqual(ok, ern_rt:run_main(EntryPoint, <<"main">>, ern_helpers:quiet())),
        ?assertEqual(loaded, ern_waits:wait(loaded))
    after
        code:del_path(Dir),
        code:purge(ErlangModule),
        code:delete(ErlangModule),
        file:delete(BeamFile)
    end.

%% report §6.6, Appendix E.0 rule 8: a time has no upper bound; a call
%% given more than the host's longest wait, 2^32 - 1 ms, is answered as any
%% other. A regression test: the host's receive refused such a time, and
%% the call faulted with timeout_value. It does not cover a wait that
%% actually outlasts one slice of 2^32 - 1 ms
call_long_time_test() ->
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   Caller = erlang:self(),
                   %% answered once the caller waits, with the long time
                   Server = ern_rt:spawn(fun() ->
                                             receive {ask, Reply} -> ok end,
                                             ok = ern_waits:waiting(Caller),
                                             ern_rt:answer(Reply, 7)
                                         end, <<"s">>),
                   Self ! {result, ern_rt:call(Server, fun(Reply) -> {ask, Reply} end, 5000000000)}
               end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(ok, Result),
    ?assertEqual({'Some', 7}, ern_waits:wait(result)).

%% Appendix E.0 rule 8, E.15: an alarm has no upper bound either, though
%% the host's timers have one near 2^63 microseconds; the clock sets such an
%% alarm again in slices, and goes on serving. A regression test: the host
%% refused the time, the clock died, and every later alarm was lost. It
%% does not cover an alarm that actually outlasts one slice
clock_long_time_test() ->
    Quiet = ern_helpers:quiet(),
    Self = self(),
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           Clock = ern_rt:system_process(clock),
                           alarm(Clock, 10000000000000, ern_rt:self()),
                           alarm(Clock, 0, ern_rt:self()),
                           receive Time when is_integer(Time) -> ok end,
                           Self ! {alive, erlang:is_process_alive(Clock)}
                       end, <<"main">>, Quiet)),
    ?assertEqual(true, ern_waits:wait(alive)).

%% report §8.6, §6.9: a process is in the table before it runs, so that
%% what it does first finds its row, its site and its root among it. A
%% regression test for a lost count of a timed receive, kept in the row
%% then, that made such a wait a deadlock, first seen at the shell's first
%% input. Two thousand processes each look for their row first; before the
%% fix some did not find it. A race can be won by luck, so a pass confirms
%% the order rather than proving it
spawned_row_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               [ern_rt:spawn(fun() -> Self ! {row, ets:lookup(ern_processes, erlang:self())} end,
                             <<"s">>)
                || _ <- lists:seq(1, 2000)]
           end, <<"main">>, ern_helpers:quiet()),
    Rows = [ern_waits:wait(row) || _ <- lists:seq(1, 2000)],
    ?assertEqual([], [Row || Row <- Rows, Row =:= []]).

%% report §11.2: while a shell holds the terminal no deadlock is detected;
%% here an answer the runtime cannot see coming arrives after the detector
%% has looked three times, to a program that waits as Ernest waits. A
%% regression test: in line mode nothing else kept the detector away
shell_holds_no_deadlock_test() ->
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           ern_rt:hold_terminal(ern_rt:self()),
                           late = asked(late(3)),
                           ok
                       end, <<"main">>, ern_helpers:quiet())).

%% report §6.9: Down carries the process, the reason and the spawn site,
%% for a monitor made while the process runs
monitor_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Worker = ern_rt:spawn(gated(fun() -> ok end), <<"Main.main:3">>),
               ern_rt:monitor(Worker, fun(Down) -> {down, Down} end),
               Worker ! go,
               receive {down, WorkerDown} -> Self ! {d1, WorkerDown} end,
               Zero = zero(),
               Faulty = ern_rt:spawn(gated(fun() -> 1 div Zero end), <<"Main.main:5">>),
               ern_rt:monitor(Faulty, fun(Down) -> {down, Down} end),
               Faulty ! go,
               receive {down, FaultyDown} -> Self ! {d2, FaultyDown} end,
               Victim = ern_rt:spawn(fun() -> receive never -> ok end end,
                                     <<"Main.main:7">>),
               ern_rt:monitor(Victim, fun(Down) -> {down, Down} end),
               ern_rt:kill(Victim),
               receive {down, VictimDown} -> Self ! {d3, VictimDown} end,
               Self ! {pids, [Worker, Faulty, Victim]}
           end, <<"main">>, ern_helpers:quiet()),
    [Worker, Faulty, Victim] = ern_waits:wait(pids),
    ?assertEqual({'Down', Worker, 'Returned', <<"Main.main:3">>}, ern_waits:wait(d1)),
    ?assertEqual({'Down', Faulty, {'Fault', <<"division by zero">>}, <<"Main.main:5">>},
                 ern_waits:wait(d2)),
    ?assertEqual({'Down', Victim, 'Killed', <<"Main.main:7">>}, ern_waits:wait(d3)).

%% report §6.9: each monitor call produces one message, whoever else
%% monitors the process: a process monitored twice by one caller and once
%% by another gives the first two Downs and the other one. A regression
%% test, written after the code (the log's *The Rows That Grew*, a
%% process's monitors held by their callers and a caller's by the
%% processes it monitors, each read by its key alone, so that an end and a
%% caller's death cost the same however many monitors other processes
%% hold); it does not cover that cost, which no test measures
monitors_by_caller_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Watched = ern_rt:spawn(gated(fun() -> ok end), <<"Main.main:3">>),
               _ = ern_rt:spawn(fun() ->
                                    ern_rt:monitor(Watched, fun(_) -> other end),
                                    EntryProcess ! monitored,
                                    receive other -> EntryProcess ! other end
                                end, <<"Main.main:4">>),
               ern_rt:monitor(Watched, fun(_) -> first end),
               ern_rt:monitor(Watched, fun(_) -> second end),
               ern_rt:timed(),
               receive monitored -> ok end,
               Watched ! go,
               Self ! {downs, lists:sort([receive Down -> Down end || _ <- [1, 2, 3]])},
               ern_rt:untimed()
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([first, other, second], ern_waits:wait(downs)).

%% report §6.9, §9.5: a restart monitor is told of each restart, its
%% Down's reason Restarted and its site the process's spawn site, and
%% stands to the process's end, which it is told as a monitor is; a
%% monitor of the same process is told of the end alone; a restart monitor
%% made once the process has ended is told Unknown at once, with no site.
%% Each restart is waited for until its new run has begun, since a message
%% sent while a process restarts may be dropped
restart_monitor_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Zero = zero(),
               Run = fun() ->
                         EntryProcess ! {ready, erlang:self()},
                         receive go -> 1 div Zero end
                     end,
               Holder = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"Main.main:3">>),
               receive {ready, Holder} -> ok end,
               ern_rt:monitor_restarts(Holder, fun(Down) -> {restarts, Down} end),
               ern_rt:monitor(Holder, fun(Down) -> {plain, Down} end),
               Restarts = [begin
                               Holder ! go,
                               receive {ready, Holder} -> ok end,
                               receive {restarts, Down} -> Down end
                           end || _ <- [1, 2]],
               ern_rt:kill(Holder),
               Ended = receive {restarts, RestartsDown} -> RestartsDown end,
               Plain = receive {plain, PlainDown} -> PlainDown end,
               ern_waits:delivered(EntryProcess),
               Left = flush(),
               ern_rt:monitor_restarts(Holder, fun(Down) -> {late, Down} end),
               Late = receive {late, LateDown} -> LateDown end,
               Self ! {downs, {Holder, Restarts, Ended, Plain, Left, Late}}
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    {Holder, Restarts, Ended, Plain, Left, Late} = ern_waits:wait(downs),
    Restarted = {'Down', Holder, 'Restarted', <<"Main.main:3">>},
    ?assertEqual([Restarted, Restarted], Restarts),
    ?assertEqual({'Down', Holder, 'Killed', <<"Main.main:3">>}, Ended),
    ?assertEqual(Ended, Plain),
    ?assertEqual([], Left),
    ?assertEqual({'Down', Holder, 'Unknown', <<>>}, Late).

%% report Appendix E.21, §6.9: a process whose restart waits for the wrap
%% that tells its restart monitor is Calling there, with no callee, its
%% wait limited, and the moment it began after the fault was asked for;
%% the wrap waits for the test's word, so that the restart is held. A
%% regression test, written after the code; it does not cover the wait for
%% another node's answer, which the same mark covers (tell_restart_monitors/0)
restart_wait_status_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Zero = zero(),
               Run = fun() ->
                         EntryProcess ! {ready, erlang:self()},
                         receive go -> 1 div Zero end
                     end,
               Holder = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"Main.main:3">>),
               receive {ready, Holder} -> ok end,
               ern_rt:monitor_restarts(Holder, fun(Down) ->
                                                   EntryProcess ! {wrapping, erlang:self()},
                                                   receive release -> {restarts, Down} end
                                               end),
               Asked = ern_rt:monotonic(),
               Holder ! go,
               ern_rt:timed(),
               Wrapping = receive {wrapping, Delivery} -> Delivery end,
               ok = ern_waits:waiting(ern_rt:process_of(Holder)),
               Status = ern_rt:status(ern_rt:process_of(Holder)),
               Wrapping ! release,
               receive {ready, Holder} -> ok end,
               ok = ern_waits:waiting(ern_rt:process_of(Holder)),
               Again = ern_rt:status(ern_rt:process_of(Holder)),
               ern_rt:untimed(),
               Self ! {restarting, {Status, Asked, Again}},
               ern_rt:kill(Holder)
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    {Status, Asked, Again} = ern_waits:wait(restarting),
    ?assertMatch({'Some', {'Status', <<"Main.main:3">>, _, {'Calling', 'None', true, _}, _}},
                 Status),
    {'Some', {'Status', _, _, {'Calling', _, _, Since}, _}} = Status,
    ?assert(Asked =< Since),
    %% the new run waits in a receive, the mark gone with the wait
    ?assertMatch({'Some', {'Status', _, _, 'Receiving', _}}, Again).

%% report §6.9: "Where `p` dies while its restart waits, each delivery of
%% `Restarted` not yet placed ends with it, so no `Restarted` follows the
%% `Down` of `p`'s death": a process killed while its restart waits for the
%% wrap that tells its restart monitor of the restart gives the watcher
%% `Killed`, and the delivery of `Restarted` ends, though its wrap would
%% finish later. The wrap of `Restarted` is held until the watcher has its
%% `Killed`, and then let go; the end of its delivery, which the test
%% monitors, shows that no `Restarted` comes of it, since a delivery places
%% its message before it ends.
%%
%% Written before the fix: without it, the held delivery places
%% `Restarted` after `Killed`. It does not cover a wrap that returns at
%% once, whose delivery raced the death's, nor a kill by a supervisor's
%% watcher or by a peer's frame, which end the process through the same
%% kill (killed/2), nor a watcher on another node, which ern_peer_tests'
%% restarted_ended_at_a_kill_test covers
restarted_ended_at_a_kill_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Zero = zero(),
               Run = fun() ->
                         EntryProcess ! {ready, erlang:self()},
                         receive go -> 1 div Zero end
                     end,
               Holder = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"Main.main:3">>),
               receive {ready, Holder} -> ok end,
               Wrap = fun({'Down', _, 'Restarted', _} = Down) ->
                              EntryProcess ! {holding, erlang:self()},
                              receive release -> {restarts, Down} end;
                         (Down) ->
                              {restarts, Down}
                      end,
               ern_rt:monitor_restarts(Holder, Wrap),
               Holder ! go,
               Delivery = receive {holding, Holding} -> Holding end,
               DeliveryRef = erlang:monitor(process, Delivery),
               ern_rt:kill(Holder),
               Killed = receive {restarts, Down} -> Down end,
               Delivery ! release,
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               Left = [Later || {restarts, Later} <- flush()],
               Self ! {killed, {Holder, Killed, Left}}
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    {Holder, Killed, Left} = ern_waits:wait(killed),
    ?assertEqual({'Down', Holder, 'Killed', <<"Main.main:3">>}, Killed),
    ?assertEqual([], Left).

%% report §6.9: "If `p` is already dead, the message is placed at once,
%% with the reason `Unknown`", and "Each `monitor` call produces one
%% message": a watcher whose restart monitor's `Down` of a process's death
%% is still in its wrap, and which then makes a new restart monitor of the
%% dead process, gets that `Down` once its wrap finishes, and the new
%% monitor's `Unknown` beside it. The new monitor gives the reaper a second
%% end of the process, which ends no delivery of the first's.
%%
%% A regression test, which passed on the code before the fix of
%% restarted_ended_at_a_kill_test and guards that fix. It does not cover a
%% process of another node, which ern_peer_tests' monitor_after_a_loss_test
%% covers at a loss
monitor_after_a_death_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Ended = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"Main.main:3">>),
               First = fun(Down) ->
                               EntryProcess ! {holding, erlang:self()},
                               receive release -> {first, Down} end
                       end,
               ern_rt:monitor_restarts(Ended, First),
               ern_rt:kill(Ended),
               Delivery = receive {holding, Holding} -> Holding end,
               DeliveryRef = erlang:monitor(process, Delivery),
               ern_rt:monitor_restarts(Ended, fun(Down) -> {second, Down} end),
               Second = receive {second, Down} -> Down end,
               Delivery ! release,
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               Firsts = [Placed || {first, Placed} <- flush()],
               Self ! {monitored, {Ended, Firsts, Second}}
           end, <<"main">>, ern_helpers:quiet()),
    {Ended, Firsts, Second} = ern_waits:wait(monitored),
    ?assertEqual({[{'Down', Ended, 'Killed', <<"Main.main:3">>}], {'Down', Ended, 'Unknown', <<>>}},
                 {Firsts, Second}).

%% report §6.9, §9.5: a restart cancels the restarting process's own
%% monitors, its restart monitors among them, so a watcher that has
%% restarted is told nothing of the restart of the process it watched
restart_monitor_canceled_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Zero = zero(),
               Holding = fun() ->
                             EntryProcess ! {ready, erlang:self()},
                             receive go -> 1 div Zero end
                         end,
               Holder = ern_rt:spawn(ern_rt:restarting('Unlimited', Holding), <<"Main.main:3">>),
               receive {ready, Holder} -> ok end,
               Watching = fun() ->
                              case get(runs) of
                                  undefined ->
                                      put(runs, 1),
                                      ern_rt:monitor_restarts(Holder,
                                                              fun(Down) -> {restarts, Down} end),
                                      EntryProcess ! watching,
                                      receive go -> 1 div Zero end;
                                  1 ->
                                      EntryProcess ! {watching_again, erlang:self()},
                                      receive check -> EntryProcess ! {told, flush()} end
                              end
                          end,
               Watcher = ern_rt:spawn(ern_rt:restarting('Unlimited', Watching),
                                      <<"Main.main:5">>),
               receive watching -> ok end,
               Watcher ! go,
               receive {watching_again, Watcher} -> ok end,
               Holder ! go,
               receive {ready, Holder} -> ok end,
               ern_waits:delivered(Watcher),
               Watcher ! check,
               Self ! {told, receive {told, Told} -> Told end}
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    ?assertEqual([], ern_waits:wait(told)).

%% report §6.9: "What the process has asked the runtime for is canceled,
%% with what is on its way to it, whenever it asked": a monitor that an
%% alarm's delivery asks for while its process restarts, and returns from
%% before the clock takes the restart, is canceled with the process's own,
%% since the reaper takes the restart once the clock has, so that the new
%% run hears nothing of the process the delivery monitored. The clock is
%% held suspended while the delivery asks, the restart waiting on it, so
%% that the reaper has the monitor before it is asked.
%%
%% A regression test, written after the fix, which it does not guard: the
%% race was a delivery the clock started after the reaper had taken the
%% restart, which no test places there, the clock's order of its messages
%% being its own, and under the old order this test passes too, the reaper
%% ending the delivery as it took the restart. It does not cover the
%% terminal's delivery, which takes the restart beside the clock, nor a
%% delivery of an end's teller, which no restart asks and which
%% teller_after_the_restart_test covers
monitor_asked_as_restart_waits_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Clock = ern_rt:system_process(clock),
               Zero = zero(),
               Target = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"Main.main:3">>),
               Asking = fun(_Fired) ->
                            EntryProcess ! {asking, erlang:self()},
                            receive go -> ok end,
                            ern_rt:monitor(Target, fun(Down) -> {down, Down} end),
                            tick
                        end,
               Run = fun() ->
                         case get(runs) of
                             undefined ->
                                 put(runs, 1),
                                 alarm(Clock, 0, ern_rt:adapted(ern_rt:self(), Asking)),
                                 receive crash -> 1 div Zero end;
                             1 ->
                                 EntryProcess ! {new_run, erlang:self()},
                                 receive check -> EntryProcess ! {left, flush()} end
                         end
                     end,
               Restarting = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"Main.main:5">>),
               Delivery = receive {asking, Asker} -> Asker end,
               DeliveryRef = erlang:monitor(process, Delivery),
               erlang:suspend_process(Clock),
               erlang:trace(Restarting, true, [send]),
               Restarting ! crash,
               receive {trace, Restarting, send, {new_run, _, _}, Clock} -> ok end,
               erlang:trace(Restarting, false, [send]),
               Delivery ! go,
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               erlang:resume_process(Clock),
               receive {new_run, Restarting} -> ok end,
               ern_rt:monitor(Target, fun(Down) -> {ended, Down} end),
               Target ! stop,
               receive {ended, _} -> ok end,
               ern_waits:delivered(Restarting),
               Restarting ! check,
               Self ! {left, receive {left, Left} -> Left end}
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    ?assertEqual([], ern_waits:wait(left)).

%% report §6.9, §9.5: demonitor ends every monitor the caller holds on a
%% process, a restart monitor beside a monitor, so the process's end tells
%% the caller nothing of them, while a monitor made after the demonitor is
%% told, which shows the end was taken; a Down already in the caller's
%% mailbox stays; and a demonitor of a process the caller does not
%% monitor does nothing. It does not cover a Down on its way as the
%% demonitor is made, which no test can place there at will
demonitor_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Spawn = fun(Site) -> ern_rt:spawn(fun() -> receive go -> ok end end, Site) end,
               Ended = Spawn(<<"Main.main:3">>),
               ern_rt:monitor(Ended, fun(Down) -> {ended, Down} end),
               ern_rt:monitor(Ended, fun(Down) -> {ended, Down} end),
               Ended ! go,
               receive {ended, _} -> ok end,
               ern_waits:delivered(EntryProcess),
               'Unit' = ern_rt:demonitor(Ended),
               Watched = Spawn(<<"Main.main:6">>),
               ern_rt:monitor(Watched, fun(Down) -> {plain, Down} end),
               ern_rt:monitor_restarts(Watched, fun(Down) -> {restarts, Down} end),
               'Unit' = ern_rt:demonitor(Watched),
               Unwatched = Spawn(<<"Main.main:9">>),
               'Unit' = ern_rt:demonitor(Unwatched),
               ern_rt:monitor(Watched, fun(Down) -> {late, Down} end),
               ern_rt:kill(Watched),
               Late = receive {late, LateDown} -> LateDown end,
               ern_waits:delivered(EntryProcess),
               Self ! {demonitored, {Ended, Watched, Late, flush()}}
           end, <<"main">>, ern_helpers:quiet()),
    {Ended, Watched, Late, Left} = ern_waits:wait(demonitored),
    ?assertEqual({'Down', Watched, 'Killed', <<"Main.main:6">>}, Late),
    ?assertEqual([{ended, {'Down', Ended, 'Returned', <<"Main.main:3">>}}], Left).

%% report §6.9, §8.6: the runtime keeps nothing of a process that has
%% ended, so a monitor made after its end answers Unknown with no spawn
%% site. A regression test: the runtime kept a row for every process that
%% had ever ended, which a server spawning a process per request grew
%% without bound, and the idle deadlock check once copied them all.
ended_rows_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Zero = zero(),
               Pids = [ern_rt:spawn(fun() -> 1 div Zero end, <<"Main.main:2">>)
                       || _ <- lists:seq(1, 50)],
               [ern_rt:monitor(Pid, fun(Down) -> {ended, Down} end) || Pid <- Pids],
               [receive {ended, _} -> ok end || _ <- Pids],
               Self ! {row, ets:lookup(ern_processes, lists:last(Pids))},
               ern_rt:monitor(lists:last(Pids), fun(Down) -> {down, Down} end),
               receive {down, Down} -> Self ! {late, {lists:last(Pids), Down}} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([], ern_waits:wait(row)),
    {Last, Late} = ern_waits:wait(late),
    ?assertEqual({'Down', Last, 'Unknown', <<>>}, Late).

%% A process body that starts once it is told to, so that a monitor can be
%% made while it runs.
gated(Function) ->
    fun() -> receive go -> Function() end end.

%% report §7.3, §6.9, §11.2: a failure of the runtime is the host's class
%% and reason, the entry process's fault carries its trace beside it,
%% empty where no frame is a program's (Appendix E.21), and a monitor's
%% Down carries the text alone. A regression test: the stack was dropped;
%% a trace with a program's frames is ern_emitter_tests'.
runtime_failure_test() ->
    Self = self(),
    Bad = fun() -> binary_to_integer(atom_to_binary(zero_text())) end,
    ?assertMatch({fault, <<"error:badarg">>, <<>>},
                 ern_rt:run_main(Bad, <<"main">>, ern_helpers:quiet())),
    ok = ern_rt:run_main(
           fun() ->
               Pid = ern_rt:spawn(gated(Bad), <<"Main.main:2">>),
               ern_rt:monitor(Pid, fun(Down) -> {down, Down} end),
               Pid ! go,
               receive {down, Down} -> Self ! {down, Down} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"error:badarg">>}, <<"Main.main:2">>},
                 ern_waits:wait(down)).

%% report §6.9, §6.5: a monitor's wrap that faults is the fault of the
%% process it delivers to, and the runtime goes on. A regression test: the
%% wrap ran in the runtime's reaper, whose death left every later spawn
%% waiting for ever.
faulting_wrap_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Zero = zero(),
               Watcher = ern_rt:spawn_monitored(
                           fun() ->
                               _ = ern_rt:spawn_monitored(fun() -> ok end,
                                                          fun(_) -> 1 div Zero end, <<"w">>),
                               waiting()
                           end, fun(Down) -> {watcher, Down} end, <<"Main.main:3">>),
               receive {watcher, WatcherDown} -> Self ! {d1, WatcherDown} end,
               _ = ern_rt:spawn_monitored(fun() -> ok end, fun(Down) -> {later, Down} end,
                                          <<"Main.main:5">>),
               receive {later, LaterDown} -> Self ! {d2, LaterDown} end,
               Watcher
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"division by zero">>}, <<"Main.main:3">>},
                 ern_waits:wait(d1)),
    ?assertMatch({'Down', _, 'Returned', <<"Main.main:5">>}, ern_waits:wait(d2)).

%% Appendix E.21: `live` answers the processes that have not ended, and so
%% leaves out one that has ended before the runtime's reaper has taken its
%% end, which the reaper, suspended, cannot take here. A regression test,
%% written after the fix: the listing read the rows alone, which stand
%% until the reaper takes a process's end, so that a load undone was read
%% now and then as leaving its processes running (ern_code_load_tests'
%% load_caller_ends)
live_leaves_out_the_ended_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Ended = ern_rt:spawn(fun waiting/0, <<"M.ended:1">>),
               Pid = ern_rt:process_of(Ended),
               Reaper = ern_rt:launch_reaper(),
               true = erlang:suspend_process(Reaper),
               MonitorRef = erlang:monitor(process, Pid),
               ern_rt:kill(Ended),
               ern_rt:timed(),
               receive {'DOWN', MonitorRef, process, _, _} -> ern_rt:untimed() end,
               Self ! {live, lists:member(Pid, ern_rt:processes())},
               true = erlang:resume_process(Reaper)
           end, <<"M.main">>, ern_helpers:quiet()),
    ?assertEqual(false, ern_waits:wait(live)).

%% report §6.9, §12.9: a restarting function called where the runtime
%% applies a function for another process faults with its cause before
%% anything of a restart begins: in a monitor's wrap, the fault of the
%% process the wrap delivers to, met at the `receive` that reaches it
%% (§6.3); in an adapted address's function that the process kept for the
%% address applies on delivery, the target's; and so where the target is on
%% another node and the kept process acts for none, as the function itself
%% sees, that target being out of reach here (§6.5). An adapted address's
%% function that a send applies runs in the sender, and restarts there.
%% Written with the code
restart_where_the_runtime_applies_test() ->
    Self = self(),
    Far = ern_helpers:far_process(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Restarting = ern_rt:restarting('Unlimited', fun() -> 'Unit' end),
               Ended = fun(Tag) -> fun(Down) -> {Tag, Down} end end,
               _ = ern_rt:spawn_monitored(
                     fun() ->
                         _ = ern_rt:spawn_monitored(fun() -> ok end, fun(_) -> Restarting() end,
                                                    <<"w">>),
                         waiting()
                     end, Ended(wrapped), <<"Main.wrapped:3">>),
               receive {wrapped, WrappedDown} -> Self ! {wrapped, WrappedDown} end,
               Target = ern_rt:spawn_monitored(fun waiting/0, Ended(target), <<"Main.target:5">>),
               kept_applied(ern_rt:adapted(Target, fun(_) -> Restarting() end)),
               receive {target, TargetDown} -> Self ! {target, TargetDown} end,
               kept_applied(ern_rt:adapted(Far, fun(_) ->
                                                    try Restarting()
                                                    catch throw:{ern, fault, Cause} ->
                                                        Self ! {far, Cause}
                                                    end
                                                end)),
               Sent = ern_rt:spawn(fun() ->
                                       receive Message -> EntryProcess ! {sent, Message} end
                                   end, <<"Main.sent:9">>),
               ern_rt:send(ern_rt:adapted(Sent, fun(_) -> Restarting() end), go),
               receive {sent, Message} -> Self ! {sent, Message} end
           end, <<"main">>, ern_helpers:quiet()),
    Cause = <<"restart in a function the runtime applies">>,
    ?assertMatch({'Down', _, {'Fault', Cause}, <<"Main.wrapped:3">>}, ern_waits:wait(wrapped)),
    ?assertMatch({'Down', _, {'Fault', Cause}, <<"Main.target:5">>}, ern_waits:wait(target)),
    ?assertEqual(Cause, ern_waits:wait(far)),
    ?assertEqual('Unit', ern_waits:wait(sent)).

%% report §6.9, §10, §12.9, Appendix E.15: a restarting function called in
%% any wrap the process of a delivery applies faults so, an alarm's as a
%% monitor's, the fault the recipient's, met at the `receive` that reaches
%% it (§6.3). A
%% regression test, written after the report named every such wrap (the
%% log's *The Release Review Before 0.7.0*, *The round*): the code applied
%% the rule to each delivery already (counted_link/3)
restart_in_an_alarms_wrap_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Restarting = ern_rt:restarting('Unlimited', fun() -> 'Unit' end),
               _ = ern_rt:spawn_monitored(
                     fun() ->
                         Clock = ern_rt:system_process(clock),
                         alarm(Clock, 0, ern_rt:adapted(ern_rt:self(),
                                                        fun(_) -> Restarting() end)),
                         waiting()
                     end, fun(Down) -> {alarmed, Down} end, <<"Main.alarmed:3">>),
               receive {alarmed, Down} -> Self ! {alarmed, Down} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"restart in a function the runtime applies">>},
                  <<"Main.alarmed:3">>},
                 ern_waits:wait(alarmed)).

%% A message applied by the process kept for Address, as a peer's worker
%% hands it one, and the kept process stopped.
kept_applied(Address) ->
    Kept = ern_rt:kept(Address),
    Kept ! {apply, message},
    receive {applied, Kept} -> ok end,
    Kept ! stop.

%% report §6.5, E.15, §12.9: an alarm's function that never finishes holds
%% up no other alarm, since the process of its delivery applies it. A
%% regression test: the clock applied it itself, and froze for every
%% process.
endless_alarm_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Clock = ern_rt:system_process(clock),
               %% an alarm's function that computes and never finishes, the
               %% test's subject, which a wait would not stand for
               Endless = fun Endless(Argument) -> Endless(Argument) end,
               alarm(Clock, 10, ern_rt:adapted(ern_rt:self(), Endless)),
               alarm(Clock, 50, ern_rt:adapted(ern_rt:self(), fun(_) -> tick end)),
               receive tick -> Self ! ticked end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(ticked, wait_atom(ticked)).

%% An atom whose text is no integer, which the compiler cannot see through.
zero_text() -> list_to_atom("zero").

%% report §6.5: an adapted address turns a message on its way to the target
adapted_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Adapted = ern_rt:adapted(ern_rt:self(), fun(Number) -> {tick, Number} end),
               ern_rt:send(Adapted, 7),
               receive {tick, 7} -> Self ! adapted end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(adapted, wait_atom(adapted)).

%% report §8.6: main's fault is reported, and the program's other processes
%% end with it, by ProgramEnd
main_fault_test() ->
    Self = self(),
    Watcher = spawn(fun() ->
                        receive
                            {watch, Waiter, EntryProcess} ->
                                MonitorRef = erlang:monitor(process, Waiter),
                                EntryProcess ! watched,
                                receive
                                    {'DOWN', MonitorRef, process, Waiter, ExitReason} ->
                                        Self ! {waiter_ended, ExitReason}
                                end
                        end
                    end),
    ?assertMatch({fault, <<"division by zero">>, _},
                 ern_rt:run_main(fun() ->
                                     Waiter = ern_rt:spawn(fun() -> receive _ -> ok end end,
                                                           <<"w">>),
                                     Watcher ! {watch, Waiter, erlang:self()},
                                     receive watched -> ok end,
                                     1 div zero()
                                 end, <<"main">>, ern_helpers:quiet())),
    ?assertEqual({ern, program_end}, ern_waits:wait(waiter_ended)).

%% report §8.6, §11.2: a process that faults once the entry process has
%% died, where no subscriber waits, and before the end ends it, dies with
%% the reason ProgramEnd as every live process does, and its fault is not
%% reported. The fault is a callForever's on the entry process, `callee
%% returned without answering`, which comes only once the entry has died.
%% A regression test: such a fault was reported before the program's end
%% stopped its process; an accept on a listener its owner, the entry
%% process, took with it held this until such an accept answered
%% `Left(Closed)` (Appendix E.18)
fault_at_the_programs_end_not_reported_test() ->
    ?assertEqual({{ern, program_end}, [], 1}, faulted_at_the_end(fun(Run) -> Run end)).

%% report §8.6, §6.9, §11.2: a restarting process that faults so does not
%% restart: it dies with the reason ProgramEnd, and no fault of it is
%% reported; its function's runs are counted, so that a restart shows
%% though its report did not reach the reporter. One restart is allowed, so
%% that a process that restarts ends with its second fault. A regression
%% test: such a process was reported as `faulted, restarted` and ran again
%% until the program's end stopped it
restarting_at_the_programs_end_not_restarted_test() ->
    Restarting = fun(Run) -> ern_rt:restarting({'RestartLimit', 1, 60000}, Run) end,
    ?assertEqual({{ern, program_end}, [], 1}, faulted_at_the_end(Restarting)).

%% How a process of the run's ended, what was reported, and how many runs
%% its function began, where the process, spawned from Spawned of its
%% function, waits in a callForever on the entry process as the entry
%% returns, no subscriber waiting. The end's flush, which comes once the
%% end's wait is over and before the end ends the program's processes,
%% waits for the process's end, which a host process watches.
faulted_at_the_end(Spawned) ->
    Self = self(),
    Flush = fun() -> Self ! {ended, watched_end()} end,
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               Run = fun() ->
                         Self ! ran,
                         ern_rt:call_forever(EntryProcess, fun(Reply) -> {never, Reply} end)
                     end,
               Caller = ern_rt:spawn(Spawned(Run), <<"M.caller:1">>),
               _ = watched(Self, caller, ern_rt:process_of(Caller)),
               ok = ern_waits:calling(ern_rt:process_of(Caller))
           end, <<"M.main">>,
           ern_helpers:quiet(#{faults => ern_helpers:reporter(), flush => Flush})),
    {caller, {none, ExitReason}} = ern_waits:wait(ended),
    {ExitReason, ern_helpers:reported(), runs(0)}.

%% The runs a function began, each told as `ran`, counted from Count.
runs(Count) ->
    receive ran -> runs(Count + 1) after 0 -> Count end.

%% report §8.2, Appendix E.15: the clock fires an alarm, carrying the time
%% it fired, which Clock.now reads
clock_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Clock = ern_rt:system_process(clock),
               Now = ern_rt:now(),
               alarm(Clock, 5, ern_rt:self()),
               %% Appendix E.15: the alarm carries the time it fired
               receive Fired when is_integer(Fired) -> Self ! {clock_ok, Fired >= Now} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(true, ern_waits:wait(clock_ok)).

%% report Appendix E.15: Clock.now reads the host's clock and sends no
%% message, so it answers while the clock's process cannot. A regression
%% test: `now` asked the clock's process.
clock_now_reads_the_host_test_() ->
    {timeout, 10, fun clock_now_reads_the_host/0}.

clock_now_reads_the_host() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Clock = ern_rt:system_process(clock),
               true = erlang:suspend_process(Clock),
               Answer = (ern_named:function('ern@clock', now))(),
               true = erlang:resume_process(Clock),
               Self ! {now, Answer}
           end, <<"main">>, ern_helpers:quiet()),
    Now = ern_waits:wait(now),
    ?assert(is_integer(Now) andalso abs(Now - erlang:system_time(millisecond)) < 1000).

%% report §12.2: a process's end is a host term, since foreign code may
%% observe it: normal, {ern, fault, Text, Trace} for every fault, a cause
%% stated with its rule (§7.4) and a failure of the runtime alike (§7.3),
%% {ern, killed}, {ern, program_end}; a socket's {ern, closed} is
%% ern_tcp_tests'. The division's term is a regression test of the one
%% fault term, written after the code, where it had no trace; its trace is
%% empty here, where no frame is a program's (Appendix E.21)
host_exit_reason_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Zero = zero(),
               Good = ern_rt:spawn(fun() -> receive go -> ok end end, <<"Main.main:3">>),
               erlang:monitor(process, Good),
               Good ! go,
               receive {'DOWN', _, process, Good, GoodReason} -> Self ! {r1, GoodReason} end,
               Bad = ern_rt:spawn(fun() -> receive go -> 1 div Zero end end,
                                  <<"Main.main:5">>),
               erlang:monitor(process, Bad),
               Bad ! go,
               receive {'DOWN', _, process, Bad, BadReason} -> Self ! {r2, BadReason} end,
               Victim = ern_rt:spawn(fun() -> receive never -> ok end end,
                                     <<"Main.main:7">>),
               erlang:monitor(process, Victim),
               ern_rt:kill(Victim),
               receive {'DOWN', _, process, Victim, VictimReason} -> Self ! {r3, VictimReason} end,
               Failed = ern_rt:spawn(fun() -> receive go -> erlang:error(boom) end end,
                                     <<"Main.main:9">>),
               erlang:monitor(process, Failed),
               Failed ! go,
               receive {'DOWN', _, process, Failed, FailedReason} -> Self ! {r4, FailedReason} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(normal, ern_waits:wait(r1)),
    ?assertEqual({ern, fault, <<"division by zero">>, <<>>}, ern_waits:wait(r2)),
    ?assertEqual({ern, killed}, ern_waits:wait(r3)),
    ?assertMatch({ern, fault, <<"error:boom">>, Trace} when is_binary(Trace), ern_waits:wait(r4)),
    %% a process still alive when main returns ends with the program
    {_, RunRef} = spawn_monitor(
                    fun() ->
                        ern_rt:run_main(
                          fun() ->
                              Waiter = ern_rt:spawn(fun() -> receive never -> ok end end,
                                                    <<"Main.main:9">>),
                              Self ! {waiter, {Waiter, erlang:self()}},
                              %% the program ends once the test monitors the process
                              ern_rt:timed(),
                              receive monitored -> ern_rt:untimed() end
                          end, <<"main">>, ern_helpers:quiet())
                    end),
    {Waiter, EntryProcess} = ern_waits:wait(waiter),
    MonitorRef = erlang:monitor(process, Waiter),
    EntryProcess ! monitored,
    receive
        {'DOWN', MonitorRef, process, Waiter, ExitReason} ->
            ?assertEqual({ern, program_end}, ExitReason)
    after 2000 -> error(no_program_end)
    end,
    %% the runner's end: it deletes the run's tables after the waiter has
    %% ended, and the next test makes them again
    receive {'DOWN', RunRef, process, _, _} -> ok end.

%% Appendix E.21: a trace ends with the outermost frame of the program's
%% code, the frames beneath it left out, so a stack that holds no frame of
%% a unit of Ernest code, here twenty of this module's beneath the host's
%% raise, has an empty trace. A regression test, written after the code;
%% the twelve frames a program's deep stack keeps are ern_emitter_tests'
%% trace_twelve_frames_test's
trace_without_program_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Failed = ern_rt:spawn(fun() -> receive Text -> nested(20, Text) end end,
                                     <<"Main.main:3">>),
               erlang:monitor(process, Failed),
               Failed ! <<"x">>,
               receive {'DOWN', _, process, Failed, ExitReason} -> Self ! {trace, ExitReason} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ern, fault, <<"error:badarg">>, <<>>}, ern_waits:wait(trace)).

%% Twice N calls deep, each returning to another function than the last,
%% so that the host keeps each frame, and then a raise of a function the
%% host's compiler takes to return, which leaves the calls body calls.
nested(0, Text) -> binary_to_integer(Text);
nested(N, Text) -> 1 + nested_again(N - 1, Text).

nested_again(N, Text) -> 1 + nested(N, Text).

%% report §6.9: a process the host ends otherwise, here killed by foreign
%% code, has the reason Fault(text), the host's term as the host writes it.
%% A regression test of the sentence, written after the code
host_ended_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Victim = ern_rt:spawn(fun() -> receive never -> ok end end, <<"Main.main:3">>),
               ern_rt:monitor(Victim, fun(Down) -> {down, Down} end),
               erlang:exit(Victim, kill),
               receive {down, Down} -> Self ! {d, Down} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"killed">>}, <<"Main.main:3">>}, ern_waits:wait(d)).

%% report §8.6: a subscription and a read in progress are sources that can
%% still deliver, so a program waiting on one is not deadlocked
sources_test() ->
    %% a key that arrives after the detector has looked twice
    Key = fun() -> ern_waits:looked(2), "x" end,
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           %% report §12.1: the subscription is answered once the mode is set
                           subscribe(ern_rt:system_process(terminal)),
                           receive _ -> ok end
                       end, <<"main">>, ern_helpers:quiet(#{keys => Key}))),
    %% a line that takes as long to arrive
    Slow = fun() -> ern_waits:looked(2), "hello\n" end,
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           Stdin = ern_rt:system_process(stdin),
                           {'Some', {'Some', <<"hello">>}} =
                               ern_rt:call(Stdin, fun(Reply) -> {'ReadLine', Reply} end, 5000),
                           ok
                       end, <<"main">>, ern_helpers:quiet(#{stdin => Slow}))).

%% report §8.6, §6.5: a message an alarm delivers through an adapted address
%% is in flight until its delivery process ends, `adapted` making no process of its
%% own, so the program that waits for it is not deadlocked; here the
%% adapting function, which the delivery runs, waits for the detector to
%% look twice
adapted_in_flight_test() ->
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           Clock = ern_rt:system_process(clock),
                           Slow = fun(_) -> ern_waits:looked(2), tick end,
                           alarm(Clock, 0, ern_rt:adapted(ern_rt:self(), Slow)),
                           receive tick -> ok end
                       end, <<"main">>, ern_helpers:quiet())).

%% report §6.5: an address seen through a function is the target and the
%% function, not a process, so adapting costs nothing that accumulates. An
%% alarm's delivery is a process of its own until it has delivered (§6.9),
%% linked to the clock, which links to nothing else (counted_link/3), so
%% the live processes are counted once each process the clock links to has
%% ended.
%%
%% A regression test: they were counted once each delivery had taken its
%% row, which it does before it ends, and the count held one that had not
%% yet ended. It covers the alarms' deliveries alone, and one that never
%% ends cancels it at its time limit
adapted_is_not_a_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Before = alive(),
               Clock = ern_rt:system_process(clock),
               EntryProcess = ern_rt:self(),
               lists:foreach(fun(_) ->
                                 alarm(Clock, 0, ern_rt:adapted(EntryProcess, fun(_) -> tick end))
                             end, lists:seq(1, 100)),
               lists:foreach(fun(_) -> receive tick -> ok end end, lists:seq(1, 100)),
               ern_rt:timed(),
               {links, Deliveries} = erlang:process_info(Clock, links),
               ern_waits:ended(Deliveries),
               ern_rt:untimed(),
               Self ! {counts, Before, alive()}
           end, <<"main">>, ern_helpers:quiet()),
    {Before, After} = wait_counts(),
    ?assertEqual(Before, After).

%% The processes alive, not those that have ended and are being removed,
%% which the host's count of processes still holds.
alive() ->
    length([Pid || Pid <- erlang:processes(), erlang:is_process_alive(Pid)]).

%% report §8.4, §6.5: an address handed to a foreign function arrives as
%% the checking proxy, and the proxy names the process behind it, so what
%% the runtime holds of a process, its terminal (§11.2) among it, is the
%% process and not the proxy
proxy_names_its_process_test() ->
    Self = self(),
    Descriptor = {address, string, <<"a String">>, hash(<<"String">>)},
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               [Proxy] = ern_boundary:expose({list, Descriptor}, [EntryProcess]),
               Self ! {proxy, {Proxy, ern_rt:process_of(Proxy), EntryProcess}}
           end, <<"main">>, ern_helpers:quiet()),
    {Proxy, Behind, EntryProcess} = ern_waits:wait(proxy),
    ?assertNotEqual(EntryProcess, Proxy),
    ?assertEqual(EntryProcess, Behind).

%% report §8.4: an address that crossed into foreign code comes back as the
%% program's own at the type it crossed at, as it does inside an answer
%% Ernest code gave to a Reply foreign code relayed, every address of which
%% crossed; a process of the program's whose address foreign code was never
%% given is a bad value. A regression test: the second was the program's
%% own at whatever type foreign code named
never_given_address_test() ->
    Self = self(),
    Descriptor = {address, string, <<"a String">>, hash(<<"String">>)},
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               [Proxy] = ern_boundary:expose({list, Descriptor}, [EntryProcess]),
               Given = ern_boundary:value(Descriptor, Proxy, <<"bad return">>),
               Found = try ern_boundary:value(Descriptor, EntryProcess, <<"bad return">>)
                       catch throw:Thrown -> Thrown
                       end,
               Self ! {held, {EntryProcess, Given, Found}}
           end, <<"main">>, ern_helpers:quiet()),
    {EntryProcess, Given, Found} = ern_waits:wait(held),
    ?assertEqual(EntryProcess, Given),
    ?assertEqual({ern, fault, <<"bad return">>}, Found).

%% report §8.4: a Set from foreign code is checked to its whole depth, so a
%% map whose values are not [] is no Set, as an argument foreign code calls
%% a function of the program's with and as a return that holds a Float,
%% which the check makes again for its negative zeros; report §12.3: the
%% cause writes the host's term as foreign code gave it. A regression test:
%% the check's second match took such a map as the set of its keys
map_of_marks_is_no_set_test() ->
    Pairs = "foreign fn pairs(items : List(Foreign.Term)) : Foreign.Term ="
            " \"maps:from_list/1\"\n",
    NotSet = "pairs([Foreign.term(#(1, 2)), Foreign.term(#(3, \"x\"))])",
    Main = "export fn main() : Unit = ",
    ?assertMatch({{fault, <<"an argument of M.main from foreign code does not match Set(Int)">>,
                   _}, _},
                 ern_program:run(
                     "foreign fn applied(f : (Set(Int)) -> Int, arguments : List(Foreign.Term))"
                     " : Int = \"erlang:apply/2\"\n" ++ Pairs ++ Main ++
                     "Io.println(Int.toString(applied(fn(set) = Set.size(set), [" ++ NotSet
                     ++ "])))\n")),
    ?assertMatch({{fault, <<"the return of foreign function erlang:list_to_tuple/1 does not match"
                            " #(Float, Set(Int)): field 2, is #{1 => 2,3 => <<\"x\">>}">>, _}, _},
                 ern_program:run(
                     "foreign fn beside(items : List(Foreign.Term)) : #(Float, Set(Int)) ="
                     " \"erlang:list_to_tuple/1\"\n" ++ Pairs ++ Main ++
                     "{ let #(_, set) = beside([Foreign.term(1.5), " ++ NotSet ++ "]);"
                     " Io.println(Int.toString(Set.size(set))) }\n")),
    ?assertMatch({{fault, <<"the return of foreign function maps:from_list/1 does not match"
                            " Set(Int): is #{1 => 2,3 => <<\"x\">>}">>, _}, _},
                 ern_program:run(
                     "foreign fn notSet(items : List(Foreign.Term)) : Set(Int) ="
                     " \"maps:from_list/1\"\n" ++ Main ++
                     "Io.println(Int.toString(Set.size(notSet([Foreign.term(#(1, 2)),"
                     " Foreign.term(#(3, \"x\"))]))))\n")).

%% report §11.2, §12.3: a term of the host's that a cause or an
%% `Other(text)` holds is written as `~0tp` writes it, a binary of UTF-8
%% as its text, a term of ASCII alone as before; with a limit, the host
%% cuts a long term and ends what it cuts with `...`. A regression test:
%% `~0p` wrote each byte of the UTF-8 as a character, `<<"Ã¥Ã¤Ã¶">>`
host_term_test() ->
    Text = <<"{<<\"åäö\"/utf8>>}"/utf8>>,
    ?assertEqual({Text, Text},
                 {ern_rt:host_term({<<"åäö"/utf8>>}), ern_rt:host_term({<<"åäö"/utf8>>}, 80)}),
    Ascii = <<"{ok,[1,2],#{a => <<\"x\">>}}">>,
    ?assertEqual({Ascii, Ascii}, {ern_rt:host_term({ok, [1, 2], #{a => <<"x">>}}),
                                  ern_rt:host_term({ok, [1, 2], #{a => <<"x">>}}, 80)}),
    ?assertEqual(<<"[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,"
                   "28|...]">>,
                 ern_rt:host_term(lists:seq(1, 60), 80)).

%% report §8.4, Appendix E.21: an address of the program's that foreign
%% code gives back at another type than it crossed at is foreign, and
%% `Process.fromAddress` of it is the process the address names, through
%% the check in front of that process, and not the checker
retyped_address_names_its_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               {Checker, Held} = retyped(EntryProcess),
               Self ! {behind, {Checker, Held, ern_rt:process_of(Held), EntryProcess}}
           end, <<"main">>, ern_helpers:quiet()),
    {Checker, Held, Behind, EntryProcess} = ern_waits:wait(behind),
    ?assertMatch({foreign, Checker, EntryProcess, string, _}, Held),
    ?assertEqual(EntryProcess, Behind).

%% report §8.4, Appendix E.21: such an address carries the process it names,
%% and names it where no row of the check in front of that process leads
%% there, as on another node than the check's: here once the program has
%% ended, and the check's rows with it. Written before its code, and red
%% there: the address named the check
retyped_address_carries_its_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               {_, Held} = retyped(EntryProcess),
               Self ! {held, {Held, EntryProcess}}
           end, <<"main">>, ern_helpers:quiet()),
    {Held, EntryProcess} = ern_waits:wait(held),
    ?assertEqual(EntryProcess, ern_rt:process_of(Held)).

%% report §8.4: the address of a process of another node, which crossed into
%% foreign code here, comes back as the program's own at the type it crossed
%% at, as the address of a process of this node does, and at another type is
%% foreign, carrying that process. Written before its code, and red there:
%% at its own type it came back foreign, that process having no row here
far_address_given_back_test() ->
    Self = self(),
    Far = ern_helpers:far_process(),
    ok = ern_rt:run_main(
           fun() ->
               Checker = ern_boundary:expose(address_at(int, <<"Int">>), Far),
               Same = ern_boundary:value(address_at(int, <<"Int">>), Checker, <<"bad return">>),
               Other = ern_boundary:value(address_at(string, <<"String">>), Checker,
                                          <<"bad return">>),
               Self ! {given_back, {Checker, Same, Other}}
           end, <<"main">>, ern_helpers:quiet()),
    {Checker, Same, Other} = ern_waits:wait(given_back),
    ?assertEqual(Far, Same),
    ?assertMatch({foreign, Checker, Far, string, _}, Other).

%% report §8.4, §6.9, Appendix E.21: a `kill` of the process behind such an
%% address ends the process the address names, and the check in front of
%% that process ends at that process's end, as every check does
retyped_address_kill_ends_its_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Target = ern_rt:spawn(fun waiting/0, <<"Main.target:3">>),
               ern_rt:monitor(Target, fun(Down) -> {down, Down} end),
               {Checker, Held} = retyped(Target),
               CheckerRef = erlang:monitor(process, Checker),
               ern_rt:kill(ern_rt:process_of(Held)),
               Ended = receive {'DOWN', CheckerRef, process, _, ExitReason} -> ExitReason end,
               %% the checker ends at its target's end, so a target the
               %% kill ended has ended by now, and its Down is on its way
               Down = case erlang:is_process_alive(Target) of
                          true -> alive;
                          false -> receive {down, TargetDown} -> TargetDown end
                      end,
               Self ! {killed, {Ended, Down}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({normal, {'Down', _, 'Killed', <<"Main.target:3">>}}, ern_waits:wait(killed)).

%% report §8.4, §12.3: a message foreign code sends to an adapted address
%% over such an address, of another type than the adapted address crossed
%% at, faults the process the address names, its cause naming the type the
%% adapted address crossed at, and not the type of the check in front of
%% that process
retyped_address_bad_message_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Target = ern_rt:spawn(fun waiting/0, <<"Main.target:3">>),
               ern_rt:monitor(Target, fun(Down) -> {down, Down} end),
               {_, Held} = retyped(Target),
               Adapted = ern_rt:adapted(Held, fun(Bool) -> atom_to_binary(Bool) end),
               Outer = ern_boundary:expose(address_at(bool, <<"Bool">>), Adapted),
               Outer ! <<"no Bool">>,
               receive {down, Down} -> Self ! {d, Down} end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"message does not match Bool">>}, <<"Main.target:3">>},
                 ern_waits:wait(d)).

%% report §6.5, §8.4, §6.9: a fault in the function of an adapted address
%% over such an address is the fault of the process the address names,
%% which a restarting one meets at the `receive` that reaches it and is
%% restarted for, and the
%% check in front of that process lives on, so that what foreign code sends
%% it afterwards reaches the process's next run
retyped_address_fault_in_function_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               Zero = zero(),
               Run = fun() ->
                         ern_rt:send(EntryProcess, run),
                         receive
                             {'$ern_fault', Fault} -> erlang:throw(Fault);
                             Taken -> ern_rt:send(EntryProcess, {took, Taken})
                         end
                     end,
               Worker = ern_rt:spawn(ern_rt:restarting({'RestartLimit', 1, 60000}, Run),
                                     <<"Main.worker:2">>),
               {Checker, Held} = retyped(Worker),
               Adapted = ern_rt:adapted(Held, fun(_) -> integer_to_binary(1 div Zero) end),
               Outer = ern_boundary:expose(address_at(bool, <<"Bool">>), Adapted),
               receive run -> ok end,
               CheckerRef = erlang:monitor(process, Checker),
               Outer ! true,
               %% the worker's next run, or the end of the check in front
               %% of it, whichever the fault brings
               Met = receive
                         run -> restarted;
                         {'DOWN', CheckerRef, process, _, ExitReason} -> {ended, ExitReason}
                     end,
               case Met of
                   restarted ->
                       Checker ! 7,
                       receive {took, Taken} -> Self ! {met, {restarted, Taken}} end;
                   _ ->
                       Self ! {met, Met}
               end
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual({restarted, 7}, ern_waits:wait(met)),
    ?assertMatch({'FaultReport', _, <<"Main.worker:2">>, <<"division by zero">>, true, _, _,
                  'None', 'None', _},
                 ern_waits:wait(reported)).

%% Target's address given to foreign code at Int, and the checker in front
%% of it given back by foreign code at String, held as the program holds it
%% (report §8.4).
retyped(Target) ->
    Checker = ern_boundary:expose(address_at(int, <<"Int">>), Target),
    {Checker, ern_boundary:value(address_at(string, <<"String">>), Checker, <<"bad return">>)}.

%% An address's descriptor as the emitter writes it (report §8.4): the
%% descriptor of its messages, the cause a message that does not match
%% faults with, which names Type, and the hash of Type, by which its check
%% is found (§8.7).
address_at(MessageDescriptor, Type) ->
    {address, MessageDescriptor, <<"message does not match ", Type/binary>>, hash(Type)}.

%% The hash of the type Type names, written by hand, one for each type a
%% test names, as the emitter makes one for each type (report §8.7).
hash(Type) ->
    <<"the hash of ", Type/binary>>.

%% report §8.4: "there is one for each distinct address that has crossed":
%% an address of a recursive type that crosses alone and inside a value of
%% that type is given to foreign code as one checker, and so is an address
%% of another type that crosses alone and inside a value of a recursive
%% type. Written before its code, and red there: foreign code was given two
%% checkers for each, the checker's key holding the type as it crossed with
%% the recursive types around it
recursive_address_one_check_test() ->
    Self = self(),
    Tree = {mu, 1, {con, <<"Main">>,
                    [{'Leaf', []},
                     {'Node', [{ref, 1}, address_at(int, <<"Int">>)]}]}},
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               Alone = ern_boundary:expose(note_address(), EntryProcess),
               {'Carry', Inside} = ern_boundary:expose(note_message(), {'Carry', EntryProcess}),
               Counter = ern_rt:spawn(fun waiting/0, <<"Main.counter:4">>),
               CounterAlone = ern_boundary:expose(address_at(int, <<"Int">>), Counter),
               {'Node', 'Leaf', CounterInside} = ern_boundary:expose(Tree,
                                                                     {'Node', 'Leaf', Counter}),
               Self ! {exposed, {{Alone, CounterAlone}, {Inside, CounterInside}}}
           end, <<"main">>, ern_helpers:quiet()),
    {Alone, Inside} = ern_waits:wait(exposed),
    ?assertEqual(Alone, Inside).

%% report §8.4: "An address of the program's that foreign code gives back is
%% the program's own at the type it crossed at": an address of a recursive
%% type that crossed alone comes back inside a value of that type as the
%% program's own, and one that crossed inside such a value comes back alone
%% as the program's own. Written before its code, and red there: each came
%% back foreign
recursive_address_given_back_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               First = ern_rt:spawn(fun waiting/0, <<"Main.first:2">>),
               Second = ern_rt:spawn(fun waiting/0, <<"Main.second:3">>),
               Alone = ern_boundary:expose(note_address(), First),
               {'Carry', Inside} = ern_boundary:expose(note_message(), {'Carry', Second}),
               BackInside = ern_boundary:value(note_message(), {'Carry', Alone}, <<"bad return">>),
               BackAlone = ern_boundary:value(note_address(), Inside, <<"bad return">>),
               Self ! {given_back, {First, BackInside, Second, BackAlone}}
           end, <<"main">>, ern_helpers:quiet()),
    {First, BackInside, Second, BackAlone} = ern_waits:wait(given_back),
    ?assertEqual({{'Carry', First}, Second}, {BackInside, BackAlone}).

%% report §8.4: "the program's own at the type it crossed at, and foreign at
%% any other": an address whose type's recursion passes through the type
%% around it, `B(a) = B1(a) | B2(Address(B(a)))` of a module Z inside `T =
%% TB(Z.B(T)) | TN`, comes back inside a value of that type as the
%% program's own, and inside a value of another module's `T`, whose
%% address's type is written the same, as foreign. A regression test of
%% what the report states
recursive_address_through_another_type_test() ->
    Self = self(),
    Around = fun(Namespace) ->
                 {mu, 1, {con, Namespace, [{'TB', [{mu, 2, written_through(Namespace)}]},
                                           {'TN', []}]}}
             end,
    ok = ern_rt:run_main(
           fun() ->
               Target = ern_rt:spawn(fun waiting/0, <<"X.target:2">>),
               {'TB', {'B2', Checker}} = ern_boundary:expose(Around(<<"X">>),
                                                             {'TB', {'B2', Target}}),
               Same = ern_boundary:value(Around(<<"X">>), {'TB', {'B2', Checker}}, <<"bad">>),
               Other = ern_boundary:value(Around(<<"Y">>), {'TB', {'B2', Checker}}, <<"bad">>),
               Self ! {given_back, {Target, Checker, Same, Other}}
           end, <<"main">>, ern_helpers:quiet()),
    {Target, Checker, Same, Other} = ern_waits:wait(given_back),
    ?assertEqual({'TB', {'B2', Target}}, Same),
    ?assertMatch({'TB', {'B2', {foreign, Checker, Target, {ref, 2}, _}}}, Other).

%% `Z.B(T)` as the emitter writes it inside `T` of the module Namespace, its
%% ref to `T` bound by the mu around it, its address's hash that of
%% `Z.B(T)` there.
written_through(Namespace) ->
    {con, <<"Z">>, [{'B1', [{ref, 1}]},
                    {'B2', [{address, {ref, 2}, <<"message does not match Z.B(T)">>,
                             hash(<<"Z.B(", Namespace/binary, ".T)">>)}]}]}.

%% The descriptor of a recursive type as the emitter writes it, `type
%% QMsg = QNote(Int) | Carry(Address(QMsg))` of a module Main, and of an
%% address of it (report §8.4).
note_message() ->
    {mu, 1, {con, <<"Main">>,
             [{'QNote', [int]},
              {'Carry', [address_at({ref, 1}, <<"QMsg">>)]}]}}.

note_address() ->
    address_at(note_message(), <<"QMsg">>).

%% report §6.5, §7.4: a fault in the function is the target's, which faults
%% at the `receive` that reaches it, and the process that sent the message
%% goes on
adapted_fault_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Zero = zero(),
               Victim = ern_rt:spawn(fun waiting/0, <<"Main.main:3">>),
               ern_rt:monitor(Victim, fun(Down) -> {down, Down} end),
               ern_rt:send(ern_rt:adapted(Victim, fun(_) -> 1 div Zero end), 1),
               receive {down, Down} -> Self ! {d, Down} end,
               Self ! {sender, alive}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"division by zero">>}, <<"Main.main:3">>},
                 ern_waits:wait(d)),
    ?assertEqual(alive, ern_waits:wait(sender)).

%% report §6.5, §8.4, §6.9: a fault in an adapted address's function takes
%% the message's place in the target's mailbox, and a restarting target
%% faults at the `receive` that reaches it, is reported restarted with the
%% cause, and its new
%% run takes the next message; the sender goes on. A regression test,
%% written after the fix: the fault killed the target by an exit signal,
%% which the restart never saw, so the target ended without a restart and
%% the next message was lost. The sender waits for what the worker took
%% before it ends the program, since the program's end would kill the
%% worker with the message still in its mailbox
adapted_fault_restarts_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Sender = ern_rt:self(),
               Run = fun() ->
                         ern_rt:send(Sender, run),
                         receive
                             {'$ern_fault', Fault} -> erlang:throw(Fault);
                             {took, Taken} -> ern_rt:send(Sender, {took, Taken})
                         end
                     end,
               Worker = ern_rt:spawn(ern_rt:restarting({'RestartLimit', 1, 60000}, Run),
                                     <<"Main.worker:2">>),
               Adapted = ern_rt:adapted(Worker, fun(N) -> {took, 10 div N} end),
               receive run -> ok end,
               ern_rt:send(Adapted, zero()),
               %% the new run has begun, its mailbox emptied of the old
               receive run -> ok end,
               ern_rt:send(Adapted, 5),
               receive {took, Taken} -> Self ! {took, Taken} end,
               Self ! {sender, alive}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertMatch({'FaultReport', _, <<"Main.worker:2">>, <<"division by zero">>, true, _, _,
                  'None', 'None', _},
                 ern_waits:wait(reported)),
    ?assertEqual(2, ern_waits:wait(took)),
    ?assertEqual(alive, ern_waits:wait(sender)).

%% report §6.5, §8.7, Appendix E.21: the process a node keeps for an
%% adapted address it made and a peer that sends to it, started as the
%% gateway's worker for the peer starts it (ern_peer:frame/2), the test
%% standing in for the worker: it applies each message handed to it in the
%% order handed, telling the worker after each, and ends when the worker
%% tells it to and not before; a fault in the function is the target's, as
%% on one node; the process is the runtime's, which Process.live does not
%% list and whose status is None, and ends with the program where the
%% function never finishes; and none starts where no run is in progress.
%% A regression test, written after the code; the worker's count
%% is src/nodes/test/ern_gateway_tests.erl's, and the frame's way through the
%% gateway test/ern_nodes_tests.erl's
adapted_from_peer_test() ->
    Self = self(),
    Watcher = spawn(fun() ->
                        {Watched, From} = receive {watch, Pid, Asker} -> {Pid, Asker} end,
                        MonitorRef = erlang:monitor(process, Watched),
                        From ! watching,
                        receive
                            {'DOWN', MonitorRef, process, _, ExitReason} ->
                                Self ! {endless_end, ExitReason}
                        end
                    end),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Zero = zero(),
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Victim = ern_rt:spawn(fun waiting/0, <<"Main.main:3">>),
               ern_rt:monitor(Victim, fun(Down) -> {down, Down} end),
               Faulting = ern_rt:kept(ern_rt:adapted(Victim, fun(_) -> 1 div Zero end)),
               Faulting ! {apply, 1},
               receive {down, Down} -> Self ! {d, Down} end,
               receive {applied, Faulting} -> ok end,
               Ordered = ern_rt:kept(ern_rt:adapted(EntryProcess, fun(N) -> {got, N} end)),
               MonitorRef = erlang:monitor(process, Ordered),
               [Ordered ! {apply, N} || N <- [1, 2, 3]],
               Applied = [receive {applied, Pid} -> Pid end || _ <- [1, 2, 3]],
               Got = [receive {got, N} -> N end || _ <- [1, 2, 3]],
               Alive = erlang:is_process_alive(Ordered),
               Ordered ! stop,
               Ended = receive {'DOWN', MonitorRef, process, _, ExitReason} -> ExitReason end,
               Self ! {ordered, {Ordered, Applied, Got, Alive, Ended}},
               Endless = fun(_) ->
                             EntryProcess ! {endless, erlang:self()},
                             receive never -> ok end
                         end,
               Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, Endless)),
               Kept ! {apply, 1},
               Kept = receive {endless, Pid} -> Pid end,
               Watcher ! {watch, Kept, EntryProcess},
               receive watching -> ok end,
               ern_rt:untimed(),
               Self ! {listed, {lists:member(Faulting, ern_rt:processes()),
                                lists:member(Kept, ern_rt:processes()), ern_rt:status(Kept)}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({'Down', _, {'Fault', <<"division by zero">>}, <<"Main.main:3">>},
                 ern_waits:wait(d)),
    ?assertMatch({Ordered, [Ordered, Ordered, Ordered], [1, 2, 3], true, normal},
                 ern_waits:wait(ordered)),
    ?assertEqual({false, false, 'None'}, ern_waits:wait(listed)),
    ?assertEqual(killed, ern_waits:wait(endless_end)),
    ?assertEqual(none, ern_rt:kept(ern_rt:adapted(Self, fun(N) -> N end))).

%% report §6.5, §6.9, §8.6, §8.7, Appendix E.15: the runtime's own
%% processes, a monitor's wrap's delivery, an alarm's delivery and the
%% process kept for an adapted address, each killed while its function
%% runs, as foreign code may kill it, end nothing else: the run goes on,
%% the reaper and the clock alive, a later Down and a later alarm
%% delivered; and a delivery killed so is no source any more, so that the
%% deadlock the entry process then makes is found. A regression
%% test, written after the code: each was linked to the reaper or the
%% clock, which did not trap exits, so the kill ended it and left every
%% later spawn, or every later alarm, waiting for ever
own_processes_killed_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    Clock = ern_rt:system_process(clock),
                    Endless = fun(_) ->
                                  EntryProcess ! {endless, erlang:self()},
                                  receive never -> ok end
                              end,
                    %% the waits count as timed, so that they are no deadlock
                    ern_rt:timed(),
                    _ = ern_rt:spawn_monitored(fun() -> ok end, Endless, <<"Main.main:2">>),
                    killed(endless()),
                    alarm(Clock, 0, ern_rt:adapted(EntryProcess, Endless)),
                    killed(endless()),
                    Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, Endless)),
                    Kept ! {apply, 1},
                    killed(endless()),
                    Reaper = ern_rt:launch_reaper(),
                    _ = ern_rt:spawn_monitored(fun() -> ok end, fun(Down) -> {later, Down} end,
                                               <<"Main.main:9">>),
                    Later = receive {later, Down} -> Down end,
                    alarm(Clock, 0, ern_rt:adapted(EntryProcess, fun(_) -> rang end)),
                    receive rang -> ok end,
                    Self ! {killed, {[erlang:is_process_alive(Pid) || Pid <- [Reaper, Clock]],
                                     Later}},
                    ern_rt:untimed(),
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({[true, true], {'Down', _, 'Returned', <<"Main.main:9">>}},
                 ern_waits:wait(killed)),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome).

%% report §6.5, §6.9, §8.6, §8.7, Appendix E.15: the runtime's own processes
%% whose functions still run as the program ends, a monitor's wrap's
%% delivery, an alarm's delivery and a process kept for an adapted address,
%% end with it, a delivery by the runtime's kill (killed/2). A regression
%% test, written after the code, which holds them to their end now that the
%% reaper and the clock that hold them trap their exits
own_processes_end_with_the_program_test() ->
    Self = self(),
    Watcher = spawn(fun() -> watching(Self) end),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Endless = fun(_) ->
                             EntryProcess ! {endless, erlang:self()},
                             receive never -> ok end
                         end,
               ern_rt:timed(),
               _ = ern_rt:spawn_monitored(fun() -> ok end, Endless, <<"Main.main:2">>),
               Wrapping = endless(),
               alarm(ern_rt:system_process(clock), 0, ern_rt:adapted(EntryProcess, Endless)),
               Ringing = endless(),
               Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, Endless)),
               Kept ! {apply, 1},
               Kept = endless(),
               Watcher ! {watch, [Wrapping, Ringing, Kept], EntryProcess},
               receive watching -> ok end,
               ern_rt:untimed()
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{ern, killed}, {ern, killed}, killed], ern_waits:wait(ended)).

%% report §6.5, Appendix E.21, E.23: a subscription to faults and one to
%% the program's end that a process kept for an adapted address holds end
%% with it, its fault courier with them, as a process's end with it. The
%% subscriber named here is the kept process itself, as `self()` in its
%% function is where the address's target is on another node
%% (ern_rt:acting_for/1). Written before the code, on which it failed by
%% its time limit: both rows stood once the kept process had ended
kept_subscriptions_end_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Subscribing = fun(N) ->
                                 Kept = erlang:self(),
                                 'Unit' = ern_rt:faults(ern_rt:adapted(Kept, fun(R) -> R end)),
                                 'Unit' = ern_rt:termination(Kept),
                                 {got, N}
                             end,
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, Subscribing)),
               Kept ! {apply, 1},
               receive {applied, Kept} -> ok end,
               [{_, _, Courier}] = ets:lookup(ern_faults, Kept),
               Held = ets:member(ern_terminating, Kept),
               Kept ! stop,
               ok = ern_waits:until(ern_rt:launch_reaper(),
                                    fun() ->
                                        not ets:member(ern_faults, Kept)
                                            andalso not ets:member(ern_terminating, Kept)
                                    end),
               Self ! {ended, {Held, erlang:is_process_alive(Courier)}},
               ern_rt:untimed()
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({true, false}, ern_waits:wait(ended)).

%% The process an endless function runs in, once it runs.
endless() ->
    receive {endless, Pid} -> Pid end.

%% Pid killed, and waited for.
killed(Pid) ->
    MonitorRef = erlang:monitor(process, Pid),
    exit(Pid, kill),
    receive {'DOWN', MonitorRef, process, Pid, _} -> ok end.

%% The processes a run names, watched from outside it, how each ended told
%% to Tester once all have.
watching(Tester) ->
    receive
        {watch, Pids, From} ->
            MonitorRefs = [erlang:monitor(process, Pid) || Pid <- Pids],
            From ! watching,
            Tester ! {ended, [receive {'DOWN', MonitorRef, process, _, ExitReason} -> ExitReason end
                              || MonitorRef <- MonitorRefs]}
    end.

%% report §6.9: a delivery to a process that has ended ends with it: a
%% monitor's wrap that never finishes, for a process that ends while it
%% runs, is ended as the process ends, and a delivery in flight to a
%% process that lives runs on, the runtime's kill ending it (killed/2). A
%% regression test, written after the code: the delivery ran until its
%% function returned, for ever here, though no one could receive what it
%% delivered
deliveries_end_with_their_recipient_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Spinning = fun(_) -> EntryProcess ! {endless, erlang:self()}, spin() end,
               ern_rt:timed(),
               Recipient = ern_rt:spawn(fun() ->
                                            _ = ern_rt:spawn_monitored(fun() -> ok end, Spinning,
                                                                       <<"Main.main:4">>),
                                            receive stop -> ok end
                                        end, <<"Main.main:3">>),
               Ending = endless(),
               _ = ern_rt:spawn_monitored(fun() -> ok end, Spinning, <<"Main.main:7">>),
               Living = endless(),
               MonitorRef = erlang:monitor(process, Ending),
               Recipient ! stop,
               Ended = receive {'DOWN', MonitorRef, process, Ending, ExitReason} -> ExitReason end,
               Self ! {ended, {Ended, erlang:is_process_alive(Living)}},
               ern_rt:untimed()
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{ern, killed}, true}, ern_waits:wait(ended)).

%% report §6.9: a delivery to a process that has ended ends with it, and so
%% does every other delivery to that process, where the process had ended
%% before the delivery started: here a caller the runtime did not start,
%% whose end the reaper is not told of, so that the Down of the process it
%% monitored finds it ended. That Down is not delivered, the wrap that
%% spins for an earlier Down to it ends too, no row of the deliveries
%% stays, and nothing can deliver, so the entry process's wait is a
%% deadlock. A regression test, written after the code (the log's *The
%% Rows That Grew*, a delivery to an ended recipient ending every delivery
%% to it): the wrap that spun was ended by nothing; it does not cover a
%% delivery the clock or a teller starts to a process that has ended
deliveries_to_an_ended_caller_test_() ->
    {timeout, 30, fun deliveries_to_an_ended_caller/0}.

deliveries_to_an_ended_caller() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    Spinning = fun(_) -> EntryProcess ! {endless, erlang:self()}, spin() end,
                    Watched = ern_rt:spawn(fun() -> receive stop -> ok end end,
                                           <<"Main.main:4">>),
                    Caller = spawn(fun() ->
                                       _ = ern_rt:spawn_monitored(fun() -> ok end, Spinning,
                                                                  <<"Main.main:6">>),
                                       ern_rt:monitor(Watched, fun(_) -> Self ! delivered end),
                                       EntryProcess ! monitoring,
                                       receive never -> ok end
                                   end),
                    ern_rt:timed(),
                    Spinner = endless(),
                    receive monitoring -> ok end,
                    killed(Caller),
                    SpinnerRef = erlang:monitor(process, Spinner),
                    Watched ! stop,
                    receive {'DOWN', SpinnerRef, process, Spinner, _} -> ok end,
                    %% the reaper answers a spawn once it has handled the
                    %% end that came before it
                    _ = ern_rt:spawn(fun() -> ok end, <<"Main.main:16">>),
                    Self ! {rows, ets:tab2list(ern_deliveries)},
                    ern_rt:untimed(),
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome),
    ?assertEqual([], ern_waits:wait(rows)),
    ?assertEqual(none, receive delivered -> delivered after 0 -> none end).

%% report §6.9, §6.6: a delivery ended with its recipient while its wrap
%% waits in a call ends the call with it: the callee's row goes, as a
%% killed process's goes (ern_rt:killed/2). A regression test, written
%% after the code, found by a read-back: a delivery has no row, so its end
%% left the call's rows for as long as the callee lived
delivery_ends_its_call_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               ern_rt:timed(),
               Callee = ern_rt:spawn(fun waiting/0, <<"Main.main:3">>),
               Calling = fun(_) ->
                             EntryProcess ! {calling, erlang:self()},
                             ern_rt:call_forever(Callee, fun(Reply) -> {never, Reply} end)
                         end,
               Recipient = ern_rt:spawn(fun() ->
                                            _ = ern_rt:spawn_monitored(fun() -> ok end, Calling,
                                                                       <<"Main.main:6">>),
                                            receive stop -> ok end
                                        end, <<"Main.main:5">>),
               Delivery = receive {calling, Pid} -> Pid end,
               ok = ern_waits:calling(Delivery),
               MonitorRef = erlang:monitor(process, Delivery),
               Recipient ! stop,
               receive {'DOWN', MonitorRef, process, Delivery, _} -> ok end,
               %% the reaper ends the call after the delivery, before it
               %% answers a later spawn
               _ = ern_rt:spawn(fun() -> ok end, <<"Main.main:12">>),
               ern_rt:untimed(),
               Self ! {calls, ets:match_object(ern_callees, {{'_', Delivery}, '_'})}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([], ern_waits:wait(calls)).

%% report §6.6, §6.9, §12.6: a caller killed while it waits in a call
%% leaves no record of the call: the callee's row goes before the caller's
%% Down is told, whether the prelude's kill ends it or a peer's frame does,
%% which this node carries out as its own kill (ern_peer:frame/2), and the
%% callee lives on, and so does a third caller's call on it, whose row
%% stays. A regression test, written after the code; the second note a
%% kill sends for a callee of another node is compute_caller_test's and
%% kill_frame_test's (ern_peer_tests), with a gateway of this host's
%% standing in for the peer's
killed_caller_leaves_no_call_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% the waits below count as timed, so that they are no
               %% deadlock (§8.6)
               ern_rt:timed(),
               Callee = ern_rt:spawn(fun ern_waits:forever/0, <<"Main.main:2">>),
               Calling = fun() -> ern_rt:call_forever(Callee, fun(Reply) -> {never, Reply} end) end,
               [Killed, Framed, Kept] = Callers = [ern_rt:spawn(Calling, <<"Main.main:3">>)
                                                   || _ <- [1, 2, 3]],
               lists:foreach(fun(Caller) -> ok = ern_waits:calling(Caller) end, Callers),
               Listed = fun() ->
                            Rows = ets:tab2list(ern_callees),
                            lists:sort([Caller || {{Called, Caller}, _} <- Rows,
                                                  Called =:= ern_rt:process_of(Callee)])
                        end,
               Before = Listed(),
               MonitorRefs = [erlang:monitor(process, Caller) || Caller <- [Killed, Framed]],
               'Unit' = ern_rt:kill(Killed),
               ok = ern_peer:frame(self(), {kill, Framed}),
               ExitReasons = [receive {'DOWN', MonitorRef, process, _, ExitReason} -> ExitReason end
                              || MonitorRef <- MonitorRefs],
               Self ! {left, {Before =:= lists:sort(Callers), ExitReasons,
                              [Called || {{Called, _}, _} <- ets:tab2list(ern_callees),
                                         Called =/= ern_rt:process_of(Callee),
                                         Called =/= erlang:self()],
                              Listed() =:= [Kept]}},
               ern_rt:untimed(),
               lists:foreach(fun ern_rt:kill/1, [Kept, Callee])
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({true, [{ern, killed}, {ern, killed}], [], true}, ern_waits:wait(left)).

%% report §8.6, §6.6, §11.2: a deadlock's fault, which the runtime gives
%% the process that runs from outside it, as `ern test` gives a test's,
%% ends the call that process waits in: the callee's row is gone when its
%% Down is told, so that the launch goes on with no row of it. Here the
%% program's other processes wait on as Ernest waits, with nothing in
%% flight, so the next look faults the entry process. A regression test,
%% written after the code
deadlock_fault_ends_its_call_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    Callee = ern_rt:spawn(fun ern_waits:forever/0, <<"Main.main:2">>),
                    Calling = fun() ->
                                  ern_rt:call_forever(Callee, fun(Reply) -> {never, Reply} end)
                              end,
                    Caller = ern_rt:spawn(Calling, <<"Main.main:3">>),
                    ok = ern_rt:deadlock_victim(ern_rt:process_of(Caller)),
                    Told = fun(Down) ->
                               Rows = [Row || {{_, Listed}, _} = Row <- ets:tab2list(ern_callees),
                                              Listed =:= Caller],
                               Self ! {down, {Down, Rows}},
                               Down
                           end,
                    'Unit' = ern_rt:monitor(Caller, Told),
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome),
    ?assertMatch({{'Down', _, {'Fault', <<"deadlock">>}, <<"Main.main:3">>}, []},
                 ern_waits:wait(down)).

%% report §6.6, §6.5, §6.9: an adapted address's function that the process
%% kept for the address applies on arrival acts for the address's target,
%% so a call there to `self()` names the target, the process
%% `Process.current()` answers, and faults with `callee is the caller`
%% before its request is made: the fault is the target's, as a fault in the
%% function is, and the request's function never runs. The kept process is
%% the host's own there, which a comparison with the host's self would
%% take for another. Written with the rule
adapted_call_to_its_target_faults_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Ask = fun(Reply) -> Self ! applied, {ask, Reply} end,
               Calling = fun(Message) -> _ = ern_rt:call_forever(ern_rt:self(), Ask), Message end,
               Kept = ern_rt:kept(ern_rt:adapted(erlang:self(), Calling)),
               Kept ! {apply, arrived},
               Self ! {met, receive {'$ern_fault', Thrown} -> Thrown end}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({ern, #fault{cause = <<"callee is the caller">>, callee = none}},
                 ern_waits:wait(met)),
    ?assertEqual(none, receive applied -> applied after 0 -> none end).

%% report §6.6, §6.9, Appendix E.22, §11.2: a child of a supervisor's group
%% that calls its own address faults with `callee is the caller`, before
%% its request is made, and its group restarts it and, under `OneForAll`,
%% its sibling, which waits as Ernest waits (ern_waits:forever/0); the
%% fault's report names its cause and no callee's site. A regression test:
%% the call waited for ever on the child's own mailbox, and a restart its
%% group asked for at a sibling's fault never reached it, the host making
%% no monitor of a process by itself, and so no alias for the ask
supervised_call_to_itself_restarts_test_() ->
    {timeout, 30, fun supervised_call_to_itself_restarts/0}.

supervised_call_to_itself_restarts() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Told = fun(Tag, Then) -> fun() -> EntryProcess ! {Tag, erlang:self()}, Then() end
                      end,
               Group = (ern_named:function('ern@supervisor', group))('OneForAll', 'Unlimited'),
               Supervisor = ern_rt:spawn(Group, <<"supervisor">>),
               Joined = ern_named:function('ern@supervisor', child),
               _ = ern_rt:spawn(Joined(Supervisor, Told(sibling, fun ern_waits:forever/0)),
                                <<"sibling">>),
               _ = ern_rt:spawn(Joined(Supervisor,
                                       Told(child, fun() -> receive {go, Go} -> Go() end end)),
                                <<"child">>),
               Runs = fun() -> {receive {child, C} -> C end, receive {sibling, S} -> S end} end,
               {Pid, _} = First = Runs(),
               Ask = fun(Reply) -> Self ! applied, {ask, Reply} end,
               Pid ! {go, fun() -> ern_rt:call_forever(ern_rt:self(), Ask) end},
               Self ! {restarted, Runs() =:= First}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assert(ern_waits:wait(restarted)),
    ?assertMatch([{'FaultReport', _, <<"child">>, <<"callee is the caller">>, true, _, _, 'None',
                   'None', _}], ern_helpers:reported()),
    ?assertEqual(none, receive applied -> applied after 0 -> none end).

%% report §6.9, §8.6: two processes that kill each other at once both end,
%% killed or returned, and so does each kill of one that has ended, or that
%% another kill ends first, two thousand pairs over, each process killing
%% the other twice; the kills hold no source once they are done, so that the program,
%% its entry process then waiting as Ernest waits, ends in a deadlock. A
%% regression test, written after the code: a kill that suspended its
%% victim from the killing process itself hung about one pair in two
%% thousand, each process suspended by the other for ever; a hang rarer
%% than that it may not show
kills_of_each_other_end_test() ->
    Quiet = ern_helpers:quiet(),
    Outcome = ern_rt:run_main(
                fun() ->
                    ern_rt:timed(),
                    Killing = fun() ->
                                  receive {kill, Other} -> ok end,
                                  ern_rt:kill(Other),
                                  ern_rt:kill(Other)
                              end,
                    lists:foreach(fun(_) ->
                                      [First, Second] = Pair = [ern_rt:spawn(Killing, <<"M.k:1">>)
                                                                || _ <- [1, 2]],
                                      MonitorRefs = [erlang:monitor(process, Pid) || Pid <- Pair],
                                      First ! {kill, Second},
                                      Second ! {kill, First},
                                      [receive {'DOWN', MonitorRef, process, _, _} -> ok end
                                       || MonitorRef <- MonitorRefs]
                                  end, lists:seq(1, 2000)),
                    ern_rt:untimed(),
                    ern_waits:forever()
                end, <<"main">>, Quiet),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome).

%% report §8.6, §6.6, §8.2: a call waiting on a system process is a
%% pending I/O, which the look reads from the caller's CALL key: here
%% standard output's process holds a write without answering, waiting in
%% the run's own function with nothing in its mailbox, and the program, its
%% one process waiting for the answer, is no deadlock while the reaper
%% looks twice; then the write is let go and the program ends. A
%% regression test, written after the code: it does not show a request in
%% transit, which no test can hold there
system_call_is_no_deadlock_test() ->
    Holder = spawn(fun() ->
                       receive {writing, Stdout} -> ok end,
                       ern_waits:looked(2),
                       Stdout ! written
                   end),
    Write = fun(_) ->
                Holder ! {writing, self()},
                receive written -> ok end
            end,
    ?assertEqual(ok, ern_rt:run_main(
                       fun() ->
                           ern_rt:call_forever(ern_rt:system_process(stdout),
                                               fun(Reply) -> {'Write', <<"x">>, Reply} end)
                       end, <<"main">>, #{stdout => Write})).

%% report §8.7, §12.6, §6.9: a kill of a process of another node is a frame to
%% that node's gateway, which vanishes as a send does where the node cannot be
%% reached: here a node no connection names, from a program started without
%% `--config-dir`. A regression test, written after the code
kill_out_of_reach_vanishes_test() ->
    Far = ern_helpers:far_process(),
    ?assertEqual(ok, ern_rt:run_main(fun() -> 'Unit' = ern_rt:kill(Far) end, <<"main">>,
                                     ern_helpers:quiet())).

%% report §6.9, §6.5, Appendix E.18, E.21: a monitor's wrap acts for the
%% process it delivers to, report §12.9: the process of its delivery,
%% another, applies it; Process.current there is that process; a socket
%% the wrap opens with the library's Tcp.connect is that process's, which
%% it monitors, and lives on once the wrap has returned and its delivery
%% has ended, and ends with that process; and a process the wrap spawns,
%% and the socket, are started by that process's root. A regression test,
%% written after the code: the socket was the delivery's and ended with
%% it, the process headed a chain of its own, and Process.current answered
%% the delivery. Os.start, which takes its owner as Tcp.connect does, is
%% not run here
wrap_acts_for_its_recipient_test() ->
    Self = self(),
    Tcp = ern_named:functions('ern@tcp'),
    Process = ern_named:functions('ern@process'),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Wrap = fun(_Down) ->
                          {'Right', Socket} = Tcp(connect)(<<"127.0.0.1">>, Port, 5000),
                          Spawned = ern_rt:spawn(fun waiting/0, <<"M.spawned:4">>),
                          EntryProcess ! {wrapped, {erlang:self(), Process(current)(), Socket,
                                                    Spawned}},
                          wrapped
                      end,
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Recipient = ern_rt:spawn_root(fun() ->
                                                 _ = ern_rt:spawn_monitored(fun() -> ok end, Wrap,
                                                                            <<"M.recipient:2">>),
                                                 receive wrapped -> ok end,
                                                 receive stop -> ok end
                                             end, <<"M.main:9">>),
               {Delivery, Current, Wrapped, Spawned} = ern_waits:wait(wrapped),
               Socket = ern_rt:process_of(Wrapped),
               DeliveryRef = erlang:monitor(process, Delivery),
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               {monitors, Monitored} = erlang:process_info(Socket, monitors),
               Started = [Pid || {Pid, _} <- ern_rt:started_by(Recipient)],
               SocketRef = erlang:monitor(process, Socket),
               Recipient ! stop,
               Ended = receive {'DOWN', SocketRef, process, Socket, ExitReason} -> ExitReason end,
               ern_rt:untimed(),
               Self ! {acted, {Delivery =/= Recipient, Current =:= Recipient,
                               lists:member({process, Recipient}, Monitored),
                               lists:sort(Started) =:= lists:sort([Socket, Spawned]), Ended}}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    ?assertEqual({true, true, true, true, {ern, killed}}, ern_waits:wait(acted)).

%% report §6.5, Appendix E.21, §12.9: an adapted function applied on
%% arrival, in the process the node keeps for its address and a peer, which
%% answers each message it applied, acts for the address's target where the
%% target is on this node, as a wrap acts for its recipient:
%% Process.current there is the target. The gateway's
%% worker is stood in for, as adapted_from_peer_test stands in for it. A
%% regression test, written after the code: it answered the kept process;
%% a target on another node, for which the process acts for none, is
%% test/ern_nodes_tests.erl's to reach and is not covered
kept_acts_for_its_target_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               ern_rt:timed(),
               Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, fun(_) ->
                                                           {current, Process(current)()}
                                                       end)),
               Kept ! {apply, 1},
               receive {applied, Kept} -> ok end,
               Current = receive {current, Pid} -> Pid end,
               Kept ! stop,
               ern_rt:untimed(),
               Self ! {current, {Current =:= EntryProcess, Current =/= Kept}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({true, true}, ern_waits:wait(current)).

%% report §6.9, §6.5: in a monitor's wrap, self() is the address of the
%% process it delivers to, and what the wrap asks of the runtime through
%% it is that process's: a monitor the wrap makes delivers to that process
%% once the wrap's delivery has ended, and a kill of self() kills that
%% process, whose own monitor sees Killed, and the wrap goes no further,
%% as the process would not. A regression test, written after the code:
%% self() answered the delivery, so the kill ended the delivery and its
%% Down vanished, and the monitor was the delivery's, canceled as the
%% delivery ended. That the wrap goes no further is read once the Down is
%% here, which a wrap that went on would most likely have preceded, and
%% no test can order
wrap_self_is_its_recipient_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               ern_rt:timed(),
               Watched = ern_rt:spawn(gated(fun() -> ok end), <<"M.watched:2">>),
               Watching = fun() ->
                              Wrap = fun(_Down) ->
                                         ern_rt:monitor(Watched, fun(Down) -> {seen, Down} end),
                                         {wrapped, ern_rt:self(), erlang:self()}
                                     end,
                              _ = ern_rt:spawn_monitored(fun() -> ok end, Wrap, <<"M.r:3">>),
                              Delivery = receive
                                             {wrapped, Address, Delivered} ->
                                                 EntryProcess ! {address, Address},
                                                 Delivered
                                         end,
                              DeliveryRef = erlang:monitor(process, Delivery),
                              receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
                              EntryProcess ! delivered,
                              receive {seen, Down} -> EntryProcess ! {seen, Down} end
                          end,
               Recipient = ern_rt:spawn(Watching, <<"M.main:5">>),
               Address = ern_waits:wait(address),
               receive delivered -> ok end,
               Watched ! go,
               Seen = ern_waits:wait(seen),
               Killing = fun() ->
                             Stop = fun(_Down) ->
                                        ern_rt:kill(ern_rt:self()),
                                        EntryProcess ! went_on,
                                        stopped
                                    end,
                             _ = ern_rt:spawn_monitored(fun() -> ok end, Stop, <<"M.k:7">>),
                             waiting()
                         end,
               _ = ern_rt:spawn_monitored(Killing, fun(Down) -> {killed, Down} end,
                                          <<"M.main:8">>),
               Killed = ern_waits:wait(killed),
               WentOn = receive went_on -> true after 0 -> false end,
               ern_rt:untimed(),
               Self ! {asked, {Address =:= Recipient, Seen, Killed, WentOn}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({true, {'Down', _, 'Returned', <<"M.watched:2">>},
                  {'Down', _, 'Killed', <<"M.main:8">>}, false}, ern_waits:wait(asked)).

%% report §6.9, §8.6: a monitor that a process of the runtime's own asks
%% for the process it acts for is that process's: it stands, counted as a
%% source while it watches a process the runtime did not start, until that
%% process restarts or ends, which cancel it as they cancel its own; and
%% one asked for a process that has ended stands for none. A process
%% stands in for the runtime's own, acting as a delivery does. A regression
%% test, written after the code: the monitor was the asking process's, and
%% stood past the restart; an ask that comes after an end the reaper has
%% already learned of, which no test can order, is reached only as an ask
%% for a process ended before it
monitor_for_a_recipient_ends_with_it_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               ern_rt:timed(),
               Reaper = ern_rt:launch_reaper(),
               Host = erlang:spawn(fun() -> receive stop -> ok end end),
               Sources = fun() -> ets:lookup(ern_held, {source, Reaper}) end,
               Ask = fun(Recipient) ->
                         _ = erlang:spawn(fun() ->
                                              ern_rt:acting_for(Recipient),
                                              ern_rt:monitor(Host, fun(_) -> seen end),
                                              EntryProcess ! asked
                                          end),
                         receive asked -> ok end
                     end,
               %% a spawn, which the reaper answers after what it was told before
               Settled = fun() -> _ = ern_rt:spawn(fun() -> ok end, <<"M.settled:9">>), ok end,
               Run = fun() ->
                         EntryProcess ! run,
                         receive
                             restart -> erlang:throw({ern, fault, <<"again">>});
                             stop -> ok
                         end
                     end,
               Recipient = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.main:12">>),
               receive run -> ok end,
               Ask(Recipient),
               Standing = Sources(),
               Recipient ! restart,
               receive run -> ok end,
               Restarted = Sources(),
               Ask(Recipient),
               ern_rt:monitor(Recipient, fun(Down) -> {ended, Down} end),
               Recipient ! stop,
               receive {ended, _} -> ok end,
               Settled(),
               Ended = Sources(),
               Ask(Recipient),
               After = Sources(),
               Host ! stop,
               ern_rt:untimed(),
               Self ! {sources, [Standing, Restarted, Ended, After]}
           end, <<"main">>, ern_helpers:quiet(#{faults => fun(_, _) -> ok end})),
    ?assertMatch([[{_, 1}], [], [], []], ern_waits:wait(sources)).

%% report §6.5, §6.9, §12.9: in the process kept for an adapted address
%% whose target is on this node, self() in the function is the target's
%% address, and a monitor the function makes is the target's, delivered to
%% it after the kept process has ended; where a send applies the function,
%% in the sender, self() is the sender's. The gateway's worker is stood in for, as
%% kept_acts_for_its_target_test stands in for it. A regression test,
%% written after the code: self() answered the kept process, and the
%% monitor ended with it; a target on another node, where the kept process
%% acts for none and is itself the owner, needs two nodes and is not
%% covered
kept_self_is_its_target_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               ern_rt:timed(),
               Watched = ern_rt:spawn(gated(fun() -> ok end), <<"M.watched:2">>),
               Function = fun(_) ->
                              ern_rt:monitor(Watched, fun(Down) -> {seen, Down} end),
                              {self, ern_rt:self()}
                          end,
               Kept = ern_rt:kept(ern_rt:adapted(EntryProcess, Function)),
               KeptRef = erlang:monitor(process, Kept),
               Kept ! {apply, 1},
               receive {applied, Kept} -> ok end,
               Applied = ern_waits:wait(self),
               Kept ! stop,
               receive {'DOWN', KeptRef, process, Kept, _} -> ok end,
               Watched ! go,
               Seen = ern_waits:wait(seen),
               Sending = fun() ->
                             Sender = erlang:self(),
                             Adapted = ern_rt:adapted(EntryProcess,
                                                      fun(_) -> {sent, ern_rt:self()} end),
                             ern_rt:send(Adapted, 1),
                             EntryProcess ! {sender, Sender}
                         end,
               _ = ern_rt:spawn(Sending, <<"M.main:9">>),
               Sent = ern_waits:wait(sent),
               Sender = ern_waits:wait(sender),
               ern_rt:untimed(),
               Self ! {kept, {Applied =:= EntryProcess, Seen, Sent =:= Sender}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({true, {'Down', _, 'Returned', <<"M.watched:2">>}, true}, ern_waits:wait(kept)).

%% report §11.2, §8.7: two runs in one host, as `ern test` runs a
%% directory's modules in one node: an adapted address the first run made
%% is dead in the second wherever its function would be applied, so that a
%% local process that holds it, as a peer may hand it back inside a
%% message, sends to it and nothing is applied, and a peer's message to it
%% arrives to no process kept for it; while one a live maker of the second
%% run makes is applied, sent here and kept for alike. The gateway's worker
%% is stood in for, as adapted_from_peer_test stands in for it, and the
%% whole frame's way is src/nodes/test/ern_gateway_tests.erl's
%% adapted_forgotten_test. A regression test, written after the code: the
%% address's maker was of the node's start, and its function was applied
earlier_run_address_test() ->
    Self = self(),
    Applying = fun(N) -> {applied, N} end,
    ok = ern_rt:run_main(fun() -> Self ! {made, ern_rt:adapted(Self, Applying)} end,
                         <<"main">>, ern_helpers:quiet()),
    Earlier = ern_waits:wait(made),
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:timed(),
               ern_rt:send(Earlier, 1),
               None = ern_rt:kept(Earlier),
               Address = ern_rt:adapted(Self, Applying),
               ern_rt:send(Address, 2),
               Kept = ern_rt:kept(Address),
               Kept ! {apply, 3},
               receive {applied, Kept} -> ok end,
               Kept ! stop,
               ern_rt:untimed(),
               Self ! {earlier, None}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(none, ern_waits:wait(earlier)),
    ?assertEqual([2, 3], ern_helpers:taken(applied)).

%% report §8.6, Appendix E.15: an alarm whose process has ended delivers
%% nothing and is no source: the clock forgets it at the process's end, its
%% function, which would never finish, does not run, and the deadlock the
%% entry process then makes is found at once, the alarm an hour ahead and
%% no clock moved. A regression test, written after the code: the alarm
%% held the deadlock off until it fired, and the test moved the clock past
%% it to see the deadlock at all; an alarm that fires as its process ends,
%% which counted_link/2 still ends before it starts, is not covered, since
%% nothing here orders the two
alarm_after_its_process_ended_test_() ->
    {timeout, 30, fun alarm_after_its_process_ended/0}.

alarm_after_its_process_ended() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    Clock = ern_rt:system_process(clock),
                    Spinning = fun(_) -> Self ! ran, spin() end,
                    At = erlang:system_time(millisecond) + 3600000,
                    Setter = ern_rt:spawn(
                               fun() ->
                                   Address = ern_rt:adapted(ern_rt:self(), Spinning),
                                   Alarm = ern_rt:call_forever(
                                             Clock, fun(Reply) -> {'AlarmAt', At, Address, Reply}
                                                    end),
                                   true = is_reference(Alarm)
                               end, <<"Main.main:4">>),
                    MonitorRef = erlang:monitor(process, Setter),
                    receive {'DOWN', MonitorRef, process, Setter, _} -> ok end,
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome),
    ?assertEqual(none, receive ran -> ran after 0 -> none end).

%% report §8.6, §11.2: a subscriber's delivery of the end's word killed
%% from foreign code while it applies the subscriber's wrap, before the
%% word arrives, ends nothing else: the end goes on, the other subscriber
%% is told and answers, and the runtime says that the end no longer waits
%% for the first, whose answer could reach no one. A regression test,
%% written after the code: the teller, which applied the wrap until the
%% wrap had a delivery of its own, was linked to the runner, which traps
%% no exit, so the kill ended the runner, the caller of run_main
killed_teller_test() ->
    Self = self(),
    Killer = spawn(fun() -> receive {teller, Teller} -> exit(Teller, kill) end end),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    _ = ern_rt:spawn(
                          fun() ->
                              ern_rt:termination(
                                ern_rt:adapted(ern_rt:self(),
                                               fun(_) -> Killer ! {teller, erlang:self()}, spin()
                                               end)),
                              EntryProcess ! subscribed,
                              receive never -> ok end
                          end, <<"Main.first:2">>),
                    receive subscribed -> ok end,
                    _ = ern_rt:spawn(
                          fun() ->
                              ern_rt:termination(ern_rt:adapted(ern_rt:self(),
                                                                fun(Reply) -> {told, Reply} end)),
                              EntryProcess ! subscribed,
                              receive {told, Reply} -> ern_rt:answer(Reply, 'Unit') end,
                              receive never -> ok end
                          end, <<"Main.second:2">>),
                    receive subscribed -> ok end
                end, <<"main">>,
                ern_helpers:quiet(#{say => fun(Line) ->
                                               Self ! {said, iolist_to_binary(Line)}
                                           end})),
    ?assertEqual(ok, Outcome),
    Said = ern_helpers:taken(said),
    ?assertEqual(<<"the end waits for 2 subscribers: Main.first:2, Main.second:2">>, hd(Said)),
    ?assertEqual([<<"the subscriber Main.first:2 is no longer waited for">>,
                  <<"the subscriber Main.second:2 answered">>], lists:sort(tl(Said))).

%% report §8.6, §6.9, §11.2: a subscriber whose wrap never finishes, and
%% which then ends, is waited for no longer: the wrap's delivery ends with
%% it, and the end goes on, the runtime saying that the subscriber ended
%% without answering. A regression test, written after the code (the
%% log's *Before the Tag, the Last Builds*): the end's teller applied the
%% wrap itself and read no end of the subscriber while it did, so the end
%% waited for ever; a restart of the subscriber under such a wrap, which
%% ends the delivery the same way, is not covered
spinning_wrap_ends_with_its_subscriber_test() ->
    Self = self(),
    Stopper = spawn(fun() -> receive {spinning, Subscriber} -> Subscriber ! stop end end),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    _ = ern_rt:spawn(
                          fun() ->
                              ern_rt:termination(
                                ern_rt:adapted(ern_rt:self(),
                                               fun(_) ->
                                                   Stopper ! {spinning, ern_rt:current()},
                                                   spin()
                                               end)),
                              EntryProcess ! subscribed,
                              receive stop -> ok end
                          end, <<"Main.subscriber:2">>),
                    receive subscribed -> ok end
                end, <<"main">>,
                ern_helpers:quiet(#{say => fun(Line) ->
                                               Self ! {said, iolist_to_binary(Line)}
                                           end})),
    ?assertEqual(ok, Outcome),
    ?assertEqual([<<"the end waits for 1 subscriber: Main.subscriber:2">>,
                  <<"the subscriber Main.subscriber:2 ended without answering">>],
                 ern_helpers:taken(said)).

%% report §6.9, §8.6, §11.2: a restart cancels the subscription to the
%% program's end "with what is on its way to it", so the end's telling,
%% whose delivery begins once the reaper has taken the subscriber's restart,
%% delivers nothing to the new run, the wrap never applied, and the end
%% goes on without an answer, the runtime saying that the subscriber
%% restarted without answering. The race is placed: the reaper is held
%% suspended while the subscriber's restart asks it to take the run and
%% the termination is told, so that the teller's ask for its monitor of
%% the subscriber, which it makes before it starts its delivery, comes
%% after the restart's in the reaper's mailbox, and the delivery's row is
%% written after the reaper has read the deliveries to the subscriber.
%%
%% Written with the fix: under the old code the delivery applied the wrap in
%% the new run, which held the reply and did not answer, and the end waited
%% for it until the test's timeout. Whether the teller's word comes from its
%% delivery or from the restart's end of the calls waiting on the subscriber
%% is the host's scheduling, and the test holds either; a delivery the
%% reaper's read finds is the old order's, which
%% monitor_asked_as_restart_waits_test covers for the clock
teller_after_the_restart_test() ->
    Self = self(),
    Holder = spawn(fun() -> held_restart(Self) end),
    Outcome = ern_rt:run_main(
                fun() ->
                    Zero = zero(),
                    Run = fun() ->
                              case get(runs) of
                                  undefined ->
                                      put(runs, 1),
                                      Wrap = fun(Reply) -> Self ! applied, {told, Reply} end,
                                      ern_rt:termination(ern_rt:adapted(ern_rt:self(), Wrap)),
                                      Holder ! {subscribed, erlang:self()},
                                      receive crash -> 1 div Zero end;
                                  1 ->
                                      receive never -> ok end
                              end
                          end,
                    _ = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"Main.main:4">>),
                    receive never -> ok end
                end, <<"main">>,
                ern_helpers:quiet(#{faults => fun(_, _) -> ok end,
                                    say => fun(Line) ->
                                               Self ! {said, iolist_to_binary(Line)}
                                           end})),
    ?assertEqual({signal, sigterm}, Outcome),
    receive {delivery_ended, Holder} -> ok end,
    ?assertEqual(none, receive applied -> applied after 0 -> none end),
    ?assertEqual([<<"the end waits for 1 subscriber: Main.main:4">>,
                  <<"the subscriber Main.main:4 restarted without answering">>],
                 ern_helpers:taken(said)).

%% report §6.9, §8.6, Appendix E.23: the end tells the run whose
%% subscription stands as it tells: a subscriber that restarts after the
%% end has read the subscriptions, and subscribes again in its new run
%% before the end marks the run it tells, has its new run told, the new
%% run's wrap applied and the old run's not, and its answer ends the wait.
%% The race is placed: the end's first line, which it says between its read
%% of the subscriptions and its telling, holds the end until the subscriber
%% has restarted and subscribed again. A regression test, written after the
%% code (told_run/4); a new run that subscribes after the end has marked the
%% old run's row is told as a subscription made while the end waits, which
%% no test here places
new_run_told_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    Zero = zero(),
                    Run = fun() ->
                              case get(runs) of
                                  undefined ->
                                      put(runs, 1),
                                      Wrap = fun(Reply) -> Self ! {applied, old}, {told, Reply} end,
                                      ern_rt:termination(ern_rt:adapted(ern_rt:self(), Wrap)),
                                      EntryProcess ! subscribed,
                                      receive crash -> 1 div Zero end;
                                  1 ->
                                      Wrap = fun(Reply) -> Self ! {applied, new}, {told, Reply} end,
                                      ern_rt:termination(ern_rt:adapted(ern_rt:self(), Wrap)),
                                      Self ! subscribed_again,
                                      receive {told, Reply} -> ern_rt:answer(Reply, 'Unit') end,
                                      receive never -> ok end
                              end
                          end,
                    Subscriber = ern_rt:spawn(ern_rt:restarting('Unlimited', Run),
                                              <<"Main.main:4">>),
                    receive subscribed -> ok end,
                    Self ! {subscriber, Subscriber}
                end, <<"main">>,
                ern_helpers:quiet(#{faults => fun(_, _) -> ok end,
                                    say => fun(Line) -> restarted_as_said(Self, Line) end})),
    ?assertEqual(ok, Outcome),
    ?assertEqual([new], ern_helpers:taken(applied)),
    ?assertEqual([<<"the end waits for 1 subscriber: Main.main:4">>,
                  <<"the subscriber Main.main:4 answered">>], ern_helpers:taken(said)).

%% A line the end said, in new_run_told_test, Runner being the test's
%% process, which runs the program and says the end's lines: its first
%% line, said between the end's read of the subscriptions and its telling,
%% holds the end until the subscriber has faulted and its new run has
%% subscribed again.
restarted_as_said(Runner, Line) ->
    Said = iolist_to_binary(Line),
    Runner ! {said, Said},
    case Said of
        <<"the end waits for ", _/binary>> ->
            Subscriber = receive {subscriber, Pid} -> Pid end,
            Subscriber ! crash,
            receive subscribed_again -> ok end;
        _ ->
            ok
    end.

%% The subscriber's restart taken by the reaper before the end's teller
%% asks it for anything, in teller_after_the_restart_test, Runner being
%% the test's process, which runs the program: the reaper suspended, the
%% subscriber faulted until its restart has asked the reaper, the
%% termination told, and the reaper resumed once the teller has started;
%% then the teller's delivery waited for to its end.
held_restart(Runner) ->
    Subscriber = receive {subscribed, Pid} -> Pid end,
    Reaper = ern_rt:launch_reaper(),
    erlang:suspend_process(Reaper),
    erlang:trace(Subscriber, true, [send]),
    Subscriber ! crash,
    receive {trace, Subscriber, send, {new_run, _, _}, Reaper} -> ok end,
    erlang:trace(Subscriber, false, [send]),
    erlang:trace(Runner, true, [procs]),
    ok = ern_rt:signal(sigterm),
    Teller = spawned_by(Runner),
    erlang:trace(Runner, false, [procs]),
    erlang:trace(Teller, true, [procs]),
    erlang:resume_process(Reaper),
    Delivery = spawned_by(Teller),
    MonitorRef = erlang:monitor(process, Delivery),
    receive {'DOWN', MonitorRef, process, Delivery, _} -> ok end,
    Runner ! {delivery_ended, erlang:self()}.

%% The next process Parent spawns, which a trace of its processes shows.
spawned_by(Parent) ->
    receive {trace, Parent, spawn, Child, _} -> Child end.

%% A function that never returns, and never waits: a process that computes
%% when it is killed or the program ends, which a wait would not stand for.
spin() ->
    spin().

%% report §11.2, §6.9, Appendix E.18: a process spawn_root starts heads a
%% spawn chain of its own, and every process spawned from it, directly or
%% through one that has since ended, is started by it, and so is a
%% listener, a socket or a running program one of them opens; a process the
%% entry process spawns is the entry process's, and not the root's. Written
%% after the code
started_by_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               Other = ern_rt:spawn(fun waiting/0, <<"M.other:1">>),
               RootBody = fun() ->
                              Spawning = fun() ->
                                             Grandchild = ern_rt:spawn(fun waiting/0,
                                                                       <<"M.grandchild:3">>),
                                             ern_rt:send(EntryProcess, {grandchild, Grandchild})
                                         end,
                              _ = ern_rt:spawn_monitored(Spawning, fun(Down) -> {child, Down} end,
                                                         <<"M.child:2">>),
                              receive {child, _} -> ok end,
                              ern_rt:send(EntryProcess, rooted),
                              waiting()
                          end,
               Root = ern_rt:spawn_root(RootBody, <<"M.root:1">>),
               Grandchild = receive {grandchild, Pid} -> Pid end,
               receive rooted -> ok end,
               Opened = erlang:spawn(fun waiting/0),
               ok = ern_rt:opened(Opened, <<"Tcp.listen">>, Grandchild),
               Self ! {started, {ern_rt:started_by(Root), ern_rt:started_by(EntryProcess),
                                 [Other, Grandchild, Opened]}},
               ern_rt:forget_opened(Opened),
               exit(Opened, kill)
           end, <<"main">>, ern_helpers:quiet()),
    {ByRoot, ByEntry, [Other, Grandchild, Opened]} = ern_waits:wait(started),
    ?assertEqual([{Grandchild, <<"M.grandchild:3">>}, {Opened, <<"Tcp.listen">>}], ByRoot),
    ?assert(lists:member({Other, <<"M.other:1">>}, ByEntry)),
    ?assertNot(lists:keymember(Grandchild, 1, ByEntry)).

%% report §6.9, §11.2, §10: the launch's killer, once it has carried out a
%% kill of thousands of processes, as a case's end kills what the case
%% started (kill_started/1), holds about the memory it held before, at
%% rest after a kill of one. A regression test: the killer kept the heap
%% of its largest kill for the rest of the launch, 1.8 MB after a kill of
%% 20,000
killer_holds_no_heap_of_its_kill_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = ern_rt:self(),
               RootBody = fun() ->
                              [ern_rt:spawn(fun waiting/0, <<"M.crowd:2">>)
                               || _ <- lists:seq(1, 5000)],
                              ern_rt:send(EntryProcess, crowded),
                              waiting()
                          end,
               Root = ern_rt:spawn_root(RootBody, <<"M.root:1">>),
               receive crowded -> ok end,
               Victim = ern_rt:spawn(fun waiting/0, <<"M.victim:3">>),
               MonitorRef = erlang:monitor(process, Victim),
               ern_rt:kill(Victim),
               receive {'DOWN', MonitorRef, process, Victim, _} -> ok end,
               {links, Links} = erlang:process_info(ern_rt:launch_reaper(), links),
               [Killer] = [Pid || Pid <- Links, is_pid(Pid), is_killer(Pid)],
               Before = memory_at_rest(Killer),
               _ = ern_rt:kill_started([Root]),
               Self ! {killer, {Before, memory_at_rest(Killer)}}
           end, <<"main">>, ern_helpers:quiet()),
    {Before, After} = ern_waits:wait(killer),
    ?assert(After < 2 * Before).

is_killer(Pid) ->
    case erlang:process_info(Pid, current_function) of
        {current_function, {ern_rt, killer_loop, _}} -> true;
        _ -> false
    end.

%% The memory of Pid once it waits with nothing in its mailbox.
memory_at_rest(Pid) ->
    ok = ern_waits:until(Pid, fun(Status) ->
                                  Status =:= waiting
                                      andalso erlang:process_info(Pid, message_queue_len)
                                              =:= {message_queue_len, 0}
                              end),
    {memory, Memory} = erlang:process_info(Pid, memory),
    Memory.

%% report §6.9: a monitor is the reaper's whoever started the process, so
%% watching one the runtime did not start costs no process either
monitor_foreign_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% it ends once the monitors are made and counted
               Other = erlang:spawn(fun() -> receive go -> ok end end),
               Before = erlang:system_info(process_count),
               lists:foreach(fun(_) -> ern_rt:monitor(Other, fun(Down) -> {down, Down} end) end,
                             lists:seq(1, 20)),
               Self ! {counts, Before, erlang:system_info(process_count)},
               Other ! go,
               receive {down, Down} -> Self ! {d, Down} end
           end, <<"main">>, ern_helpers:quiet()),
    {Before, After} = wait_counts(),
    ?assertEqual(Before, After),
    ?assertMatch({'Down', _, 'Returned', <<>>}, ern_waits:wait(d)).

%% An input that gives each of Chunks in turn, to whichever process reads
%% it, the standard input's or the terminal's, and then what Last gives,
%% `eof` for an input that ends.
-spec queued_input(list(), fun(() -> term())) -> fun(() -> term()).
queued_input(Chunks, Last) ->
    Table = ets:new(chunks, [public]),
    ets:insert(Table, {queue, Chunks}),
    fun() ->
        case ets:lookup(Table, queue) of
            [{_, [Chunk | Rest]}] -> ets:insert(Table, {queue, Rest}), Chunk;
            _ -> Last()
        end
    end.

%% The process counts a test sent, before and after.
wait_counts() ->
    receive {counts, Before, After} -> {Before, After} after 2000 -> timeout end.

wait_atom(Atom) ->
    receive Atom -> Atom after 1000 -> timeout end.

%% a zero the compiler cannot see through
zero() ->
    list_to_integer("0").

%% A wait for nothing, as the compiler writes a receive: a fault that took
%% a message's place is taken first, and raised here (report §8.4, §7.3).
waiting() ->
    receive
        {'$ern_fault', Fault} -> erlang:throw(Fault);
        never -> ok
    end.

%% Report §12.1: `Subscribe` carries a reply, answered once the terminal is
%% in the mode the keys need.
subscribe(Tty) ->
    Self = ern_rt:self(),
    ern_rt:call(Tty, fun(Reply) -> {'Subscribe', Self, Reply} end, 5000).

%% report §6.9, Appendix E.22: a restarting function marks its process
%% while it runs, the outermost alone: in it and in a restarting function
%% nested in it the process is restarting, the alias a supervisor asks
%% through stands in its dictionary and the start cause is the
%% outermost's; once the outermost returns, the process is not restarting,
%% the alias has gone and no restart can be asked of it. A regression
%% test, written after the code (the log's *The Rows That Grew*, the
%% process's own question read from its dictionary), again as the alias
%% left its row for the dictionary, and again as the count of asks joined
%% it there; it does not cover a request to restart that comes as the
%% function returns, which nothing here orders
restarting_marks_its_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Pid = erlang:self(),
               Marks = fun() ->
                           Alias = case erlang:process_info(Pid, {dictionary, '$ern_start'}) of
                                       {_, #restartable{alias = Reference}} ->
                                           is_reference(Reference);
                                       _ ->
                                           false
                                   end,
                           {ern_rt:is_restarting(), Alias, ern_rt:start_cause()}
                       end,
               Before = Marks(),
               Inside = (ern_rt:restarting(
                           'Unlimited',
                           fun() ->
                               Outer = Marks(),
                               Nested = (ern_rt:restarting('Unlimited', Marks))(),
                               {Outer, Nested, Marks()}
                           end))(),
               Self ! {marks, {Before, Inside, Marks(), ern_rt:ask_restart(Pid)}}
           end, <<"main">>, ern_helpers:quiet()),
    Unmarked = {false, false, 'First'},
    Marked = {true, true, 'First'},
    ?assertEqual({Unmarked, {Marked, Marked, Marked}, Unmarked, false}, ern_waits:wait(marks)).

%% report §12.9, §6.9, Appendix E.15: a sleep's wait reads the caller's
%% mailbox, where a restart asked for is taken, so that a process asked
%% while it sleeps begins again, `Asked`, its sleep cut short; and the
%% return of the outermost restarting function reads the mailbox as such a
%% wait does, taking a restart asked as the function ends, so that none
%% stands in the mailbox after it and the process is not restarting. A
%% call's wait is call_key_goes_by_every_path_test's. Written with §12.9
waits_take_a_restart_asked_for_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Sleeping = fun() ->
                              case ern_rt:start_cause() of
                                  'First' ->
                                      EntryProcess ! {sleeping, erlang:self()},
                                      ern_rt:sleep(600000);
                                  Cause ->
                                      EntryProcess ! {woken, Cause}
                              end
                          end,
               _ = ern_rt:spawn(ern_rt:restarting('Unlimited', Sleeping), <<"M.sleeping:2">>),
               Sleeper = receive {sleeping, Pid} -> Pid end,
               ok = ern_waits:waiting(Sleeper),
               true = ern_rt:ask_restart(Sleeper),
               Woken = receive {woken, Cause} -> Cause end,
               ern_rt:untimed(),
               Returning = ern_rt:restarting('Unlimited',
                                             fun() -> ern_rt:ask_restart(erlang:self()) end),
               Asked = Returning(),
               {messages, Left} = erlang:process_info(erlang:self(), messages),
               Self ! {waited, {Woken, Asked, Left, ern_rt:is_restarting()}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Asked', true, [], false}, ern_waits:wait(waited)).

%% report §12.9, §11.2, Appendix E.21: a fault's process writes the text of
%% its trace, as it meets the fault, and a process of the runtime's, the
%% reaper, writes the line of its report, `ern run`'s reporter called
%% there and never in the process that faulted. Written with §12.9
fault_trace_and_report_writers_test() ->
    Self = self(),
    Reporter = fun({'FaultReport', _, _, Cause, _, Trace, _, _, _, _}, _Peer) ->
                       Self ! {reported, {erlang:self(), Cause, is_binary(Trace)}}
               end,
    ok = ern_rt:run_main(
           fun() ->
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Pid = ern_rt:spawn_monitored(fun() -> receive go -> ern_rt:fault(<<"met">>) end end,
                                            fun(Down) -> {ended, Down} end, <<"M.faulting:2">>),
               Traced = ern_waits:returned(Pid, {ern_rt, trace, ['_']}, fun() -> Pid ! go end),
               receive {ended, _} -> ok end,
               ern_rt:untimed(),
               Self ! {faulted, {Traced, Pid, ern_rt:launch_reaper()}}
           end, <<"main">>, ern_helpers:quiet(#{faults => Reporter})),
    {Traced, Pid, Reaper} = ern_waits:wait(faulted),
    {Writer, Cause, Text} = ern_waits:wait(reported),
    ?assertEqual({ok, true, false, <<"met">>, true},
                 {Traced, Writer =:= Reaper, Writer =:= Pid, Cause, Text}).

%% report §6.9, Appendix E.22: a process that is not restarting is never
%% asked, nor is one that has ended; a restarting one restarts at its wait,
%% the cause of its new start `Asked`, and the time it restarted is not
%% counted against its limit. Two asks made before it takes either restart
%% it once, the second emptied with its mailbox, and an ask after that
%% restarts it again. A regression test, written after the code; it does
%% not cover a process that computes without waiting, which is never
%% restarted and so shows nothing to wait for
ask_restart_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Plain = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.p:1">>),
               Once = ern_rt:restarting({'RestartLimit', 0, 5000},
                                        fun() ->
                                            EntryProcess ! {started, ern_rt:start_cause()},
                                            %% the clause the emitter gives every receive
                                            receive
                                                '$ern_restart' -> ern_rt:restart_now();
                                                never -> ok
                                            end
                                        end),
               Child = ern_rt:spawn(Once, <<"M.c:2">>),
               ChildPid = ern_rt:process_of(Child),
               %% the host's monitor orders the child's messages before its
               %% end; the runtime's gives its Down once its row has gone
               HostRef = erlang:monitor(process, ChildPid),
               ern_rt:monitor(Child, fun(Down) -> {down, Down} end),
               First = started(),
               Asked = [ern_rt:ask_restart(ern_rt:process_of(Plain)),
                        ern_rt:ask_restart(ChildPid),
                        ern_rt:ask_restart(ChildPid)],
               Second = started(),
               ern_rt:ask_restart(ChildPid),
               Third = started(),
               Self ! {plain, ern_rt:status(ern_rt:process_of(Plain)) =/= 'None'},
               ern_rt:kill(Child),
               ern_rt:timed(),
               receive {down, _} -> ok end,
               receive {'DOWN', HostRef, process, _, _} -> ern_rt:untimed() end,
               Self ! {starts, [First, Second, Third],
                       [More || {started, More} <- flush()]},
               Self ! {asked, Asked},
               Self ! {ended, ern_rt:ask_restart(ChildPid)},
               ern_rt:kill(Plain)
           end, <<"main">>, #{}),
    ?assertEqual({['First', 'Asked', 'Asked'], []},
                 receive {starts, Starts, Later} -> {Starts, Later} after 1000 -> timeout end),
    ?assertEqual(true, receive {plain, IsPlainAlive} -> IsPlainAlive after 1000 -> timeout end),
    %% the answer says whether the process was asked, which the supervisor
    %% counts on (Appendix E.22)
    ?assertEqual([false, true, true], receive {asked, Asked} -> Asked after 1000 -> timeout end),
    ?assertEqual(false, receive {ended, Ended} -> Ended after 1000 -> timeout end).

%% The cause of the child's next start, counted as a timed wait so that it
%% is no deadlock (§8.6).
started() ->
    ern_rt:timed(),
    receive {started, Cause} -> ern_rt:untimed(), Cause end.

%% report §6.3, §8.4, §6.5, §6.6, Appendix E.15, E.28: a fault that stands
%% in a process's mailbox is met at no sleep, no call's wait and no load's
%% wait, and is met at the `receive` that reaches it, after the message
%% before it, which a clause matches. The fault is a bad message's, which
%% the check in front of the process makes as foreign code sends it
%% (§8.4). It and the message before it stand in the mailbox while the
%% process waits in a wait of the test's, which takes neither, and the
%% process sleeps, calls and loads once both stand. Written with the code
fault_met_at_a_receive_alone_test() ->
    Self = self(),
    Unit = unit_calling('ern@zz_fault_stands', constant_bound),
    try
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = erlang:self(),
                   Callee = ern_rt:spawn(fun answering/0, <<"M.callee:2">>),
                   Ask = fun(Reply) -> {ask, Reply} end,
                   Run = fun() ->
                             receive go -> ok end,
                             'Unit' = ern_rt:sleep(1),
                             Called = ern_rt:call(Callee, Ask, 60000),
                             Forever = ern_rt:call_forever(Callee, Ask),
                             {evaluated, _} = ern_rt:evaluate([Unit], <<"M.load:4">>, none),
                             EntryProcess ! {went_on, {Called, Forever}},
                             Took = receive
                                        {'$ern_fault', Fault} -> erlang:throw(Fault);
                                        {first, Number} -> Number
                                    end,
                             EntryProcess ! {took, Took},
                             waiting()
                         end,
                   Target = ern_rt:spawn_monitored(Run, fun(Down) -> {ended, Down} end,
                                                   <<"M.target:3">>),
                   Pid = ern_rt:process_of(Target),
                   ok = ern_waits:waiting(Pid),
                   ern_rt:send(Target, {first, 1}),
                   Int = {address, int, <<"message does not match Int">>, <<"the hash of Int">>},
                   ern_boundary:expose(Int, Target) ! <<"no Int">>,
                   ok = ern_waits:queued(Pid, 2),
                   Pid ! go,
                   WentOn = receive {went_on, Answers} -> Answers end,
                   Took = receive {took, Number} -> Number end,
                   Ended = receive {ended, {'Down', _, Reason, _}} -> Reason end,
                   ern_rt:kill(Callee),
                   Self ! {met, {WentOn, Took, Ended}}
               end, <<"main">>, ern_helpers:quiet())
    after
        code:purge(Unit),
        code:delete(Unit)
    end,
    ?assertEqual({{{'Some', 'Unit'}, 'Unit'}, 1, {'Fault', <<"message does not match Int">>}},
                 ern_waits:wait(met)).

%% A callee that answers each call `Unit`.
answering() ->
    receive {ask, Reply} -> ern_rt:answer(Reply, 'Unit') end,
    answering().

%% report §6.9, Appendix E.22, E.15, §6.6: a child asked to restart while
%% it waits in a call that is never answered, while it sleeps, and while it
%% runs towards either, restarts at once and once: its new run, `Asked`,
%% waits again with the ask's priority message taken and counted, and no
%% second restart comes. A child runs towards its wait from a wait of the
%% test's, which takes no ask, so that the ask comes before the call or the
%% sleep notes the reference it is taken by. Written with the code
restart_reaches_every_wait_test() ->
    Self = self(),
    Cases = [{Wait, When} || Wait <- [call, sleep], When <- [waiting, towards]],
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Silent = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.silent:1">>),
               Self ! {restarts, [restarted(EntryProcess, Silent, Case) || Case <- Cases]},
               ern_rt:kill(Silent)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{Case, ['First', 'Asked'], {1, 1}, []} || Case <- Cases],
                 ern_waits:wait(restarts)).

%% The restarts of restart_reaches_every_wait_test's child in one case: its
%% starts' causes, its count of asks and of priority messages taken once it
%% waits again, and the starts after that, which the host orders before
%% its end.
restarted(EntryProcess, Silent, {Wait, When} = Case) ->
    Waited = fun() ->
                 case Wait of
                     call -> ern_rt:call_forever(Silent, fun(Reply) -> {ask, Reply} end);
                     sleep -> ern_rt:sleep(600000)
                 end
             end,
    Run = fun() ->
              Cause = ern_rt:start_cause(),
              EntryProcess ! {started, Cause},
              case {Cause, When} of
                  {'First', towards} -> receive go -> ok end;
                  _ -> ok
              end,
              Waited()
          end,
    Child = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.child:2">>),
    Pid = ern_rt:process_of(Child),
    HostRef = erlang:monitor(process, Pid),
    First = started(),
    ok = waits(Wait, When, Pid),
    true = ern_rt:ask_restart(Pid),
    When =:= towards andalso (Pid ! go),
    Again = started(),
    ok = waits(Wait, waiting, Pid),
    Counted = counted(Pid),
    ern_rt:kill(Child),
    receive {'DOWN', HostRef, process, _, _} -> ok end,
    {Case, [First, Again], Counted, [More || {started, More} <- flush()]}.

%% Until Pid waits where Wait waits, or, When it runs towards that wait,
%% in the test's wait before it.
waits(call, waiting, Pid) -> ern_waits:calling(Pid);
waits(_, _, Pid) -> ern_waits:waiting(Pid).

%% Report §6.9: the asks made of Pid's outermost restarting function and the
%% priority messages Pid has taken, read of its dictionary (?START).
counted(Pid) ->
    {_, #restartable{asks = Asks, taken = Taken}} =
        erlang:process_info(Pid, {dictionary, '$ern_start'}),
    {atomics:get(Asks, 1), Taken}.

%% report §6.9, §6.3: a restart empties a fault that stands in the mailbox
%% with the rest. A child with a message and a bad message's fault standing
%% in its mailbox (§8.4) sleeps and is asked to restart; its new run,
%% `Asked`, takes at its receive the message sent after the restart, and
%% meets no fault. Written with the code
restart_empties_a_standing_fault_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Run = fun() ->
                         Cause = ern_rt:start_cause(),
                         EntryProcess ! {started, Cause},
                         case Cause of
                             'First' ->
                                 receive go -> ok end,
                                 ern_rt:sleep(600000);
                             _ ->
                                 Took = receive
                                            {'$ern_fault', Fault} -> erlang:throw(Fault);
                                            {message, Number} -> Number
                                        end,
                                 EntryProcess ! {took, Took},
                                 waiting()
                         end
                     end,
               Child = ern_rt:spawn_monitored(ern_rt:restarting('Unlimited', Run),
                                              fun(Down) -> {ended, Down} end, <<"M.child:2">>),
               Pid = ern_rt:process_of(Child),
               'First' = started(),
               ok = ern_waits:waiting(Pid),
               ern_rt:send(Child, {message, 1}),
               Int = {address, int, <<"message does not match Int">>, <<"the hash of Int">>},
               ern_boundary:expose(Int, Child) ! <<"no Int">>,
               ok = ern_waits:queued(Pid, 2),
               Pid ! go,
               true = ern_rt:ask_restart(Pid),
               Again = started(),
               ern_rt:send(Child, {message, 2}),
               Took = receive {took, Number} -> Number end,
               ern_rt:kill(Child),
               Ended = receive {ended, {'Down', _, Reason, _}} -> Reason end,
               Self ! {emptied, {Again, Took, Ended}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Asked', 2, 'Killed'}, ern_waits:wait(emptied)).

%% report §6.3, §8.4, §6.9, §12.2, Appendix E.21: a fault that stands in a
%% process's mailbox as its function returns is met there: the process ends
%% with `Fault(cause)` though its function returned, exits with the host's
%% term of a fault, and is reported. The fault is a bad message's (§8.4),
%% which arose in no function: its trace is empty, and its time is the
%% moment it was met, after the clock has passed the moment it stood. A
%% process whose function returns with nothing standing ends `Returned` and
%% exits `normal`. A fault sent to the ended process through an adapted
%% address (§6.5) is a delivery to a process that has ended: nothing reports
%% it, and the next report is that of a process that faults after it
fault_met_at_a_return_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Spawned = fun(Site) ->
                             Address = ern_rt:spawn_monitored(fun() -> receive go -> 'Unit' end end,
                                                              fun(Down) -> {ended, Site, Down} end,
                                                              Site),
                             Pid = ern_rt:process_of(Address),
                             ok = ern_waits:waiting(Pid),
                             {Address, Pid, erlang:monitor(process, Pid)}
                         end,
               {_, PlainPid, PlainRef} = Spawned(<<"M.plain:1">>),
               {Target, Pid, HostRef} = Spawned(<<"M.target:2">>),
               Int = {address, int, <<"message does not match Int">>, <<"the hash of Int">>},
               ern_boundary:expose(Int, Target) ! <<"no Int">>,
               ok = ern_waits:queued(Pid, 1),
               Stood = ern_rt:now(),
               ok = past(Stood),
               PlainPid ! go,
               Pid ! go,
               Ends = [receive {ended, Site, {'Down', _, Reason, _}} -> {Site, Reason} end
                       || Site <- [<<"M.plain:1">>, <<"M.target:2">>]],
               Exits = [receive {'DOWN', Ref, process, _, Exit} -> Exit end
                        || Ref <- [PlainRef, HostRef]],
               ern_rt:send(ern_rt:adapted(Target, fun(_) -> ern_rt:fault(<<"late">>) end), 1),
               _ = ern_rt:spawn_monitored(fun() -> ern_rt:fault(<<"after">>) end,
                                          fun(Down) -> {ended, Down} end, <<"M.after:3">>),
               receive {ended, _} -> ok end,
               Self ! {met, {Ends, Exits, Stood}}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    {Ends, Exits, Stood} = ern_waits:wait(met),
    Cause = <<"message does not match Int">>,
    ?assertEqual({[{<<"M.plain:1">>, 'Returned'}, {<<"M.target:2">>, {'Fault', Cause}}],
                  [normal, {ern, fault, Cause, <<>>}]}, {Ends, Exits}),
    [{'FaultReport', _, Site, Met, _, Trace, _, _, _, Time}, After] = ern_helpers:reported(),
    ?assertEqual({<<"M.target:2">>, Cause, <<>>, true}, {Site, Met, Trace, Time > Stood}),
    ?assertMatch({'FaultReport', _, <<"M.after:3">>, <<"after">>, _, _, _, _, _, _}, After).

%% Until the clock, as `Clock.now` reads it (Appendix E.15), has passed
%% Moment.
past(Moment) ->
    receive after max(0, Moment + 1 - ern_rt:now()) -> ok end,
    case ern_rt:now() > Moment of
        true -> ok;
        false -> past(Moment)
    end.

%% report §6.3, §6.9: a fault that stands as a `restarting` function returns,
%% the process's own function, is met at the process's return: the process
%% ends with the fault, begun once, and no restart follows. One met at a
%% receive in the function restarts it, `AfterFault`, as before. Each fault
%% is a bad message's (§8.4), standing as the process waits in a wait of
%% the test's, which takes no fault
restart_not_at_a_return_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Run = fun(Then) ->
                         fun() ->
                             Cause = ern_rt:start_cause(),
                             EntryProcess ! {started, Then, Cause},
                             case Cause of
                                 'First' ->
                                     receive go -> ok end,
                                     Then =:= receiving andalso waiting(),
                                     'Unit';
                                 _ ->
                                     receive never -> 'Unit' end
                             end
                         end
                     end,
               Int = {address, int, <<"message does not match Int">>, <<"the hash of Int">>},
               Started = fun(Then) ->
                             Restarting = ern_rt:restarting('Unlimited', Run(Then)),
                             Address = ern_rt:spawn_monitored(Restarting,
                                                              fun(Down) -> {ended, Then, Down} end,
                                                              <<"M.run:2">>),
                             Pid = ern_rt:process_of(Address),
                             'First' = receive {started, Then, First} -> First end,
                             ok = ern_waits:waiting(Pid),
                             ern_boundary:expose(Int, Address) ! <<"no Int">>,
                             ok = ern_waits:queued(Pid, 1),
                             Pid ! go,
                             Address
                         end,
               _ = Started(returning),
               Returned = receive {ended, returning, {'Down', _, Reason, _}} -> Reason end,
               Receiving = Started(receiving),
               Again = receive {started, receiving, Cause} -> Cause end,
               ern_rt:kill(Receiving),
               Killed = receive {ended, receiving, {'Down', _, Reason2, _}} -> Reason2 end,
               Self ! {restarts, {Returned, Again, Killed, [More || {started, _, More} <- flush()]}}
           end, <<"main">>, ern_helpers:silent()),
    ?assertEqual({{'Fault', <<"message does not match Int">>}, 'AfterFault', 'Killed', []},
                 ern_waits:wait(restarts)).

%% report §12.9, §6.3, §6.6, Appendix E.15: the return of a process's
%% function reads the messages that wait in its mailbox once, for a fault
%% that stands (ern_rt:met_at_return/0, which run/1 calls as the function
%% returns), and a sleep, a call and a receive that takes the first message
%% read none of them. The work is the host's count of the process's
%% reductions across each, for a number of messages waiting and for four
%% times as many, with nothing standing. Work that reads the messages once
%% grows by three times their number, twice by six times, and work that
%% does not grows by little; the bounds are two and five times the number
%% for the return, and the number itself for the rest
return_reads_the_mailbox_once_test_() ->
    {timeout, 60,
     fun() ->
         Count = 5000,
         [Returned | Grown] = [waited_reductions(Wait, 4 * Count) - waited_reductions(Wait, Count)
                               || Wait <- [return, sleep, call, 'receive']],
         ?assert(Returned > 2 * Count andalso Returned < 5 * Count),
         ?assertEqual([], [Growth || Growth <- Grown, Growth >= Count])
     end}.

%% The reductions of a process across Wait with Count messages waiting in
%% its mailbox, all there and read by the receive that waits for the
%% message that lets it go on, which comes after them, and its heap then
%% collected, so that no collection of theirs is counted.
waited_reductions(Wait, Count) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Callee = ern_rt:spawn(fun answering/0, <<"M.callee:1">>),
               Waited = fun(return) -> ern_rt:met_at_return();
                           (sleep) -> ern_rt:sleep(1);
                           (call) -> ern_rt:call_forever(Callee, fun(Reply) -> {ask, Reply} end);
                           ('receive') -> receive
                                              {'$ern_fault', Fault} -> erlang:throw(Fault);
                                              {message, 1} -> ok
                                          end
                        end,
               Counting = fun() ->
                              receive go -> ok end,
                              true = erlang:garbage_collect(),
                              {reductions, Before} = erlang:process_info(erlang:self(), reductions),
                              _ = Waited(Wait),
                              {reductions, After} = erlang:process_info(erlang:self(), reductions),
                              EntryProcess ! {reductions, After - Before},
                              receive never -> 'Unit' end
                          end,
               Waiting = ern_rt:spawn_monitored(Counting, fun(Down) -> {ended, Down} end,
                                                <<"M.waiting:2">>),
               lists:foreach(fun(Number) -> ern_rt:send(Waiting, {message, Number}) end,
                             lists:seq(1, Count)),
               ern_rt:send(Waiting, go),
               Reductions = receive
                                {reductions, Counted} -> Counted;
                                {ended, Down} -> Down
                            end,
               ern_rt:kill(Waiting),
               ern_rt:kill(Callee),
               Self ! {reductions, Reductions}
           end, <<"main">>, ern_helpers:silent()),
    ern_waits:wait(reductions).

%% report §6.9, Appendix E.22: an ask is taken once, whatever takes it. One
%% taken by its priority message at a receive, as the compiler writes one,
%% is not taken again at a later call's wait; one taken through a call's
%% reply, its priority message emptied with the mailbox and counted, is not
%% taken again at a later receive. The child's runs wait in turn at a
%% receive and in a call never answered. Written with the code
ask_taken_once_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Silent = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.silent:1">>),
               Runs = atomics:new(1, []),
               Run = fun() ->
                         EntryProcess ! {started, ern_rt:start_cause()},
                         case atomics:add_get(Runs, 1, 1) rem 2 of
                             1 ->
                                 %% the clause the emitter gives every receive
                                 receive
                                     '$ern_restart' -> ern_rt:restart_now();
                                     never -> ok
                                 end;
                             0 ->
                                 ern_rt:call_forever(Silent, fun(Reply) -> {ask, Reply} end)
                         end
                     end,
               Child = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.child:2">>),
               Pid = ern_rt:process_of(Child),
               HostRef = erlang:monitor(process, Pid),
               First = started(),
               ok = ern_waits:waiting(Pid),
               true = ern_rt:ask_restart(Pid),
               Second = started(),
               ok = ern_waits:calling(Pid),
               AtCall = counted(Pid),
               true = ern_rt:ask_restart(Pid),
               Third = started(),
               ok = ern_waits:waiting(Pid),
               AtReceive = counted(Pid),
               ern_rt:kill(Child),
               receive {'DOWN', HostRef, process, _, _} -> ok end,
               Self ! {once, {[First, Second, Third], AtCall, AtReceive,
                              [More || {started, More} <- flush()]}},
               ern_rt:kill(Silent)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({['First', 'Asked', 'Asked'], {1, 1}, {2, 2}, []}, ern_waits:wait(once)).

%% report §6.9, Appendix E.22: an ask made of a process's outermost
%% restarting function restarts no later one. A process that returns from
%% one and enters another between an asker's reads of it waits on in the
%% second's call as the ask reaches the call's reply, and takes the call's
%% answer, its start the first. No wait stops ask_restart/1 between its
%% reads, so the test makes its steps by hand around the return, in its
%% order: the priority message to the first function's alias, the ask
%% counted beside it, and the ask's number sent through the reply of the
%% call the process waits in then, the test's own. Written with the code
ask_reaches_no_later_outermost_function_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Earlier = ern_rt:restarting('Unlimited',
                                           fun() ->
                                               EntryProcess ! earlier,
                                               receive go -> ok end
                                           end),
               Later = ern_rt:restarting('Unlimited',
                                         fun() ->
                                             Answer = ern_rt:call_forever(
                                                        EntryProcess,
                                                        fun(Reply) -> {ask, Reply} end),
                                             EntryProcess ! {answered, Answer,
                                                             ern_rt:start_cause()}
                                         end),
               Child = ern_rt:spawn(fun() -> Earlier(), Later() end, <<"M.child:2">>),
               Pid = ern_rt:process_of(Child),
               receive earlier -> ok end,
               {_, #restartable{alias = Alias, asks = Asks}} =
                   erlang:process_info(Pid, {dictionary, '$ern_start'}),
               Pid ! go,
               {Reply, _} = Asked = receive {ask, Asking} -> Asking end,
               erlang:send(Alias, '$ern_restart', [priority]),
               Number = atomics:add_get(Asks, 1, 1),
               Reply ! {Reply, restart, Alias, Number},
               ern_rt:answer(Asked, done),
               Answered = receive {answered, Answer, Cause} -> {Answer, Cause} end,
               Self ! {later, Answered}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({done, 'First'}, ern_waits:wait(later)).

%% report §6.9, Appendix E.22: a restart asked for runs a process's
%% outermost restarting function again, not one nested in it, though the
%% inner one restarts by a fault while the ask stands: the inner restart
%% leaves the ask's priority message in the mailbox, uncounted, and the
%% inner function's next run takes it at its receive. The ask is made while
%% the inner function waits in a wait of the test's, which takes no ask, and
%% the inner function then faults. The outermost function runs again once,
%% `Asked`, with the asks counted and the priority messages taken equal.
%% Written with the fix, and failed without it: the inner restart took the
%% ask's message with the mailbox and counted it, and the outermost function
%% never ran again
inner_restart_leaves_an_ask_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               InnerRuns = atomics:new(1, []),
               Inner = fun() ->
                           case atomics:add_get(InnerRuns, 1, 1) of
                               1 ->
                                   receive fault -> ern_rt:fault(<<"the inner fault">>) end;
                               _ ->
                                   %% the clause the emitter gives every receive
                                   receive
                                       '$ern_restart' -> ern_rt:restart_now();
                                       never -> ok
                                   end
                           end
                       end,
               Run = fun() ->
                         Cause = ern_rt:start_cause(),
                         EntryProcess ! {started, Cause},
                         case Cause of
                             'First' -> (ern_rt:restarting('Unlimited', Inner))();
                             _ -> waiting()
                         end
                     end,
               Child = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.child:2">>),
               Pid = ern_rt:process_of(Child),
               HostRef = erlang:monitor(process, Pid),
               First = started(),
               ok = ern_waits:waiting(Pid),
               true = ern_rt:ask_restart(Pid),
               Pid ! fault,
               Again = started(),
               ok = ern_waits:waiting(Pid),
               Counted = counted(Pid),
               ern_rt:kill(Child),
               receive {'DOWN', HostRef, process, _, _} -> ok end,
               Self ! {outermost, {[First, Again], Counted, flush()}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({['First', 'Asked'], {1, 1}, []}, ern_waits:wait(outermost)).

%% report §6.9, Appendix E.22, §10, §12.9: every restart asked for that
%% stands as a process's outermost restarting function returns is taken with
%% the return, so that none restarts a later one. Two asks reach the first
%% function while it waits in a wait of the test's, which takes none, and it
%% then returns; the later function's receive, as the compiler writes one
%% with no time to wait, finds no ask, and the later function runs once, its
%% start the first. Written with the fix, and failed without it: the return
%% took one priority message, and the other restarted the later function
return_takes_every_ask_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Earlier = ern_rt:restarting('Unlimited',
                                           fun() ->
                                               EntryProcess ! earlier,
                                               receive go -> ok end
                                           end),
               Later = ern_rt:restarting('Unlimited',
                                         fun() ->
                                             EntryProcess ! {later, ern_rt:start_cause()},
                                             receive
                                                 '$ern_restart' -> ern_rt:restart_now()
                                             after 0 ->
                                                 EntryProcess ! done
                                             end
                                         end),
               Child = ern_rt:spawn(fun() -> Earlier(), Later() end, <<"M.child:2">>),
               Pid = ern_rt:process_of(Child),
               HostRef = erlang:monitor(process, Pid),
               receive earlier -> ok end,
               true = ern_rt:ask_restart(Pid),
               true = ern_rt:ask_restart(Pid),
               Pid ! go,
               receive {'DOWN', HostRef, process, _, _} -> ok end,
               Self ! {returned, flush()}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{later, 'First'}, done], ern_waits:wait(returned)).

%% report §6.9, Appendix E.22, §6.6, Appendix E.15: asks made one after
%% another of a child that calls, sleeps, receives and faults at random,
%% each made once a start of the child has taken the one before, are each
%% taken by one restart. None is lost: a start follows each whose count of
%% priority messages taken reaches it. None is taken twice: each start
%% that was asked for has taken a priority message more than the start
%% before it. Written with the code
asks_taken_once_each_test_() ->
    {timeout, 120, fun asks_taken_once_each/0}.

asks_taken_once_each() ->
    Self = self(),
    Count = 10000,
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Echo = ern_rt:spawn(fun answering/0, <<"M.echo:1">>),
               Silent = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.silent:2">>),
               Run = fun() ->
                         #restartable{cause = Cause, taken = Taken} = erlang:get('$ern_start'),
                         EntryProcess ! {started, Cause, Taken},
                         at_random(Echo, Silent)
                     end,
               Child = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"M.child:3">>),
               Starts = asked_in_turn(ern_rt:process_of(Child), 1, Count, until_taken(0, [])),
               ern_rt:kill(Child),
               [ern_rt:kill(Process) || Process <- [Echo, Silent]],
               Self ! {starts, Starts}
           end, <<"main">>, ern_helpers:quiet()),
    Starts = ern_waits:wait(starts),
    Twice = [{Before, Start} || {Before, {'Asked', Taken} = Start} <- pairs(Starts),
                                Taken =< element(2, Before)],
    ?assertEqual({[], Count}, {Twice, element(2, lists:last(Starts))}).

%% The child's work, at random: a call answered, a call never answered, a
%% sleep, a receive as the compiler writes one, which waits for a restart
%% alone, and a fault.
at_random(Echo, Silent) ->
    Ask = fun(Reply) -> {ask, Reply} end,
    _ = case rand:uniform(100) of
            Roll when Roll =< 60 -> {'Some', 'Unit'} = ern_rt:call(Echo, Ask, 60000);
            Roll when Roll =< 70 -> ern_rt:call_forever(Silent, Ask);
            Roll when Roll =< 85 -> ern_rt:sleep(rand:uniform(2) - 1);
            Roll when Roll =< 97 ->
                receive
                    '$ern_restart' -> ern_rt:restart_now();
                    {'$ern_fault', Fault} -> erlang:throw(Fault)
                end;
            _ -> ern_rt:fault(<<"at random">>)
        end,
    at_random(Echo, Silent).

%% The starts of the child of asks_taken_once_each_test from its Ith ask to
%% its Countth, each ask made once a start has taken the one before it.
asked_in_turn(_, I, Count, Starts) when I > Count ->
    lists:reverse(Starts);
asked_in_turn(Pid, I, Count, Starts) ->
    true = ern_rt:ask_restart(Pid),
    asked_in_turn(Pid, I + 1, Count, until_taken(I, Starts)).

%% Starts, with the child's starts up to the first whose priority messages
%% taken reach I, each its cause and that count.
until_taken(I, Starts) ->
    receive
        {started, Cause, Taken} when Taken >= I -> [{Cause, Taken} | Starts];
        {started, Cause, Taken} -> until_taken(I, [{Cause, Taken} | Starts])
    end.

%% Each element of a list with the one after it.
pairs([First, Second | Rest]) -> [{First, Second} | pairs([Second | Rest])];
pairs(_) -> [].

%% report §6.9: a restart asks the system processes that hold what the
%% process asked for at once, and one that has died holds up no restart. A
%% regression test: a restart waited on each in turn, with no monitor, and
%% a dead clock held every restart for ever
restart_outlives_a_dead_system_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Clock = ern_rt:system_process(clock),
               MonitorRef = erlang:monitor(process, Clock),
               exit(Clock, kill),
               receive {'DOWN', MonitorRef, process, _, _} -> ok end,
               Twice = ern_rt:restarting({'RestartLimit', 1, 5000},
                                         fun() ->
                                             Self ! {started, ern_rt:start_cause()},
                                             case ern_rt:start_cause() of
                                                 'First' -> error(once);
                                                 _ -> ok
                                             end
                                         end),
               Child = ern_rt:spawn(Twice, <<"M.c:1">>),
               ern_rt:monitor(Child, fun(Down) -> {down, Down} end),
               receive {down, _} -> ok end
           end, <<"main">>, #{stderr => fun(_) -> ok end}),
    ?assertEqual(['First', 'AfterFault'],
                 [receive {started, Start} -> Start after 2000 -> timeout end || _ <- [1, 2]]).

%% Report §6.6, §8.6: a wait of a call's time, the deadline the report
%% states, made within the call, whose clock has started, so that the time
%% has passed when it ends; counted as timed so that it is no deadlock.
timed_wait(Ms) ->
    ern_rt:timed(),
    receive after Ms -> ok end,
    ern_rt:untimed().

%% Report Appendix E.15: an alarm as `Clock.alarm` sets one,
%% AlarmAfter(ms, address, reply) in declared field order, answered once
%% the clock holds it with the reference that names it to a cancel.
alarm(Clock, Ms, Address) ->
    Alarm = ern_rt:call_forever(Clock, fun(Reply) -> {'AlarmAfter', Ms, Address, Reply} end),
    true = is_reference(Alarm),
    Alarm.

%% Report Appendix E.15: a cancel as `Clock.cancel` asks it, Cancel(alarm,
%% reply), answered whether it ended the alarm.
cancel(Clock, Alarm) ->
    ern_rt:call_forever(Clock, fun(Reply) -> {'Cancel', Alarm, Reply} end).

%% report Appendix E.15: an alarm at a time fires when the clock reaches
%% the time, though the clock is set before it fires: a clock set past the
%% time fires it once the host reports the change, and a clock set back
%% delays it; an alarm after milliseconds is not moved. The test's clock
%% stands in for the host's, and the test delivers the host's notice of a
%% change. A regression test, written after the code: an alarm at a time
%% fixed its deadline when it was set. It does not cover the host's own
%% notice, which only a clock set under the host gives.
alarm_at_follows_the_clock_test_() ->
    {timeout, 30, fun alarm_at_follows_the_clock/0}.

alarm_at_follows_the_clock() ->
    Self = self(),
    Ahead = atomics:new(1, []),
    Time = fun() -> erlang:system_time(millisecond) + atomics:get(Ahead, 1) end,
    ok = ern_rt:run_main(
           fun() ->
               Clock = ern_rt:system_process(clock),
               EntryProcess = ern_rt:self(),
               Set = fun(Ms) ->
                         atomics:put(Ahead, 1, Ms),
                         Clock ! {'CHANGE', make_ref(), time_offset, clock_service, 0}
                     end,
               AlarmAt = fun(At, Tag) ->
                             Address = ern_rt:adapted(EntryProcess, fun(Fired) -> {Tag, Fired} end),
                             ern_rt:call_forever(
                               Clock, fun(Reply) -> {'AlarmAt', At, Address, Reply} end)
                         end,
               Start = Time(),
               AlarmAt(Start + 60000, minute),
               alarm(Clock, 2000,
                     ern_rt:adapted(EntryProcess, fun(Fired) -> {after_ms, Fired} end)),
               Before = receive {minute, _} -> fired after 100 -> waiting end,
               Set(61000),
               Minute = receive {minute, Fired} -> Fired - Start after 1000 -> late end,
               Unmoved = receive {after_ms, _} -> fired after 0 -> waiting end,
               AlarmAt(Time() + 200, soon),
               Set(51000),
               SetBack = receive {soon, _} -> fired after 600 -> waiting end,
               Set(61000),
               SetAgain = receive {soon, _} -> fired after 1000 -> late end,
               AfterMs = receive {after_ms, _} -> fired after 4000 -> late end,
               Self ! {ended, {Before, Minute >= 60000, Unmoved, SetBack, SetAgain, AfterMs}}
           end, <<"main">>, ern_helpers:quiet(#{time => Time})),
    ?assertEqual({waiting, true, waiting, waiting, fired, fired}, ern_waits:wait(ended)).

%% report Appendix E.15, §8.6: an alarm keeps its reference while the clock
%% sets its timer again, at a change of the clock, so a cancel after the
%% change ends it and answers true, a second answers false, and the alarm,
%% ended, is no source: a wait for nothing else is a deadlock. The test's
%% clock stands in for the host's, as alarm_at_follows_the_clock_test_'s
%% does, and the change and the cancel go to the clock in that order.
%% Written with the code; it does not cover a timer set again past the
%% host's longest wait, which no test waits for
cancel_after_the_clock_is_set_test_() ->
    {timeout, 30, fun cancel_after_the_clock_is_set/0}.

cancel_after_the_clock_is_set() ->
    Self = self(),
    Ahead = atomics:new(1, []),
    Time = fun() -> erlang:system_time(millisecond) + atomics:get(Ahead, 1) end,
    Outcome = ern_rt:run_main(
                fun() ->
                    Clock = ern_rt:system_process(clock),
                    Address = ern_rt:adapted(ern_rt:self(), fun(Fired) -> {rang, Fired} end),
                    At = Time() + 60000,
                    Alarm = ern_rt:call_forever(
                              Clock, fun(Reply) -> {'AlarmAt', At, Address, Reply} end),
                    atomics:put(Ahead, 1, 1000),
                    Clock ! {'CHANGE', make_ref(), time_offset, clock_service, 0},
                    Canceled = cancel(Clock, Alarm),
                    Self ! {canceled, {Canceled, cancel(Clock, Alarm)}},
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet(#{time => Time})),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome),
    ?assertEqual({true, false}, ern_waits:wait(canceled)).

%% report §6.5: a fault in an adapted address's function is the target's,
%% and a target the runtime did not start, a foreign process, which has no
%% wait of Ernest's, is sent it as an exit signal, which ends one that does
%% not trap exits, while a process the runtime started takes it at the
%% `receive` that reaches it. A regression test, written after the code:
%% every target was sent the fault as a message, which a foreign process
%% ignored and lived on; it does not cover a foreign target on another node,
%% which takes the message
fault_ends_a_foreign_target_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Foreign = erlang:spawn(fun() -> receive never -> ok end end),
               MonitorRef = erlang:monitor(process, Foreign),
               ern_rt:send(ern_rt:adapted(Foreign, fun(Divisor) -> 1 div Divisor end), 0),
               Ended = receive {'DOWN', MonitorRef, process, Foreign, Why} -> Why end,
               Program = ern_rt:spawn(fun waiting/0, <<"Main.main:4">>),
               ern_rt:monitor(Program, fun(Down) -> {down, Down} end),
               ern_rt:send(ern_rt:adapted(Program, fun(Divisor) -> 1 div Divisor end), 0),
               Faulted = receive {down, {'Down', _, Reason, _}} -> Reason end,
               Self ! {ended, {Ended, Faulted}}
           end, <<"main">>, ern_helpers:quiet(#{stderr => fun(_) -> ok end})),
    ?assertMatch({{ern, fault, <<"division by zero">>, _}, {'Fault', <<"division by zero">>}},
                 ern_waits:wait(ended)).

%% report §8.4, §6.5, §12.2: a bad message foreign code sends to an adapted
%% address over a foreign process of this node, which the runtime did not
%% start and which has no wait of Ernest's, is that process's fault, sent
%% to it as a fault in the address's function is, as the host's exit signal
%% of a fault's end, which ends a process that does not trap exits. The
%% fault is met at no wait, and the check that sends it is the runtime's
%% own code, so its trace is empty (Appendix E.21)
bad_message_ends_a_foreign_target_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Foreign = erlang:spawn(fun() -> forwarding(EntryProcess) end),
               MonitorRef = erlang:monitor(process, Foreign),
               adapted_over_foreign(Foreign) ! <<"no Int">>,
               Self ! {met, ended_or_took(MonitorRef, Foreign)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ended, {ern, fault, <<"message does not match Int">>, <<>>}},
                 ern_waits:wait(met)).

%% report §8.4, §6.5, §12.2: such a target that traps exits takes the exit
%% signal as the host's message of one, from the check foreign code sent
%% to, and takes no message of a fault in its place; it lives on, and what
%% foreign code sends there next reaches it
bad_message_to_a_trapping_foreign_target_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Foreign = erlang:spawn(fun() ->
                                          erlang:process_flag(trap_exit, true),
                                          EntryProcess ! trapping,
                                          forwarding(EntryProcess)
                                      end),
               receive trapping -> ok end,
               Checker = adapted_over_foreign(Foreign),
               Checker ! <<"no Int">>,
               Checker ! 5,
               %% the check sends both on in the order it took them, and
               %% the host keeps that order between two processes
               First = receive {took, Taken} -> Taken end,
               Second = receive {took, Next} -> Next end,
               Alive = erlang:is_process_alive(Foreign),
               exit(Foreign, kill),
               Self ! {met, {Checker, First, Second, Alive}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({Checker,
                  {'EXIT', Checker, {ern, fault, <<"message does not match Int">>, <<>>}},
                  <<"5">>, true},
                 ern_waits:wait(met)).

%% report §8.4, §6.5, §12.2: a check stands in front of a foreign process
%% with no adapted address where foreign code calls an Ernest function in
%% a process of its own and the function gives `self()` to foreign code; a
%% bad message foreign code sends there is that process's fault, sent to it
%% as the host's exit signal of a fault's end, its trace empty
bad_message_ends_a_foreign_caller_test() ->
    Self = self(),
    Cause = <<"message does not match Int">>,
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = erlang:self(),
               Foreign = erlang:spawn(
                           fun() ->
                               Exposed = ern_boundary:expose(address_at(int, <<"Int">>),
                                                             ern_rt:self()),
                               EntryProcess ! {checker, Exposed},
                               forwarding(EntryProcess)
                           end),
               MonitorRef = erlang:monitor(process, Foreign),
               receive {checker, Checker} -> Checker ! <<"no Int">> end,
               Self ! {met, ended_or_took(MonitorRef, Foreign)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ended, {ern, fault, Cause, <<>>}}, ern_waits:wait(met)).

%% Target's address as foreign code gave it, at String, adapted to Int and
%% given to foreign code at Int: the check foreign code sends to (report
%% §8.4, §6.5).
adapted_over_foreign(Target) ->
    Held = ern_boundary:value(address_at(string, <<"String">>), Target, <<"bad return">>),
    ern_boundary:expose(address_at(int, <<"Int">>),
                        ern_rt:adapted(Held, fun(Int) -> integer_to_binary(Int) end)).

%% A foreign process, which the runtime did not start, that hands each
%% message it takes to To.
forwarding(To) ->
    receive Message -> To ! {took, Message} end,
    forwarding(To).

%% The end of Foreign, watched by MonitorRef, or the first message it took,
%% whichever comes first; Foreign is ended after either.
ended_or_took(MonitorRef, Foreign) ->
    Met = receive
              {'DOWN', MonitorRef, process, Foreign, ExitReason} -> {ended, ExitReason};
              {took, Taken} -> {took, Taken}
          end,
    exit(Foreign, kill),
    Met.

%% report §6.6, §6.9: a caller the host ends while it waits in a call,
%% killed by foreign code, runs no `after` and keeps its CALL key no
%% longer, so the reaper drops its row of the callees as it learns of the
%% end. A regression test, written after the code: the row stayed until
%% the callee restarted or the launch ended; the peer's side, told by the
%% second note, is ern_peer_tests:host_ended_compute_test/0's
host_ended_caller_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Callee = ern_rt:spawn(fun() -> receive never -> ok end end, <<"Main.main:2">>),
               Caller = ern_rt:spawn(fun() ->
                                         ern_rt:call_forever(Callee, fun(Reply) -> {ask, Reply} end)
                                     end, <<"Main.main:3">>),
               ok = ern_waits:calling(Caller),
               Pending = ets:match_object(ern_callees, {{'_', Caller}, '_'}),
               ok = ern_waits:returned(ern_rt:launch_reaper(), {ern_rt, left_call, [Caller]},
                                       fun() -> exit(Caller, kill) end),
               Left = ets:match_object(ern_callees, {{'_', Caller}, '_'}),
               Self ! {rows, {length(Pending), Left}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({1, []}, ern_waits:wait(rows)).

%% report §12.1, §12.5, §11.2: a line of the toolchain's own is written by
%% the launch's standard error process, which answers once it has taken
%% it, and a line that finds the process stopped, as the end stops it, is
%% written outside. A regression test, written after the code: a line sent
%% between the end's flush and its stop of the process was lost; it does
%% not cover the race itself, which the end's stop in order closes
say_outside_a_stopped_stream_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Outside = fun(Line) -> Self ! {outside, Line} end,
               ok = ern_rt:say(<<"inside\n">>, Outside),
               Stderr = ern_rt:system_process(stderr),
               MonitorRef = erlang:monitor(process, Stderr),
               Stderr ! stop,
               receive {'DOWN', MonitorRef, process, Stderr, _} -> ok end,
               ok = ern_rt:say(<<"late\n">>, Outside)
           end, <<"main">>,
           ern_helpers:quiet(#{stderr => fun(Bytes) -> Self ! {stderr, Bytes} end})),
    ?assertEqual(<<"inside\n">>, ern_waits:wait(stderr)),
    ?assertEqual(<<"late\n">>, ern_waits:wait(outside)),
    %% the run has ended, so all its standard error process wrote is here
    ?assertEqual(none, receive {stderr, Bytes} -> Bytes after 0 -> none end).

%% report §6.9, §8.6: a monitor a process of the runtime's own asked for
%% the process it acts for, as a delivery's wrap asks it, goes with the
%% asker where the asker ends otherwise than it returns, as a delivery
%% the clock ends with its recipient's run is ended: the monitor of a
%% process the runtime did not start is then no source, and the entry
%% process's wait is a deadlock. A regression test, written after the
%% code: such a monitor stood into the recipient's new run; it does not
%% cover the race in which the clock's delivery asks after the reaper has
%% taken the restart, which nothing here orders, nor a delivery that
%% returns before the clock takes it, whose monitor stands
asked_monitor_goes_with_its_asker_test_() ->
    {timeout, 30, fun asked_monitor_goes_with_its_asker/0}.

asked_monitor_goes_with_its_asker() ->
    Outcome = ern_rt:run_main(
                fun() ->
                    EntryProcess = erlang:self(),
                    Foreign = erlang:spawn(fun() -> receive never -> ok end end),
                    Asker = erlang:spawn(fun() ->
                                             ern_rt:acting_for(EntryProcess),
                                             ern_rt:monitor(Foreign, fun(Down) -> Down end),
                                             EntryProcess ! asked,
                                             receive never -> ok end
                                         end),
                    receive asked -> ok end,
                    exit(Asker, kill),
                    ern_waits:forever()
                end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome).

%% report §11.2, §8.6: every fault is reported as it happens, those met
%% before the entry process's end among them however late the reaper
%% learns of them: a chain of processes each waiting on the next in
%% `callForever`, the last dividing by zero, faults whole, each of its
%% faults reported, the entry process's last; report §6.6, Appendix E.21:
%% each cause is the callee's unchanged along the chain, and each report
%% names its own callee's site, and each moment comes no earlier than the
%% one it was carried from.
%%
%% Here the reporter holds the reaper in the first report until the entry
%% process has ended, so that the reaper learns of the others' ends after
%% it; the chain begins once the entry process has made its last spawn,
%% which the reaper answers, so that the reaper is held only where the
%% entry process asks nothing more of it. A regression test, written after
%% the code: the reaper took a fault it learned of after the entry's end
%% for one the program's end caused, and dropped it; and again for the
%% cause carried unchanged, written after that code too; and of the test,
%% whose chain began at its second spawn, so that a fault met before the
%% entry's last spawn was answered held the reaper from that spawn, and the
%% run waited for ever, once in five runs of `make test`
faults_before_the_end_are_reported_test() ->
    Self = self(),
    Zero = zero(),
    Next = fun(Callee) -> fun() -> ern_rt:call_forever(Callee, fun(Reply) -> {ask, Reply} end) end
           end,
    Reporter = fun({'FaultReport', _, Site, Cause, _, _, _, Callee, 'None', Time}, _Peer) ->
                   Site =:= <<"Main.main:3">> andalso held_until_the_entry_ends(),
                   Self ! {reported, {Site, Cause, Callee, Time}}
               end,
    Outcome = ern_rt:run_main(
                fun() ->
                    Faulting = ern_rt:spawn(fun() -> receive {ask, _} -> 1 div Zero end end,
                                            <<"Main.main:3">>),
                    Between = ern_rt:spawn(fun() -> receive go -> (Next(Faulting))() end end,
                                           <<"Main.main:4">>),
                    First = ern_rt:spawn(Next(Between), <<"Main.main:5">>),
                    Between ! go,
                    (Next(First))()
                end, <<"main">>, ern_helpers:quiet(#{faults => Reporter})),
    Cause = <<"division by zero">>,
    ?assertMatch({fault, Cause, _}, Outcome),
    Reported = [ern_waits:wait(reported) || _ <- [c, b, a, main]],
    ?assertEqual([{<<"Main.main:3">>, Cause, 'None'},
                  {<<"Main.main:4">>, Cause, {'Some', {'Faulted', <<"Main.main:3">>}}},
                  {<<"Main.main:5">>, Cause, {'Some', {'Faulted', <<"Main.main:4">>}}},
                  {<<"main">>, Cause, {'Some', {'Faulted', <<"Main.main:5">>}}}],
                 [{Site, Carried, Callee} || {Site, Carried, Callee, _} <- Reported]),
    Times = [Time || {_, _, _, Time} <- Reported],
    ?assert(lists:all(fun erlang:is_integer/1, Times)),
    ?assertEqual(Times, lists:sort(Times)).

%% The reaper held in a fault's report until the entry process has ended.
held_until_the_entry_ends() ->
    MonitorRef = erlang:monitor(process, ern_rt:entry_process()),
    receive {'DOWN', MonitorRef, process, _, _} -> true end.

%% report §5.11: a segment overflow's cause says what did not fit,
%% the value and the segment's width, where the check knows them. A
%% regression test, written after the code: the cause named neither; it
%% does not cover the frame's line, the emitter's
segment_overflow_cause_test() ->
    Cause = fun(Check) -> try Check() catch throw:{ern, fault, Text} -> Text end end,
    ?assertEqual(<<"segment overflow: 300 does not fit 8 bits">>,
                 Cause(fun() -> ern_bits:int(300, 8, unsigned) end)),
    ?assertEqual(<<"segment overflow: -129 does not fit 8 signed bits">>,
                 Cause(fun() -> ern_bits:int(-129, 8, signed) end)),
    ?assertEqual(<<"segment overflow: 1.0e300 does not fit a 32-bit float">>,
                 Cause(fun() -> ern_bits:float(1.0e300, 32) end)),
    ?assertEqual(<<"segment overflow: a 3-byte value does not fit 2 bytes">>,
                 Cause(fun() -> ern_bits:bytes(<<1, 2, 3>>, 16) end)),
    ?assertEqual(<<"segment overflow">>, Cause(fun ern_bits:overflow/0)).

%% report §12.1, §8.6, §11.8: the keys' reader traps exits, and can take its
%% read's end once the run's end has ended the terminal's process and the
%% launch's row has gone; it then tells no runner. Each of its ends, a
%% terminal gone, keys that are not UTF-8 and keys that cannot be read,
%% answers none outside a run, as a signal and a stream of the job's own
%% do. A regression test, written after the code: the reader raised there
%% on the launch's table, which the host reports on standard error. It does
%% not make the race itself, which no test can order.
tellers_outside_a_run_test() ->
    ?assertEqual([none, none, none, none, none],
                 [ern_rt:terminal_gone(), ern_stdin:input_not_utf8(),
                  ern_stdin:input_unreadable(system_limit), ern_rt:signal(sigterm),
                  ern_rt:stream_gone(stdout)]).

%%
%% Programs run as the runner runs them (ern_program)
%%

%% report §6.6: a call ends at once when its callee faults, is killed,
%% returns, or had ended, before it answers: Address.call answers None, and
%% callForever faults the caller with the callee's cause, or says how it
%% ended; a restart ends the calls waiting on the process the same way. A
%% regression test of the rule's first build: a callForever to a dead callee
%% waited for a deadlock, and a call for its time; the cause the callee's
%% alone, the site left to the trace, which this test does not read. Each
%% callee ends once the request has come: it faults, returns, or tells the
%% process that kills it, and waits for nothing more
call_ends_with_callee_test_() ->
    {timeout, 30, fun call_ends_with_callee/0}.

call_ends_with_callee() ->
    Types = "type Msg = Ask(reply : Reply(Int)) | Stop\n"
            "type MainMsg = Died(Down)\n"
            "type KillerMsg = Arrived(Address(Msg))\n",
    Faulty = "fn faulty() : Unit receiving Msg = receive {\n"
             "    Ask(reply = r) -> { fault(\"bad request\"); answer(r, 1) }\n"
             "  | Stop -> Unit\n"
             "}\n",
    Ask = "fn(r) = Ask(reply = r)",
    Forever = fun(Setup) ->
        Types ++ Faulty ++
        "fn returns() : Unit receiving Msg = receive { Ask(reply = _) -> Unit | Stop -> Unit }\n"
        "fn told(killer : Address(KillerMsg)) : Unit receiving Msg = receive {\n"
        "    Ask(reply = _) -> { send(killer, Arrived(self())); receive { Stop -> Unit } }\n"
        "  | Stop -> Unit\n"
        "}\n"
        "fn killer() : Unit receiving KillerMsg = receive { Arrived(callee) ->"
        " kill(Process.fromAddress(callee)) }\n"
        "export fn main() : Unit receiving MainMsg = {\n" ++ Setup ++
        "    Io.println(Int.toString(Address.callForever(s, " ++ Ask ++ ")))\n"
        "}\n"
    end,
    ?assertMatch({{fault, <<"bad request">>, _}, _},
                 ern_program:run(Forever("    let s = spawn(faulty);\n"))),
    ?assertMatch({{fault, <<"callee was killed">>, _}, _},
                 ern_program:run(Forever("    let k = spawn(killer);\n"
                                         "    let s = spawn(fn() = told(k));\n"))),
    ?assertMatch({{fault, <<"callee returned without answering">>, _}, _},
                 ern_program:run(Forever("    let s = spawn(returns);\n"))),
    ?assertMatch({{fault, <<"callee had ended">>, _}, _},
                 ern_program:run(
                     Forever("    let s = spawnMonitored(fn() : Unit receiving Msg = Unit,\n"
                             "        Died);\n"
                             "    receive { Died(_) -> Unit };\n"))),
    ?assertMatch({{fault, <<"bad request">>, _}, _},
                 ern_program:run(
                     Forever("    let limit = RestartLimit(restarts = 5, within = 60000);\n"
                             "    let s = spawn(restarting(limit, faulty));\n"))),
    {ok, Output} = ern_program:run(Types ++ Faulty ++
                                   "export fn main() : Unit receiving MainMsg = {\n"
                                   "    let limit = RestartLimit(restarts = 5, within = 60000);\n"
                                   "    let s = spawn(restarting(limit, faulty));\n"
                                   "    let t = spawn(faulty);\n"
                                   "    let _ = Io.debug(Address.call(s, " ++ Ask ++ ", 60000));\n"
                                   "    let _ = Io.debug(Address.call(t, " ++ Ask ++ ", 60000));\n"
                                   "    Unit\n"
                                   "}\n"),
    ?assertEqual(<<"None\nNone\n">>, Output).

%% report §6.6, §11.2: a call whose address names the caller's own process,
%% `self()` or an address adapted onto it, faults the caller with `callee
%% is the caller` before its request is made, `Address.call` as
%% `Address.callForever` does: neither the request's function nor the
%% address's runs, and the fault's line names the call's own frame and no
%% callee's site. A regression test: `callForever` waited for ever, and
%% `call` for its time, the request left in the caller's own mailbox
call_to_the_caller_faults_test_() ->
    {timeout, 30, fun call_to_the_caller_faults/0}.

call_to_the_caller_faults() ->
    Run = fun(Address, Call) ->
              ern_program:run(
                "type Msg = Ask(reply : Reply(Int)) | Wrapped(Msg)\n"
                "fn ask(r : Reply(Int)) : Msg = { Io.println(\"asked\"); Ask(reply = r) }\n"
                "fn wrapped(m : Msg) : Msg = { Io.println(\"adapted\"); Wrapped(m) }\n"
                "export fn main() : Unit receiving Msg = {\n"
                "    let a = " ++ Address ++ ";\n"
                "    let _ = Io.debug(" ++ Call ++ ");\n"
                "    Unit\n"
                "}\n")
          end,
    Faulted = {{fault, <<"callee is the caller">>, <<"M.main:6\n">>}, <<>>},
    ?assertEqual([Faulted, Faulted, Faulted, Faulted],
                 [Run(Address, Call) || Address <- ["self()", "adapted(self(), wrapped)"],
                                        Call <- ["Address.callForever(a, ask)",
                                                 "Address.call(a, ask, 60000)"]]).

%% report §6.6, Appendix E.17, E.18, E.23: the library's calls of a
%% resource, a listener's accept, a read of a socket, of a running program
%% or of an open file and the close of a socket or of an open file, given
%% an address adapted onto the caller's own process at the resource's
%% message type, fault the caller with `callee is the caller` as a call of
%% it does, before the request is made. A regression test, written with the
%% rule: each waited for ever for an answer the caller could not give, a
%% read past its own time among them; and an open file's close, which
%% compared nothing, ended the caller as a return does
resource_call_to_the_caller_faults_test_() ->
    {timeout, 30, fun resource_call_to_the_caller_faults/0}.

resource_call_to_the_caller_faults() ->
    Run = fun(Call) ->
              ern_program:run(
                "type Msg = Socket(Tcp.SocketMsg) | File(Fs.FileMsg)"
                " | Listener(Tcp.ListenerMsg) | Program(Os.ProgramMsg)\n"
                "export fn main() : Unit receiving Msg = {\n"
                "    let socket = adapted(self(), Socket);\n"
                "    let file = adapted(self(), File);\n"
                "    let listener = adapted(self(), Listener);\n"
                "    let program = adapted(self(), Program);\n"
                "    let _ = Io.debug(" ++ Call ++ ");\n"
                "    Unit\n"
                "}\n")
          end,
    Calls = ["Tcp.accept(listener, 60000)", "Tcp.read(socket, 60000)",
             "Os.read(program, 60000)", "Fs.readAt(file, 0, 1, 60000)", "Tcp.close(socket)",
             "Fs.close(file)"],
    Faulted = [Cause || {{fault, Cause, _}, <<>>} <- [Run(Call) || Call <- Calls]],
    ?assertEqual(lists:duplicate(length(Calls), <<"callee is the caller">>), Faulted).

%% report §6.6, Appendix E.0 shape rule 8, E.17, E.18, E.23: a call of the
%% caller's own faults before a wait given 0 answers `Left(Timeout)`, a
%% call of the library's of a resource among them, so that the mistake is
%% seen whatever the time: `Address.call`, a listener's accept, a read of a
%% socket and of a running program, and an open file's `readAt` and
%% `statOpen`, each given an address adapted onto the caller's own process
%% and 0. Written with the fix, without which `readAt` and `statOpen`
%% answered `Left(Timeout)`
call_to_the_caller_given_no_time_faults_test_() ->
    {timeout, 30, fun call_to_the_caller_given_no_time_faults/0}.

call_to_the_caller_given_no_time_faults() ->
    Run = fun(Call) ->
              ern_program:run(
                "type Msg = Ask(reply : Reply(Int)) | Socket(Tcp.SocketMsg)"
                " | File(Fs.FileMsg) | Listener(Tcp.ListenerMsg) | Program(Os.ProgramMsg)\n"
                "fn ask(r : Reply(Int)) : Msg = Ask(reply = r)\n"
                "export fn main() : Unit receiving Msg = {\n"
                "    let socket = adapted(self(), Socket);\n"
                "    let file = adapted(self(), File);\n"
                "    let listener = adapted(self(), Listener);\n"
                "    let program = adapted(self(), Program);\n"
                "    let _ = Io.debug(" ++ Call ++ ");\n"
                "    Unit\n"
                "}\n")
          end,
    Calls = ["Address.call(self(), ask, 0)", "Tcp.accept(listener, 0)", "Tcp.read(socket, 0)",
             "Os.read(program, 0)", "Fs.readAt(file, 0, 1, 0)", "Fs.statOpen(file, 0)"],
    ?assertEqual([{Call, <<"callee is the caller">>} || Call <- Calls],
                 [{Call, Cause} || Call <- Calls, {{fault, Cause, _}, _} <- [Run(Call)]]).

%% report §6.6, §6.9: a call in a monitor's wrap to the address of the
%% process the wrap delivers to, the one `Process.current()` answers
%% there, faults that process as a fault in the wrap does, met at its
%% receive, before the request is made; a wrap receives nothing, so it
%% holds the address as captured. The wrap runs in a process of the
%% runtime's own, which a comparison with the host's self would take for
%% another, and the recipient would then take the request. Written with the
%% rule
wrap_call_to_its_recipient_faults_test() ->
    ?assertMatch({{fault, <<"callee is the caller">>, _}, <<>>},
                 ern_program:run(
                   "type Msg = Ended(Down) | Ask(reply : Reply(Int))\n"
                   "fn ask(r : Reply(Int)) : Msg = { Io.println(\"asked\"); Ask(reply = r) }\n"
                   "export fn main() : Unit receiving Msg = {\n"
                   "    let me = self();\n"
                   "    let w = spawn(fn() = Unit);\n"
                   "    monitor(Process.fromAddress(w), fn(d) = {\n"
                   "        let _ = Address.callForever(me, ask);\n"
                   "        Ended(d)\n"
                   "    });\n"
                   "    receive {\n"
                   "        Ended(_) -> Io.println(\"ended\")\n"
                   "      | Ask(reply = _) -> Io.println(\"asked of main\")\n"
                   "    }\n"
                   "}\n")).

%% report §6.6, §6.9, §12.2: a callForever on a listener and on an open
%% file that the program closes while the call waits faults its caller
%% with `callee returned without answering`, the callee named by its site,
%% `Tcp.listen` and `Fs.open`, and a monitor of the closed process reads
%% `Returned`. The request is one the resource's own module made, captured
%% through an adapted address's function, and sent again: its reply is the
%% earlier call's, so the call is never answered. The close comes once the
%% call's monitor is made, which the function of the address it is made
%% through tells as the request passes. A regression test: such a caller
%% faulted with `callee was closed`, a cause §6.6 does not give
closed_callee_returned_test() ->
    ern_helpers:tmp("ern_closed_callee_", fun(Dir) ->
        Path = filename:join(Dir, "f"),
        ok = file:write_file(Path, <<"abc">>),
        {ok, Output} = ern_program:run(['M'],
            "type Msg = Listener(Tcp.ListenerMsg) | File(Fs.FileMsg) | Calling | Caller(Down)\n"
            "         | Callee(Down)\n"
            "\n"
            "export fn main() : Unit receiving Msg = {\n"
            "    let keeper = self();\n"
            "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
            "        Right(listener) -> {\n"
            "            let _ = Tcp.port(adapted(listener, fn(request) = {\n"
            "                send(keeper, Listener(request));\n"
            "                request\n"
            "            }));\n"
            "            let request = receive {\n"
            "                Listener(request) -> request\n"
            "            };\n"
            "            calledAsClosed(listener, request, fn() = Tcp.closeListener(listener))\n"
            "        }\n"
            "      | Left(error) -> Io.println(Io.errorText(error))\n"
            "    };\n"
            "    match Fs.open(Path(\"" ++ Path ++ "\"), 1000) {\n"
            "        Right(file) -> {\n"
            "            let _ = Fs.readAt(adapted(file, fn(request) = {\n"
            "                send(keeper, File(request));\n"
            "                request\n"
            "            }), 0, 1, 1000);\n"
            "            let request = receive {\n"
            "                File(request) -> request\n"
            "            };\n"
            "            calledAsClosed(file, request, fn() = Fs.close(file))\n"
            "        }\n"
            "      | Left(error) -> Io.println(Io.errorText(error))\n"
            "    }\n"
            "}\n"
            "\n"
            "// A caller that sends request to callee again, the callee closed by close\n"
            "// as it waits, and how the caller and the callee ended.\n"
            "fn calledAsClosed(callee : Address(m), request : m, close : () -> Unit) : Unit\n"
            "    receiving Msg = {\n"
            "    let keeper = self();\n"
            "    let calling = adapted(callee, fn(message) = {\n"
            "        send(keeper, Calling);\n"
            "        message\n"
            "    });\n"
            "    let caller = spawn(fn() = {\n"
            "        let never : Int = Address.callForever(calling, fn(_) = request);\n"
            "        Io.println(Int.toString(never))\n"
            "    });\n"
            "    monitor(Process.fromAddress(caller), Caller);\n"
            "    monitor(Process.fromAddress(callee), Callee);\n"
            "    receive {\n"
            "        Calling -> Unit\n"
            "    };\n"
            "    close();\n"
            "    receive {\n"
            "        Caller(Down(=reason)) -> Io.println(Io.show(reason))\n"
            "    };\n"
            "    receive {\n"
            "        Callee(Down(=reason, =site)) -> Io.println(Io.show(reason) <> \" \" <> site)\n"
            "    }\n"
            "}\n", #{faults => ern_helpers:reporter()}),
        ?assertEqual(<<"Fault(\"callee returned without answering\")\nReturned Tcp.listen\n"
                       "Fault(\"callee returned without answering\")\nReturned Fs.open\n">>,
                     Output),
        ?assertMatch([{'FaultReport', _, <<"M.calledAsClosed:", _/binary>>,
                       <<"callee returned without answering">>, false, _, _,
                       {'Some', {'Ended', <<"Tcp.listen">>}}, 'None', _},
                      {'FaultReport', _, <<"M.calledAsClosed:", _/binary>>,
                       <<"callee returned without answering">>, false, _, _,
                       {'Some', {'Ended', <<"Fs.open">>}}, 'None', _}],
                     ern_helpers:reported())
    end).

%% report §10: processes are scheduled preemptively, so one that computes
%% for ever does not keep another from running; and Int has arbitrary
%% precision
preemption_and_precision_test() ->
    {ok, Output} = ern_program:run(
        "fn spin(n : Int) : Int = spin(n + 1)\n"
        "fn power(b : Int, e : Int) : Int = if e == 0 then 1 else b * power(b, e - 1)\n"
        "foreign fn running(process : Process) : Foreign.Term = \"ern_waits:running/1\"\n"
        "export fn main() : Unit = {\n"
        "    let w = spawn(fn() = { let _ = spin(0); Unit });\n"
        "    let _ = running(Process.fromAddress(w));\n"
        "    Io.println(Int.toString(power(2, 100)));\n"
        "    kill(Process.fromAddress(w))\n"
        "}\n"),
    ?assertEqual(<<"1267650600228229401496703205376\n">>, Output).

%% report §6.9: kill on a process that has already ended has no effect,
%% and a monitor placed after the end answers Unknown, with no spawn site,
%% since the runtime keeps nothing of an ended process, and names the
%% process still. A regression test, written after the code; it does not
%% cover kill on a system process
kill_dead_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Died(Down)\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let z = List.size([]);\n"
        "    let w = spawn(fn() = { let _ = 1 / z; Unit });\n"
        "    monitor(Process.fromAddress(w), Died);\n"
        "    receive { Died(_) -> Unit };\n"
        "    kill(Process.fromAddress(w));\n"
        "    monitor(Process.fromAddress(w), Died);\n"
        "    receive {\n"
        "        Died(Down(process = p, reason = r, site = s)) ->\n"
        "            Io.println(Io.show(#(p == Process.fromAddress(w), r, s)))\n"
        "    }\n"
        "}\n"),
    ?assertEqual(<<"#(true, Unknown, \"\")\n">>, Output).

%% Appendix E.21, report §6.5, §6.9: `kill` ends a process by its identity: its
%% monitor sees `Killed`, a second kill of the ended process does nothing, and
%% the caller goes on. A regression test, written after the code; the kill of a
%% process of another node is ern_rt_tests' and ern_peer_tests'
kill_by_identity_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Died(Down)\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let w : Address(Int) = spawn(fn() = receive { _ -> Unit });\n"
        "    let p = Process.fromAddress(w);\n"
        "    monitor(p, Died);\n"
        "    kill(p);\n"
        "    let reason = receive { Died(d) -> d.reason };\n"
        "    kill(p);\n"
        "    Io.println(Io.show(#(reason, Process.status(p))))\n"
        "}\n"),
    ?assertEqual(<<"#(Killed, None)\n">>, Output).

%% report §6.6, §6.3: a callee whose function returns without answering,
%% with a fault standing, faults its callForever's caller with its own
%% cause, not `callee returned without answering`. The fault is one in an
%% adapted address's function (§6.5), applied in the sender, which stands in
%% the callee's mailbox once its `send` returns
call_forever_carries_a_standing_fault_test() ->
    ?assertMatch({{fault, <<"standing">>, _}, _},
                 ern_program:run(['M'],
                     "type Msg = Ask(reply : Reply(Int))\n"
                     "fn callee() : Unit receiving Msg = receive {\n"
                     "    Ask(reply = _) ->\n"
                     "        send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1)\n"
                     "}\n"
                     "export fn main() : Unit = {\n"
                     "    let c = spawn(callee);\n"
                     "    let n = Address.callForever(c, fn(r) = Ask(reply = r));\n"
                     "    Io.println(Int.toString(n))\n"
                     "}\n", #{stderr => fun(_) -> ok end})).

%% report §6.3, Appendix E.21: of two faults that stand as a process's
%% function returns, the first that stands is met, and the process ends
%% with its cause; while they stand, both count in the process's `queued`.
%% Each is one in an adapted address's function (§6.5), applied in the
%% sender, so that each stands once its `send` returns, in the order sent
first_standing_fault_met_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Go\n"
        "type MainMsg = Ended(Down)\n"
        "fn worker() : Unit receiving Msg = {\n"
        "    send(adapted(self(), fn(n : Int) = fault(\"first\")), 1);\n"
        "    send(adapted(self(), fn(n : Int) = fault(\"second\")), 2);\n"
        "    match Process.status(Process.current()) {\n"
        "        Some(status) -> Io.println(Int.toString(status.queued))\n"
        "      | None -> Unit\n"
        "    }\n"
        "}\n"
        "export fn main() : Unit receiving MainMsg = {\n"
        "    let _ = spawnMonitored(worker, Ended);\n"
        "    receive { Ended(Down(=reason)) -> Io.println(Io.show(reason)) }\n"
        "}\n", #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"2\nFault(\"first\")\n">>, Output).

%% Appendix E.21, report §6.3, §6.9, §7.3: a fault in a monitor's wrap that
%% stands as its process's function returns is met there, and its report
%% carries the wrap's frame and the moment the fault arose, before the
%% process read the clock once the fault stood. The process receives
%% nothing, waits for the fault in a wait of the test's
%% (ern_waits:standing/1), and returns once the clock has moved past what
%% it read
wrap_fault_met_at_a_return_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Heard(Process.FaultReport) | Read(Int)\n"
        "foreign fn standing(count : Int) : Unit = \"ern_waits:standing/1\"\n"
        "fn worker(main : Address(Msg)) : Unit = {\n"
        "    let other = spawn(fn() = Unit);\n"
        "    monitor(Process.fromAddress(other), fn(_) = fault(\"the wrap faulted\"));\n"
        "    standing(1);\n"
        "    send(main, Read(Clock.now()));\n"
        "    Clock.sleep(1)\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    Process.subscribeFaults(Heard);\n"
        "    let me = self();\n"
        "    let _ = spawn(fn() = worker(me));\n"
        "    let read = receive { Read(t) -> t };\n"
        "    receive {\n"
        "        Heard(report) ->\n"
        "            Io.println(report.cause <> \"\\n\" <> report.trace <> \"\\n\"\n"
        "                       <> Io.show(report.time <= read))\n"
        "    }\n"
        "}\n", #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"the wrap faulted\nM.worker:5\n\ntrue\n">>, Output).
