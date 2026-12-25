%% Report Appendix E.18: the processes behind a listener and a socket.
-module(ern_tcp_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("public_key/include/public_key.hrl").

-export([at_the_file_limit/0, tls_connection_of/1, closed_at_a_full_table/2, tls_taken/2, pki/0]).

%% Report Appendix E.18: the window in which a socket that has ended may
%% send what the far end has not taken with nothing taken; and the time the
%% host's ssl may take to close a connection over the runtime's transport,
%% its sender's wait of 5 seconds to write the record that ends the
%% connection.
-define(LINGER_IDLE, 5000).
-define(TLS_CLOSE, 5000).

%% Report Appendix E.18: how late a test lets a step come that the host
%% takes at once, a close with a linger of no time or a closer's bound, on
%% a host the tests beside it load.
-define(LATE, 1000).

%% Report Appendix E.18: the bytes a far end leaves unread until the host's
%% socket has closed, which the kernels' buffers of the two ends, of 4096
%% bytes asked at each, hold with room to spare, so that the host holds
%% none of them.
-define(LAST, 1024).

%% Report Appendix E.18: the host's own wait after a fatal alert of its own
%% over TLS, its `alert_timeout` unset, which its clause for a connection
%% over gen_tcp alone makes, and so none over the runtime's transport
%% (ern_tls_transport).
-define(ALERT_WAIT, 5000).

%% Report Appendix E.18: the most one read answers over TCP, the host's
%% buffer for the socket; the most a TLS record holds; and what a read over
%% TLS answers fewer than, a record and a piece of TCP's.
-define(TCP_PIECE, 9216).
-define(TLS_RECORD, 16384).
-define(TLS_PIECE, 25600).

%% Report Appendix E.18: the milliseconds a write is given where a test
%% waits for its socket to be held. A write the host takes on the loopback
%% answers within a millisecond, so one not taken in a hundred waits on
%% full buffers, unless the host is too loaded to run the writer so long.
-define(HELD, 100).

%% Report Appendix E.18: the rounds of a close followed at once by a listen
%% on its port and a `port` of the listener, over TCP and over TLS, and of
%% an accept held by a listener that is killed or whose owner dies.
-define(CLOSE_ROUNDS, 2000).
-define(TLS_CLOSE_ROUNDS, 500).
-define(KILL_ROUNDS, 10).

%% Report Appendix E.18: what a listener answers once a file of its is
%% broken under it (refused_at_the_handshake/4): the broken file, what a
%% client's connect answers, what the first read or write on the socket
%% the listener accepted answers and the read after it, what a `listenTls`
%% over the two files answers then, and which side the listener's port is.
-record(refused, {file, connected, first, next, listened, lives}).

%% Appendix E.18, E.0 shape rule 8: a read given no time, 0 or below, has
%% run out as it begins and answers `Left(Timeout)`, whatever has arrived,
%% and takes nothing: the far end's bytes go to the read with time after it,
%% and its close to the next, and once the connection has closed a read
%% given no time answers `Left(Timeout)` still. A regression test: before
%% the rule, a read given no time answered the bytes that had arrived
read_given_no_time_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Accepted} = gen_tcp:accept(Listen),
                       ok = gen_tcp:send(Accepted, <<"x">>),
                       receive close -> gen_tcp:close(Accepted) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Before = [read(Socket, 0), read(Socket, -5)],
               Bytes = read(Socket, 5000),
               FarEnd ! close,
               Closed = read(Socket, 5000),
               Self ! {reads, {Before, Bytes, Closed, read(Socket, 0)}}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual({[Timeout, Timeout], {'Right', <<"x">>}, {'Left', 'Closed'}, Timeout},
                 ern_waits:wait(reads)).

%% Appendix E.18, E.0 shape rule 8: a write given no time, 0 or below, has
%% run out as it begins, answers `Left(Timeout)` and gives the host nothing:
%% the far end reads the one write that had time, and nothing before it. A
%% regression test: before the rule, the bytes went to the host and the
%% write answered whichever came first, its time or the host's taking them.
%% It does not cover a socket over TLS
write_given_no_time_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    _ = spawn(fun() ->
                  {ok, Accepted} = gen_tcp:accept(Listen),
                  Self ! {far_end, gen_tcp:recv(Accepted, 0, 5000)},
                  gen_tcp:close(Accepted)
              end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Self ! {writes, [write(Socket, <<"x">>, 0), write(Socket, <<"y">>, -1),
                                write(Socket, <<"z">>, 5000)]}
           end, <<"main">>, ern_helpers:quiet()),
    Writes = ern_waits:wait(writes),
    Read = ern_waits:wait(far_end),
    %% the listener closes once the far end has answered: a close before the
    %% far end's accept had ended refused the accept, and no answer came
    gen_tcp:close(Listen),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual([Timeout, Timeout, {'Right', 'Unit'}], Writes),
    ?assertEqual({ok, <<"z">>}, Read).

%% Appendix E.18, E.0 shape rule 8: an accept given no time has run out as
%% it begins, answers `Left(Timeout)` and takes nothing, a connection the
%% host holds among it: the accept with time after it takes that connection.
%% A regression test: before the rule, the host's own accept given no time
%% took a connection it held
accept_given_no_time_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               %% the host holds the connection once its connect returns,
               %% a wait in the host's code, the look's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               Before = [accept(Listener, 0), accept(Listener, -1)],
               Self ! {accepts, {Before, ern_helpers:side(accept(Listener, 5000))}},
               gen_tcp:close(Client)
           end, <<"main">>, ern_helpers:quiet()),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual({[Timeout, Timeout], 'Right'}, ern_waits:wait(accepts)).

%% Appendix E.18, E.0 shape rule 8: a connect given no time, over TCP and
%% over TLS, has run out as it begins and answers `Left(Timeout)`, to a port
%% where a listener waits; one with time then connects. Written with the
%% rule: before it the host was given the connect with no time, and answered
%% `Timeout` here as well, so the test holds the answer and not that the
%% host is asked nothing
connect_given_no_time_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    ok = quietly(
           fun() ->
               NoTime = [connect(Port, 0), connect(Port, -1),
                         connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 0),
                         connect_tls(<<"127.0.0.1">>, Port, 'Unverified', -1)],
               Self ! {connects, {NoTime, ern_helpers:side(connect(Port, 2000))}}
           end),
    gen_tcp:close(Listen),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual({[Timeout, Timeout, Timeout, Timeout], 'Right'}, ern_waits:wait(connects)).

%% Appendix E.18, report §6.6: a read that timed out has taken nothing: the
%% host still takes the next piece to arrive, which waits in the socket's
%% process for the next read, and the socket goes on delivering to the
%% reads after it. A regression test: the socket asked for one packet per
%% read that found nothing waiting, and the packet went to the read that
%% had timed out, so the next read was never answered. The piece's wait in
%% the socket's process, while no read waits, was added after the code
read_after_timeout_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive go -> ok end,
                       ok = gen_tcp:send(Connection, <<"a">>),
                       %% the second once the first is read, so that each
                       %% read takes one
                       receive next -> ok end,
                       ok = gen_tcp:send(Connection, <<"b">>),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               {'Left', 'Timeout'} = read(Socket, 20),
               Pid = ern_rt:process_of(Socket),
               erlang:trace(Pid, true, ['receive']),
               FarEnd ! go,
               %% the host has handed the piece to the socket's process, and
               %% the next read is sent after it; a wait in a test's code,
               %% the host's to the deadlock detector
               receive {trace, Pid, 'receive', {tcp, _, <<"a">>}} -> ok end,
               erlang:trace(Pid, false, ['receive']),
               Self ! {read, read(Socket, 2000)},
               FarEnd ! next,
               Self ! {read, read(Socket, 2000)},
               FarEnd ! done
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    %% each read after the one that timed out is answered with what arrives
    %% while it waits
    ?assertEqual({'Right', <<"a">>}, ern_waits:wait(read)),
    ?assertEqual({'Right', <<"b">>}, ern_waits:wait(read)).

%% Appendix E.18, report §8.6: an accept that times out has taken nothing,
%% so the connection made after it is the next accept's; a program waiting
%% in an accept is not deadlocked; `port` tells the port `listen(0)` found
accept_timeout_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               Self ! {port, Port},
               Self ! {first, accept(Listener, 300)},
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Connection} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               Self ! {second, ern_helpers:side(accept(Listener, 2000))},
               gen_tcp:close(Connection)
           end, <<"main">>, ern_helpers:quiet()),
    ?assert(ern_waits:wait(port) > 0),
    ?assertEqual({'Left', 'Timeout'}, ern_waits:wait(first)),
    ?assertEqual('Right', ern_waits:wait(second)).

%% report §12.2, Appendix E.18: a listener the program closed exits
%% `{ern, closed}`, the host term foreign code sees, which a monitor reads
%% as `Returned`. A regression test of the report's list, written after
%% the code
closed_listener_exit_term_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               MonitorRef = erlang:monitor(process, Listener),
               'Unit' = close_listener(Listener),
               receive {'DOWN', MonitorRef, process, _, ExitReason} -> Self ! {ended, ExitReason}
               end
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ern, closed}, ern_waits:wait(ended)).

%% Appendix E.18: a socket lives until it is closed: after the far end
%% closes, what came before is read, then each read, `remote` and `local`
%% answer `Left(Closed)`; so does a read whose socket the close ends while
%% it waits in the mailbox, and a read, a write, `remote` and `local` after
%% the close has ended it. The socket is held still until both the close
%% and the read wait in its mailbox. A regression test of the rule, before
%% which a read the close met faulted with `callee was closed` and one
%% after with `callee had ended`, as a callForever then did (§6.6)
socket_lives_until_closed_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       ok = gen_tcp:send(Connection, <<"x">>),
                       gen_tcp:close(Connection)
                   end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               {'Right', {'Endpoint', <<"127.0.0.1">>, Port}} = remote(Socket),
               {'Right', {'Endpoint', <<"127.0.0.1">>, _}} = local(Socket),
               %% the far end has written and closed
               FarEndRef = erlang:monitor(process, FarEnd),
               ern_rt:timed(),
               receive {'DOWN', FarEndRef, process, _, _} -> ern_rt:untimed() end,
               Self ! {reads, [read(Socket, 1000), read(Socket, 1000), read(Socket, 1000),
                               remote(Socket), local(Socket)]},
               Pid = ern_rt:process_of(Socket),
               erlang:suspend_process(Pid),
               ok = socket_close_sent(Socket),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() -> EntryProcess ! {met, read(Socket, 1000)} end,
                                     <<"reader">>),
               %% the reader waits once it has sent its read
               ok = ern_waits:waiting(ern_rt:process_of(Reader)),
               erlang:resume_process(Pid),
               Self ! {met, receive {met, Met} -> Met end},
               Self ! {later, [read(Socket, 1000), write(Socket, <<"y">>, 1000), remote(Socket),
                               local(Socket)]}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    ?assertEqual([{'Right', <<"x">>}, {'Left', 'Closed'}, {'Left', 'Closed'},
                  {'Left', 'Closed'}, {'Left', 'Closed'}], ern_waits:wait(reads)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(met)),
    ?assertEqual(lists:duplicate(4, {'Left', 'Closed'}), ern_waits:wait(later)).

%% Appendix E.18: closing a listener answers an accept waiting on it with
%% `Left(Closed)`, and the listener's process ends. Under load the close
%% could come before the accept's worker began, and the host's `einval`
%% was answered `Other("invalid argument")`; that race is not forced here
close_listener_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               %% the accept is at the listener before the close is sent, since
               %% it is sent before `sent`; a spawned accept and a pause before
               %% the close raced it, and the close could come first
               _ = erlang:spawn(fun() ->
                                    Reply = erlang:alias(),
                                    Pid ! {'Accept', 5000, self(), {Reply, self()}},
                                    EntryProcess ! sent,
                                    Self ! {accepted, receive {Reply, answered, Value} -> Value
                                                      after 5000 -> timeout end}
                                end),
               %% waits in a test's code, the host's to the deadlock detector
               receive sent -> ok end,
               'Unit' = close_listener(Listener),
               Self ! {alive, erlang:is_process_alive(Pid)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(accepted)),
    ?assertEqual(false, ern_waits:wait(alive)).

%% Appendix E.18: `closeListener` answers once the listener has ended and
%% its host socket has closed, so that a listen on its port straight after
%% is not refused for the port being held, and a `port` straight after
%% answers `Left(Closed)`, each first in every other round. Written first:
%% the close that was a send lost 1,001 rounds of 2,000, the listen refused
%% `address already in use` 3 times and the port faulting `callee was
%% closed` 1,000 times
close_listener_frees_the_port_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual(#{{listened, {'Left', 'Closed'}} => ?CLOSE_ROUNDS},
                      closed_rounds(none, ?CLOSE_ROUNDS))
     end}.

%% The same over TLS. Written first: the close that was a send lost 250
%% rounds of 500, the port faulting `callee was closed`, and no listen was
%% refused
close_listener_frees_the_port_over_tls_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual(#{{listened, {'Left', 'Closed'}} => ?TLS_CLOSE_ROUNDS},
                      closed_rounds(pki(), ?TLS_CLOSE_ROUNDS))
     end}.

%% What a listen on the port and a `port` straight after a close give,
%% over Rounds, counted.
closed_rounds(Keys, Rounds) ->
    Self = self(),
    ok = ern_rt:run_main(fun() -> Self ! {rounds, closed_rounds(Keys, Rounds, #{})} end,
                         <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(rounds).

closed_rounds(_, 0, Counts) ->
    Counts;
closed_rounds(Keys, Left, Counts) ->
    {'Right', Listener} = listening(Keys, 0),
    {'Right', Port} = port(Listener),
    'Unit' = close_listener(Listener),
    Key = straight_after(Keys, Port, Listener, Left rem 2),
    closed_rounds(Keys, Left - 1, maps:update_with(Key, fun(Count) -> Count + 1 end, 1, Counts)).

%% A listen on Port and a `port` of Listener, the listen first or second.
straight_after(Keys, Port, Listener, 0) ->
    Again = listened(listening(Keys, Port)),
    {Again, port(Listener)};
straight_after(Keys, Port, Listener, 1) ->
    Asked = port(Listener),
    {listened(listening(Keys, Port)), Asked}.

listened({'Right', Listener}) ->
    'Unit' = close_listener(Listener),
    listened;
listened({'Left', Error}) ->
    Error.

listening(none, Port) -> listen(Port);
listening(#{server := Keys}, Port) -> listen_tls(Port, Keys).

%% Appendix E.18: `closeListener` answers `Unit` at once on a listener that
%% has ended already, by an earlier `closeListener`, by a kill or by its
%% owner's death, and does not fault. Written first, a regression test: the
%% close that was a send did nothing there either
close_listener_on_an_ended_listener_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Closed} = listen(0),
               'Unit' = close_listener(Closed),
               {'Right', Killed} = listen(0),
               ok = ended_by(Killed, fun() -> ern_rt:kill(ern_rt:process_of(Killed)) end),
               EntryProcess = self(),
               _ = erlang:spawn(fun() -> EntryProcess ! {orphaned, listen(0)} end),
               {'Right', Orphaned} = receive {orphaned, Answer} -> Answer end,
               ok = ended_by(Orphaned, fun() -> ok end),
               Self ! {closes, [close_listener(Ended) || Ended <- [Closed, Killed, Orphaned]]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(['Unit', 'Unit', 'Unit'], ern_waits:wait(closes)).

%% Until Listener has ended, once End has run.
ended_by(Listener, End) ->
    MonitorRef = erlang:monitor(process, ern_rt:process_of(Listener)),
    End(),
    receive {'DOWN', MonitorRef, process, _, _} -> ok end.

%% Appendix E.18, E.21: `closeListener` answers an accept the listener has
%% taken and holds waiting with `Left(Closed)`, and returns only once the
%% accept is answered and its worker has ended; meanwhile `Process.status`
%% shows the close as a call on the listener without a limit. The
%% accept's worker is held in the host's accept until the close waits.
%% Written first: the close that was a send returned at once, before it
%% could be seen waiting
close_listener_waits_for_a_held_accept_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               {_, Worker} = held_accept(Listener, EntryProcess),
               true = erlang:suspend_process(Worker),
               Closer = ern_rt:spawn(fun() ->
                                         Closed = close_listener(Listener),
                                         Alive = erlang:is_process_alive(Worker),
                                         EntryProcess ! {closed, {Closed, Alive}}
                                     end, <<"closer">>),
               Calling = ern_waits:calling(ern_rt:process_of(Closer)),
               Status = ern_rt:status(ern_rt:process_of(Closer)),
               true = erlang:resume_process(Worker),
               Closed = receive {closed, C} -> C end,
               Self ! {held, {Pid, Calling, Status, Closed, accepted()}}
           end, <<"main">>, ern_helpers:quiet()),
    {Pid, Calling, Status, Closed, Accepted} = ern_waits:wait(held),
    ?assertEqual(ok, Calling),
    ?assertMatch({'Some', {'Status', _, _, {'Calling', {'Some', Pid}, false, _}, _}}, Status),
    ?assertEqual({'Left', 'Closed'}, Accepted),
    ?assertEqual({'Unit', false}, Closed).

%% What the accept held_accept/2 started answered, or the cause it faulted
%% with: its end is told after its answer.
accepted() ->
    receive
        {acceptor, {'Down', _, {'Fault', Cause}, _}} -> {fault, Cause};
        {acceptor, {'Down', _, _, _}} -> receive {accepted, Answer} -> Answer end
    end.

%% Appendix E.18: an accept whose worker has taken a connection as
%% `closeListener` comes answers that connection's socket, which its caller
%% owns and reads, and is answered once; the close returns once the worker
%% has ended. The worker is held as the socket it opens is adopted, the
%% reaper held, until the close waits on the listener. Written first: the
%% close that was a send ended the listener at once, and the accept
%% faulted with `callee was closed` while its worker opened the socket
close_listener_answers_a_taken_connection_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               Pid = ern_rt:process_of(Listener),
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               ok = gen_tcp:send(Client, <<"x">>),
               Acceptor = ern_rt:spawn_monitored(
                            fun() ->
                                receive go -> ok end,
                                Accepted = accept_forever(Listener),
                                Self ! {accepted, ern_helpers:side(Accepted)},
                                {'Right', Socket} = Accepted,
                                Self ! {read, read(Socket, 2000)}
                            end, fun(Down) -> {acceptor, Down} end, <<"acceptor">>),
               EntryProcess = self(),
               Closer = ern_rt:spawn(fun() ->
                                         receive go -> ok end,
                                         EntryProcess ! {closed, close_listener(Listener)}
                                     end, <<"closer">>),
               Reaper = ern_rt:launch_reaper(),
               erlang:trace(Pid, true, [procs]),
               true = erlang:suspend_process(Reaper),
               Acceptor ! go,
               Worker = spawned(Pid),
               %% the worker has taken the connection, and waits as the reaper
               %% adopts the socket it opens
               ok = waiting_in(Worker, ern_rt),
               ern_rt:process_of(Closer) ! go,
               Calling = ern_waits:calling(ern_rt:process_of(Closer)),
               WorkerHeld = erlang:is_process_alive(Worker),
               true = erlang:resume_process(Reaper),
               {acceptor, {'Down', _, Reason, _}} = receive {acceptor, _} = Down -> Down end,
               Closed = receive {closed, C} -> C end,
               Self ! {held, {Calling, WorkerHeld, Reason, Closed}},
               gen_tcp:close(Client)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ok, true, 'Returned', 'Unit'}, ern_waits:wait(held)),
    ?assertEqual('Right', ern_waits:wait(accepted)),
    ?assertEqual({'Right', <<"x">>}, ern_waits:wait(read)).

%% Appendix E.18: an accept whose worker has taken a connection as its
%% listener is killed answers `Left(Closed)`, as one the kill finds waiting
%% does, and the socket the worker opens for it ends and closes the
%% connection, while the accept's caller lives on. The worker is held as the
%% socket it opens is adopted, the reaper held, until the listener has
%% ended. A regression test: the socket lived on, owned by the caller, with
%% no address that reached it, and its far end's connection open
killed_listener_closes_a_taken_connection_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               Acceptor = ern_rt:spawn(fun() ->
                                           receive go -> ok end,
                                           EntryProcess ! {accepted, accept_forever(Listener)},
                                           receive done -> ok end
                                       end, <<"acceptor">>),
               AcceptorPid = ern_rt:process_of(Acceptor),
               Reaper = ern_rt:launch_reaper(),
               erlang:trace(Pid, true, [procs]),
               true = erlang:suspend_process(Reaper),
               AcceptorPid ! go,
               Worker = spawned(Pid),
               erlang:trace(Worker, true, [procs]),
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               Socket = spawned(Worker),
               %% the worker has taken the connection, and waits as the reaper
               %% adopts the socket it opens
               ok = waiting_in(Worker, ern_rt),
               ok = ended_by(Listener, fun() -> ern_rt:kill(Pid) end),
               Accepted = receive {accepted, A} -> A end,
               MonitorRef = erlang:monitor(process, Socket),
               true = erlang:resume_process(Reaper),
               receive {'DOWN', MonitorRef, process, Socket, _} -> ok end,
               Read = gen_tcp:recv(Client, 0, 5000),
               Self ! {killed, {Accepted, Read, erlang:is_process_alive(AcceptorPid)}},
               AcceptorPid ! done,
               gen_tcp:close(Client)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Left', 'Closed'}, {error, closed}, true}, ern_waits:wait(killed)).

%% Appendix E.18: an `acceptForever` a killed listener holds waiting
%% answers `Left(Closed)`, as an `accept` does, and its caller runs on.
%% Each listener is killed once the accept's worker waits in the host's
%% accept. A regression test of the rule, before which it faulted with
%% `callee was killed`, as a callForever does (§6.6)
killed_listener_closes_a_held_accept_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual(#{{'Left', 'Closed'} => ?KILL_ROUNDS}, held_rounds(kill, ?KILL_ROUNDS))
     end}.

%% Appendix E.18, report §6.9: the same of a listener whose owner dies,
%% which kills it. A regression test of the rule, before which it faulted
%% with `callee was killed`
orphaned_listener_closes_a_held_accept_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual(#{{'Left', 'Closed'} => ?KILL_ROUNDS}, held_rounds(owner, ?KILL_ROUNDS))
     end}.

%% The kill over TLS, whose worker waits in the host's accept as one over
%% TCP does. A regression test of the rule, before which it faulted with
%% `callee was killed`
killed_tls_listener_closes_a_held_accept_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual(#{{'Left', 'Closed'} => ?KILL_ROUNDS},
                      held_rounds(kill, pki(), ?KILL_ROUNDS))
     end}.

%% Appendix E.18, report §6.9: a listener the host ends by an exit no
%% process traps, as foreign code may, ends with its host socket open,
%% which the host closes as it dies, and the host's accept of each worker
%% then answers `closed`. The worker answers nothing, since the listener's
%% end has begun, and the accept's caller meets the end, `Left(Closed)`.
%% Two accepts are held: one by a process of the run's, whose answer is
%% read, and one by a host process outside the run, which watches its
%% worker and reads, once the worker has ended, whether it was answered,
%% the answer and the worker's end coming from one sender, so in order.
%% Written after the code, on whose listener that closed its host socket
%% first the second worker answered `Left(Closed)`; a regression test of
%% E.18's rule too, before which the first faulted with `killed` (§6.6)
untrappable_kill_closes_a_held_accept_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               EntryProcess = self(),
               _ = held_accept(Listener, EntryProcess),
               _ = held_accept_watched(Listener, EntryProcess),
               ok = ended_by(Listener, fun() -> exit(ern_rt:process_of(Listener), kill) end),
               Answered = receive {answered, A} -> A end,
               Self ! {killed, {accepted(), Answered}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Left', 'Closed'}, none}, ern_waits:wait(killed)).

%% An `acceptForever` on Listener by a process of the host's, outside the
%% run, which watches the worker the listener answers it by, once the worker
%% waits in the host's accept, and tells Tell, once the worker has ended,
%% what the worker answered, or `none`.
held_accept_watched(Listener, Tell) ->
    Pid = ern_rt:process_of(Listener),
    Accept = fun() ->
                 Reply = erlang:alias(),
                 Pid ! {'AcceptForever', self(), {Reply, self()}},
                 WorkerRef = erlang:monitor(process, receive {worker, W} -> W end),
                 Tell ! watching,
                 receive {'DOWN', WorkerRef, process, _, _} -> ok end,
                 Tell ! {answered, receive {Reply, answered, Value} -> Value after 0 -> none end}
             end,
    {Acceptor, Worker} = held_by_a_worker(Listener, fun() -> erlang:spawn(Accept) end),
    Acceptor ! {worker, Worker},
    receive watching -> ok end.

%% How each accept of Rounds ends, counted, a listener holding it as the
%% listener is ended How, killed or with its owner, the listener over TCP
%% or over TLS with Keys, a new one each round.
held_rounds(How, Rounds) ->
    held_rounds(How, none, Rounds).

held_rounds(How, Keys, Rounds) ->
    Self = self(),
    ok = ern_rt:run_main(fun() -> Self ! {rounds, held_rounds(How, Keys, Rounds, #{})} end,
                         <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(rounds).

held_rounds(_, _, 0, Counts) ->
    Counts;
held_rounds(How, Keys, Left, Counts) ->
    {Listener, End} = owned_listener(How, Keys),
    EntryProcess = self(),
    _ = held_accept(Listener, EntryProcess),
    End(),
    Key = accepted(),
    held_rounds(How, Keys, Left - 1,
                maps:update_with(Key, fun(Count) -> Count + 1 end, 1, Counts)).

%% A listener and what ends it: a kill, a fault sent it, or its owner's
%% end, the owner a process of its own that listens and waits for its end;
%% over TCP, or over TLS with Keys.
owned_listener(How) ->
    owned_listener(How, none).

owned_listener(kill, Keys) ->
    {'Right', Listener} = listening(Keys, 0),
    {Listener, fun() -> ern_rt:kill(ern_rt:process_of(Listener)) end};
owned_listener(fault, Keys) ->
    {'Right', Listener} = listening(Keys, 0),
    {Listener, fun() -> faulted(Listener) end};
owned_listener(owner, Keys) ->
    EntryProcess = self(),
    Owner = erlang:spawn(fun() ->
                             EntryProcess ! {owned, listening(Keys, 0)},
                             receive done -> ok end
                         end),
    {'Right', Listener} = receive {owned, Answer} -> Answer end,
    {Listener, fun() -> Owner ! done end}.

%% Appendix E.18: a kill of a listener whose close waits for an accept it
%% holds, or its owner's death then, ends it at once, and the close
%% answers then, the accept's worker still held; the accept answers
%% `Left(Closed)`, its worker let go only once the listener has ended.
%% Written with the code, a test of a place E.18 is silent on; the close
%% that was a send returned before it could be seen waiting. A regression
%% test of E.18's rule too, before which the accept faulted with `callee
%% was killed`
ended_while_closing_test() ->
    [?assertEqual({{'Unit', true}, {'Left', 'Closed'}}, ended_while_closing(How))
     || How <- [kill, owner]].

ended_while_closing(How) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {Listener, End} = owned_listener(How),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               {_, Worker} = held_accept(Listener, EntryProcess),
               true = erlang:suspend_process(Worker),
               Closer = ern_rt:spawn(fun() ->
                                         Closed = close_listener(Listener),
                                         Alive = erlang:is_process_alive(Worker),
                                         EntryProcess ! {closed, {Closed, Alive}}
                                     end, <<"closer">>),
               ok = ern_waits:calling(ern_rt:process_of(Closer)),
               ok = ern_waits:waiting(Pid),
               End(),
               Closed = receive {closed, C} -> C end,
               true = erlang:resume_process(Worker),
               Self ! {ended, {Closed, accepted()}}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(ended).

%% Report §6.5, Appendix E.18: a fault in an adapted address's function
%% over a listener whose close waits for an accept it holds ends it at
%% once, as a kill does then: the close answers, the accept's worker still
%% held, and the accept answers `Left(Closed)`. Written after the code; a
%% regression test of E.18's rule, before which the accept faulted with
%% the fault's cause, as a callForever does (§6.6)
fault_while_closing_test() ->
    ?assertEqual({{'Unit', true}, {'Left', 'Closed'}}, ended_while_closing(fault)).

%% Report Appendix E.18, §8.6: a program whose last act is `closeListener`
%% ends, and the runtime, which looks for a deadlock twice while the close
%% waits on an accept the listener holds, finds none, and the accept
%% answers `Left(Closed)`. Written first, a regression test: the close that
%% was a send ended the program too; the accept's answer was asked with the
%% code
close_listener_is_no_deadlock_test() ->
    Self = self(),
    Outcome = ern_rt:run_main(
                fun() ->
                    {'Right', Listener} = listen(0),
                    %% the accept's answer is told after the run's end
                    {_, Worker} = held_accept_outside(Listener, Self),
                    %% the process that holds the worker still lets it go
                    EntryProcess = self(),
                    _ = erlang:spawn(fun() ->
                                         true = erlang:suspend_process(Worker),
                                         EntryProcess ! held,
                                         ok = ern_waits:looked(2),
                                         erlang:resume_process(Worker)
                                     end),
                    receive held -> ok end,
                    close_listener(Listener)
                end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(ok, Outcome),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(accepted)).

%% Report §6.9, Appendix E.18, E.22: a restart asked of a process that waits
%% in `closeListener` is taken at that wait, as at a call's: the process
%% restarts, the cause of its new start `Asked`, and its call is noted on
%% the listener no longer; the listener, asked to close, still closes, and
%% the accept it holds answers `Left(Closed)`. The accept's worker is held
%% in the host's accept, so that the close waits. Written after the code, a
%% test of a path call_until_ended/2 takes from callForever's
close_listener_takes_a_restart_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               {_, Worker} = held_accept(Listener, EntryProcess),
               true = erlang:suspend_process(Worker),
               Closing = ern_rt:restarting(
                           'Unlimited',
                           fun() ->
                               case ern_rt:start_cause() of
                                   'First' ->
                                       EntryProcess ! {closed, close_listener(Listener)};
                                   Cause ->
                                       Noted = ets:member(ern_callees, {Pid, erlang:self()}),
                                       EntryProcess ! {restarted, {Cause, Noted}}
                                   end
                           end),
               Closer = ern_rt:spawn(Closing, <<"closer">>),
               ok = ern_waits:calling(ern_rt:process_of(Closer)),
               true = ern_rt:ask_restart(ern_rt:process_of(Closer)),
               Restarted = receive
                               {restarted, Started} -> Started;
                               {closed, _} = Closed -> Closed
                           end,
               true = erlang:resume_process(Worker),
               ok = ended_by(Listener, fun() -> ok end),
               Self ! {restarted, {Restarted, accepted()}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Asked', false}, {'Left', 'Closed'}}, ern_waits:wait(restarted)).

%% Report §8.4, §6.5, §6.3, Appendix E.18: a bad message foreign code sends
%% through a check to a process that waits in `closeListener` stands in its
%% mailbox, and the wait goes on: the listener, asked to close, closes, the
%% accept it holds answers `Left(Closed)`, the close returns, and the
%% process faults at the `receive` that reaches the fault after it. The
%% accept's worker is held in the host's accept, so that the close waits
%% while the fault comes. Written after the code, a test of a path
%% call_until_ended/2 takes from callForever's, and again as the fault left
%% every wait but a `receive`'s
close_listener_takes_a_foreign_fault_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               EntryProcess = self(),
               {_, Worker} = held_accept(Listener, EntryProcess),
               true = erlang:suspend_process(Worker),
               Closing = fun() ->
                             EntryProcess ! {closed, close_listener(Listener)},
                             waiting()
                         end,
               Closer = ern_rt:spawn_monitored(Closing, fun(Down) -> {closer, Down} end,
                                               <<"closer">>),
               Pid = ern_rt:process_of(Closer),
               ok = ern_waits:calling(Pid),
               Int = {address, int, <<"message does not match Int">>, <<"the hash of Int">>},
               ern_boundary:expose(Int, Closer) ! <<"no Int">>,
               ok = ern_waits:queued(Pid, 1),
               Waits = ern_waits:calling(Pid),
               true = erlang:resume_process(Worker),
               Closed = receive {closed, Unit} -> Unit end,
               Faulted = receive {closer, {'Down', _, Reason, _}} -> Reason end,
               ok = ended_by(Listener, fun() -> ok end),
               Self ! {faulted, {Waits, Closed, Faulted, accepted()}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ok, 'Unit', {'Fault', <<"message does not match Int">>}, {'Left', 'Closed'}},
                 ern_waits:wait(faulted)).

%% A wait for nothing, as the compiler writes a receive: a fault that took
%% a message's place is taken first, and raised here (report §8.4, §7.3).
waiting() ->
    receive
        {'$ern_fault', Fault} -> erlang:throw(Fault);
        never -> ok
    end.

%% An `acceptForever` on Listener by a process of the run's, whose answer it
%% tells Tell as `accepted` and whose end it tells as `acceptor`, and the
%% worker the listener answers it by, once the worker waits in the host's
%% accept: the listener has taken the accept. The worker is found as the
%% listener spawns it, which the host traces.
held_accept(Listener, Tell) ->
    Accept = fun() -> Tell ! {accepted, accept_forever(Listener)} end,
    Start = fun() ->
                ern_rt:spawn_monitored(Accept, fun(Down) -> {acceptor, Down} end, <<"acceptor">>)
            end,
    held_by_a_worker(Listener, Start).

%% The same by a process of the host's, outside the run, which tells Tell
%% its answer whether or not the run has ended by then.
held_accept_outside(Listener, Tell) ->
    Pid = ern_rt:process_of(Listener),
    Accept = fun() ->
                 Reply = erlang:alias(),
                 Pid ! {'AcceptForever', self(), {Reply, self()}},
                 Tell ! {accepted, receive {Reply, answered, Value} -> Value end}
             end,
    held_by_a_worker(Listener, fun() -> erlang:spawn(Accept) end).

%% The acceptor Start starts on Listener, and the worker the listener
%% answers it by, once the worker waits in the host's accept.
held_by_a_worker(Listener, Start) ->
    Pid = ern_rt:process_of(Listener),
    erlang:trace(Pid, true, [procs]),
    Acceptor = Start(),
    Worker = spawned(Pid),
    ok = waiting_in(Worker, prim_inet),
    {Acceptor, Worker}.

%% Until Pid waits in a function of Module, or has ended.
waiting_in(Pid, Module) ->
    ern_waits:until(Pid, fun(Status) ->
                             case erlang:process_info(Pid, current_function) of
                                 {current_function, {Module, _, _}} -> Status =:= waiting;
                                 _ -> false
                             end
                         end).

%% The next process Pid spawns, which the host traces, and Pid's tracing
%% then off, its trace messages taken out.
spawned(Pid) ->
    Worker = receive {trace, Pid, spawn, Spawned, _} -> Spawned end,
    _ = erlang:trace(Pid, false, [procs]),
    ern_waits:flushed(Pid),
    Worker.

%% Appendix E.18, report §12: at the operating system's limit of open
%% files an accept with no connection waiting answers the host's refusal,
%% `Left(Other("too many open files"))`, at once, since the host takes the
%% descriptor before it waits for a connection, and so does an
%% `acceptForever`, which waits without a limit; and a connection that comes
%% meanwhile waits in the listener's backlog for a later accept, which
%% takes it once closed listeners have freed files. The program runs in a
%% host of its own under `ulimit -n`, at_the_file_limit/0, and this host is
%% its client. A regression test, written after the sentence, whose probe
%% found the host answering so, its `acceptForever` written with the
%% function; it does not cover a listener over TLS, nor the system's own
%% limit of files, `enfile`
accept_at_the_file_limit_test_() ->
    {timeout, 60, fun accept_at_the_file_limit/0}.

accept_at_the_file_limit() ->
    %% the repository's code, which the tests run from its root, after the
    %% host's own, as a run puts it (report §11.2, ern_cli:host_path/1)
    Build = filename:absname("build") ++ "/",
    Paths = [" -pz " ++ Dir || Dir <- code:get_path(), lists:prefix(Build, filename:absname(Dir))],
    Erl = open_port({spawn, "sh -c 'ulimit -n 64; exec erl -noshell" ++ lists:append(Paths) ++
                         " -eval \"ern_tcp_tests:at_the_file_limit(), erlang:halt(0)\"'"},
                    [binary, exit_status, stderr_to_stdout, {line, 200}]),
    true = port_command(Erl, "go\n"),
    <<"port: ", PortText/binary>> = next_line(Erl, <<"port: ">>),
    _ = next_line(Erl, <<"filled">>),
    {ok, Socket} = gen_tcp:connect({127, 0, 0, 1}, binary_to_integer(PortText),
                                   [binary, {active, false}], 5000),
    ok = gen_tcp:send(Socket, <<"x">>),
    true = port_command(Erl, "connected\n"),
    _ = next_line(Erl, <<"accept: {'Left',{'Other',<<\"too many open files\">>}}">>),
    _ = next_line(Erl, <<"forever: {'Left',{'Other',<<\"too many open files\">>}}">>),
    <<"took: ", Took/binary>> = next_line(Erl, <<"took: ">>),
    _ = next_line(Erl, <<"later: {'Right',<<\"x\">>}">>),
    Status = receive {Erl, {exit_status, Exit}} -> Exit after 20000 -> none end,
    gen_tcp:close(Socket),
    ?assertEqual(0, Status),
    %% a host that waited the accept's time out would take all of it, and
    %% half tells the two apart under any load
    ?assert(binary_to_integer(Took) < 1000).

%% The next line the host under the limit writes, which begins as Expected
%% says; where it does not, or the host falls silent, the test fails with
%% every line the host wrote from there.
next_line(Erl, Expected) ->
    receive
        {Erl, {data, {eol, Line}}} ->
            case binary:longest_common_prefix([Line, Expected]) =:= byte_size(Expected) of
                true -> Line;
                false -> erlang:error({next_line, [Line | rest(Erl)]})
            end
    after 20000 -> erlang:error({silent, Expected})
    end.

rest(Erl) ->
    receive
        {Erl, {data, {eol, Line}}} -> [Line | rest(Erl)];
        {Erl, {exit_status, _}} -> []
    after 20000 -> []
    end.

%% The program of accept_at_the_file_limit/0, in the host under the limit:
%% a door's port said; its listeners opened until one is refused; an accept
%% at the door, with 2000 ms and nobody connecting, timed, and one without
%% a time after it; and once the client has connected, three listeners
%% closed and ended, and the door's next accept taking the connection and
%% reading its byte. The host loads what the run's side calls first, as
%% `ern run` does (report §12), since the limit refuses the file a module
%% is loaded from; the lines of what was answered are written after the
%% closes for the same reason.
-spec at_the_file_limit() -> ok.
at_the_file_limit() ->
    ok = ern_code:load_runtime(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Door} = listen(0),
               {'Right', Port} = port(Door),
               io:format("port: ~p~n", [Port]),
               "go\n" = io:get_line(""),
               Listeners = filled([]),
               Start = erlang:monotonic_time(millisecond),
               Refused = accept(Door, 2000),
               Took = erlang:monotonic_time(millisecond) - Start,
               Forever = accept_forever(Door),
               io:format("filled~n"),
               "connected\n" = io:get_line(""),
               [First, Second, Third | _] = Listeners,
               lists:foreach(fun closed/1, [First, Second, Third]),
               {'Right', Socket} = accept(Door, 5000),
               io:format("accept: ~0p~nforever: ~0p~ntook: ~p~nlater: ~0p~n",
                         [Refused, Forever, Took, read(Socket, 5000)])
           end, <<"main">>, ern_helpers:quiet()).

%% Listeners opened until the host refuses one, each kept, so that the
%% host's files stay at the operating system's limit.
filled(Listeners) ->
    case listen(0) of
        {'Right', Listener} -> filled([Listener | Listeners]);
        {'Left', {'Other', <<"too many open files">>}} -> Listeners
    end.

%% A listener closed and ended, its file given back.
closed(Listener) ->
    'Unit' = close_listener(Listener).

%% Appendix E.18: an accept that waits in the mailbox as the listener's
%% close ends it answers `Left(Closed)`, as an accept after the close does.
%% The listener is held still until both the close and the accept wait in
%% its mailbox. A regression test of the rule, before which the first
%% faulted with `callee was closed`, as a callForever then did (§6.6), and
%% the second with `callee had ended`
accept_meets_the_close_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Pid = ern_rt:process_of(Listener),
               erlang:suspend_process(Pid),
               ok = close_sent(Listener),
               EntryProcess = self(),
               Acceptor = ern_rt:spawn(fun() -> EntryProcess ! {met, accept(Listener, 1000)} end,
                                       <<"acceptor">>),
               %% the acceptor waits once it has sent its accept
               ok = ern_waits:waiting(ern_rt:process_of(Acceptor)),
               erlang:resume_process(Pid),
               Met = receive {met, Accepted} -> Accepted end,
               Self ! {accepts, [Met, accept(Listener, 1000), port(Listener)]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(lists:duplicate(3, {'Left', 'Closed'}), ern_waits:wait(accepts)).

%% Appendix E.18: `acceptForever` and `readForever` are `accept` and `read`
%% without a time. An accept that waits answers the connection made after
%% it began, and a read that waits the bytes written after it began; once
%% the far end has closed, each read answers `Left(Closed)`. The far end is
%% this host's, outside the run, and acts once the run's process waits: on
%% the listener once it calls, and on the socket once the socket watches it.
%% Written with the requests
forever_waits_answer_what_comes_later_test() ->
    Self = self(),
    FarEnd = spawn(fun() ->
                       receive {accepting, EntryProcess, Port} -> ok end,
                       ok = ern_waits:calling(EntryProcess),
                       {ok, Connection} = gen_tcp:connect("127.0.0.1", Port,
                                                          [binary, {active, false}]),
                       receive {reading, Socket} -> ok end,
                       ok = ern_waits:watching(ern_rt:process_of(Socket), EntryProcess),
                       ok = gen_tcp:send(Connection, <<"x">>),
                       receive close -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               FarEnd ! {accepting, self(), Port},
               {'Right', Socket} = accept_forever(Listener),
               FarEnd ! {reading, Socket},
               Bytes = read_forever(Socket),
               FarEnd ! close,
               Self ! {reads, [Bytes, read_forever(Socket), read_forever(Socket)]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{'Right', <<"x">>}, {'Left', 'Closed'}, {'Left', 'Closed'}],
                 ern_waits:wait(reads)).

%% Appendix E.18: `closeListener` answers an `acceptForever` waiting on the
%% listener with `Left(Closed)`, and `close` a `readForever` waiting on the
%% socket, as they answer `accept` and `read`. The close is sent once the
%% accept's caller calls, and once the socket watches the read's. Written
%% with the requests
close_answers_the_waits_without_a_time_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Acceptor = ern_rt:spawn_monitored(fun() -> Self ! {accept, accept_forever(Listener)}
                                                 end, fun(Down) -> {ended, Down} end,
                                                 <<"acceptor">>),
               ok = ern_waits:calling(ern_rt:process_of(Acceptor)),
               'Unit' = close_listener(Listener),
               {'Right', Socket} = connect(FarPort, 2000),
               Reader = ern_rt:spawn_monitored(fun() -> Self ! {read, read_forever(Socket)} end,
                                               fun(Down) -> {ended, Down} end, <<"reader">>),
               ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader)),
               'Unit' = close(Socket),
               [receive {ended, _} -> ok end || _ <- [Acceptor, Reader]]
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(accept)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(read)).

%% Appendix E.18: a `readForever` waiting on a socket that is killed
%% answers `Left(Closed)`, as a `read` does, and its caller runs on and
%% returns. The kill comes once the socket watches the read's caller. A
%% regression test of the rule, before which it faulted with `callee was
%% killed`, as a callForever does (§6.6)
killed_socket_closes_a_waiting_read_forever_test() ->
    ?assertEqual({{'Left', 'Closed'}, 'Returned'},
                 read_forever_ended_by(fun(Socket) -> ern_rt:kill(ern_rt:process_of(Socket)) end)).

%% Appendix E.18, report §6.5: a `readForever` waiting on a socket a fault
%% ends answers `Left(Closed)` too. The fault comes once the socket watches
%% the read's caller. A regression test of the rule, before which it
%% faulted with the fault's cause, as a callForever does (§6.6)
fault_closes_a_waiting_read_forever_test() ->
    ?assertEqual({{'Left', 'Closed'}, 'Returned'}, read_forever_ended_by(fun faulted/1)).

%% Appendix E.18, report §6.9: a `readForever` waiting on a socket whose
%% owner dies, which kills it, answers `Left(Closed)` too. The owner, a
%% process of its own, connects and waits, and ends once the socket
%% watches the read's caller. A regression test of the rule, before which
%% it faulted with `callee was killed`
orphaned_socket_closes_a_waiting_read_forever_test() ->
    ?assertEqual({{'Left', 'Closed'}, 'Returned'},
                 read_forever_ended_by(owner, fun(Owner) -> Owner ! done end)).

%% What a `readForever` on a socket answered, and how its caller ended,
%% where End ends the socket once the socket watches the read's caller:
%% End is given the socket, or, for a socket opened by an owner of its
%% own, the owner.
read_forever_ended_by(End) ->
    read_forever_ended_by(self, End).

read_forever_ended_by(Opener, End) ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {Socket, Ended} = opened_by(Opener, fun() -> connect(FarPort, 2000) end),
               EntryProcess = self(),
               Reader = ern_rt:spawn_monitored(
                          fun() -> EntryProcess ! {read, read_forever(Socket)} end,
                          fun(Down) -> {ended, Down} end, <<"reader">>),
               ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader)),
               End(Ended),
               Self ! {ended, answered_before(ended)}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ern_waits:wait(ended).

%% What the process whose end is told by Tag answered as `read`, which it
%% sends before it ends, or `none`, and how it ended.
answered_before(Tag) ->
    receive
        {Tag, {'Down', _, Reason, _}} ->
            {receive {read, Answer} -> Answer after 0 -> none end, Reason}
    end.

%% What Open opened, by the calling process or by an owner of its own that
%% waits for `done`, and what ends it: the socket itself, or the owner.
opened_by(self, Open) ->
    {'Right', Opened} = Open(),
    {Opened, Opened};
opened_by(owner, Open) ->
    EntryProcess = self(),
    Owner = erlang:spawn(fun() ->
                             EntryProcess ! {owned, Open()},
                             receive done -> ok end
                         end),
    {'Right', Opened} = receive {owned, Answer} -> Answer end,
    {Opened, Owner}.

%% report §6.5, §7.3, Appendix E.18: a fault in an adapted address's
%% function over a listener ends the listener, which has no wait of
%% Ernest's, as a kill ends it, with the reason `Fault(cause)`: its monitor
%% is told so with its site, the fault is reported with the trace of where
%% it was met, an `acceptForever` waiting on it answers `Left(Closed)`, its
%% caller returning, and so does a later call. The accept
%% is made through an address adapted over the listener whose function
%% sends the fault first, so that the accept waits in the listener's
%% mailbox behind the fault, the call's monitor made before either.
%% Written before the fix, on which it failed (the log's *A Resource Ends
%% at a Fault*): the listener's loop did not read the fault, and the
%% listener lived on. A regression test of E.18's rule too, before which
%% the accept faulted with the fault's cause (§6.6)
fault_ends_a_listener_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down) | Waiter(Down) | Accepted(String)\n"
        "fn boom(n : Int) : Tcp.ListenerMsg = fault(\"boom \" <> Int.toString(n))\n"
        "fn faultFirst(listener : Address(Tcp.ListenerMsg)) :"
        " (Tcp.ListenerMsg) -> Tcp.ListenerMsg =\n"
        "    fn(request) = {\n"
        "        send(adapted(listener, boom), 1);\n"
        "        request\n"
        "    }\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(listener) -> {\n"
        "            monitor(Process.fromAddress(listener), Ended);\n"
        "            let front = adapted(listener, faultFirst(listener));\n"
        "            let me = self();\n"
        "            let _ = spawnMonitored(fn() = {\n"
        "                let accepted = Tcp.acceptForever(front);\n"
        "                send(me, Accepted(said(accepted)))\n"
        "            }, Waiter);\n"
        "            receive {\n"
        "                Ended(Down(=reason, =site)) ->\n"
        "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
        "            };\n"
        "            receive {\n"
        "                Waiter(Down(=reason)) -> Io.println(Io.show(reason))\n"
        "            };\n"
        "            receive {\n"
        "                Accepted(answer) -> Io.println(answer)\n"
        "            };\n"
        "            Io.println(said(Tcp.port(listener)));\n"
        "            Io.println(said(Tcp.accept(listener, 1000)))\n"
        "        }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"boom 1\") Tcp.listen\nReturned\n"
                   "Left(Io.Closed)\nLeft(Io.Closed)\nLeft(Io.Closed)\n">>, Output),
    Reports = ern_helpers:reported(),
    [{'FaultReport', _, <<"Tcp.listen">>, <<"boom 1">>, false, Trace, _, 'None', 'None', _}] =
        [Report || {'FaultReport', _, <<"Tcp.listen">>, _, _, _, _, _, _, _} = Report <- Reports],
    %% the trace holds the library's frame, the request made inside it
    ?assertMatch([<<"M.boom:2">>, <<"M.faultFirst:5">>, <<"Tcp.acceptForever:", _/binary>>,
                  <<"M.main:21">>, <<>>],
                 binary:split(Trace, <<"\n">>, [global])),
    ?assertEqual([], [Report || {'FaultReport', _, <<"M.", _/binary>>, _, _, _, _, _, _, _} = Report
                                    <- Reports]).

%% report §6.5, §7.3, Appendix E.18: a fault in an adapted address's
%% function over a socket ends the socket as a kill ends it, with the reason
%% `Fault(cause)`: its monitor is told so with its site, the fault is
%% reported with the trace of where it was met, a later read answers
%% `Left(Closed)`, and the far end reads the connection's close. Written
%% before the fix, on which it failed (the log's *A Resource Ends at a
%% Fault*): the socket's loop did not read the fault, and the socket lived on
fault_ends_a_socket_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down)\n"
        "fn boom(n : Int) : Tcp.SocketMsg = fault(\"boom \" <> Int.toString(n))\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "fn faulted() : Either(Io.Error, Unit) receiving Msg = {\n"
        "    let listener <- Tcp.listen(\"127.0.0.1\", 0);\n"
        "    let port <- Tcp.port(listener);\n"
        "    let client <- Tcp.connect(\"127.0.0.1\", port, 1000);\n"
        "    let server <- Tcp.accept(listener, 1000);\n"
        "    monitor(Process.fromAddress(server), Ended);\n"
        "    send(adapted(server, boom), 1);\n"
        "    receive {\n"
        "        Ended(Down(=reason, =site)) -> Io.println(Io.show(reason) <> \" \" <> site)\n"
        "    };\n"
        "    Io.println(said(Tcp.read(server, 1000)));\n"
        "    Io.println(said(Tcp.read(client, 1000)));\n"
        "    Tcp.close(client);\n"
        "    Right(Tcp.closeListener(listener))\n"
        "}\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match faulted() {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(_) -> Unit\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"boom 1\") Tcp.accept\nLeft(Io.Closed)\nLeft(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Tcp.accept">>, <<"boom 1">>, false,
                   <<"M.boom:2\nM.faulted:14\n", _/binary>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report §6.5, Appendix E.18: a fault in an adapted address's function
%% over a socket over TLS ends the socket as over TCP: its monitor is told
%% so with its site, a later read answers `Left(Closed)`, and the far end,
%% a socket over TLS of the run's, reads the connection's close. The fault
%% comes once the socket has read the far end's first bytes, its handshake
%% over. Written after the code
tls_fault_ends_a_socket_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               EntryProcess = self(),
               _ = spawn(fun() ->
                             {'Right', Socket} = connect_tls(<<"127.0.0.1">>, Port,
                                                             'Unverified', 5000),
                             {'Right', 'Unit'} = write(Socket, <<"x">>),
                             Self ! {far_read, read(Socket, 5000)},
                             EntryProcess ! done
                         end),
               {'Right', Accepted} = accept(Listener, 5000),
               {'Right', <<"x">>} = read(Accepted, 5000),
               ern_rt:monitor(Accepted, fun(Down) -> {ended, Down} end),
               faulted(Accepted),
               Self ! {ended, receive {ended, Down} -> Down end},
               Self ! {read, read(Accepted, 5000)},
               receive done -> ok end
           end),
    ?assertMatch({'Down', _, {'Fault', <<"boom">>}, <<"Tcp.accept">>}, ern_waits:wait(ended)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(read)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(far_read)).

%% report §8.4, §6.5, Appendix E.18: a bad message foreign code sends
%% through the check in front of a listener ends the listener, which has no
%% wait of Ernest's, as a fault in an adapted address's function does, with
%% the reason `Fault("message does not match Tcp.ListenerMsg")`: its monitor
%% is told so, the fault is reported with an empty trace, since it was met
%% in no code of the program's, and a later call answers `Left(Closed)`.
%% Written before the fix, on which it failed (the log's *A Resource Ends at
%% a Fault*): the listener's loop did not read the fault, and the listener
%% lived on
bad_message_ends_a_listener_test() ->
    {ok, Output} = ern_program:run(['M'],
        "foreign fn sent(listener : Address(Tcp.ListenerMsg), message : Foreign.Term) :"
        " Foreign.Term = \"erlang:send/2\"\n"
        "type Msg = Ended(Down)\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(listener) -> {\n"
        "            monitor(Process.fromAddress(listener), Ended);\n"
        "            let _ = sent(listener, Foreign.term(1));\n"
        "            receive {\n"
        "                Ended(Down(=reason, =site)) ->\n"
        "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
        "            };\n"
        "            Io.println(said(Tcp.port(listener)))\n"
        "        }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"message does not match Tcp.ListenerMsg\") Tcp.listen\n"
                   "Left(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Tcp.listen">>, <<"message does not match Tcp.ListenerMsg">>,
                   false, <<>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report §8.4, §6.5, Appendix E.18: a bad message foreign code sends
%% through the check in front of a socket ends the socket as a fault in an
%% adapted address's function does, with the reason `Fault("message does
%% not match Tcp.SocketMsg")`: its monitor is told so with its site, the
%% fault is reported with an empty trace, a later read answers
%% `Left(Closed)`, and the far end reads the connection's close. Written
%% after the code
bad_message_ends_a_socket_test() ->
    {ok, Output} = ern_program:run(['M'],
        "foreign fn sent(socket : Address(Tcp.SocketMsg), message : Foreign.Term) :"
        " Foreign.Term = \"erlang:send/2\"\n"
        "type Msg = Ended(Down)\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "fn faulted() : Either(Io.Error, Unit) receiving Msg = {\n"
        "    let listener <- Tcp.listen(\"127.0.0.1\", 0);\n"
        "    let port <- Tcp.port(listener);\n"
        "    let client <- Tcp.connect(\"127.0.0.1\", port, 1000);\n"
        "    let server <- Tcp.accept(listener, 1000);\n"
        "    monitor(Process.fromAddress(server), Ended);\n"
        "    let _ = sent(server, Foreign.term(1));\n"
        "    receive {\n"
        "        Ended(Down(=reason, =site)) -> Io.println(Io.show(reason) <> \" \" <> site)\n"
        "    };\n"
        "    Io.println(said(Tcp.read(server, 1000)));\n"
        "    Io.println(said(Tcp.read(client, 1000)));\n"
        "    Tcp.close(client);\n"
        "    Right(Tcp.closeListener(listener))\n"
        "}\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match faulted() {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(_) -> Unit\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"message does not match Tcp.SocketMsg\") Tcp.accept\n"
                   "Left(Io.Closed)\nLeft(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Tcp.accept">>, <<"message does not match Tcp.SocketMsg">>,
                   false, <<>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% Appendix E.18: an `acceptForever` and a `readForever` answer as `accept`
%% and `read` do on a listener or a socket that has ended, `Left(Closed)`,
%% where the close ends it while the call waits in its mailbox, not yet
%% taken, and where it had ended before; each caller returns. Each is held
%% still until both the close and the call wait in its mailbox. A
%% regression test of the rule, before which the first faulted with
%% `callee was closed` and the second with `callee had ended`, as a
%% callForever then did (§6.6)
waits_without_a_time_meet_the_close_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Self ! {listener, met_the_close(Listener, fun close_sent/1, fun accept_forever/1)},
               {'Right', Socket} = connect(FarPort, 2000),
               Self ! {socket, met_the_close(Socket, fun socket_close_sent/1, fun read_forever/1)}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    Met = {{{'Left', 'Closed'}, 'Returned'}, {{'Left', 'Closed'}, 'Returned'}},
    [?assertEqual(Met, ern_waits:wait(Tag)) || Tag <- [listener, socket]].

%% Appendix E.18: a server's acceptor whose next accept comes after the
%% program closed its listener, met once by `accept` and once by
%% `acceptForever`, the program as a user filed it: each answers
%% `Left(Closed)`, each acceptor returns, and nothing is reported. A
%% regression test of the rule, before which the `acceptForever` faulted
%% with `callee had ended`, as a callForever does (§6.6)
accept_forever_after_the_close_test() ->
    {ok, Output} = ern_program:run(['Stop'],
        "// A server's acceptor, whose listener the program closes, met by each accept.\n"
        "type Start = Start\n"
        "\n"
        "export fn main() : Unit receiving Down = {\n"
        "    Io.println(\"accept:        \" <> afterClose(fn(listener) ="
        " Tcp.accept(listener, 1000)));\n"
        "    Io.println(\"acceptForever: \" <> afterClose(Tcp.acceptForever))\n"
        "}\n"
        "\n"
        "// The listener closed, then an acceptor's next accept, and how the acceptor ended.\n"
        "fn afterClose(accept : (Address(Tcp.ListenerMsg)) -> Either(Io.Error,\n"
        "                                                            "
        "Address(Tcp.SocketMsg))) : String receiving Down =\n"
        "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "        Right(listener) -> {\n"
        "            let acceptor = spawn(fn() = acceptAfterStart(listener, accept));\n"
        "            monitor(Process.fromAddress(acceptor), fn(down) = down);\n"
        "            Tcp.closeListener(listener);\n"
        "            send(acceptor, Start);\n"
        "            receive {\n"
        "                Down(=reason) -> Io.show(reason)\n"
        "            }\n"
        "        }\n"
        "      | Left(error) ->\n"
        "            \"cannot listen: \" <> Io.errorText(error)\n"
        "    }\n"
        "\n"
        "fn acceptAfterStart(listener : Address(Tcp.ListenerMsg),\n"
        "                    accept : (Address(Tcp.ListenerMsg)) -> Either(Io.Error,\n"
        "                                                                  "
        "Address(Tcp.SocketMsg))) : Unit receiving Start =\n"
        "    receive {\n"
        "        Start ->\n"
        "            match accept(listener) {\n"
        "                Right(_) -> Io.println(\"  a connection\")\n"
        "              | Left(error) -> Io.println(\"  Left(\" <> Io.show(error) <> \")\")\n"
        "            }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"  Left(Io.Closed)\naccept:        Returned\n"
                   "  Left(Io.Closed)\nacceptForever: Returned\n">>, Output),
    ?assertEqual([], ern_helpers:reported()).

%% What a caller of Call on Address answered, and how it ended, where the
%% close Close sends ends Address while the call waits in its mailbox, and
%% the same of a caller after the close; `none` for a caller that answered
%% nothing.
met_the_close(Address, Close, Call) ->
    Pid = ern_rt:process_of(Address),
    erlang:suspend_process(Pid),
    Close(Address),
    EntryProcess = self(),
    Caller = ern_rt:spawn_monitored(fun() -> EntryProcess ! {met, Call(Address)} end,
                                    fun(Down) -> {down, Down} end, <<"caller">>),
    ok = ern_waits:calling(ern_rt:process_of(Caller)),
    erlang:resume_process(Pid),
    First = called(down),
    _ = ern_rt:spawn_monitored(fun() -> EntryProcess ! {met, Call(Address)} end,
                               fun(Later) -> {later, Later} end, <<"caller">>),
    {First, called(later)}.

%% What the caller whose end is told by Tag answered, which it says before
%% it ends, and how it ended.
called(Tag) ->
    receive
        {Tag, {'Down', _, Reason, _}} ->
            {receive {met, Answer} -> Answer after 0 -> none end, Reason}
    end.

%% Appendix E.18, report §8.6: an accept whose caller has ended before it is
%% answered, an `acceptForever` and an `accept`, is dropped as one that
%% times out is: it takes no connection, the next accept takes the client,
%% and its worker, ended, is no source, so that the program is found
%% deadlocked after. The caller is killed once its accept's worker waits
%% in the host's accept, and the client connects once that worker has
%% ended. A regression test: before the rule, the accept took the
%% connection, whose socket was killed at once, and the next accept timed
%% out
accept_of_an_ended_caller_dropped_test_() ->
    [{timeout, 30, fun() -> ended_callers_accept(Accept) end}
     || Accept <- [fun accept_forever/1, fun(Listener) -> accept(Listener, 60000) end]].

ended_callers_accept(Accept) ->
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   {'Right', Listener} = listen(0),
                   {'Right', Port} = port(Listener),
                   Start = fun() ->
                               ern_rt:spawn_monitored(fun() -> Accept(Listener) end,
                                                      fun(Down) -> {acceptor, Down} end,
                                                      <<"acceptor">>)
                           end,
                   {Acceptor, Worker} = held_by_a_worker(Listener, Start),
                   WorkerRef = erlang:monitor(process, Worker),
                   ern_rt:kill(Acceptor),
                   receive {acceptor, _} -> ok end,
                   Ended = worker_ended(WorkerRef),
                   %% waits in the host's code, the look's foreign code
                   {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
                   ok = gen_tcp:send(Client, <<"x">>),
                   Read = case accept(Listener, 5000) of
                              {'Right', Socket} -> read(Socket, 5000);
                              Refused -> Refused
                          end,
                   Self ! {accepts, {Ended, Read}},
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ended, {'Right', <<"x">>}}, ern_waits:wait(accepts)),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Whether the worker watched by WorkerRef has ended, `alive` where it has
%% not in five seconds, a limit that only a failing test meets.
worker_ended(WorkerRef) ->
    receive {'DOWN', WorkerRef, process, _, _} -> ended after 5000 -> alive end.

%% Report §6.9, Appendix E.18, E.22: an acceptor that a supervisor's group
%% restarts with a sibling, under `OneForAll`, while it waits in
%% `acceptForever` or in `accept`, over TCP and over TLS, serves the first
%% client after its restart: the old run's accept is dropped before the new
%% run begins, its worker ended having taken nothing. The client connects
%% once that worker has ended. A regression test: before the rule, the old
%% run's accept took the client for no one, and the client's read timed out
restarted_acceptor_serves_the_next_client_test_() ->
    Pki = pki(),
    [{timeout, 30,
      fun() -> ?assertEqual({ended, {'Right', <<"hello">>}}, restarted_acceptor(Keys, Accept)) end}
     || Keys <- [none, Pki],
        Accept <- [fun accept_forever/1, fun(Listener) -> accept(Listener, 60000) end]].

%% Whether the old run's worker ended, and what the first client after the
%% restart read, the acceptor accepting on a listener over TCP, or over TLS
%% with Keys, by Accept, which the new run serves by writing `hello`.
restarted_acceptor(Keys, Accept) ->
    Self = self(),
    ok = quiet_host(
           fun() ->
               ern_rt:run_main(
                 fun() ->
                     {'Right', Listener} = listening(Keys, 0),
                     {'Right', Port} = port(Listener),
                     EntryProcess = self(),
                     Acceptor = fun() ->
                                    EntryProcess ! run,
                                    case Accept(Listener) of
                                        {'Right', Socket} ->
                                            _ = write(Socket, <<"hello">>),
                                            close(Socket);
                                        _ ->
                                            'Unit'
                                    end
                                end,
                     Start = fun() -> ern_helpers:supervised(Acceptor) end,
                     {{_, Fault}, Worker} = held_by_a_worker(Listener, Start),
                     receive run -> ok end,
                     WorkerRef = erlang:monitor(process, Worker),
                     Fault(),
                     receive run -> ok end,
                     Ended = worker_ended(WorkerRef),
                     {'Right', Client} = case Keys of
                                             none -> connect(Port, 5000);
                                             _ -> connect_tls(<<"127.0.0.1">>, Port, 'Unverified',
                                                              5000)
                                         end,
                     Self ! {served, {Ended, read(Client, 5000)}},
                     close(Client)
                 end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()}))
           end),
    ern_waits:wait(served).

%% Appendix E.18, report §6.9: a listener closed while it holds an accept
%% it has dropped, whose caller restarted or was killed before the accept
%% was answered, ends, and `closeListener` answers, though the accept's
%% worker would never answer: the worker is held, suspended, and the drop
%% kills it. The drop comes before the close, and while the close waits
%% for the worker. A regression test: before the rule, the close waited
%% for the worker's answer, which it gave for no one once let go
closed_with_a_dropped_accept_test_() ->
    [{timeout, 30,
      fun() -> ?assertEqual({'Unit', killed}, closed_with_a_dropped_accept(How, When)) end}
     || How <- [restart, kill], When <- [before, while]].

%% What `closeListener` answered, `waiting` where it had not in five
%% seconds, and how the dropped accept's worker ended, `alive` where it had
%% not then, the accept dropped How, When the close comes. The worker is
%% let go at the end, should it live.
closed_with_a_dropped_accept(How, When) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               {Acceptor, Worker} = held_by_a_worker(Listener,
                                                     fun() -> dropping(How, Listener) end),
               true = erlang:suspend_process(Worker),
               WorkerRef = erlang:monitor(process, Worker),
               When =:= before andalso dropped(How, Acceptor),
               Closer = ern_rt:spawn(fun() -> EntryProcess ! {closed, close_listener(Listener)} end,
                                     <<"closer">>),
               When =:= while andalso closing(Pid, Closer) andalso dropped(How, Acceptor),
               Closed = receive {closed, C} -> C after 5000 -> waiting end,
               Ended = receive {'DOWN', WorkerRef, process, _, ExitReason} -> ExitReason
                       after 5000 -> alive
                       end,
               Self ! {closed, {Closed, Ended}},
               try erlang:resume_process(Worker) catch error:badarg -> ended end
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(closed).

%% True once the listener Pid has taken the close Closer makes, and waits
%% in it.
closing(Pid, Closer) ->
    ok = ern_waits:calling(ern_rt:process_of(Closer)),
    ok = ern_waits:waiting(Pid),
    true.

%% An acceptor whose `acceptForever` on Listener is dropped How: one that
%% restarts when asked and then returns, telling the entry process, or one
%% that is killed, whose end is told.
dropping(restart, Listener) ->
    EntryProcess = self(),
    Accepting = ern_rt:restarting('Unlimited',
                                  fun() ->
                                      case ern_rt:start_cause() of
                                          'First' -> accept_forever(Listener);
                                          _ -> EntryProcess ! restarted
                                      end
                                  end),
    ern_rt:spawn(Accepting, <<"acceptor">>);
dropping(kill, Listener) ->
    ern_rt:spawn_monitored(fun() -> accept_forever(Listener) end,
                           fun(Down) -> {acceptor, Down} end, <<"acceptor">>).

%% The acceptor's accept dropped: the acceptor asked to restart, or killed,
%% and true once it has restarted or ended.
dropped(restart, Acceptor) ->
    true = ern_rt:ask_restart(ern_rt:process_of(Acceptor)),
    receive restarted -> true end;
dropped(kill, Acceptor) ->
    ern_rt:kill(Acceptor),
    receive {acceptor, _} -> true end.

%% Report §6.9, Appendix E.18, E.22: a reader of a socket that a
%% supervisor's group restarts with a sibling, under `OneForAll`, while it
%% waits in `readForever`, reads every piece the far end sends after its
%% restart: the old run's read is dropped before the new run begins, having
%% taken nothing. Each piece is sent once the reader has read the one
%% before. A regression test: before the rule, the old run's read took the
%% first piece for no one
restarted_reader_reads_every_piece_test_() ->
    {timeout, 30, fun restarted_reader_reads_every_piece/0}.

restarted_reader_reads_every_piece() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       sending(Connection)
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               EntryProcess = self(),
               Reader = fun() ->
                            EntryProcess ! {run, erlang:self()},
                            reading_on(Socket, EntryProcess)
                        end,
               {_, Fault} = ern_helpers:supervised(Reader),
               Pid = receive {run, First} -> First end,
               ok = ern_waits:watching(Socket, Pid),
               Fault(),
               Pid = receive {run, Again} -> Again end,
               %% the socket has taken the old run's drop and the new run's read
               ok = ern_waits:calling(Pid),
               ok = ern_waits:waiting(ern_rt:process_of(Socket)),
               Self ! {pieces, [sent_and_read(FarEnd, Piece)
                                || Piece <- [<<"one">>, <<"two">>, <<"three">>]]}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual([<<"one">>, <<"two">>, <<"three">>], ern_waits:wait(pieces)).

%% What the reader read once the far end was given Piece to send.
sent_and_read(FarEnd, Piece) ->
    FarEnd ! {send, Piece},
    ern_waits:wait(read).

%% A far end that sends each piece it is given, until it is done.
sending(Connection) ->
    receive
        {send, Bytes} -> ok = gen_tcp:send(Connection, Bytes), sending(Connection);
        done -> gen_tcp:close(Connection)
    end.

%% Each piece `readForever` reads of Socket told to Tell, until a `Left`.
reading_on(Socket, Tell) ->
    case read_forever(Socket) of
        {'Right', Bytes} -> Tell ! {read, Bytes}, reading_on(Socket, Tell);
        _ -> 'Unit'
    end.

%% Appendix E.21: `Process.owned` lists a listener or a socket where the
%% process owns it, once, and not where the process only waits in an accept
%% or a read of it, which the listener or the socket watches it for too;
%% after a give, the new owner has the socket listed and the old one,
%% waiting in a read of it, does not. A regression test: before each
%% resource's row named its owner, every listener and socket that watched a
%% process was listed as its, once for each monitor
owned_lists_what_a_process_owns_test_() ->
    [{timeout, 30, fun() -> {Owned, Expected} = owned_while_waiting(Case),
                            ?assertEqual(Expected, Owned)
                   end}
     || Case <- [accept_of_another, accept_of_its_own, read_of_another, read_of_its_own, given]].

%% What `Process.owned` answered, and what it is to answer, of the process
%% Case has wait in an accept or a read: of a listener or a socket the
%% entry process owns, of its own, or of a socket it gave to a keeper, of
%% which the keeper's answer too. The resource has taken the wait once the
%% waiting process is in its call and the resource waits.
owned_while_waiting(Case) ->
    {ok, Far} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Far),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Opened = opened_for_another(Case, FarPort),
               Waiter = ern_rt:spawn(fun() -> waiting_in(Case, Opened, EntryProcess, FarPort) end,
                                     <<"waiter">>),
               {Resource, Keeper} = receive {waits_on, R, K} -> {R, K} end,
               ok = ern_waits:calling(ern_rt:process_of(Waiter)),
               ok = ern_waits:waiting(Resource),
               Self ! {owned, owned_answers(Case, ern_rt:process_of(Waiter), Resource, Keeper)},
               ern_rt:kill(Waiter)
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Far),
    ern_waits:wait(owned).

%% The listener or the socket the entry process opens, and so owns, for
%% another process to wait on, and none where the waiter opens its own.
opened_for_another(accept_of_another, _) ->
    {'Right', Listener} = listen(0),
    Listener;
opened_for_another(read_of_another, FarPort) ->
    {'Right', Socket} = connect(FarPort, 2000),
    Socket;
opened_for_another(_, _) ->
    none.

%% The waiter's wait, on Opened or on what it opens itself, the resource it
%% waits on and its keeper, `none` but for a socket given, told the entry
%% process first.
waiting_in(accept_of_another, Listener, EntryProcess, _) ->
    EntryProcess ! {waits_on, ern_rt:process_of(Listener), none},
    accept_forever(Listener);
waiting_in(accept_of_its_own, none, EntryProcess, _) ->
    {'Right', Listener} = listen(0),
    EntryProcess ! {waits_on, ern_rt:process_of(Listener), none},
    accept_forever(Listener);
waiting_in(read_of_another, Socket, EntryProcess, _) ->
    EntryProcess ! {waits_on, ern_rt:process_of(Socket), none},
    read_forever(Socket);
waiting_in(read_of_its_own, none, EntryProcess, FarPort) ->
    {'Right', Socket} = connect(FarPort, 2000),
    EntryProcess ! {waits_on, ern_rt:process_of(Socket), none},
    read_forever(Socket);
waiting_in(given, none, EntryProcess, FarPort) ->
    {'Right', Socket} = connect(FarPort, 2000),
    Keeper = ern_rt:spawn(fun() -> receive _ -> 'Unit' end end, <<"keeper">>),
    _ = (ern_named:function('ern@tcp', give))(Socket, ern_rt:process_of(Keeper)),
    EntryProcess ! {waits_on, ern_rt:process_of(Socket), ern_rt:process_of(Keeper)},
    read_forever(Socket).

%% What `Process.owned` answered of the waiter, and of the keeper for a
%% socket given, beside what it is to answer.
owned_answers(given, Waiter, Socket, Keeper) ->
    {{process_owned(Waiter), process_owned(Keeper)}, {[], [Socket]}};
owned_answers(Case, Waiter, Resource, none) when Case =:= accept_of_its_own;
                                                 Case =:= read_of_its_own ->
    {process_owned(Waiter), [Resource]};
owned_answers(_, Waiter, _, none) ->
    {process_owned(Waiter), []}.

%% Appendix E.21, E.28: a process that does not own a listener has an
%% accept on it answered, a connection, and the listener has not yet taken
%% its worker's end, so that it watches the process still: `Process.owned`
%% of the process lists the socket it accepted and not the listener. The
%% listener is suspended from before the connection until after the read.
%% A regression test: before each resource's row named its owner, the
%% process read as the listener's owner until the listener took the
%% worker's end, and an evaluator that ended then lived on until the
%% listener ended
owned_once_an_accept_is_answered_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               Pid = ern_rt:process_of(Listener),
               EntryProcess = self(),
               Start = fun() ->
                           ern_rt:spawn(fun() ->
                                            {'Right', Socket} = accept(Listener, 60000),
                                            EntryProcess ! {accepted, ern_rt:process_of(Socket)},
                                            ern_waits:forever()
                                        end, <<"acceptor">>)
                       end,
               {Acceptor, _} = held_by_a_worker(Listener, Start),
               true = erlang:suspend_process(Pid),
               %% waits in the host's code, the look's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               Socket = receive {accepted, S} -> S end,
               Owned = process_owned(ern_rt:process_of(Acceptor)),
               true = erlang:resume_process(Pid),
               Self ! {owned, {Owned, [Socket]}},
               gen_tcp:close(Client)
           end, <<"main">>, ern_helpers:quiet()),
    {Owned, Expected} = ern_waits:wait(owned),
    ?assertEqual(Expected, Owned).

%% Appendix E.21: `Process.owned` itself.
process_owned(Pid) ->
    (ern_named:function('ern@process', owned))(Pid).

%% Appendix E.18, report §8.6: a `readForever` whose caller has ended before
%% it is answered is dropped as a `read` is, the bytes that arrive after it
%% the next read's, and its count as a source ends with it, so that the
%% program is found deadlocked after. Written with the requests, as
%% read_of_an_ended_caller_dropped_test is
read_forever_of_an_ended_caller_dropped_test() ->
    dropped_read(fun read_forever/1, fun read_forever/1).

%% report §8.6: a socket killed while a read waits on it holds no source,
%% so the deadlock of what is left is still found. A regression test for
%% the count of sources, which a killed holder could leave up for good
killed_socket_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Result = ern_rt:run_main(
               fun() ->
                   {'Right', Socket} = connect(Port, 2000),
                   Reader = ern_rt:spawn(fun() -> read(Socket, 100000) end,
                                         <<"reader">>),
                   ern_rt:monitor(Reader, fun(Down) -> {down, Down} end),
                   %% the socket has taken the read, and counts it, as it is
                   %% killed
                   ok = ern_waits:watching(Socket, ern_rt:process_of(Reader)),
                   ern_rt:kill(Socket),
                   receive {down, _} -> ok end,
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Appendix E.18, report §8.6: a read whose caller has ended before it is
%% answered is dropped as one that times out is, the bytes that arrive after
%% it the next read's, and its count as a source ends with it, so that the
%% program is found deadlocked after. A regression test: before the rule,
%% the read took the bytes for its ended caller; a read that waits for a
%% handshake, dropped the same way, and a caller that ends while the bytes
%% are on their way, before the socket has its `DOWN`, are not covered
read_of_an_ended_caller_dropped_test() ->
    dropped_read(fun(Socket) -> read(Socket, 60000) end, fun(Socket) -> read(Socket, 2000) end).

%% A reader killed in its Read of a socket, which the socket watches, and
%% once the socket no longer does, Next, which reads the bytes the far end
%% sends after the end; the program is found deadlocked after.
dropped_read(Read, Next) ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive go -> ok end,
                       ok = gen_tcp:send(Connection, <<"x">>),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    Result = ern_rt:run_main(
               fun() ->
                   {'Right', Socket} = connect(Port, 2000),
                   Reader = ern_rt:spawn_monitored(fun() -> Read(Socket) end,
                                                   fun(Down) -> {reader, Down} end,
                                                   <<"reader">>),
                   Pid = ern_rt:process_of(Reader),
                   ok = ern_waits:watching(Socket, Pid),
                   ern_rt:kill(Reader),
                   receive {reader, _} -> ok end,
                   %% so that its `DOWN` comes before the bytes
                   ok = ern_waits:unwatched(Socket, Pid),
                   FarEnd ! go,
                   Self ! {read, Next(Socket)},
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({'Right', <<"x">>}, ern_waits:wait(read)),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Appendix E.18: bytes that come for a read whose caller has ended, before
%% the socket's process has the caller's `DOWN`, wait for the next read, the
%% host asked whether the caller lives before they are answered. The window
%% is made here: the socket's process is held still while the test gives it
%% the message the host's socket would send, and the reader is killed, so
%% that the bytes come before the `DOWN`. A regression test: before the
%% rule, the bytes went to the ended reader and the next read timed out; a
%% caller that ends with its answer in its mailbox is every call's, and not
%% covered
bytes_ahead_of_the_down_kept_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               HostSocket = host_socket(Socket),
               Pid = ern_rt:process_of(Socket),
               Reader = ern_rt:spawn_monitored(fun() -> read(Socket, 60000) end,
                                               fun(Down) -> {reader, Down} end, <<"reader">>),
               ok = ern_waits:watching(Pid, ern_rt:process_of(Reader)),
               erlang:suspend_process(Pid),
               Pid ! {tcp, HostSocket, <<"x">>},
               ern_rt:kill(Reader),
               receive {reader, _} -> ok end,
               erlang:resume_process(Pid),
               Self ! {read, read(Socket, 1000)}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({'Right', <<"x">>}, ern_waits:wait(read)).

%% Appendix E.18, report §8.6: a port out of range is answered as an error,
%% `Invalid`, by `listen` and `connect` alike, and the program is still found
%% deadlocked after. A regression test: the host raised, the request was
%% never answered, and a connect left its wait counted for good, so no
%% deadlock was found again
port_out_of_range_test() ->
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   Self ! {listened, listen(70000)},
                   Self ! {connected, connect(70000, 1000)},
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    Refused = {'Left', 'Invalid'},
    ?assertEqual(Refused, ern_waits:wait(listened)),
    ?assertEqual(Refused, ern_waits:wait(connected)),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Appendix E.18: a connect to a port where nothing listens, which the far
%% end refuses, answers `Refused`. A regression test, written after the code
connect_refused_test() ->
    {ok, Held} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Held),
    ok = gen_tcp:close(Held),
    Self = self(),
    ok = ern_rt:run_main(fun() -> Self ! {connected, connect(Port, 2000)} end,
                         <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Left', 'Refused'}, ern_waits:wait(connected)).

%% Appendix E.18: a host that holds U+0000 names none, `Invalid`, by
%% `listen` and `connect` alike, and the program is still found deadlocked
%% after. A regression test: the host raised an exit the worker did not
%% catch, the caller waited for good, and no deadlock was found
host_with_nul_test() ->
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   Self ! {listened, listen(<<"127.0.0.1", 0, "evil">>, 0)},
                   Self ! {connected, connect(<<"127.0.0.1", 0, "evil">>, 1, 1000)},
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    Refused = {'Left', 'Invalid'},
    ?assertEqual(Refused, ern_waits:wait(listened)),
    ?assertEqual(Refused, ern_waits:wait(connected)),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Appendix E.18: `connect` reaches the address its host names, IPv6's
%% too. A regression test: the host's name went to the host without its
%% family, and `::1` was answered `Other("non-existing domain")`
connect_ipv6_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(<<"::1">>, 0),
               {'Right', Port} = port(Listener),
               Self ! {connected, ern_helpers:side(connect(<<"::1">>, Port, 2000))}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual('Right', ern_waits:wait(connected)).

%% Appendix E.18: a listener takes connections of its address's family
%% alone, so one on "::" and one on "0.0.0.0" stand on one port together,
%% whichever opens first, and each socket's `remote` reads an address of
%% its connection's family. A regression test: "::" took IPv4 connections
%% too, as ::ffff:127.0.0.1, and "0.0.0.0" beside it was answered
%% `Other("address already in use")`. It does not cover an interface other
%% than the loopback's, nor a machine without IPv6, where it says so.
%%
%% Another socket of the machine, a connection's in TIME-WAIT among them,
%% can hold in the other family the port the host gives the first listener
%% of a pair, and the second is then refused as the regression refused it.
%% So a refusal is read again: under the regression a listener on "::"
%% takes an IPv4 connection, and the refusal fails the test; where none
%% takes one, the port was another socket's, and the test takes a new pair
%% of ports.
%%
%% The retries end at the first pair that stands or at a refusal the
%% regression made; where every port the host gives is held, the test's
%% time limit ends them. A refusal of another cause, which no listener's
%% taking the other family explains, is read as another socket's: one that
%% meets every pair cancels the test at its time limit in place of failing
%% it with the refusal, and one that meets some pairs alone is not covered
listen_of_one_family_test() ->
    with_ipv6_loopback(
      fun() ->
          Self = self(),
          ok = ern_rt:run_main(
                 fun() ->
                     {'Right', {Six, Four, Port}} = beside(<<"::">>, <<"0.0.0.0">>),
                     {'Right', _} = connect(<<"127.0.0.1">>, Port, 2000),
                     {'Right', FromFour} = accept(Four, 2000),
                     {'Right', _} = connect(<<"::1">>, Port, 2000),
                     {'Right', FromSix} = accept(Six, 2000),
                     Self ! {remotes, {remote(FromFour), remote(FromSix)}},
                     Self ! {six_second, ern_helpers:side(beside(<<"0.0.0.0">>, <<"::">>))}
                 end, <<"main">>, ern_helpers:quiet()),
          ?assertMatch({{'Right', {'Endpoint', <<"127.0.0.1">>, _}},
                        {'Right', {'Endpoint', <<"::1">>, _}}}, ern_waits:wait(remotes)),
          ?assertEqual('Right', ern_waits:wait(six_second))
      end).

%% Appendix E.18: `remote` writes its host as the host writes an address,
%% however it was dialed: an IPv6 address in lower case with its longest
%% run of zero groups as `::`, and an IPv4-mapped one's last 32 bits
%% dotted. Written after the code. The loopback's addresses alone are
%% dialed, so a run of zero groups shorter than another, and a zone, which
%% a link-local address alone carries, are not covered, nor a machine
%% without IPv6, where it says so
remote_writes_the_hosts_address_test() ->
    with_ipv6_loopback(
      fun() ->
          Self = self(),
          ok = ern_rt:run_main(
                 fun() ->
                     Self ! {remotes,
                             [remote_dialed(Listening, Dialed)
                              || {Listening, Dialed} <- [{<<"::1">>, <<"0:0:0:0:0:0:0:1">>},
                                                         {<<"::1">>, <<"0000::0001">>},
                                                         {<<"127.0.0.1">>,
                                                          <<"0:0:0:0:0:FFFF:7F00:1">>},
                                                         {<<"127.0.0.1">>,
                                                          <<"::FFFF:127.0.0.1">>}]]}
                 end, <<"main">>, ern_helpers:quiet()),
          ?assertEqual([<<"::1">>, <<"::1">>, <<"::ffff:127.0.0.1">>, <<"::ffff:127.0.0.1">>],
                       ern_waits:wait(remotes))
      end).

%% The host `remote` reads of a connection to a listener on Listening,
%% dialed as Dialed.
remote_dialed(Listening, Dialed) ->
    {'Right', Listener} = listen(Listening, 0),
    {'Right', Port} = port(Listener),
    {'Right', Client} = connect(Dialed, Port, 2000),
    {'Right', Server} = accept(Listener, 2000),
    {'Right', {'Endpoint', Host, Port}} = remote(Client),
    [close(Socket) || Socket <- [Client, Server]],
    close_listener(Listener),
    Host.

%% Appendix E.18: a listener on First at the port the host gives it and
%% one on Second at that port, with the port; or the refusal of the second
%% where a listener on "::" takes an IPv4 connection. A port in use where
%% none takes one was held by another socket of the machine, and a new pair
%% is taken in place of this one, which is closed.
beside(First, Second) ->
    {'Right', Listener} = listen(First, 0),
    {'Right', Port} = port(Listener),
    case listen(Second, Port) of
        {'Right', Beside} ->
            {'Right', {Listener, Beside, Port}};
        {'Left', {'Other', <<"address already in use">>}} = Refused ->
            'Unit' = close_listener(Listener),
            case takes_ipv4() of
                true -> Refused;
                false -> beside(First, Second)
            end;
        Refused ->
            Refused
    end.

%% Appendix E.18: whether a new listener on "::" takes an IPv4 connection,
%% which one of IPv6's family alone never does: the connect to its port is
%% refused, or reaches another socket that holds the port in IPv4's family,
%% and the listener's accept answers `Timeout` in the time the test gives
%% each accept, where a listener that takes it answers at once.
takes_ipv4() ->
    {'Right', Six} = listen(<<"::">>, 0),
    {'Right', Port} = port(Six),
    Taken = case connect(<<"127.0.0.1">>, Port, 2000) of
                {'Right', Socket} ->
                    Accepted = ern_helpers:side(accept(Six, 2000)),
                    'Unit' = close(Socket),
                    Accepted =:= 'Right';
                {'Left', _} ->
                    false
            end,
    'Unit' = close_listener(Six),
    Taken.

%% Appendix E.18: an IPv4 address written as IPv6's, ::ffff:127.0.0.1, is
%% one a listener of IPv6's family alone takes no connection at, which the
%% host refuses, `Invalid`. Written after the code, a regression test of
%% the place E.18 is silent on
listen_on_a_mapped_address_test() ->
    with_ipv6_loopback(
      fun() ->
          Self = self(),
          ok = ern_rt:run_main(fun() -> Self ! {listened, listen(<<"::ffff:127.0.0.1">>, 0)} end,
                               <<"main">>, ern_helpers:quiet()),
          ?assertEqual({'Left', 'Invalid'}, ern_waits:wait(listened))
      end).

%% Runs Test where the machine has IPv6's loopback, and says it did not
%% where it has none.
with_ipv6_loopback(Test) ->
    case gen_tcp:listen(0, [inet6, {ip, {0, 0, 0, 0, 0, 0, 0, 1}}]) of
        {ok, Socket} ->
            ok = gen_tcp:close(Socket),
            Test();
        {error, _} ->
            io:format(user, "  no IPv6 loopback; a listener's family was not checked.~n", [])
    end.

%% Appendix E.18: a listener reuses its address, so a server that closed
%% its side of a connection first, which leaves the port's connection
%% closing, listens on the port again at once. Written after the code, a
%% test of what E.18 now states
listen_again_while_closing_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               EntryProcess = self(),
               %% the client holds its side open until the port is listened
               %% on again, so that the server's side closes first
               Client = spawn(fun() ->
                                  EntryProcess ! {client, connect(Port, 2000)},
                                  receive done -> ok end
                              end),
               {'Right', Socket} = accept(Listener, 2000),
               receive {client, {'Right', _}} -> ok end,
               MonitorRef = erlang:monitor(process, ern_rt:process_of(Socket)),
               'Unit' = close(Socket),
               'Unit' = close_listener(Listener),
               ern_rt:timed(),
               receive {'DOWN', MonitorRef, process, _, _} -> ok end,
               ern_rt:untimed(),
               Self ! {again, ern_helpers:side(listen(Port))},
               Client ! done
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual('Right', ern_waits:wait(again)).

%% Appendix E.1, E.18: a reason of the host's that no constructor of
%% Io.Error names is answered in the host's words, a port already in use
%% "address already in use". A regression test: `Other` held the code,
%% "eaddrinuse"; it does not cover a reason the host has no words for,
%% which keeps its printed form
port_in_use_test() ->
    {ok, Taken} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Taken),
    Self = self(),
    ok = ern_rt:run_main(fun() -> Self ! {listened, listen(Port)} end, <<"main">>,
                         ern_helpers:quiet()),
    gen_tcp:close(Taken),
    ?assertEqual({'Left', {'Other', <<"address already in use">>}}, ern_waits:wait(listened)).

%% Appendix E.18: a listener listens on the interface its host names, the
%% loopback alone for "127.0.0.1". A regression test: `listen` took the
%% port alone and listened on every interface, 127.0.0.2's among them
listen_on_the_named_interface_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Listener} = listen(<<"127.0.0.1">>, 0),
               {'Right', Port} = port(Listener),
               %% waits in a test's code, the host's to the deadlock detector
               Self ! {loopback, reach("127.0.0.1", Port)},
               Self ! {other, reach("127.0.0.2", Port)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(ok, ern_waits:wait(loopback)),
    ?assertMatch({error, _}, ern_waits:wait(other)).

reach(Host, Port) ->
    case gen_tcp:connect(Host, Port, [binary, {active, false}], 1000) of
        {ok, Socket} -> gen_tcp:close(Socket);
        Error -> Error
    end.

%% report Appendix E.18: a write answered holds no timer: one the socket
%% took before its milliseconds pass cancels the timer it armed, which the
%% socket does once its writer has told it, after the answer. A regression
%% test: the timer stayed armed and answered `Left(Timeout)` to a reply
%% already answered
answered_write_holds_no_timer_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Pid = ern_rt:process_of(Socket),
               Write = fun() -> write(Socket, <<"x">>, 600000) end,
               %% the writer has told the socket once it waits again, and
               %% the socket has taken that once it waits with nothing left
               Told = fun() ->
                          ok = ern_waits:waiting(writer(Socket)),
                          ern_waits:until(Pid, fun(Status) ->
                                                   Status =:= waiting
                                                       andalso erlang:process_info(
                                                                 Pid, message_queue_len)
                                                                   =:= {message_queue_len, 0}
                                               end)
                      end,
               Self ! {timers, ern_waits:timers(Pid, Write, Told)}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {Written, Armed, Canceled} = ern_waits:wait(timers),
    ?assertEqual({'Right', 'Unit'}, Written),
    ?assertEqual({1, Armed}, {length(Armed), Canceled}).

%% Appendix E.18: a write the far end holds back holds up no read of the
%% socket, and the read's time limit holds. A regression test: the
%% socket's process wrote itself, and a read behind a write that waited
%% waited with it, past its limit
write_holds_up_no_read_test_() ->
    {timeout, 60, fun write_holds_up_no_read/0}.

write_holds_up_no_read() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    %% the far end accepts and never reads
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               %% the host queues one write whole and holds the next back
               Chunk = binary:copy(<<0>>, 1024 * 1024),
               EntryProcess = erlang:self(),
               Flood = fun() ->
                           [begin write(Socket, Chunk), EntryProcess ! wrote end
                            || _ <- lists:seq(1, 64)]
                       end,
               Flooding = ern_rt:spawn(Flood, <<"flood">>),
               %% the first write is taken whole, and the flood then waits on
               %% the next, which the host holds back
               ern_rt:timed(),
               receive wrote -> ok end,
               ok = ern_waits:waiting(ern_rt:process_of(Flooding)),
               ern_rt:untimed(),
               Before = erlang:monotonic_time(millisecond),
               Read = read(Socket, 300),
               Self ! {read, Read, erlang:monotonic_time(millisecond) - Before}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {read, Read, Took} = receive {read, _, _} = Message -> Message after 10000 -> timeout end,
    ?assertEqual({'Left', 'Timeout'}, Read),
    ?assert(Took < 2000).

%% Appendix E.18: the socket takes a write whole, whatever its size, and a
%% write behind one the host holds back waits, at most its milliseconds. A
%% regression test, written with the sentence: the 8 MB pass the kernel's
%% buffer for the socket, so the host holds the rest and the byte waits
write_taken_whole_test_() ->
    {timeout, 60, fun write_taken_whole/0}.

write_taken_whole() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    %% the far end accepts and never reads
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive done -> gen_tcp:close(Connection) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Whole = write(Socket, binary:copy(<<0>>, 8 * 1024 * 1024)),
               Before = erlang:monotonic_time(millisecond),
               Behind = ern_rt:call_forever(Socket, fun(Reply) -> {'Write', <<1>>, 300, Reply} end),
               Self ! {written, Whole, Behind, erlang:monotonic_time(millisecond) - Before}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {written, Whole, Behind, Took} =
        receive {written, _, _, _} = Message -> Message after 10000 -> timeout end,
    ?assertEqual({'Right', 'Unit'}, Whole),
    ?assertEqual({'Left', 'Timeout'}, Behind),
    ?assert(Took < 2000).

%% Appendix E.18: a read over TCP answers one piece, at most 9216 bytes,
%% the host's buffer for the socket, though more has arrived, and all that
%% was written is read, in order. The far end has written half a megabyte,
%% many pieces, before the first read. A regression test, written after the
%% sentence, whose probe found the host so; it does not cover a buffer of
%% another size, which nothing in Ernest sets
read_answers_a_piece_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Written = rand:bytes(512 * 1024),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               FarEnd = spawn(fun() ->
                                  {ok, Accepted} = gen_tcp:accept(Listen),
                                  ok = gen_tcp:send(Accepted, Written),
                                  EntryProcess ! written,
                                  receive done -> gen_tcp:close(Accepted) end
                              end),
               {'Right', Socket} = connect(Port, 2000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive written -> ok end,
               Self ! {pieces, pieces(Socket, byte_size(Written))},
               FarEnd ! done
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    Pieces = ern_waits:wait(pieces),
    ?assertEqual({true, ?TCP_PIECE},
                 {iolist_to_binary(Pieces) =:= Written, lists:max(sizes(Pieces))}).

%% Appendix E.18: what had arrived before the far end closed is read before
%% a read answers `Left(Closed)`. The far end writes 20000 bytes, more than
%% two pieces, which its kernel takes whole, closes, and ends, and the reads
%% begin once it has. A regression test, written after the sentence, whose
%% probe found the host so; socket_lives_until_closed holds a byte that came
%% before the close, and this the close behind more than one piece
read_before_the_close_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Written = rand:bytes(20000),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% watched before it accepts, so that its end is seen
               {FarEnd, FarRef} =
                   spawn_monitor(fun() ->
                                     {ok, Accepted} = gen_tcp:accept(Listen),
                                     ok = gen_tcp:send(Accepted, Written),
                                     %% nothing is left for the host to send,
                                     %% so the close goes out behind the
                                     %% bytes at once
                                     {ok, [{send_pend, 0}]} =
                                         inet:getstat(Accepted, [send_pend]),
                                     ok = gen_tcp:close(Accepted)
                                 end),
               {'Right', Socket} = connect(Port, 2000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive {'DOWN', FarRef, process, FarEnd, Ended} -> Self ! {far_end, Ended} end,
               Self ! {reads, reads(Socket)}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    ?assertEqual(normal, ern_waits:wait(far_end)),
    {Pieces, Last} = ern_waits:wait(reads),
    ?assertEqual({true, {'Left', 'Closed'}}, {iolist_to_binary(Pieces) =:= Written, Last}).

%% Appendix E.18: a connection the far end closes has closed once the host
%% learns of it, which on a socket nothing reads is as a write fails: the
%% first write after the far end's close answers `Right(Unit)`, its byte
%% lost, and once the far end's kernel has refused what came, a write
%% answers `Left(Closed)`, and so does a read. The writes are made one after
%% another until one answers otherwise, which the refusal ends. A regression
%% test, written after the sentence, whose probe found the host so; it does
%% not cover a socket over TLS, whose host takes the handshake and a piece
%% ahead of the reads
write_after_the_far_ends_close_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% watched before it accepts, so that its end is seen
               {FarEnd, FarRef} = spawn_monitor(fun() ->
                                                    {ok, Accepted} = gen_tcp:accept(Listen),
                                                    ok = gen_tcp:close(Accepted)
                                                end),
               {'Right', Socket} = connect(Port, 2000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive {'DOWN', FarRef, process, FarEnd, Ended} -> Self ! {far_end, Ended} end,
               Writes = written_until_refused(Socket),
               Self ! {after_close, {Writes, read(Socket, 1000)}}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    ?assertEqual(normal, ern_waits:wait(far_end)),
    {[First | _] = Writes, Read} = ern_waits:wait(after_close),
    ?assertEqual({{'Right', 'Unit'}, {'Left', 'Closed'}, {'Left', 'Closed'}},
                 {First, lists:last(Writes), Read}).

%% The answers of one-byte writes to Socket, one after another, until one is
%% not `Right(Unit)`, which is the last.
written_until_refused(Socket) ->
    case write(Socket, <<"x">>, 1000) of
        {'Right', 'Unit'} = Taken -> [Taken | written_until_refused(Socket)];
        Answer -> [Answer]
    end.

%% Appendix E.18: a socket nobody reads holds the far end, over TCP and over
%% TLS: once the kernel's buffers at both ends are full, the far end's write
%% answers `Left(Timeout)` at its milliseconds, though no read is made, the
%% writes before it taken. A regression test, written after the sentence,
%% whose probe found the host so; it does not cover how much the buffers
%% hold, which the kernel grows
unread_socket_holds_the_far_end_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               Held = [begin
                           {Answers, _, FarEnd} = unread(Kind, Server),
                           FarEnd ! done,
                           Answers
                       end || Kind <- [plain, tls]],
               Self ! {held, Held}
           end),
    [{TakenPlain, Plain}, {TakenTls, Tls}] = ern_waits:wait(held),
    ?assertEqual({'Left', 'Timeout'}, Plain),
    ?assertEqual({'Left', 'Timeout'}, Tls),
    ?assert(TakenPlain > 0 andalso TakenTls > 0).

%% A connection over Kind whose accepted end nobody reads, and its far end, a
%% process that connects and writes until a write is not taken in HELD
%% milliseconds: the bytes the far end's writes took before it and its
%% answer, the accepted socket, and the far end, which keeps its socket until
%% told `done`.
unread(Kind, Server) ->
    {'Right', Listener} = case Kind of
                              plain -> listen(0);
                              tls -> listen_tls(0, Server)
                          end,
    {'Right', Port} = port(Listener),
    EntryProcess = self(),
    FarEnd = spawn(fun() ->
                       {'Right', Socket} =
                           case Kind of
                               plain -> connect(Port, 5000);
                               tls -> connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 5000)
                           end,
                       EntryProcess ! {held, filled(Socket, binary:copy(<<0>>, 65536), 0)},
                       receive done -> ok end
                   end),
    {'Right', Accepted} = accept(Listener, 5000),
    %% a wait in a test's code, the host's to the deadlock detector
    receive {held, Answers} -> {Answers, Accepted, FarEnd} end.

%% Writes Chunk to Socket until a write is not taken in HELD milliseconds:
%% the bytes the writes before it took, counted from Taken, and its answer.
filled(Socket, Chunk, Taken) ->
    case write(Socket, Chunk, ?HELD) of
        {'Right', 'Unit'} -> filled(Socket, Chunk, Taken + byte_size(Chunk));
        Answer -> {Taken, Answer}
    end.

%% The pieces the reads of Socket answer until Count bytes are read, in order.
pieces(Socket, Count) ->
    pieces(Socket, Count, []).

pieces(_, Count, Pieces) when Count =< 0 ->
    lists:reverse(Pieces);
pieces(Socket, Count, Pieces) ->
    {'Right', Piece} = read(Socket, 5000),
    pieces(Socket, Count - byte_size(Piece), [Piece | Pieces]).

%% The pieces the reads of Socket answer until one answers a Left, in order,
%% and that Left.
reads(Socket) ->
    reads(Socket, []).

reads(Socket, Pieces) ->
    case read(Socket, 5000) of
        {'Right', Piece} -> reads(Socket, [Piece | Pieces]);
        Left -> {lists:reverse(Pieces), Left}
    end.

sizes(Pieces) ->
    [byte_size(Piece) || Piece <- Pieces].

%% Appendix E.18: a line read answers the bytes through the next line feed,
%% as they arrived: a line with its line feed, a carriage return before it
%% kept, the lines of one write one at a time, and a line of 20000 bytes
%% written in two halves, which the host hands over in pieces of at most
%% 9216 bytes, whole; and once the far end has closed, `Left(Closed)`.
%% Written with the function
read_line_answers_lines_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Long = <<(binary:copy(<<"x">>, 19999))/binary, "\n">>,
    <<First:10000/binary, Second/binary>> = Long,
    Written = [<<"one\n">>, <<"two\r\n">>, <<"a\nbb\nccc\n">>, First, Second],
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               [FarEnd ! {send, Bytes} || Bytes <- Written],
               Lines = [read_line(Socket, 65536, 5000) || _ <- lists:seq(1, 6)],
               FarEnd ! done,
               Self ! {lines, {Lines, read_line(Socket, 65536, 5000)}}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    Expected = [<<"one\n">>, <<"two\r\n">>, <<"a\n">>, <<"bb\n">>, <<"ccc\n">>, Long],
    ?assertEqual({[{'Right', Line} || Line <- Expected], {'Left', 'Closed'}},
                 ern_waits:wait(lines)).

%% Appendix E.18: a line a program keeps keeps at most twice its bytes, as a
%% line of the host's line mode keeps its own: each of 50 lines of 100 bytes
%% written at once, which the host hands over in pieces of many lines, and
%% the bytes a read takes after a line. A piece no line read cut is the
%% host's own. Written with the code, a test of a place E.18 is silent on
line_keeps_its_own_bytes_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Line = <<(binary:copy(<<"x">>, 99))/binary, "\n">>,
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Kept = fun({'Right', Bytes}) ->
                              {byte_size(Bytes), binary:referenced_byte_size(Bytes)}
                      end,
               FarEnd ! {send, binary:copy(Line, 50)},
               Lines = [Kept(read_line(Socket, 1000, 5000)) || _ <- lists:seq(1, 50)],
               FarEnd ! {send, binary:copy(Line, 50)},
               First = Kept(read_line(Socket, 1000, 5000)),
               Rest = Kept(read(Socket, 5000)),
               FarEnd ! {send, binary:copy(<<"p">>, 5000)},
               Piece = Kept(read(Socket, 5000)),
               FarEnd ! done,
               Self ! {kept, {[First | Lines], Rest, Piece}}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    {Lines, {RestSize, RestKept}, {PieceSize, PieceKept}} = ern_waits:wait(kept),
    ?assertEqual([], [Kept || {Size, Kept} <- Lines, Size =/= 100 orelse Kept > 200]),
    ?assert(RestKept =< 2 * RestSize),
    ?assertEqual(PieceSize, PieceKept).

%% Appendix E.18: a line read answers at most its limit, the line feed
%% counted: a longer line comes in parts of the limit, the rest the next
%% read's, a line of the limit with its line feed comes whole, and one a
%% byte longer comes without it, the line feed alone the next read's. A
%% limit below 1 answers `Left(Invalid)`, on an open socket and on one that
%% has ended, the forever twin's too, but with a time of 0 `Left(Timeout)`
%% first (E.0 shape rule 8). Written with the functions
read_line_limit_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               FarEnd ! {send, <<"abcdefghi\nabc\nabcd\n">>},
               Parts = [read_line(Socket, 4, 5000) || _ <- lists:seq(1, 6)],
               Open = [read_line(Socket, 0, 5000), read_line(Socket, -1, 5000),
                       read_line_forever(Socket, 0), read_line(Socket, 0, 0)],
               close(Socket),
               Ended = [read_line(Socket, 0, 5000), read_line_forever(Socket, 0),
                        read_line(Socket, 0, 0), read_line(Socket, 4, 5000)],
               Self ! {limits, {Parts, Open, Ended}}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    Invalid = {'Left', 'Invalid'},
    Timeout = {'Left', 'Timeout'},
    ?assertEqual({[{'Right', Part} || Part <- [<<"abcd">>, <<"efgh">>, <<"i\n">>, <<"abc\n">>,
                                               <<"abcd">>, <<"\n">>]],
                  [Invalid, Invalid, Invalid, Timeout],
                  [Invalid, Invalid, Timeout, {'Left', 'Closed'}]},
                 ern_waits:wait(limits)).

%% Appendix E.18: the bytes the far end wrote after its last line feed,
%% before it closed, are answered as a line, cut by the limit as any line
%% is, and then each read answers `Left(Closed)`. The reads begin once the
%% far end has ended. Written with the function
read_line_before_the_close_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               FarRef = erlang:monitor(process, FarEnd),
               {'Right', Socket} = connect(Port, 2000),
               FarEnd ! {send, <<"done\nabcdef">>},
               FarEnd ! done,
               %% a wait in a test's code, the host's to the deadlock detector
               receive {'DOWN', FarRef, process, FarEnd, _} -> ok end,
               Self ! {lines, [read_line(Socket, 100, 5000), read_line(Socket, 4, 5000),
                               read_line(Socket, 100, 5000), read_line(Socket, 100, 5000),
                               read(Socket, 5000)]}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    Closed = {'Left', 'Closed'},
    ?assertEqual([{'Right', <<"done\n">>}, {'Right', <<"abcd">>}, {'Right', <<"ef">>}, Closed,
                  Closed],
                 ern_waits:wait(lines)).

%% Appendix E.18: what the socket holds is still read after a write has
%% answered `Left(Closed)`: the line after the one a line read answered,
%% which came in one piece with it, and then `Left(Closed)`. The far end
%% writes two lines and closes, and the writes after the line read meet
%% its close. Written with the function; read_after_a_failed_write covers
%% the piece a read that timed out left
line_read_after_a_failed_write_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% watched before it accepts, so that its end is seen
               {FarEnd, FarRef} =
                   spawn_monitor(fun() ->
                                     {ok, Accepted} = gen_tcp:accept(Listen),
                                     ok = gen_tcp:send(Accepted, <<"a\nb\n">>),
                                     {ok, [{send_pend, 0}]} = inet:getstat(Accepted, [send_pend]),
                                     ok = gen_tcp:close(Accepted)
                                 end),
               {'Right', Socket} = connect(Port, 2000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive {'DOWN', FarRef, process, FarEnd, _} -> ok end,
               First = read_line(Socket, 100, 5000),
               Refused = lists:last(written_until_refused(Socket)),
               Self ! {lines, [First, Refused, read_line(Socket, 100, 5000),
                               read_line(Socket, 100, 5000)]}
           end, <<"main">>, ern_helpers:quiet()),
    gen_tcp:close(Listen),
    Closed = {'Left', 'Closed'},
    ?assertEqual([{'Right', <<"a\n">>}, Closed, {'Right', <<"b\n">>}, Closed],
                 ern_waits:wait(lines)).

%% Appendix E.18: a line read waiting as `close` ends the socket answers
%% `Left(Closed)`, though the socket holds the start of its line, as a call
%% waiting on a socket that ends does. Written with the function
line_read_waiting_at_the_close_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() ->
                                         EntryProcess ! {line, read_line(Socket, 100, 60000)}
                                     end, <<"reader">>),
               Pid = ern_rt:process_of(Socket),
               ok = ern_waits:watching(Pid, ern_rt:process_of(Reader)),
               taken_by_the_socket(Pid, FarEnd, <<"abc">>),
               close(Socket),
               %% a wait in a test's code, the host's to the deadlock detector
               Self ! {line, receive {line, Line} -> Line end}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(line)).

%% Appendix E.18: the bytes after a line wait in the socket for the next
%% read of either kind. `Tcp.read` answers them at once, given a
%% millisecond, in which no piece of the host's would come; a line read
%% after a `Tcp.read` that timed out answers from the piece the host took
%% after it, as soon; and the reads are answered in the order they came: a
%% read behind a line read that waits waits too, though the socket holds
%% bytes. Written with the function
line_and_piece_reads_mixed_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Pid = ern_rt:process_of(Socket),
               FarEnd ! {send, <<"head\nbody">>},
               Head = read_line(Socket, 100, 5000),
               Body = read(Socket, 1),
               {'Left', 'Timeout'} = read(Socket, 20),
               taken_by_the_socket(Pid, FarEnd, <<"late\nmore">>),
               Late = read_line(Socket, 100, 1),
               EntryProcess = self(),
               LineReader = ern_rt:spawn(fun() ->
                                             EntryProcess ! {line, read_line(Socket, 100, 60000)}
                                         end, <<"line reader">>),
               ok = ern_waits:watching(Pid, ern_rt:process_of(LineReader)),
               PieceReader = ern_rt:spawn(fun() -> EntryProcess ! {piece, read(Socket, 60000)} end,
                                          <<"piece reader">>),
               ok = ern_waits:watching(Pid, ern_rt:process_of(PieceReader)),
               FarEnd ! {send, <<"over\nrest">>},
               %% waits in a test's code, the host's to the deadlock detector
               Line = receive {line, AnsweredLine} -> AnsweredLine end,
               Piece = receive {piece, AnsweredPiece} -> AnsweredPiece end,
               Self ! {reads, [Head, Body, Late, Line, Piece]}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    Expected = [<<"head\n">>, <<"body">>, <<"late\n">>, <<"moreover\n">>, <<"rest">>],
    ?assertEqual([{'Right', Bytes} || Bytes <- Expected], ern_waits:wait(reads)).

%% Appendix E.18: a line read that times out has taken nothing: the start
%% of a line the host handed the socket while the read waited stays in the
%% socket for the next read, which answers it with the rest. The start is
%% sent once the socket has taken the read, and comes long before the
%% read's 200 ms have passed on a machine that runs the tests; where it came
%% later, the host would take it for the socket as the next piece, and the
%% answers would be the same. Written with the function
line_read_that_timed_out_took_nothing_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() ->
                                         EntryProcess ! {timed_out, read_line(Socket, 100, 200)}
                                     end, <<"reader">>),
               ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader)),
               FarEnd ! {send, <<"abc">>},
               %% a wait in a test's code, the host's to the deadlock detector
               TimedOut = receive {timed_out, Answer} -> Answer end,
               FarEnd ! {send, <<"def\n">>},
               Self ! {lines, {TimedOut, read_line(Socket, 100, 5000)}}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({{'Left', 'Timeout'}, {'Right', <<"abcdef\n">>}}, ern_waits:wait(lines)).

%% Appendix E.18, report §6.9, §8.6: a line read whose caller has ended
%% before it is answered is dropped as one that times out is: the start of
%% a line the host handed the socket for it stays in the socket for the
%% next read, which answers it with the rest, and its count as a source
%% ends with it, so that the program is found deadlocked after. Written
%% with the function
line_read_of_an_ended_caller_dropped_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    Result = ern_rt:run_main(
               fun() ->
                   {'Right', Socket} = connect(Port, 2000),
                   Reader = ern_rt:spawn_monitored(fun() -> read_line(Socket, 100, 60000) end,
                                                   fun(Down) -> {reader, Down} end,
                                                   <<"reader">>),
                   Pid = ern_rt:process_of(Socket),
                   ReaderPid = ern_rt:process_of(Reader),
                   ok = ern_waits:watching(Pid, ReaderPid),
                   taken_by_the_socket(Pid, FarEnd, <<"abc">>),
                   ern_rt:kill(Reader),
                   receive {reader, _} -> ok end,
                   ok = ern_waits:unwatched(Pid, ReaderPid),
                   FarEnd ! {send, <<"def\n">>},
                   Self ! {line, read_line(Socket, 100, 5000)},
                   ern_waits:forever()
               end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({'Right', <<"abcdef\n">>}, ern_waits:wait(line)),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% Appendix E.18: a line read searches each byte for a line feed at most
%% once, so that a reader that loops on `readLine` with a short time over a
%% long line that arrives slowly costs time linear in the line. The far end
%% sends a line of 1 MB in 100 parts, each once the line read before it has
%% timed out, and the lengths the socket's process gives the host's search,
%% binary:match/3, which the host traces, add up to the line's length, each
%% byte searched once; a search of what the socket held at each read would
%% add up to some 50 MB. The count is of bytes searched, and holds however
%% loaded the machine. Written with the code
line_searched_once_test_() ->
    {timeout, 60, fun line_searched_once/0}.

line_searched_once() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Part = binary:copy(<<"x">>, 10000),
    Parts = lists:duplicate(99, Part) ++ [<<(binary:part(Part, 0, 9999))/binary, "\n">>],
    Line = iolist_to_binary(Parts),
    Self = self(),
    1 = erlang:trace_pattern({binary, match, 3}, true, [local]),
    try
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', Socket} = connect(Port, 2000),
                   Pid = ern_rt:process_of(Socket),
                   1 = erlang:trace(Pid, true, [call, {tracer, Self}]),
                   Answer = timed_out_until_answered(Socket, FarEnd, Parts),
                   1 = erlang:trace(Pid, false, [call]),
                   %% every trace message of Pid's is with the test's
                   %% process, ahead of the answer; a wait in a test's code,
                   %% the host's to the deadlock detector
                   Delivered = erlang:trace_delivered(Pid),
                   receive {trace_delivered, Pid, Delivered} -> ok end,
                   Self ! {line, {Answer, Pid}}
               end, <<"main">>, ern_helpers:quiet())
    after
        erlang:trace_pattern({binary, match, 3}, false, [local])
    end,
    FarEnd ! done,
    gen_tcp:close(Listen),
    {Answer, Pid} = ern_waits:wait(line),
    ?assertEqual({{'Right', Line}, byte_size(Line)}, {Answer, searched(Pid, 0)}).

%% Line reads of Socket at most a millisecond each, the next of Parts sent
%% by the far end after each that timed out, until one answers.
timed_out_until_answered(Socket, FarEnd, Parts) ->
    Rest = case Parts of
               [Part | Later] -> FarEnd ! {send, Part}, Later;
               [] -> []
           end,
    case read_line(Socket, 2000000, 1) of
        {'Left', 'Timeout'} -> timed_out_until_answered(Socket, FarEnd, Rest);
        Answer -> Answer
    end.

%% The bytes Pid's traced calls of binary:match/3 searched, each its scope's
%% length, counted from Count.
searched(Pid, Count) ->
    receive
        {trace, Pid, call, {binary, match, [_, _, [{scope, {_, Length}}]]}} ->
            searched(Pid, Count + Length)
    after 0 ->
        Count
    end.

%% Appendix E.18: over TLS a line read reads as over TCP, a line of 100000
%% bytes, longer than a piece, whole among its lines, and a
%% `readLineForever` on a socket `accept` answered waits for the handshake
%% without a limit, as tls_read_forever_waits_for_the_handshake's
%% `readForever` does. Written with the functions
tls_read_line_test() ->
    #{server := Server} = pki(),
    Long = <<(binary:copy(<<"x">>, 99999))/binary, "\n">>,
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% waits in the host's code, the deadlock detector's foreign code
               {ok, Slow} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Socket} = accept_forever(Listener),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() ->
                                         EntryProcess ! {line, read_line_forever(Socket, 200000)}
                                     end, <<"reader">>),
               ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader)),
               {ok, Upgraded} = ssl:connect(Slow, [binary, {active, false},
                                                   {verify, verify_none}], 5000),
               ok = ssl:send(Upgraded, [<<"one\r\n">>, Long, <<"end\n">>]),
               First = receive {line, Line} -> Line end,
               Rest = [read_line(Socket, 200000, 5000) || _ <- [long, last]],
               Self ! {lines, [First | Rest]},
               ssl:close(Upgraded)
           end),
    ?assertEqual([{'Right', Line} || Line <- [<<"one\r\n">>, Long, <<"end\n">>]],
                 ern_waits:wait(lines)).

%% Appendix E.18, E.21: `Process.status` reads the wait of a `readLine`,
%% whose request carries its time, as limited, and that of a
%% `readLineForever` as not limited, each a call of the socket. Written
%% with the functions; each reader is read once the socket watches it and
%% it waits in its call, as ern_rt_tests' reads_limited reads its own
line_reads_limited_or_not_test() ->
    {Listen, Port, FarEnd} = line_far_end(),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               Readers = [ern_rt:spawn(fun() -> read_line(Socket, 100, 600000) end,
                                       <<"M.line:1">>),
                          ern_rt:spawn(fun() -> read_line_forever(Socket, 100) end,
                                       <<"M.forever:2">>)],
               ern_rt:timed(),
               [ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader))
                || Reader <- Readers],
               [ok = ern_waits:calling(ern_rt:process_of(Reader)) || Reader <- Readers],
               ern_rt:untimed(),
               Self ! {reads, {[ern_rt:status(ern_rt:process_of(Reader)) || Reader <- Readers],
                               ern_rt:process_of(Socket)}},
               [ern_rt:kill(Reader) || Reader <- Readers]
           end, <<"M.main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {Statuses, SocketPid} = ern_waits:wait(reads),
    ?assertMatch([{'Some', {'Status', <<"M.line:1">>, _,
                            {'Calling', {'Some', SocketPid}, true, _}, _}},
                  {'Some', {'Status', <<"M.forever:2">>, _,
                            {'Calling', {'Some', SocketPid}, false, _}, _}}],
                 Statuses).

%% A listener of the host's own on the loopback, its port, and a far end
%% that accepts one connection on it and sends each piece it is given,
%% until it is done and closes the connection (sending/1).
line_far_end() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       sending(Connection)
                   end),
    {Listen, Port, FarEnd}.

%% Bytes the far end sends once told, taken by the socket's process Pid for
%% a read that waits or after one that timed out, which the host's trace of
%% what Pid takes in shows.
taken_by_the_socket(Pid, FarEnd, Bytes) ->
    1 = erlang:trace(Pid, true, ['receive']),
    FarEnd ! {send, Bytes},
    %% a wait in a test's code, the host's to the deadlock detector
    receive {trace, Pid, 'receive', {tcp, _, Bytes}} -> ok end,
    1 = erlang:trace(Pid, false, ['receive']),
    ok = ern_waits:flushed(Pid).

%% report §6.9, Appendix E.18: a listener is owned by the process that
%% opened it and is killed when that process dies. A regression test of the
%% rule, before which a listener belonged to no one and lived until the
%% program ended. The owner ends once the listener is monitored:
%% ended before, it let the kill come first and the monitor read `noproc`
listener_ends_with_its_owner_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Owner = erlang:spawn(fun() ->
                                        EntryProcess ! {opened, listen(0)},
                                        receive stop -> ok end
                                    end),
               {'Right', Listener} = receive {opened, L} -> L end,
               MonitorRef = erlang:monitor(process, ern_rt:process_of(Listener)),
               Owner ! stop,
               Ended = fun() ->
                           receive {'DOWN', MonitorRef, _, _, ExitReason} -> ExitReason
                           after 5000 -> alive
                           end
                       end,
               Self ! {ended, Ended()}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ern, killed}, ern_waits:wait(ended)).

%% Appendix E.18: on a socket and a listener killed with their owner, a
%% function that answers an `Either` answers `Left(Closed)`, a read, a
%% write, `remote` and `local` of the socket and `port` and an accept of
%% the listener, `readForever` and `acceptForever` among them, and a read,
%% a write and an accept given no time answer `Left(Timeout)`, as they do
%% before the end (E.0 shape rule 8). A regression test of the rule, before
%% which each faulted with `callee had ended`, as `Address.callForever`
%% does (§6.6), and the two without a time until the rule that answers
%% them as their twins
ended_with_their_owner_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    FarEnd = spawn(fun() -> {ok, _} = gen_tcp:accept(Listen), receive done -> ok end end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Owner = erlang:spawn(fun() ->
                                        EntryProcess ! {opened, listen(0), connect(FarPort, 2000)},
                                        receive stop -> ok end
                                    end),
               {{'Right', Listener}, {'Right', Socket}} = receive {opened, L, S} -> {L, S} end,
               MonitorRefs = [erlang:monitor(process, ern_rt:process_of(Address))
                              || Address <- [Listener, Socket]],
               Owner ! stop,
               ern_rt:timed(),
               [receive {'DOWN', MonitorRef, process, _, _} -> ok end
                || MonitorRef <- MonitorRefs],
               ern_rt:untimed(),
               Answers = [read(Socket, 1000), write(Socket, <<"x">>, 1000), remote(Socket),
                          local(Socket), port(Listener), accept(Listener, 1000)],
               GivenNoTime = [read(Socket, 0), write(Socket, <<"x">>, 0), accept(Listener, 0)],
               Forever = [read_forever(Socket), accept_forever(Listener)],
               Self ! {ended, {Answers, GivenNoTime, Forever}}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {Answers, GivenNoTime, Forever} = ern_waits:wait(ended),
    ?assertEqual(lists:duplicate(6, {'Left', 'Closed'}), Answers),
    ?assertEqual(lists:duplicate(3, {'Left', 'Timeout'}), GivenNoTime),
    ?assertEqual(lists:duplicate(2, {'Left', 'Closed'}), Forever).

%% report Appendix E.18: a socket closed or killed while the far end takes
%% nothing lets go of its host's socket once 5 seconds pass with nothing
%% taken, and a write it holds at its close or its kill answers
%% `Left(Closed)`. A regression test: the host's socket stayed open, with
%% its descriptor and its bytes, for as long as the far end took nothing,
%% and a write held at the close had whatever answer the writer gave before
%% the exit took it; the write the kill met faulted its caller, as a
%% callForever does (§6.6), before the rule that answers it. The 3 minutes'
%% bound is not reached here
lingering_socket_closes_test_() ->
    {timeout, 60, fun lingering_socket_closes/0}.

lingering_socket_closes() ->
    %% the far end's buffer is small, as the near end's are below, so that
    %% the hosts take far less than a megabyte and a write queued behind
    %% another is held for good: a write the host finished as the socket
    %% closed would hold nothing, and the flood's next write would fault
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {recbuf, 4096}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    %% the far end accepts twice and never reads
    FarEnd = spawn(fun() ->
                       {ok, First} = gen_tcp:accept(Listen),
                       {ok, Second} = gen_tcp:accept(Listen),
                       receive done -> gen_tcp:close(First), gen_tcp:close(Second) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Closed} = connect(Port, 2000),
               {'Right', Killed} = connect(Port, 2000),
               HostSockets = [host_socket(Closed), host_socket(Killed)],
               [ok = inet:setopts(HostSocket, [{sndbuf, 4096}]) || HostSocket <- HostSockets],
               EntryProcess = self(),
               Chunk = binary:copy(<<0>>, 1024 * 1024),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {closed_write, flooded(Closed, Chunk)} end,
                                <<"flood">>),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {killed_write, flooded(Killed, Chunk)} end,
                                <<"flood">>),
               %% a write is held once the writer waits on the busy host socket
               held(Closed, byte_size(Chunk)),
               held(Killed, byte_size(Chunk)),
               Self ! {host_sockets, HostSockets},
               ok = socket_close_sent(Closed),
               ern_rt:kill(Killed),
               %% the program's end kills every process (report §8.6), so main
               %% returns only once both floods have their answers
               receive
                   {closed_write, Written} -> Self ! {closed_write, Written}
               after 5000 ->
                   Self ! {closed_write, timeout}
               end,
               receive {killed_write, Answer} -> Self ! {killed_write, Answer} end
           end, <<"main">>, ern_helpers:quiet()),
    HostSockets = ern_waits:wait(host_sockets),
    ?assertEqual(2, length(HostSockets)),
    %% the write each socket held as it ended, answered by the close and
    %% by the kill
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(closed_write)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(killed_write)),
    Gone = gone(HostSockets, 9000),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual(HostSockets, Gone).

%% Writes until one is not taken, and its answer.
flooded(Socket, Chunk) ->
    case write(Socket, Chunk) of
        {'Right', 'Unit'} -> flooded(Socket, Chunk);
        Answer -> Answer
    end.

%% report Appendix E.18: the bytes a socket has taken when it is closed
%% reach a far end that takes them late, and the connection then closes.
%% The host's own close did so too; this holds that the bound of
%% lingering_socket_closes cuts nothing off a far end that takes its bytes
closed_socket_sends_what_it_took_test_() ->
    {timeout, 60, fun closed_socket_sends_what_it_took/0}.

closed_socket_sends_what_it_took() ->
    %% small buffers at both ends, as lingering_socket_closes has them, so
    %% that the host holds bytes back at the close and a closer takes it
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {recbuf, 4096}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    %% the far end takes the bytes late: once the closer the socket hands
    %% its host socket to, made as it ends, waits on the host
    FarEnd = spawn(fun() ->
                       {ok, Connection} = gen_tcp:accept(Listen),
                       receive {go, Closer} -> ok end,
                       ok = asked_the_host(Closer),
                       Self ! {taken, taken(Connection, 0)}
                   end),
    Size = 4 * 1024 * 1024,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               HostSocket = host_socket(Socket),
               ok = inet:setopts(HostSocket, [{sndbuf, 4096}]),
               Self ! {written, write(Socket, binary:copy(<<1>>, Size))},
               Self ! {host_sockets, [HostSocket]},
               SocketRef = erlang:monitor(process, ern_rt:process_of(Socket)),
               ok = socket_close_sent(Socket),
               ern_rt:timed(),
               receive {'DOWN', SocketRef, process, _, _} -> ern_rt:untimed() end,
               {connected, Closer} = erlang:port_info(HostSocket, connected),
               FarEnd ! {go, Closer}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Right', 'Unit'}, ern_waits:wait(written)),
    HostSockets = ern_waits:wait(host_sockets),
    ?assertEqual({Size, {error, closed}}, receive {taken, Taken} -> Taken after 20000 -> none end),
    ?assertEqual(HostSockets, gone(HostSockets, 3000)),
    gen_tcp:close(Listen).

%% Every byte the far end reads, and how the connection then ends.
taken(Connection, Count) ->
    case gen_tcp:recv(Connection, 0, 10000) of
        {ok, Bytes} -> taken(Connection, Count + byte_size(Bytes));
        Ended -> {Count, Ended}
    end.

%% report Appendix E.18: however a socket ends while the host holds bytes
%% the far end has not taken, by `close`, by `kill`, by its owner's death or
%% by the program's end, a far end that takes every byte reads the
%% connection's close straight after the last of them, over TLS with the
%% record that ends the connection: the host's socket closes as the host
%% holds none, while the last LAST bytes still wait for the far end, which
%% reads them once the host's socket has closed, and then the close.
%%
%% Written first, a regression test of the code as it was written: the
%% close came as the closer looked again at what the host held, a second
%% after the last byte, so with the closer held each read of the close ran
%% out its 10 seconds. Rewritten as the closer came to wait on the host,
%% its own close giving the close. The closer last released, which looked
%% again at intervals that grew to a second, passes it;
%% closer_reads_at_its_waiters_answers_test_ holds the wait on the host
socket_closes_after_its_last_byte_test_() ->
    {timeout, 60, fun() -> closes_after_its_last_byte(none) end}.

%% report Appendix E.18: the same over TLS, the close with the record that
%% ends the connection. Written with the code
tls_socket_closes_after_its_last_byte_test_() ->
    {timeout, 60, fun() -> closes_after_its_last_byte(pki()) end}.

%% The four ends of a socket over TCP, or over TLS with Keys, each while
%% the host holds bytes, and what each gave.
closes_after_its_last_byte(Keys) ->
    Size = 4 * 1024 * 1024,
    Ends = [close, kill, owner, ending],
    ?assertEqual([{End, {Size, {error, closed}}, normal} || End <- Ends],
                 [ended_while_held(End, Keys, Size) || End <- Ends]).

%% A socket over TCP, or over TLS with Keys, written Size bytes that the
%% host holds, ended End: what the far end took and how its last read
%% ended, where it read all but the last LAST bytes and the rest once the
%% host's socket had closed; and how the closer the socket made as it ended
%% ended.
ended_while_held(End, Keys, Size) ->
    Self = self(),
    {FarEnd, FarPort} = last_far_end(Keys, Size),
    ok = quietly(fun() ->
                     Self ! {held, ended(End, fun() -> held_socket(Keys, FarPort, Size) end)}
                 end),
    {SocketPid, HostSocket} = ern_waits:wait(held),
    HostSocketRef = erlang:monitor(port, HostSocket),
    ok = ern_waits:ended([SocketPid]),
    Closer = closer_of(SocketPid),
    CloserRef = erlang:monitor(process, Closer),
    FarEnd ! {go, Self},
    receive {short, FarEnd} -> ok end,
    receive {'DOWN', HostSocketRef, port, HostSocket, _} -> ok end,
    FarEnd ! rest,
    Taken = receive {taken, FarEnd, FarTaken} -> FarTaken end,
    receive {'DOWN', CloserRef, process, Closer, ExitReason} -> {End, Taken, ExitReason} end.

%% A far end over TCP, or over TLS with Keys, that once told to go reads
%% all but the last LAST of Size bytes, as many as it asks for at a time,
%% and says so; and once told to read the rest, reads to the end and tells
%% the bytes it took and how its last read ended.
last_far_end(none, Size) ->
    tcp_far_end(fun(Accepted) -> last_taken(gen_tcp, Accepted, Size) end);
last_far_end(#{server := Server}, Size) ->
    tls_far_end(Server, fun(Accepted) -> last_taken(ssl, Accepted, Size) end).

last_taken(Transport, Connection, Size) ->
    receive {go, Tell} -> ok end,
    ok = read_exactly(Transport, Connection, Size - ?LAST),
    Tell ! {short, self()},
    receive rest -> ok end,
    {Count, Ended} = read_out(Transport, Connection, 0),
    Tell ! {taken, self(), {Size - ?LAST + Count, Ended}}.

%% Until Left bytes are read, a record's at most at a time.
read_exactly(_, _, 0) ->
    ok;
read_exactly(Transport, Connection, Left) ->
    {ok, Bytes} = Transport:recv(Connection, min(Left, 16384), 10000),
    read_exactly(Transport, Connection, Left - byte_size(Bytes)).

%% Every byte read until a read answers otherwise, counted from Count, and
%% that answer.
read_out(Transport, Connection, Count) ->
    case Transport:recv(Connection, 0, 10000) of
        {ok, Bytes} -> read_out(Transport, Connection, Count + byte_size(Bytes));
        Ended -> {Count, Ended}
    end.

%% Main's part: the socket Held makes, by its process, and its host's
%% socket, ended End before main returns, or, for `ending`, left open, so
%% that it ends with the program, whose end main's return begins. A socket
%% ended with its owner is made by a process of its own, which ends once it
%% has the socket.
ended(ending, Held) ->
    {Socket, HostSocket} = Held(),
    {ern_rt:process_of(Socket), HostSocket};
ended(owner, Held) ->
    EntryProcess = self(),
    _ = erlang:spawn(fun() -> EntryProcess ! {owned, Held()} end),
    {Socket, HostSocket} = receive {owned, Owned} -> Owned end,
    ok = ended_by(Socket, fun() -> ok end),
    {ern_rt:process_of(Socket), HostSocket};
ended(close, Held) ->
    {Socket, HostSocket} = Held(),
    ok = ended_by(Socket, fun() -> socket_close_sent(Socket) end),
    {ern_rt:process_of(Socket), HostSocket};
ended(kill, Held) ->
    {Socket, HostSocket} = Held(),
    ok = ended_by(Socket, fun() -> ern_rt:kill(Socket) end),
    {ern_rt:process_of(Socket), HostSocket}.

%% A socket to the far end on FarPort, over TCP or over TLS with Keys, and
%% its host's socket, given a send buffer as small as the far end's receive
%% buffer, so that the hosts take far less than a megabyte, and written Size
%% bytes, which the host takes whole and holds.
held_socket(none, FarPort, Size) ->
    {'Right', Socket} = connect(FarPort, 2000),
    written(Socket, host_socket(Socket), Size);
held_socket(_, FarPort, Size) ->
    {'Right', Socket} = connect_tls(<<"127.0.0.1">>, FarPort, 'Unverified', 5000),
    written(Socket, tls_host_socket(FarPort), Size).

written(Socket, HostSocket, Size) ->
    ok = inet:setopts(HostSocket, [{sndbuf, 4096}]),
    {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
    {Socket, HostSocket}.

%% Until the socket's writer waits inside the host's send with more than a
%% write's bytes before it in the host's queue, which the host never takes:
%% a send the host finishes at once waits in the same function, so the
%% queue is what says that this one is held. Both change only as the
%% writer runs, so they are read each time it is scheduled out.
held(Socket, Size) ->
    Writer = writer(Socket),
    HostSocket = host_socket(Socket),
    ok = ern_waits:until(Writer,
                         fun(Status) ->
                             {ok, [{send_pend, Pending}]} = inet:getstat(HostSocket, [send_pend]),
                             case erlang:process_info(Writer, current_function) of
                                 {current_function, Function} ->
                                     Status =:= waiting andalso Function =/= {ern_tcp, writing, 3}
                                         andalso Pending > Size;
                                 _ ->
                                     false
                             end
                         end).

%% The process that writes a socket's bytes (ern_tcp:writer/4), linked to
%% the socket's process, as TCP's process is.
writer(Socket) ->
    Pid = ern_rt:process_of(Socket),
    {links, Links} = erlang:process_info(Pid, links),
    [Writer] = [Linked || Linked <- Links, is_pid(Linked),
                          Linked =/= ern_rt:system_process(tcp)],
    Writer.

%% The host's socket a socket's process owns.
host_socket(Socket) ->
    Pid = ern_rt:process_of(Socket),
    [HostSocket] = [Port || Port <- erlang:ports(),
                            erlang:port_info(Port, connected) =:= {connected, Pid}],
    HostSocket.

%% The host's sockets that have closed within Ms, each watched by a
%% monitor of its port; Ms bounds a failure.
gone(HostSockets, Ms) ->
    Watched = [{HostSocket, erlang:monitor(port, HostSocket)} || HostSocket <- HostSockets],
    Deadline = erlang:monotonic_time(millisecond) + Ms,
    [HostSocket || {HostSocket, MonitorRef} <- Watched,
                   receive
                       {'DOWN', MonitorRef, port, _, _} -> true
                   after max(0, Deadline - erlang:monotonic_time(millisecond)) -> false
                   end].

%% report Appendix E.21, E.18: a socket's memory counts its writer's, which
%% references the bytes of a write while the host holds it back, where the
%% socket's own process has let them go and no line of `:processes` would
%% show them otherwise; and the socket holds no closer before it ends,
%% which it makes as it ends. Against a far end that takes nothing, the host
%% holds bytes once writes of 4 MiB are answered, and a write of a megabyte
%% given HELD milliseconds then waits in the host's send. A regression test,
%% written after the code; the closer's absence after the code too, which
%% made it with the socket. It does not cover a socket over TLS, whose
%% writer is the same process.
socket_memory_counts_its_writer_test() ->
    Size = 1 bsl 20,
    Self = self(),
    ok = ern_waits:with_room(fun() ->
         quietly(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, tcp, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               _ = held_by(Socket, host_socket(Socket), 1 bsl 22),
               {'Left', 'Timeout'} = write(Socket, binary:copy(<<0>>, Size), ?HELD),
               Process = ern_rt:process_of(Socket),
               erlang:garbage_collect(Process),
               {binary, Own} = erlang:process_info(Process, binary),
               {monitored_by, Watching} = erlang:process_info(Process, monitored_by),
               Closers = [Pid || Pid <- Watching, is_pid(Pid),
                                 erlang:process_info(Pid, current_function)
                                     =:= {current_function, {ern_tcp, closer, 1}}],
               {'Some', {'Status', _, _, _, Memory}} = ern_rt:status(Process),
               _ = socket_close_sent(Socket),
               <<_/binary>> = python_go(FarEnd),
               Self ! {counted, {Own, Closers, Memory >= Size}}
           end)
         end),
    ?assertEqual({[], [], true}, ern_waits:wait(counted)).

%% report Appendix E.18, §10: the host's process of a connection over TLS
%% hibernates after a millisecond's wait, and so holds no bytes a write
%% brought. The socket's process and its writer are the runtime's, and hold
%% them until they run again. A regression test, written after the code; it
%% does not cover a client's connection, which `connectTls` opens with the
%% same option.
tls_connection_hibernates_test() ->
    #{server := Server} = pki(),
    Size = 1 bsl 20,
    Self = self(),
    Before = erlang:processes(),
    ok = ern_waits:with_room(fun() ->
         quietly(
           fun() ->
               EntryProcess = self(),
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = spawn(fun() ->
                                  {ok, Connected} = ssl:connect("127.0.0.1", Port,
                                                                [binary, {active, false},
                                                                 {verify, verify_none}]),
                                  all_taken(Connected, Size),
                                  erlang:garbage_collect(),
                                  EntryProcess ! taken,
                                  receive close -> ssl:close(Connected) end
                              end),
               {'Right', Socket} = accept(Listener, 5000),
               _ = ern_rt:spawn(fun() ->
                                    write(Socket, binary:copy(<<0>>, Size)),
                                    EntryProcess ! written
                                end, <<"M.write:1">>),
               receive written -> ok end,
               receive taken -> ok after 5000 -> error(not_taken) end,
               ern_rt:timed(),
               Freed = [ern_waits:freed(Holder, Size)
                        || Holder <- hosts_holders(Size, [FarEnd | Before])],
               Self ! {left, {[Answer || Answer <- Freed, Answer =/= ok, Answer =/= ended],
                              hosts_holders(Size, [FarEnd | Before])}},
               ern_rt:untimed(),
               FarEnd ! close
           end)
         end),
    ?assertEqual({[], []}, ern_waits:wait(left)).

%% Appendix E.18: a read over TLS answers what the records hold that one
%% piece of the connection completes: fewer than 25600 bytes, and more than
%% a record's 16384 where a piece completes a record and holds another
%% whole.
%%
%% The far end has written it all before the first read, in 32
%% pairs of a full record and one of 125 bytes, so that the host's pieces
%% are full ones. A piece that completes the full record holds the short
%% one whole unless the record ends within the short one's size on the
%% connection, some 150 bytes, of the piece's end, so nearly every pair
%% reaches it: the runs found 30 of the 32 or more.
%%
%% A regression test, written after the sentence, whose probe found the
%% host so. It does not cover the bound at its worst, 25574 bytes, which a
%% full record and one of 9190 reach only where a piece begins within 4
%% bytes of the full record's end, about once in sixty megabytes.
tls_read_answers_a_piece_test() ->
    #{server := Server} = pki(),
    Short = 125,
    Written = rand:bytes(32 * (?TLS_RECORD + Short)),
    Self = self(),
    ok = quietly(
           fun() ->
               EntryProcess = self(),
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = spawn(fun() ->
                                  {ok, Connected} = ssl:connect("127.0.0.1", Port,
                                                                [binary, {active, false},
                                                                 {verify, verify_none}]),
                                  %% each send is a record of its own
                                  [ok = ssl:send(Connected, Part)
                                   || Part <- parts(Written, [?TLS_RECORD, Short])],
                                  EntryProcess ! written,
                                  receive done -> ssl:close(Connected) end
                              end),
               {'Right', Socket} = accept(Listener, 5000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive written -> ok end,
               Self ! {pieces, pieces(Socket, byte_size(Written))},
               FarEnd ! done
           end),
    Pieces = ern_waits:wait(pieces),
    Most = lists:max(sizes(Pieces)),
    ?assertEqual({true, true, true}, {iolist_to_binary(Pieces) =:= Written,
                                      Most < ?TLS_PIECE, Most > ?TLS_RECORD}).

%% Bytes cut into parts of the sizes given, in turn, over and over.
parts(<<>>, _) ->
    [];
parts(Bytes, [Size | Sizes]) ->
    <<Part:Size/binary, Rest/binary>> = Bytes,
    [Part | parts(Rest, Sizes ++ [Size])].

%% Appendix E.18: over TLS, what had arrived before the far end closed is
%% read before a read answers `Left(Closed)`. The far end writes 20000
%% bytes, more than two pieces, and shuts the connection, which writes the
%% close alert behind them and then the connection's end, and the reads
%% begin once the shutdown has returned; the host's close would first wait
%% for this end's answer (docs/otp_bugs.md, 10). A regression test, written
%% after the sentence, whose probe found the host so; it does not cover a
%% connection that ends with no alert
tls_read_before_the_close_test() ->
    #{server := Server} = pki(),
    Written = rand:bytes(20000),
    Self = self(),
    ok = quietly(
           fun() ->
               EntryProcess = self(),
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = spawn(fun() ->
                                  {ok, Connected} = ssl:connect("127.0.0.1", Port,
                                                                [binary, {active, false},
                                                                 {verify, verify_none}]),
                                  ok = ssl:send(Connected, Written),
                                  EntryProcess ! {closed, ssl:shutdown(Connected, read_write)},
                                  receive done -> ok end
                              end),
               {'Right', Socket} = accept(Listener, 5000),
               %% a wait in a test's code, the host's to the deadlock detector
               receive {closed, Closed} -> Self ! {far_end, Closed} end,
               Self ! {reads, reads(Socket)},
               FarEnd ! done
           end),
    ?assertEqual(ok, ern_waits:wait(far_end)),
    {Pieces, Last} = ern_waits:wait(reads),
    ?assertEqual({true, {'Left', 'Closed'}}, {iolist_to_binary(Pieces) =:= Written, Last}).

%% Appendix E.18: a renegotiation that a client asks for over TLS 1.2 is
%% refused, and the connection goes on as its handshake made it: the
%% host's own client over TLS 1.2 that asks, once a piece has passed, is
%% answered `renegotiation_rejected`, the listener's warning that it will
%% not renegotiate, and bytes pass both ways after it. The socket's read
%% waits as the client asks, since the host's process of the connection
%% takes what arrives for a read alone (`internal_active_n`, the known
%% issues' line). Written before the listener's option, without which the
%% host renegotiated
tls_renegotiation_refused_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               EntryProcess = self(),
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = spawn(fun() ->
                                  {ok, Connected} = ssl:connect("127.0.0.1", Port,
                                                                [binary, {active, false},
                                                                 {verify, verify_none},
                                                                 {versions, ['tlsv1.2']}]),
                                  ok = ssl:send(Connected, <<"before">>),
                                  receive renegotiate -> ok end,
                                  Renegotiated = ssl:renegotiate(Connected),
                                  ok = ssl:send(Connected, <<"after">>),
                                  EntryProcess ! {renegotiated, Renegotiated},
                                  EntryProcess ! {back, ssl:recv(Connected, 0, 5000)},
                                  receive done -> ssl:close(Connected) end
                              end),
               {'Right', Socket} = accept(Listener, 5000),
               Before = read(Socket, 5000),
               FarEnd ! renegotiate,
               After = read(Socket, 5000),
               Wrote = write(Socket, <<"back">>),
               %% waits in a test's code, the host's to the deadlock detector
               Renegotiated = receive {renegotiated, Answer} -> Answer end,
               Back = receive {back, Taken} -> Taken end,
               Self ! {renegotiation, {Before, Renegotiated, After, Wrote, Back}},
               FarEnd ! done
           end),
    ?assertEqual({{'Right', <<"before">>}, {error, renegotiation_rejected}, {'Right', <<"after">>},
                  {'Right', 'Unit'}, {ok, <<"back">>}},
                 ern_waits:wait(renegotiation)).

%% Appendix E.18: over TLS the host takes one piece ahead of the reads,
%% which its process of the connection holds, and no more: of a connection
%% nobody reads, once the far end is held, that process holds one piece,
%% where the host's own ssl takes a hundred ahead. A regression test,
%% written with the runtime's setting of the host's, without which it
%% fails at some 900000 bytes; it does not cover a connection a
%% `connectTls` opened, which the setting reaches alike
tls_unread_connection_holds_one_piece_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {{_, Answer}, Accepted, FarEnd} = unread(tls, Server),
               Connection = tls_connection_of(ern_rt:process_of(Accepted)),
               %% what the process holds, and not what it let go
               erlang:garbage_collect(Connection),
               Self ! {held, {Answer, bytes_held(Connection)}},
               FarEnd ! done
           end),
    %% one piece is fewer than 25600 bytes of the records' content, beside
    %% the 9216 of the connection it came in, which may begin the next
    %% record; twice the two leaves room for what the handshake left, the
    %% certificates and the keys, and a hundred pieces ahead are up to
    %% 921600 bytes of the connection
    Bound = 2 * (?TLS_PIECE + ?TCP_PIECE),
    ?assertMatch({{'Left', 'Timeout'}, Held} when Held < Bound, ern_waits:wait(held)).

%% The host's ssl process of the connection whose socket Owner owns to the
%% host, which watches its owner.
-spec tls_connection_of(pid()) -> pid().
tls_connection_of(Owner) ->
    {monitored_by, Watching} = erlang:process_info(Owner, monitored_by),
    [Connection] = [Pid || Pid <- Watching, is_pid(Pid),
                           {ssl_gen_statem, init, _} <- [proc_lib:initial_call(Pid)]],
    Connection.

%% The bytes of the binaries Pid references, each counted once.
bytes_held(Pid) ->
    {binary, Binaries} = erlang:process_info(Pid, binary),
    lists:sum([Size || {_, Size, _} <- lists:ukeysort(1, Binaries)]).

all_taken(_, Left) when Left =< 0 ->
    ok;
all_taken(Socket, Left) ->
    {ok, Bytes} = ssl:recv(Socket, 0),
    all_taken(Socket, Left - byte_size(Bytes)).

%% The processes the host started since Before, as OTP starts one, that
%% reference a binary of Size bytes or more.
hosts_holders(Size, Before) ->
    [Pid || Pid <- erlang:processes() -- Before,
            erlang:process_info(Pid, initial_call) =:= {initial_call, {proc_lib, init_p, 5}},
            ern_waits:references(Pid, Size) =:= true].

%% report §8.6, §6.5, §11.2: a fault sent a listener once the end's wait is
%% over ends it with the reason ProgramEnd, as a process that faults then
%% dies, and is not reported. The listener is owned by a process that
%% outlives the entry process, and the fault is sent as the end flushes the
%% streams, before it ends the program's processes. Written after the code
fault_after_the_ends_wait_not_reported_test() ->
    Self = self(),
    Flush = fun() ->
                Listener = receive {listener, Held} -> Held end,
                Pid = ern_rt:process_of(Listener),
                MonitorRef = erlang:monitor(process, Pid),
                faulted(Listener),
                Self ! {ended, receive {'DOWN', MonitorRef, process, Pid, Why} -> Why end}
            end,
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               _ = ern_rt:spawn(fun() ->
                                    {'Right', Listener} = listen(0),
                                    EntryProcess ! listened,
                                    Self ! {listener, Listener},
                                    receive never -> ok end
                                end, <<"holder">>),
               receive listened -> ok end
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter(), flush => Flush})),
    ?assertEqual({ern, program_end}, ern_waits:wait(ended)),
    ?assertEqual([], ern_helpers:reported()).

%% A fault, `boom`, in the function of an address adapted over Address,
%% which is Address's process's (report §6.5).
faulted(Address) ->
    ern_rt:send(ern_rt:adapted(Address, fun(_) -> ern_rt:fault(<<"boom">>) end), 1).

%% report Appendix E.18: a listener and a socket over TLS take what a
%% listener and a socket over TCP take, `accept`, `port`, `read`, `write`,
%% `remote`, `local` and `close`, the far end's certificate checked against
%% the authority's file and for naming the host connected to, by its name
%% and by its address, the chain after the server's certificate in its
%% file; a read, `remote` and `local` after the far end's close answer
%% `Left(Closed)`. The server names its ends before it writes, since the
%% client closes once it has read, and the ends of a closed connection are
%% asserted after the close. Written after the code, a regression test; it
%% does not cover a chain of more than one intermediate
tls_both_ways_test() ->
    #{ca := Ca, server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               Self ! {port, Port},
               EntryProcess = self(),
               Client = spawn(fun() ->
                                  {'Right', Socket} = connect_tls(<<"localhost">>, Port,
                                                                  verified(Ca), 5000),
                                  Self ! {client_wrote, write(Socket, <<"ping">>)},
                                  Self ! {client_read, read(Socket, 5000)},
                                  Self ! {client_ends, {remote(Socket), local(Socket)}},
                                  'Unit' = close(Socket),
                                  EntryProcess ! closed,
                                  receive done -> ok end
                              end),
               {'Right', Accepted} = accept(Listener, 5000),
               Self ! {server_read, read(Accepted, 5000)},
               Self ! {server_ends, {remote(Accepted), local(Accepted)}},
               Self ! {server_wrote, write(Accepted, <<"pong">>)},
               receive closed -> ok end,
               Self ! {after_close, read(Accepted, 5000)},
               Self ! {ends_after_close, {remote(Accepted), local(Accepted)}},
               %% by its address, which the certificate names too
               ByAddress = spawn(fun() ->
                                     Connected = connect_tls(<<"127.0.0.1">>, Port, verified(Ca),
                                                             5000),
                                     EntryProcess ! {by_address, ern_helpers:side(Connected)},
                                     receive done -> ok end
                                 end),
               {'Right', _} = accept(Listener, 5000),
               receive {by_address, _} = Connected -> Self ! Connected end,
               [Connector ! done || Connector <- [Client, ByAddress]]
           end),
    Port = ern_waits:wait(port),
    ?assertEqual({'Right', 'Unit'}, ern_waits:wait(client_wrote)),
    ?assertEqual({'Right', <<"ping">>}, ern_waits:wait(server_read)),
    ?assertEqual({'Right', 'Unit'}, ern_waits:wait(server_wrote)),
    ?assertEqual({'Right', <<"pong">>}, ern_waits:wait(client_read)),
    {{'Right', {'Endpoint', <<"127.0.0.1">>, Port}},
     {'Right', {'Endpoint', <<"127.0.0.1">>, ClientPort}}} = ern_waits:wait(client_ends),
    ?assertMatch({{'Right', {'Endpoint', <<"127.0.0.1">>, ClientPort}},
                  {'Right', {'Endpoint', <<"127.0.0.1">>, Port}}}, ern_waits:wait(server_ends)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(after_close)),
    ?assertEqual({{'Left', 'Closed'}, {'Left', 'Closed'}}, ern_waits:wait(ends_after_close)),
    ?assertEqual('Right', ern_waits:wait(by_address)).

%% report Appendix E.18: with `Unverified` the far end's certificate is not
%% checked, so a certificate no authority of the client's signed, naming
%% another host, is taken; once the far end has closed, a read answers what
%% came before and then `Left(Closed)`, and a write `Left(Closed)`. Written
%% after the code, a regression test
tls_unverified_test() ->
    #{elsewhere := Elsewhere} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Elsewhere),
               {'Right', Port} = port(Listener),
               EntryProcess = self(),
               _ = spawn(fun() ->
                             {'Right', Socket} = connect_tls(<<"localhost">>, Port,
                                                             'Unverified', 5000),
                             EntryProcess ! connected,
                             Read = read(Socket, 5000),
                             Self ! {reads, [Read, read(Socket, 5000)]},
                             Self ! {wrote, write(Socket, <<"late">>)},
                             EntryProcess ! done
                         end),
               {'Right', Accepted} = accept(Listener, 5000),
               receive connected -> ok end,
               {'Right', 'Unit'} = write(Accepted, <<"bye">>),
               'Unit' = close(Accepted),
               receive done -> ok end
           end),
    ?assertEqual([{'Right', <<"bye">>}, {'Left', 'Closed'}], ern_waits:wait(reads)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(wrote)).

%% report Appendix E.18: `Verified` refuses a far end whose certificate
%% does not name the host connected to, by its name or by its address,
%% with `Left(Other(text))`, the host's reason, as the handshake fails;
%% `Unverified` takes it. Written after the code, a regression test
tls_verified_checks_the_name_test() ->
    #{ca := Ca, elsewhere := Elsewhere} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Elsewhere),
               {'Right', Port} = port(Listener),
               Acceptor = spawn(fun() -> accepting(Listener, 3) end),
               Self ! {by_name, connect_tls(<<"localhost">>, Port, verified(Ca), 5000)},
               Self ! {by_address, connect_tls(<<"127.0.0.1">>, Port, verified(Ca), 5000)},
               Self ! {unverified,
                       ern_helpers:side(connect_tls(<<"localhost">>, Port, 'Unverified', 5000))},
               Acceptor ! done
           end),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(by_name)),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(by_address)),
    ?assertEqual('Right', ern_waits:wait(unverified)).

%% report Appendix E.18: `Verified` takes a certificate that names the host
%% through a wildcard, `*.example.test` for `www.example.test`, as a
%% browser does, and refuses it for a host outside it, `other.test`. Both
%% names stand for the loopback in the host's own table while the test
%% runs. Written after the code, a regression test; it does not cover the
%% forms of wildcard the host's match for HTTPS refuses
tls_verified_takes_a_wildcard_test() ->
    #{ca := Ca, wildcard := Wildcard} = pki(),
    Lookup = inet_db:res_option(lookup),
    ok = inet_db:add_host({127, 0, 0, 1}, ["www.example.test", "other.test"]),
    ok = inet_db:set_lookup([file, native]),
    Self = self(),
    try
        ok = quietly(
               fun() ->
                   {'Right', Listener} = listen_tls(0, Wildcard),
                   {'Right', Port} = port(Listener),
                   Acceptor = spawn(fun() -> accepting(Listener, 2) end),
                   Self ! {named, ern_helpers:side(connect_tls(<<"www.example.test">>, Port,
                                                               verified(Ca), 5000))},
                   Self ! {outside, connect_tls(<<"other.test">>, Port, verified(Ca), 5000)},
                   Acceptor ! done
               end)
    after
        inet_db:del_host({127, 0, 0, 1}),
        inet_db:set_lookup(Lookup)
    end,
    ?assertEqual('Right', ern_waits:wait(named)),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(outside)).

%% report Appendix E.18, E.1: a client whose authority did not sign the
%% server's certificate fails its handshake, `connectTls` answering
%% `Left(Other(text))`; the server's socket, which `accept` answered before
%% its handshake, answers its first read with the handshake's failure,
%% `Left(Other(text))`, and the next `Left(Closed)`. So for a certificate
%% another authority signed, and for a self-signed one, whose failure the
%% host describes over two lines, `...Fatal - Bad Certificate\n
%% selfsigned_peer`. Each text is the host's without the line feed that
%% ends ssl's, and on one line, a line feed within it and the white space
%% around it one space (E.1). Written after the code, a regression test,
%% the self-signed server's case before the code that folds its line feed
tls_unknown_authority_test() ->
    #{other_ca := OtherCa, server := Server, self_signed := SelfSigned} = pki(),
    Texts = lists:append([unknown_authority_texts(Certificate, OtherCa)
                          || Certificate <- [Server, SelfSigned]]),
    ?assertEqual([false, false, false, false],
                 [lists:member(binary:last(Text), " \t\r\n") || Text <- Texts]),
    ?assertEqual([nomatch, nomatch, nomatch, nomatch],
                 [binary:match(Text, <<"\n">>) || Text <- Texts]).

%% report Appendix E.18: a client that sends a TLS listener what is no TLS
%% fails the handshake of the socket `accept` answered: the read and the
%% write waiting for it answer `Left(Other(text))`, the host's reason, and
%% a read and a write after `Left(Closed)`. The garbage is sent once both
%% wait on the socket. Written after the code, a regression test
tls_handshake_fails_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Accepted} = accept(Listener, 5000),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() -> EntryProcess ! {read, read(Accepted, 5000)} end,
                                     <<"reader">>),
               Writer = ern_rt:spawn(fun() -> EntryProcess ! {wrote, write(Accepted, <<"x">>)} end,
                                     <<"writer">>),
               [ok = ern_waits:waiting(ern_rt:process_of(Caller)) || Caller <- [Reader, Writer]],
               %% the socket has taken both before the handshake fails
               SocketPid = ern_rt:process_of(Accepted),
               ok = ern_waits:until(SocketPid,
                                    fun() ->
                                        erlang:process_info(SocketPid, message_queue_len)
                                            =:= {message_queue_len, 0}
                                    end),
               ok = gen_tcp:send(Client, <<"GET / HTTP/1.0\r\n\r\n">>),
               receive {read, _} = Read -> Self ! Read end,
               receive {wrote, _} = Wrote -> Self ! Wrote end,
               Self ! {later, [read(Accepted, 5000), write(Accepted, <<"y">>)]},
               gen_tcp:close(Client)
           end),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(read)),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(wrote)),
    ?assertEqual([{'Left', 'Closed'}, {'Left', 'Closed'}], ern_waits:wait(later)).

%% report Appendix E.18, E.0 shape rule 8: a handshake that fails with no
%% read or write waiting on it answers its failure to the first read or
%% write given after: a client that writes plain text to a TLS listener,
%% and the socket `accept` answered read only once its process has taken
%% the failure. A read given no time answers `Left(Timeout)` first, as it
%% does before any other answer, the next read `Left(Other(text))`, the
%% host's reason, and a write and a read after it `Left(Closed)`. Written
%% before the code, a regression test: the read answered `Left(Closed)`, as
%% one did wherever the socket's process took the failure before it
tls_failure_answers_the_first_read_after_it_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Accepted} = accept(Listener, 5000),
               ok = gen_tcp:send(Client, <<"GET / HTTP/1.0\r\n\r\n">>),
               ok = failure_taken(Accepted),
               Self ! {after_failure, [read(Accepted, 0), read(Accepted, 5000),
                                       write(Accepted, <<"x">>), read(Accepted, 5000)]},
               gen_tcp:close(Client)
           end),
    ?assertMatch([{'Left', 'Timeout'}, {'Left', {'Other', _}}, {'Left', 'Closed'},
                  {'Left', 'Closed'}],
                 ern_waits:wait(after_failure)).

%% report Appendix E.18: a handshake that fails with a write waiting on it
%% answers its failure to that write alone: a client that writes plain text
%% to a TLS listener once a write waits on the socket `accept` answered,
%% the write answering `Left(Other(text))`, and a read given once the
%% socket's process has taken the failure `Left(Closed)`. Written before
%% the code, and passing before it
tls_failure_answered_to_the_write_waiting_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Accepted} = accept(Listener, 5000),
               EntryProcess = self(),
               Writer = ern_rt:spawn(fun() -> EntryProcess ! {wrote, write(Accepted, <<"x">>)} end,
                                     <<"writer">>),
               ok = ern_waits:waiting(ern_rt:process_of(Writer)),
               %% the socket has taken the write before the handshake fails
               SocketPid = ern_rt:process_of(Accepted),
               ok = ern_waits:until(SocketPid,
                                    fun() ->
                                        erlang:process_info(SocketPid, message_queue_len)
                                            =:= {message_queue_len, 0}
                                    end),
               ok = gen_tcp:send(Client, <<"GET / HTTP/1.0\r\n\r\n">>),
               Wrote = receive {wrote, Answer} -> Answer end,
               ok = failure_taken(Accepted),
               Self ! {answers, [Wrote, read(Accepted, 5000)]},
               gen_tcp:close(Client)
           end),
    ?assertMatch([{'Left', {'Other', _}}, {'Left', 'Closed'}], ern_waits:wait(answers)).

%% report Appendix E.18: after a fatal alert of its own the host closes a
%% connection over TLS at once, so that a socket whose handshake failed, its
%% client over TCP having written plain text and holding its connection
%% open, ends at once by `close` and by `kill`, and its host's socket is
%% gone. A host that waited after its alert would take all of ALERT_WAIT,
%% and half tells the two apart under any load. Written first, a
%% regression test: the host's process of the connection read for 5
%% seconds after its alert, and the close and the kill waited for it
tls_ends_at_once_after_its_handshake_failed_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Half = ?ALERT_WAIT div 2,
         ?assertMatch([{close, Closed, gone}, {kill, Killed, gone}]
                        when Closed < Half andalso Killed < Half,
                      [ended_after_a_failed_handshake(Server, How) || How <- [close, kill]])
     end}.

%% A socket over TLS that a listener with Server's certificate accepted,
%% whose first read answered its handshake's failure, ended How, by a close
%% or a kill: the milliseconds the end took, and the host's socket of the
%% connection, `gone` once it has closed. The client's connection stays open
%% until then.
ended_after_a_failed_handshake(Server, How) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Socket} = accept(Listener, 5000),
               {ok, ClientPort} = inet:port(Client),
               HostSocket = tls_host_socket(ClientPort),
               ok = gen_tcp:send(Client, <<"GET / HTTP/1.0\r\n\r\n">>),
               {'Left', {'Other', _}} = read(Socket, 5000),
               Start = erlang:monotonic_time(millisecond),
               ok = case How of
                        close -> ended_by(Socket, fun() -> 'Unit' = close(Socket) end);
                        kill -> ended_by(Socket, fun() -> ern_rt:kill(Socket) end)
                    end,
               Took = erlang:monotonic_time(millisecond) - Start,
               Gone = case gone([HostSocket], ?ALERT_WAIT div 2) of
                          [HostSocket] -> gone;
                          [] -> open
                      end,
               gen_tcp:close(Client),
               'Unit' = close_listener(Listener),
               Self ! {ended, {How, Took, Gone}}
           end),
    ern_waits:wait(ended).

%% report Appendix E.18: a socket over TLS that `accept` answered, closed
%% while its handshake runs, answers the read that waits for the handshake
%% `Left(Closed)`, ends, and lets go of its connection once each process
%% it made has ended: a far end that has sent nothing reads the close, and
%% one paused after the server's hello over TLS 1.2 or over TLS 1.3 is let
%% go after. A regression test, written after the code, which covers TLS 1.3
%% since the socket ends there without asking the host
tls_closed_while_shaking_hands_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Cases = [waiting, 'tlsv1.2', 'tlsv1.3'],
         ?assertEqual([{Case, {'Left', 'Closed'}, {ern, closed}, gone,
                        case Case of waiting -> {error, closed}; _ -> let_go end}
                       || Case <- Cases],
                      [closed_while_shaking_hands(Server, Case) || Case <- Cases])
     end}.

%% A socket over TLS that a listener with Server's certificate accepted,
%% closed as a read waits for its handshake, which the far end has not
%% begun or has paused after the server's hello over the version Case: the
%% read's answer, the socket's end, its host socket, `gone` once it has
%% closed, waited for once the far end has answered the close and each
%% process the socket made has ended, and the far end's end, read or let
%% go.
closed_while_shaking_hands(Server, Case) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% waits in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Socket} = accept(Listener, 5000),
               {ok, ClientName} = inet:sockname(Client),
               [HostSocket] = [Q || Q <- erlang:ports(),
                                    erlang:port_info(Q, name) =:= {name, "tcp_inet"},
                                    inet:peername(Q) =:= {ok, ClientName}],
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() -> EntryProcess ! {read, read(Socket, 20000)} end,
                                     <<"reader">>),
               ok = ern_waits:waiting(ern_rt:process_of(Reader)),
               FarEnd = shaking_hands(Case, Client),
               SocketPid = ern_rt:process_of(Socket),
               %% the socket has taken the read before the close
               ok = ern_waits:until(SocketPid,
                                    fun() ->
                                        erlang:process_info(SocketPid, message_queue_len)
                                            =:= {message_queue_len, 0}
                                    end),
               SocketRef = erlang:monitor(process, SocketPid),
               HostSocketRef = erlang:monitor(port, HostSocket),
               'Unit' = close(Socket),
               Ended = receive {'DOWN', SocketRef, process, _, ExitReason} -> ExitReason end,
               Read = receive {read, Answer} -> Answer end,
               Made = [Pid || Pid <- erlang:processes(),
                              erlang:process_info(Pid, parent) =:= {parent, SocketPid}],
               FarEnded = far_closed(FarEnd),
               ok = ern_waits:ended(Made),
               Gone = receive {'DOWN', HostSocketRef, port, HostSocket, _} -> gone end,
               Self ! {closed, {Case, Read, Ended, Gone, FarEnded}}
           end),
    ern_waits:wait(closed).

%% The far end of a handshake on Client: none begun, or one paused after
%% the server's hello over Version.
shaking_hands(waiting, Client) ->
    Client;
shaking_hands(Version, Client) ->
    {ok, Paused, _} = ssl:connect(Client, [binary, {active, false}, {verify, verify_none},
                                           {versions, [Version]},
                                           {server_name_indication, disable},
                                           {handshake, hello}], 5000),
    Paused.

%% How the far end's connection ended, read and then closed where it began
%% no handshake, and let go where it paused one, by the host's cancel of a
%% paused handshake, since its close waits for the handshake to go on.
far_closed(Client) when is_port(Client) ->
    {_, Ended} = taken(Client, 0),
    ok = gen_tcp:close(Client),
    Ended;
far_closed(Paused) ->
    _ = ssl:handshake_cancel(Paused),
    let_go.

%% report Appendix E.18: the handshake runs in the socket's own process
%% once `accept` has answered, so a client that connects and does not
%% shake hands holds up no other: the next client's handshake completes
%% while the first waits, and a read that times out on the first, waiting
%% for its handshake, leaves the handshake under way, which completes once
%% the client shakes hands. Written after the code, a regression test
tls_slow_handshake_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% a wait in the host's code, the deadlock detector's foreign code
               {ok, Slow} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', First} = accept(Listener, 5000),
               EntryProcess = self(),
               _ = spawn(fun() ->
                             {'Right', Fast} = connect_tls(<<"localhost">>, Port,
                                                           'Unverified', 5000),
                             {'Right', 'Unit'} = write(Fast, <<"fast">>),
                             EntryProcess ! wrote,
                             receive done -> ok end
                         end),
               {'Right', Second} = accept(Listener, 5000),
               Self ! {second, read(Second, 5000)},
               receive wrote -> ok end,
               Self ! {first, read(First, 50)},
               %% the slow client shakes hands at last, over its connection
               {ok, Upgraded} = ssl:connect(Slow, [binary, {active, false},
                                                   {verify, verify_none}], 5000),
               ok = ssl:send(Upgraded, <<"slow">>),
               Self ! {first_later, read(First, 5000)},
               ssl:close(Upgraded)
           end),
    ?assertEqual({'Right', <<"fast">>}, ern_waits:wait(second)),
    ?assertEqual({'Left', 'Timeout'}, ern_waits:wait(first)),
    ?assertEqual({'Right', <<"slow">>}, ern_waits:wait(first_later)).

%% Appendix E.18: a `readForever` that is the first read of a socket over
%% TLS that `acceptForever` answered waits for the handshake without a
%% limit, and answers what the far end sends once it has shaken hands. The
%% far end connects over TCP, and shakes hands once the socket watches its
%% reader. Written with the requests
tls_read_forever_waits_for_the_handshake_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% waits in the host's code, the deadlock detector's foreign code
               {ok, Slow} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Socket} = accept_forever(Listener),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() -> EntryProcess ! {read, read_forever(Socket)} end,
                                     <<"reader">>),
               ok = ern_waits:watching(ern_rt:process_of(Socket), ern_rt:process_of(Reader)),
               {ok, Upgraded} = ssl:connect(Slow, [binary, {active, false},
                                                   {verify, verify_none}], 5000),
               ok = ssl:send(Upgraded, <<"slow">>),
               Self ! {read, receive {read, Read} -> Read end},
               ssl:close(Upgraded)
           end),
    ?assertEqual({'Right', <<"slow">>}, ern_waits:wait(read)).

%% report Appendix E.1, E.17, E.18: what `listenTls` answers for a file it
%% cannot read or refuses, for one missing, one it may not read and a
%% directory, a key's file with no key in it and a certificate's with no
%% certificate; and `Left(Invalid)` for a path that holds U+0000.
%%
%% A regression test: the host's term stood in `Other(text)`, pretty-printed
%% over two lines, and a missing file was not `NotFound`, and a directory
%% was the host's words; and, written after the code, a file it could not
%% read answered `Fs`'s answer bare, as a port refused answers, naming no
%% file; and, written before the code, the text wrote the answer's
%% constructor, `missing.key: NotFound`. It does not cover a key of a kind
%% the host does not take, `not a key`
listen_tls_refused_test() ->
    #{dir := Dir, server := {Certificate, Key}} = pki(),
    Unreadable = filename:join(Dir, "unreadable.key"),
    {ok, _} = file:copy(Key, Unreadable),
    ok = file:change_mode(Unreadable, 8#000),
    Garbage = filename:join(Dir, "garbage.key"),
    ok = file:write_file(Garbage, <<"no key here\n">>),
    Empty = filename:join(Dir, "empty.pem"),
    ok = file:write_file(Empty, <<>>),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {listened,
                       [listen_tls(0, {Certificate, Missing})
                        || Missing <- [filename:join(Dir, "missing.key"), Unreadable, Garbage]]
                       ++ [listen_tls(0, {filename:join(Dir, "missing.pem"), Key}),
                           listen_tls(0, {Empty, Key}),
                           listen_tls(0, {Certificate, Key ++ [0]}),
                           listen_tls(0, {Dir, Key}),
                           listen_tls(0, {Certificate, Dir})]}
           end),
    Refused = fun(File, What) -> {'Left', {'Other', list_to_binary([File, ": ", What])}} end,
    ?assertEqual([Refused(filename:join(Dir, "missing.key"), "no such file or directory"),
                  Refused(Unreadable, "permission denied"),
                  Refused(Garbage, "not one key"),
                  Refused(filename:join(Dir, "missing.pem"), "no such file or directory"),
                  Refused(Empty, "no certificate"),
                  {'Left', 'Invalid'},
                  Refused(Dir, "the wrong kind of file"),
                  Refused(Dir, "the wrong kind of file")],
                 ern_waits:wait(listened)).

%% report Appendix E.18: where `listenTls` cannot read or refuses both of
%% its files, its answer is `Left(Other(text))` naming one of them: two
%% missing, each `no such file or directory`, two the host refuses, and one
%% missing beside one refused
listen_tls_both_refused_test() ->
    Dir = ern_helpers:tmp("ern_tcp_tls_"),
    Garbage = filename:join(Dir, "garbage.key"),
    ok = file:write_file(Garbage, <<"no key here\n">>),
    Empty = filename:join(Dir, "empty.pem"),
    ok = file:write_file(Empty, <<>>),
    [MissingPem, MissingKey] = [filename:join(Dir, Name) || Name <- ["missing.pem", "missing.key"]],
    Missing = "no such file or directory",
    Pairs = [{{MissingPem, Missing}, {MissingKey, Missing}},
             {{Empty, "no certificate"}, {Garbage, "not one key"}},
             {{MissingPem, Missing}, {Garbage, "not one key"}},
             {{Empty, "no certificate"}, {MissingKey, Missing}}],
    Self = self(),
    ok = quietly(fun() ->
                     Self ! {listened, [listen_tls(0, {Certificate, Key})
                                        || {{Certificate, _}, {Key, _}} <- Pairs]}
                 end),
    Refused = fun({File, What}) -> {'Left', {'Other', list_to_binary([File, ": ", What])}} end,
    [?assert(lists:member(Answer, [Refused(CertificateRefused), Refused(KeyRefused)]))
     || {{CertificateRefused, KeyRefused}, Answer} <- lists:zip(Pairs, ern_waits:wait(listened))].

%% report Appendix E.18: `listenTls` refuses a key that is not the
%% certificate's, `Left(Other(text))`, the key's file named, `key.pem: not
%% the certificate's key`: an EC, an RSA and an Ed25519 certificate, each
%% with the key of another certificate of its kind and with the key of each
%% other kind. Written before the code, a regression test: the listener
%% opened, and each handshake over it failed
listen_tls_refuses_another_key_test() ->
    Pairs = pairs(),
    Mismatched = [{Certificate, Key}
                  || {Kind, [{Certificate, _}, {_, Second}]} <- Pairs,
                     Key <- [Second | [First || {Other, [{_, First}, _]} <- Pairs,
                                                Other =/= Kind]]],
    Self = self(),
    ok = quietly(fun() -> Self ! {listened, [listen_tls(0, Pair) || Pair <- Mismatched]} end),
    ?assertEqual([{'Left', {'Other', list_to_binary([Key, ": not the certificate's key"])}}
                  || {_, Key} <- Mismatched],
                 ern_waits:wait(listened)).

%% report Appendix E.18: `listenTls` takes an EC, an RSA and an Ed25519
%% certificate, each with its own key, and a handshake over the listener
%% succeeds: a client over TLS reads what the server wrote. Written before
%% the code, which is to refuse no good pair, and passing before it
listen_tls_takes_its_own_key_test() ->
    Own = [Pair || {_, Pairs} <- pairs(), Pair <- Pairs],
    Self = self(),
    ok = quietly(fun() -> Self ! {greeted, [greeted(Pair) || Pair <- Own]} end),
    ?assertEqual(lists:duplicate(length(Own), {'Right', <<"paired">>}), ern_waits:wait(greeted)).

%% report Appendix E.18: a listener serves a pair written over its files
%% once the host reads them again, with no restart, `ssl:clear_pem_cache/0`
%% standing in for the host's look every 2 minutes: a client that verifies
%% the first certificate is served and one that verifies the second fails
%% before the files are written over and after, until the clear, and from
%% the clear the second is served and the first fails. Written after the
%% code, which gives the host the files' paths
tls_serves_a_pair_written_over_its_files_test() ->
    #{dir := Dir, self_signed := {First, _} = FirstPair,
      self_signed_leaf := {Second, _} = SecondPair} = pki(),
    Served = copied(Dir, "served", FirstPair),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Served),
               Verified = fun() ->
                              [ern_helpers:side(connected_to(Listener, <<"localhost">>,
                                                             verified(File)))
                               || File <- [First, Second]]
                          end,
               Before = Verified(),
               ok = written_over(Served, SecondPair),
               WrittenOver = Verified(),
               ok = ssl:clear_pem_cache(),
               Self ! {served, [Before, WrittenOver, Verified()]}
           end),
    ?assertEqual([['Right', 'Left'], ['Right', 'Left'], ['Left', 'Right']],
                 ern_waits:wait(served)).

%% report Appendix E.18: a pair the host reads again is not checked, and
%% one that is not one fails each handshake: a certificate written over
%% the certificate's file with the first key left, the host's cache
%% cleared, fails the handshake of each connection the listener accepts,
%% the client's connect and the server's first read answering `Left`, and
%% the listener lives and accepts the next. Written after the code, which
%% checks a pair at the listen alone
tls_takes_a_pair_written_over_unchecked_test() ->
    #{dir := Dir, self_signed := FirstPair, self_signed_leaf := {Second, _}} = pki(),
    {Certificate, _} = Served = copied(Dir, "served", FirstPair),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Served),
               {'Right', <<"paired">>} = greeted_by(Listener),
               {ok, _} = file:copy(Second, Certificate),
               ok = ssl:clear_pem_cache(),
               Self ! {shaken, [shaken(Listener) || _ <- [first, second]]},
               Self ! {port, ern_helpers:side(port(Listener))}
           end),
    ?assertMatch([{{'Left', _}, {'Left', {'Other', _}}}, {{'Left', _}, {'Left', {'Other', _}}}],
                 ern_waits:wait(shaken)),
    ?assertEqual('Right', ern_waits:wait(port)).

%% report Appendix E.18: a file the host reads again and then cannot read
%% or refuses fails each handshake as it begins, the far end reading the
%% connection's close, with what `listenTls` answers for the file: the
%% first read or write given once `accept` has answered answers what a
%% `listenTls` over the two files answers then, and the next read
%% `Left(Closed)`; and the listener lives. So for the certificate's file
%% removed, emptied, unreadable and a directory, and the key's removed,
%% emptied, unreadable, holding its key twice, garbled and a directory,
%% `ssl:clear_pem_cache/0` standing in for the host's look every 2 minutes,
%% each file's name holding a letter beyond ASCII.
%%
%% Each answer is the file's name and one of E.18's words, `Io.errorText`'s
%% for a file it cannot read, so that none holds the key, a certificate's
%% file the host may not read `cert.pem: permission denied` among them. The
%% first is a read, a line read, a `readForever`, a `readLineForever` or,
%% for the key's removed file, a write.
%%
%% Written before the code, a regression test: each first read and write
%% answered `Left(Closed)`, since the host's ssl refuses the handover of
%% such a connection to the socket's process, and closes it as the worker
%% that accepted it ends
tls_fails_each_handshake_over_a_file_it_refuses_test() ->
    #{dir := Dir, self_signed := Pair} = pki(),
    {ok, KeyPem} = file:read_file(element(2, Pair)),
    Read = fun(Socket) -> read(Socket, 5000) end,
    Unreadable = fun(File) -> file:change_mode(File, 8#000) end,
    Emptied = fun(File) -> file:write_file(File, <<>>) end,
    Breaks = [{"cert_removed", certificate, fun file:delete/1, Read},
              {"cert_emptied", certificate, Emptied,
               fun(Socket) -> read_line(Socket, 100, 5000) end},
              {"cert_unreadable", certificate, Unreadable, Read},
              {"cert_directory", certificate, fun made_a_directory/1, Read},
              {"key_removed", key, fun file:delete/1,
               fun(Socket) -> write(Socket, <<"x">>) end},
              {"key_emptied", key, Emptied, fun read_forever/1},
              {"key_unreadable", key, Unreadable, Read},
              {"key_twice", key, fun(File) -> file:write_file(File, [KeyPem, KeyPem]) end,
               fun(Socket) -> read_line_forever(Socket, 100) end},
              {"key_garbled", key, fun(File) -> file:write_file(File, garbled(KeyPem)) end,
               Read},
              {"key_directory", key, fun made_a_directory/1, Read}],
    Self = self(),
    ok = quietly(fun() ->
                     Self ! {refused, [refused_at_the_handshake(Dir, Pair, Break)
                                       || Break <- Breaks]}
                 end),
    Refused = ern_waits:wait(refused),
    Closed = {'Left', 'Closed'},
    ?assertEqual([{Name, Closed, Listened, Closed, 'Right'}
                  || #refused{file = Name, listened = Listened} <- Refused],
                 [{Name, Connected, First, Next, Lives}
                  || #refused{file = Name, connected = Connected, first = First, next = Next,
                              lives = Lives} <- Refused]),
    Named = fun(Name, Word) ->
                {'Left', {'Other', unicode:characters_to_binary([Name, ": ", Word])}}
            end,
    Words = ["no such file or directory", "permission denied", "the wrong kind of file",
             "no certificate", "not one key", "not a key"],
    ?assertEqual([], [{Name, First} || #refused{file = Name, first = First} <- Refused,
                                       not lists:member(First, [Named(Name, Word)
                                                                || Word <- Words])]),
    Answered = maps:from_list([{filename:basename(Name), First}
                               || #refused{file = Name, first = First} <- Refused]),
    ?assertEqual([Named(filename:join(Dir, Name), Word)
                  || {Name, Word} <- [{"cert_emptied_é.pem", "no certificate"},
                                      {"cert_unreadable_é.pem", "permission denied"},
                                      {"key_twice_é.key", "not one key"},
                                      {"key_garbled_é.key", "not a key"}]],
                 [maps:get(Name, Answered)
                  || Name <- ["cert_emptied_é.pem", "cert_unreadable_é.pem",
                              "key_twice_é.key", "key_garbled_é.key"]]).

%% report Appendix E.18: a key's file the host cannot decode as a connection
%% begins fails each handshake as one it refuses does, with what
%% `listenTls` answers for it, and never with the host's reason, which
%% holds the key: a key encrypted with a password, which the host answers
%% naming no file, and a key's block that says it is encrypted and is not,
%% each `key.pem: not a key`. Written with the fix, without which the first
%% answered the host's term and the second `not one key`.
%%
%% So does a key's block that says it holds a key encrypted in PKCS #8 and
%% holds none, each kind of it (encrypted_blocks/1), the answer the file's
%% name and E.18's words alone, so that the wrapped key's holds no part of
%% it. Written with the listen's fix, without which each handshake answered
%% so, a regression test, and `listenTls` over the file answered the host's
%% raise, the wrapped key whole in it
tls_fails_each_handshake_over_a_key_it_cannot_decode_test() ->
    #{dir := Dir, self_signed := Pair} = pki(),
    Read = fun(Socket) -> read(Socket, 5000) end,
    Breaks = [{"key_encrypted", key, rewritten(fun encrypted/1), Read},
              {"key_stray_line", key, rewritten(fun stray_line/1), Read}]
        ++ [{"key_" ++ Name, key, rewritten(encrypted_block(Name)), Read}
            || Name <- ["relabeled", "zeros", "wrapped"]],
    Self = self(),
    ok = quietly(fun() ->
                     Self ! {refused, [refused_at_the_handshake(Dir, Pair, Break)
                                       || Break <- Breaks]}
                 end),
    Refused = ern_waits:wait(refused),
    Closed = {'Left', 'Closed'},
    NotAKey = fun(File) ->
                  {'Left', {'Other', unicode:characters_to_binary([File, ": not a key"])}}
              end,
    ?assertEqual([{NotAKey(File), Closed, NotAKey(File), 'Right'}
                  || #refused{file = File} <- Refused],
                 [{First, Next, Listened, Lives}
                  || #refused{first = First, next = Next, listened = Listened,
                              lives = Lives} <- Refused]).

%% report Appendix E.18, §11: a file the host cannot decode as it begins a
%% connection, written over a running listener's, ends the host's process
%% of the connection as that process starts, a key of a kind the host does
%% not take, an X25519 key, and a certificate's block that says it is
%% encrypted and is not among such files. Run as `ern run` runs it, the
%% host reading the file again at `ssl:clear_pem_cache/0`, which stands in
%% for its look every 2 minutes: the accept waiting answers the socket,
%% whose first read answers what `listenTls` answers for the file,
%% `key.pem: not a key` and `cert.pem: no certificate`, and nothing reaches
%% the run's standard error, where the host's reports of the process, which
%% hold the key, would stand. Each runs through bin/ern, whose standard
%% error is the run's.
%%
%% Written with the fix, without which the accept never answered and the
%% reports were written.
%%
%% A key's block that says it holds a key encrypted in PKCS #8 and holds
%% none, each kind of it (encrypted_blocks/1), which the host's process
%% refuses as it starts, answers `key.pem: not a key` too, and a
%% certificate's file that holds one after its certificate, which ends the
%% process, `cert.pem: no certificate`, nothing reaching standard error.
%% Written with the listen's fix, without which each answered so, a
%% regression test
tls_fails_a_handshake_the_host_cannot_begin_test_() ->
    {timeout, 60, fun tls_fails_a_handshake_the_host_cannot_begin/0}.

tls_fails_a_handshake_the_host_cannot_begin() ->
    #{dir := Dir, self_signed := Pair} = pki(),
    ern_helpers:write(Dir, "src/broken.ern",
        "foreign fn cleared() : Foreign.Term = \"ssl:clear_pem_cache/0\"\n"
        "export fn main() : Unit =\n"
        "    match Os.arguments {\n"
        "        [certificate, key, broken, over] ->\n"
        "            match Tcp.listenTls(\"127.0.0.1\", 0, Path(certificate), Path(key)) {\n"
        "                Right(listener) -> served(listener, Path(broken), Path(over))\n"
        "              | Left(error) -> Io.println(Io.show(error))\n"
        "            }\n"
        "      | _ -> Unit\n"
        "    }\n"
        "fn served(listener : Address(Tcp.ListenerMsg), broken : Path, over : Path) : Unit = {\n"
        "    let _ = match Fs.read(broken, 5000) {\n"
        "        Right(bytes) -> Fs.write(over, bytes, 5000)\n"
        "      | Left(error) -> Left(error)\n"
        "    };\n"
        "    let _ = cleared();\n"
        "    match Tcp.port(listener) {\n"
        "        Right(port) -> {\n"
        "            let _ = spawn(fn() = connected(port));\n"
        "            match Tcp.accept(listener, 5000) {\n"
        "                Right(socket) -> Io.println(Io.show(Tcp.read(socket, 5000)))\n"
        "              | Left(error) -> Io.println(Io.show(error))\n"
        "            }\n"
        "        }\n"
        "      | Left(error) -> Io.println(Io.show(error))\n"
        "    }\n"
        "}\n"
        "fn connected(port : Int) : Unit = {\n"
        "    let _ = Tcp.connectTls(\"127.0.0.1\", port, Tcp.Unverified, 5000);\n"
        "    Unit\n"
        "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {ok, CertificatePem} = file:read_file(element(1, Pair)),
    {ok, KeyPem} = file:read_file(element(2, Pair)),
    Unusable = ern_helpers:write(Dir, "x25519.key", unusable_key()),
    StrayLine = ern_helpers:write(Dir, "stray_line.pem", stray_line(CertificatePem)),
    EncryptedBlocks = encrypted_blocks(KeyPem),
    Blocks = [{Name, ern_helpers:write(Dir, Name ++ ".key", Block)}
              || {Name, Block} <- EncryptedBlocks],
    {_, Wrapped} = lists:keyfind("wrapped", 1, EncryptedBlocks),
    CombinedBlock = ern_helpers:write(Dir, "combined_block.pem", [CertificatePem, Wrapped]),
    Ran = fun(Name, Broken, Which, Word) ->
              {Certificate, Key} = copied(Dir, Name ++ "_served", Pair),
              Over = case Which of
                         certificate -> Certificate;
                         key -> Key
                     end,
              [Output, Errors] = [filename:join(Dir, Name ++ Stream) || Stream <- [".out", ".err"]],
              Arguments = [Dir ++ "/build/broken.erc", Certificate, Key, Broken, Over],
              Status = os:cmd(lists:flatten(["bin/ern run", [[" '", Argument, "'"]
                                                             || Argument <- Arguments],
                                             " >'", Output, "' 2>'", Errors, "'; echo $?"])),
              {ok, Written} = file:read_file(Output),
              {ok, Said} = file:read_file(Errors),
              {{"0\n", iolist_to_binary(["Left(Io.Other(\"", Over, ": ", Word, "\"))\n"]), <<>>},
               {Status, Written, Said}}
          end,
    [?assertEqual(Expected, Got)
     || {Expected, Got} <- [Ran("unusable", Unusable, key, "not a key"),
                            Ran("stray_line", StrayLine, certificate, "no certificate")]
            ++ [Ran(Name, Block, key, "not a key") || {Name, Block} <- Blocks]
            ++ [Ran("combined_block", CombinedBlock, certificate, "no certificate")]].

%% A listener over copies of Pair's files in Dir, named Name, which serves a
%% client before Break breaks its certificate's file or its key's, as Which
%% says, and the host's cache is cleared: what it answers then, `#refused{}`,
%% First given once `accept` has answered.
refused_at_the_handshake(Dir, Pair, {Name, Which, Break, First}) ->
    {Certificate, Key} = Served = copied(Dir, Name ++ "_é", Pair),
    Broken = case Which of
                 certificate -> Certificate;
                 key -> Key
             end,
    {'Right', Listener} = listen_tls(0, Served),
    {'Right', <<"paired">>} = greeted_by(Listener),
    ok = Break(Broken),
    ok = ssl:clear_pem_cache(),
    {'Right', Port} = port(Listener),
    EntryProcess = self(),
    _ = spawn(fun() ->
                  EntryProcess ! {connected, connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 5000)}
              end),
    {'Right', Socket} = accept(Listener, 5000),
    Given = First(Socket),
    Next = read(Socket, 5000),
    Connected = receive {connected, Answer} -> Answer end,
    #refused{file = Broken, connected = Connected, first = Given, next = Next,
             listened = listen_tls(0, Served), lives = ern_helpers:side(port(Listener))}.

%% A file replaced by a directory of its name.
made_a_directory(File) ->
    ok = file:delete(File),
    file:make_dir(File).

%% A key's file in PEM whose key does not decode, its DER cut short, which
%% the host's reason at a handshake then holds.
garbled(Pem) ->
    [{Type, Der, not_encrypted}] = public_key:pem_decode(Pem),
    public_key:pem_encode([{Type, binary:part(Der, 0, byte_size(Der) - 8), not_encrypted}]).

%% A break that writes Change of a file's text over the file.
rewritten(Change) ->
    fun(File) ->
        {ok, Pem} = file:read_file(File),
        file:write_file(File, Change(Pem))
    end.

%% A file in PEM of an EC key, the key encrypted with a password, which
%% the host reads with none as a connection begins and cannot decode.
encrypted(Pem) ->
    [Entry] = public_key:pem_decode(Pem),
    public_key:pem_encode([public_key:pem_entry_encode(
                             'ECPrivateKey', public_key:pem_entry_decode(Entry),
                             {{"AES-128-CBC", crypto:strong_rand_bytes(16)}, "password"})]).

%% A file in PEM whose first block says it is encrypted and holds none of
%% an encrypted block's other lines, at which the host's decoder raises,
%% the next line, the block's base64, in the raise.
stray_line(Pem) ->
    [First, Rest] = binary:split(Pem, <<"\n">>),
    iolist_to_binary([First, <<"\nProc-Type: 4,ENCRYPTED\n">>, Rest]).

%% Of a key's file in PEM, files whose one block says it holds a key
%% encrypted in PKCS #8, `ENCRYPTED PRIVATE KEY`, and holds none, at which
%% the host's decoder raises, by name: the key in PKCS #8, whose first
%% element, its version, the raise holds; three bytes of zeros, the base64
%% `AAAA`; and the key in an OCTET STRING, which the raise holds whole. The
%% key in PKCS #8, a P-256 key's, is 138 bytes, whose length DER writes in
%% one byte after 16#81.
encrypted_blocks(Pem) ->
    [Entry] = public_key:pem_decode(Pem),
    {'PrivateKeyInfo', Der, not_encrypted} =
        public_key:pem_entry_encode('PrivateKeyInfo', public_key:pem_entry_decode(Entry)),
    Block = fun(Bytes) ->
                public_key:pem_encode([{'EncryptedPrivateKeyInfo', Bytes, not_encrypted}])
            end,
    [{"relabeled", Block(Der)}, {"zeros", Block(<<0, 0, 0>>)},
     {"wrapped", Block(<<4, 16#81, (byte_size(Der)), Der/binary>>)}].

%% The change of a key's file in PEM to the block encrypted_blocks/1 names
%% Name.
encrypted_block(Name) ->
    fun(Pem) ->
        {_, Block} = lists:keyfind(Name, 1, encrypted_blocks(Pem)),
        Block
    end.

%% A key's file in PEM whose key is an X25519 key in PKCS #8, of a kind the
%% host does not take for a server: it refuses the key as a listener
%% starts, and a process of its connection that begins with the key ends
%% as it starts.
unusable_key() ->
    Der = <<16#30, 16#2e, 2, 1, 0, 16#30, 5, 6, 3, 16#2b, 16#65, 16#6e, 4, 16#22, 4, 16#20,
            (crypto:strong_rand_bytes(32))/binary>>,
    public_key:pem_encode([{'PrivateKeyInfo', Der, not_encrypted}]).

%% Once the process of Socket, a socket over TLS that `accept` answered,
%% has taken its handshake's failure: its writer, which shook hands, waits
%% as one whose handshake failed (ern_tcp's handshake_failed/2), having
%% told the socket's process first, whose mailbox is then empty.
%%
%% The writer is waited for first: the socket's process names it once it
%% runs on its opener's go, which the accept's answer does not wait for.
failure_taken(Socket) ->
    SocketPid = ern_rt:process_of(Socket),
    ok = ern_waits:until(SocketPid, fun() -> writer_of(SocketPid) =/= undefined end),
    Writer = writer_of(SocketPid),
    ok = ern_waits:until(Writer, fun() ->
                                     erlang:process_info(Writer, current_function)
                                         =:= {current_function, {ern_tcp, handshake_failed, 2}}
                                 end),
    ern_waits:until(SocketPid, fun() ->
                                   erlang:process_info(SocketPid, message_queue_len)
                                       =:= {message_queue_len, 0}
                               end).

%% The writer the socket's process SocketPid names, undefined until the
%% process has run on its opener's go (ern_rt:writes_through/1).
writer_of(SocketPid) ->
    {_, Writer} = erlang:process_info(SocketPid, {dictionary, '$ern_writer'}),
    Writer.

%% report Appendix E.18: the runtime moves neither setting of the host's
%% that its look at a listener's files every 2 minutes depends on: once a
%% `listenTls` has started the host's ssl, the cache's interval and its
%% bypass are unset. Written after the code
tls_leaves_the_pem_cache_settings_test() ->
    #{server := Server} = pki(),
    _ = quiet_host(fun() -> application:stop(ssl) end),
    false = lists:keymember(ssl, 1, application:which_applications()),
    Self = self(),
    ok = quietly(fun() -> Self ! {listened, ern_helpers:side(listen_tls(0, Server))} end),
    ?assertEqual('Right', ern_waits:wait(listened)),
    ?assert(lists:keymember(ssl, 1, application:which_applications())),
    ?assertEqual([undefined, undefined],
                 [application:get_env(ssl, Setting)
                  || Setting <- [ssl_pem_cache_clean, bypass_pem_cache]]).

%% report Appendix E.18: a certificate with a key that is not its own is
%% answered first for what is wrong with a file, as before: a key's file it
%% may not read, `permission denied`, one that holds no key, a certificate
%% alone, and one that holds two keys, `not one key`, and a certificate's
%% file that holds no certificate, `no certificate`. Written before the
%% code, and passing before it
listen_tls_refuses_a_file_first_test() ->
    [{ec, [{Certificate, _}, {OtherCertificate, OtherKey}]}, {rsa, [{_, RsaKey}, _]} | _] =
        pairs(),
    Dir = filename:dirname(Certificate),
    Unreadable = filename:join(Dir, "unreadable.key"),
    {ok, _} = file:copy(OtherKey, Unreadable),
    ok = file:change_mode(Unreadable, 8#000),
    Two = filename:join(Dir, "two.key"),
    {ok, First} = file:read_file(OtherKey),
    {ok, Second} = file:read_file(RsaKey),
    ok = file:write_file(Two, [First, Second]),
    Empty = filename:join(Dir, "empty.pem"),
    ok = file:write_file(Empty, <<>>),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {listened, [listen_tls(0, {Certificate, Key})
                                  || Key <- [Unreadable, OtherCertificate, Two]]
                                 ++ [listen_tls(0, {Empty, OtherKey})]}
           end),
    Refused = fun(File, What) -> {'Left', {'Other', list_to_binary([File, ": ", What])}} end,
    ?assertEqual([Refused(Unreadable, "permission denied"),
                  Refused(OtherCertificate, "not one key"),
                  Refused(Two, "not one key"), Refused(Empty, "no certificate")],
                 ern_waits:wait(listened)).

%% report Appendix E.18: `listenTls` answers a key's file whose one key does
%% not decode `Left(Other(text))`, the file's name and `not a key`, and
%% never the host's reason, which may hold the key: a key's DER cut short.
%% Written before the code, a regression test: the answer was the host's
%% word, `garbled.key: wrong_password`
listen_tls_refuses_a_garbled_key_test() ->
    #{dir := Dir, self_signed := {Certificate, Key}} = pki(),
    {ok, KeyPem} = file:read_file(Key),
    Garbled = filename:join(Dir, "garbled.key"),
    ok = file:write_file(Garbled, garbled(KeyPem)),
    Self = self(),
    ok = quietly(fun() -> Self ! {listened, listen_tls(0, {Certificate, Garbled})} end),
    ?assertEqual({'Left', {'Other', list_to_binary([Garbled, ": not a key"])}},
                 ern_waits:wait(listened)).

%% report Appendix E.18: `listenTls` answers a file whose text the host
%% cannot decode, at which its decoder raises, with the file's name and
%% E.18's words, and never with the raise, which holds the key: a key's
%% block that says it is encrypted and is not, and one whose text is no
%% base64, `key.pem: not a key`; a certificate's file whose block says so,
%% and one that holds such a key's block after its certificate,
%% `cert.pem: no certificate`. Written with the fix, without which the
%% answers were the raises, the key's base64 among them, naming no file.
%%
%% So are a key's block that says it holds a key encrypted in PKCS #8 and
%% holds none, each kind of it (encrypted_blocks/1), and a certificate's
%% file that holds such a block after its certificate. Each answer is the
%% file's name and E.18's words alone, so the wrapped key's answers hold
%% no part of it. Written with the fix, without which each answered the
%% host's raise, which named no file and held the wrapped key whole
listen_tls_refuses_a_file_it_cannot_decode_test() ->
    #{dir := Dir, self_signed := {Certificate, Key}} = pki(),
    {ok, KeyPem} = file:read_file(Key),
    {ok, CertificatePem} = file:read_file(Certificate),
    StrayKey = ern_helpers:write(Dir, "stray_line.key", stray_line(KeyPem)),
    [Begin | _] = Lines = binary:split(KeyPem, <<"\n">>, [global, trim_all]),
    NoBase64 = ern_helpers:write(Dir, "no_base64.key",
                                 [Begin, <<"\nnot base64\n">>, lists:last(Lines), <<"\n">>]),
    StrayCertificate = ern_helpers:write(Dir, "stray_line.pem", stray_line(CertificatePem)),
    Combined = ern_helpers:write(Dir, "combined.pem", [CertificatePem, stray_line(KeyPem)]),
    EncryptedBlocks = encrypted_blocks(KeyPem),
    Blocks = [ern_helpers:write(Dir, Name ++ ".key", Block) || {Name, Block} <- EncryptedBlocks],
    {_, Wrapped} = lists:keyfind("wrapped", 1, EncryptedBlocks),
    CombinedBlock = ern_helpers:write(Dir, "combined_block.pem", [CertificatePem, Wrapped]),
    Self = self(),
    ok = quietly(fun() ->
                     Self ! {listened, [listen_tls(0, Pair)
                                        || Pair <- [{Certificate, StrayKey},
                                                    {Certificate, NoBase64},
                                                    {StrayCertificate, Key}, {Combined, Key}]
                                               ++ [{Certificate, Block} || Block <- Blocks]
                                               ++ [{CombinedBlock, Key}]]}
                 end),
    Refused = fun(File, What) -> {'Left', {'Other', list_to_binary([File, ": ", What])}} end,
    ?assertEqual([Refused(StrayKey, "not a key"), Refused(NoBase64, "not a key"),
                  Refused(StrayCertificate, "no certificate"),
                  Refused(Combined, "no certificate")]
                 ++ [Refused(Block, "not a key") || Block <- Blocks]
                 ++ [Refused(CombinedBlock, "no certificate")],
                 ern_waits:wait(listened)).

%% report Appendix E.18: a certificate's file holds its chain after it, and
%% the key is the first certificate's: a server's certificate with the
%% intermediate that signed it after it listens with the server's key, a
%% handshake over it succeeding, and is refused with the intermediate's
%% key, which the intermediate's certificate alone takes. Written before
%% the code, a regression test: the intermediate's key was taken
listen_tls_takes_the_first_certificates_key_test() ->
    #{chain := Chain, key := Key, intermediate := Intermediate,
      intermediate_key := IntermediateKey} = chain(),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {greeted, greeted({Chain, Key})},
               Self ! {alone, ern_helpers:side(listen_tls(0, {Intermediate, IntermediateKey}))},
               Self ! {refused, listen_tls(0, {Chain, IntermediateKey})}
           end),
    ?assertEqual({'Right', <<"paired">>}, ern_waits:wait(greeted)),
    ?assertEqual('Right', ern_waits:wait(alone)),
    ?assertEqual({'Left', {'Other', list_to_binary([IntermediateKey,
                                                    ": not the certificate's key"])}},
                 ern_waits:wait(refused)).

%% report Appendix E.18: a key the host cannot sign with is not checked,
%% and where it is not the certificate's it fails each handshake: an EC
%% certificate with an X25519 key, a key for agreeing on a secret alone,
%% which the host takes as it listens, listens, and a client's handshake
%% over it fails. Written before the code, and passing before it
listen_tls_passes_a_key_it_cannot_sign_with_test() ->
    [{ec, [{Certificate, _} | _]} | _] = pairs(),
    Agreeing = pem_entries(filename:dirname(Certificate), "x25519.key",
                           [public_key:pem_entry_encode(
                              'PrivateKeyInfo', public_key:generate_key({namedCurve, x25519}))]),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, {Certificate, Agreeing}),
               {'Right', Port} = port(Listener),
               Acceptor = spawn(fun() -> accepting(Listener, 1) end),
               Self ! {connected, connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 5000)},
               Acceptor ! done
           end),
    ?assertMatch({'Left', _}, ern_waits:wait(connected)).

%% report Appendix E.17, E.18: `connectTls` to a port where nothing listens
%% answers `Left(Refused)`, as `connect` does; to one whose far end does not
%% shake hands within its milliseconds `Left(Timeout)`; a file of
%% certificates whose path holds U+0000 `Left(Invalid)`; and one that is
%% missing, a directory and one that holds no certificate
%% `Left(Other(text))`, as `listenTls`'s files answer, `no such file or
%% directory`, `the wrong kind of file` and `no certificate` after the
%% file's name, read before the dial, so that each answers so towards the
%% port where nothing listens too.
%% Written after the code, a regression test; the file read before the dial,
%% its directory, its want of a certificate and its name in the answer,
%% after the code too: the file was the host's to read as it shook hands, so
%% a closed port answered `Refused`
connect_tls_refused_test() ->
    #{ca := Ca, dir := Dir} = pki(),
    NoCertificate = filename:join(Dir, "no_certificate.pem"),
    ok = file:write_file(NoCertificate, <<"no certificate here\n">>),
    Missing = filename:join(Dir, "missing_ca.pem"),
    {ok, Held} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, Closed} = inet:port(Held),
    ok = gen_tcp:close(Held),
    %% a far end that accepts and says nothing
    {ok, Silent} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, SilentPort} = inet:port(Silent),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {refused, connect_tls(<<"127.0.0.1">>, Closed, verified(Ca), 2000)},
               Self ! {timeout, connect_tls(<<"127.0.0.1">>, SilentPort, 'Unverified', 100)},
               Self ! {invalid, connect_tls(<<"127.0.0.1">>, SilentPort,
                                            verified(Ca ++ [0]), 2000)},
               Self ! {files, [connect_tls(<<"127.0.0.1">>, Port, verified(File), 2000)
                               || Port <- [SilentPort, Closed],
                                  File <- [Missing, Dir, NoCertificate]]}
           end),
    gen_tcp:close(Silent),
    ?assertEqual({'Left', 'Refused'}, ern_waits:wait(refused)),
    ?assertEqual({'Left', 'Timeout'}, ern_waits:wait(timeout)),
    ?assertEqual({'Left', 'Invalid'}, ern_waits:wait(invalid)),
    Refused = [{'Left', {'Other', list_to_binary([File, ": ", What])}}
               || {File, What} <- [{Missing, "no such file or directory"},
                                   {Dir, "the wrong kind of file"},
                                   {NoCertificate, "no certificate"}]],
    ?assertEqual(Refused ++ Refused, ern_waits:wait(files)).

%% report Appendix E.18: `connectTls` answers a file of certificates whose
%% text the host's decoder raises on as `listenTls` answers a certificate's
%% file so, with the file's name and E.18's words, `ca.pem: no
%% certificate`, and never with the raise, which may hold a key: the
%% authority's certificate followed by a key's block that says it is
%% encrypted and is not, by a block that says it holds a key encrypted in
%% PKCS #8 and holds none, each kind of it (encrypted_blocks/1), by a block
%% with no end, and by a certificate's block whose base64 does not decode.
%% Each is read before the dial, so each answers so towards a port where
%% nothing listens too. Written before the fix, without which each
%% answered the host's term, the wrapped key whole in one of them, and
%% towards the closed port `Refused`
connect_tls_refuses_a_file_it_cannot_decode_test() ->
    #{ca := Ca, dir := Dir, self_signed := {_, Key}} = pki(),
    {ok, CaPem} = file:read_file(Ca),
    {ok, KeyPem} = file:read_file(Key),
    Blocks = [{"stray_line", stray_line(KeyPem)}]
        ++ encrypted_blocks(KeyPem)
        ++ [{"unended", <<"-----BEGIN CERTIFICATE-----\nMIIB\n">>},
            {"unpadded", <<"-----BEGIN CERTIFICATE-----\nAA=A\n-----END CERTIFICATE-----\n">>}],
    Files = [ern_helpers:write(Dir, "ca_" ++ Name ++ ".pem", [CaPem, Block])
             || {Name, Block} <- Blocks],
    {ok, Held} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, Closed} = inet:port(Held),
    ok = gen_tcp:close(Held),
    %% a far end that accepts and says nothing
    {ok, Silent} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, SilentPort} = inet:port(Silent),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {files, [connect_tls(<<"127.0.0.1">>, Port, verified(File), 2000)
                               || Port <- [SilentPort, Closed], File <- Files]}
           end),
    gen_tcp:close(Silent),
    Refused = [{'Left', {'Other', list_to_binary([File, ": no certificate"])}} || File <- Files],
    ?assertEqual(Refused ++ Refused, ern_waits:wait(files)).

%% report Appendix E.18: the host reads a file of certificates again after
%% the dial, where it does not hold it already, and a file rewritten
%% between `connectTls`'s read and the host's, so that the host cannot
%% decode it, answers as one `connectTls` reads so, `ca.pem: no
%% certificate`, never with the host's reason, which holds the key. The
%% host reads the file in its process `ssl_manager`, which is held
%% suspended from before the connect until the connect's request reaches
%% it, as a trace of its receives tells, and the file is rewritten
%% meanwhile. Written before the fix, without which the answer was the
%% host's term, the wrapped key whole in it
connect_tls_refuses_a_file_rewritten_during_the_dial_test() ->
    #{ca := Ca, dir := Dir, self_signed := {_, Key}} = pki(),
    {ok, CaPem} = file:read_file(Ca),
    {ok, KeyPem} = file:read_file(Key),
    {_, Wrapped} = lists:keyfind("wrapped", 1, encrypted_blocks(KeyPem)),
    File = ern_helpers:write(Dir, "ca_rewritten.pem", CaPem),
    {ok, Held} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, Closed} = inet:port(Held),
    ok = gen_tcp:close(Held),
    %% a far end that accepts and says nothing
    {ok, Silent} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, SilentPort} = inet:port(Silent),
    Self = self(),
    ok = quietly(
           fun() ->
               %% the host's TLS started, as a run's first connectTls starts it
               {'Left', 'Refused'} = connect_tls(<<"127.0.0.1">>, Closed, verified(File), 2000),
               Main = self(),
               _ = spawn(fun() -> rewritten_in_the_dial(Main, File, [CaPem, Wrapped]) end),
               receive suspended -> ok end,
               Self ! {rewritten, connect_tls(<<"127.0.0.1">>, SilentPort, verified(File), 2000)}
           end),
    gen_tcp:close(Silent),
    ?assertEqual({'Left', {'Other', list_to_binary([File, ": no certificate"])}},
                 ern_waits:wait(rewritten)).

%% The host's ssl_manager suspended, Main told so, and once the request of
%% a connection's start reaches it, File written with Text and the
%% manager let go.
rewritten_in_the_dial(Main, File, Text) ->
    Manager = whereis(ssl_manager),
    1 = erlang:trace(Manager, true, ['receive']),
    ok = sys:suspend(Manager),
    Main ! suspended,
    receive
        {trace, Manager, 'receive', {'$gen_call', _, {{connection_init, _, _, _}, _}}} -> ok
    end,
    ok = file:write_file(File, Text),
    ok = sys:resume(Manager),
    erlang:trace(Manager, false, ['receive']).

%% report Appendix E.18: `Verified` takes a far end whose own certificate
%% the file holds, self-signed, a CA or not, as it takes one whose chain
%% leads to a certificate the file holds; the host alone refuses every
%% self-signed far end before it looks in the file. The name is checked
%% still, and a self-signed certificate the file does not hold is
%% refused. Written with the code, a regression test
tls_verified_takes_a_held_certificate_test() ->
    #{ca := Ca, self_signed := {Held, _} = SelfSigned, self_signed_leaf := {HeldLeaf, _} = Leaf,
      self_signed_elsewhere := {Elsewhere, _} = SelfElsewhere} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {held,
                       ern_helpers:side(connected(SelfSigned, <<"localhost">>, verified(Held)))},
               Self ! {by_address,
                       ern_helpers:side(connected(SelfSigned, <<"127.0.0.1">>, verified(Held)))},
               Self ! {leaf,
                       ern_helpers:side(connected(Leaf, <<"localhost">>, verified(HeldLeaf)))},
               Self ! {not_held, connected(SelfSigned, <<"localhost">>, verified(Ca))},
               Self ! {elsewhere, connected(SelfElsewhere, <<"localhost">>, verified(Elsewhere))}
           end),
    ?assertEqual('Right', ern_waits:wait(held)),
    ?assertEqual('Right', ern_waits:wait(by_address)),
    ?assertEqual('Right', ern_waits:wait(leaf)),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(not_held)),
    ?assertMatch({'Left', {'Other', _}}, ern_waits:wait(elsewhere)).

%% report Appendix E.18: `Verified` takes a far end whose own certificate
%% the file holds, as sent, where an authority the file lacks signed it:
%% sent alone, and sent with its chain after it, which the file need not
%% hold, the chain with its authority and without it; and one whose chain
%% leads to a certificate of the file that is no authority, the
%% intermediate the far end sends, with the authority and without it. The
%% file of the authority takes the chain with the authority too. The name
%% is checked still, of a certificate sent alone and of one sent with its
%% chain, with its authority and without it.
%%
%% A regression test, written after the code (the log's *The Release
%% Review Before 0.9.0*): the host refused each before it looked in the
%% file, and a far end was taken by its own certificate only where it was
%% self-signed. A chain of more than one
%% intermediate is not covered.
tls_verified_takes_a_pinned_certificate_test() ->
    #{dir := Dir, ca := Ca, server := {Chain, _} = Server,
      server_alone := {Alone, _} = ServerAlone, elsewhere := {ElsewhereChain, _} = Elsewhere,
      elsewhere_alone := {ElsewhereLone, _} = ElsewhereAlone} = pki(),
    Leaf = certificate(Dir, Chain, 1),
    Intermediate = certificate(Dir, Chain, 2),
    ElsewhereLeaf = certificate(Dir, ElsewhereChain, 1),
    Rooted = with_authority(Dir, Server, Ca),
    ElsewhereRooted = with_authority(Dir, Elsewhere, Ca),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {taken,
                       [ern_helpers:side(connected(ServerAlone, <<"localhost">>, verified(Alone)))
                        | [ern_helpers:side(connected(Sent, <<"localhost">>, verified(File)))
                           || Sent <- [Server, Rooted], File <- [Leaf, Intermediate]]]
                       ++ [ern_helpers:side(connected(Rooted, <<"localhost">>, verified(Ca)))]},
               Self ! {refused, [connected(ElsewhereAlone, <<"localhost">>,
                                           verified(ElsewhereLone))
                                 | [connected(Sent, <<"localhost">>, verified(ElsewhereLeaf))
                                    || Sent <- [Elsewhere, ElsewhereRooted]]]}
           end),
    ?assertEqual(lists:duplicate(6, 'Right'), ern_waits:wait(taken)),
    ?assertMatch([{'Left', {'Other', _}}, {'Left', {'Other', _}}, {'Left', {'Other', _}}],
                 ern_waits:wait(refused)).

%% A file of its own holding the Nth certificate of File, in PEM.
certificate(Dir, File, N) ->
    {ok, Pem} = file:read_file(File),
    Name = filename:basename(File, ".pem") ++ "_" ++ integer_to_list(N) ++ ".pem",
    pem_entries(Dir, Name, [lists:nth(N, public_key:pem_decode(Pem))]).

%% A server's files whose chain holds the authority's certificate after its
%% intermediate, which the far end then sends too.
with_authority(Dir, {Chain, Key}, Authority) ->
    {ok, Pem} = file:read_file(Chain),
    {ok, AuthorityPem} = file:read_file(Authority),
    Name = filename:basename(Chain, ".pem") ++ "_with_authority.pem",
    {pem_entries(Dir, Name, public_key:pem_decode(<<Pem/binary, AuthorityPem/binary>>)), Key}.

%% A connectTls to a listener over the server's files, which accepts once,
%% and what it answers.
connected(Server, Host, Verification) ->
    {'Right', Listener} = listen_tls(0, Server),
    connected_to(Listener, Host, Verification).

%% A connectTls to Listener, which accepts once, and what it answers.
connected_to(Listener, Host, Verification) ->
    {'Right', Port} = port(Listener),
    Acceptor = spawn(fun() -> accepting(Listener, 1) end),
    Answer = connect_tls(Host, Port, Verification, 5000),
    Acceptor ! done,
    Answer.

%% What a client over TLS that takes any certificate reads of a listener
%% over the server's files, which writes to the client once it has accepted
%% it, or what its connect answered where that failed.
greeted(Server) ->
    {'Right', Listener} = listen_tls(0, Server),
    greeted_by(Listener).

greeted_by(Listener) ->
    {'Right', Port} = port(Listener),
    EntryProcess = self(),
    _ = spawn(fun() ->
                  Greeting = case connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 5000) of
                                 {'Right', Socket} -> read(Socket, 5000);
                                 Failed -> Failed
                             end,
                  EntryProcess ! {greeting, Greeting}
              end),
    {'Right', Accepted} = accept(Listener, 5000),
    _ = write(Accepted, <<"paired">>),
    receive {greeting, Greeting} -> Greeting end.

%% What a client over TLS that takes any certificate answers to its connect
%% to Listener, and the first read of the socket the listener accepted.
shaken(Listener) ->
    {'Right', Port} = port(Listener),
    EntryProcess = self(),
    _ = spawn(fun() ->
                  EntryProcess ! {connected, connect_tls(<<"127.0.0.1">>, Port, 'Unverified', 5000)}
              end),
    {'Right', Socket} = accept(Listener, 5000),
    Read = read(Socket, 5000),
    receive {connected, Connected} -> {Connected, Read} end.

%% A copy of a certificate's file and its key's in Dir, named Name, each a
%% file of its own that a test writes over.
copied(Dir, Name, {Certificate, Key}) ->
    Copies = {filename:join(Dir, Name ++ ".pem"), filename:join(Dir, Name ++ ".key")},
    ok = written_over(Copies, {Certificate, Key}),
    Copies.

%% The pair Source written over the files of Served, a new write of each,
%% so that its time of modification moves.
written_over({Certificate, Key}, {SourceCertificate, SourceKey}) ->
    {ok, _} = file:copy(SourceCertificate, Certificate),
    {ok, _} = file:copy(SourceKey, Key),
    ok.

%% report Appendix E.18: a listener holds the largest backlog the host
%% keeps, 65535, which the kernel lowers to its own limit, Linux's
%% `net.core.somaxconn`, over TCP and over TLS alike. The host does not
%% answer its backlog to `inet:getopts`, so the kernel's table is read,
%% `ss`'s Send-Q of the listening socket, where `ss` is installed. Written
%% after the code, a regression test, first for the host's 5 and now for
%% its largest, the backlog a server such as ernest-httpd asks for; it does
%% not cover how many connections the kernel holds against the backlog,
%% which Linux makes one more, nor a reset past it
listen_backlog_test() ->
    case os:find_executable("ss") of
        false ->
            io:format(user, "  ss not installed; the listeners' backlog was not checked.~n", []);
        Ss ->
            #{server := Server} = pki(),
            Self = self(),
            ok = quietly(
                   fun() ->
                       {'Right', Plain} = listen(0),
                       {'Right', Tls} = listen_tls(0, Server),
                       Self ! {backlogs, [backlog(Ss, Port)
                                          || Listener <- [Plain, Tls],
                                             {'Right', Port} <- [port(Listener)]]}
                   end),
            Largest = min(65535, system_limit()),
            ?assertEqual([Largest, Largest], ern_waits:wait(backlogs))
    end.

%% The system's own limit on a backlog, Linux's, read where the kernel
%% gives it.
system_limit() ->
    {ok, Text} = file:read_file("/proc/sys/net/core/somaxconn"),
    binary_to_integer(string:trim(Text)).

%% The backlog of the listening socket on Port, as the kernel's table
%% holds it, read by Ss.
backlog(Ss, Port) ->
    Line = os:cmd(Ss ++ " -Hltn 'sport = :" ++ integer_to_list(Port) ++ "'"),
    [_State, _Waiting, Backlog | _] = string:lexemes(Line, " \n"),
    list_to_integer(Backlog).

%% report Appendix E.18: the host's ssl is started at a launch's first
%% request over TLS where nothing has started it. Written after the code,
%% a regression test; it does not cover a start that fails
tls_starts_ssl_test() ->
    #{server := Server} = pki(),
    _ = quiet_host(fun() -> application:stop(ssl) end),
    false = lists:keymember(ssl, 1, application:which_applications()),
    Self = self(),
    ok = quietly(fun() -> Self ! {listened, ern_helpers:side(listen_tls(0, Server))} end),
    ?assertEqual('Right', ern_waits:wait(listened)),
    ?assert(lists:keymember(ssl, 1, application:which_applications())).

%% report Appendix E.18: the bytes a socket over TLS has taken when it is
%% closed reach a far end that takes them late, the connection's last
%% record after them, and the connection then closes. Written after the
%% code, a regression test
tls_closed_socket_sends_what_it_took_test_() ->
    {timeout, 60, fun tls_closed_socket_sends_what_it_took/0}.

tls_closed_socket_sends_what_it_took() ->
    #{server := Server} = pki(),
    Self = self(),
    %% the far end takes the bytes late: once the closer the socket hands
    %% its host socket to, made as it ends, waits on the host
    {FarEnd, FarPort} = tls_far_end(Server, fun(Accepted) ->
                                           receive {go, Closer} -> ok end,
                                           ok = asked_the_host(Closer),
                                           Self ! {taken, tls_taken(Accepted, 0)}
                                       end),
    Size = 4 * 1024 * 1024,
    ok = quietly(
           fun() ->
               {'Right', Socket} = connect_tls(<<"127.0.0.1">>, FarPort, 'Unverified', 5000),
               HostSocket = tls_host_socket(FarPort),
               ok = inet:setopts(HostSocket, [{sndbuf, 4096}]),
               Self ! {written, write(Socket, binary:copy(<<1>>, Size))},
               Self ! {host_sockets, [HostSocket]},
               SocketPid = ern_rt:process_of(Socket),
               SocketRef = erlang:monitor(process, SocketPid),
               ok = socket_close_sent(Socket),
               ern_rt:timed(),
               receive {'DOWN', SocketRef, process, _, _} -> ern_rt:untimed() end,
               FarEnd ! {go, closer_of(SocketPid)}
           end),
    ?assertEqual({'Right', 'Unit'}, ern_waits:wait(written)),
    HostSockets = ern_waits:wait(host_sockets),
    ?assertEqual({Size, {error, closed}}, receive {taken, Taken} -> Taken after 20000 -> none end),
    %% the host's socket goes once ssl's close has run, which the closer
    %% makes as the host holds none of the record, and which then waits for
    %% nothing; the idle window bounds a failure on a loaded host
    ?assertEqual(HostSockets, gone(HostSockets, ?LINGER_IDLE)).

%% report Appendix E.18: however a socket over TLS ends while the host
%% holds bytes the far end has not taken, by `close`, by `kill`, by its
%% owner's death or by the program's end, a far end that takes every byte
%% then reads the record that ends the connection, which the closer has the
%% host write once the host holds none of the bytes. The far end, of the
%% host's own, tells the record by how its process of the connection ends:
%% as the peer's close after the record, and as the transport's close
%% without it.
%%
%% Written first, a regression test: with the host's socket shut for
%% writing as it went to its closer, no record came and each connection
%% ended as the transport's close
tls_socket_ends_with_its_closing_record_test_() ->
    {timeout, 60, fun ends_with_its_closing_record/0}.

%% The four ends of a socket over TLS, each while the host holds bytes, and
%% what each gave.
ends_with_its_closing_record() ->
    Size = 4 * 1024 * 1024,
    Ends = [close, kill, owner, ending],
    ?assertEqual([{End, {Size, {error, closed}}, {shutdown, peer_close}, normal, gone}
                  || End <- Ends],
                 [ended_with_record(End, Size) || End <- Ends]).

%% A socket over TLS, written Size bytes that the host holds, ended End:
%% what the far end, told to go once the socket's process has ended, took
%% and how its last read ended; how the far end's process of the connection
%% ended; how the closer the socket made as it ended ended; and the host's
%% socket, `gone` once the host's process of the connection has closed it.
ended_with_record(End, Size) ->
    Self = self(),
    #{server := Server} = Keys = pki(),
    {FarEnd, FarPort} =
        tls_far_end(Server,
                    fun(Accepted) ->
                        Connection = tls_connection_of(self()),
                        ConnectionRef = erlang:monitor(process, Connection),
                        receive go -> ok end,
                        Taken = tls_taken(Accepted, 0),
                        receive
                            {'DOWN', ConnectionRef, process, Connection, ExitReason} ->
                                Self ! {taken, Taken, ExitReason}
                        end
                    end),
    ok = quietly(fun() ->
                     Self ! {held, ended(End, fun() -> held_socket(Keys, FarPort, Size) end)}
                 end),
    {SocketPid, HostSocket} = ern_waits:wait(held),
    ok = ern_waits:ended([SocketPid]),
    Closer = closer_of(SocketPid),
    CloserRef = erlang:monitor(process, Closer),
    HostSocketRef = erlang:monitor(port, HostSocket),
    FarEnd ! go,
    receive {taken, Taken, ConnectionExitReason} -> ok end,
    receive {'DOWN', CloserRef, process, Closer, CloserExitReason} -> ok end,
    receive {'DOWN', HostSocketRef, port, HostSocket, _} ->
        {End, Taken, ConnectionExitReason, CloserExitReason, gone}
    end.

%% report Appendix E.18: `close` of a socket whose host holds bytes the far
%% end has not taken answers once they and, over TLS, the record that ends
%% the connection are with the kernel: not while the closer the socket made
%% as it ended is
%% held, though the far end has taken every byte, and, once the closer is
%% let go, with the closer ended. Over TCP and over TLS; over TCP the host's
%% socket has gone by then, and over TLS it may close a moment after, the
%% host's process of the connection closing it as it ends.
%%
%% Written first, a regression test: the close that was a send answered
%% before the far end had taken a byte, a program that ended then cutting
%% what the host held
close_answers_once_its_bytes_are_sent_test_() ->
    {timeout, 60,
     fun() ->
         Size = 4 * 1024 * 1024,
         ?assertMatch([{tcp, Size, waiting, 'Unit', false, gone, {error, closed}},
                       {tls, Size, waiting, 'Unit', false, _, {error, closed}}],
                      [close_held(Kind, Size) || Kind <- [tcp, tls]])
     end}.

%% A socket over Kind written Size bytes the host holds, closed by a process
%% of its own: what the far end took, told once it has every byte while the
%% closer is held; whether the close had answered then; its answer once the
%% closer is let go, whether the closer was alive then and the host's
%% socket as it answered; and how the far end's connection then ended.
close_held(Kind, Size) ->
    Self = self(),
    Keys = keys(Kind),
    {FarEnd, FarPort} = counting_far_end(Keys, Size),
    ok = quietly(
           fun() ->
               {Socket, HostSocket} = held_socket(Keys, FarPort, Size),
               SocketPid = ern_rt:process_of(Socket),
               EntryProcess = self(),
               _ = ern_rt:spawn(fun() ->
                                    Answer = close(Socket),
                                    EntryProcess ! {answered, Answer, port_gone(HostSocket)}
                                end, <<"closing">>),
               ok = ern_waits:ended([SocketPid]),
               Closer = held_closer(SocketPid),
               FarEnd ! {go, EntryProcess},
               Taken = receive {taken, Count} -> Count end,
               Early = receive {answered, _, _} = Answered -> Answered after 0 -> waiting end,
               true = erlang:resume_process(Closer),
               {answered, Answer, Gone} = case Early of
                                              waiting -> receive {answered, _, _} = A -> A end;
                                              _ -> Early
                                          end,
               Closed = receive {far_closed, Ended} -> Ended end,
               Held = case Early of
                          waiting -> waiting;
                          _ -> answered
                      end,
               Self ! {closed, {Kind, Taken, Held, Answer, erlang:is_process_alive(Closer), Gone,
                                Closed}}
           end),
    ern_waits:wait(closed).

%% report Appendix E.18: `close` answers as the host's socket closes, which
%% the closer the socket made as it ended makes as the host comes to hold
%% none of the socket's bytes, waiting on the host as it gives the kernel
%% bytes; so over TCP `close` of a socket whose host holds bytes answers as
%% a far end that reads every byte at once takes the last of them, the far
%% end let go once the socket has ended: within half a second, which a
%% close a second late exceeds under any load. Written first, a regression
%% test of the code as it was written: the socket looked at what the host
%% held once a second, and the close answered a second after its end. The
%% closer last released, which looked again at intervals that grew to a
%% second, passes it; closer_reads_at_its_waiters_answers_test_ holds the
%% wait on the host
close_answers_soon_after_its_bytes_test_() ->
    {timeout, 60, fun close_answers_soon_after_its_bytes/0}.

close_answers_soon_after_its_bytes() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    ok = quietly(
           fun() ->
               {Socket, _} = held_socket(none, FarPort, Size),
               SocketPid = ern_rt:process_of(Socket),
               EntryProcess = self(),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {answered, close(Socket)} end,
                                <<"closing">>),
               ok = ern_waits:ended([SocketPid]),
               Start = erlang:monotonic_time(millisecond),
               FarEnd ! {go, EntryProcess},
               Answer = receive {answered, Answered} -> Answered end,
               Took = erlang:monotonic_time(millisecond) - Start,
               Taken = receive {taken, Count} -> Count end,
               Self ! {closed, {Answer, Took, Taken, receive {far_closed, Ended} -> Ended end}}
           end),
    ?assertMatch({'Unit', Took, Size, {error, closed}} when Took < 500, ern_waits:wait(closed)).

%% report Appendix E.18: `close` of a socket whose host holds nothing
%% answers once the socket's process has ended and, over TLS, the record
%% that ends the connection is with the kernel, and the host's socket then
%% closes. Over TCP the socket makes no closer and closes its host's socket
%% itself, which has closed at the answer. Over TLS it makes one that writes
%% the record and closes at once, and the host's socket closes soon after:
%% after the host's shutdown of both ways its ssl answers the close before
%% its process of the connection has ended, and the host's socket closes as
%% that process ends. Written first, a regression test: the close that was
%% a send answered with the socket alive
close_of_a_socket_that_holds_nothing_test_() ->
    {timeout, 60, fun close_of_a_socket_that_holds_nothing/0}.

close_of_a_socket_that_holds_nothing() ->
    Self = self(),
    #{server := Server} = pki(),
    {_, TcpPort} = tcp_far_end(fun(Accepted) -> taken(Accepted, 0) end),
    {_, TlsPort} = tls_far_end(Server, fun(Accepted) -> tls_taken(Accepted, 0) end),
    ok = quietly(
           fun() ->
               {'Right', Plain} = connect(TcpPort, 2000),
               {'Right', Tls} = connect_tls(<<"127.0.0.1">>, TlsPort, 'Unverified', 5000),
               PlainHost = host_socket(Plain),
               TlsHost = tls_host_socket(TlsPort),
               PlainClosed = close(Plain),
               PlainAnswer = {PlainClosed, erlang:is_process_alive(ern_rt:process_of(Plain)),
                              port_gone(PlainHost)},
               TlsClosed = close(Tls),
               TlsAnswer = {TlsClosed, erlang:is_process_alive(ern_rt:process_of(Tls))},
               %% the idle window bounds a failure on a loaded host
               TlsGone = case gone([TlsHost], ?LINGER_IDLE) of
                             [TlsHost] -> gone;
                             [] -> open
                         end,
               Self ! {answers, {PlainAnswer, TlsAnswer, TlsGone}}
           end),
    ?assertEqual({{'Unit', false, gone}, {'Unit', false}, gone}, ern_waits:wait(answers)).

%% report Appendix E.18: `close` answers `Unit` at once on a socket that
%% has ended already, by a close, by a kill or by its owner's death, and
%% faults nothing; and two closes of one socket from two processes both
%% answer `Unit`, the socket held still until both wait in its mailbox.
%% Written with the code; the close that was a send did the same
close_of_an_ended_socket_test() ->
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() -> [{ok, _} = gen_tcp:accept(Listen) || _ <- lists:seq(1, 4)],
                            receive done -> ok end
                   end),
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Closed} = connect(Port, 2000),
               'Unit' = close(Closed),
               {'Right', Killed} = connect(Port, 2000),
               ok = ended_by(Killed, fun() -> ern_rt:kill(Killed) end),
               EntryProcess = self(),
               _ = erlang:spawn(fun() -> EntryProcess ! {orphaned, connect(Port, 2000)} end),
               {'Right', Orphaned} = receive {orphaned, Answer} -> Answer end,
               ok = ended_by(Orphaned, fun() -> ok end),
               Ended = [close(Socket) || Socket <- [Closed, Killed, Orphaned]],
               {'Right', Twice} = connect(Port, 2000),
               Pid = ern_rt:process_of(Twice),
               true = erlang:suspend_process(Pid),
               Closings = [ern_rt:spawn_monitored(fun() -> EntryProcess ! {twice, close(Twice)} end,
                                                  fun(Down) -> {down, Down} end, <<"closing">>)
                           || _ <- [1, 2]],
               [ok = ern_waits:calling(ern_rt:process_of(Closing)) || Closing <- Closings],
               true = erlang:resume_process(Pid),
               Both = [receive {twice, Unit} -> Unit end || _ <- Closings],
               Downs = [receive {down, {'Down', _, Reason, _}} -> Reason end || _ <- Closings],
               Self ! {closes, {Ended, Both, Downs}}
           end, <<"main">>, ern_helpers:quiet()),
    FarEnd ! done,
    gen_tcp:close(Listen),
    ?assertEqual({['Unit', 'Unit', 'Unit'], ['Unit', 'Unit'], ['Returned', 'Returned']},
                 ern_waits:wait(closes)).

%% report Appendix E.18: `close` of a socket whose far end takes nothing
%% answers once the bytes are dropped, 5 seconds after the close, and the
%% far end, which reads only then, reads a reset after what its kernel
%% took. Written first, a regression test: the close that was a send
%% answered at once, and the far end that read then took every byte and an
%% orderly close
close_after_the_bytes_are_dropped_test_() ->
    {timeout, 60, fun close_after_the_bytes_are_dropped/0}.

close_after_the_bytes_are_dropped() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    ok = quietly(
           fun() ->
               {Socket, _} = held_socket(none, FarPort, Size),
               'Unit' = close(Socket),
               FarEnd ! {go, self()},
               Taken = receive {taken, Count} -> Count end,
               Self ! {dropped, {Taken < Size, receive {far_closed, Ended} -> Ended end}}
           end),
    ?assertEqual({true, {error, econnreset}}, ern_waits:wait(dropped)).

%% report Appendix E.18, §8.6: a program whose only live process waits in
%% `close` is no deadlock: the runtime looks twice while the closer is
%% held, and the close answers once the far end has taken every byte.
%% Written first, a regression test: the close that was a send answered
%% before the runtime looked
close_is_no_deadlock_test_() ->
    {timeout, 60, fun close_is_no_deadlock/0}.

close_is_no_deadlock() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    Outcome = ern_rt:run_main(
                fun() ->
                    {Socket, _} = held_socket(none, FarPort, Size),
                    SocketPid = ern_rt:process_of(Socket),
                    %% a process of the host's, outside the run, holds the
                    %% closer while the runtime looks
                    _ = erlang:spawn(fun() ->
                                         ok = ern_waits:ended([SocketPid]),
                                         Closer = held_closer(SocketPid),
                                         ok = ern_waits:looked(2),
                                         Self ! looked,
                                         FarEnd ! {go, Self},
                                         erlang:resume_process(Closer)
                                     end),
                    'Unit' = close(Socket),
                    Self ! answered
                end, <<"main">>, ern_helpers:quiet()),
    First = receive looked -> looked; answered -> answered end,
    ?assertEqual({ok, looked}, {Outcome, First}),
    ?assertMatch({taken, Size}, receive {taken, _} = Taken -> Taken end).

%% report Appendix E.18, E.21: a process that waits in `close` is `Calling`
%% the socket it closes, without a limit, as one that waits in
%% `closeListener` is the listener, while the closer the socket made as it
%% ended is held. Written first: the close that was a send had returned
close_waits_as_a_call_test_() ->
    {timeout, 60, fun close_waits_as_a_call/0}.

close_waits_as_a_call() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    ok = quietly(
           fun() ->
               {Socket, _} = held_socket(none, FarPort, Size),
               SocketPid = ern_rt:process_of(Socket),
               EntryProcess = self(),
               Closing = ern_rt:spawn(fun() -> EntryProcess ! {answered, close(Socket)} end,
                                      <<"closing">>),
               ok = ern_waits:ended([SocketPid]),
               Closer = held_closer(SocketPid),
               ok = ern_waits:calling(ern_rt:process_of(Closing)),
               Status = ern_rt:status(ern_rt:process_of(Closing)),
               true = erlang:resume_process(Closer),
               FarEnd ! {go, EntryProcess},
               Answer = receive {answered, A} -> A end,
               Self ! {status, {SocketPid, Status, Answer}}
           end),
    {SocketPid, Status, Answer} = ern_waits:wait(status),
    ?assertMatch({'Some', {'Status', <<"closing">>, _, {'Calling', {'Some', SocketPid}, false, _},
                           _}}, Status),
    ?assertEqual('Unit', Answer).

%% report Appendix E.18, §6.9: a process killed while it waits in `close`
%% ends, and the closer the socket made as it ended goes on: the far end
%% still takes every byte, and then the connection's close. Written first:
%% the close that was a send had returned before the kill
close_of_a_killed_caller_test_() ->
    {timeout, 60, fun close_of_a_killed_caller/0}.

close_of_a_killed_caller() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    ok = quietly(
           fun() ->
               {Socket, _} = held_socket(none, FarPort, Size),
               SocketPid = ern_rt:process_of(Socket),
               Closing = ern_rt:spawn_monitored(fun() -> close(Socket) end,
                                                fun(Down) -> {down, Down} end, <<"closing">>),
               ok = ern_waits:ended([SocketPid]),
               Closer = held_closer(SocketPid),
               ok = ern_waits:calling(ern_rt:process_of(Closing)),
               ern_rt:kill(Closing),
               receive {down, {'Down', _, Reason, _}} -> ok end,
               true = erlang:resume_process(Closer),
               FarEnd ! {go, self()},
               Taken = receive {taken, Count} -> Count end,
               Self ! {killed, {Reason, Taken, receive {far_closed, Ended} -> Ended end}}
           end),
    ?assertEqual({'Killed', Size, {error, closed}}, ern_waits:wait(killed)).

%% report Appendix E.18: the bytes the host holds are sent while the far
%% end takes them: the closer the socket made as it ends waits on the host
%% as it gives the kernel bytes, and an answer that shows none asks the
%% host nothing more, so that the closer waits for its bound rather than
%% runs without end. Against a far end that takes nothing, once the closer
%% waits on the host, it is sent an answer in its waiter's name; it reads
%% what the host holds, waits again, and its waiter, still in the host's
%% send, has been asked nothing. The far end, then let go, takes every byte
%% and the close, the waiter's own answer coming as the host gives the
%% kernel bytes. Written with the code
answer_without_a_step_asks_nothing_test_() ->
    {timeout, 60, fun answer_without_a_step_asks_nothing/0}.

answer_without_a_step_asks_nothing() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    ok = quietly(
           fun() ->
               {Socket, _} = held_socket(none, FarPort, Size),
               SocketPid = ern_rt:process_of(Socket),
               EntryProcess = self(),
               _ = ern_rt:spawn(fun() -> EntryProcess ! {answered, close(Socket)} end,
                                <<"closing">>),
               ok = ern_waits:ended([SocketPid]),
               Closer = closer_of(SocketPid),
               ok = asked_the_host(Closer),
               Waiter = waiter_of(Closer),
               ok = ern_waits:returned(Closer, {ern_tcp, held, [gen_tcp, '_']},
                                       fun() -> Closer ! {sent, Waiter, ok} end),
               ok = waits_for_its_waiter(Closer),
               Asked = {erlang:process_info(Waiter, message_queue_len),
                        in_the_hosts_send(Waiter)},
               FarEnd ! {go, EntryProcess},
               Answer = receive {answered, Answered} -> Answered end,
               Taken = receive {taken, Count} -> Count end,
               Self ! {asked, {Asked, Answer, Taken, receive {far_closed, Ended} -> Ended end}}
           end),
    ?assertEqual({{{message_queue_len, 0}, true}, 'Unit', Size, {error, closed}},
                 ern_waits:wait(asked)).

%% report Appendix E.18: `close` answers once the socket's bytes are with
%% the kernel, the closer the socket made as it ended waiting on the host
%% as it gives the kernel bytes, and not on a time. Traced from its first
%% wait, while the far end takes nothing, to its end, once the far end has
%% taken every byte and the close, the closer reads what the host holds
%% once after each of its waiter's answers, and at no other time. A
%% regression test, written after the code: the closer looked again at
%% what the host held at intervals that grew to a second, so that a close
%% answered up to one of them after its bytes were with the kernel, which
%% the tests of the close's answer above allow
closer_reads_at_its_waiters_answers_test_() ->
    {timeout, 60, fun closer_reads_at_its_waiters_answers/0}.

closer_reads_at_its_waiters_answers() ->
    Self = self(),
    Size = 4 * 1024 * 1024,
    {FarEnd, FarPort} = counting_far_end(none, Size),
    Read = {inet, getstat, 2},
    1 = erlang:trace_pattern(Read, true, [global]),
    try
        ok = quietly(
               fun() ->
                   {Socket, _} = held_socket(none, FarPort, Size),
                   SocketPid = ern_rt:process_of(Socket),
                   ok = socket_close_sent(Socket),
                   ok = ern_waits:ended([SocketPid]),
                   Closer = closer_of(SocketPid),
                   MonitorRef = erlang:monitor(process, Closer),
                   ok = ern_waits:until(Closer, fun(Status) -> Status =:= waiting end),
                   1 = erlang:trace(Closer, true, [call, 'receive', {tracer, Self}]),
                   FarEnd ! {go, self()},
                   Taken = receive {taken, Count} -> Count end,
                   Closed = receive {far_closed, Ended} -> Ended end,
                   receive {'DOWN', MonitorRef, process, Closer, _} -> ok end,
                   Self ! {read, {Closer, Taken, Closed}}
               end),
        {Closer, Taken, Closed} = ern_waits:wait(read),
        Delivered = erlang:trace_delivered(Closer),
        receive {trace_delivered, Closer, Delivered} -> ok end,
        Traced = traced_reads(Closer),
        ?assertEqual({Size, {error, closed}}, {Taken, Closed}),
        ?assertMatch([answer, read | _], Traced),
        ?assertEqual(lists:append(lists:duplicate(length(Traced) div 2, [answer, read])), Traced)
    after
        erlang:trace_pattern(Read, false, [global])
    end.

%% What Closer's trace gave, each of its waiter's answers and each read of
%% what the host holds, in their order.
traced_reads(Closer) ->
    receive
        {trace, Closer, 'receive', {sent, _, _}} -> [answer | traced_reads(Closer)];
        {trace, Closer, call, {inet, getstat, _}} -> [read | traced_reads(Closer)];
        {trace, Closer, _, _} -> traced_reads(Closer)
    after 0 ->
        []
    end.

%% A far end over TCP, or over TLS with Keys, that takes nothing until it
%% is told to go and by whom, and then tells that process how many bytes
%% it has taken once it has Size or its connection has ended, and how its
%% connection ended, a reset over TCP as the host's `econnreset`.
counting_far_end(none, Size) ->
    tcp_far_end(fun(Accepted) ->
                    ok = inet:setopts(Accepted, [{show_econnreset, true}]),
                    counted(gen_tcp, Accepted, Size)
                end);
counting_far_end(#{server := Server}, Size) ->
    tls_far_end(Server, fun(Accepted) -> counted(ssl, Accepted, Size) end).

counted(Transport, Connection, Size) ->
    receive {go, Tell} -> counted(Transport, Connection, Size, 0, Tell) end.

counted(Transport, Connection, Size, Count, Tell) ->
    case Transport:recv(Connection, 0, 10000) of
        {ok, Bytes} ->
            Counted = Count + byte_size(Bytes),
            Count < Size andalso Counted >= Size andalso taken_told(Tell, Counted),
            counted(Transport, Connection, Size, Counted, Tell);
        Ended ->
            Count < Size andalso taken_told(Tell, Count),
            Tell ! {far_closed, Ended}
    end.

taken_told(Tell, Count) ->
    Tell ! {taken, Count},
    true.

keys(tcp) -> none;
keys(tls) -> pki().

%% `gone` where the host's socket has closed, and `open` where it has not.
port_gone(HostSocket) ->
    case erlang:port_info(HostSocket) of
        undefined -> gone;
        _ -> open
    end.

%% report Appendix E.18: `close` of a socket over TLS whose handshake has
%% not ended answers at once, as the socket ends, and waits on no closer
%% and on nothing of the host's: with the host's process of the connection
%% held, the socket ends rather than wait on it, and the process that closes
%% ends with the close's answer while each process the socket made is held,
%% against a far end that has sent nothing and against a handshake paused
%% after the server's hello over TLS 1.2 and over TLS 1.3.
%%
%% Written first, a regression test, in two steps. The close waited for
%% the closer, whose host's close waits 5 seconds for an answer such a far
%% end never sends. Then the socket asked the host's process of the
%% connection as it ended, which over TLS 1.3 answers only once it has
%% ended the connection with an alert and waited 5 seconds of its own for
%% the far end, and the close with it
close_of_a_handshake_not_ended_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Cases = [waiting, 'tlsv1.2', 'tlsv1.3'],
         ?assertEqual([{Case, ended, ended, 'Unit'} || Case <- Cases],
                      [closed_while_shaking(Server, Case) || Case <- Cases])
     end}.

%% A socket over TLS that a listener with Server's certificate accepted,
%% its handshake not begun by the far end or paused after the server's
%% hello over the version Case, closed by a process of its own while the
%% host's process of the connection is held: whether the socket ended
%% rather than wait on the host; once it has and each process it made is
%% held, whether the process that closes ended rather than wait on one of
%% them; and the close's answer then.
closed_while_shaking(Server, Case) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               %% waits in the host's code, the deadlock detector's foreign code
               {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
               {'Right', Socket} = accept(Listener, 5000),
               FarEnd = shaking_hands(Case, Client),
               SocketPid = ern_rt:process_of(Socket),
               Connection = tls_connection_of(SocketPid),
               true = erlang:suspend_process(Connection),
               EntryProcess = self(),
               Closing = ern_rt:process_of(
                           ern_rt:spawn(fun() -> EntryProcess ! {answered, close(Socket)} end,
                                        <<"closing">>)),
               Ended = ern_waits:until(SocketPid,
                                       fun(Status) -> waits_on_the_host(SocketPid, Status) end),
               Made = [Pid || Pid <- erlang:processes(),
                              erlang:process_info(Pid, parent) =:= {parent, SocketPid}],
               lists:foreach(fun erlang:suspend_process/1, Made),
               Waited = case Ended of
                            ended ->
                                Watching = fun() ->
                                               lists:any(fun(Pid) -> watches(Closing, Pid) end,
                                                         Made)
                                           end,
                                ern_waits:until(Closing, Watching);
                            ok ->
                                waited_on_the_host
                        end,
               Answer = receive {answered, Answered} -> Answered after 0 -> waiting end,
               lists:foreach(fun erlang:resume_process/1, Made),
               true = erlang:resume_process(Connection),
               _ = far_closed(FarEnd),
               ok = ern_waits:ended([SocketPid | Made]),
               'Unit' = close_listener(Listener),
               Self ! {closed, {Case, Ended, Waited, Answer}}
           end),
    ern_waits:wait(closed).

%% Whether Pid waits in a receive of code not the runtime's, its module's
%% or ern_rt's, where a socket's end waits for its writer (ern_rt:stop/1),
%% but the host's, as a call to one of the host's processes waits.
waits_on_the_host(Pid, Status) ->
    case erlang:process_info(Pid, current_function) of
        {current_function, {Module, _, _}} when Status =:= waiting ->
            not lists:member(Module, [ern_tcp, ern_rt]);
        _ ->
            false
    end.

%% Whether Pid monitors Watched.
watches(Pid, Watched) ->
    case erlang:process_info(Pid, monitors) of
        {monitors, Monitors} -> lists:member({process, Watched}, Monitors);
        undefined -> false
    end.

%% report Appendix E.18: `close` of a socket over TLS whose handshake is
%% done answers once the record that ends the connection is with the
%% kernel, and waits for nothing the far end does. The far end, of the
%% host's own, is held, its process of the connection suspended, so that it
%% reads nothing and stays open; the close answers while it is held, and
%% the closer has had the host write the record by its shutdown of both
%% ways before any close of the host's, which then no longer waits for the
%% far end's answer. Let go, the far end reads what the socket wrote and
%% then the connection's end.
%%
%% That the host's close did not wait only a time tells, and the test reads
%% no clock: it holds the closer's calls, in their order, by the host's
%% trace. Where the host's process of the
%% connection has closed the host's socket after the shutdown, the closer
%% makes no close of its own. This test does not tell the record; the test
%% of the four ends does.
%%
%% Written first, a regression test: the closer made the host's close alone,
%% which wrote the record and then waited 5 seconds for the far end's
%% answer, and the close with it
close_without_the_far_ends_answer_test_() ->
    {timeout, 60, fun close_without_the_far_ends_answer/0}.

close_without_the_far_ends_answer() ->
    Self = self(),
    #{server := Server} = pki(),
    Size = 1024,
    {FarEnd, FarPort} =
        tls_far_end(Server,
                    fun(Accepted) ->
                        Connection = tls_connection_of(self()),
                        EntryProcess = receive {main, Sent} -> Sent end,
                        EntryProcess ! {far_connection, Connection},
                        receive go -> ok end,
                        Self ! {taken, tls_taken(Accepted, 0)}
                    end),
    Traced = [{ssl, shutdown, 2}, {ssl, close, 1}],
    [1 = erlang:trace_pattern(MFA, true, [global]) || MFA <- Traced],
    try
        ok = quietly(
               fun() ->
                   {'Right', Socket} = connect_tls(<<"127.0.0.1">>, FarPort, 'Unverified', 5000),
                   {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
                   FarEnd ! {main, self()},
                   FarConnection = receive {far_connection, Connection} -> Connection end,
                   true = erlang:suspend_process(FarConnection),
                   SocketPid = ern_rt:process_of(Socket),
                   1 = erlang:trace(SocketPid, true, [call, set_on_spawn, {tracer, Self}]),
                   Answer = close(Socket),
                   Held = erlang:process_info(FarConnection, status),
                   true = erlang:resume_process(FarConnection),
                   FarEnd ! go,
                   Self ! {closed, {SocketPid, Answer, Held}}
               end),
        {SocketPid, Answer, Held} = ern_waits:wait(closed),
        Delivered = erlang:trace_delivered(all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Shut = case closer_calls(SocketPid) of
                   [{shutdown, read_write}] -> shut_first;
                   [{shutdown, read_write}, close] -> shut_first;
                   Calls -> Calls
               end,
        Taken = receive {taken, FarTaken} -> FarTaken end,
        ?assertEqual({'Unit', {status, suspended}, shut_first, {Size, {error, closed}}},
                     {Answer, Held, Shut, Taken})
    after
        [erlang:trace_pattern(MFA, false, [global]) || MFA <- Traced]
    end.

%% report Appendix E.18: as a socket ends, what has arrived and its program
%% has not read is dropped just before the host's socket closes, over TLS
%% after the record that ends the connection, and so resets nothing. A far
%% end sends 20000 bytes, within the kernel's buffer for receiving, and
%% reads only once the socket has ended: it reads every byte the socket
%% wrote and then a clean end, over TCP and over TLS, the socket closed,
%% killed or ended with its program, and its host's socket closed by the
%% socket's process or, where the host held bytes at the end, by its closer
%% once the far end has taken them.
%%
%% Written first, a regression test: before the drop the far end read a reset
%% over TCP wherever the host held none of the socket's bytes at its end;
%% over TLS the host's own wait for the far end's answer to the record read
%% what had arrived
unread_bytes_reset_nothing_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Cases = [{Kind, End, Size} || Kind <- [tcp, tls],
                                       {End, Size} <- [{close, 1000}, {close, 1 bsl 22},
                                                       {kill, 1000}, {ending, 1000},
                                                       {ending, 1 bsl 22}]],
         ?assertEqual([{Case, iolist_to_binary([integer_to_list(Size), " end"])}
                       || {_, _, Size} = Case <- Cases],
                      [ended_unread(Server, Case) || Case <- Cases])
     end}.

%% A socket over Kind written Size bytes, ended End while 20000 bytes of its
%% far end's wait unread: what the far end then read and how its connection
%% ended. The far end is this process's, so that it outlives the program.
ended_unread(Server, {Kind, End, Size} = Case) ->
    Self = self(),
    Runner = erlang:spawn_link(
               fun() ->
                   ok = quietly(
                          fun() ->
                              {'Right', Listener} = listener_of(Kind, Server),
                              {'Right', Port} = port(Listener),
                              Self ! {listening, self(), Port},
                              {'Right', Socket} = accept(Listener, 5000),
                              receive connected -> ok end,
                              {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
                              case End of
                                  close ->
                                      ok = ended_by(Socket, fun() -> closing(Socket) end);
                                  kill ->
                                      ok = ended_by(Socket, fun() -> ern_rt:kill(Socket) end);
                                  ending ->
                                      ok
                              end
                          end),
                   Self ! {ran, self()}
               end),
    {EntryProcess, Port} = receive {listening, Entry, Listened} -> {Entry, Listened} end,
    FarEnd = python_end(Port, Kind, go, 20000),
    _ = python_connected(FarEnd),
    EntryProcess ! connected,
    receive {ran, Runner} -> ok end,
    {Case, python_go(FarEnd)}.

%% A close of Socket made by a process of its own, which may answer at once
%% or wait on the far end.
closing(Socket) ->
    _ = ern_rt:spawn(fun() -> close(Socket) end, <<"closing">>),
    ok.

%% report Appendix E.18: the drop reads what the kernel's buffer for
%% receiving holds until it holds none, or until the bytes dropped reach the
%% buffer's size as the drop began, and waits for no more: against a far end
%% that sends 2000000 bytes, more than the buffer holds, and one that sends
%% as fast as it can, the drop reads fewer bytes than that size and a piece,
%% and the close answers, over TCP and over TLS. The drop's reads are the
%% host's, traced: its `recbuf` read as it begins, and each read of no wait
%% with what it answered. Whether the far end then reads a reset is not
%% tested: the drop may end at a moment with nothing arrived. Written with
%% the code
drop_waits_for_no_more_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Cases = [{Kind, Mode} || Mode <- [flood, hose], Kind <- [tcp, tls]],
         ?assertEqual([{Case, 'Unit', true} || Case <- Cases],
                      [dropped_against(Server, Case) || Case <- Cases])
     end}.

%% A socket over Kind whose far end sends as Mode says, closed: the close's
%% answer, and whether each drop read fewer bytes than its bound and a
%% piece, at least one drop made.
dropped_against(Server, {Kind, Mode} = Case) ->
    Self = self(),
    Traced = [{inet, getopts, 2}, {gen_tcp, recv, 3}],
    _ = erlang:trace_pattern({inet, getopts, 2}, [{['_', [recbuf]], [], [{return_trace}]}],
                             [global]),
    _ = erlang:trace_pattern({gen_tcp, recv, 3}, [{['_', 0, 0], [], [{return_trace}]}], [global]),
    try
        ok = quietly(
               fun() ->
                   {'Right', Listener} = listener_of(Kind, Server),
                   {'Right', Port} = port(Listener),
                   FarEnd = python_end(Port, Kind, Mode, 2000000),
                   {'Right', Socket} = accept(Listener, 5000),
                   _ = python_connected(FarEnd),
                   {'Right', 'Unit'} = write(Socket, <<"w">>),
                   SocketPid = ern_rt:process_of(Socket),
                   Dropping = [SocketPid | [tls_connection_of(SocketPid) || Kind =:= tls]],
                   [1 = erlang:trace(Pid, true, [call, set_on_spawn, {tracer, Self}])
                    || Pid <- Dropping],
                   Self ! {closed, close(Socket)},
                   _ = python_said(FarEnd),
                   python_gone(FarEnd)
               end),
        Closed = ern_waits:wait(closed),
        Delivered = erlang:trace_delivered(all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Drops = drops(),
        {Case, Closed, Drops =/= [] andalso
                           lists:all(fun({Bound, Dropped}) -> Dropped < Bound + ?TCP_PIECE end,
                                     Drops)}
    after
        [erlang:trace_pattern(MFA, false, [global]) || MFA <- Traced]
    end.

%% The drops the host traced, oldest first, each its bound and the bytes it
%% read, the trace messages taken out.
drops() ->
    lists:reverse(drops([])).

drops(Drops) ->
    receive
        {trace, _, return_from, {inet, getopts, 2}, {ok, [{recbuf, Bound}]}} ->
            drops([{Bound, 0} | Drops]);
        {trace, _, return_from, {gen_tcp, recv, 3}, {ok, Bytes}} ->
            [{Bound, Dropped} | Rest] = Drops,
            drops([{Bound, Dropped + byte_size(Bytes)} | Rest]);
        {trace, _, _, _} ->
            drops(Drops);
        {trace, _, _, _, _} ->
            drops(Drops)
    after 0 ->
        Drops
    end.

%% report Appendix E.18: a reset by the far end is read as its close is,
%% what had arrived before it read first: a far end sends 20000 bytes and
%% then resets the connection, closing with a linger of no time, and the
%% reads answer every byte and then `Left(Closed)`, over TCP and over TLS.
%% Written with the sentence; the host read so before
reset_read_as_closed_test() ->
    #{server := Server} = pki(),
    ?assertEqual([{Kind, 20000, {'Left', 'Closed'}} || Kind <- [tcp, tls]],
                 [read_after_reset(Server, Kind) || Kind <- [tcp, tls]]).

read_after_reset(Server, Kind) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, reset, 20000),
               {'Right', Socket} = accept(Listener, 5000),
               <<"reset">> = python_said(FarEnd),
               python_gone(FarEnd),
               {Pieces, Last} = reads(Socket),
               Self ! {read, {Kind, iolist_size(Pieces), Last}}
           end),
    ern_waits:wait(read).

%% report Appendix E.18: a write of no bytes answers as any write does and
%% sends nothing, over TLS no record: between writes of "a" and "b" it
%% answers `Right(Unit)`, and a far end reading the connection's own bytes
%% reads "ab" over TCP, and over TLS a record of "a", one of "b" and the
%% record that ends the connection, and none between. Written with the
%% sentence, after a probe found the host so
write_of_no_bytes_test() ->
    #{server := Server} = pki(),
    Right = {'Right', 'Unit'},
    ?assertEqual([{tcp, [Right, Right, Right], <<"records ab">>},
                  {tls, [Right, Right, Right], <<"records a,b,close">>}],
                 [wrote_no_bytes(Server, Kind) || Kind <- [tcp, tls]]).

wrote_no_bytes(Server, Kind) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, records, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               Answers = [write(Socket, Bytes) || Bytes <- [<<"a">>, <<>>, <<"b">>]],
               'Unit' = close(Socket),
               Self ! {wrote, {Kind, Answers, python_said(FarEnd)}},
               python_gone(FarEnd)
           end),
    ern_waits:wait(wrote).

%% report Appendix E.18: a write of no bytes given while the host holds
%% earlier bytes answers as any write does: where those are 8192 or more,
%% the host's high watermark, only once it holds 4096 or fewer, so that one
%% given HELD milliseconds answers `Left(Timeout)` against a far end that
%% takes nothing, over TCP and over TLS. The host comes to hold bytes by
%% writes of a megabyte, each answered at once while it held none; where
%% the first that it does not take whole leaves it fewer than 8192, the
%% write of no bytes answers `Right(Unit)` at once, as any write would.
%% Written with the sentence, which a probe found so
write_of_no_bytes_behind_held_bytes_test() ->
    #{server := Server} = pki(),
    ?assertEqual([{Kind, true} || Kind <- [tcp, tls]],
                 [no_bytes_behind(Server, Kind) || Kind <- [tcp, tls]]).

no_bytes_behind(Server, Kind) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               HostSocket = host_socket_of(Kind, Socket, python_connected(FarEnd)),
               Held = held_by(Socket, HostSocket, 1 bsl 20),
               Answer = write(Socket, <<>>, ?HELD),
               Expected = case Held >= 8192 of
                              true -> {'Left', 'Timeout'};
                              false -> {'Right', 'Unit'}
                          end,
               _ = socket_close_sent(Socket),
               <<_/binary>> = python_go(FarEnd),
               Self ! {wrote, {Kind, Held > 0 andalso Answer =:= Expected}}
           end),
    ern_waits:wait(wrote).

%% Writes of Size bytes to Socket, each answered, until the host holds
%% bytes on HostSocket, which the far end takes none of: the bytes it
%% holds.
held_by(Socket, HostSocket, Size) ->
    {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
    case inet:getstat(HostSocket, [send_pend]) of
        {ok, [{send_pend, 0}]} -> held_by(Socket, HostSocket, Size);
        {ok, [{send_pend, Held}]} -> Held
    end.

%% report Appendix E.18: one write given while the host holds earlier
%% bytes is taken, and where those and its own are 8192 bytes or more it is
%% answered only once the host holds 4096 or fewer; over TLS the host
%% counts the bytes of the records it writes, a write's bytes and the bytes
%% TLS adds; so a write's milliseconds may wait on the far end's taking of
%% the write's own bytes.
%%
%% The host comes to hold fewer than a thousand bytes against a far end that
%% takes nothing, by writes of 1000 bytes, each answered at once while it
%% held none. Then a write that leaves the host 10 bytes short of 8192 is
%% answered at once over TCP and is not answered in HELD milliseconds over
%% TLS, its record's bytes passing the watermark, and one 10 bytes past it is
%% not answered over TCP either. Written with the sentence, which a probe
%% found so
watermarks_count_the_records_test() ->
    #{server := Server} = pki(),
    ?assertEqual([{tcp, -10, {'Right', 'Unit'}}, {tcp, 10, {'Left', 'Timeout'}},
                  {tls, -10, {'Left', 'Timeout'}}],
                 [held_write(Server, Case) || Case <- [{tcp, -10}, {tcp, 10}, {tls, -10}]]).

%% A socket over Kind whose host holds bytes its far end has not taken, as
%% written a write of 8192 bytes and Past less those: the write's answer
%% within HELD milliseconds.
held_write(Server, {Kind, Past}) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               HostSocket = host_socket_of(Kind, Socket, python_connected(FarEnd)),
               Held = held_by(Socket, HostSocket, 1000),
               Answer = write(Socket, binary:copy(<<1>>, 8192 - Held + Past), ?HELD),
               _ = socket_close_sent(Socket),
               <<_/binary>> = python_go(FarEnd),
               Self ! {wrote, {Kind, Past, Answer}}
           end),
    ern_waits:wait(wrote).

%% report Appendix E.18: over TLS the host holds the record that ends the
%% connection as it holds the socket's bytes, under the same bound, and the
%% reset at the bound comes up to 5 seconds later than over TCP, the host's
%% ssl first waiting to write the record. Against a far end that takes
%% nothing, `close` of a socket whose host holds bytes answers once 5
%% seconds have passed with nothing taken, at the closer's bound, at most
%% LATE after them, and over TLS up to TLS_CLOSE later; the far end, which
%% reads once both have answered, reads fewer bytes than were written and a
%% reset, and over TLS no record. The two sockets close side by side. Some
%% 10 seconds. Written after the code, a regression test: over TLS the
%% close answered up to 10 seconds after the bound
close_at_the_bound_over_tls_test_() ->
    {timeout, 60, fun close_at_the_bound_over_tls/0}.

close_at_the_bound_over_tls() ->
    Self = self(),
    #{server := Server} = pki(),
    Size = 1 bsl 22,
    ok = quietly(
           fun() ->
               EntryProcess = self(),
               Ends = [begin
                           {'Right', Listener} = listener_of(Kind, Server),
                           {'Right', Port} = port(Listener),
                           FarEnd = python_end(Port, Kind, go, 0),
                           {'Right', Socket} = accept(Listener, 5000),
                           _ = held_by(Socket, host_socket_of(Kind, Socket,
                                                              python_connected(FarEnd)), Size),
                           _ = ern_rt:spawn(
                                 fun() ->
                                     Start = erlang:monotonic_time(millisecond),
                                     'Unit' = close(Socket),
                                     Took = erlang:monotonic_time(millisecond) - Start,
                                     EntryProcess ! {closed, Kind, Took}
                                 end, <<"closing">>),
                           {Kind, FarEnd}
                       end || Kind <- [tcp, tls]],
               Took = [receive {closed, Kind, Ms} -> {Kind, Ms} end || {Kind, _} <- Ends],
               Read = [{Kind, python_go(FarEnd)} || {Kind, FarEnd} <- Ends],
               Self ! {closed, Took, Read}
           end),
    {closed, [{tcp, Tcp}, {tls, Tls}], Read} = receive {closed, _, _} = M -> M end,
    ?assert(Tcp >= ?LINGER_IDLE andalso Tcp < ?LINGER_IDLE + ?LATE),
    ?assert(Tls >= ?LINGER_IDLE andalso Tls < ?LINGER_IDLE + ?LATE + ?TLS_CLOSE),
    ?assertEqual([{tcp, true}, {tls, true}],
                 [{Kind, reset_short(Said, Size)} || {Kind, Said} <- Read]).

%% report Appendix E.18: bytes of the far end's that arrive after the host's
%% socket has closed reset the connection, and what the kernel's buffer for
%% sending still held for the far end is then dropped, though the far end
%% would take it. The host's buffer for sending is set larger than what the
%% socket writes, so that the host holds none of it and `close` closes the
%% host's socket at once, with what the far end has not taken in the
%% kernel's buffer; the far end, which has read nothing, then sends 100
%% bytes and reads: fewer bytes than were written, and a reset. Over TCP and
%% over TLS. Written with the sentence, which the host held before
bytes_after_the_close_reset_test() ->
    #{server := Server} = pki(),
    ?assertEqual([{Kind, true} || Kind <- [tcp, tls]],
                 [sent_after_the_close(Server, Kind) || Kind <- [tcp, tls]]).

sent_after_the_close(Server, Kind) ->
    Self = self(),
    Size = 1 bsl 18,
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, 'after', 100),
               {'Right', Socket} = accept(Listener, 5000),
               HostSocket = host_socket_of(Kind, Socket, python_connected(FarEnd)),
               ok = inet:setopts(HostSocket, [{sndbuf, 1 bsl 20}]),
               {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
               {ok, [{send_pend, 0}]} = inet:getstat(HostSocket, [send_pend]),
               'Unit' = close(Socket),
               Self ! {read, {Kind, reset_short(python_go(FarEnd), Size)}}
           end),
    ern_waits:wait(read).

%% report Appendix E.18: over TLS a far end that has read the record that
%% ends the connection has read every byte, and what it sends after, its
%% own closing record among it, costs it nothing: a far end reads every
%% byte the socket wrote and the clean end, and then sends its own closing
%% record. Written with the sentence, which a probe found so
own_closing_record_after_the_close_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, tls, answer, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, 20000)),
               'Unit' = close(Socket),
               Self ! {read, python_said(FarEnd)},
               python_gone(FarEnd)
           end),
    ?assertMatch([<<"20000">>, <<"end">>, _],
                 binary:split(ern_waits:wait(read), <<" ">>, [global])).

%% report Appendix E.18: after a fatal alert of its own the host closes a
%% connection over TLS at once, what has arrived dropped first: a far end
%% that sends 20000 bytes that are no TLS reads the host's alert, 7 bytes,
%% and then a clean end. Written with the code; the host read what had
%% arrived before too, in its own close over gen_tcp
fatal_alert_drops_what_arrived_test() ->
    #{server := Server} = pki(),
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, tls, garbage, 20000),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               Self ! {read, python_said(FarEnd)},
               python_gone(FarEnd),
               'Unit' = close(Socket)
           end),
    ?assertEqual(<<"7 end">>, ern_waits:wait(read)).

%% report Appendix E.18: after a write that answers `Left(Closed)`, the
%% piece a read that timed out left is still read, and over TLS the piece
%% the host took ahead of the reads is lost. The far end sends 100 bytes
%% and closes once its kernel tells that they have arrived, and writes are
%% then made until one answers `Left(Closed)`. Where a read of the socket's
%% had timed out before the bytes came, the socket's process takes them,
%% over TCP and over TLS, and the reads answer them and then
%% `Left(Closed)`. Over TLS where no read waited, the host's process of the
%% connection takes them ahead of the reads, and the reads answer
%% `Left(Closed)` alone.
%%
%% Written with the sentence; the piece taken ahead over TLS was found lost
%% so, where the sentence before it said that it was still read
piece_taken_read_after_a_failed_write_test() ->
    #{server := Server} = pki(),
    Piece = binary:copy(<<"p">>, 100),
    Closed = {'Left', 'Closed'},
    Cases = [{tcp, timed_out}, {tls, timed_out}, {tls, ahead}],
    ?assertEqual([{{tcp, timed_out}, Closed, {[Piece], Closed}},
                  {{tls, timed_out}, Closed, {[Piece], Closed}},
                  {{tls, ahead}, Closed, {[], Closed}}],
                 [read_after_a_failed_write(Server, Case) || Case <- Cases]).

%% A socket over Kind whose far end's 100 bytes were Taken by the socket's
%% process, after a read that timed out, or ahead by the host's process of
%% the connection over TLS, and whose far end then closed: the answer of the
%% write that answered otherwise than `Right(Unit)`, and the reads after it.
read_after_a_failed_write(Server, {Kind, Taken} = Case) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, later, 100),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               SocketPid = ern_rt:process_of(Socket),
               %% over TLS the handshake has ended once a write is answered
               {'Right', 'Unit'} = write(Socket, <<>>),
               {Taker, Tag} = case {Kind, Taken} of
                                  {tcp, timed_out} -> {SocketPid, tcp};
                                  {tls, timed_out} -> {SocketPid, ssl};
                                  {tls, ahead} -> {tls_connection_of(SocketPid), tcp}
                              end,
               _ = case Taken of
                       timed_out -> {'Left', 'Timeout'} = read(Socket, 20);
                       ahead -> none
                   end,
               1 = erlang:trace(Taker, true, ['receive']),
               true = erlang:port_command(FarEnd, <<"go\n">>),
               %% a wait in a test's code, the host's to the deadlock detector
               receive {trace, Taker, 'receive', {Tag, _, _}} -> ok end,
               1 = erlang:trace(Taker, false, ['receive']),
               ok = ern_waits:flushed(Taker),
               <<"closed">> = python_said(FarEnd),
               python_gone(FarEnd),
               Written = lists:last(written_until_refused(Socket)),
               Self ! {read, {Case, Written, reads(Socket)}}
           end),
    ern_waits:wait(read).

%% report Appendix E.18: the transport the host's ssl runs a connection over
%% is among the runtime's modules, which a run loads at its start, so that
%% no close loads it.
tls_transport_loaded_at_the_start_test() ->
    ?assert(lists:member("ern_tls_transport.beam",
                         [filename:basename(Beam) || Beam <- ern_tree:run_code()])).

%% report Appendix E.18, §12.5: where the table of processes has no room
%% for a process a socket makes as it ends, the socket closes with a
%% linger of no time: what the far end has not taken is dropped and the
%% connection reset, over TCP at once and over TLS up to TLS_CLOSE later,
%% the host's ssl first waiting to write the record that ends the
%% connection, and `close` answers then. The test lets each come LATE late.
%%
%% A host of the test's own, whose table holds 1024 processes and which
%% runs processes on one scheduler, runs the program, which fills the table
%% once its socket's host holds bytes that a far end does not take, and
%% leaves a process of high priority to take the room left, before a
%% process of normal priority can run again: the room the socket's writer
%% leaves as it ends, where the closer is to find none, and else the room
%% the socket's process leaves as it ends, once it has made the closer,
%% where the closer's waiter is to find none.
%%
%% Each room has a host of its own, so that no process of the host's ssl
%% that the one's case over TLS ended is still ending, and makes room, as
%% the other's cases run. The far end, told to read once the close has
%% answered and the table has room again, reads fewer bytes than were
%% written and a reset. Some 11 seconds. The closer's case was written
%% after the code, which made the close at a full table over TLS wait up
%% to 10 seconds, and the waiter's case with the code
close_at_a_full_table_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Closed = lists:append([closed_in_a_host(Server, Room) || Room <- [closer, waiter]]),
         ?assertMatch([{tcp, closer, _, 1, _}, {tls, closer, _, 1, _},
                       {tcp, waiter, _, _, _}, {tls, waiter, _, _, _}], Closed),
         ?assertEqual([], [{Kind, Room, Took} || {Kind, Room, Took, _, _} <- Closed,
                                                 Took >= ?LATE + case Kind of
                                                                     tcp -> 0;
                                                                     tls -> ?TLS_CLOSE
                                                                 end]),
         ?assertEqual([true, true, true, true],
                      [reset_short(Read, 1 bsl 22) || {_, _, _, _, Read} <- Closed])
     end}.

%% closed_at_a_full_table/2 for Room, run in a host of the test's own.
closed_in_a_host(Server, Room) ->
    Own = [Dir || Dir <- code:get_path(), not lists:prefix(code:root_dir(), Dir)],
    {ok, Host, _} = peer:start(#{connection => standard_io,
                                 args => ["+P", "1024", "+S", "1:1", "-kernel",
                                          "logger_level", "notice"
                                          | lists:append([["-pz", Dir] || Dir <- Own])]}),
    try
        peer:call(Host, ?MODULE, closed_at_a_full_table, [Server, Room], 60000)
    after
        peer:stop(Host)
    end.

%% The program of close_at_a_full_table_test_, run in its host: over TCP
%% and over TLS, where Room, the closer or its waiter, finds none, the
%% milliseconds of the close at the full table, how many processes took the
%% room left, and what the far end then read.
-spec closed_at_a_full_table({file:filename(), file:filename()}, closer | waiter) ->
          [{tcp | tls, closer | waiter, integer(), non_neg_integer(), binary()}].
closed_at_a_full_table(Server, Room) ->
    {ok, _} = application:ensure_all_started(ssl),
    Self = self(),
    ok = quietly(
           fun() ->
               Self ! {closed, [closed_at_a_full_table(Server, Kind, Room) || Kind <- [tcp, tls]]}
           end),
    receive {closed, Closed} -> Closed end.

closed_at_a_full_table(Server, Kind, Room) ->
    {'Right', Listener} = listener_of(Kind, Server),
    {'Right', Port} = port(Listener),
    FarEnd = python_end(Port, Kind, go, 0),
    {'Right', Socket} = accept(Listener, 5000),
    _ = held_by(Socket, host_socket_of(Kind, Socket, python_connected(FarEnd)), 1 bsl 22),
    Close = ern_named:function('ern@tcp', close),
    Taker = taker(Room, Socket),
    Filled = filled_table(),
    Start = erlang:monotonic_time(millisecond),
    'Unit' = Close(Socket),
    Took = erlang:monotonic_time(millisecond) - Start,
    Taken = receive {taken, Taker, Pids} -> Pids end,
    All = [Taker | Taken ++ Filled],
    [exit(Pid, kill) || Pid <- All],
    ok = ern_waits:ended(All),
    {Kind, Room, Took, length(Taken), python_go(FarEnd)}.

%% A process of high priority that fills the table once the process whose
%% room Room is to find taken has ended, the socket's writer for the
%% closer and the socket's process for the waiter, and tells what it made.
taker(Room, Socket) ->
    Self = self(),
    Ending = case Room of
                 closer -> writer(Socket);
                 waiter -> ern_rt:process_of(Socket)
             end,
    Taker = erlang:spawn(fun() ->
                             _ = process_flag(priority, high),
                             MonitorRef = erlang:monitor(process, Ending),
                             Self ! {taking, self()},
                             receive {'DOWN', MonitorRef, process, Ending, _} -> ok end,
                             Self ! {taken, self(), filled_table()},
                             receive after infinity -> ok end
                         end),
    receive {taking, Taker} -> Taker end.

%% Processes that wait for ever, made until the table of processes has no
%% room for another.
filled_table() ->
    try erlang:spawn(fun() -> receive after infinity -> ok end end) of
        Pid -> [Pid | filled_table()]
    catch
        error:system_limit -> []
    end.

%% Whether the far end said it read fewer bytes than Size and a reset.
reset_short(Said, Size) ->
    case binary:split(Said, <<" ">>) of
        [Got, <<"reset">>] -> binary_to_integer(Got) < Size;
        _ -> Said
    end.

%% report Appendix E.18: on Linux the buffer for receiving starts at the
%% second number of `net.ipv4.tcp_rmem` and the kernel grows it to match the
%% rate at which the program reads, to the third at most, and a far end's
%% buffer for sending grows to the third number of its `net.ipv4.tcp_wmem`
%% at most: the host's `recbuf` of a socket is that second number before its
%% first read and the third at most once 32 megabytes are read as fast as
%% the reader can, and a far end of the host's own that sends them has a
%% `sndbuf` of the third number of `tcp_wmem` at most. Whether the buffer
%% grew is not held, since a reader the host's load slows keeps it at the
%% second. Written with the sentences, after a probe found the host so
buffers_as_read_test() ->
    [_, Start, Most] = kernel_numbers("tcp_rmem"),
    [_, _, SendMost] = kernel_numbers("tcp_wmem"),
    {Before, After, FarSent} = buffers_read(1 bsl 25, fun pieces/2),
    ?assertEqual({Start, true, true}, {Before, After =< Most, FarSent =< SendMost}).

%% report Appendix E.18: a program that reads slower than the far end writes
%% can keep the buffer for receiving at the second number of
%% `net.ipv4.tcp_rmem`: a socket that reads 4 megabytes a far end of the
%% host's own sends, waiting a millisecond after each read, has a `recbuf`
%% of that second number still once they are read. The millisecond is the
%% slow reader the sentence names, which the case measures, and no wait for
%% an event. Written with the sentence, after a probe found the host so
buffers_of_a_slow_reader_test() ->
    [_, Start, _] = kernel_numbers("tcp_rmem"),
    {_, After, _} = buffers_read(1 bsl 22, fun slow_pieces/2),
    ?assertEqual(Start, After).

%% The host's `recbuf` of a socket before its first read and once Size bytes
%% are read through Read in a run, and the `sndbuf` of a far end of the
%% host's own that sends them.
buffers_read(Size, Read) ->
    Self = self(),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    FarEnd = spawn(fun() ->
                       {ok, Accepted} = gen_tcp:accept(Listen),
                       ok = gen_tcp:send(Accepted, binary:copy(<<1>>, Size)),
                       Self ! {far_sndbuf, inet:getopts(Accepted, [sndbuf])},
                       receive done -> gen_tcp:close(Accepted) end
                   end),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Socket} = connect(Port, 2000),
               HostSocket = host_socket(Socket),
               {ok, [{recbuf, Before}]} = inet:getopts(HostSocket, [recbuf]),
               _ = Read(Socket, Size),
               {ok, [{recbuf, After}]} = inet:getopts(HostSocket, [recbuf]),
               Self ! {recbuf, {Before, After}}
           end, <<"main">>, ern_helpers:quiet()),
    {ok, [{sndbuf, FarSent}]} = ern_waits:wait(far_sndbuf),
    FarEnd ! done,
    gen_tcp:close(Listen),
    {Before, After} = ern_waits:wait(recbuf),
    {Before, After, FarSent}.

%% The reads of Socket until Count bytes are read, each followed by a wait
%% of a millisecond: the slow reader buffers_of_a_slow_reader_test measures,
%% a time and no event.
slow_pieces(_, Count) when Count =< 0 ->
    ok;
slow_pieces(Socket, Count) ->
    {'Right', Piece} = read(Socket, 5000),
    receive after 1 -> ok end,
    slow_pieces(Socket, Count - byte_size(Piece)).

%% The three numbers of the kernel's setting Name of TCP's buffers.
kernel_numbers(Name) ->
    {ok, Text} = file:read_file(filename:join("/proc/sys/net/ipv4", Name)),
    [binary_to_integer(Number) || Number <- binary:split(Text, [<<"\t">>, <<" ">>, <<"\n">>],
                                                         [global, trim_all])].

%% report Appendix E.18: a write that timed out was taken by the host, or
%% waits in the socket for its turn; one that waits is given to the host in
%% its turn, whether or not its caller lives, unless the socket ends first,
%% and is then never sent; what the host had taken at the socket's end is
%% sent.
%%
%% Against a far end that takes nothing yet, a write of 4 MiB is answered at
%% once and leaves the host holding bytes, a write of "y" given HELD
%% milliseconds is taken by the host behind them and answers `Left(Timeout)`,
%% and a write of "z" given as long by a process of its own answers
%% `Left(Timeout)` too, waiting in the socket, and its caller ends. Where the
%% far end then reads to the end and the socket is closed once the process
%% that does the socket's writes has answered the "z" and waits for
%% more, the far end reads every byte of the three writes; where the socket
%% is closed first, it reads the first two and not the "z". Over TCP and over
%% TLS. About a second. Written with the sentences, which the host held
%% before
write_waits_its_turn_test_() ->
    {timeout, 60,
     fun() ->
         #{server := Server} = pki(),
         Size = 1 bsl 22,
         Cases = [{Kind, End} || Kind <- [tcp, tls], End <- [read_first, closed_first]],
         ?assertEqual([{Case, iolist_to_binary([integer_to_list(Size + Written), " end"])}
                       || {_, End} = Case <- Cases,
                          Written <- [case End of read_first -> 2; closed_first -> 1 end]],
                      [waited_its_turn(Server, Size, Case) || Case <- Cases])
     end}.

waited_its_turn(Server, Size, {Kind, End} = Case) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               Writer = writer(Socket),
               {'Right', 'Unit'} = write(Socket, binary:copy(<<1>>, Size)),
               {'Left', 'Timeout'} = write(Socket, <<"y">>, ?HELD),
               EntryProcess = self(),
               Caller = ern_rt:spawn(fun() -> EntryProcess ! {z, write(Socket, <<"z">>, ?HELD)} end,
                                     <<"writing">>),
               {'Left', 'Timeout'} = receive {z, Z} -> Z end,
               ok = ern_waits:ended([ern_rt:process_of(Caller)]),
               case End of
                   read_first ->
                       true = erlang:port_command(FarEnd, <<"go\n">>),
                       ok = ern_waits:until(Writer,
                                            fun(Status) -> waits_for_writes(Writer, Status) end),
                       'Unit' = close(Socket);
                   closed_first ->
                       ok = ended_by(Socket, fun() -> closing(Socket) end),
                       true = erlang:port_command(FarEnd, <<"go\n">>)
               end,
               Self ! {read, {Case, python_said(FarEnd)}},
               python_gone(FarEnd)
           end),
    ern_waits:wait(read).

%% Whether Writer, the process that does a socket's writes, waits for a
%% write with none in its mailbox, every write it took answered.
waits_for_writes(Writer, Status) ->
    Status =:= waiting
        andalso erlang:process_info(Writer, [message_queue_len, current_function])
                    =:= [{message_queue_len, 0}, {current_function, {ern_tcp, writing, 3}}].

%% report Appendix E.18: "Once the host's send has answered every write the
%% socket holds, the socket holds none of their bytes." Against a far end
%% that takes nothing yet, writes of a megabyte given a millisecond each
%% wait in the socket until 8 or more wait in the mailbox of the process
%% that does its writes. The far end then reads, and once that process
%% waits for writes with none in its mailbox, every write answered, neither
%% it nor the socket's process references a binary of a megabyte. Over TCP
%% and over TLS.
%%
%% Written first, a regression test: the process that does the writes
%% referenced the binaries it had sent until it was next collected, which
%% one that waits is not, and the test failed so before the collection
socket_lets_go_of_answered_writes_test() ->
    #{server := Server} = pki(),
    ?assertEqual([{Kind, [false, false]} || Kind <- [tcp, tls]],
                 [let_go_of_answered(Server, Kind) || Kind <- [tcp, tls]]).

let_go_of_answered(Server, Kind) ->
    Self = self(),
    Size = 1 bsl 20,
    ok = quietly(
           fun() ->
               {'Right', Listener} = listener_of(Kind, Server),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, Kind, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               Writer = writer(Socket),
               _ = waiting_writes(Socket, Writer, 8),
               true = erlang:port_command(FarEnd, <<"go\n">>),
               ok = ern_waits:until(Writer, fun(Status) -> waits_for_writes(Writer, Status) end),
               Held = [ern_waits:references(Pid, Size)
                       || Pid <- [Writer, ern_rt:process_of(Socket)]],
               'Unit' = close(Socket),
               <<_/binary>> = python_said(FarEnd),
               python_gone(FarEnd),
               Self ! {held, {Kind, Held}}
           end),
    ern_waits:wait(held).

%% report Appendix E.18, E.21: a write that timed out waits in the socket for
%% its turn, and `Process.status` may leave its bytes out of the socket's
%% memory, as it may a binary of a message waiting in a mailbox: against a
%% far end that takes nothing, writes of a megabyte given a millisecond
%% each, until 32 wait in the mailbox of the process that does the socket's
%% writes, leave the socket's memory below the megabytes waiting. Written
%% with the sentences, after a probe found the host so
%% (the log's *The Socket's End, Probed and Proposed, 2026-11-30*)
status_leaves_out_waiting_writes_test() ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen(0),
               {'Right', Port} = port(Listener),
               FarEnd = python_end(Port, tcp, go, 0),
               {'Right', Socket} = accept(Listener, 5000),
               _ = python_connected(FarEnd),
               Writer = writer(Socket),
               Waiting = waiting_writes(Socket, Writer, 32),
               {'Some', {'Status', _, _, _, Memory}} = ern_rt:status(ern_rt:process_of(Socket)),
               _ = socket_close_sent(Socket),
               <<_/binary>> = python_go(FarEnd),
               Self ! {memory, {Memory, Waiting * (1 bsl 20)}}
           end),
    {Memory, Waiting} = ern_waits:wait(memory),
    ?assert(Memory < Waiting).

%% Writes of a megabyte to Socket, each given a millisecond, until Count or
%% more wait in Writer's mailbox: how many.
waiting_writes(Socket, Writer, Count) ->
    _ = write(Socket, binary:copy(<<1>>, 1 bsl 20), 1),
    case erlang:process_info(Writer, message_queue_len) of
        {message_queue_len, Waiting} when Waiting >= Count -> Waiting;
        _ -> waiting_writes(Socket, Writer, Count)
    end.

%% A listener over Kind, with Server's certificate over TLS.
listener_of(tcp, _) -> listen(0);
listener_of(tls, Server) -> listen_tls(0, Server).

%% The host's socket of a socket over Kind, whose far end's port is
%% FarPort.
host_socket_of(tcp, Socket, _) -> host_socket(Socket);
host_socket_of(tls, _, FarPort) -> tls_host_socket(FarPort).

%% Report Appendix E.18: a far end not the host's, in Python, which reads a
%% reset as one, a close without the record that ends the connection as
%% such, and TLS strictly.
%%
%% It connects to Port over Kind and, unless Mode says otherwise, sends Count
%% bytes and waits until the host's kernel has acknowledged them or the
%% connection has been reset, says `connected` and its port, and reads to
%% the end, saying how many bytes it read and how the connection ended. The
%% kernel tells the acknowledgment of each send's last byte by a timestamp
%% on the socket's queue of errors, which wakes a poll (Linux's
%% `SO_TIMESTAMPING`, `TX_ACK`); the wait then reads the bytes not yet
%% acknowledged, and turns the timestamps off and takes them out as it
%% ends, its setting of the option ordered after the acknowledgment's work,
%% so that none is left to wake a read. The kernel drops a timestamp where
%% the buffer for receiving is full, which no mode leaves so while it waits
%% but `after`, whose wait the reset ends.
%%
%% `go` reads once told; `flood` sends its bytes and `hose` sends for ever,
%% each from a thread of its own while it reads; `reset` resets the
%% connection once its bytes are acknowledged; `records` reads the
%% connection's own bytes, saying each record's plain bytes over TLS, a
%% record of none as none and the closing record as `close`; `answer` sends
%% its own closing record after the end; `garbage` sends bytes that are no
%% TLS; `later` and `after`, once told, send their bytes and wait as above,
%% `later` then closing and saying `closed`, and `after` then reading.
python_end(Port, Kind, Mode, Count) ->
    erlang:open_port({spawn_executable, os:find_executable("python3")},
                     [{args, ["-I", "-c", lists:flatten(lists:join("\n", python_script())),
                              integer_to_list(Port), atom_to_list(Kind), atom_to_list(Mode),
                              integer_to_list(Count)]},
                      {line, 1024}, binary, exit_status, use_stdio]).

python_script() ->
    ["import fcntl, os, select, socket, ssl, struct, sys, termios, threading",
     "port, kind, mode, count = int(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])",
     "raw = socket.create_connection(('127.0.0.1', port))",
     "s = raw",
     "if kind == 'tls' and mode != 'garbage':",
     "    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)",
     "    context.check_hostname = False",
     "    context.verify_mode = ssl.CERT_NONE",
     "    if mode == 'records':",
     "        incoming, outgoing = ssl.MemoryBIO(), ssl.MemoryBIO()",
     "        s = context.wrap_bio(incoming, outgoing)",
     "        while True:",
     "            try:",
     "                s.do_handshake()",
     "                break",
     "            except ssl.SSLWantReadError:",
     "                raw.sendall(outgoing.read())",
     "                incoming.write(raw.recv(65536))",
     "        raw.sendall(outgoing.read())",
     "    else:",
     "        s = context.wrap_socket(raw, suppress_ragged_eofs=False)",
     "sock = s if isinstance(s, socket.socket) else raw",
     "def say(text):",
     "    print(text, flush=True)",
     "def ended():",
     "    got = 0",
     "    s.settimeout(30)",
     "    try:",
     "        while True:",
     "            data = s.recv(65536)",
     "            if not data:",
     "                return '%d end' % got",
     "            got += len(data)",
     "    except ConnectionResetError:",
     "        return '%d reset' % got",
     "    except ssl.SSLEOFError:",
     "        return '%d eof' % got",
     "    except OSError as error:",
     "        return '%d %s' % (got, type(error).__name__)",
     "SO_TIMESTAMPING, STAMPED = 37, (1 << 9) | (1 << 4) | (1 << 11)",
     "def drained(stamps):",
     "    try:",
     "        while True:",
     "            stamps.recvmsg(0, 512, socket.MSG_ERRQUEUE | socket.MSG_DONTWAIT)",
     "    except BlockingIOError:",
     "        pass",
     "def sent(data):",
     "    stamps = socket.socket(fileno=os.dup(sock.fileno()))",
     "    stamps.setsockopt(socket.SOL_SOCKET, SO_TIMESTAMPING, STAMPED)",
     "    s.sendall(data)",
     "    waiting = select.poll()",
     "    waiting.register(stamps, 0)",
     "    while (struct.unpack('i', fcntl.ioctl(sock, termios.TIOCOUTQ, bytes(4)))[0] and",
     "           sock.getsockopt(socket.IPPROTO_TCP, socket.TCP_INFO, 1)[0] != 7):",
     "        waiting.poll()",
     "        drained(stamps)",
     "    stamps.setsockopt(socket.SOL_SOCKET, SO_TIMESTAMPING, 0)",
     "    drained(stamps)",
     "    stamps.close()",
     "def sending(size):",
     "    try:",
     "        while size != 0:",
     "            size -= s.send(b'u' * (1048576 if size < 0 else min(size, 1048576)))",
     "    except OSError:",
     "        pass",
     "if mode in ('flood', 'hose'):",
     "    size = count if mode == 'flood' else -1",
     "    threading.Thread(target=sending, args=(size,), daemon=True).start()",
     "elif count and mode not in ('later', 'after'):",
     "    sent((b'g' if mode == 'garbage' else b'u') * count)",
     "if mode == 'reset':",
     "    sock.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack('ii', 1, 0))",
     "    sock.close()",
     "    say('reset')",
     "    sys.exit(0)",
     "say('connected %d' % sock.getsockname()[1])",
     "if mode == 'records':",
     "    raw.settimeout(30)",
     "    stream, seen = b'', []",
     "    while True:",
     "        data = raw.recv(65536)",
     "        if not data:",
     "            break",
     "        if kind == 'tcp':",
     "            seen.append(data.decode())",
     "            continue",
     "        stream += data",
     "        while len(stream) >= 5 and len(stream) >= 5 + int.from_bytes(stream[3:5], 'big'):",
     "            size = 5 + int.from_bytes(stream[3:5], 'big')",
     "            incoming.write(stream[:size])",
     "            stream = stream[size:]",
     "            try:",
     "                seen.append(s.read(65536).decode() or 'close')",
     "            except ssl.SSLWantReadError:",
     "                seen.append('')",
     "    say('records ' + ('' if kind == 'tcp' else ',').join(seen))",
     "    sys.exit(0)",
     "if mode in ('go', 'later', 'after'):",
     "    sys.stdin.readline()",
     "if mode in ('later', 'after'):",
     "    sent(b'p' * count)",
     "if mode == 'later':",
     "    sock.close()",
     "    say('closed')",
     "    sys.exit(0)",
     "if mode == 'answer':",
     "    result = ended()",
     "    try:",
     "        s.unwrap()",
     "        say(result + ' unwrapped')",
     "    except OSError as error:",
     "        say(result + ' ' + type(error).__name__)",
     "else:",
     "    say(ended())"].

%% The next line the far end says, or `timeout` where none has come in 30
%% seconds, a limit that only a failing test meets.
python_said(FarEnd) ->
    receive
        {FarEnd, {data, {eol, Line}}} -> Line
    after 30000 ->
        timeout
    end.

%% The far end's port, once it says it has connected.
python_connected(FarEnd) ->
    <<"connected ", Port/binary>> = python_said(FarEnd),
    binary_to_integer(Port).

%% What a far end told to go says once it has read to the end, once it has
%% ended.
python_go(FarEnd) ->
    true = erlang:port_command(FarEnd, <<"go\n">>),
    Said = python_said(FarEnd),
    python_gone(FarEnd),
    Said.

%% Until the far end has ended, its status 0.
python_gone(FarEnd) ->
    receive {FarEnd, {exit_status, 0}} -> ok after 30000 -> error(python_not_gone) end.

%% The calls of ssl's shutdown and close the host traced of a process the
%% socket's process made, oldest first, each named with how it shut down.
closer_calls(SocketPid) ->
    receive
        {trace, Pid, call, {ssl, shutdown, [_, How]}} when Pid =/= SocketPid ->
            [{shutdown, How} | closer_calls(SocketPid)];
        {trace, Pid, call, {ssl, close, [_]}} when Pid =/= SocketPid ->
            [close | closer_calls(SocketPid)];
        {trace, SocketPid, call, _} ->
            closer_calls(SocketPid)
    after 0 ->
        []
    end.

%% The closer a socket's process made as it ended, its one child still
%% alive, the writer having ended before it (ern_tcp:close_socket/3).
closer_of(SocketPid) ->
    [Closer] = [Pid || Pid <- erlang:processes(),
                       erlang:process_info(Pid, parent) =:= {parent, SocketPid}],
    Closer.

%% The process a closer made at its first ask, its one child.
waiter_of(Closer) ->
    [Waiter] = [Pid || Pid <- erlang:processes(),
                       erlang:process_info(Pid, parent) =:= {parent, Closer}],
    Waiter.

%% The closer of SocketPid, which has ended, held still by the host's
%% suspension once it waits on the host (asked_the_host/1): its wait
%% then ends at its bound, seconds away, and not in the millisecond before
%% a timeout in which the host can lose a process it suspends
%% (docs/otp_bugs.md, 35).
held_closer(SocketPid) ->
    Closer = closer_of(SocketPid),
    ok = asked_the_host(Closer),
    true = erlang:suspend_process(Closer),
    Closer.

%% Until Closer has asked the host: it waits for its waiter's answer, and
%% the waiter waits in the host's send, over TLS in ssl's, which the host
%% answers as it next gives the kernel bytes. The closer's state is read as it runs and the
%% waiter's as the waiter runs, the closer making the waiter before it
%% waits.
asked_the_host(Closer) ->
    ok = waits_for_its_waiter(Closer),
    Waiter = waiter_of(Closer),
    ern_waits:until(Waiter, fun(Status) ->
                                (Status =:= waiting orelse Status =:= suspended)
                                    andalso in_the_hosts_send(Waiter)
                            end).

%% Until Closer waits for its waiter's answer (ern_tcp:waited/4).
waits_for_its_waiter(Closer) ->
    ern_waits:until(Closer, fun(Status) ->
                                Status =:= waiting andalso
                                    erlang:process_info(Closer, current_function)
                                        =:= {current_function, {ern_tcp, waited, 4}}
                            end).

%% Whether a closer's Waiter is in the host's send rather than its own
%% wait for its closer's ask.
in_the_hosts_send(Waiter) ->
    case erlang:process_info(Waiter, current_function) of
        {current_function, {ern_tcp, waiter, 3}} -> false;
        {current_function, _} -> true;
        undefined -> false
    end.

%% Every byte the far end over TLS reads, and how the connection then ends.
%% It reads by `{active, once}`, as a socket's process does, so that the
%% host's process of the connection ends as the peer's close whenever the
%% record that ends the connection came. The host's `ssl:recv` heeds that
%% record only where a read waits as it comes: after one that came between
%% two reads, the next read waits for the transport's close, and that
%% process ends as that close (docs/otp_bugs.md, 36).
-spec tls_taken(ssl:sslsocket(), non_neg_integer()) -> {non_neg_integer(), term()}.
tls_taken(Connection, Count) ->
    case ssl:setopts(Connection, [{active, once}]) of
        ok ->
            receive
                {ssl, Connection, Bytes} -> tls_taken(Connection, Count + byte_size(Bytes));
                {ssl_closed, Connection} -> {Count, {error, closed}};
                {ssl_error, Connection, Reason} -> {Count, {error, Reason}}
            after 10000 ->
                {Count, {error, timeout}}
            end;
        Ended ->
            {Count, Ended}
    end.

%% A far end over TLS of the host's own, a process that listens on the
%% loopback with small buffers, so that it takes far less than a megabyte
%% unread, accepts one connection, and runs Serve over it; and its port.
tls_far_end({Certificate, Key}, Serve) ->
    {ok, _} = application:ensure_all_started(ssl),
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Listen} = ssl:listen(0, [binary, {active, false}, {recbuf, 4096},
                                                     {ip, {127, 0, 0, 1}},
                                                     {certfile, Certificate}, {keyfile, Key}]),
                       {ok, {_, Port}} = ssl:sockname(Listen),
                       Self ! {far_port, Port},
                       {ok, Handshaking} = ssl:transport_accept(Listen, 5000),
                       {ok, Accepted} = ssl:handshake(Handshaking, 5000),
                       Serve(Accepted),
                       ssl:close(Listen)
                   end),
    {FarEnd, ern_waits:wait(far_port)}.

%% A far end over TCP of the host's own, as tls_far_end/2's over TLS.
tcp_far_end(Serve) ->
    Self = self(),
    FarEnd = spawn(fun() ->
                       {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {recbuf, 4096},
                                                         {ip, {127, 0, 0, 1}}]),
                       {ok, Port} = inet:port(Listen),
                       Self ! {far_port, Port},
                       {ok, Accepted} = gen_tcp:accept(Listen, 5000),
                       Serve(Accepted),
                       gen_tcp:close(Listen)
                   end),
    {FarEnd, ern_waits:wait(far_port)}.

%% The host's socket of the connection to the far end on FarPort, which a
%% socket over TLS reaches through the host's ssl, whose own process owns
%% it.
tls_host_socket(FarPort) ->
    [HostSocket] = [Port || Port <- erlang:ports(),
                            erlang:port_info(Port, name) =:= {name, "tcp_inet"},
                            inet:peername(Port) =:= {ok, {{127, 0, 0, 1}, FarPort}}],
    HostSocket.

%% A listener's acceptor that accepts Count connections, keeping each, and
%% ends when told.
accepting(Listener, Count) ->
    _ = [accept(Listener, 5000) || _ <- lists:seq(1, Count)],
    receive done -> ok end.

%% The texts of a handshake that fails where a client verifies a listener's
%% Certificate with Ca, which did not sign it: the client's answer and the
%% first read's of the socket `accept` answered, the next read answering
%% `Left(Closed)`. The entry process waits for the client's answer before
%% it returns, since the run's end kills the client's socket, and a connect
%% still under way would fault with that instead.
unknown_authority_texts(Certificate, Ca) ->
    Self = self(),
    ok = quietly(
           fun() ->
               {'Right', Listener} = listen_tls(0, Certificate),
               {'Right', Port} = port(Listener),
               EntryProcess = self(),
               _ = spawn(fun() ->
                             Self ! {client, connect_tls(<<"localhost">>, Port,
                                                         verified(Ca), 5000)},
                             EntryProcess ! client_answered
                         end),
               {'Right', Accepted} = accept(Listener, 5000),
               Read = read(Accepted, 5000),
               Self ! {reads, [Read, read(Accepted, 5000)]},
               receive client_answered -> ok end
           end),
    {'Left', {'Other', ClientText}} = ern_waits:wait(client),
    [{'Left', {'Other', ServerText}}, {'Left', 'Closed'}] = ern_waits:wait(reads),
    [ClientText, ServerText].

%% Report Appendix E.18: the certificates a test over TLS uses, PEM files of
%% a directory of its own made by the host's test data: an authority's,
%% `ca`, another's, `other_ca`, and three servers' certificates, each its
%% chain of one intermediate after it, with their keys, which `ca` signed:
%% `server`, which names localhost by name and by
%% address, `elsewhere`, which names another host, and `wildcard`, which
%% names the hosts under example.test through a wildcard; `server_alone`
%% and `elsewhere_alone`,
%% which name localhost and another host, each its certificate alone, which
%% `ca` signed with no intermediate; and three self-signed certificates,
%% each a file of its own with its key: `self_signed`, a CA naming
%% localhost by name and by address, `self_signed_leaf`, no CA, naming
%% localhost, and `self_signed_elsewhere`, naming another host.
-spec pki() -> #{atom() => term()}.
pki() ->
    Dir = ern_helpers:tmp("ern_tcp_tls_"),
    Root = public_key:pkix_test_root_cert("Ernest test authority", key_options()),
    Other = public_key:pkix_test_root_cert("Ernest other authority", key_options()),
    #{dir => Dir,
      ca => pem(Dir, "ca.pem", [maps:get(cert, Root)]),
      other_ca => pem(Dir, "other_ca.pem", [maps:get(cert, Other)]),
      server => server(Dir, "server", Root, [{dNSName, "localhost"},
                                             {iPAddress, <<127, 0, 0, 1>>}]),
      server_alone => server(Dir, "server_alone", Root, [], [{dNSName, "localhost"}]),
      elsewhere => server(Dir, "elsewhere", Root, [{dNSName, "elsewhere.example"}]),
      elsewhere_alone => server(Dir, "elsewhere_alone", Root, [],
                                [{dNSName, "elsewhere.example"}]),
      wildcard => server(Dir, "wildcard", Root, [{dNSName, "*.example.test"}]),
      self_signed => self_signed(Dir, "self_signed", true,
                                 [{dNSName, "localhost"}, {iPAddress, <<127, 0, 0, 1>>}]),
      self_signed_leaf => self_signed(Dir, "self_signed_leaf", false, [{dNSName, "localhost"}]),
      self_signed_elsewhere => self_signed(Dir, "self_signed_elsewhere", true,
                                          [{dNSName, "elsewhere.example"}])}.

%% A self-signed certificate's file and its key's, the certificate naming
%% AltNames, a CA where Ca is true and an end entity otherwise.
self_signed(Dir, Name, Ca, AltNames) ->
    Names = #'Extension'{extnID = ?'id-ce-subjectAltName', critical = false,
                         extnValue = AltNames},
    Constraints = #'Extension'{extnID = ?'id-ce-basicConstraints', critical = true,
                               extnValue = #'BasicConstraints'{cA = Ca}},
    #{cert := Certificate, key := Key} =
        public_key:pkix_test_root_cert(Name, [{extensions, [Names, Constraints]} | key_options()]),
    {pem(Dir, Name ++ ".pem", [Certificate]),
     pem_entries(Dir, Name ++ ".key", [public_key:pem_entry_encode(element(1, Key), Key)])}.

%% A server's certificate file, its intermediate after it, and its key's
%% file, its certificate naming AltNames; or, given no intermediates, its
%% certificate alone, which Root signed. The host's test data gives Root
%% among the chain's authorities, which the far end does not send.
server(Dir, Name, Root, AltNames) ->
    server(Dir, Name, Root, [key_options()], AltNames).

server(Dir, Name, Root, Intermediates, AltNames) ->
    Names = #'Extension'{extnID = ?'id-ce-subjectAltName', critical = false,
                         extnValue = AltNames},
    Configuration = public_key:pkix_test_data(#{root => Root,
                                                intermediates => Intermediates,
                                                peer => [{extensions, [Names]}
                                                         | key_options()]}),
    Certificate = proplists:get_value(cert, Configuration),
    {KeyType, Key} = proplists:get_value(key, Configuration),
    Chain = [Der || Der <- proplists:get_value(cacerts, Configuration),
                    not public_key:pkix_is_self_signed(Der)],
    {pem(Dir, Name ++ ".pem", [Certificate | Chain]),
     pem_entries(Dir, Name ++ ".key", [{KeyType, Key, not_encrypted}])}.

%% Keys and signatures every TLS version the host speaks takes.
key_options() ->
    [{digest, sha256}, {key, {namedCurve, secp256r1}}].

%% Report Appendix E.18: two self-signed certificates of each kind of key a
%% test pairs, EC, RSA and Ed25519, in that order, each a file of its own
%% beside its key's, made by the host's test data, the key in PKCS #8 as
%% openssl writes one: `{Kind, [{Certificate, Key}, {Certificate, Key}]}`.
pairs() ->
    Dir = ern_helpers:tmp("ern_tcp_pairs_"),
    [{Kind, [pair(Dir, atom_to_list(Kind) ++ "_" ++ integer_to_list(N), Generated)
             || N <- [1, 2]]}
     || {Kind, Generated} <- [{ec, {namedCurve, secp256r1}}, {rsa, {rsa, 2048, 65537}},
                              {ed25519, {namedCurve, ed25519}}]].

pair(Dir, Name, Generated) ->
    #{cert := Certificate, key := Key} =
        public_key:pkix_test_root_cert(Name, [{digest, sha256}, {key, Generated}]),
    {pem(Dir, Name ++ ".pem", [Certificate]),
     pem_entries(Dir, Name ++ ".key", [public_key:pem_entry_encode('PrivateKeyInfo', Key)])}.

%% Report Appendix E.18: a server's certificate file with the intermediate
%% that signed it after it, `chain`, and its key's, `key`; and the
%% intermediate's certificate, a file of its own, and its key's,
%% `intermediate` and `intermediate_key`; made by the host's test data.
chain() ->
    Dir = ern_helpers:tmp("ern_tcp_chain_"),
    IntermediateKey = public_key:generate_key({namedCurve, secp256r1}),
    Root = public_key:pkix_test_root_cert("Ernest chain authority", key_options()),
    Configuration = public_key:pkix_test_data(#{root => Root,
                                                intermediates => [[{digest, sha256},
                                                                   {key, IntermediateKey}]],
                                                peer => key_options()}),
    {KeyType, Key} = proplists:get_value(key, Configuration),
    [Intermediate] = [Der || Der <- proplists:get_value(cacerts, Configuration),
                             not public_key:pkix_is_self_signed(Der)],
    #{chain => pem(Dir, "chain.pem", [proplists:get_value(cert, Configuration), Intermediate]),
      key => pem_entries(Dir, "chain.key", [{KeyType, Key, not_encrypted}]),
      intermediate => pem(Dir, "intermediate.pem", [Intermediate]),
      intermediate_key => pem_entries(Dir, "intermediate.key",
                                      [public_key:pem_entry_encode('PrivateKeyInfo',
                                                                   IntermediateKey)])}.

pem(Dir, Name, Certificates) ->
    pem_entries(Dir, Name, [{'Certificate', Der, not_encrypted} || Der <- Certificates]).

pem_entries(Dir, Name, Entries) ->
    File = filename:join(Dir, Name),
    ok = file:write_file(File, public_key:pem_encode(Entries)),
    File.

%% A run of the program Main whose host reports no notice, the alerts of
%% its ssl among them, which a handshake that fails makes, as `ern run`
%% reports none (ern_cli's quiet_signals/0).
quietly(EntryPoint) ->
    quiet_host(fun() -> ern_rt:run_main(EntryPoint, <<"main">>, ern_helpers:quiet()) end).

quiet_host(Work) ->
    {ok, #{level := Level}} = logger:get_handler_config(default),
    ok = logger:set_handler_config(default, level, warning),
    try
        Work()
    after
        logger:set_handler_config(default, level, Level)
    end.

listen_tls(Port, {Certificate, Key}) ->
    Owner = self(),
    ern_rt:call_forever(ern_rt:system_process(tcp),
                        fun(Reply) ->
                            {'ListenTls', <<"127.0.0.1">>, Port, path(Certificate), path(Key),
                             Owner, Reply}
                        end).

connect_tls(Host, Port, Verification, Ms) ->
    %% report Appendix E.18: the caller owns the socket
    Owner = self(),
    ern_rt:call_forever(ern_rt:system_process(tcp),
                        fun(Reply) ->
                            {'ConnectTls', Host, Port, Verification, Ms, Owner, Reply}
                        end).

verified(File) ->
    {'Verified', path(File)}.

path(File) ->
    {'Path', unicode:characters_to_binary(File)}.

listen(Port) ->
    listen(<<"127.0.0.1">>, Port).

listen(Host, Port) ->
    %% report §6.9, Appendix E.18: the caller owns the listener
    Owner = self(),
    ern_rt:call_forever(ern_rt:system_process(tcp), fun(Reply) ->
                                                        {'Listen', Host, Port, Owner, Reply}
                                                    end).

connect(Port, Ms) ->
    connect(<<"127.0.0.1">>, Port, Ms).

connect(Host, Port, Ms) ->
    %% report Appendix E.18: the caller owns the socket
    Owner = self(),
    ern_rt:call_forever(ern_rt:system_process(tcp), fun(Reply) ->
                                                        {'Connect', Host, Port, Ms, Owner, Reply}
                                                    end).

%% Report Appendix E.18: Tcp's functions over a listener or a socket, as a
%% program calls them, each answering `Left(Closed)` where the listener or
%% the socket has ended; each is found in the library the run has loaded,
%% so that a caller seen waiting waits in its call (ern_named:loaded/2).
port(Listener) ->
    (ern_named:loaded('ern@tcp', port))(Listener).

accept(Listener, Ms) ->
    (ern_named:loaded('ern@tcp', accept))(Listener, Ms).

%% Report Appendix E.18: `Tcp.closeListener`, the call that answers once the
%% listener has ended.
close_listener(Listener) ->
    ern_rt:call_until_ended(Listener, fun(Reply) -> {'CloseListener', Reply} end).

%% A close of Listener under way, its caller a process of the run's that
%% waits in its call, the request in the listener's mailbox.
close_sent(Listener) ->
    Closer = ern_rt:spawn(fun() -> close_listener(Listener) end, <<"closer">>),
    ok = ern_waits:calling(ern_rt:process_of(Closer)).

%% Report Appendix E.18: `Tcp.close` itself, which answers once the socket
%% has ended, and once its closer has ended where it made one.
close(Socket) ->
    (ern_named:function('ern@tcp', close))(Socket).

%% A close of Socket under way, as close_sent/1's of a listener, for a test
%% whose own process goes on while the close waits.
socket_close_sent(Socket) ->
    Closing = ern_rt:spawn(fun() -> close(Socket) end, <<"closing">>),
    ok = ern_waits:calling(ern_rt:process_of(Closing)).

write(Socket, Bytes) ->
    write(Socket, Bytes, 60000).

write(Socket, Bytes, Ms) ->
    (ern_named:loaded('ern@tcp', write))(Socket, Bytes, Ms).

read(Socket, Ms) ->
    (ern_named:loaded('ern@tcp', read))(Socket, Ms).

%% Report Appendix E.18: an accept and a read without a time,
%% `Tcp.acceptForever` and `Tcp.readForever` themselves.
accept_forever(Listener) ->
    (ern_named:loaded('ern@tcp', acceptForever))(Listener).

read_forever(Socket) ->
    (ern_named:loaded('ern@tcp', readForever))(Socket).

%% Report Appendix E.18: a line read with a time and without,
%% `Tcp.readLine` and `Tcp.readLineForever` themselves.
read_line(Socket, Limit, Ms) ->
    (ern_named:loaded('ern@tcp', readLine))(Socket, Limit, Ms).

read_line_forever(Socket, Limit) ->
    (ern_named:loaded('ern@tcp', readLineForever))(Socket, Limit).

remote(Socket) ->
    (ern_named:loaded('ern@tcp', remote))(Socket).

local(Socket) ->
    (ern_named:loaded('ern@tcp', local))(Socket).
