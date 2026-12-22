%% The shell's host half, src/shell/ern_shell.erl: what its foreign functions
%% answer, without a terminal. The shell run whole is test/ern_shell_tests.erl's.
-module(ern_shell_host_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("builder/include/ern_build.hrl").

%% report §11.1, §4.2: the segment a path component names is the one the
%% path check accepts, since the shell's `:load` completion asks for it
%% rather than restating the rule; a regression test of the one owner
segment_test() ->
    ?assertEqual({'Some', <<"Http">>}, ern_shell:segment(<<"http">>)),
    ?assertEqual({'Some', <<"OrderedSet">>}, ern_shell:segment(<<"ordered_set">>)),
    ?assertEqual('None', ern_shell:segment(<<"Bad">>)).

%% report §11.2, §4.6: the type an input gives a name, `it` among them, is
%% closed as a top-level `let` that is not generalized closes its own, an
%% effect variable left in it none where it stands as a function type's
%% effect, and Never where it stands as a type argument; one a value
%% position holds, or a `receive` that takes anything makes process-only,
%% is still refused, and a lambda that sleeps receives nothing (Appendix
%% E.15). A regression test, written after the fix: the prompt refused a
%% pair of one lambda's type as undetermined, where a module's top-level
%% `let` closes it
input_type_closed_as_a_top_level_let_test() ->
    ern_shell:loaded(#loaded{}),
    Self = self(),
    Pair = <<"List.partition([fn(x : Int) = x], fn(f) = true)">>,
    Inputs = [<<"let p = ", Pair/binary>>, Pair,
              <<"let k = Test.Case(name = \"k\", run = fn() = Test.equal(1, 1))">>,
              <<"let s = List.partition([fn() = self()], fn(f) = true)">>,
              <<"let t = List.partition([fn() = receive { _ -> Unit }], fn(f) = true)">>,
              <<"let w = List.partition([fn() = Clock.sleep(1)], fn(f) = true)">>],
    %% report §11.2: a session's front end runs in a launch, its own screen
    %% the session's, and no local half, whose source root is none
    Main = fun() ->
               Session = ern_shell:start(undefined, self(), {'Path', <<".">>}, {'Path', <<".">>},
                                         false, self()),
               Type = fun(Input) ->
                              case ern_shell:check(Session, {'Prompt', 1}, Input) of
                                  {'Right', {_, Checked}} -> ern_shell:type_text(Checked);
                                  {'Left', Refused} -> Refused
                              end
                      end,
               Self ! {types, [Type(Input) || Input <- Inputs]}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    [OfLet, OfPair, OfCase, OfS, OfT, OfW] = receive {types, Types} -> Types end,
    ?assertEqual(<<"#(List((Int) -> Int), List((Int) -> Int))">>, OfLet),
    ?assertEqual(<<"#(List((Int) -> Int), List((Int) -> Int))">>, OfPair),
    ?assertEqual(<<"Test.Case(Never)">>, OfCase),
    ?assertEqual(<<"#(List(() -> Unit), List(() -> Unit))">>, OfW),
    Undetermined = fun(Name, Text) ->
                           Said = <<"the type of ", Name/binary,
                                    " is not determined by this input">>,
                           ?assertMatch({_, _}, binary:match(Text, Said))
                   end,
    Undetermined(<<"s">>, OfS),
    Undetermined(<<"t">>, OfT).

%% report §11.2's **Inputs**, §4.2: an input whose first token is `use` is
%% read as an expression where `use` ends it, and otherwise as a `use`,
%% refused as a module's `use` is: one that shortens nothing, and one whose
%% target names nothing in scope
use_input_read_by_its_position_test() ->
    ern_shell:loaded(#loaded{}),
    Self = self(),
    Main = fun() ->
               Session = ern_shell:start(undefined, self(), {'Path', <<".">>}, {'Path', <<".">>},
                                         false, self()),
               Self ! {checked, [ern_shell:check(Session, {'Prompt', 1}, Input)
                                 || Input <- [<<"use">>, <<"use Io">>, <<"use Nowhere.Thing">>]]}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    [Alone, Short, Nowhere] = receive {checked, Checked} -> Checked end,
    Says = fun({'Left', Text}, Said) -> ?assertMatch({_, _}, binary:match(Text, Said)) end,
    Says(Alone, <<"[unknown-name] unknown name use">>),
    Says(Short, <<"[use-shortens-nothing] a `use` of Io shortens nothing">>),
    Says(Nowhere, <<"[unknown-module] no module Nowhere.Thing">>).

%% report §11.2: an input is checked against the prelude's environment
%% that the host built once, at its first session, and no session's record
%% holds that environment, so a check reads none of the standard library's
%% files and the record an input copies stays small. A regression test,
%% written after the fix (the log's *A Line-Mode Input's Cost*): the check
%% built the environment at every input, and the record held it, 52,592
%% words. It does not cover what the record holds beside, the session's
%% interfaces, which grow as the session declares
input_checked_against_the_prelude_built_once_test() ->
    ern_shell:loaded(#loaded{}),
    Self = self(),
    Main = fun() ->
               Session = ern_shell:start(undefined, self(), {'Path', <<".">>}, {'Path', <<".">>},
                                         false, self()),
               Prelude = {ern_typecheck, prelude_env, 0},
               1 = erlang:trace_pattern(Prelude, true, [call_count]),
               Answers = [element(1, ern_shell:check(Session, {'Prompt', Count}, <<"1">>))
                          || Count <- [1, 2, 3]],
               {call_count, Built} = erlang:trace_info(Prelude, call_count),
               1 = erlang:trace_pattern(Prelude, false, [call_count]),
               Self ! {checked, Answers, Built, erts_debug:flat_size(Session)}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    {Answers, Built, Words} = receive {checked, A, B, W} -> {A, B, W} end,
    ?assertEqual(['Right', 'Right', 'Right'], Answers),
    ?assertEqual(0, Built),
    ?assert(Words < 5000).

%% report §11.2: the node makes one load or reload at a time, and one that
%% comes while another session's runs waits for it to end. The node's
%% lock is granted in the order its holder received the asks, the next as
%% its taker lets it go or ends. Other tests' sessions may take the lock
%% meanwhile, so the order is read among this test's takers alone; that
%% the next takes it with no wait between is not read here, since a time
%% would bound it
node_lock_taken_in_order_as_it_is_let_go_test() ->
    ok = ern_shell:node_locked(fun() -> ok end),
    Holder = ets:info(ern_shell, owner),
    Session = trace:session_create(?MODULE, self(), []),
    1 = trace:process(Session, Holder, true, ['receive']),
    try
        A = lock_taker(Holder, a),
        ?assertEqual({taken, a, A}, next_taken()),
        B = lock_taker(Holder, b),
        W = lock_taker(Holder, w),
        C = lock_taker(Holder, c),
        exit(W, kill),
        A ! go,
        ?assertEqual({taken, b, B}, next_taken()),
        exit(B, kill),
        ?assertEqual({taken, c, C}, next_taken()),
        MonitorRef = erlang:monitor(process, C),
        C ! go,
        receive {'DOWN', MonitorRef, process, C, normal} -> ok end
    after
        trace:session_destroy(Session)
    end.

%% A process that asks for the node's lock, says it took it, and lets it
%% go when told, given once the holder has received its ask.
lock_taker(Holder, Name) ->
    Self = self(),
    Taker = spawn(fun() ->
                          ern_shell:node_locked(fun() ->
                                                        Self ! {taken, Name, self()},
                                                        receive go -> ok end
                                                end)
                  end),
    receive {trace, Holder, 'receive', {lock, Taker, _}} -> Taker end.

next_taken() ->
    receive {taken, _, _} = Taken -> Taken end.

%% report §11.2's **Editing**: `Enter` takes another line where the
%% parser cannot finish the input, one whose last token is a `.` among
%% them, as `1 +`. Written with the fix: an input that ended in a `.` ran,
%% and was refused
dot_last_takes_another_line_test() ->
    ?assert(ern_shell:needs_more(<<"q.">>)),
    ?assert(ern_shell:needs_more(<<"Io.">>)),
    ?assert(ern_shell:needs_more(<<"1 +">>)),
    ?assertNot(ern_shell:needs_more(<<"q.x">>)).

%% report §11.2's **Inputs**, §5.5, §6.2: a `let` with `<-` gives its names
%% the type a `let` with `=` gives, a spawned function's mailbox type that
%% nothing fixed `Never`, on a peer too; the rest the session stands for
%% fixes nothing.
%% And report §11.5: a `let` whose pattern is not a name, or that has
%% `<-`, is refused where its syntax error stands, and not at the pattern.
%% Written with the fix: the `<-` was refused as undetermined, or on a peer
%% as `crossing-type-variable`, and the
%% errors were placed at the pattern, `expected a name instead of `#(``,
%% or at the `<-` as a top-level `let`'s
let_input_read_as_a_blocks_test() ->
    ern_shell:loaded(#loaded{}),
    Self = self(),
    Inputs = [<<"let w <- Right(spawn(fn() = Unit))">>,
              <<"let far <- Peer.spawn(\"foo\", fn() = Unit, 2000)">>,
              <<"let #(x, y) = #(1 2)">>,
              <<"let [h, t] = [1 2]">>,
              <<"let v <- Right(1 2)">>],
    Main = fun() ->
               Session = ern_shell:start(undefined, self(), {'Path', <<".">>}, {'Path', <<".">>},
                                         false, self()),
               Self ! {checked, [ern_shell:check(Session, {'Prompt', 1}, Input)
                                 || Input <- Inputs]}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    [Arrow, Far, Tuple, List, Bound] = receive {checked, Checked} -> Checked end,
    ?assertMatch({'Right', _}, Arrow),
    ?assertMatch({'Right', _}, Far),
    Says = fun({'Left', Text}, Said) -> ?assertMatch({_, _}, binary:match(Text, Said)) end,
    Says(Tuple, <<"input 1:1:19: [unexpected-token] the integer `2` cannot follow an"
                  " expression">>),
    Says(List, <<"input 1:1:17: [unexpected-token] the integer `2` cannot follow an"
                 " expression">>),
    Says(Bound, <<"input 1:1:18: [unexpected-token] the integer `2` cannot follow an"
                  " expression">>).
