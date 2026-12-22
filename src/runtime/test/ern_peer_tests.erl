%% Report §8.7, Appendix E.27, E.22, G.7: what a node's gateway does with a
%% spawn's answer and a spawn from a peer, a supervisor's child on another
%% node, and a proxy's finds, each where a run of real nodes
%% cannot show it whenever it runs. Real nodes are test/ern_nodes_tests.erl's.
%% Regression tests, written after the code, the spawn by identity's among
%% them; the proxy's was written before.
-module(ern_peer_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("checker/include/ern_canonical.hrl").
-include_lib("emitter/include/ern_unit.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%% Report §12.6: the milliseconds a spawn's or a compute's frame says its
%% sender waits, here a stand-in's; eunit's time for one test, which no
%% test here outlasts.
-define(MS, 5000).

%% report Appendix E.27: a spawn's answer goes to the process that waits for
%% it, and one that comes after the spawner stopped waiting ends the process
%% it names
answer_test() ->
    ok = ern_peer:tables(),
    Started = spawn(fun() -> receive after infinity -> ok end end),
    try
        Ref = make_ref(),
        true = ets:insert(ern_spawns, written(node(), Ref, self())),
        ok = ern_peer:frame(self(), {answer, Ref, {spawned, Started}}),
        ?assertEqual({Ref, {spawned, Started}}, receive {Ref, _} = Got -> Got end),
        ?assertEqual([], ets:lookup(ern_spawns, {node(), Ref})),
        Late = spawn(fun() -> receive after infinity -> ok end end),
        MonitorRef = erlang:monitor(process, Late),
        ok = ern_peer:frame(self(), {answer, make_ref(), {spawned, Late}}),
        ?assertEqual({ern, killed}, receive {'DOWN', MonitorRef, process, Late, Why} -> Why end)
    after
        exit(Started, kill),
        untabled()
    end.

%% report §8.7, Appendix E.27: the answer for a spawner that died while it
%% waited ends the process it names, and its row goes; a peer's loss lets go
%% of every row of that peer, its living waiter answered Unreachable and a
%% dead one's row gone, and of no other peer's. A regression test: the
%% answer went to the dead spawner, the process on the peer running on
%% unowned, and a row whose answer never came was kept for good
dead_spawner_test() ->
    ok = ern_peer:tables(),
    try
        Dead = spawn(fun() -> ok end),
        DeadRef = erlang:monitor(process, Dead),
        receive {'DOWN', DeadRef, process, Dead, _} -> ok end,
        Ref = make_ref(),
        true = ets:insert(ern_spawns, written(node(), Ref, Dead)),
        Started = spawn(fun() -> receive after infinity -> ok end end),
        MonitorRef = erlang:monitor(process, Started),
        ok = ern_peer:frame(self(), {answer, Ref, {spawned, Started}}),
        ?assertEqual({ern, killed}, receive {'DOWN', MonitorRef, process, Started, Why} -> Why end),
        ?assertEqual([], ets:tab2list(ern_spawns)),
        Lost = 'lost@node.ernest',
        [Living, Gone, Other] = [make_ref() || _ <- [1, 2, 3]],
        OtherRow = written('other@node.ernest', Other, self()),
        true = ets:insert(ern_spawns, [written(Lost, Living, self()), written(Lost, Gone, Dead),
                                       OtherRow]),
        ok = ern_peer:lost(Lost, erlang:unique_integer([monotonic])),
        ?assertEqual({Living, {failed, 'Unreachable'}}, receive {Living, _} = Got -> Got end),
        ?assertEqual([OtherRow], ets:tab2list(ern_spawns))
    after
        untabled()
    end.

%% report §8.7: a loss lets go of the spawns that waited on the peer when
%% the gateway learned of it, and of none written after, a spawn whose wait
%% began on the connection opened again: its answer, which the worker reads
%% after the loss, goes to its waiter, and its process runs on. A
%% regression test, written after the code: the loss took every row of the
%% peer, so a spawn made after the reconnection was answered Unreachable,
%% and its process ended as its answer arrived
spawn_after_a_loss_test() ->
    ok = ern_peer:tables(),
    Started = spawn(fun() -> receive after infinity -> ok end end),
    try
        [Before, After] = [make_ref(), make_ref()],
        true = ets:insert(ern_spawns, written(node(), Before, self())),
        Loss = erlang:unique_integer([monotonic]),
        true = ets:insert(ern_spawns, written(node(), After, self())),
        ok = ern_peer:lost(node(), Loss),
        ?assertEqual({Before, {failed, 'Unreachable'}}, receive {Before, _} = Got -> Got end),
        ok = ern_peer:frame(self(), {answer, After, {spawned, Started}}),
        ?assertEqual({After, {spawned, Started}}, receive {After, _} = Answer -> Answer end),
        ?assertEqual([], ets:tab2list(ern_spawns)),
        ?assert(erlang:is_process_alive(Started))
    after
        exit(Started, kill),
        untabled()
    end.

%% A spawn's row in the gateway's table, as the spawn writes it now: the
%% peer's node, the spawn's reference, the waiting process and the row's
%% place in the order of the node's moments.
written(Node, Ref, Waiting) ->
    {{Node, Ref}, Waiting, erlang:unique_integer([monotonic])}.

%% The node's peers, {Name, Node} in the configuration's order, listed for
%% Test, and the tables held, as the carrier lists them and the gateway
%% holds them; none listed after it.
listing(Peers, Test) ->
    ok = ern_peer:configure(Peers, #{}),
    ok = ern_peer:tables(),
    try
        Test()
    after
        untabled(),
        ok = ern_peer:configure([], #{})
    end.

%% The gateway's tables, which ern_peer:tables/0 made, gone.
untabled() ->
    ets:delete(ern_spawns),
    ets:delete(ern_utilizations).

%% A peer's utilization as its telling, Age ms ago, the peer telling every
%% Interval ms, would have left it.
told(Node, Utilization, Age, Interval) ->
    At = erlang:monotonic_time(millisecond) - Age,
    true = ets:insert(ern_utilizations, {Node, Utilization, At, Interval}).

%% The nodes Count picks named, each once, in order.
picks(Count) ->
    lists:usort([Node || _ <- lists:seq(1, Count), {picked, Node, _} <- [ern_peer:pick()]]).

%% report Appendix E.27: a node that lists no peer holds no
%% utilization and picks none, `NotListed`; one whose peers it has not
%% heard from holds none and picks none, `Unreachable`; a telling held is
%% answered by `utilizations`, the peer's name, its utilization and its
%% age, and picked, a later telling in its place, and a loss drops it. A
%% regression test, written after the code
utilizations_test() ->
    listing([], fun() ->
                    ?assertEqual('NotListed', ern_peer:pick()),
                    ?assertEqual([], ern_peer:utilizations())
                end),
    listing([{<<"a">>, 'a@node.ernest'}, {<<"b">>, 'b@node.ernest'}],
            fun() ->
                ?assertEqual('Unreachable', ern_peer:pick()),
                ?assertEqual([], ern_peer:utilizations()),
                ok = ern_peer:hold_utilization('b@node.ernest', 0.75, 5000),
                ?assertMatch([{<<"b">>, 0.75, Age}] when Age >= 0, ern_peer:utilizations()),
                ?assertEqual({picked, 'b@node.ernest', <<"b">>}, ern_peer:pick()),
                ok = ern_peer:hold_utilization('b@node.ernest', 0.25, 5000),
                ?assertMatch([{<<"b">>, 0.25, _}], ern_peer:utilizations()),
                ok = ern_peer:drop_utilization('b@node.ernest'),
                ?assertEqual([], ern_peer:utilizations()),
                ?assertEqual('Unreachable', ern_peer:pick())
            end).

%% report Appendix E.27, §8.7: the process that asked holds a utilization's
%% answer as the gateway holds a telling, in the gateway's table, and drops
%% it again where the peer's connection is gone by then, so that an answer
%% held after the gateway dropped the peer's row at its loss leaves no row:
%% here the peer is no node this host is connected to. Written before the
%% code; a table that takes no other process's row fails it too
answer_dropped_without_a_connection_test() ->
    listing([{<<"b">>, 'b@node.ernest'}],
            fun() ->
                Hold = fun() -> ok = ern_peer:hold_answer('b@node.ernest', 0.75, 5000) end,
                {Asker, MonitorRef} = spawn_monitor(Hold),
                ?assertEqual(normal, receive {'DOWN', MonitorRef, process, Asker, ExitReason} ->
                                             ExitReason
                                     end),
                ?assertEqual([], ern_peer:utilizations()),
                ?assertEqual('Unreachable', ern_peer:pick())
            end).

%% report Appendix E.27, §12.6: an asked peer's answer is held only where
%% it passes the check a telling passes, a Float of 0.0 or above beside an
%% Integer interval of 1 or more, which `Peer.utilization` answers held:
%% an answer below 0.0, one whose interval is no Integer, one of 0, and
%% a Float alone are answered as they are and not held. A hold is seen by
%% the host's trace of the asking process's call that writes the row
%% (ern_peer:hold_utilization/3), since the peer is no node this host is
%% connected to, whose row a hold drops again. Written with the fix,
%% without which each pair with a Float was held
answer_held_where_a_telling_would_be_test() ->
    Node = 'b@node.ernest',
    listing([{<<"b">>, Node}],
            fun() ->
                ?assertEqual([{{'Right', 0.5}, true}, {{'Right', -2.0}, false},
                              {{'Right', 0.5}, false}, {{'Right', 0.5}, false},
                              {{'Right', 0.5}, false}],
                             [answered(Node, Answer)
                              || Answer <- [{0.5, 5000}, {-2.0, 5000}, {0.5, foo}, {0.5, 0},
                                            0.5]])
            end).

%% What `Peer.utilization` answers for Answer from Node's gateway, in a
%% process of its own, and whether the process held it.
answered(Node, Answer) ->
    MFA = {ern_peer, hold_utilization, 3},
    1 = erlang:trace_pattern(MFA, true, [local]),
    Self = self(),
    try
        {Asker, MonitorRef} =
            spawn_monitor(fun() ->
                              receive go -> ok end,
                              Self ! {answered, ern_peer:utilization_answered(Node, Answer)}
                          end),
        1 = erlang:trace(Asker, true, [call]),
        Asker ! go,
        normal = receive {'DOWN', MonitorRef, process, Asker, ExitReason} -> ExitReason end,
        Answered = receive {answered, Got} -> Got end,
        Held = receive {trace, Asker, call, {ern_peer, hold_utilization, _}} -> true
               after 0 -> false
               end,
        {Answered, Held}
    after
        erlang:trace_pattern(MFA, false, [local])
    end.

%% report Appendix E.27: the pick's rules over the utilizations a node
%% holds, the configuration's order a, b, c, d, e. A single usable peer is
%% taken as it is, however busy. A utilization older than two of its
%% teller's intervals is not used, and `utilizations` answers it as it is,
%% with its age, while one as old from a peer that tells seldom enough is
%% used.
%%
%% Of two peers the less busy is taken at every draw, and of two equally
%% busy the first drawn, so that each is taken across draws. The draw among
%% more than two stays within the usable ones, never takes the busiest,
%% which is no less busy than any it is drawn with, and takes each other
%% one, two being drawn at random; and of five equally busy each is taken,
%% the last in the configuration's order among them. A regression test,
%% written after the code; the first drawn's two assertions before its
%% change, which they failed. That the draw is uniform is the host's
%% generator's, and is not measured
pick_test() ->
    [A, B, C, D, E] = Nodes = ['a@node.ernest', 'b@node.ernest', 'c@node.ernest',
                               'd@node.ernest', 'e@node.ernest'],
    Peers = lists:zip([<<"a">>, <<"b">>, <<"c">>, <<"d">>, <<"e">>], Nodes),
    Interval = 1000,
    Old = 2 * Interval + 1000,
    listing(Peers,
            fun() ->
                told(C, 0.9, 0, Interval),
                ?assertEqual([C], picks(50)),
                %% older than two of its teller's intervals, and less busy:
                %% not used
                told(B, 0.1, Old, Interval),
                ?assertEqual([C], picks(50)),
                ?assertMatch([{<<"b">>, 0.1, Age}, {<<"c">>, 0.9, _}] when Age > 2 * Interval,
                             ern_peer:utilizations()),
                %% as old, its teller telling seldom: used, and less busy
                told(B, 0.1, Old, Old),
                ?assertEqual([B], picks(50)),
                told(B, 0.1, Old, Interval),
                %% a less busy peer is taken at every draw
                told(D, 0.1, 0, Interval),
                ?assertEqual([D], picks(50)),
                %% two equally busy: the first drawn, each across draws
                told(C, 0.1, 0, Interval),
                ?assertEqual([C, D], picks(50)),
                %% more than two: within the usable ones, never the busiest,
                %% a not heard from and b too old
                told(C, 0.9, 0, Interval),
                told(E, 0.5, 0, Interval),
                ?assertEqual([D, E], picks(300)),
                ?assertNot(lists:member(A, picks(300))),
                %% every one equally busy: each taken, e, listed last, too
                [told(Node, 0.0, 0, Interval) || Node <- Nodes],
                ?assertEqual(Nodes, picks(300))
            end).

%% report Appendix E.27, §7.4: `Peer.setUtilization` sets the
%% utilization the node tells and answers, at or above 0.0, 1.0 and work
%% waiting above it among them, a later one in its place; a number below
%% 0.0 faults the caller and sets nothing. The launch's table, which a
%% launch makes, stands in for one here. A regression test, written after
%% the code, and for the numbers above 1.0 once they were found refused
set_utilization_test() ->
    undefined = ets:whereis(ern_launch),
    ern_launch = ets:new(ern_launch, [named_table, public]),
    try
        ?assertEqual(none, ern_rt:program_utilization()),
        [begin
             ?assertEqual('Unit', ern_peer:set_utilization(Utilization)),
             ?assertEqual(Utilization, ern_rt:program_utilization())
         end || Utilization <- [0.0, 1.0, 1.5, 0.25]],
        [?assertThrow({ern, fault, <<"a utilization is 0.0 or above">>},
                      ern_peer:set_utilization(Utilization))
         || Utilization <- [-0.25, -1.0e-9]],
        ?assertEqual(0.25, ern_rt:program_utilization())
    after
        ets:delete(ern_launch)
    end,
    %% no launch in progress: none set, and the node tells nothing
    %% (ern_gateway's told/1)
    ?assertEqual(none, ern_rt:program_utilization()).

%% report §12.6: a frame whose fields are not those of its kind is one the
%% gateway cannot read: an answer that names no spawn's outcome, a
%% `NotLoaded` without its text or with text that is not UTF-8 (§8.7,
%% Appendix E.1), or a process of another node than the peer's, a find
%% whose name is no text,
%% a message to an adapted address another node made, and a telling whose
%% utilization is no float of 0.0 or more or whose interval is no whole
%% number of at least 1, which the gateway does not hold. A regression
%% test: each frame was read by its tag alone, and one that raised killed
%% the gateway's worker, every later frame from the peer lost; the
%% tellings' cases written after the code
faulty_fields_test() ->
    ok = ern_peer:tables(),
    try
        Elsewhere = ern_helpers:far_process(),
        ElsewhereRef = binary_to_term(<<131, 90, 1:16, 119, 13, "other@node.er", 1:32, 1:32>>),
        Here = self(),
        Wrap = fun(Message) -> Message end,
        [?assertEqual(unreadable, ern_peer:frame(self(), Body))
         || Body <- [{answer, make_ref(), garbage}, {answer, make_ref(), {failed, 'Other'}},
                     {answer, make_ref(), {failed, 'NotLoaded'}},
                     {answer, make_ref(), {failed, {'NotLoaded', <<255>>}}},
                     {answer, make_ref(), {spawned, Elsewhere}}, {answer, nothing, {spawned, Here}},
                     {find, 1, <<"Int">>, make_ref()},
                     %% a find or a compute whose alias is another node's
                     {find, <<"k">>, <<"Int">>, ElsewhereRef},
                     {compute, ElsewhereRef, {function, <<0:256>>}, <<"s">>, ?MS},
                     {adapted, {adapted, Wrap, Here, Elsewhere, make_ref()}, 1},
                     {adapted, not_an_address, 1},
                     {spawn, make_ref(), not_a_function, <<"s">>, false, ?MS},
                     {spawn, make_ref(), {function, <<"short">>}, <<"s">>, false, ?MS},
                     {spawn, make_ref(), {lambda, <<0:256>>, 0, []}, <<"s">>, false, ?MS},
                     {spawn, make_ref(), {foreign, []}, <<"s">>, false, ?MS},
                     {spawn, make_ref(), {foreign, [peer, tests]}, <<"s">>, false, ?MS},
                     {spawn, make_ref(), {restarting, 'Unlimited',
                                          {restarting, 'Unlimited', {function, <<0:256>>}}},
                      <<"s">>, false, ?MS},
                     {spawn, make_ref(), {restarting, forever, {function, <<0:256>>}}, <<"s">>,
                      false, ?MS},
                     %% a spawn whose milliseconds are not a whole number
                     {spawn, make_ref(), {function, <<0:256>>}, <<"s">>, false, 1.5},
                     %% a telling the gateway does not hold, its utilization
                     %% or its interval out of shape, which it leaves to the
                     %% worker
                     {telling, 0.5}, {telling, 0.5, 0}, {telling, 0.5, 2.5e3},
                     {telling, -0.5, 5000}, {telling, 1, 5000},
                     %% a restart whose alias is no reference, or of a node
                     %% other than the restarting process's, and an answer
                     %% whose alias is another node's
                     {restarted, nothing}, {restarted, ElsewhereRef},
                     {watchers_told, nothing}, {watchers_told, ElsewhereRef}]]
    after
        untabled()
    end.

%% report §8.7: a find or a spawn that comes while no run is in progress, as
%% between two runs of `ern test` over a directory in one host, answers
%% Unreachable, which the run's reaper, ended or never begun, cannot answer.
%% A regression test: each raised as it read a run's table that was gone,
%% which killed the gateway's worker, and then each caught any failure of
%% the host's as no run in progress
no_run_test() ->
    Unit = 'ern@peerquiet',
    Hashes = loaded(['Peerquiet'], "export fn quiet() : Unit = Unit\n"),
    true = register(ern_gateway, self()),
    try
        Alias = erlang:alias(),
        ok = ern_peer:frame(self(), {find, <<"k">>, <<0:256>>, Alias}),
        ?assertEqual({Alias, 'Unreachable'}, receive {Alias, _} = Found -> Found end),
        Ref = make_ref(),
        Quiet = {function, maps:get(['Peerquiet', quiet], Hashes)},
        ok = ern_peer:frame(self(), {spawn, Ref, Quiet, <<"M.f:1">>, false, ?MS}),
        ?assertEqual({answer, Ref, {failed, 'Unreachable'}},
                     receive {ern_frame, _, Body} -> Body end),
        %% report §6.9, §8.7: a restart told while no run holds a restart
        %% monitor is answered at once
        Restarted = make_ref(),
        ok = ern_peer:frame(self(), {restarted, Restarted}),
        ?assertEqual({watchers_told, Restarted}, receive {ern_frame, _, Told} -> Told end),
        %% the reaper of a run that has ended answers nothing
        ?assertEqual(none, ern_rt:asked_of_run({spawn, fun() -> ok end, Unit, [], <<"M.f:1">>,
                                                node()})),
        ?assertEqual(none, ern_rt:asked_of_run({offered, <<"k">>, <<0:256>>}))
    after
        unregister(ern_gateway),
        ern_helpers:unloaded(Unit)
    end.

%% report §11.2, §8.7, Appendix E.27: between two runs of `ern test` over a
%% directory, in one host, as before the first and after the last, no
%% program lives, which the gateway reads before it tells a peer how busy
%% the node is and before it answers a peer's utilization, so that it tells
%% none and answers Unreachable; in the next run one lives again, so that
%% its tellings come back (ern_gateway's told/1). That no telling goes out
%% between two runs, whose time a test cannot hold, is not covered.
%%
%% Report §8.7: none lives either once the end begins to end the program's
%% processes, though the run's reaper lives on until the end is over, and a
%% peer's question is answered then at once that the program has ended
%% (ern_rt:asked_of_run/1). A write the end waits for holds the window: a
%% process the end ends had begun a capture, whose collector writes what it
%% took back through standard output, and the end stops the reaper only
%% once the collector has ended (Appendix E.24); standard output's function
%% reads both. A regression test, written after the fix: the program was
%% read as live until the reaper ended, and the question waited for that
%% end, which the write held, so that the run did not end.
program_lives_in_each_run_test() ->
    ?assertNot(ern_rt:is_program_live()),
    Self = self(),
    Out = fun(_) ->
              IsLive = ern_rt:is_program_live(),
              Self ! {in_the_end, {IsLive, ern_rt:asked_of_run({offered, <<"k">>, <<0:256>>})}}
          end,
    Write = fun(Reply) -> {'Write', <<"taken">>, Reply} end,
    Main = fun() ->
               Self ! {live, ern_rt:is_program_live()},
               EntryProcess = erlang:self(),
               _ = ern_rt:spawn(fun() ->
                                    _ = ern_streams:capture_writes(),
                                    _ = ern_rt:call_forever(ern_rt:system_process(stdout), Write),
                                    EntryProcess ! written,
                                    receive after infinity -> ok end
                                end, <<"M.capturing:3">>),
               receive written -> ok end
           end,
    [begin
         ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, #{stdout => Out})),
         ?assertEqual({live, true}, receive {live, _} = Live -> Live end),
         ?assertEqual({false, none}, ern_waits:wait(in_the_end)),
         ?assertNot(ern_rt:is_program_live())
     end || _ <- [first, next]].

-define(REACHING,
        "let greeting : String = if true then \"hello\" else \"bye\"\n"
        "export fn speak() : Unit = Io.println(greeting)\n"
        "export fn quiet() : Unit = Unit\n"
        "export fn twice() : Unit = speak()\n"
        "foreign fn missing() : Unit = \"ern_peer_tests_absent:f/0\"\n"
        "export fn calls() : Unit = missing()\n"
        "foreign fn quoted() : Unit = \"'Elixir.ErnPeerTests.Absent':'valid?'/0\"\n"
        "export fn later(n : Int) : Either(Io.Error, Address(Never)) =\n"
        "    Peer.spawn(\"p\", fn() = { let _ = n + 1; Unit }, 100)\n").

%% report §8.7: a spawn from a peer starts a function this node holds by its
%% identity, a top-level function by its hash, a lambda by its definition's
%% hash and its position with as many captured values as its entry takes,
%% and `restarting` over one of these, where every binding its reach names
%% has its value in the run, and every module a foreign declaration of its
%% reach calls is here; a function that names no binding starts in a run
%% that never initialized its module, where a rule by module once refused
%% it.
%%
%% Otherwise the spawn answers NotLoaded(text), `text` what this node
%% lacked (§8.7, Appendix E.1), and the frame's reading answers it, which
%% the gateway says: a binding with no value,
%% which a function it calls names, and a foreign declaration's module. A
%% function it does not hold, by its hash, a lambda by its definition's
%% hash and position, `restarting` over one, and a foreign function it does
%% not have, by its name as text, whose names make no atom here, the
%% frame's reading hands to the exchange by the identity this node lacks,
%% and answers nothing itself. Nothing is initialized because a peer asked
%%
%% Report Appendix E.27: the module is written as the host writes it,
%% quoted where the host quotes an atom, `'Elixir.ErnPeerTests.Absent'`;
%% that case written with the code
spawn_by_identity_and_a_quoted_lack_test() ->
    Unit = 'ern@peerreach',
    Hashes = loaded(['Peerreach'], ?REACHING),
    [Lambda] = [{Hash, Position, Arity}
                || {_, {lambda, Hash, Position, _, Arity, _}} <- Unit:'$code'()],
    Identity = fun(Name) -> {function, maps:get(['Peerreach', Name], Hashes)} end,
    Self = self(),
    Main = fun() ->
               true = register(ern_gateway, self()),
               Spawn = fun(Spawned) ->
                           Ref = make_ref(),
                           Read = ern_peer:frame(self(), {spawn, Ref, Spawned, <<"M.f:1">>,
                                                          false, ?MS}),
                           receive {ern_frame, _, {answer, Ref, Answer}} -> {Answer, Read} end
                       end,
               {LambdaHash, Position, 1} = Lambda,
               Before = [Spawn(Identity(quiet)), Spawn(Identity(speak)), Spawn(Identity(twice)),
                         Spawn(Identity(calls)),
                         Spawn({lambda, LambdaHash, Position, [41]}),
                         Spawn({restarting, {'RestartLimit', 1, 1000}, Identity(quiet)}),
                         Spawn({foreign, [<<"Peerreach">>, <<"missing">>]}),
                         Spawn({foreign, [<<"Peerreach">>, <<"quoted">>]})],
               Wrong = ern_peer:frame(self(), {spawn, make_ref(),
                                               {lambda, LambdaHash, Position, []},
                                               <<"M.f:1">>, false, ?MS}),
               Lacking = [ern_peer:frame(self(), {spawn, make_ref(), Lacked, <<"M.f:1">>,
                                                  false, ?MS})
                          || Lacked <- [{function, <<7:256>>}, {lambda, <<8:256>>, 2, [1]},
                                        {restarting, 'Unlimited', {function, <<9:256>>}},
                                        {foreign, [<<"Peernone">>, <<"never">>]}]],
               ern_rt:init_modules([Unit]),
               After = Spawn(Identity(twice)),
               Self ! {spawned, Before, Wrong, Lacking, After}
           end,
    try
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
        {spawned, Before, Wrong, Lacking, After} =
            receive {spawned, _, _, _, _} = Got -> Got end,
        Absent = "the module ern_peer_tests_absent, which Peerreach.missing calls, is not here",
        Quoted = "the module 'Elixir.ErnPeerTests.Absent', which Peerreach.quoted calls, is not"
                 " here",
        ?assertMatch([{{spawned, _}, ok}, _, _, _, {{spawned, _}, ok}, {{spawned, _}, ok}, _, _],
                     Before),
        ?assertEqual([{{failed, {'NotLoaded', list_to_binary(Lacked)}},
                       {not_loaded, spawn, <<"M.f:1">>, Lacked}}
                      || Lacked <- ["the binding Peerreach.greeting has no value here",
                                    "the binding Peerreach.greeting has no value here",
                                    Absent, Absent, Quoted]],
                     [{Answer, {not_loaded, spawn, Site,
                                lists:flatten(io_lib:format("~ts", [Lacked]))}}
                      || {Answer, {not_loaded, spawn, Site, Lacked}}
                             <- [lists:nth(Index, Before) || Index <- [2, 3, 4, 7, 8]]]),
        ?assertError(badarg, binary_to_existing_atom(<<"Peernone">>)),
        ?assertEqual(unreadable, Wrong),
        ?assertEqual([{exchange, {function, <<7:256>>}}, {exchange, {lambda, <<8:256>>, 2}},
                      {exchange, {function, <<9:256>>}},
                      {exchange, {foreign, [<<"Peernone">>, <<"never">>]}}], Lacking),
        ?assertMatch({{spawned, _}, ok}, After)
    after
        ern_helpers:unloaded(Unit)
    end.

%% report Appendix E.27, §8.7: a module whose file this node's load path
%% holds and its host refuses to load is lacked as here and refused, named
%% as the host writes it, quoted where the host quotes an atom; the host's
%% report of the file is taken here, so that this host writes none.
%% Written with the code
refused_quoted_module_test() ->
    ern_helpers:tmp("ern_refused_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "Ern.PeerRefused.beam"), <<"not a beam file">>),
        true = code:add_patha(Dir),
        ok = logger:add_primary_filter(?MODULE, {fun refused_taken/2, self()}),
        Scheme = {scheme, [], {arrow, [], none, {applied, {named, ['Unit']}, []}}, []},
        Declaration = #foreign_function{qualified_name = [<<"Peerrefused">>, <<"valid">>],
                                        scheme = Scheme, host_module = <<"Ern.PeerRefused">>,
                                        host_function = <<"valid?">>},
        try
            ?assertEqual(<<"the module 'Ern.PeerRefused', which Peerrefused.valid calls, is here"
                           " and the host refused it">>,
                         iolist_to_binary(ern_peer:foreign_lacked(Declaration))),
            ?assertEqual("Error loading module 'Ern.PeerRefused':\n  corrupt file header\n",
                         receive {refused, Report} -> string:find(Report, "Error loading") end)
        after
            ok = logger:remove_primary_filter(?MODULE),
            code:del_path(Dir)
        end
    end).

%% The host's report of a load it refused, sent to Test as text and no
%% further.
refused_taken(#{msg := {"~s~n", ["beam/beam_load.c(" ++ _ = Report]}}, Test) ->
    Test ! {refused, Report},
    stop;
refused_taken(_, _) ->
    ignore.

-define(HELD,
        "export type Ask = Ask(Reply(Either(Io.Error, Int)))\n"
        "export fn dropping(peer : String) : Unit receiving Ask = receive {\n"
        "    Ask(reply) -> {\n"
        "        let _ = Peer.spawn(peer, fn() = answer(reply, Right(1)), 1000);\n"
        "        dropping(peer)\n"
        "    }\n"
        "}\n"
        "export type Watched = Request(Ask) | Ended(Down)\n"
        "export fn answering(peer : String) : Unit receiving Watched = receive {\n"
        "    Request(ask) -> {\n"
        "        let spawned = Peer.spawnMonitored(peer, fn() =\n"
        "                                              match ask {\n"
        "                                                  Ask(reply) -> answer(reply, Right(2))\n"
        "                                              },\n"
        "                                          fn(down) = Ended(down), 1000);\n"
        "        match spawned {\n"
        "            Left(failure) -> match ask { Ask(reply) -> answer(reply, Left(failure)) }\n"
        "          | Right(_) -> Unit\n"
        "        };\n"
        "        answering(peer)\n"
        "    }\n"
        "  | Ended(_) -> answering(peer)\n"
        "}\n").

%% report §6.6, §8.7, Appendix E.27: a reply a function spawned on a peer
%% captured crosses as any value does, and the spawner keeps its copy, so a
%% spawn that fails ends no call: the caller waits as on any reply no
%% process has answered. `Address.call` answers None at its deadline,
%% `Address.callForever` waits while the spawner lives and ends as its death
%% ends it, and a spawner that answers through its copy gives the caller the
%% failure; a reply captured alone and one inside a captured value, through
%% Peer.spawn and Peer.spawnMonitored. Here the spawn names no peer,
%% NotListed, on a node started without `--config-dir`. A regression test,
%% written after the code; a spawn that fails on a node started with it, and
%% an answer from another node, are the nodes' (test/ern_nodes_tests.erl)
failed_spawn_ends_no_call_test() ->
    Unit = 'ern@peerheld',
    _ = loaded(['Peerheld'], ?HELD),
    Self = self(),
    %% the call's time: an answer that does not come is an absence, which
    %% only a time shows, and any time shows it; the spawn's failure comes
    %% at once, so that a call it ended would answer before the time
    Time = 100,
    Main = fun() ->
               DroppingFunction = ern_named:function(Unit, dropping),
               AnsweringFunction = ern_named:function(Unit, answering),
               Dropping = ern_rt:spawn(fun() -> DroppingFunction(<<"nobody">>) end, <<"M.f:1">>),
               Answering = ern_rt:spawn(fun() -> AnsweringFunction(<<"nobody">>) end,
                                        <<"M.f:2">>),
               Ask = fun(Reply) -> {'Ask', Reply} end,
               Before = erlang:monotonic_time(millisecond),
               Called = ern_rt:call(Dropping, Ask, Time),
               TimeRanOut = erlang:monotonic_time(millisecond) - Before >= Time,
               %% the waits below count as timed, so that they are no
               %% deadlock (§8.6): until the server has taken the first
               %% ask and waits again, until its spawn for a second
               %% caller's ask has failed, and for that caller's end once
               %% the server is killed
               ern_rt:timed(),
               ok = ern_waits:until(Dropping,
                                    fun(Status) ->
                                        Status =:= waiting
                                            andalso erlang:process_info(Dropping, message_queue_len)
                                                        =:= {message_queue_len, 0}
                                    end),
               Caller = self(),
               Forever = fun() ->
                             Caller ! {forever, try ern_rt:call_forever(Dropping, Ask)
                                                catch throw:{ern, #fault{cause = Cause}} ->
                                                    {faulted, Cause}
                                                end}
                         end,
               ok = ern_waits:returned(Dropping, {ern_peer, spawn, ['_', '_', '_', '_']},
                                       fun() -> ern_rt:spawn(Forever, <<"M.f:3">>) end),
               ern_rt:kill(Dropping),
               Ended = receive {forever, Faulted} -> Faulted end,
               ern_rt:untimed(),
               Answered = ern_rt:call(Answering, fun(Reply) -> {'Request', {'Ask', Reply}} end,
                                      600000),
               Self ! {ended, Called, TimeRanOut, Ended, Answered, ets:tab2list(ern_callees)},
               ern_rt:kill(Answering)
           end,
    try
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
        ?assertEqual({ended, 'None', true, {faulted, <<"callee was killed">>},
                      {'Some', {'Left', 'NotListed'}}, []},
                     receive {ended, _, _, _, _, _} = Got -> Got end)
    after
        ern_helpers:unloaded(Unit)
    end.

-define(COMPUTED,
        "let greeting : String = if true then \"hello\" else \"bye\"\n"
        "export fn answer() : Int = 42\n"
        "export fn divided() : Int = 1 / List.size([])\n"
        "export fn waits() : Int receiving Int = receive { n -> n }\n"
        "export fn greet() : String = greeting\n").

%% report §8.7, §12.6, §11.2, Appendix E.21, E.27: a compute from a peer,
%% its frame noted as the gateway notes it, runs the function in a process
%% of its own, as a spawn would start it, and answers through the caller's
%% alias: the value; a fault in it, its cause and its trace, which this node
%% reports nothing of; NotLoaded(text) where a binding its reach names has
%% no value here, `text` what this node lacked, which the gateway says of
%% the compute; and a process that ends before it answers its Reason.
%%
%% The call's second note kills the process where it still runs, which then
%% tells no one, and one that came before the process could start leaves it
%% never run, the compute answered Unreachable, which its caller, no longer
%% waiting, drops. A regression test, written after the code; Appendix
%% E.21: the trace that crosses names the definition's frame by its name
%% and its line, a regression test written after the code, where a
%% division's was empty
computed_here_test() ->
    Unit = 'ern@peercomputed',
    Hashes = loaded(['Peercomputed'], ?COMPUTED),
    Identity = fun(Name) -> {function, maps:get(['Peercomputed', Name], Hashes)} end,
    Self = self(),
    Main = fun() ->
               true = register(ern_gateway, self()),
               Compute = fun(Name, Before) ->
                             Alias = erlang:alias([reply]),
                             ok = ern_rt:note_compute(self(), Alias),
                             Before(Alias),
                             Read = ern_peer:frame(self(), {compute, Alias, Identity(Name),
                                                            <<"M.f:1">>, ?MS}),
                             {Read, Alias}
                         end,
               Plain = fun(_) -> ok end,
               Answer = fun(Alias) ->
                            receive
                                {Alias, _, _} = Answered -> Answered;
                                {Alias, _, _, _} = Answered -> Answered
                            end
                        end,
               Running = fun(Alias) ->
                             [{_, Pid, _}] = ets:lookup(ern_notes, {node(), Alias}),
                             Pid
                         end,
               {ok, Valued} = Compute(answer, Plain),
               {ok, Divided} = Compute(divided, Plain),
               {NotLoaded, Greeted} = Compute(greet, Plain),
               {ok, Over} = Compute(waits, fun ern_rt:drop_note/1),
               {ok, Killed} = Compute(waits, Plain),
               KilledPid = Running(Killed),
               exit(KilledPid, {ern, killed}),
               {ok, Late} = Compute(waits, Plain),
               LatePid = Running(Late),
               MonitorRef = erlang:monitor(process, LatePid),
               Reaper = ern_rt:launch_reaper(),
               ok = ern_waits:returned(Reaper, {ern_rt, drop_callee_notes, [LatePid, '_']},
                                       fun() -> ern_rt:drop_note(Late) end),
               LateEnd = receive {'DOWN', MonitorRef, process, LatePid, Why} -> Why end,
               Told = receive {Late, _, _} = Message -> Message after 0 -> none end,
               Self ! {computed, [Answer(Valued), Answer(Divided), Answer(Greeted), Answer(Over),
                                  Answer(Killed)],
                       NotLoaded, LateEnd, Told}
           end,
    try
        %% report §8.6: a node with a carrier detects no deadlock, and a
        %% compute comes to none other
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>,
                                         ern_helpers:quiet(#{faults => ern_helpers:reporter(),
                                                             carrier => fun() -> ok end}))),
        {computed, Answers, NotLoaded, LateEnd, Told} =
            receive {computed, _, _, _, _} = Got -> Got end,
        ?assertMatch([{_, computed, 42},
                      {_, faulted, #fault{cause = <<"division by zero">>,
                                          trace = <<"erlang:'div'/2\nPeercomputed.divided:3\n",
                                                    _/binary>>}},
                      {_, failed, {'NotLoaded', <<"the binding Peercomputed.greeting has no"
                                                  " value here">>}},
                      {_, failed, 'Unreachable'}, {_, ended, 'Killed'}], Answers),
        {not_loaded, compute, <<"M.f:1">>, Lacked} = NotLoaded,
        ?assertEqual("the binding Peercomputed.greeting has no value here",
                     lists:flatten(io_lib:format("~ts", [Lacked]))),
        ?assertEqual({ern, killed}, LateEnd),
        ?assertEqual(none, Told),
        ?assertEqual([], ern_helpers:reported())
    after
        ern_helpers:unloaded(Unit)
    end.

-define(RESTARTED,
        "type Start = First | AfterFault | Asked\n"
        "foreign fn cause() : Start = \"ern_rt:start_cause/0\"\n"
        "export fn flaky() : Int = match cause() { First -> fault(\"first\")"
        " | _ -> 42 }\n"
        "export fn divided() : Int = 1 / List.size([])\n").

%% report §8.7, §6.9: a compute whose function is `restarting` over one: a
%% restart does not end the compute, the fault it restarts is this node's,
%% reported here as a restarted fault, and the caller is answered by the run
%% that answers; the fault past the limit is carried to the caller, and
%% reported nowhere here. A regression test, written after the code
computed_restarting_test() ->
    Unit = 'ern@peerrestarted',
    Hashes = loaded(['Peerrestarted'], ?RESTARTED),
    Identity = fun(Name) -> {function, maps:get(['Peerrestarted', Name], Hashes)} end,
    Self = self(),
    Main = fun() ->
               true = register(ern_gateway, self()),
               %% the restart asks the gateway, which this process stands in
               %% for, for the notes before it (ern_rt:fresh_run/1), and is
               %% answered as the gateway answers
               Answer = fun Answer(Alias) ->
                            receive
                                {Alias, _, _} = Answered -> Answered;
                                {Alias, _, _, _} = Answered -> Answered;
                                {new_run, Pid, MonitorRef} ->
                                    Pid ! {MonitorRef, fresh},
                                    Answer(Alias)
                            end
                        end,
               Compute = fun(Spawned) ->
                             Alias = erlang:alias([reply]),
                             ok = ern_rt:note_compute(self(), Alias),
                             ok = ern_peer:frame(self(),
                                                 {compute, Alias, Spawned, <<"M.f:1">>, ?MS}),
                             Answer(Alias)
                         end,
               Restarted = Compute({restarting, {'RestartLimit', 1, 60000}, Identity(flaky)}),
               PastLimit = Compute({restarting, {'RestartLimit', 0, 60000}, Identity(divided)}),
               Self ! {computed, Restarted, PastLimit}
           end,
    try
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>,
                                         ern_helpers:quiet(#{faults => ern_helpers:reporter(),
                                                             carrier => fun() -> ok end}))),
        ?assertMatch({computed, {_, computed, 42},
                      {_, faulted, #fault{cause = <<"division by zero">>,
                                          trace = <<"erlang:'div'/2\nPeerrestarted.divided:4\n",
                                                    _/binary>>}}},
                     receive {computed, _, _} = Got -> Got end),
        ?assertMatch({reported, {'FaultReport', _, <<"M.f:1">>, <<"first">>, true, _, _, _, _,
                                 _}},
                     receive {reported, _} = Reported -> Reported end),
        ?assertEqual([], ern_helpers:reported())
    after
        ern_helpers:unloaded(Unit)
    end.

%% report §8.7, §12.6, §6.6, §11.2, Appendix E.27: a compute's caller waits
%% as a call's caller does, on one host its peer's gateway a process that
%% records each frame: the frame names the caller's alias, through which the
%% value, a failure, `NotLoaded` with its text, a fault with the trace and
%% the callee's site that
%% crossed, which faults the caller with the cause unchanged, its trace
%% ending in the compute's site, and whose report names the callee and the
%% peer beside the cause, and the Reason of a process that ended before it
%% answered come, each letting the caller's CALL key go with no second note.
%%
%% Where the time runs out, or the caller is killed while it waits, the
%% second note follows; and where the gateway is gone the wait ends
%% Unreachable, the key gone with each. A failure or a fault that is not
%% text answers `Other`, the caller faulting with nothing that is not. A waiting caller's
%% status is Calling, limited, naming no callee, since the moment it called
%% (Appendix E.21). A regression test, written after the code, and again for
%% the carried fault's peer and site and the answer that is not text, again
%% for the peer beside the cause, and again for the waiting caller's status
compute_caller_test() ->
    Self = self(),
    Gateway = fun Gateway(Told, Answers) ->
                  receive
                      {ern_frame, From, {compute, Alias, _, _, _}} ->
                          Told ! {noted, From},
                          case Answers of
                              [Answer | Rest] ->
                                  Alias ! list_to_tuple([Alias | Answer]),
                                  Gateway(Told, Rest);
                              [] ->
                                  Gateway(Told, [])
                          end;
                      {ern_frame, From, {call_over, _}} ->
                          Told ! {over, From},
                          Gateway(Told, Answers);
                      stop ->
                          ok
                  end
              end,
    Main = fun() ->
               Told = self(),
               Recorder = spawn(fun() ->
                                    true = register(ern_gateway, self()),
                                    Told ! registered,
                                    Gateway(Told, [[computed, 7],
                                                   [failed, {'NotLoaded', <<"the binding M.limit"
                                                                           " has no value here">>}],
                                                   [ended, 'ProgramEnd'],
                                                   [failed, {'NotLoaded', <<255>>}],
                                                   [faulted, #fault{cause = 42, trace = foo}],
                                                   [faulted, #fault{cause = <<"x">>,
                                                                    trace = <<"M.f:4\n">>,
                                                                    callee = {'Faulted',
                                                                              <<"M.g:9">>},
                                                                    peer = <<"q">>,
                                                                    time = 0}]])
                                end),
               receive registered -> ok end,
               Compute = fun(Ms) ->
                             ern_rt:compute(node(), fun compute_frame/1, ern_rt:deadline(Ms),
                                            {<<"p">>, <<"M.f:1">>})
                         end,
               Answered = [Compute(600000) || _ <- lists:seq(1, 5)],
               Faulting = ern_rt:spawn_monitored(fun() -> Compute(600000) end,
                                                 fun(Down) -> Down end, <<"M.f:2">>),
               Faulted = receive {'Down', Faulting, Reason, _} -> Reason end,
               TimedOut = Compute(0),
               %% the gateway told of each frame in the order they came: a
               %% second note follows the time run out alone
               Frames = [receive {Kind, From} when Kind =:= noted; Kind =:= over -> {Kind, From} end
                         || _ <- lists:seq(1, 8)],
               Since = ern_rt:monotonic(),
               Waiting = ern_rt:spawn(fun() -> Compute(600000) end, <<"M.f:3">>),
               receive {noted, Waiting} -> ok = ern_waits:calling(Waiting) end,
               WaitingStatus = case ern_rt:status(Waiting) of
                                   {'Some', {'Status', <<"M.f:3">>, 0,
                                             {'Calling', 'None', true, Began}, _}} ->
                                       Since =< Began;
                                   Other ->
                                       Other
                               end,
               ern_rt:kill(Waiting),
               WaitingOver = receive {over, WaitingCaller} -> WaitingCaller end,
               MonitorRef = erlang:monitor(process, Recorder),
               Recorder ! stop,
               receive {'DOWN', MonitorRef, process, Recorder, _} -> ok end,
               Lost = Compute(600000),
               Me = self(),
               Self ! {caller, Answered, Faulted, TimedOut,
                       Frames =:= [{noted, Me}, {noted, Me}, {noted, Me}, {noted, Me}, {noted, Me},
                                   {noted, Faulting}, {noted, Me}, {over, Me}],
                       WaitingOver =:= Waiting, WaitingStatus, {Lost, get('$ern_call')}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>,
                                     ern_helpers:quiet(#{faults => ern_helpers:reporter(),
                                                         carrier => fun() -> ok end}))),
    ?assertEqual({caller, [{'Right', 7},
                           {'Left', {'NotLoaded', <<"the binding M.limit has no value here">>}},
                           {'Left', {'Other', <<"ProgramEnd">>}},
                           {'Left', {'Other', <<"the peer's answer could not be read">>}},
                           {'Left', {'Other', <<"the peer's answer could not be read">>}}],
                  {'Fault', <<"x">>}, {'Left', 'Timeout'}, true, true, true,
                  {{'Left', 'Unreachable'}, undefined}},
                 receive {caller, _, _, _, _, _, _, _} = Got -> Got end),
    {reported, {'FaultReport', _, <<"M.f:2">>, <<"x">>, false, <<"M.f:4\nM.f:1\n">>, 'None',
                {'Some', {'Faulted', <<"M.g:9">>}}, {'Some', <<"p">>}, Time}} =
        receive {reported, _} = Reported -> Reported end,
    %% the moment the caller met the fault, not the peer's
    ?assert(Time > 0).

%% report §12.6, §6.9: a peer's kill frame ends a process of this node as
%% this node's own kill does: a caller waiting in a compute on a peer is
%% killed and its call's second note follows, as a caller killed here
%% sends it (compute_caller_test); a kill of a process
%% that has ended does nothing; and a frame naming a process of another
%% node is one this node cannot read. Here a gateway of this host's stands
%% in for the peer's, and the frame is read as the gateway's worker reads
%% it. A regression test, written after the code; a frame between real
%% nodes is test/ern_nodes_tests.erl's, which reads no row of a node
kill_frame_test() ->
    Self = self(),
    Main = fun() ->
               Kill = fun(Waiting) ->
                          MonitorRef = erlang:monitor(process, Waiting),
                          ern_rt:timed(),
                          receive {noted, Waiting} -> ok end,
                          Killed = ern_peer:frame(self(), {kill, Waiting}),
                          Over = receive {over, From} -> From end,
                          Reason = receive {'DOWN', MonitorRef, process, Waiting, Why} -> Why end,
                          Again = ern_peer:frame(self(), {kill, Waiting}),
                          Far = ern_helpers:far_process(),
                          Unreadable = ern_peer:frame(self(), {kill, Far}),
                          ern_rt:untimed(),
                          {Killed, Over =:= Waiting, Reason, Again, Unreadable}
                      end,
               Self ! {killed, stand_in_gateway(Kill)}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    ?assertEqual({killed, {ok, true, {ern, killed}, ok, unreadable}},
                 receive {killed, _} = Got -> Got end).

%% report §12.6, §6.9: a peer's kill frame reaches only a process the
%% runtime started: one naming the reaper, a system process or a foreign
%% process of this node does nothing, and the frame is still one this node
%% reads, as one naming a process that has ended since is. The frames are
%% read in order, a kill of a process the runtime started last, whose end
%% is waited for. A regression test, written after the code: the frame
%% killed any process of this node; with the old code a kill it made is
%% carried out by a process of its own, so the test sees it as the last
%% kill's end is waited for, unless that kill's process overtakes the
%% earlier ones
kill_frame_reaches_only_the_runtimes_test() ->
    Self = self(),
    Main = fun() ->
               Foreign = spawn(fun() -> receive stop -> ok end end),
               Others = [ern_rt:launch_reaper(), ern_rt:system_process(clock), Foreign],
               MonitorRefs = [erlang:monitor(process, Pid) || Pid <- Others],
               Read = [ern_peer:frame(self(), {kill, Pid}) || Pid <- Others],
               Started = ern_rt:spawn(fun() -> receive never -> ok end end, <<"M.f:2">>),
               StartedRef = erlang:monitor(process, Started),
               Killed = ern_peer:frame(self(), {kill, Started}),
               Ended = receive {'DOWN', StartedRef, process, Started, Why} -> Why end,
               Alive = [receive {'DOWN', MonitorRef, process, _, _} -> ended after 0 -> alive end
                        || MonitorRef <- MonitorRefs],
               Foreign ! stop,
               Self ! {killed, {Read, Killed, Ended, Alive}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    ?assertEqual({killed, {[ok, ok, ok], ok, {ern, killed}, [alive, alive, alive]}},
                 receive {killed, _} = Got -> Got end).

%% report §8.7, §12.6, §6.6, Appendix E.27: a caller the host ends while it
%% waits in a compute, killed by foreign code, runs no `after`, and the
%% reaper sends the call's second note as it learns of the end, so that the
%% peer kills the compute's process. Here a gateway of this host's stands in
%% for the peer's. A regression test, written after the code: the second
%% note was sent for a caller the runtime killed alone
host_ended_compute_test() ->
    Self = self(),
    Main = fun() ->
               End = fun(Waiting) ->
                         ern_rt:timed(),
                         receive {noted, Waiting} -> exit(Waiting, kill) end,
                         Over = receive {over, From} -> From end,
                         ern_rt:untimed(),
                         Over =:= Waiting
                     end,
               Self ! {over, stand_in_gateway(End)}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    ?assertEqual({over, true}, receive {over, _} = Got -> Got end).

%% Report §8.7, §12.6: the frame of a compute on a peer of the function of
%% no hash, its reply to Alias.
compute_frame(Alias) ->
    {compute, Alias, {function, <<0:256>>}, <<"M.f:1">>, ?MS}.

%% Report §8.7, §12.6: what Work answers, given a process of the runtime's
%% that waits in a compute on a peer, a gateway of this host's standing in
%% for the peer's under the gateway's name and telling the calling process
%% of each compute it is sent, `{noted, From}`, and of each call's second
%% note, `{over, From}`; the gateway stopped, and its end waited for, once
%% Work returns.
stand_in_gateway(Work) ->
    Told = self(),
    Gateway = spawn(fun Gateway() ->
                        receive
                            {ern_frame, From, {compute, _, _, _, _}} ->
                                Told ! {noted, From}, Gateway();
                            {ern_frame, From, {call_over, _}} ->
                                Told ! {over, From}, Gateway();
                            stop -> ok
                        end
                    end),
    true = register(ern_gateway, Gateway),
    Waiting = ern_rt:spawn(fun() ->
                               ern_rt:compute(node(), fun compute_frame/1, ern_rt:deadline(600000),
                                              {<<"p">>, <<"M.f:1">>})
                           end, <<"M.f:2">>),
    Answer = Work(Waiting),
    GatewayRef = erlang:monitor(process, Gateway),
    Gateway ! stop,
    receive {'DOWN', GatewayRef, process, Gateway, _} -> ok end,
    Answer.

%% report §8.7, Appendix E.27: a node started without `--config-dir` has no
%% peers, so a compute on a peer named or picked and a utilization answer
%% NotListed, as a find and a spawn do, and it holds no utilization. A
%% regression test, written after the code
no_node_test() ->
    ?assertEqual({'Left', 'NotListed'},
                 ern_peer:compute(<<"worker">>, {function, <<0:256>>}, 1000, <<"M.f:1">>)),
    ?assertEqual({'Left', 'NotListed'},
                 ern_peer:compute_anywhere({function, <<0:256>>}, 1000, <<"M.f:1">>)),
    ?assertEqual({'Left', 'NotListed'}, ern_peer:utilization(<<"worker">>, 1000)),
    ?assertEqual([], ern_peer:utilizations()).

%% report §8.7: a function whose reach names a binding through a group, a
%% type whose compare reads a binding of its module, starts nothing where
%% that binding has no value: the spawn answers NotLoaded, naming it, as
%% for any binding of a reach. A regression test, written after the fix: a
%% group's binding was in no reach, and the function started, to fault
%% reading the binding
group_binding_test() ->
    Unit = 'ern@peergroup',
    Hashes = loaded(['Peergroup'],
                    "type T = T(Int)\n"
                    "let zero : T = T(1 - 1)\n"
                    "fn T.compare(a : T, b : T) : Ordering = if a == zero then Less else Equal\n"
                    "export fn ordered() : Unit = { let _ = T(1) < T(2); Unit }\n"),
    Self = self(),
    Main = fun() ->
               true = register(ern_gateway, self()),
               Ref = make_ref(),
               Spawned = {function, maps:get(['Peergroup', ordered], Hashes)},
               Read = ern_peer:frame(self(), {spawn, Ref, Spawned, <<"M.f:1">>, false, ?MS}),
               receive {ern_frame, _, {answer, Ref, Answer}} -> Self ! {spawned, Answer, Read} end
           end,
    try
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
        {spawned, Answer, {not_loaded, spawn, Site, Lacked}} =
            receive {spawned, _, _} = Got -> Got end,
        ?assertEqual({{failed, {'NotLoaded', <<"the binding Peergroup.zero has no value here">>}},
                      <<"M.f:1">>, "the binding Peergroup.zero has no value here"},
                     {Answer, Site, lists:flatten(io_lib:format("~ts", [Lacked]))})
    after
        ern_helpers:unloaded(Unit)
    end.

%% report §12.6, §11.1: a spawn on a peer names a lambda or a local fn by
%% its identity with the values it captured, in the order its body first
%% names them, whatever order they were bound in: the frame the compiled
%% spawn sends, read from the module's forms, each capture known by the
%% value its `let` bound. A regression test, written after the code
spawn_captures_in_order_test() ->
    Text = "export fn start(peer : String) : Unit = {\n"
           "    let b = \"B\";\n"
           "    let a = \"A\";\n"
           "    let n = 6;\n"
           "    let _ = Peer.spawn(peer, fn() =\n"
           "                                 Io.println(a <> b <> Int.toString(n)), 100);\n"
           "    fn local() : Unit = Io.println(b <> a);\n"
           "    let _ = Peer.spawn(peer, local, 100);\n"
           "    Unit\n"
           "}\n",
    {ok, Typed, _, Env} = ern_typecheck:check_string(['Captures'], Text),
    Forms = ern_compile:forms(['Captures'], Typed, Env),
    Bound = maps:from_list(
              found(fun({match, _, {var, _, Variable}, {Kind, _, _} = Value})
                          when Kind =:= bin; Kind =:= integer ->
                            {Variable, erl_parse:normalise(Value)};
                       (_) ->
                            false
                    end, Forms)),
    Frames = found(fun({call, _, {remote, _, {atom, _, ern_peer}, {atom, _, spawn}},
                        [_, {tuple, _, [{atom, _, lambda}, _, {integer, _, Position}, Captures]}
                         | _]}) ->
                           Variables = [Variable || {var, _, Variable}
                                                        <- erl_syntax:list_elements(Captures)],
                           {Position, [maps:get(Variable, Bound) || Variable <- Variables]};
                      (_) ->
                           false
                   end, Forms),
    ?assertEqual([{1, [<<"A">>, <<"B">>, 6]}, {2, [<<"B">>, <<"A">>]}], Frames).

%% What Test finds in Term and in every term within it, outermost first.
found(Test, Term) ->
    Here = case Test(Term) of
               false -> [];
               Found -> [Found]
           end,
    Within = if
                 is_tuple(Term) -> tuple_to_list(Term);
                 is_list(Term) -> Term;
                 true -> []
             end,
    Here ++ lists:append([found(Test, Part) || Part <- Within]).

%% A module compiled as the build compiles it, loaded and in the code table
%% as the runner puts a unit there; its definitions' hashes by their
%% qualified names.
loaded(Namespace, Text) ->
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(Namespace, Text),
    Build = #{source_hash => <<>>, deps => []},
    {ok, Unit, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    code:purge(Unit),
    {module, Unit} = code:load_binary(Unit, "test", Beam),
    ok = ern_code:loaded(Unit, Beam),
    {ok, #recorded{definitions = Definitions}} = ern_canonical:read(Beam),
    maps:from_list([{QualifiedName, Hash}
                    || #definition{qualified_name = QualifiedName, hash = Hash} <- Definitions]).

%% Appendix E.22: a child whose supervisor runs on another node faults
%% before it joins
supervisor_on_another_node_test() ->
    Elsewhere = ern_helpers:far_process(),
    ?assertEqual(false, ern_rt:on_this_node(Elsewhere)),
    ?assert(ern_rt:on_this_node(self())),
    Child = (ern_named:function('ern@supervisor', child))(Elsewhere, fun() -> 'Unit' end),
    ?assertThrow({ern, fault, <<"a child runs on its supervisor's node">>}, Child()).

%% report Appendix E.27: an offer lasts as long as its process lives, a
%% process the runtime did not start among them, a foreign one, whose rows
%% go with it. A regression test: such a process's offer outlived it, the
%% reaper watching only the processes the runtime started or opened
foreign_offer_test() ->
    Self = self(),
    Main = fun() ->
               Foreign = spawn(fun() -> receive stop -> ok end end),
               ern_peer:offer({'Service', <<"foreign">>, <<0:256>>}, Foreign),
               Self ! {offered, ern_rt:offered(<<"foreign">>, <<0:256>>)},
               %% the reaper takes the offer away as it learns of the end
               Reaper = ern_rt:launch_reaper(),
               ok = ern_waits:returned(Reaper, {ern_rt, unoffered, [Foreign]},
                                       fun() -> Foreign ! stop end),
               Self ! {ended, ern_rt:offered(<<"foreign">>, <<0:256>>)}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    ?assertMatch({offered, {found, _}}, receive {offered, _} = Offered -> Offered end),
    ?assertEqual({ended, 'NotOffered'}, receive {ended, _} = Ended -> Ended end).

%% report Appendix E.27: an offer answers Right(Unit) where it took
%% the service, and Left(holder) where a living process's address is
%% offered as it, the holder's Process, the same whoever offers; the caller
%% monitors the holder, which is killed, and at its Down offers again and
%% takes the service, which a find on this node then answers. A regression
%% test, written after the code, which named the holder in a fault before;
%% two offers racing for a dead holder's service are not covered
held_service_test() ->
    Self = self(),
    Main = fun() ->
               Service = {'Service', <<"held">>, <<0:256>>},
               Holder = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.holder">>),
               Newcomer = ern_rt:spawn(fun() -> receive stop -> ok end end, <<"M.newcomer">>),
               Taken = ern_peer:offer(Service, Holder),
               Held = ern_peer:offer(Service, Newcomer),
               Again = ern_peer:offer(Service, ern_rt:adapted(Holder, fun(Message) -> Message end)),
               ern_rt:monitor(Holder, fun(Down) -> {ended, Down} end),
               ern_rt:kill(Holder),
               Down = receive {ended, Ended} -> Ended end,
               Self ! {offers, Holder, Newcomer, [Taken, Held, Again], Down,
                       ern_peer:offer(Service, Newcomer), ern_rt:offered(<<"held">>, <<0:256>>)}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    {offers, Holder, Newcomer, Answers, Down, Taken, Found} =
        receive {offers, _, _, _, _, _, _} = Offers -> Offers end,
    ?assertEqual([{'Right', 'Unit'}, {'Left', Holder}, {'Left', Holder}], Answers),
    ?assertEqual({'Down', Holder, 'Killed', <<"M.holder">>}, Down),
    ?assertEqual({'Right', 'Unit'}, Taken),
    ?assertEqual({found, Newcomer}, Found).

%% report §12.6, §6.6: a call's note on a process the runtime did not start,
%% a foreign one whose address of an unbound type crossed, goes with its
%% row of the callees when that process ends without answering. A
%% regression test: the reaper did not watch such a callee, so its notes
%% were never let go
foreign_callee_test() ->
    Self = self(),
    Main = fun() ->
               Foreign = spawn(fun() -> receive stop -> ok end end),
               Caller = ern_helpers:far_process(),
               Reply = make_ref(),
               ok = ern_rt:note_call(Foreign, Caller, Reply),
               Self ! {noted, ets:tab2list(ern_notes), ets:tab2list(ern_callees)},
               Reaper = ern_rt:launch_reaper(),
               ok = ern_waits:returned(Reaper, {ern_rt, drop_callee_notes, [Foreign, '_']},
                                       fun() -> Foreign ! stop end),
               Self ! {ended, ets:tab2list(ern_notes), ets:tab2list(ern_callees)}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    ?assertMatch({noted, [_], [_]}, receive {noted, _, _} = Noted -> Noted end),
    ?assertEqual({ended, [], []}, receive {ended, _, _} = Ended -> Ended end).

%% report §6.9, §8.7, §10: "Each node told delivers `Restarted` through the wraps of
%% the restart monitors it holds and answers once every delivery has
%% ended, at once where it holds none": a peer's frame that its process
%% restarted is told to each restart monitor this node's run holds of that
%% process, Restarted with an empty site, and to no monitor that is no
%% restart monitor, and is answered by the frame that its watchers have
%% been told, carrying its alias, once the delivery has ended, a wrap that
%% has not finished holding the answer back: the reading gives the
%% deliveries and the answer to the gateway's worker, which waits for them
%% (ern_gateway_tests's restart_waited_test). One of a process this node
%% holds no restart monitor of is answered at once, and the answer, read on
%% the restarting node, goes to the alias it carries.
%%
%% Here a process of this host's stands in for the peer's, and the watcher
%% stands in for the peer's gateway, taking the answers, and for the worker,
%% waiting for the delivery. A regression test, written after the code; the
%% frames between real nodes, and the restarting node's wait for them, are
%% test/ern_nodes_tests.erl's restart_told_test_
restarted_frame_test() ->
    Self = self(),
    Main = fun() ->
               Watcher = erlang:self(),
               true = register(ern_gateway, Watcher),
               Restarting = spawn(fun() -> receive stop -> ok end end),
               Holding = fun(Down) ->
                             Watcher ! {holding, erlang:self()},
                             receive go -> {restarts, Down} end
                         end,
               ern_rt:monitor_restarts(Restarting, Holding),
               ern_rt:monitor(Restarting, fun(Down) -> {plain, Down} end),
               Alias = make_ref(),
               {restart_waits, Deliveries, Answering} = ern_peer:frame(Restarting,
                                                                         {restarted, Alias}),
               Delivery = receive {holding, Pid} -> Pid end,
               Read = Deliveries =:= [Delivery],
               Early = receive {ern_frame, _, _} -> early after 0 -> held end,
               DeliveryRef = erlang:monitor(process, Delivery),
               Delivery ! go,
               receive {'DOWN', DeliveryRef, process, _, _} -> Answering() end,
               Answer = receive {ern_frame, _, Body} -> Body end,
               Told = receive {restarts, Down} -> Down end,
               Unwatched = spawn(fun() -> receive stop -> ok end end),
               Other = make_ref(),
               ok = ern_peer:frame(Unwatched, {restarted, Other}),
               AtOnce = receive {ern_frame, _, OtherBody} -> OtherBody after 0 -> late end,
               Reply = erlang:alias(),
               HandedOn = ern_peer:frame(self(), {watchers_told, Reply}),
               Handed = receive {watchers_told, _} = Got -> Got end,
               ern_waits:delivered(Watcher),
               Plain = receive {plain, _} -> told after 0 -> none end,
               [Stood ! stop || Stood <- [Restarting, Unwatched]],
               Self ! {restarted, {Read, Early, Answer =:= {watchers_told, Alias}, Told,
                                   AtOnce =:= {watchers_told, Other}, HandedOn,
                                   Handed =:= {watchers_told, Reply}, Plain, Restarting}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    {Read, Early, Answered, Told, AtOnce, HandedOn, Handed, Plain, Restarting} =
        receive {restarted, Got} -> Got end,
    ?assertEqual({true, held, true, {'Down', Restarting, 'Restarted', <<>>}, true, ok, true, none},
                 {Read, Early, Answered, Told, AtOnce, HandedOn, Handed, Plain}).

%% report §8.7, *A restart*, §12.6: "The answer comes through an alias of the
%% restarting process's, which takes one answer and is let go when the
%% wait ends, so nothing of the wait reaches the new run", and the node's
%% end ends the wait: the restart's ask of a node whose gateway then ends
%% takes the answer that came behind the end of the watch, and one that
%% comes after the wait has ended is dropped, the restarting process's
%% mailbox holding neither.
%%
%% Here this host stands in for the peer's node, a process registered as
%% its gateway for the peer's gateway, its end for the node's end or a
%% loss, which the wait reads alike, and a process of this host's for the
%% restarting one, which reads its mailbox only once the end of the watch
%% and the answer behind it are there. A regression test, written after the
%% code; the wait between real nodes is test/ern_nodes_tests.erl's
%% restart_told_test_
restart_answer_after_the_end_test() ->
    Self = self(),
    Gateway = spawn(fun() ->
                        true = register(ern_gateway, erlang:self()),
                        Self ! registered,
                        receive
                            {ern_frame, From, {restarted, Alias}} -> Self ! {asked, From, Alias}
                        end,
                        receive stop -> ok end
                    end),
    receive registered -> ok end,
    Restarting = spawn(fun() ->
                           Asked = ern_peer:restart_told(node()),
                           receive go -> ok end,
                           ok = ern_peer:watchers_told(Asked),
                           Self ! {waited, erlang:self()},
                           receive check -> Self ! {left, erlang:self(), flushed()} end
                       end),
    Alias = receive {asked, Restarting, Asked} -> Asked end,
    GatewayRef = erlang:monitor(process, Gateway),
    Gateway ! stop,
    receive {'DOWN', GatewayRef, process, Gateway, _} -> ok end,
    ok = ern_waits:until(Restarting, fun() -> holds_down(Restarting) end),
    ok = ern_peer:frame(self(), {watchers_told, Alias}),
    Restarting ! go,
    receive {waited, Restarting} -> ok end,
    ok = ern_peer:frame(self(), {watchers_told, Alias}),
    Restarting ! check,
    ?assertEqual([], receive {left, Restarting, Left} -> Left end).

%% report §8.7, *A restart*: "The restart waits for each answer as it waits
%% for a wrap on its own node": a restart told to two nodes asks each
%% before it waits for any, and waits until both have answered, whichever
%% answers first. Here two asks of this host's stand-in gateway stand in for
%% two watching nodes, as tell_restart_monitors/0 asks each node
%% watching_nodes/0 reads and then waits for each. A regression test,
%% written after the code; it does not cover the reading of the nodes, which
%% needs a process of another node to monitor the restarting one, nor more
%% than one real node, test/ern_nodes_tests.erl's restart_told_test_ holding
%% one
restart_waits_for_each_node_test() ->
    Self = self(),
    true = register(ern_gateway, self()),
    try
        Restarting = spawn(fun() ->
                               Asked = [ern_peer:restart_told(Node) || Node <- [node(), node()]],
                               lists:foreach(fun ern_peer:watchers_told/1, Asked),
                               Self ! {waited, erlang:self()},
                               receive check -> Self ! {left, erlang:self(), flushed()} end
                           end),
        [First, Second] = [receive {ern_frame, Restarting, {restarted, Alias}} -> Alias end
                           || _ <- [first, second]],
        ok = ern_peer:frame(self(), {watchers_told, Second}),
        ok = ern_waits:until(Restarting,
                             fun(Status) ->
                                 waits_holding(Restarting, Status, [{watchers_told, Second}])
                             end),
        Early = receive {waited, Restarting} -> early after 0 -> held end,
        ok = ern_peer:frame(self(), {watchers_told, First}),
        receive {waited, Restarting} -> ok end,
        Restarting ! check,
        ?assertEqual({held, []}, {Early, receive {left, Restarting, Left} -> Left end})
    after
        unregister(ern_gateway)
    end.

%% report §8.7, *A restart*: "A loss ends the wait on both sides: ... the
%% node that lost the connection ends its deliveries of `Restarted` for the
%% peer's processes not yet placed, as it ends the monitors they deliver
%% for, so no `Down` follows the loss's": a restart of a peer's process told
%% to a restart monitor whose wrap has not finished, and then the loss of
%% that process's node, gives the watcher the loss's `Unreachable` and no
%% `Restarted`, before or after it, the delivery of `Restarted` ended
%% though its wrap would finish later.
%%
%% Here a process of this host's stands in for the peer's, the watcher for
%% the peer's gateway, and the host's end of the reaper's monitor with the
%% reason noconnection, which the reaper reads as a loss, is sent to the
%% reaper by the test. Written with the fix: under the code before it, the
%% held delivery placed `Restarted` after the loss's `Unreachable`. The test
%% does not cover a real loss between nodes, a `restarted` frame the
%% gateway's worker reads after the reaper has run the loss, which finds no
%% monitor left to tell, nor a delivery that has placed its message, which
%% comes before the loss's
restarted_ended_at_a_loss_test() ->
    Self = self(),
    Main = fun() ->
               Watcher = erlang:self(),
               true = register(ern_gateway, Watcher),
               Restarting = spawn(fun() -> receive stop -> ok end end),
               ern_rt:monitor_restarts(Restarting, holding_restarted(Watcher)),
               {restart_waits, [Delivery], _} = ern_peer:frame(Restarting,
                                                                 {restarted, make_ref()}),
               receive {holding, Delivery} -> ok end,
               ern_rt:launch_reaper() ! {'DOWN', make_ref(), process, Restarting, noconnection},
               Lost = receive {restarts, Down} -> Down end,
               Delivery ! go,
               ern_waits:delivered(Watcher),
               Left = [Later || {restarts, Later} <- flushed()],
               Restarting ! stop,
               Self ! {lost, {Lost, Left, erlang:is_process_alive(Delivery), Restarting}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    {Lost, Left, Alive, Restarting} = receive {lost, Got} -> Got end,
    ?assertEqual({{'Down', Restarting, 'Unreachable', <<>>}, [], false}, {Lost, Left, Alive}).

%% report §6.9: "Each `monitor` call produces one message"; report §8.7,
%% *A restart*: a loss ends the deliveries of `Restarted` for the lost
%% peer's processes, and no other. A watcher whose restart monitor's
%% `Unreachable` of a peer's process is still in its wrap, and which then
%% makes a new restart monitor of that process while its node is out of
%% reach, gets that `Unreachable` once its wrap finishes, and the new
%% monitor's beside it.
%%
%% Here, as in restarted_ended_at_a_loss_test, a process of this host's
%% stands in for the peer's, and the test sends the reaper each end of its
%% monitor with the reason noconnection: the loss's, and the one the host
%% gives a monitor made of a process whose node is out of reach.
%%
%% Written before the fix: without it, the second end ends the delivery of
%% the first `Unreachable`, and the watcher gets one message of two
%% monitors. It does not cover real nodes
monitor_after_a_loss_test() ->
    Self = self(),
    Main = fun() ->
               Watcher = erlang:self(),
               Lost = spawn(fun() -> receive stop -> ok end end),
               First = fun(Down) ->
                               Watcher ! {holding, erlang:self()},
                               receive go -> {first, Down} end
                       end,
               ern_rt:monitor_restarts(Lost, First),
               Reaper = ern_rt:launch_reaper(),
               Reaper ! {'DOWN', make_ref(), process, Lost, noconnection},
               Delivery = receive {holding, Holding} -> Holding end,
               DeliveryRef = erlang:monitor(process, Delivery),
               ern_rt:monitor_restarts(Lost, fun(Down) -> {second, Down} end),
               Reaper ! {'DOWN', make_ref(), process, Lost, noconnection},
               Second = receive {second, Down} -> Down end,
               Delivery ! go,
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               Firsts = [Placed || {first, Placed} <- flushed()],
               Lost ! stop,
               Self ! {lost, {Firsts, Second, Lost}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    {Firsts, Second, Lost} = receive {lost, Got} -> Got end,
    Unreachable = {'Down', Lost, 'Unreachable', <<>>},
    ?assertEqual({[Unreachable], Unreachable}, {Firsts, Second}).

%% report §6.9: "Where `p` dies while its restart waits, each delivery of
%% `Restarted` not yet placed ends with it, so no `Restarted` follows the
%% `Down` of `p`'s death"; report §8.7, *A restart*: a restart monitor of a
%% process of another node is told of its restarts by the runtime's frames,
%% and of its death as a monitor is. A restart of a peer's process told to
%% a restart monitor whose wrap has not finished, and then that process
%% killed, gives the watcher `Killed` and no `Restarted` after it, the
%% delivery of `Restarted` ended though its wrap would finish later.
%%
%% Here, as in restarted_ended_at_a_loss_test, a process of this host's
%% stands in for the peer's, and the watcher for the peer's gateway. The
%% stand-in is ended by the runtime's kill, as the peer's node carries out
%% a kill of its process (ern_peer:frame/2), and the reaper's own monitor
%% of it gives its end with the reason the host gives a monitor of a
%% process of another node killed so, `{ern, killed}`, which is no loss.
%%
%% Written before the fix: without it, the held delivery places
%% `Restarted` after `Killed`. It does not cover real nodes, a restarting
%% process that waits for this node's answer as it is killed
restarted_ended_at_a_kill_test() ->
    Self = self(),
    Main = fun() ->
               Watcher = erlang:self(),
               true = register(ern_gateway, Watcher),
               Restarting = spawn(fun() -> receive stop -> ok end end),
               ern_rt:monitor_restarts(Restarting, holding_restarted(Watcher)),
               {restart_waits, [Delivery], _} = ern_peer:frame(Restarting,
                                                                 {restarted, make_ref()}),
               receive {holding, Delivery} -> ok end,
               DeliveryRef = erlang:monitor(process, Delivery),
               ern_rt:kill(Restarting),
               Killed = receive {restarts, Down} -> Down end,
               Delivery ! go,
               receive {'DOWN', DeliveryRef, process, Delivery, _} -> ok end,
               Left = [Later || {restarts, Later} <- flushed()],
               Self ! {killed, {Killed, Left, Restarting}}
           end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, ern_helpers:quiet())),
    {Killed, Left, Restarting} = receive {killed, Got} -> Got end,
    ?assertEqual({{'Down', Restarting, 'Killed', <<>>}, []}, {Killed, Left}).

%% Report §6.9, §8.7: the wrap of a restart monitor whose `Restarted` is
%% held in its delivery until the delivery is sent `go`, Watcher told of
%% the delivery's process first; any other Down is wrapped at once.
holding_restarted(Watcher) ->
    fun({'Down', _, 'Restarted', _} = Down) ->
            Watcher ! {holding, erlang:self()},
            receive go -> {restarts, Down} end;
       (Down) ->
            {restarts, Down}
    end.

%% Whether Pid's mailbox holds the end of a watch, a monitor's DOWN.
holds_down(Pid) ->
    {messages, Messages} = erlang:process_info(Pid, messages),
    lists:any(fun({'DOWN', _, process, _, _}) -> true; (_) -> false end, Messages).

%% Whether Pid, of Status, waits in a receive, its mailbox holding
%% Messages, which the receive does not take.
waits_holding(Pid, Status, Messages) ->
    Status =:= waiting andalso {messages, Messages} =:= erlang:process_info(Pid, messages).

%% What the calling process's mailbox holds, taken.
flushed() ->
    receive Message -> [Message | flushed()] after 0 -> [] end.

%% report §8.7, §6.9: a restart on a node started with `--config-dir` asks
%% its gateway, as it asks the reaper, before it reads the calls waiting on
%% the process, so that it reads every note the gateway took before it. Here
%% a stand-in gateway records the note only when the restart asks it, so the
%% caller is told only if the restart asked. A regression test: on real
%% nodes the note came first whether or not the restart asked, so they could
%% not show it
restart_asks_gateway_test() ->
    Self = self(),
    Main = fun() ->
               Entry = self(),
               Callee = ern_rt:spawn(ern_rt:restarting('Unlimited', fun crashes/0), <<"M.f:1">>),
               Caller = spawn(fun() ->
                                  Reply = erlang:alias(),
                                  Entry ! {reply, Reply},
                                  receive {Reply, restarted, Cause} -> Entry ! {told, Cause} end
                              end),
               Reply = receive {reply, Made} -> Made end,
               Gateway = spawn(fun() ->
                                   receive
                                       {new_run, Pid, MonitorRef} ->
                                           ern_rt:note_call(Callee, Caller, Reply),
                                           Pid ! {MonitorRef, fresh}
                                   end
                               end),
               true = register(ern_gateway, Gateway),
               Callee ! crash,
               Self ! receive {told, _} = Told -> Told end
           end,
    Quiet = ern_helpers:quiet(#{stderr => fun(_) -> ok end}),
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, Quiet)),
    ?assertEqual({told, {fault, <<"crashed">>}}, receive {told, _} = Told -> Told end).

crashes() ->
    receive crash -> ern_rt:fault(<<"crashed">>) end.

%% Appendix G.7: a proxy makes one find at a time. Two messages that come
%% while a find is under way wait for it and share its outcome: where it
%% fails, both go where the last address held says, nowhere where no address
%% has been found, and neither starts a find of its own; a message that
%% comes after the failure starts one. In a run without `--config-dir` a
%% find answers NotListed at once, so the host holds the proxy's process
%% still while the two come, as a find under way holds it, and its finds and
%% what it sends are read by tracing it, a find as a call of the host's
%% function `Peer.find` names, which a call of it calls (report §11.1), and
%% a message as a call of the proxy's `sent`
proxy_one_find_test() ->
    Proxy = library("proxy"),
    Start = ern_named:function(Proxy, start),
    {SentName, 2} = ern_code:function(Proxy, ['Proxy', sent]),
    Sent = {Proxy, SentName},
    Self = self(),
    Main = fun() ->
               ern_rt:init_modules([Proxy]),
               Service = {'Service', <<"probe">>, <<0:256>>},
               {adapted, _, Forwarder, _, _} = Address = Start(Service, 1000),
               %% the first find made, the process waits for a message
               ok = ern_waits:until(Forwarder, fun(Status) -> holds(Proxy, Forwarder, Status) end),
               1 = erlang:trace_pattern({ern_peer, find, 2}, true, [local]),
               1 = erlang:trace_pattern({Proxy, SentName, 2}, true, [local]),
               erlang:trace(Forwarder, true, [call]),
               true = erlang:suspend_process(Forwarder),
               ern_rt:send(Address, 1),
               ern_rt:send(Address, 2),
               true = erlang:resume_process(Forwarder),
               During = traced(Forwarder, Sent, 2),
               ern_rt:send(Address, 3),
               After = traced(Forwarder, Sent, 3),
               erlang:trace(Forwarder, false, [call]),
               erlang:trace_pattern({Proxy, SentName, 2}, false, [local]),
               erlang:trace_pattern({ern_peer, find, 2}, false, [local]),
               Self ! {traced, During, After}
           end,
    Quiet = ern_helpers:quiet(#{stderr => fun(_) -> ok end}),
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, Quiet)),
    {traced, During, After} = receive {traced, _, _} = Traced -> Traced end,
    ?assertEqual([find, {sent, 1, 'Nowhere'}, {sent, 2, 'Nowhere'}], During),
    ?assertEqual([find, {sent, 3, 'Nowhere'}], After).

%% A library's module, compiled under build/libs, loaded.
library(Name) ->
    Erc = filename:join(["build/libs", Name, Name ++ ".erc"]),
    {ok, Bytes} = file:read_file(Erc),
    Unit = list_to_atom("ern@" ++ Name),
    {module, Unit} = code:load_binary(Unit, Erc, Bytes),
    Unit.

%% Whether the proxy's process, of Status, waits for its next message, in
%% its function `held`.
holds(Proxy, Forwarder, Status) ->
    {Held, 4} = ern_code:function(Proxy, ['Proxy', held]),
    Status =:= waiting
        andalso erlang:process_info(Forwarder, current_function)
                    =:= {current_function, {Proxy, Held, 4}}.

%% What the traced process did, a find, a call of the host's function
%% Peer.find names, or a message sent and the target it was sent by, a call
%% of Sent, the proxy's `sent`, up to the message Last.
traced(Pid, {Module, Name} = Sent, Last) ->
    receive
        {trace, Pid, call, {ern_peer, find, _}} ->
            [find | traced(Pid, Sent, Last)];
        {trace, Pid, call, {Module, Name, [Target, Message]}} ->
            case Message of
                Last -> [{sent, Message, Target}];
                _ -> [{sent, Message, Target} | traced(Pid, Sent, Last)]
            end
    end.
