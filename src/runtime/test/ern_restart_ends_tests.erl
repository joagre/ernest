%% Report §6.9, Appendix E.17, E.18, E.23: a restart ends each listener,
%% socket, running program and open file its process opened during the run
%% that ends and has given to no other process, and the new run begins
%% once the process of each has ended.
-module(ern_restart_ends_tests).

-include_lib("eunit/include/eunit.hrl").

%% The restarts of a test that runs many, a listener's over TCP and over
%% TLS, and those of a socket, an open file and a running program at once.
-define(LISTEN_ROUNDS, 300).
-define(TLS_LISTEN_ROUNDS, 30).
-define(KIND_ROUNDS, 30).

%% Report Appendix E.18, E.23: the milliseconds within which a restart that
%% kills a resource holding something back has begun its new run: half the
%% shortest wait of the host's a restart that waited for it would take, a
%% socket's closer's 5 seconds with nothing taken and a handshake's 5
%% seconds for the far end's alert, and a program's input held without end.
-define(PROMPT, 2500).

%% Report Appendix E.18, E.23: the bytes of a write that a far end that
%% takes nothing, or a program that reads nothing, holds back, and the
%% milliseconds the write is given, a hundred, past which it answers
%% `Left(Timeout)` with its bytes held.
-define(BIG, (64 bsl 20)).
-define(HELD, 100).

%% report §6.9, Appendix E.18: a listener a restarting process opens in its
%% run is closed by the restart before the new run begins, its host socket
%% closed: the new run's listen on the same port answers `Right` at each of
%% many restarts, over TCP and over TLS; an accept another process waits in
%% on the old listener answers `Left(Closed)`, and the listener's monitor is
%% told `Returned`, as at `Tcp.closeListener`; and at the new run's first
%% line the old listener has ended and `Process.owned` lists nothing. A
%% regression test: before the rule, the old listener lived on through the
%% restart
listener_closed_at_each_restart_test_() ->
    [{timeout, 120,
      fun() ->
          ?assertEqual(lists:duplicate(Rounds, {[], [], 'Right', {'Left', 'Closed'}, 'Returned'}),
                       listened_again(Kind, Rounds))
      end}
     || {Kind, Rounds} <- [{tcp, ?LISTEN_ROUNDS}, {tls, ?TLS_LISTEN_ROUNDS}]].

%% Each restart's round of a process that listens on one port in each run,
%% over Kind: what `Process.owned` listed at the new run's first line, what
%% of the old run lived then, whether the new run's listen answered, what
%% the accept waiting on the old listener answered, and how the old
%% listener ended for its monitor.
listened_again(Kind, Rounds) ->
    Self = self(),
    Keys = keys(Kind),
    ok = ern_rt:run_main(
           fun() ->
               Listen = listening(Keys),
               Port = free_port(),
               Pid = restarted_runs(fun() -> [Listen(Port)] end),
               First = ern_waits:wait(run),
               Self ! {rounds, listened_rounds(Pid, First, tcp(acceptForever), Rounds)},
               ern_rt:kill(Pid)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(rounds).

listened_rounds(_, _, _, 0) ->
    [];
listened_rounds(Pid, {Pid, _, _, _, [{'Right', Listener}]}, AcceptForever, Left) ->
    EntryProcess = self(),
    Acceptor = ern_rt:spawn(fun() -> EntryProcess ! {accepted, AcceptForever(Listener)} end,
                            <<"acceptor">>),
    ok = ern_waits:calling(ern_rt:process_of(Acceptor)),
    ern_rt:monitor(ern_rt:process_of(Listener), fun(Down) -> {listener, Down} end),
    true = ern_rt:ask_restart(Pid),
    {Pid, _, Owned, Living, [Listened]} = Next = ern_waits:wait(run),
    {'Down', _, Reason, _} = ern_waits:wait(listener),
    [{Owned, Living, ern_helpers:side(Listened), ern_waits:wait(accepted), Reason}
     | listened_rounds(Pid, Next, AcceptForever, Left - 1)];
listened_rounds(_, Refused, _, _) ->
    [Refused].

%% report §6.9, Appendix E.17, E.18, E.23: a socket, an open file and a
%% running program a restarting process opens in its run are killed by the
%% restart, each monitor told `Killed`, and have ended before the new run
%% begins: at the new run's first line none lives and `Process.owned` lists
%% nothing, at each of many restarts. A regression test: before the rule,
%% each lived on, owned by the process, with no address that reached it
opened_killed_at_each_restart_test_() ->
    {timeout, 120, fun opened_killed_at_each_restart/0}.

opened_killed_at_each_restart() ->
    {FarEnd, FarPort} = far_end(),
    Self = self(),
    ern_helpers:tmp("ern_restart_ends_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   Connect = tcp(connect),
                   Open = fs(open),
                   Start = os(start),
                   Sleeping = sleeping(),
                   Run = fun() ->
                             [Connect(<<"127.0.0.1">>, FarPort, 5000), Open(in(Dir, "f"), 5000),
                              Start(Sleeping)]
                         end,
                   Pid = restarted_runs(Run),
                   First = ern_waits:wait(run),
                   Self ! {rounds, killed_rounds(Pid, First, ?KIND_ROUNDS)},
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet())
    end),
    ok = gen_tcp:close(FarEnd),
    ?assertEqual(lists:duplicate(?KIND_ROUNDS, {[], [], ['Killed', 'Killed', 'Killed']}),
                 ern_waits:wait(rounds)).

%% Each restart's round: what `Process.owned` listed at the new run's first
%% line, what of the old run lived then, and how each of the old run's
%% resources ended for its monitor.
killed_rounds(_, _, 0) ->
    [];
killed_rounds(Pid, {Pid, _, _, _, Opened}, Left) ->
    Pids = opened(Opened),
    lists:foreach(fun(Resource) -> ern_rt:monitor(Resource, fun(Down) -> {ended, Down} end) end,
                  Pids),
    true = ern_rt:ask_restart(Pid),
    {Pid, _, Owned, Living, _} = Next = ern_waits:wait(run),
    Reasons = [Reason || _ <- Pids, {'Down', _, Reason, _} <- [ern_waits:wait(ended)]],
    [{Owned, Living, lists:sort(Reasons)} | killed_rounds(Pid, Next, Left - 1)].

%% report §6.9, Appendix E.17, E.18, E.23: a restart is held up by none of
%% the resources it kills, whose processes end at once: a socket holding
%% bytes its far end does not take, which its closer sends on after; a
%% socket over TLS whose handshake waits on the far end; a running program
%% that reads none of its input, held at the host's port; and an open file.
%% Each case's state is asked of the run that opens it, and the new run
%% begins within ?PROMPT milliseconds of the ask, `Process.owned` empty at
%% its first line and the old resource ended. Written with the rule that a
%% restart waits for each
restart_held_up_by_none_test_() ->
    [{timeout, 60, fun() -> ?assertEqual({Case, true, [], []}, held_up_by_none(Case)) end}
     || Case <- [unsent, shaking, unread_input, open_file]].

%% The case, whether the new run began in time, what `Process.owned`
%% listed at its first line, and what of the old run lived then. A case
%% whose run did not reach its state answers what it met instead.
held_up_by_none(Case) ->
    {ok, FarEnd} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(FarEnd),
    Self = self(),
    Keys = keys(Case),
    Answer = ern_helpers:tmp("ern_restart_held_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   Pid = restarted_runs(held(Case, Keys, FarPort, Dir)),
                   case ern_waits:wait(run) of
                       {Pid, _, _, _, [{'Right', _}]} ->
                           Since = erlang:monotonic_time(millisecond),
                           true = ern_rt:ask_restart(Pid),
                           {Pid, Began, Owned, Living, _} = ern_waits:wait(run),
                           Self ! {held, {Case, Began - Since < ?PROMPT, Owned, Living}};
                       {Pid, _, _, _, Met} ->
                           Self ! {held, {Case, Met}}
                   end,
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet()),
        ern_waits:wait(held)
    end),
    ok = gen_tcp:close(FarEnd),
    Answer.

%% The run of Case, which opens its resource and brings it to the state,
%% answering the resource, or what it met where the state was not reached.
held(unsent, _, FarPort, _) ->
    Connect = tcp(connect),
    Write = tcp(write),
    fun() ->
        {'Right', Socket} = Connect(<<"127.0.0.1">>, FarPort, 5000),
        %% the first write's bytes are held by the host, which takes them,
        %% and the second's by the writer, which the host holds at the port
        Big = binary:copy(<<0>>, ?BIG),
        case {Write(Socket, Big, ?HELD), Write(Socket, Big, ?HELD)} of
            {_, {'Left', 'Timeout'}} -> [{'Right', Socket}];
            Written -> [Written]
        end
    end;
held(shaking, Keys, _, _) ->
    Listen = listening(Keys),
    Port = tcp(port),
    AcceptForever = tcp(acceptForever),
    Read = tcp(read),
    fun() ->
        {'Right', Listener} = Listen(0),
        {'Right', ListenerPort} = Port(Listener),
        %% a client that connects and sends nothing, so that the handshake
        %% the first read begins waits on it, until the connection closes
        _ = erlang:spawn(fun() ->
                             {ok, Client} = gen_tcp:connect({127, 0, 0, 1}, ListenerPort,
                                                            [{active, false}]),
                             _ = gen_tcp:recv(Client, 0)
                         end),
        {'Right', Socket} = AcceptForever(Listener),
        case Read(Socket, ?HELD) of
            {'Left', 'Timeout'} -> [{'Right', Socket}];
            Other -> [Other]
        end
    end;
held(unread_input, _, _, _) ->
    Start = os(start),
    Write = os(write),
    Sleeping = sleeping(),
    fun() ->
        {'Right', Program} = Start(Sleeping),
        case Write(Program, binary:copy(<<0>>, ?BIG), ?HELD) of
            {'Left', 'Timeout'} -> [{'Right', Program}];
            Written -> [Written]
        end
    end;
held(open_file, _, _, Dir) ->
    Open = fs(open),
    fun() -> [Open(in(Dir, "f"), 5000)] end.

%% report §6.9, Appendix E.17: what a process opened before it entered its
%% restarting function lives on through its restarts, and each new run
%% reads it, while what the old run opened has ended: at the first line of
%% each run `Process.owned` lists the earlier open file alone
opened_before_lives_on_test() ->
    Self = self(),
    ern_helpers:tmp("ern_restart_before_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Open = fs(open),
                   ReadAt = fs(readAt),
                   Opener = fun() ->
                                {'Right', Before} = Open(in(Dir, "f"), 5000),
                                Run = fun() ->
                                          Owned = ern_rt:owned(erlang:self()),
                                          Living = [Pid || Pid <- opened_before(),
                                                           erlang:is_process_alive(Pid)],
                                          Read = ReadAt(Before, 0, 9, 1000),
                                          {'Right', File} = Open(in(Dir, "f"), 5000),
                                          put(opened, [ern_rt:process_of(File)]),
                                          EntryProcess ! {run, {Owned, Living, Read}},
                                          ern_rt:sleep(600000)
                                      end,
                                EntryProcess ! {before, ern_rt:process_of(Before)},
                                (ern_rt:restarting('Unlimited', Run))()
                            end,
                   Pid = ern_rt:process_of(ern_rt:spawn(Opener, <<"opener">>)),
                   Before = ern_waits:wait(before),
                   Runs = [begin
                               Run = ern_waits:wait(run),
                               true = ern_rt:ask_restart(Pid),
                               Run
                           end || _ <- lists:seq(1, 3)],
                   Self ! {runs, {Runs, ern_waits:wait(run), Before}},
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet())
    end),
    {Runs, Last, Before} = ern_waits:wait(runs),
    ?assertEqual(lists:duplicate(4, {[Before], [], {'Right', <<"abc">>}}), Runs ++ [Last]).

%% report §6.9, Appendix E.17, E.18, E.23: what a process opened before it
%% entered its restarting function stands at the restart, though the
%% resource's process has run nothing since its open answered: an open
%% file and a listener, each held from before the open answered until the
%% run has begun, and a running program, which answers its start itself
%% and is held from its answer, and `Process.owned` lists it at the first
%% line of the first run and of the second. A regression test: the
%% resource wrote the moment it opened once it ran again, after its open
%% had answered, and the restart read it as the run's
opened_before_lives_on_though_held_test_() ->
    [fun() -> ?assertEqual({Kind, [true, true, true]}, held_before_the_run(Kind)) end
     || Kind <- [open_file, listener]]
        ++ [fun() -> ?assertEqual([true, true, true], started_before_the_run()) end].

%% The resource of Kind a process opens before its restarting function, and
%% whether `Process.owned` listed it at the first line of the first run and
%% of the second, and whether it lived then. The runtime's reaper is held
%% while the open's worker records the resource, so that the resource
%% waits to be let go on, and is held itself then.
held_before_the_run(Kind) ->
    Self = self(),
    ern_helpers:tmp("ern_restart_held_before_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   {System, Open} = open_of(Kind, Dir),
                   Run = fun() ->
                             EntryProcess ! {run, ern_rt:owned(erlang:self())},
                             receive fault -> ern_rt:fault(<<"the run">>) end
                         end,
                   Opener = fun() ->
                                receive open -> {'Right', _} = Open() end,
                                (ern_rt:restarting('Unlimited', Run))()
                            end,
                   Pid = ern_rt:process_of(ern_rt:spawn(Opener, <<"opener">>)),
                   Reaper = ern_rt:launch_reaper(),
                   1 = erlang:trace(System, true, [procs]),
                   true = erlang:suspend_process(Reaper),
                   Resource =
                       try
                           Pid ! open,
                           Worker = receive {trace, System, spawn, Spawned, _} -> Spawned end,
                           ok = ern_waits:until(Worker, fun() -> ern_rt:owned(Pid) =/= [] end),
                           [Opened] = ern_rt:owned(Pid),
                           true = erlang:suspend_process(Opened),
                           Opened
                       after
                           erlang:resume_process(Reaper)
                       end,
                   erlang:trace(System, false, [procs]),
                   ern_waits:flushed(System),
                   First = ern_waits:wait(run),
                   true = erlang:resume_process(Resource),
                   Pid ! fault,
                   Second = ern_waits:wait(run),
                   Self ! {held, [First =:= [Resource], Second =:= [Resource],
                                  erlang:is_process_alive(Resource)]},
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()}))
    end),
    {Kind, ern_waits:wait(held)}.

%% A running program a process starts before its restarting function, and
%% whether `Process.owned` listed it at the first line of the first run and
%% of the second, and whether it lived then. The program's process is held
%% from its answer to the start until the run has begun.
started_before_the_run() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Start = os(start),
               Sleeping = sleeping(),
               Run = fun() ->
                         EntryProcess ! {run, ern_rt:owned(erlang:self())},
                         receive fault -> ern_rt:fault(<<"the run">>) end
                     end,
               Opener = fun() ->
                            {'Right', Program} = Start(Sleeping),
                            EntryProcess ! {started, ern_rt:process_of(Program)},
                            receive held -> ok end,
                            (ern_rt:restarting('Unlimited', Run))()
                        end,
               Pid = ern_rt:process_of(ern_rt:spawn(Opener, <<"opener">>)),
               Started = ern_waits:wait(started),
               true = erlang:suspend_process(Started),
               Pid ! held,
               First = ern_waits:wait(run),
               true = erlang:resume_process(Started),
               Pid ! fault,
               Second = ern_waits:wait(run),
               Self ! {held, [First =:= [Started], Second =:= [Started],
                              erlang:is_process_alive(Started)]},
               ern_rt:kill(Pid)
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ern_waits:wait(held).

%% The system process that opens a resource of Kind, and the open, of a
%% file in Dir or of a listener on the loopback.
open_of(open_file, Dir) ->
    Open = fs(open),
    {ern_rt:system_process(fs), fun() -> Open(in(Dir, "f"), 5000) end};
open_of(listener, _) ->
    Listen = tcp(listen),
    {ern_rt:system_process(tcp), fun() -> Listen(<<"127.0.0.1">>, 0) end}.


%% report §6.9, Appendix E.18, E.23: a restart ends what the old run opened
%% and has given to no other process. A socket the run gave to another
%% process lives on, that process its owner; a socket another process gave
%% the process lives on, and the new run writes to it; and a socket and a
%% running program the run gave to the process itself, a give that changes
%% nothing, are killed. Each give is taken before the restart, a request
%% made after it by the giver answered first. At the new run's first line
%% `Process.owned` lists the socket it was given alone
given_lives_on_test() ->
    {FarEnd, FarPort} = far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Connect = tcp(connect),
               Give = tcp(give),
               Remote = tcp(remote),
               Write = tcp(write),
               Start = os(start),
               GiveProgram = os(give),
               ReadProgram = os(read),
               Sleeping = sleeping(),
               Holder = ern_rt:spawn(fun() ->
                                         EntryProcess ! {holder, Connect(<<"127.0.0.1">>, FarPort,
                                                                         5000)},
                                         ern_rt:sleep(600000)
                                     end, <<"holder">>),
               HolderPid = ern_rt:process_of(Holder),
               {'Right', FromHolder} = ern_waits:wait(holder),
               Run = fun() ->
                             Current = erlang:self(),
                             Owned = ern_rt:owned(Current),
                             case get(given) of
                                 undefined ->
                                     {'Right', Away} = Connect(<<"127.0.0.1">>, FarPort, 5000),
                                     {'Right', Kept} = Connect(<<"127.0.0.1">>, FarPort, 5000),
                                     {'Right', Program} = Start(Sleeping),
                                     Give(Away, HolderPid),
                                     Give(Kept, Current),
                                     GiveProgram(Program, Current),
                                     {_, _, _} = {Remote(Away), Remote(Kept),
                                                  ReadProgram(Program, 0)},
                                     put(given, true),
                                     EntryProcess ! {first, {Away, Kept, Program}};
                                 true ->
                                     EntryProcess ! {again, {Owned, Write(FromHolder, <<"x">>,
                                                                          5000)}}
                             end,
                             ern_rt:sleep(600000)
                     end,
               Pid = ern_rt:process_of(ern_rt:spawn(ern_rt:restarting('Unlimited', Run),
                                                    <<"restarting">>)),
               {Away, Kept, Program} = ern_waits:wait(first),
               Give(FromHolder, Pid),
               _ = Remote(FromHolder),
               [AwayPid, KeptPid, ProgramPid, FromHolderPid] =
                   [ern_rt:process_of(Address) || Address <- [Away, Kept, Program, FromHolder]],
               Held = {ern_rt:owned(HolderPid), lists:sort(ern_rt:owned(Pid))},
               true = ern_rt:ask_restart(Pid),
               {Owned, Written} = ern_waits:wait(again),
               Self ! {given, {Held =:= {[AwayPid], lists:sort([KeptPid, ProgramPid,
                                                                  FromHolderPid])},
                               Owned =:= [FromHolderPid], Written,
                               [erlang:is_process_alive(Resource)
                                || Resource <- [AwayPid, FromHolderPid, KeptPid, ProgramPid]],
                               ern_rt:owned(HolderPid) =:= [AwayPid]}},
               ern_rt:kill(Pid),
               ern_rt:kill(Holder)
           end, <<"main">>, ern_helpers:quiet()),
    ok = gen_tcp:close(FarEnd),
    ?assertEqual({true, true, {'Right', 'Unit'}, [true, true, false, false], true},
                 ern_waits:wait(given)).

%% report §6.9, Appendix E.18, E.23: a give the old run made is taken
%% before the restart decides what the run opened: a socket and a running
%% program the run gave to another process just before it faulted live on,
%% owned by that process, though neither had taken the give when the
%% restart read what the run opened. Each is held by the host from before
%% the give until the restart watches it, so that the give waits in its
%% mailbox then. A regression test: the restart read the runtime's rows,
%% which the give had not yet changed, and killed both
given_just_before_a_fault_lives_on_test() ->
    {FarEnd, FarPort} = far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Connect = tcp(connect),
               Give = tcp(give),
               Start = os(start),
               GiveProgram = os(give),
               Sleeping = sleeping(),
               Holder = ern_rt:spawn(fun() -> ern_rt:sleep(600000) end, <<"holder">>),
               HolderPid = ern_rt:process_of(Holder),
               Run = fun() ->
                             case get(opened) of
                                 undefined ->
                                     {'Right', Socket} = Connect(<<"127.0.0.1">>, FarPort, 5000),
                                     {'Right', Program} = Start(Sleeping),
                                     put(opened, true),
                                     EntryProcess ! {opened, {Socket, Program}},
                                     receive give -> ok end,
                                     Give(Socket, HolderPid),
                                     GiveProgram(Program, HolderPid),
                                     ern_rt:fault(<<"after the give">>);
                                 true ->
                                     EntryProcess ! {again, ern_rt:owned(erlang:self())},
                                     ern_rt:sleep(600000)
                             end
                     end,
               Pid = ern_rt:process_of(ern_rt:spawn(ern_rt:restarting('Unlimited', Run),
                                                    <<"restarting">>)),
               {Socket, Program} = ern_waits:wait(opened),
               Resources = [ern_rt:process_of(Socket), ern_rt:process_of(Program)],
               [true = erlang:suspend_process(Resource) || Resource <- Resources],
               Asked = try
                           Pid ! give,
                           ern_waits:until(Pid, fun() -> watches_all(Pid, Resources) end)
                       after
                           [erlang:resume_process(Resource) || Resource <- Resources]
                       end,
               Owned = ern_waits:wait(again),
               Self ! {given, {Asked, Owned,
                               [erlang:is_process_alive(Resource) || Resource <- Resources],
                               lists:sort(ern_rt:owned(HolderPid)) =:= lists:sort(Resources)}},
               ern_rt:kill(Pid),
               ern_rt:kill(Holder)
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ok = gen_tcp:close(FarEnd),
    ?assertEqual({ok, [], [true, true], true}, ern_waits:wait(given)).

%% report §6.9, Appendix E.17: restarting functions nested: the inner
%% one's restart ends what was opened since its run began and leaves what
%% the function around it opened before, and the outer one's restart ends
%% that and what the inner run opened too. The inner run restarts at a
%% fault, the outer at an ask, which goes to a process's outermost
%% restarting function. Each run tells what `Process.owned` listed at its
%% first line and what of the earlier runs lived then
nested_restarts_test() ->
    Self = self(),
    ern_helpers:tmp("ern_restart_nested_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Open = fs(open),
                   Opened = fun(Key) ->
                                {'Right', File} = Open(in(Dir, "f"), 5000),
                                put(Key, ern_rt:process_of(File))
                            end,
                   Inner = fun() ->
                               Told = {ern_rt:owned(erlang:self()), living([outer, inner])},
                               _ = Opened(inner),
                               EntryProcess ! {inner, Told},
                               receive
                                   '$ern_restart' -> ern_rt:restart_now();
                                   fault -> ern_rt:fault(<<"inner">>)
                               end
                           end,
                   Outer = fun() ->
                               Told = {ern_rt:owned(erlang:self()), living([outer, inner])},
                               _ = Opened(outer),
                               EntryProcess ! {outer, Told},
                               (ern_rt:restarting('Unlimited', Inner))()
                           end,
                   Pid = ern_rt:process_of(ern_rt:spawn(ern_rt:restarting('Unlimited', Outer),
                                                        <<"nested">>)),
                   First = ern_waits:wait(outer),
                   FirstInner = ern_waits:wait(inner),
                   OuterFile = opened_of(Pid, outer),
                   Pid ! fault,
                   SecondInner = ern_waits:wait(inner),
                   true = ern_rt:ask_restart(Pid),
                   Second = ern_waits:wait(outer),
                   Self ! {nested, {[First, FirstInner, SecondInner, Second], OuterFile}},
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()}))
    end),
    {Told, OuterFile} = ern_waits:wait(nested),
    ?assertEqual([{[], []}, {[OuterFile], [OuterFile]}, {[OuterFile], [OuterFile]}, {[], []}],
                 Told).

%% report §6.9, Appendix E.22, E.18: a restart a supervisor asks of its
%% child ends what the child's run opened as a fault's restart does: the
%% child, restarted at its sibling's fault under `OneForAll`, listens on the
%% same port again in its new run, at whose first line `Process.owned`
%% lists nothing and the old run's listener, socket and open file have
%% ended
supervisor_restart_ends_what_the_run_opened_test() ->
    {FarEnd, FarPort} = far_end(),
    Self = self(),
    ern_helpers:tmp("ern_restart_supervised_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Listen = tcp(listen),
                   Connect = tcp(connect),
                   Open = fs(open),
                   Port = free_port(),
                   Child = fun() ->
                               Owned = ern_rt:owned(erlang:self()),
                               Living = [Pid || Pid <- opened_before(),
                                                erlang:is_process_alive(Pid)],
                               Opened = [Listen(<<"127.0.0.1">>, Port),
                                         Connect(<<"127.0.0.1">>, FarPort, 5000),
                                         Open(in(Dir, "f"), 5000)],
                               put(opened, opened(Opened)),
                               EntryProcess ! {run, {Owned, Living,
                                                     [ern_helpers:side(Answer)
                                                      || Answer <- Opened]}},
                               ern_rt:sleep(600000)
                           end,
                   {Address, Fault} = ern_helpers:supervised(Child),
                   First = ern_waits:wait(run),
                   Fault(),
                   Second = ern_waits:wait(run),
                   Self ! {supervised, [First, Second]},
                   ern_rt:kill(Address)
               end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()}))
    end),
    ok = gen_tcp:close(FarEnd),
    ?assertEqual(lists:duplicate(2, {[], [], ['Right', 'Right', 'Right']}),
                 ern_waits:wait(supervised)).

%% report §6.9, Appendix E.17: what decides is the moment a resource
%% opens: an open file the old run asked for that opens after the restart
%% is the new run's, which the restart left, and the restart that ends the
%% new run kills it. The file system's process is held while the old run
%% waits in its open, which the restart's ask ends, and let go once the new
%% run has begun
opened_after_the_restart_is_the_new_runs_test() ->
    Self = self(),
    ern_helpers:tmp("ern_restart_late_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Open = fs(open),
                   Fs = ern_rt:system_process(fs),
                   Run = fun() ->
                             EntryProcess ! {run, ern_rt:owned(erlang:self())},
                             case get(asked) of
                                 undefined -> put(asked, true), Open(in(Dir, "f"), 60000);
                                 _ -> ok
                             end,
                             ern_rt:sleep(600000)
                         end,
                   1 = erlang:trace(Fs, true, [procs]),
                   true = erlang:suspend_process(Fs),
                   {Pid, Second} =
                       try
                           Restarting = ern_rt:spawn(ern_rt:restarting('Unlimited', Run),
                                                     <<"restarting">>),
                           Spawned = ern_rt:process_of(Restarting),
                           [] = ern_waits:wait(run),
                           ok = ern_waits:calling(Spawned),
                           true = ern_rt:ask_restart(Spawned),
                           {Spawned, ern_waits:wait(run)}
                       after
                           erlang:resume_process(Fs)
                       end,
                   Worker = receive {trace, Fs, spawn, Child, _} -> Child end,
                   erlang:trace(Fs, false, [procs]),
                   ern_waits:flushed(Fs),
                   WorkerRef = erlang:monitor(process, Worker),
                   receive {'DOWN', WorkerRef, process, _, _} -> ok end,
                   [File] = ern_rt:owned(Pid),
                   true = ern_rt:ask_restart(Pid),
                   Third = ern_waits:wait(run),
                   Self ! {late, {Second, Third, erlang:is_process_alive(File)}},
                   ern_rt:kill(Pid)
               end, <<"main">>, ern_helpers:quiet())
    end),
    ?assertEqual({[], [], false}, ern_waits:wait(late)).

%%
%% Helpers
%%

%% A process of the run's that runs Run at each of its runs, in
%% `restarting(Unlimited, ...)`, each run telling the entry process its
%% process, the millisecond of its first line, what `Process.owned` listed
%% of it there, what the run before opened that lived then, and what Run
%% answered, a list of answers of the library's opens, and then sleeping
%% until asked to restart. What a run opened is kept in the process's dictionary, which a
%% restart leaves, for the next run to read.
restarted_runs(Run) ->
    EntryProcess = self(),
    Runs = fun() ->
               Began = erlang:monotonic_time(millisecond),
               Current = erlang:self(),
               Owned = ern_rt:owned(Current),
               Living = [Pid || Pid <- opened_before(), erlang:is_process_alive(Pid)],
               Answers = Run(),
               put(opened, opened(Answers)),
               EntryProcess ! {run, {Current, Began, Owned, Living, Answers}},
               ern_rt:sleep(600000)
           end,
    ern_rt:process_of(ern_rt:spawn(ern_rt:restarting('Unlimited', Runs), <<"restarting">>)).

%% What the run before opened, as it kept it (restarted_runs/1).
opened_before() ->
    case get(opened) of
        undefined -> [];
        Pids -> Pids
    end.

%% The processes the answers of the library's opens name.
opened(Answers) ->
    [ern_rt:process_of(Address) || {'Right', Address} <- Answers].

%% Of the resources the calling process kept under Keys, those that live.
living(Keys) ->
    [Pid || Key <- Keys, Pid <- [get(Key)], is_pid(Pid), erlang:is_process_alive(Pid)].

%% Whether Pid monitors each of Watched.
watches_all(Pid, Watched) ->
    {monitors, Monitors} = erlang:process_info(Pid, monitors),
    lists:all(fun(Process) -> lists:member({process, Process}, Monitors) end, Watched).

%% What Pid keeps under Key in its dictionary.
opened_of(Pid, Key) ->
    {_, Value} = erlang:process_info(Pid, {dictionary, Key}),
    Value.

%% A far end on the loopback that accepts every connection and holds it,
%% reading nothing, until its listening socket, answered with its port, is
%% closed.
far_end() ->
    {ok, FarEnd} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(FarEnd),
    Acceptor = erlang:spawn(fun() -> accepting(FarEnd) end),
    ok = gen_tcp:controlling_process(FarEnd, Acceptor),
    {FarEnd, FarPort}.

accepting(FarEnd) ->
    case gen_tcp:accept(FarEnd) of
        {ok, _} -> accepting(FarEnd);
        {error, _} -> ok
    end.

%% A port no listener holds: one the host gave a listener, closed.
free_port() ->
    {'Right', Listener} = (tcp(listen))(<<"127.0.0.1">>, 0),
    {'Right', Port} = (tcp(port))(Listener),
    'Unit' = (tcp(closeListener))(Listener),
    Port.

%% `Tcp.listen` on the loopback, or `Tcp.listenTls` with Keys.
listening(none) ->
    Listen = tcp(listen),
    fun(Port) -> Listen(<<"127.0.0.1">>, Port) end;
listening({Certificate, Key}) ->
    ListenTls = tcp(listenTls),
    fun(Port) -> ListenTls(<<"127.0.0.1">>, Port, path(Certificate), path(Key)) end.

%% A server's certificate and key for a case over TLS, and none for any
%% other.
keys(Case) when Case =:= shaking; Case =:= tls ->
    #{server := Keys} = ern_tcp_tests:pki(),
    Keys;
keys(_) ->
    none.

%% A program that runs until it is killed and reads none of its input.
sleeping() ->
    (os(command))(<<"sleep">>, [<<"1000">>]).

tcp(Name) ->
    ern_named:function('ern@tcp', Name).

fs(Name) ->
    ern_named:function('ern@fs', Name).

os(Name) ->
    ern_named:function('ern@os', Name).

%% The Path of Name under Dir.
in(Dir, Name) ->
    path(filename:join(Dir, Name)).

path(File) ->
    {'Path', unicode:characters_to_binary(File)}.
