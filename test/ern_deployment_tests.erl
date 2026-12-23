%% The deployment guide, guide/deployment.md, run as its reader runs it:
%% its section 8, a deployment end to end, on real nodes, each command as
%% its consoles write it, run from the directory their paths are relative
%% to; the commands of its sections 1.1, 1.3 and 6.3 and the session of
%% its section 5, the harness's paths in place of the guide's; section
%% 1.4's statuses; and the lines its section 7 quotes, and those
%% its section 5 quotes of an attached shell's end and of an attach
%% refused, each held to the line a node or a shell writes where a test
%% provokes it, here or in ern_nodes_tests, by cataloged/4, which
%% catalog_test sees every quoted line has.
%%
%% The nodes are started by the harness, ern_harness, which reads each
%% node's streams through a watcher of its own and kills every node still
%% running when a test ends. Regression tests, written after the guide and
%% the code; each says what it does not cover.
-module(ern_deployment_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

-export([cataloged/4, ended/3, job/2, keyed/1, listens/2]).

-define(ERN, filename:absname("../bin/ern")).
-define(GUIDE, "../guide/deployment.md").
%% Report §11.2: the time before a line a node writes where its stream is
%% no terminal, which the guide leaves out.
-define(STAMP, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z ").
%% The program the guide's sections 1.3, 6.3 and 8 build and run, its two
%% builds, `v1` and `v2`, one module.
-define(EXAMPLE, "../examples/upgrade").
%% The modules whose tests provoke the lines the guide quotes.
-define(PROVOKING, ["ern_deployment_tests.erl", "ern_nodes_tests.erl"]).

%%
%% Section 8, a deployment end to end
%%

%% guide/deployment.md, section 8; report §8.7, §11.2, §11.3, §11.8: three
%% directories made, each printing its key; each listed where it is to be
%% known by the console's `--peer-dir` commands, which print nothing; the
%% counters of the example's
%% first build built and started on b and c, which say nothing until a peer
%% connects; a shell attached to b from ops, whose `:processes` lists the
%% counter by its site, Counter.serve, as the session the guide shows, b
%% saying that ops connected; and b reloaded with a peer added, which it
%% says.
%%
%% Then the second build built and its tool run on a, which prints the
%% lines the console shows, the peers' in the order they answer, each moved
%% though it lacked the new loop, ends with status 0, and connects to b and
%% c, each saying so and saying that a ended; and b and c stopped, each
%% saying nothing of a wait, ending with status 143, and the attached shell
%% ending with b, with status 0, saying that b ended under its last prompt,
%% as the stop's block shows it (ended/3).
%%
%% The guide's directories are relative, and the test runs the commands
%% from the directory that holds them, the ports the harness's. It does not
%% cover the counters' totals after the move. Its limit is the sum of its
%% thirty-six waits, each bounded by the harness's time for one wait:
%% eighteen jobs, two ports that answer, six lines, the session's two prompts, four
%% ends, the tool's, the two nodes' and the shell's, and what the tool, the
%% two nodes and the shell said. The session is a regression test, attached
%% with the guides over the attached shell.
runbook_test_() ->
    ern_harness:nodes_test({waits, 36}, fun runbook/1).

runbook(Base) ->
    [Directories, Peers, Started, Reloaded, Moved, Stopped] = consoles("## 8."),
    [Session, Ended] = checked([Block || {_, "## 8." ++ _, "", _} = Block <- blocks()]),
    ok = copied(Base),
    %% the shell's directory is made as the others are, which the step says
    %% and its console does not show
    [] = ran(Base, Directories ++ [{"config --config-dir ops", []}]),
    [A, B, C, Ops] = [filename:join(Base, Name) || Name <- ["a", "b", "c", "ops"]],
    %% one machine's nodes cannot share a port, and a and ops only dial
    [PortB, PortC] = [ern_harness:free_port() || _ <- [b, c]],
    [listening(Dir, Port) || {Dir, Port} <- [{B, PortB}, {C, PortC}]],
    [] = ran(Base, Peers),
    [?assertEqual(Listed, peers(Dir))
     || {Dir, Listed} <- [{A, [{"b", PortB}, {"c", PortC}]}, {Ops, [{"b", PortB}, {"c", PortC}]},
                          {B, [{"a", none}, {"ops", none}]}, {C, [{"a", none}, {"ops", none}]}]],
    [{B, WaitB}, {C, WaitC}] = ran(Base, Started),
    [listens(Dir, Port) || {Dir, Port} <- [{B, PortB}, {C, PortC}]],
    %% the check from a shell attached to b, left attached
    {attached, WaitShell} = attached(Base, Ops, Session),
    ern_harness:says(B, "the peer ops connected"),
    %% a peer added to b's file, and the reload
    [] = ran(Base, [{"config --config-dir d", []}]),
    ern_harness:lists(B, [{"a", A, none}, {"ops", Ops, none},
                          {"d", filename:join(Base, "d"), none}]),
    [] = ran(Base, Reloaded),
    ern_harness:says(B, "the peer d was added"),
    Reload = ern_harness:written(B, err),
    ern_harness:has(Reload, "ernest.conf was read again"),
    ?assertEqual(nomatch, string:find(Reload, "the peer d connected")),
    %% the counters moved by the tool on a, which ends with status 0
    [] = ran(Base, Moved),
    [ern_harness:says(Dir, Line)
     || Dir <- [B, C], Line <- ["the peer a connected", "the peer a ended"]],
    %% the stop in order
    [] = ran(Base, Stopped),
    ?assertEqual(143, WaitB()),
    ?assertEqual(143, WaitC()),
    %% report §11.2, §11.8: the attached shell ends with its node
    ?assertEqual(0, WaitShell()),
    ended(Ended, ern_harness:said(Ops), "the node b ended"),
    {_, ErrB} = ern_harness:said(B),
    {_, ErrC} = ern_harness:said(C),
    [?assertEqual(nomatch, string:find(Err, "the end waits for")) || Err <- [ErrB, ErrC]],
    [?assertNot(filelib:is_file(filename:join(Dir, "ernest.pid"))) || Dir <- [B, C]],
    %% each said where it listens, then nothing before a peer connected
    ?assertMatch({match, _}, re:run(ErrB, "\\A[^\n]* listening on [^\n]*\n"
                                          "[^\n]* the peer ops connected\n")),
    ?assertMatch({match, _}, re:run(ErrC, "\\A[^\n]* listening on [^\n]*\n"
                                          "[^\n]* the peer a connected\n")),
    %% the lines as the guide's section 7 quotes them
    cataloged(ErrB, "7", "connected", [{"b", "ops"}]),
    cataloged(ErrB, "7", "ended", [{"b", "a"}]),
    cataloged(Reload, "7", "was read again", []),
    cataloged(Reload, "7", "was added", [{"b", "d"}]).

%%
%% Section 1, one node
%%

%% guide/deployment.md, sections 1.1 and 1.3; report §12.5, §11.2, §11.3:
%% `ern config` makes the directory, its owner's alone, its key readable by
%% its owner alone, a certificate and an `ernest.conf` that listens on
%% 0.0.0.0:8654 and lists no peer and no service, and prints the key as the
%% console shows it; and, given the directory again, refuses `--listen`
%% there, and refuses one that exists and holds no key.
%%
%% A node that lists its own key as a peer's is refused; the node starts as
%% the console starts it, and a second start from its directory is
%% refused; `ern reload` reads the file again, a peer added and a changed
%% `listen` refused, the configuration kept; `ern stop` returns once the
%% node has ended by termination; a node killed leaves no `ernest.pid`;
%% and `ern stop` and `ern reload` fail where no node runs, the file gone
%% or held by none, as one a machine that stopped leaves, made here by
%% hand.
%%
%% The guide's paths are the harness's, and its counter the example's
%% first build. The test does not cover `kill -HUP`, a second `ern stop`
%% while the first waits, which ern_nodes_tests' stop_waits covers, nor a
%% directory another user owns or may write. Its limit is the sum of its
%% twenty-two waits, each bounded by the harness's time for one wait:
%% fourteen jobs, two ports that answer, two lines, two nodes' ends and
%% what each said; written after its limit of 120 s, a number of its own,
%% ran out under the full run's load.
one_node_test_() ->
    ern_harness:nodes_test({waits, 22}, fun one_node/1).

one_node(Base) ->
    [[{Config, Key}]] = consoles("### 1.1"),
    [[{Run, []}]] = consoles("### 1.3"),
    Dir = filename:join(Base, "b"),
    PidFile = filename:join(Dir, "ernest.pid"),
    ok = copied(Base),
    ?assertEqual({0, "", ""}, job(Base, "build upgrade/v1")),
    Paths = [{"/etc/counter/b", Dir},
             {"/srv/counter/build/counter.erc", filename:join(Base, "upgrade/v1/counter.erc")}],
    %% the directory
    [] = ran(Base, [{mapped(Config, Paths), Key}]),
    ?assertEqual(8#700, mode(Dir)),
    ?assertEqual(8#600, mode(filename:join(Dir, "private-key.pem"))),
    ?assert(filelib:is_regular(filename:join(Dir, "certificate.pem"))),
    #{<<"listen">> := Listen, <<"peers">> := Peers, <<"services">> := Services} =
        ern_harness:configuration(Dir),
    ?assertEqual({<<"0.0.0.0:8654">>, [], #{}}, {Listen, Peers, Services}),
    Empty = filename:join(Base, "empty"),
    ok = file:make_dir(Empty),
    %% report §11: the refusal names the directory as resolved, from the
    %% job's working directory, Base
    [begin
         {1, "", Exists} = job(Base, mapped(Config, [{"/etc/counter/b", Existing}])),
         ern_harness:has(Exists, "ern config: " ++ Line)
     end || {Existing, Line} <- [{Dir, "--listen is not taken for a directory that exists: ern"
                                       " config changes nothing in b; edit listen in"
                                       " b/ernest.conf\n"},
                                 {Empty, "empty exists and holds no private-key.pem\n"}]],
    %% its own key as a peer's, the one `ern config` prints
    {0, Own, ""} = job(Base, "config --config-dir " ++ Dir),
    Port = ern_harness:free_port(),
    ern_harness:edit(Dir, fun(Conf) ->
                              Conf#{<<"listen">> := ern_harness:address(Port),
                                    <<"peers">> := [#{<<"name">> => <<"self">>,
                                                      <<"public-key">> =>
                                                          list_to_binary(Own)}]}
                          end),
    {1, "", OwnKey} = job(Base, mapped(Run, Paths)),
    ern_harness:edit(Dir, fun(Conf) -> Conf#{<<"peers">> := []} end),
    %% the start, and a second start from the directory
    {_, Wait} = node(Base, mapped(Run, Paths)),
    listens(Dir, Port),
    {ok, Number} = file:read_file(PidFile),
    {1, "", Held} = job(Base, mapped(Run, Paths)),
    %% a reload with a peer added, and one that changes `listen`
    Peer = ern_harness:made(Base, "p", none),
    ern_harness:lists(Dir, [{"p", Peer, none}]),
    ?assertEqual({0, "", ""}, job(Base, "reload --config-dir " ++ Dir)),
    ern_harness:says(Dir, "the peer p was added"),
    listening(Dir, ern_harness:free_port()),
    ?assertEqual({0, "", ""}, job(Base, "reload --config-dir " ++ Dir)),
    ern_harness:says(Dir, "the reload was refused"),
    listening(Dir, Port),
    %% the stop, and the jobs with no node
    ?assertEqual({0, "", ""}, job(Base, "stop --config-dir " ++ Dir)),
    ?assertEqual(143, Wait()),
    ?assertNot(filelib:is_file(PidFile)),
    {_, Err} = ern_harness:said(Dir),
    ern_harness:has(Err, "ernest.conf was read again"),
    Gone = [Missing, _] = [no_node(Base, Job, Dir) || Job <- ["stop", "reload"]],
    {_, Killed} = node(Base, mapped(Run, Paths)),
    listens(Dir, Port),
    {ok, Last} = file:read_file(PidFile),
    "" = os:cmd("kill -KILL " ++ string:trim(binary_to_list(Last))),
    ?assertEqual(137, Killed()),
    _ = ern_harness:said(Dir),
    ?assertNot(filelib:is_file(PidFile)),
    ok = file:write_file(PidFile, Last),
    Stale = [no_node(Base, Job, Dir) || Job <- ["stop", "reload"]],
    %% the pid file gone, and the stale one, the variant the catalog names
    [ern_harness:has(Said, "no node runs from the directory") || Said <- Gone],
    [ern_harness:has(Said, "no node holds it: no node runs from the directory")
     || Said <- Stale],
    %% the lines as the guide quotes them, the refusal of its own key in
    %% section 1.1 and the rest in the catalog, which section 1.3 quotes
    %% again; a job names the directory from its working directory
    ern_harness:has(OwnKey, "a peer has this node's own key, and a node is no peer"),
    cataloged(Err, "7", "the reload was refused", []),
    cataloged(Missing, "7", "no node runs from the directory", [{"dir", "b"}]),
    cataloged(Held, "7", "configuration directory of",
              [{"dir", "b"}, {"N", string:trim(binary_to_list(Number))}]).

%% What `ern Job --config-dir Dir` says where no node runs from the
%% directory, which fails it.
no_node(Base, Job, Dir) ->
    {1, "", Said} = job(Base, Job ++ " --config-dir " ++ Dir),
    Said.

%% guide/deployment.md, section 1.4; report §8.6, §11.2, §11.8: a node
%% exits with status 0 when its entry point returns, with the status
%% `Os.exit` gives, and with 1 when its entry process faults, the fault's
%% line on standard error, a pipe here, beginning with its time; status
%% 143 by `ern stop` is the runbook's. It does not cover status 141 nor a
%% killed entry process. Its limit is the sum of its seven waits, each
%% bounded by the harness's time for one wait: the build, and each of the
%% three nodes' end and what it said
statuses_test_() ->
    ern_harness:nodes_test({waits, 7}, fun statuses/1).

statuses(Base) ->
    ok = file:write_file(filename:join(Base, "statuses.ern"),
                         "// guide/deployment.md, section 1.4: a node's exit statuses.\n"
                         "\n"
                         "export fn main() : Unit =\n"
                         "    match Os.arguments {\n"
                         "        [\"exit\"] -> Os.exit(3)\n"
                         "      | [\"fault\"] -> Io.println(Int.toString(10 / ratio()))\n"
                         "      | _ -> Unit\n"
                         "    }\n"
                         "\n"
                         "fn ratio() : Int = List.size(Os.arguments) - 1\n"),
    ?assertEqual({0, "", ""}, job(Base, "build statuses.ern")),
    Dir = ern_harness:made(Base, "s", none),
    Run = fun(Arguments) ->
              {_, Wait} = node(Base, "run --config-dir s statuses.erc" ++ Arguments),
              Status = Wait(),
              {_, Err} = ern_harness:said(Dir),
              {Status, Err}
          end,
    ?assertEqual({0, ""}, Run("")),
    ?assertEqual({3, ""}, Run(" exit")),
    {1, Faulted} = Run(" fault"),
    %% the line of the guide's `the process <process.84> of Counter.main:75
    %% faulted: division by zero`, here the entry process's, by its site
    %% alone (report §11.2), its time first as `2026-10-13T14:22:11.836Z the
    %% peer a connected`
    Stamped = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z \\QStatuses.main"
              " faulted: division by zero\\E$",
    ?assertMatch({match, _}, re:run(Faulted, Stamped, [multiline])).

%%
%% Section 6.3, a service moved to new code
%%

%% guide/deployment.md, section 6.3; report §6.10, §8.7, §11.1, §11.2,
%% Appendix E.28: a counter of the example's first build on b, as section 8
%% starts it, and the session the section shows, a shell attached to b from
%% ops with the second build's directory as its source root, whose
%% `:reload` compiles the second build on b and whose `Counter.moved()`
%% moves b's counter, which b's build started, then finds none; `:quit`
%% ends the shell with status 0.
%%
%% Then section 8's tool, the second build built, run on a with a peer
%% listed that nothing answers, which is a line with the failure. It does
%% not cover a build loaded with `Code.load`. Its limit is the sum of its
%% twelve waits, each bounded by the harness's time for one wait: two
%% builds, a port that answers, the session's four prompts, the ends of the
%% shell, of the tool and of b, and what the shell and the tool said. The
%% session is a regression test, attached with the guides over the attached
%% shell.
upgrade_test_() ->
    ern_harness:nodes_test({waits, 12}, fun upgrade/1).

upgrade(Base) ->
    [Session] = checked([Block || {_, "### 6.3" ++ _, "", _} = Block <- blocks()]),
    Section8 = lists:append(consoles("## 8.")),
    [Built] = [Command || {"build upgrade/v2", _} = Command <- Section8],
    [{Tool, _}] = [Command || {"run --config-dir a " ++ _, _} = Command <- Section8],
    ok = copied(Base),
    PortB = ern_harness:free_port(),
    A = ern_harness:made(Base, "a", none),
    B = ern_harness:made(Base, "b", PortB),
    C = ern_harness:made(Base, "c", none),
    Ops = ern_harness:made(Base, "ops", none),
    ern_harness:lists(Ops, [{"b", B, PortB}]),
    ern_harness:lists(B, [{"a", A, none}, {"ops", Ops, none}]),
    ?assertEqual({0, "", ""}, job(Base, "build upgrade/v1")),
    {_, WaitB} = node(Base, "run --config-dir b --main serve upgrade/v1/counter.erc"),
    listens(B, PortB),
    detached = attached(Base, Ops, Session),
    %% section 8's tool, with a peer that nothing answers
    [] = ran(Base, [Built]),
    ern_harness:lists(A, [{"b", B, PortB}, {"c", C, ern_harness:free_port()}]),
    {_, Again} = node(Base, Tool),
    ?assertEqual(0, Again()),
    {Out, _} = ern_harness:said(A),
    ern_harness:has(Out, "\nc: unreachable\n"),
    ern_harness:stop(B, WaitB).

%%
%% Section 5, looking in
%%

%% guide/deployment.md, section 5; report §11.2 *The attached shell*,
%% *Commands*, Appendix E.21, E.27: a counter of the example's first build
%% on b, as section 8 starts it, and the session the section shows, a shell
%% attached to b from ops: `:processes` lists the counter by its site,
%% waiting for a message; `Process.live()` and `Process.status` answer for
%% b, the session's own processes left out; `Peer.peers()` is b's
%% configuration; `:browse Counter` lists b's build; and `:quit` ends
%% the shell with status 0. b says that ops connected
%% and, once the shell has detached, that ops ended.
%%
%% The section's other claims are held by ern_nodes_tests: a fault said at
%% each attached prompt (attached_sessions), what a session started left
%% running on the node (attached_service), and the lines it quotes of an
%% attached shell's end and of an attach refused, each by cataloged/4. Its
%% limit is the sum of its thirteen waits, each bounded by the harness's
%% time for one wait: the build, a port that answers, the session's six
%% prompts, the shell's end and what it said, b's two lines and b's end. A
%% regression test, written after the guide and the shell.
looking_in_test_() ->
    ern_harness:nodes_test({waits, 12}, fun looking_in/1).

looking_in(Base) ->
    [Session] = checked([Block || {_, "## 5." ++ _, "", _} = Block <- blocks()]),
    ok = copied(Base),
    PortB = ern_harness:free_port(),
    A = ern_harness:made(Base, "a", none),
    B = ern_harness:made(Base, "b", PortB),
    Ops = ern_harness:made(Base, "ops", none),
    ern_harness:lists(Ops, [{"b", B, PortB}]),
    ern_harness:lists(B, [{"a", A, none}, {"ops", Ops, none}]),
    ?assertEqual({0, "", ""}, job(Base, "build upgrade/v1")),
    {_, WaitB} = node(Base, "run --config-dir b --main serve upgrade/v1/counter.erc"),
    listens(B, PortB),
    detached = attached(Base, Ops, Session),
    [ern_harness:says(B, Line) || Line <- ["the peer ops connected", "the peer ops ended"]],
    ern_harness:stop(B, WaitB).

%%
%% The lines a node writes, section 7
%%

%% guide/deployment.md, section 7; report §12.5, §12.6: a peer silent past the
%% detector's intervals, here stopped by the host's signal, is lost, and
%% the node says it fell silent. The one test here that waits as long as
%% the detector does, about a minute. Its limit is the sum of its seven
%% waits, each bounded by the harness's time for one wait, and the
%% detector's time beside the one that waits for it: the test program's
%% build, three lines, two nodes' ends and what a said
fell_silent_test_() ->
    ern_harness:nodes_test({waits, 7, ern_harness:detector_ms()}, fun fell_silent/1).

fell_silent(Base) ->
    PortB = ern_harness:free_port(),
    A = ern_harness:made(Base, "a", none),
    B = ern_harness:made(Base, "b", PortB),
    ern_harness:lists(A, [{"b", B, PortB}]),
    ern_harness:lists(B, [{"a", A, none}]),
    Program = ern_harness:program(filename:join(Base, "build")),
    WaitB = ern_harness:start(B, Program, []),
    ern_harness:prints(B, "waiting"),
    WaitA = ern_harness:start(A, Program, ["hold", ern_harness:name(B)]),
    ern_harness:prints(A, "connect: true"),
    {ok, Number} = file:read_file(filename:join(B, "ernest.pid")),
    Frozen = string:trim(binary_to_list(Number)),
    "" = os:cmd("kill -STOP " ++ Frozen),
    %% the guide's latest, 75 seconds after the last traffic, beside the
    %% step's own time
    ern_harness:says(A, "the peer b was lost: it fell silent",
                     ern_harness:wait_ms() + ern_harness:detector_ms()),
    "" = os:cmd("kill -CONT " ++ Frozen),
    ern_harness:stop(A, WaitA),
    ern_harness:stop(B, WaitB),
    {_, ErrA} = ern_harness:said(A),
    cataloged(ErrA, "7", "fell silent", [{"b", "b"}]).

%% guide/deployment.md, sections 7 and 1.2; report §12.5, §12.7: a bare
%% node whose `listen` names port 0 says the port it bound; and code that
%% arrives which it cannot take, a definition that references one no node
%% holds, sent by a peer of the test's own that plays the spawner's part
%% of the exchange, is not loaded, the spawn answered Other and the node
%% saying why, naming the peer and the site. It does not cover a count of
%% the host's passed, the other reason the guide names. Its limit is the
%% sum of its five waits, each bounded by the harness's time for one wait:
%% two lines, the peer's run, the node's end and what it said; the two host
%% modules it compiles are no step
refused_code_test_() ->
    ern_harness:nodes_test({waits, 5}, fun refused_code/1).

refused_code(Base) ->
    Root = filename:join(Base, "build"),
    ok = filelib:ensure_path(Root),
    [ok = file:write_file(filename:join(Root, Module ++ ".erl"), Source)
     || {Module, Source} <- [{"ern_harness_client", ern_harness:client()},
                             {"ern_deployment_taker", taker()}]],
    [{ok, _} = compile:file(filename:join(Root, Module), [{outdir, Root}])
     || Module <- ["ern_harness_client", "ern_deployment_taker"]],
    %% a function whose form references a definition by a hash no node holds
    Form = {function, ['Crafted', bad],
            {scheme, [], {arrow, [], none, {applied, {named, ['Int']}, []}}, []}, [],
            {var, {hash, <<77:256>>}, []}},
    Bytes = ern_canonical:bytes(ern_canonical:hashed([Form])),
    Frame = filename:join(Base, "frame"),
    ok = file:write_file(Frame, term_to_binary(
                                  {crypto:hash(sha256, Bytes), Bytes,
                                   term_to_binary([{[<<"Crafted">>, <<"bad">>], Form, []}])})),
    Z = ern_harness:made(Base, "z", none),
    B = ern_harness:made(Base, "b", 0),
    ern_harness:lists(B, [{"z", Z, none}]),
    WaitB = ern_harness:bare_started(B, []),
    PortB = ern_harness:bound_port(B),
    {_, Taker} = ern_harness:client(Root, ern_harness:name(Z),
                                    ern_harness:key_files(Z), ern_carrier:cookie(),
                                    PortB, ern_harness:name(B),
                                    ["-ern_deployment_frame", Frame, "-ern_deployment_ms",
                                     integer_to_list(ern_harness:wait_ms())],
                                    "ern_deployment_taker"),
    {0, Answer} = Taker(),
    ern_harness:has(binary_to_list(Answer), "answer: {failed,{'Other',<<\"this node could"
                                            " not take the code it received: "),
    ern_harness:says(B, "could not take the code it received"),
    ern_harness:stop(B, WaitB),
    {_, ErrB} = ern_harness:said(B),
    cataloged(ErrB, "7", "listening on", [{"51204", integer_to_list(PortB)}]),
    cataloged(ErrB, "7", "could not take the code", [{"a", "z"}, {"Site", "Taker.main:1"}]).

%% A peer of the test's own, run in a bare `erl` that holds a peer's key: it
%% spawns on the node its command line names the function of the frame it
%% is given, answers the request for its reach with that function alone,
%% sends its code frame where the node lacks it, and prints the spawn's
%% answer; its gateway is its own process, to which the node sends its
%% frames (report §12.6), and its spawn waits the milliseconds its command
%% line gives, the harness's time for one wait.
taker() ->
    <<"
-module(ern_deployment_taker).
-export([main/0]).
main() ->
    Node = list_to_atom(argument(ern_harness_target)),
    {Hash, Bytes, Sources} = binary_to_term(read(argument(ern_deployment_frame))),
    true = register(ern_gateway, self()),
    true = net_kernel:connect_node(Node),
    Spawn = make_ref(),
    sent(Node, {spawn, Spawn, {function, Hash}, <<\"Taker.main:1\">>, false,
                list_to_integer(argument(ern_deployment_ms))}),
    Exchange = receive {ern_frame, _, {reach_request, Asked, _}} -> Asked end,
    sent(Node, {reach, Exchange, [Hash], [], []}),
    [Hash] = receive {ern_frame, _, {lacks, Exchange, Lacks}} -> Lacks end,
    sent(Node, {code_frame, Exchange, [Hash], Bytes, Sources}),
    receive {ern_frame, _, {answer, Spawn, Answer}} -> io:format(\"answer: ~0p~n\", [Answer]) end,
    halt().
argument(Name) ->
    {ok, [[Value]]} = init:get_argument(Name),
    Value.
read(File) ->
    {ok, Bytes} = file:read_file(File),
    Bytes.
sent(Node, Body) ->
    erlang:send({ern_gateway, Node}, {ern_frame, self(), Body}).
">>.

%% guide/deployment.md, sections 4.2 and 7; report §11.2: at four fifths
%% of a limit of the host's the runtime says the line the guide quotes,
%% given the counts a load would read, in a host of its own, whose counts
%% no other test's loads then change. It does not cover a node that loads
%% its way there, which would take hours. Its limit is its one wait, the
%% host's run, bounded by the harness's time for one wait
four_fifths_test_() ->
    ern_harness:counted_test({waits, 1}, fun four_fifths/0).

four_fifths() ->
    Counts = "[{module_names, 52429, 65536}, {exports, 1, 524288}, {lambdas, 1, 524288},"
             " {atoms, 1, 1048576}]",
    Host = open_port({spawn_executable, os:find_executable("erl")},
                     [{args, ["-noshell", "-pa" | ern_tree:code_path()]
                       ++ ["-eval", "io:put_chars([[Line, $\\n] || Line <- ern_code:nearing("
                                    ++ Counts ++ ")]), halt()."]},
                      exit_status, binary]),
    {0, Said} = ern_harness:collected(Host, 1),
    ?assertEqual(<<"the host has used 52429 of its 65536 module names, which it never gives"
                   " back\n">>, Said),
    cataloged(binary_to_list(Said), "7", "never gives back", [{"N", "52429"}, {"M", "65536"}]).

%% guide/deployment.md, section 7; report §11.1, §11.2: `ern run` refuses
%% to start a node from a compiled form another build of `ern` wrote, here
%% another release, naming the file from the job's working directory and
%% the release the form records, before the node holds its directory. It
%% does not cover another build of the same release, nor a form that
%% records none, which ern_cli_tests' another_build_refused covers by the
%% same check. Its limit is the sum of its two waits, each bounded by the
%% harness's time for one wait: the build and the run
another_build_test_() ->
    ern_harness:nodes_test({waits, 2}, fun another_build/1).

another_build(Base) ->
    ok = file:write_file(filename:join(Base, "stale.ern"),
                         "// guide/deployment.md, section 7: a program built by another ern.\n"
                         "\n"
                         "export fn main() : Unit = Unit\n"),
    ?assertEqual({0, "", ""}, job(Base, "build stale.ern")),
    Program = filename:join(Base, "stale.erc"),
    {ok, Beam} = file:read_file(Program),
    Another = fun(Chunk) -> Chunk#{compiler => <<"0.14.0+another">>} end,
    ok = file:write_file(Program, ern_helpers:forge(Beam, Another)),
    Dir = ern_harness:made(Base, "s", none),
    {1, "", Err} = job(Base, "run --config-dir s stale.erc"),
    ?assertNot(filelib:is_file(filename:join(Dir, "ernest.pid"))),
    %% this build's version, which its record holds before the digest
    [Version, _] = string:split(binary_to_list(ern_build:compiler_build()), "+", trailing),
    cataloged(Err, "7", "compiled by ern", [{"prog.erc", "stale.erc"}, {"0.14.1", Version}]).

%% guide/deployment.md, section 7, report §11.7: a `--config-dir` that names
%% nothing is refused with what makes it, and nothing is made
missing_directory_test_() ->
    ern_harness:nodes_test({waits, 1}, fun missing_directory/1).

missing_directory(Base) ->
    {1, "", Err} = job(Base, "run --config-dir absent"),
    ?assertNot(filelib:is_file(filename:join(Base, "absent"))),
    %% the guide's `dir` stands twice, and not in the option's name
    cataloged(Err, "7", "makes it", [{"run: dir", "run: absent"},
                                     {"config-dir dir", "config-dir absent"}]).

%% guide/deployment.md, sections 7 and 5: every line the guide quotes
%% there is held to a node's or a shell's by a check that names it, beside
%% the test that provokes the line, in this module or in ern_nodes_tests,
%% and each check names one line; but two, which no test provokes, since
%% no input a test controls causes them: the attach refused as `ern shell:
%% the node b could not start the shell:`, where the session's root ends
%% before the session's `Attached` call reaches the local half, and as `ern
%% shell: the node b could not load the shell:`, where a node on the
%% shell's floor could not compile or load the shell's code that crossed,
%% which the host's refusal of a load at a limit of section 4.2 causes
%% (report §11.2, §12.7)
catalog_test() ->
    Quoted = quoted(),
    ?assert(length(Quoted) >= 26),
    Checks = lists:usort(lists:append([checks(File) || File <- ?PROVOKING])),
    Named = fun(Section, Fragment) ->
                [Line || {In, Line, _} <- Quoted, In =:= Section,
                         string:find(Line, Fragment) =/= nomatch]
            end,
    Unprovoked = [{"5", "ern shell: the node b could not start the shell: ..."},
                  {"5", "ern shell: the node b could not load the shell: ..."}],
    Checked = [{Section, Line} || {Section, Fragment} <- Checks,
                                  Line <- Named(Section, Fragment)] ++ Unprovoked,
    ?assertEqual([], [{Section, Line} || {Section, Line, _} <- Quoted,
                                         not lists:member({Section, Line}, Checked)]),
    ?assertEqual(Unprovoked, [{Section, Line} || {Section, Line, _} <- Quoted,
                                                 lists:member({Section, Line}, Unprovoked)]),
    ?assertEqual([], [Check || {Section, Fragment} = Check <- Checks,
                               length(Named(Section, Fragment)) =/= 1]).

%% Each check a module's tests make, {Section, Fragment}, read from its
%% source, every form of which is read: a call of cataloged/4, whose
%% section and fragment are text.
checks(File) ->
    {ok, Forms} = epp_dodger:parse_file(File),
    ?assertEqual([], [Error || {error, _} = Error <- Forms]),
    erl_syntax_lib:fold(fun(Node, Acc) -> check(Node) ++ Acc end, [],
                        erl_syntax:form_list(Forms)).

check(Node) ->
    Called = case erl_syntax:type(Node) of
                 application ->
                     try erl_syntax_lib:analyze_application(Node)
                     catch throw:syntax_error -> none
                     end;
                 _ ->
                     none
             end,
    case lists:member(Called, [{cataloged, 4}, {?MODULE, {cataloged, 4}}]) of
        true ->
            [_, Section, Fragment, _] = erl_syntax:application_arguments(Node),
            [{erl_syntax:string_value(Section), erl_syntax:string_value(Fragment)}];
        false ->
            []
    end.

%% guide/deployment.md, sections 7 and 5: the line Section quotes
%% that holds Fragment is a line of Err, a node's or a shell's standard
%% error, after its time, with each of the guide's names in it that Names gives the
%% harness's in its place, and `...` any text. A line quoted after another
%% in one cell, `the peer b was added` / `was removed`, is the end of a
%% line.
-spec cataloged(string(), string(), string(), [{string(), string()}]) -> ok.
cataloged(Err, Section, Fragment, Names) ->
    case [{Line, Whole} || {In, Line, Whole} <- quoted(), In =:= Section,
                           string:find(Line, Fragment) =/= nomatch] of
        [{Line, Whole}] ->
            case re:run(Err, pattern(Line, Whole, Names), [multiline, {capture, none}]) of
                match ->
                    ok;
                nomatch ->
                    Said = [Written || Written <- string:split(Err, "\n", all),
                                       string:find(Written, Fragment) =/= nomatch],
                    erlang:error({not_as_quoted, Section, Line, {written, Said}})
            end;
        Lines ->
            erlang:error({not_one_line, Section, Fragment, Lines})
    end.

%% A line the guide quotes as a pattern of the line written, whole or its
%% end, its time before it where the stream is neither a terminal nor a
%% journal (report §11.2), and a process's number any, since it is the
%% host's count (Appendix E.1).
pattern(Line, Whole, Names) ->
    Words = ["\\.\\.\\.", "<process\\.[0-9]+>"
             | ["\\b\\Q" ++ Word ++ "\\E\\b" || {Word, _} <- Names]],
    Parts = re:split(Line, ["(", lists:join("|", Words), ")"], [{return, list}]),
    ["^(?:[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z )?",
     [".*" || not Whole], [part(Part, Names) || Part <- Parts], "$"].

part("...", _) -> ".*";
part("<process." ++ _, _) -> "<process\\.[0-9]+>";
part(Part, Names) -> ["\\Q", proplists:get_value(Part, Names, Part), "\\E"].

%% The lines sections 7 and 5 quote, {Section, Line, Whole}: each code
%% span of the catalog's first column, a span after the first in its cell
%% continuing the one before it; and each span of section 5's prose that is a line an
%% attached shell writes at its end or at a refused attach, `the node b
%% ended`, `ern shell: the peer b did not answer in time`, each a whole line, one
%% the prose ends at its colon, `ern shell: the node b could not load the
%% shell:` followed by the node's reason, with any text after it.
quoted() ->
    Lines = guide_lines(),
    [{"7", Span, Whole}
     || "| `" ++ _ = Row <- section(Lines, "## 7."),
        {Span, Whole} <- spans(hd(string:split(Row, " | ")))]
        ++ [{"5", reason_after(Span), true}
            || Line <- section(Lines, "## 5."),
               {match, Spans} <- [re:run(Line, "`([^`]*)`",
                                         [global, {capture, all_but_first, list}])],
               [Span] <- Spans,
               lists:prefix("ern shell: ", Span) orelse lists:prefix("the node ", Span)].

reason_after(Span) ->
    case lists:suffix(":", Span) of
        true -> Span ++ " ...";
        false -> Span
    end.

spans(Text) ->
    {match, Spans} = re:run(Text, "`([^`]*)`", [global, {capture, all_but_first, list}]),
    lists:zip([Span || [Span] <- Spans], [true | [false || _ <- tl(Spans)]]).

%% The lines under the heading that begins with Heading, to the next.
section(Lines, Heading) ->
    [_ | Rest] = lists:dropwhile(fun(Line) -> not lists:prefix(Heading, Line) end, Lines),
    lists:takewhile(fun(Line) -> not lists:prefix("#", Line) end, Rest).

%%
%% The guide read, and its consoles run
%%

%% The example's two builds copied under Base, where the guide's commands,
%% run from `examples/`, find them.
copied(Base) ->
    lists:foreach(fun(Build) ->
                      Source = filename:join([Base, "upgrade", Build, "counter.ern"]),
                      ok = filelib:ensure_dir(Source),
                      {ok, _} = file:copy(filename:join([?EXAMPLE, Build, "counter.ern"]), Source)
                  end, ["v1", "v2"]).

guide_lines() ->
    {ok, Text} = file:read_file(?GUIDE),
    string:split(unicode:characters_to_list(Text), "\n", all).

%% The guide's fenced blocks, {Line, Heading, Info, Lines}: the line its
%% fence opens on, the heading it stands under, "" above the first, the
%% word after its fence, and its lines (ern_helpers:blocks/1).
blocks() ->
    {ok, Text} = file:read_file(?GUIDE),
    [{Number, text(Heading), text(Info), [text(Line) || Line <- Code]}
     || {Number, Heading, Info, Code}
            <- ern_helpers:blocks(lists:enumerate(binary:split(Text, <<"\n">>, [global])))].

text(none) -> "";
text(Bytes) -> unicode:characters_to_list(Bytes).

%% The lines of each of the blocks, which are recorded as blocks this test
%% checks, for tools/documents.ern's listing to read
%% (ern_helpers:record_checked/3).
checked(Blocks) ->
    ok = ern_helpers:record_checked(?MODULE, ?GUIDE, [Number || {Number, _, _, _} <- Blocks]),
    [Lines || {_, _, _, Lines} <- Blocks].

%% The consoles under the heading that begins with Heading, each its
%% commands, {Words, Shown}: a `$ ern` line's words after `ern`, and the
%% lines the console shows it print.
consoles(Heading) ->
    [commands(Lines) || Lines <- checked([Block || {_, Under, "console", _} = Block <- blocks(),
                                                   lists:prefix(Heading, Under)])].

commands([]) ->
    [];
commands(["$ ern " ++ Words | Lines]) ->
    {Shown, Rest} = lists:splitwith(fun(Line) -> not lists:prefix("$ ", Line) end, Lines),
    [{Words, Shown} | commands(Rest)].

%% A console's commands run from Base in order: a node the console starts
%% with `&` left running; a node run in the foreground waited for, its
%% status 0 and its standard output the lines the console shows, in any
%% order, since what its processes print interleaves; and any other job
%% waited for, its status 0, nothing on its standard error, and its
%% standard output what the console shows, `ern config`'s key where the
%% console leaves it out and the command makes a directory. Such a command
%% says the creation on standard error, `created n` (report §11.3), the
%% directory named from Base, which the console shows before the key where
%% it shows the key, naming the directory its command names. Answers each
%% node left running, {Dir, Wait}.
ran(Base, Commands) ->
    lists:append([command(Base, Command) || Command <- Commands]).

command(Base, {Words, Shown}) ->
    case {lists:prefix("run ", Words), lists:suffix(" &", Words)} of
        {true, true} ->
            [node(Base, lists:sublist(Words, length(Words) - 2))];
        {true, false} ->
            {Dir, Wait} = node(Base, Words),
            ?assertEqual(0, Wait()),
            {Out, _} = ern_harness:said(Dir),
            ?assertEqual(lists:sort(Shown), lists:sort(lines(Out))),
            [];
        {false, _} ->
            {0, Out, Err} = job(Base, Words),
            case {Words, string:find(Words, "--peer-dir ")} of
                {"config " ++ _, nomatch} ->
                    Dir = config_dir(Words),
                    ?assertEqual("created " ++ from(Base, Dir) ++ "\n", Err),
                    case Shown of
                        [] ->
                            keyed(Out);
                        ["created " ++ Named | Key] ->
                            ?assertEqual(filename:basename(Dir), filename:basename(Named)),
                            printed(Key, Out)
                    end;
                _ ->
                    ?assertEqual("", Err),
                    printed(Shown, Out)
            end,
            []
    end.

%% The directory a job's words name with `--config-dir`.
config_dir(Words) ->
    {match, [Dir]} = re:run(Words, "--config-dir (\\S+)", [{capture, all_but_first, list}]),
    Dir.

%% Report §11.5: a path as a job started in Base names it, from Base where
%% it lies under it.
from(Base, Path) ->
    case lists:prefix(Base ++ "/", Path) of
        true -> lists:nthtail(length(Base) + 1, Path);
        false -> Path
    end.

%% The peers the directory's ernest.conf lists, {Name, Port}, the port its
%% address names on the loopback interface, or none where it has none.
peers(Dir) ->
    {ok, Text} = file:read_file(filename:join(Dir, "ernest.conf")),
    #{<<"peers">> := Peers} = json:decode(Text),
    [{binary_to_list(Name), case Peer of
                                #{<<"network-address">> := <<"127.0.0.1:", Port/binary>>} ->
                                    binary_to_integer(Port);
                                _ ->
                                    none
                            end}
     || #{<<"name">> := Name} = Peer <- Peers].

%% A node started from Base by its words after `ern`, its streams read by
%% the watcher of the directory its `--config-dir` names: that directory,
%% and what waits for the node's end.
node(Base, Words) ->
    {match, [Name]} = re:run(Words, "--config-dir ([^ ]+)", [{capture, all_but_first, list}]),
    Dir = filename:join(Base, Name),
    {_, Wait} = ern_harness:launched(Dir, ["cd ", Base, " && ", ?ERN, " ", Words]),
    {Dir, Wait}.

%% Report §11.2 *The attached shell*: a session the guide shows, its first
%% line the command that attaches, run from Base by the node of Ops in line
%% mode, its HOME a directory of its own so that no person's startup file
%% runs, each `> ` input typed once the prompt before it has come, one step
%% a prompt.
%%
%% What the shell has printed is then held to the lines shown, as line mode
%% prints them: a prompt with no input after it, since line mode echoes
%% none, the start line this build's, and a line its node says without its
%% time, which nothing orders against the start line. Where the last input
%% is `:quit`, the shell has ended with status 0, having left the cursor
%% on a line of its own and written nothing on standard error, and the
%% answer is `detached`; otherwise it waits at its prompt, and the answer is
%% `{attached, Wait}`, what waits for its end.
attached(Base, Ops, ["$ ern " ++ Words | Lines]) ->
    Home = Ops ++ ".home",
    ok = filelib:ensure_path(Home),
    {Shell, Wait} = ern_harness:launched(Ops, ["cd ", Base, " && HOME=", Home, " ", ?ERN,
                                               " ", Words]),
    Inputs = [Input || "> " ++ Input <- Lines],
    _ = lists:foldl(fun(Input, Prompts) ->
                        ern_harness:prints(Ops, "> ", Prompts, ern_harness:wait_ms()),
                        true = port_command(Shell, [Input, "\n"]),
                        Prompts + 1
                    end, 1, Inputs),
    {Tail, Printed, Answer} =
        case lists:last(Inputs) of
            ":quit" ->
                ?assertEqual(0, Wait()),
                {Out, Err} = ern_harness:said(Ops),
                ?assertEqual("", Err),
                {"\n", Out, detached};
            _ ->
                ern_harness:prints(Ops, "> ", length(Inputs) + 1, ern_harness:wait_ms()),
                {"> ", ern_harness:written(Ops, out), {attached, Wait}}
        end,
    Untimed = re:replace(Printed, ?STAMP, "", [global, multiline, {return, list}]),
    {Said, Shown} = lists:partition(fun(Line) -> lists:prefix("the peer ", Line) end, Lines),
    Unsaid = lists:foldl(fun(Line, Text) ->
                             ?assertEqual(1, length(string:split(Text, Line ++ "\n", all)) - 1),
                             string:replace(Text, Line ++ "\n", "", all)
                         end, Untimed, Said),
    Start = "Ernest " ++ ern_release:version_text() ++ ",",
    Expected = [case Line of
                    "> " ++ _ -> "> ";
                    "Ernest " ++ Rest -> [Start, string:find(Rest, " "), "\n"];
                    _ -> [Line, "\n"]
                end || Line <- Shown] ++ [Tail],
    ?assertEqual(memoryless(Expected), memoryless(Unsaid)),
    Answer.

%% Report §11.2, Appendix E.21: a session's text with each process's memory
%% taken out, a count that differs from run to run.
memoryless(Text) ->
    re:replace(Text, "memory = [0-9]+|[0-9]+ bytes$", "", [global, multiline, {return, list}]).

%% Report §11.2 *The attached shell*, §11.8: an attached shell's end the
%% guide shows, Shown, its last prompt and the shell's line under it, Line,
%% held to what the shell printed in line mode, {Out, Err}: its standard
%% output ending the prompt's line, and its standard error the line alone.
-spec ended([string()], {string(), string()}, string()) -> ok.
ended(Shown, {Out, Err}, Line) ->
    ?assertEqual(["> ", Line], Shown),
    ?assertMatch({true, _}, {lists:suffix("\n> \n", Out), Out}),
    ?assertEqual(Line ++ "\n", Err).

%% A job run from Base by its words after `ern`, as a person runs it: its
%% status, its standard output and its standard error. One step of the
%% harness's, its time for one wait bounding a failure, as it bounds a
%% node's end.
-spec job(file:filename(), string()) -> {integer(), string(), string()}.
job(Base, Words) ->
    Err = filename:join(Base, "job.err"),
    Command = lists:flatten(["cd ", Base, " && ", ?ERN, " ", Words, " 2> ", Err]),
    Job = open_port({spawn_executable, "/bin/sh"}, [{args, ["-c", Command]}, exit_status, binary]),
    {Status, Out} = ern_harness:collected(Job, 1),
    {ok, Said} = file:read_file(Err),
    {Status, binary_to_list(Out), binary_to_list(Said)}.

%% Whether Out is the lines a console shows, a line that ends in `...` the
%% start of its line.
printed(Shown, Out) ->
    Lines = lines(Out),
    ?assertEqual(length(Shown), length(Lines)),
    [case string:split(Line, "...", trailing) of
         [Start, ""] -> ?assert(lists:prefix(Start, Written));
         _ -> ?assertEqual(Line, Written)
     end || {Line, Written} <- lists:zip(Shown, Lines)].

%% Report §11.3: `ern config` prints the node's public key in PEM.
-spec keyed(string()) -> ok.
keyed(Out) ->
    ?assertMatch({match, _}, re:run(Out, "\\A-----BEGIN PUBLIC KEY-----\n[A-Za-z0-9+/]+=*\n"
                                         "-----END PUBLIC KEY-----\n\\z")).

lines(Text) ->
    string:lexemes(Text, "\n").

%% Words with each of the guide's paths and names that Paths gives the
%% harness's in its place.
mapped(Words, Paths) ->
    lists:flatten(lists:foldl(fun({Guide, Harness}, Acc) ->
                                      string:replace(Acc, Guide, Harness, all)
                              end, Words, Paths)).

%% Report §12.5: once the node of Dir listens at Port of the loopback
%% interface, which it says once at every start; the harness's time for
%% one wait bounds a failure. A regression test (the log's *The Review's
%% Decisions*): a node with a fixed port said nothing, and the tests dialed
%% it until a dial succeeded.
-spec listens(file:filename(), inet:port_number()) -> ok.
listens(Dir, Port) ->
    ern_harness:says(Dir, "listening on 127.0.0.1:" ++ integer_to_list(Port) ++ "\n").

listening(Dir, Port) ->
    ern_harness:edit(Dir, fun(Conf) ->
                              Conf#{<<"listen">> => ern_harness:address(Port)}
                          end).

mode(File) ->
    {ok, #file_info{mode = Mode}} = file:read_file_info(File),
    Mode band 8#777.
