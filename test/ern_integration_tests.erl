%% The toolchain as a user runs it, through bin/ern: the examples and the
%% test programs built and run, their output compared as a multiset of lines with
%% fixtures/outputs/<name>.out, since prints from different processes interleave
%% by scheduling; the launcher, the signals and the streams; `Os`; and the
%% libraries' builds. Run from this directory by its Makefile. The helpers
%% that run a command and build are exported for ern_manual_tests and
%% ern_install_tests, the manual pages' tests and the installation's, which
%% run as parts of their own.
-module(ern_integration_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

-export([del/1, unstamped_lines/1, block/2, shown/2, quotes/2, build/1, sh/1, sh/2, succeed/1,
         succeed/2]).

%% Report §11.1: an example compiled into test/build, the libraries' builds
%% on its load path as on every job's (Appendix G), libs/ansi among them,
%% which snake writes with (Appendix G.3).
-define(BUILD, "--source-root ../examples --build-root build ").

%% A program kept for the tests, compiled into test/build.
-define(BUILD_PROGRAM, "--source-root fixtures/programs --build-root build ").

%% Report §11.2: the time a line of standard error begins with where it is
%% a file or a pipe.
-define(STAMP, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z ").

%% The programs kept for the tests. Each example is built and run, or
%% connected to, by a test of its own below, snake but played by
%% ern_terminal_tests.
-define(PROGRAMS, ["counter", "upgrade", "pingpong", "stack", "patterns", "kv_parser"]).

%% report §8.1, §8.6, §11.1, §11.2, and per program: §6.4 (pingpong),
%% §6.6 (counter), §6.10 (upgrade), §5.10 (patterns), §5.5 (kv_parser),
%% §4.4 (stack)
%% Each program is compiled and run apart from the others, so they run in
%% parallel.
programs_test_() ->
    {inparallel,
     [{Name, ern_harness:counted_test({waits, 2},
              fun() -> program(?BUILD_PROGRAM ++ "fixtures/programs/", Name) end)}
      || Name <- ?PROGRAMS]}.

program(Build, Name) ->
    0 = build(Build ++ Name ++ ".ern"),
    {0, Output} = sh("../bin/ern run build/" ++ Name ++ ".erc"),
    ?assertEqual(expected(Name), unstamped(sorted_lines(Output))).

%% report §11.1: the echo measurement, kept for the tests, compiles as `ern
%% build` compiles a program; it prints timings, so it is compiled alone.
compiles_test_() ->
    ern_harness:counted_test({waits, 1}, fun compiles/0).

compiles() ->
    0 = build(?BUILD_PROGRAM ++ "fixtures/programs/echo.ern"),
    ?assert(filelib:is_regular("build/echo.erc")).

%% report §2.2: an example's doc block is read as the toolchain's lexer
%% reads it, a comment before it and one among its lines left out, so its
%% runs are found; and a span a line break parts in a list item, the item's
%% next line indented, is quoted. A regression test, written after the
%% helpers.
doc_read_as_lexed_test() ->
    Dir = "build/doc_read",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    Path = Dir ++ "/x.ern",
    ok = file:write_file(Path, <<"// lead\n"
                                 "\n"
                                 "//! X: a program\n"
                                 "// a note among\n"
                                 "//! Run it:\n"
                                 "//!\n"
                                 "//!     $ ern run x.erc\n"
                                 "//!     x\n"
                                 "//!\n"
                                 "//! - an item that quotes `the peer c\n"
                                 "//!   connected`\n"
                                 "\n"
                                 "export fn main() : Unit = Io.println(\"x\")\n">>),
    Lines = doc_lines(Path),
    ?assertEqual([[<<"$ ern run x.erc">>, <<"x">>]], blocks(Lines, [])),
    ?assert(is_quoted(Lines, "the peer c connected")).

%% report §8.1, §11.1, §11.2: hello as its doc block runs it. A regression
%% test, written with the example.
hello_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 0], as_shown("hello.ern")) end).

%% report §8.1, §8.6, Appendix E.17, E.23: wc counts the files its
%% command line names, a total last, as its doc block runs it; a file it
%% cannot read is named on standard error and the status is 1; with no
%% file it says how it is called and the status is 2. A regression test,
%% written with the example. A last line with no line feed counts for no
%% line, as `wc` counts it: a regression test, written after the fix,
%% which counted it. A line that ends with a carriage return and a line
%% feed counts too: a regression test, which counted none (report Appendix
%% E.5). Its steps: the doc block's three commands, the build here and
%% four runs.
wc_test_() ->
    ern_harness:counted_test({waits, 8}, fun wc/0).

wc() ->
    ?assertEqual([0, 0, 0], as_shown("wc.ern")),
    0 = build(?BUILD ++ "../examples/wc.ern"),
    ?assertEqual({1, <<"wc: fixtures/input/absent.txt: no such file or directory\n"
                       "2 5 24 fixtures/input/two_lines.txt\n2 5 24 total\n">>},
                 sh("../bin/ern run build/wc.erc fixtures/input/absent.txt"
                    " fixtures/input/two_lines.txt")),
    ?assertEqual({2, <<"usage: wc file...\n">>}, sh("../bin/ern run build/wc.erc")),
    ?assertEqual({0, <<"1 3 13 fixtures/input/unended.txt\n1 3 13 total\n">>},
                 sh("../bin/ern run build/wc.erc fixtures/input/unended.txt")),
    ok = file:write_file("build/crlf_lines.txt", <<"a\r\nb\r\n">>),
    ?assertEqual({0, <<"2 2 6 build/crlf_lines.txt\n2 2 6 total\n">>},
                 sh("../bin/ern run build/wc.erc build/crlf_lines.txt")).

%% report §12.1, E.16: without a terminal snake has no keys, so it says so
%% and ends with status 1 before it draws. A regression test: it drew a
%% frame and ended with status 0
snake_without_terminal_test_() ->
    ern_harness:counted_test({waits, 2},
     fun() ->
         0 = build(?BUILD ++ "../examples/snake.ern"),
         ?assertEqual({1, <<"snake needs a terminal, since its keys are the game's input\n">>},
                      sh("../bin/ern run build/snake.erc < /dev/null"))
     end).

%% report Appendix E.24, examples/snake.ern: snake's own tests, which `ern
%% test` runs: two turns within a tick do not reverse the last move,
%% and an apple goes on a free cell. Regression tests: two quick keys made
%% a U-turn that killed the snake, and an apple could land on the snake
snake_own_tests_test_() ->
    ern_harness:counted_test({waits, 2},
     fun() ->
         0 = build("--source-root ../examples --build-root build/snake_own"
                   " ../examples/snake.ern"),
         {0, Output} = sh("../bin/ern test build/snake_own/snake.erc"),
         Lines = [Line || Line <- binary:split(Output, <<"\n">>, [global]), Line =/= <<>>],
         ?assertEqual(2, length([Line || Line <- Lines,
                                         binary:match(Line, <<": passed">>) =/= nomatch]))
     end).

%% report §6.5, §6.6, §6.9, Appendix E.22: services as its doc block runs
%% it: a take of more than the store holds faults the store, the call
%% waiting on it answering nothing, and RestForOne restarts it with the two
%% services spawned after it, each answering from its first state, the
%% fault's line naming the store's declaration;
%% `main`'s restart monitor tells it of the restart, at which it asks the
%% new run. The lines are compared as a multiset, since the restart's line
%% may follow the answer after it and standard error's have no place among
%% standard output's. Then an audit of two changes, and a line that is no
%% command, answered with the commands. A regression test, written with the
%% example; a command that asks the audit before the restart is done is not
%% covered.
%%
%% Then four takes that fault within the group's limit's ten seconds, the
%% input left open so that only the store's end ends the program: a
%% restart is said with the store holding nothing, the group ends past its
%% limit, and `main` says the store has ended with the `Down`'s reason, as
%% the doc block quotes it, and ends with status 1. How many restarts are
%% said is not compared: a `Restarted` not yet placed when the group kills
%% the store ends with it (report §6.9). A regression test of each: the
%% restart's line ended at "holds", and `main` answered nothing after the
%% store's end and never ended. Its steps: the block's three commands, the
%% build here and the two runs.
services_test_() ->
    ern_harness:counted_test({waits, 6}, fun services/0).

services() ->
    ?assertEqual([0, 0, 0], as_shown("services.ern", fun lists:sort/1)),
    0 = build(?BUILD ++ "../examples/services.ern"),
    ?assertEqual({0, <<"pears: 5\napples: 1\naudit: #1 add pears 5, #2 add apples 1\n"
                       "commands: add KEY COUNT, take KEY COUNT, count KEY, audit\n">>},
                 sh("printf 'add pears 5\\nadd apples 1\\naudit\\nsell pears 1\\n'"
                    " | ../bin/ern run build/services.erc")),
    Ended = <<"the store has ended, past its group's limit: Killed">>,
    ?assert(quotes("services.ern", Ended)),
    Open = open_port({spawn, "../bin/ern run build/services.erc 2>/dev/null"},
                     [exit_status, binary]),
    true = port_command(Open, lists:duplicate(4, "take apples 1\n")),
    {1, Output} = ern_harness:collected(Open, 1),
    Lines = [Line || Line <- binary:split(Output, <<"\n">>, [global]), Line =/= <<>>],
    ?assertEqual({4, true, Ended},
                 {length([Line || <<"take apples 1: no answer">> = Line <- Lines]),
                  lists:member(<<"the store restarted, and holds nothing">>, Lines),
                  lists:last(Lines)}).

%% report §5.4, §6.3, §6.6, §8.6, §11.2, §12.4: the dining philosophers as
%% the doc block runs them, each run ending in the deadlock's report, the
%% processes left waiting listed by their sites, frames and callees, and
%% status 1. A regression test, written with the example.
philosophers_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 1], as_shown("philosophers.ern")) end).

%% report §6.7, §8.7, Appendix E.21, E.27: mandelbrot as its doc block runs
%% it alone, a node that lists no peer, every row computed here. Its run on
%% two nodes is ern_nodes_tests' mandelbrot_test_. A regression test,
%% written with the example.
mandelbrot_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 0], as_shown("mandelbrot.ern")) end).

%% report §8.7, Appendix E.27: sharded_store as its doc block runs it
%% alone, a node that lists no peer and so holds no shard, status 1. Its
%% run on three nodes is ern_nodes_tests' sharded_store_test_. A regression
%% test, written with the example.
sharded_store_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 1], as_shown("sharded_store.ern")) end).

%% report §8.7, Appendix E.27: remote_counter as its doc block runs it
%% alone, without `--config-dir`, its find answering NotListed. Its run on
%% two nodes is ern_nodes_tests' remote_counter_test_. A regression test,
%% written with the example.
remote_counter_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 0], as_shown("remote_counter.ern")) end).

%% report §3.10, §4.9, §5.6, Appendix E.2, E.3, E.26: word_frequency as its
%% doc block runs it, counting the words of the file its command line names
%% in both maps, the ordered map's alphabetically and the hash map's in an
%% order E.3 leaves unspecified, so that line is compared as a set of
%% counts, and naming the two most frequent, of two seen as often the first
%% in order; with no file it says how it is called, status 2, and a file it
%% cannot read is named on standard error, status 1. A regression test,
%% written with the example. Its steps: the doc block's three commands, the
%% build here and two runs.
word_frequency_test_() ->
    ern_harness:counted_test({waits, 6}, fun word_frequency/0).

word_frequency() ->
    ?assertEqual([0, 0, 0], as_shown("word_frequency.ern", fun hashed_as_set/1)),
    0 = build(?BUILD ++ "../examples/word_frequency.ern"),
    ?assertEqual({2, <<"usage: word_frequency file\n">>},
                 sh("../bin/ern run build/word_frequency.erc")),
    ?assertEqual({1, <<"word_frequency: fixtures/input/absent.txt: no such file or directory\n">>},
                 sh("../bin/ern run build/word_frequency.erc fixtures/input/absent.txt")).

%% report §6.10, §8.7, §11.1, Appendix E.28: the upgrade example's second
%% build, built as a directory and run without `--config-dir`, as its doc
%% block runs it: it has no peer and moves a counter of its own. Its two
%% builds on two nodes are ern_nodes_tests' upgrade_example_test_. A
%% regression test, written with the example.
upgrade_example_test_() ->
    ern_harness:counted_test({waits, 2},
                             fun() -> ?assertEqual([0, 0], as_shown("upgrade/v2/counter.ern"))
                             end).

%% examples/interpreter.ern: the interpreter reads stdin and ends at end of
%% input. Its doc block's run shows the point of the program: an
%% expression that does not terminate is killed after two seconds, and the
%% next still works. The fixture's lines hold a function as a value, its
%% application, and lines that do not parse. An application's argument that
%% does not parse is the line's error, `f (1 +` an end of input: a
%% regression test, written after the fix, which read it as no argument and
%% said `unexpected (`. A number the host cannot hold, which `String.toInt`
%% answers `None` for, is the line's error too: a regression test, where the
%% lexer faulted; the test writes that line, past a million digits.
%% report §6.9 (monitor), §8.2 (Io's stdin), Appendix E.1 (Io.readLine),
%% Appendix E.5 (String.toInt). Its steps: the doc block's three commands,
%% the build here and two runs.
interpreter_test_() ->
    ern_harness:counted_test({waits, 6}, fun interpreter/0).

interpreter() ->
    ?assertEqual([0, 0, 0], as_shown("interpreter.ern")),
    0 = build(?BUILD ++ "../examples/interpreter.ern"),
    {0, Output} = sh("../bin/ern run build/interpreter.erc < fixtures/input/interpreter.in"),
    ?assertEqual(expected("interpreter"), sorted_lines(Output)),
    Long = "build/interpreter_long.in",
    ok = file:write_file(Long, ["1 + 2\n1 + ", lists:duplicate(1300000, $9), "\n3 * 4\n"]),
    {0, LongOutput} = sh("../bin/ern run build/interpreter.erc < " ++ Long),
    ?assertEqual([<<"3">>, <<"number too large at 4">>, <<"12">>],
                 binary:split(LongOutput, <<"\n">>, [global, trim])).

%% examples/file_sync.ern: the syncer runs until it is stopped, so the
%% harness makes its two directories as its doc block does, each command of
%% the block before its run printing nothing, lets it run, stops it, and
%% reads the directories back. One file on each side crosses, and the pair
%% that differs leaves a conflict beside the newer copy, the one line the
%% block shows the run printing. The test stops it by termination, which
%% ends it as a return of `main` does, its output written, where the block
%% stops it with `C-c`, the host's interrupt, which ends it at once.
%% report §8.2 (Fs's reference), §6.6 (Address.call), Appendix E.17 (Fs.list)
%% Its steps: the block's seven commands before its run, its own tests'
%% run, run_for/4's wait and the end.
file_sync_test_() ->
    ern_harness:counted_test({waits, 10}, fun file_sync/0).

file_sync() ->
    Example = shown_copy("file_sync.ern"),
    {Made, [{<<"cd sync">>, []}, {Run, Printed}]} =
        lists:splitwith(fun({Command, _}) -> Command =/= <<"cd sync">> end,
                        runs("file_sync.ern")),
    [?assertEqual({Command, [], {0, <<>>}},
                  {Command, Shown, sh(launched(Command), [{cd, Example}])})
     || {Command, Shown} <- Made],
    %% its own tests: a peer's path is stored only where it names a file in
    %% the directory, a regression test: a peer's `../x` was written outside
    %% it
    ?assertEqual({0, <<"a peer's path is stored only where it names a file here: passed\n"
                       "1 case, 0 failed\n">>},
                 sh(launched(<<"ern test file_sync.erc">>), [{cd, Example}])),
    Dir = filename:join(Example, "sync"),
    Mtime = fun(Relative) ->
                {ok, #file_info{mtime = Seconds}} = file:read_file_info(Dir ++ Relative,
                                                                        [{time, posix}]),
                Seconds
            end,
    %% stopped once both directories are as the checks below read them,
    %% since how long a pass takes is the host's: a file stored is asked
    %% for with its time, since the end stops a writer that has not yet
    %% set it
    Synced = fun() ->
                 has_printed(Dir, <<"conflict: notes.txt">>)
                     andalso file:read_file(Dir ++ "/b/greeting.txt") =:= {ok, <<"hello from a\n">>}
                     andalso file:read_file(Dir ++ "/a/other.txt") =:= {ok, <<"only in b\n">>}
                     andalso file:read_file(Dir ++ "/a/notes.txt") =:= {ok, <<"new note\n">>}
                     andalso filelib:is_regular(Dir ++ "/b/notes.txt.conflict")
                     andalso Mtime("/a/greeting.txt") =:= Mtime("/b/greeting.txt")
                     andalso Mtime("/b/other.txt") =:= Mtime("/a/other.txt")
             end,
    {Status, Output} = run_for(Dir, launched(Run), Synced, "TERM"),
    %% report §8.6, §12.4, §11.2: the signal ends the program as returning from main
    %% does, so what was written is there and the runtime says nothing of its
    %% own, and the status is 128 plus the signal's number
    ?assertEqual(143, Status),
    ?assertEqual(Printed, Output),
    ?assertEqual({ok, <<"hello from a\n">>}, file:read_file(Dir ++ "/b/greeting.txt")),
    ?assertEqual({ok, <<"only in b\n">>}, file:read_file(Dir ++ "/a/other.txt")),
    %% b's copy is the newer one, so a takes it and b keeps its own beside the conflict
    ?assertEqual({ok, <<"new note\n">>}, file:read_file(Dir ++ "/a/notes.txt")),
    ?assert(filelib:is_regular(Dir ++ "/b/notes.txt.conflict")),
    %% a file stored takes its source's time, so that the next pass finds it
    %% as it was recorded and does not send it back; a regression test, the
    %% two sides rewrote each other every pass
    ?assertEqual(Mtime("/a/greeting.txt"), Mtime("/b/greeting.txt")),
    ?assertEqual(Mtime("/b/other.txt"), Mtime("/a/other.txt")).

%% file_sync: a file from the peer is checked against the file here as it
%% stands when the file arrives, before the first listing too. A regression
%% test, written after the fix: b's listing, slowed by fifty files more,
%% came after a's older notes.txt, which then replaced b's newer copy with
%% no conflict. It does not reach a file changed here between two listings,
%% which the same reading covers. Its steps: the build, run_for/4's wait and
%% the end.
file_sync_first_listing_test_() ->
    ern_harness:counted_test({waits, 3}, fun file_sync_first_listing/0).

file_sync_first_listing() ->
    %% a build root of its own, since file_sync_test_ builds beside it
    0 = build("--source-root ../examples --build-root build/first ../examples/file_sync.ern"),
    Dir = "build/file_sync_first",
    ok = reset(Dir),
    ok = file:write_file(Dir ++ "/a/notes.txt", <<"old note\n">>),
    ok = file:write_file(Dir ++ "/b/notes.txt", <<"new note\n">>),
    [ok = file:write_file(Dir ++ "/b/" ++ integer_to_list(Number) ++ ".txt", <<"x\n">>)
     || Number <- lists:seq(1, 50)],
    ok = make_older(Dir ++ "/a/notes.txt"),
    Synced = fun() ->
                 has_printed(Dir, <<"conflict: notes.txt">>)
                     andalso file:read_file(Dir ++ "/b/notes.txt.conflict")
                             =:= {ok, <<"old note\n">>}
                     andalso file:read_file(Dir ++ "/a/notes.txt") =:= {ok, <<"new note\n">>}
             end,
    {Status, Output} = run_for(Dir, "../../../bin/ern run ../first/file_sync.erc", Synced, "TERM"),
    ?assertEqual(143, Status),
    ?assert(lists:member(<<"conflict: notes.txt">>, Output)),
    ?assertEqual({ok, <<"new note\n">>}, file:read_file(Dir ++ "/b/notes.txt")),
    ?assertEqual({ok, <<"old note\n">>}, file:read_file(Dir ++ "/b/notes.txt.conflict")),
    ?assertEqual({ok, <<"new note\n">>}, file:read_file(Dir ++ "/a/notes.txt")).

reset(Dir) ->
    ok = del(Dir),
    ok = filelib:ensure_path(Dir ++ "/a"),
    ok = filelib:ensure_path(Dir ++ "/b").

%% The file's modification time set two hours back, so that its copy in the
%% other directory is the newer.
make_older(File) ->
    Older = calendar:gregorian_seconds_to_datetime(
              calendar:datetime_to_gregorian_seconds(calendar:local_time()) - 7200),
    file:change_time(File, Older).

%% A directory removed whole, each directory under it made writable first,
%% since a test that ended early, its time run out, may leave one
%% read-only, and nothing in one can be removed: the install test's
%% `closed`, so left, stopped the next run's cleanup with `eexist`.
-spec del(file:filename()) -> ok.
del(Dir) ->
    opened(Dir),
    case file:del_dir_r(Dir) of
        ok -> ok;
        {error, enoent} -> ok
    end.

%% Each directory under Path, Path among them, made writable and readable by
%% its owner, a link left as it is.
opened(Path) ->
    case file:read_link_info(Path) of
        {ok, #file_info{type = directory, mode = Mode}} ->
            ok = file:change_mode(Path, Mode bor 8#700),
            {ok, Names} = file:list_dir_all(Path),
            lists:foreach(fun(Name) -> opened(filename:join(Path, Name)) end, Names);
        _ ->
            ok
    end.

%% del/1 removes a tree that holds a read-only directory with a file in it,
%% as a test that ran out of time leaves one. A regression test, written
%% after the install test's `closed` stopped the next run's cleanup with
%% `eexist`; a directory another user owns is not covered.
del_read_only_test() ->
    Dir = filename:absname("build/del_read_only"),
    ok = del(Dir),
    ok = filelib:ensure_path(Dir ++ "/closed/x"),
    ok = file:write_file(Dir ++ "/closed/x/file", <<"held\n">>),
    ok = file:change_mode(Dir ++ "/closed", 8#555),
    ok = del(Dir),
    ?assertNot(filelib:is_dir(Dir)).

%% A program that runs until it is stopped: started in Dir, its standard
%% output and standard error written to run.out there, and stopped with the
%% signal named once Until() holds. Until is asked again at each change of
%% the files under Dir, a line the program writes among them, so that a
%% test can wait for a file the program writes without a word. Where it
%% does not hold within one step of the harness's
%% (ern_harness:wait_ms/0), the signal is sent then, and the test's
%% checks say what did not come. Its status and its output are returned.
%% The wait for Until is one step of the harness's, and the program's end
%% another, after the signal (ended/2) or before it.
run_for(Dir, Command, Until, Signal) ->
    ern_harness:step({run_for, Command}),
    Out = filename:join(Dir, "run.out"),
    %% an earlier run's output goes first, since Until may read it before
    %% the program has written anything
    _ = file:delete(Out),
    Changes = changes(Dir),
    Program = open_port({spawn, Command ++ " > run.out 2>&1"}, [exit_status, {cd, Dir}]),
    Deadline = erlang:monotonic_time(millisecond) + ern_harness:wait_ms(),
    Waited = waited(Changes, Program, Until, Deadline),
    port_close(Changes),
    Status = case Waited of
                 {ended, Ended} ->
                     ern_harness:step({ended, Program}),
                     Ended;
                 due ->
                     {os_pid, ProcessNumber} = erlang:port_info(Program, os_pid),
                     _ = os:cmd("kill -" ++ Signal ++ " " ++ integer_to_list(ProcessNumber)),
                     ended(Program, ProcessNumber)
             end,
    {ok, Output} = file:read_file(Out),
    {Status, sorted_lines(Output)}.

%% The status of the program the port Program runs, once it has ended
%% after its signal, or once it is killed one step of the harness's later,
%% 137, so that a program that does not end at its signal fails the test
%% and is not left running: one step.
ended(Program, ProcessNumber) ->
    ern_harness:step({ended, Program}),
    receive
        {Program, {exit_status, Status}} -> Status
    after ern_harness:wait_ms() ->
        _ = os:cmd("kill -KILL " ++ integer_to_list(ProcessNumber)),
        receive {Program, {exit_status, Status}} -> Status end
    end.

%% The signal due once Until() holds, asked again at each change the port
%% Changes says, or once the deadline has come; ended where the program the
%% port Program runs has ended first.
waited(Changes, Program, Until, Deadline) ->
    case Until() of
        true ->
            due;
        false ->
            receive
                {Changes, {data, {eol, <<"changed">>}}} ->
                    waited(Changes, Program, Until, Deadline);
                {Program, {exit_status, Status}} ->
                    {ended, Status}
            after max(0, Deadline - erlang:monotonic_time(millisecond)) ->
                due
            end
    end.

%% A port that says `changed` at each change of the files under Dir, once
%% it watches them (ern_changes.py).
changes(Dir) ->
    Changes = open_port({spawn, "./ern_changes.py " ++ Dir}, [{line, 16}, binary, exit_status]),
    receive
        {Changes, {data, {eol, <<"ready">>}}} -> Changes;
        {Changes, {exit_status, Status}} -> erlang:error({not_watched, Dir, Status})
    end.

%% Whether the program run_for/4 runs in Dir has printed Line whole.
has_printed(Dir, Line) ->
    case file:read_file(filename:join(Dir, "run.out")) of
        {ok, Output} -> lists:member(Line, sorted_lines(Output));
        {error, enoent} -> false
    end.

%% report §8.6, §12.4, §11.2: the host's hangup ends a program as its termination
%% does, printing nothing, with status 128 plus the signal's number. A
%% regression test: the hangup was ignored, and the program ran on. The
%% hangup is sent once the program has said it runs, as signal_end's are.
%% Its steps: the build, run_for/4's wait and the end.
hangup_test_() ->
    ern_harness:counted_test({waits, 3}, fun hangup/0).

hangup() ->
    Dir = "build/hangup",
    ok = filelib:ensure_path(Dir),
    %% the program's timer keeps its wait from being a deadlock (report
    %% §8.6), and is one step of the harness's: run_for/4 sends the hangup
    %% within its own step, begun before the timer was, so the timer never
    %% comes first
    ok = file:write_file(Dir ++ "/waits.ern",
                         ["export fn main() : Unit receiving Never = {\n"
                          "    Io.println(\"running\");\n"
                          "    Clock.sleep(", ern_harness:wait_ms_text(), ");\n"
                          "    Io.println(\"late\")\n"
                          "}\n"]),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/waits.ern"),
    ?assertEqual({129, [<<"running">>]},
                 run_for(Dir, "../../../bin/ern run waits.erc",
                         fun() -> has_printed(Dir, <<"running">>) end, "HUP")).

%% report §10, §11.8: a program that exhausts the host's memory ends at
%% once, the process that monitored the one that grew never told, with
%% status 1 and the host's message, and no crash dump is left in the working
%% directory. The limit is the shell's on the virtual memory, which the host
%% meets within a second. A regression test (the log's *The Full Review's
%% Questions, One by One*): the guide called it a fault of one process, and
%% the host wrote its dump where the program ran. Under `make sanitize` the
%% helper is built with the address sanitizer, whose shadow memory no limit
%% on the virtual memory admits, so the helper itself fails at start; the
%% test runs where the helper is the plain build, in `make test-full`
out_of_memory_test_() ->
    case os:getenv("ASAN_OPTIONS") of
        false -> ern_harness:counted_test({waits, 2}, fun out_of_memory/0);
        _ -> []
    end.

out_of_memory() ->
    Dir = "build/out_of_memory",
    ok = filelib:ensure_path(Dir),
    _ = file:delete(Dir ++ "/erl_crash.dump"),
    ok = file:write_file(Dir ++ "/grows.ern",
                         "type Msg = Ended(Down)\n"
                         "fn grow(list : List(Int)) : Unit = grow(List.range(1, 1000) <> list)\n"
                         "export fn main() : Unit receiving Msg = {\n"
                         "    let _ = spawnMonitored(fn() = grow([]), Ended);\n"
                         "    receive { Ended(_) -> Io.println(\"main was told\") }\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/grows.ern"),
    {Status, Output} = sh("sh -c 'cd " ++ Dir ++ " && ulimit -v 3000000"
                          " && ../../../bin/ern run grows.erc'"),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"Cannot allocate">>)),
    ?assertEqual(nomatch, binary:match(Output, <<"main was told">>)),
    ?assertNot(filelib:is_regular(Dir ++ "/erl_crash.dump")).

%% report §12, Appendix E.17, E.18, E.23, G.6, G.8: at the operating
%% system's limit of open files, which `ulimit -n` makes small, each request
%% that would open a file answers the host's refusal, `Left(Other("too many
%% open files"))`: `Tcp.listen`, `Tcp.connect`, `Tcp.accept` with a
%% connection waiting, `Fs.read`, `Fs.list`, `Fs.open`, `Os.start`,
%% `Os.startTerminal` and `Os.run`, the open's written with the code; a
%% library's host module and a shim's, called first at the limit, answer,
%% `Base64`'s loaded with its unit and `Json`'s with the runtime; a fault is
%% reported, its time and its trace, with nothing of the host's beside it,
%% and its `Down` delivered; a run's first `Tcp.listenTls` answers the
%% host's reason, which names a file of its own as not found (E.18); and
%% once three listeners are closed and ended, the waiting connection is
%% accepted and TLS starts.
%%
%% A regression test, written after the fix: the accept neither answered
%% nor ended, `Os.start` faulted as its helper's failure, and a fault's
%% report crashed the host's formatter. It does not cover a node at the
%% limit, whose acceptor the host's `net_kernel` restarts at once
%% (docs/otp_bugs.md, 14), a TLS handshake at the limit, nor the system's
%% own limit of files, `enfile`.
file_limit_test_() ->
    ern_harness:counted_test({waits, 2}, fun file_limit/0).

file_limit() ->
    Dir = "build/file_limit",
    ok = filelib:ensure_path(Dir ++ "/"),
    #{server := {Certificate, Key}} = ern_tcp_tests:pki(),
    {ok, _} = file:copy(Certificate, Dir ++ "/cert.pem"),
    {ok, _} = file:copy(Key, Dir ++ "/key.pem"),
    ok = file:write_file(Dir ++ "/limit.ern", <<"
// Listeners opened until the host refuses one, which is said, each kept, so
// that the run's files stay at the operating system's limit.
fn filled(listeners : List(Address(Tcp.ListenerMsg))) : List(Address(Tcp.ListenerMsg)) =
    match Tcp.listen(\"127.0.0.1\", 0) {
        Right(listener) -> filled(listener :: listeners)
      | Left(error) -> {
            Io.println(\"listen: \" <> Io.show(error));
            listeners
        }
    }

// What an open answered, its socket, its listener or its open file left
// out.
fn opened(answer : Either(Io.Error, Address(m))) : Either(Io.Error, Unit) =
    Either.map(answer, fn(_) = Unit)

fn closed(listener : Address(Tcp.ListenerMsg)) : Unit receiving Down = {
    monitor(Process.fromAddress(listener), fn(down) = down);
    Tcp.closeListener(listener);
    receive { _ -> Unit }
}

fn tls() : Either(Io.Error, Unit) =
    opened(Tcp.listenTls(\"127.0.0.1\", 0, Path.join([\"cert.pem\"]), Path.join([\"key.pem\"])))

// A connection to the door, made before the limit, then each request at it.
fn knocked(door : Address(Tcp.ListenerMsg), port : Int) : Unit receiving Down = {
    Io.println(\"client: \" <> Io.show(opened(Tcp.connect(\"127.0.0.1\", port, 5000))));
    let listeners = filled([]);
    Io.println(\"connect: \" <> Io.show(opened(Tcp.connect(\"127.0.0.1\", port, 5000))));
    Io.println(\"accept: \" <> Io.show(opened(Tcp.accept(door, 5000))));
    Io.println(\"read: \" <> Io.show(Either.map(Fs.read(Path.join([\"limit.ern\"]), 5000),
                                               fn(_) = Unit)));
    Io.println(\"list: \" <> Io.show(Either.map(Fs.list(Path.join([\".\"]), 5000), fn(_) = Unit)));
    Io.println(\"open: \" <> Io.show(opened(Fs.open(Path.join([\"limit.ern\"]), 5000))));
    let cat = Os.command(\"cat\", []);
    Io.println(\"start: \" <> Io.show(opened(Os.start(cat))));
    let size = Terminal.Size(rows = 24, columns = 80);
    Io.println(\"startTerminal: \" <> Io.show(opened(Os.startTerminal(cat, size))));
    Io.println(\"run: \" <> Io.show(Either.map(Os.run(cat, 5000), fn(_) = Unit)));
    Io.println(\"encode: \" <> Base64.encode(<<1, 2, 3>>));
    Io.println(\"parse: \" <> Io.show(Either.map(Json.parse(\"[1]\"), Json.encode)));
    Io.println(\"listenTls: \" <> Io.show(tls()));
    let _ = spawnMonitored(fn() = Io.println(Int.toString(10 / List.size([]))), fn(down) = down);
    receive { down -> Io.println(\"down: \" <> Io.show(down.reason)) };
    match listeners {
        first :: second :: third :: _ -> {
            closed(first);
            closed(second);
            closed(third);
            Io.println(\"after a close: \" <> Io.show(opened(Tcp.accept(door, 5000))));
            Io.println(\"after a close: \" <> Io.show(tls()))
        }
      | _ -> Unit
    }
}

export fn main() : Unit receiving Down =
    match Tcp.listen(\"127.0.0.1\", 0) {
        Right(door) -> match Tcp.port(door) {
            Right(port) -> knocked(door, port)
          | Left(error) -> Io.println(Io.show(error))
        }
      | Left(error) -> Io.println(Io.show(error))
    }
">>),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/limit.ern"),
    {Status, Output} = sh("sh -c 'cd " ++ Dir ++ " && ulimit -n 64"
                          " && ../../../bin/ern run limit.erc 2> stderr.txt'"),
    ?assertEqual(0, Status),
    Refused = "Io.Other(\"too many open files\")",
    ?assertEqual(["client: Right(Unit)", "listen: " ++ Refused,
                  "connect: Left(" ++ Refused ++ ")", "accept: Left(" ++ Refused ++ ")",
                  "read: Left(" ++ Refused ++ ")", "list: Left(" ++ Refused ++ ")",
                  "open: Left(" ++ Refused ++ ")",
                  "start: Left(" ++ Refused ++ ")", "startTerminal: Left(" ++ Refused ++ ")",
                  "run: Left(" ++ Refused ++ ")", "encode: AQID", "parse: Right(\"[1]\")",
                  "listenTls: Left(Io.Other(\"{ssl,{\\\"no such file or directory\\\","
                  "\\\"ssl.app\\\"}}\"))",
                  "down: Fault(\"division by zero\")", "after a close: Right(Unit)",
                  "after a close: Right(Unit)", ""],
                 string:split(unicode:characters_to_list(Output), "\n", all)),
    {ok, Said} = file:read_file(Dir ++ "/stderr.txt"),
    ?assertMatch({match, _},
                 re:run(Said, "\\A[0-9T:.-]+Z the process <process\\.[0-9]+> of"
                              " Limit\\.knocked:[0-9]+ faulted: division by zero\n"
                              "    erlang:'div'/2\n    Limit\\.knocked:[0-9]+\n\\z")).

%% report Appendix E.18, §12: at the operating system's limit of open files,
%% a `connectTls` whose dial takes the last file, the host's TLS started
%% before by a `listenTls`, fails its handshake, which needs code the host
%% has not loaded, with the host's reason, `Left(Other("undef"))`.
%%
%% A regression test, written after the code, which loaded the host's TLS
%% whole at its first request. It does not cover an accepted socket's
%% handshake in the same window, which answers its read `Left(Closed)`.
tls_window_test_() ->
    ern_harness:counted_test({waits, 2}, fun tls_window/0).

tls_window() ->
    Dir = "build/tls_window",
    ok = filelib:ensure_path(Dir ++ "/"),
    #{server := {Certificate, Key}} = ern_tcp_tests:pki(),
    {ok, _} = file:copy(Certificate, Dir ++ "/cert.pem"),
    {ok, _} = file:copy(Key, Dir ++ "/key.pem"),
    ok = file:write_file(Dir ++ "/window.ern", <<"
// Listeners opened until the host refuses one, which is said, each kept, so
// that the run's files stay at the operating system's limit.
fn filled(listeners : List(Address(Tcp.ListenerMsg))) : List(Address(Tcp.ListenerMsg)) =
    match Tcp.listen(\"127.0.0.1\", 0) {
        Right(listener) -> filled(listener :: listeners)
      | Left(error) -> {
            Io.println(\"listen: \" <> Io.show(error));
            listeners
        }
    }

// The listener closed, once it has ended.
fn closed(listener : Address(Tcp.ListenerMsg)) : Unit receiving Down = {
    monitor(Process.fromAddress(listener), fn(down) = down);
    Tcp.closeListener(listener);
    receive { _ -> Unit }
}

// A connect over TLS to the port, its dial taking the one file a close
// freed.
fn tried(port : Int) : Unit receiving Down =
    match filled([]) {
        first :: _ -> {
            closed(first);
            match Tcp.connectTls(\"127.0.0.1\", port, Tcp.Unverified, 5000) {
                Right(_) -> Io.println(\"connectTls: connected\")
              | Left(error) -> Io.println(\"connectTls: \" <> Io.show(error))
            }
        }
      | [] -> Unit
    }

export fn main() : Unit receiving Down =
    match Tcp.listenTls(\"127.0.0.1\", 0, Path.join([\"cert.pem\"]), Path.join([\"key.pem\"])) {
        Right(door) -> match Tcp.port(door) {
            Right(port) -> tried(port)
          | Left(error) -> Io.println(Io.show(error))
        }
      | Left(error) -> Io.println(Io.show(error))
    }
">>),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/window.ern"),
    {Status, Output} = sh("sh -c 'cd " ++ Dir ++ " && ulimit -n 64"
                          " && ../../../bin/ern run window.erc 2> stderr.txt'"),
    ?assertEqual({0, ["listen: Io.Other(\"too many open files\")",
                      "connectTls: Io.Other(\"undef\")", ""]},
                 {Status, string:split(unicode:characters_to_list(Output), "\n", all)}),
    ?assertEqual({ok, <<>>}, file:read_file(Dir ++ "/stderr.txt")).

%% report §8.6, §12.4, §11.2: the host's interrupt ends a running program at once,
%% printing nothing of its own, with status 128 plus the signal's number.
%% The run is started from here rather than by a shell, which would start
%% it with the interrupt ignored, and interrupted once the program says that
%% it runs, waiting then on a read of its input, which can still deliver.
%% An interrupt that comes while the host starts a port, as it does twice
%% before `main`, leaves a line of OTP's helper on standard error, a defect
%% of OTP's, docs/otp_bugs.md's report 1, a signal that ends the host while
%% it starts a port, and is not covered here. Written after the code, with
%% the sentence of §11.2 that states the status. Its steps: the build, the
%% wait for the program's line and its end.
interrupt_test_() ->
    ern_harness:counted_test({waits, 3}, fun interrupt/0).

interrupt() ->
    Dir = "build/interrupt",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/waits.ern",
                         "export fn main() : Unit = {\n"
                         "    Io.println(\"running\");\n"
                         "    let _ = Io.readLine();\n"
                         "    Io.println(\"late\")\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/waits.ern"),
    Program = open_port({spawn_executable, filename:absname("../bin/ern")},
                        [{args, ["run", "waits.erc"]}, {cd, Dir}, exit_status, stderr_to_stdout,
                         binary]),
    {os_pid, OsPid} = erlang:port_info(Program, os_pid),
    ok = said_line(Program, <<"running\n">>),
    _ = os:cmd("kill -INT " ++ integer_to_list(OsPid)),
    ?assertEqual({130, <<>>}, ern_harness:collected(Program, 1)).

%% report Appendix E.18, §8.6: shout listens on the port the system gives
%% it, which it prints as its doc block shows the line, `PORT` there,
%% answers each line a client sends in capitals, a connection's lines one
%% after another as the block's lines typed to `nc` and their answers, two
%% lines of one write, and a line sent in two writes, and serves until it
%% is stopped. A regression test, written when the example became a server
%% and the doc block's lines when it gained them. A line sent in two writes may
%% reach the server in one read, so the test covers a line that arrives in
%% parts only where the reads part it; it does not cover a line that is no
%% UTF-8 text, nor a connection silent past the server's minute. Its steps:
%% the build, the wait for the server's line, the connection and the five
%% answers.
shout_test_() ->
    ern_harness:counted_test({waits, 8}, fun shout/0).

shout() ->
    0 = build(?BUILD ++ "../examples/shout.ern"),
    Server = open_port({spawn, "../bin/ern run build/shout.erc"},
                       [exit_status, stderr_to_stdout, binary]),
    {os_pid, OsPid} = erlang:port_info(Server, os_pid),
    try
        [Listening] = shown("shout.ern", "ern run shout.erc"),
        Port = listening_port(Server, binary:replace(Listening, <<"PORT">>, <<"([0-9]+)">>)),
        Socket = ern_harness:connected(Port, [{packet, line}]),
        Typed = shown("shout.ern", "nc 127.0.0.1 PORT"),
        ?assertEqual(4, length(Typed)),
        [begin
             ok = gen_tcp:send(Socket, <<Line/binary, "\n">>),
             ?assertEqual({ok, <<Answer/binary, "\n">>}, ern_harness:received(Socket, 0))
         end || {Line, Answer} <- pairs(Typed)],
        ok = gen_tcp:send(Socket, <<"one\ntwo\n">>),
        ?assertEqual({ok, <<"ONE\n">>}, ern_harness:received(Socket, 0)),
        ?assertEqual({ok, <<"TWO\n">>}, ern_harness:received(Socket, 0)),
        ok = gen_tcp:send(Socket, <<"par">>),
        ok = gen_tcp:send(Socket, <<"ts\n">>),
        ?assertEqual({ok, <<"PARTS\n">>}, ern_harness:received(Socket, 0)),
        gen_tcp:close(Socket)
    after
        os:cmd("kill " ++ integer_to_list(OsPid)),
        try port_close(Server) catch _:_ -> true end
    end.

%% report Appendix E.18, E.23, §8.6: shout ends with status 1 where it
%% cannot accept, so that a service manager restarts it. Run under a limit
%% of 64 open files, it is held connections until its accept answers the
%% host's refusal, which it logs before it ends. A regression test: the
%% server returned from `main`, with status 0. Its steps: the build, the
%% wait for the server's line, the connections and the server's end.
shout_cannot_accept_test_() ->
    ern_harness:counted_test({waits, 4}, fun shout_cannot_accept/0).

shout_cannot_accept() ->
    0 = build(?BUILD ++ "../examples/shout.ern"),
    Server = open_port({spawn, "sh -c 'ulimit -n 64 && exec ../bin/ern run build/shout.erc'"},
                       [exit_status, stderr_to_stdout, binary]),
    {os_pid, OsPid} = erlang:port_info(Server, os_pid),
    try
        Port = listening_port(Server),
        ern_harness:step({held, Port}),
        Sockets = held(Port, erlang:monotonic_time(millisecond) + ern_harness:wait_ms(), []),
        {Status, Said} = ern_harness:collected(Server, 1),
        [gen_tcp:close(Socket) || Socket <- Sockets],
        ?assertEqual({1, match},
                     {Status, re:run(Said, "shout: cannot accept: too many open files\n",
                                     [{capture, none}])})
    after
        os:cmd("kill " ++ integer_to_list(OsPid)),
        try port_close(Server) catch _:_ -> true end
    end.

%% Connections to Port, opened and held until one is refused, as it is
%% once the server that listens there has ended, or until Deadline.
held(Port, Deadline, Sockets) ->
    Remaining = Deadline - erlang:monotonic_time(millisecond),
    case Remaining > 0
         andalso gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}], Remaining) of
        {ok, Socket} -> held(Port, Deadline, [Socket | Sockets]);
        _ -> Sockets
    end.

%% The port a server the port runs says it listens on, once its line has
%% arrived whole: one step of the harness's, which fails where nothing more
%% comes within it, as said_line/2's does.
listening_port(Server) ->
    listening_port(Server, <<"listening on 127.0.0.1:([0-9]+)">>).

%% The port the server the port Server runs listens on, once it has written
%% the line Pattern, a regular expression whose one group is the port, in
%% which a dot is a dot: one step.
listening_port(Server, Pattern) ->
    ern_harness:step({listening, Server}),
    Escaped = binary:replace(Pattern, <<".">>, <<"\\.">>, [global]),
    listening_port(Server, <<Escaped/binary, "\n">>, <<>>).

listening_port(Server, Pattern, Said) ->
    case re:run(Said, Pattern, [{capture, all_but_first, list}]) of
        {match, [Digits]} ->
            list_to_integer(Digits);
        nomatch ->
            receive
                {Server, {data, Bytes}} ->
                    listening_port(Server, Pattern, <<Said/binary, Bytes/binary>>)
            after ern_harness:wait_ms() -> erlang:error({not_said, Said})
            end
    end.

%% Lines taken two at a time, each line typed and its answer.
pairs([Line, Answer | Rest]) -> [{Line, Answer} | pairs(Rest)];
pairs([]) -> [].

%% Until the program the port runs has written Line: one step of the
%% harness's, which fails where nothing more comes within it.
said_line(Port, Line) ->
    ern_harness:step({said, Port, Line}),
    said_line(Port, Line, <<>>).

said_line(Port, Line, Said) ->
    case binary:match(Said, Line) of
        nomatch ->
            receive {Port, {data, Bytes}} -> said_line(Port, Line, <<Said/binary, Bytes/binary>>)
            after ern_harness:wait_ms() -> {error, {not_said, Said}}
            end;
        _ ->
            ok
    end.

%% report Appendix G: a library's build is on every job's load path, and
%% `make` removes the build of a library whose directory is gone, so that
%% build/libs holds a build for each library under src/libs and for no
%% other. The libraries'
%% own tests and doc examples are `make test-library`'s, which runs them
%% once and fails where a case's process faulted; which modules `ern test`
%% names over a directory is ern_cli_tests'. A regression test, written
%% after the Makefile's `libs`, which removes a gone library's build, had
%% gone unrun since nothing depended on it
library_builds_test() ->
    ?assertEqual(directories("../src/libs"), directories("../build/libs")).

directories(Path) ->
    {ok, Names} = file:list_dir(Path),
    lists:sort([Name || Name <- Names, filelib:is_dir(filename:join(Path, Name))]).

%% report Appendix G.1, §12.3: a table replaces a key's entry, a removal of
%% a key that is not there does nothing, `clear` leaves the table, and an
%% operation on a table that has ended faults as a foreign function that
%% raises does, but `size`, which faults with its own cause. A regression
%% test: the library had no test of its own, and its pages no Errors
%% sections; and `size` of an ended table faulted with "foreign return
%% does not match Int"
ets_test_() ->
    ern_harness:counted_test({waits, 4}, fun ets/0).

ets() ->
    Dir = "build/ets",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/tables.ern",
                         "export fn main() : Unit = {\n"
                         "    let t : Ets.Table(String, Int) = Ets.new();\n"
                         "    Ets.put(t, \"a\", 1);\n"
                         "    Ets.put(t, \"a\", 2);\n"
                         "    Ets.remove(t, \"b\");\n"
                         "    let _ = Io.debug(#(Ets.get(t, \"a\"), Ets.size(t),\n"
                         "                       Ets.contains(t, \"b\")));\n"
                         "    Ets.clear(t);\n"
                         "    let _ = Io.debug(Ets.toList(t));\n"
                         "    Ets.close(t);\n"
                         "    Ets.put(t, \"a\", 3)\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " --build-root " ++ Dir ++ " " ++ Dir ++ "/tables.ern"),
    {1, Output} = sh("../bin/ern run " ++ Dir ++ "/tables.erc"),
    %% what the program prints and the fault's line come on two streams
    Lines = unstamped(binary:split(Output, <<"\n">>, [global, trim])),
    ?assert(lists:member(<<"#(Some(2), 1, false)">>, Lines)),
    ?assert(lists:member(<<"[]">>, Lines)),
    ?assert(lists:member(<<"Tables.main faulted: foreign function ets:insert/2 raised "
                           "error:badarg">>, Lines)),
    ok = file:write_file(Dir ++ "/sized.ern",
                         "export fn main() : Unit = {\n"
                         "    let t : Ets.Table(String, Int) = Ets.new();\n"
                         "    Ets.close(t);\n"
                         "    Io.println(Int.toString(Ets.size(t)))\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " --build-root " ++ Dir ++ " " ++ Dir ++ "/sized.ern"),
    {1, Sized} = sh("../bin/ern run " ++ Dir ++ "/sized.erc"),
    ?assert(lists:member(<<"Sized.main faulted: the table has ended">>,
                         unstamped(binary:split(Sized, <<"\n">>, [global, trim])))).

%% report §12.1, Appendix E.1: standard input is UTF-8 whatever the
%% host's locale, a line without its line feed or the carriage return
%% before it, a last line without a line feed; a line that is not UTF-8
%% faults; lines and bytes are one stream, and bytes go out as they are;
%% report §6.9 too: a read its reader's restart leaves is dropped. Its
%% steps: four builds and five runs.
stdin_test_() ->
    ern_harness:counted_test({waits, 9}, fun stdin/0).

stdin() ->
    [0 = build("--source-root fixtures/stdin --build-root build/stdin fixtures/stdin/"
               ++ Program ++ ".ern") || Program <- ["lines", "stream", "chunks", "restarted"]],
    Launch = fun(Input, Program) ->
                 sh("printf '" ++ Input ++ "' | LANG=C ../bin/ern run build/stdin/"
                    ++ Program ++ ".erc")
             end,
    ?assertEqual({0, <<"[h", 16#e9/utf8, "] 2\n[zw", 16#4e2d/utf8, "] 3\n[] 0\n[last] 4\nend\n">>},
                 Launch("h\\303\\251\\r\\nzw\\344\\270\\255\\n\\nlast", "lines")),
    %% standard output and standard error are two streams, which nothing
    %% orders against each other, so each is compared alone
    ErrorFile = "build/stdin/stderr",
    ?assertEqual({1, <<"[ok] 2\n">>},
                 sh("printf 'ok\\n\\377\\nnext\\n' | LANG=C ../bin/ern run build/stdin/lines.erc 2>"
                    ++ ErrorFile)),
    {ok, Said} = file:read_file(ErrorFile),
    ?assertEqual([<<"Lines.main faulted: the standard input is not UTF-8">>],
                 untraced(unstamped(sorted_lines(Said)))),
    ?assertEqual({0, <<"head\n", 255, 16#e9/utf8, "tail\nbytes 8\n">>},
                 Launch("head\\n\\377\\303\\251tail\\n", "stream")),
    %% a read does not wait for more than has arrived: the second byte is
    %% written once the program's line that it read the first is read from
    %% the FIFO its output goes to, so that how long the host takes to
    %% start, about as long as the one second the writer had paused, plays
    %% no part (it had failed when the start took longer); the status is the
    %% program's. Its run is one step of the harness's
    %% (ern_harness:wait_ms/0), so that a read that waits for more, which
    %% never says its line, is killed and fails the test, and is not left
    %% running
    {In, Out} = {fifo("build/stdin/in"), fifo("build/stdin/out")},
    ?assertEqual({0, <<"1\n1\nend\n">>},
                 sh("sh -c 'timeout -s KILL " ++ integer_to_list(ern_harness:wait_ms() div 1000)
                    ++ " ../bin/ern run build/stdin/chunks.erc < " ++ In ++ " > " ++ Out
                    ++ " & p=$!; exec 3> " ++ In ++ " 4< " ++ Out ++ "; printf a >&3; "
                    "read first <&4; printf b >&3; exec 3>&-; echo \"$first\"; cat <&4; "
                    "wait $p'")),
    %% report §12.1, §6.9: a reader a supervisor's group restarts with a
    %% sibling as it waits in the host's read for its first line reads every
    %% line after the restart: the old run's read is dropped before the new
    %% run begins, and the lines, written once the program has said its new
    %% run began, are the new run's. The sibling's fault goes to a file, and
    %% the run is one step of the harness's, as above. A regression test: the
    %% old run's read took the first line for no one
    {ReaderIn, ReaderOut} = {fifo("build/stdin/restarted_in"), fifo("build/stdin/restarted_out")},
    ?assertEqual({0, <<"restarted\nread: a\nread: b\nread: c\n">>},
                 sh("sh -c 'timeout -s KILL " ++ integer_to_list(ern_harness:wait_ms() div 1000)
                    ++ " ../bin/ern run build/stdin/restarted.erc < " ++ ReaderIn ++ " > "
                    ++ ReaderOut ++ " 2> build/stdin/restarted_err & p=$!; exec 3> " ++ ReaderIn
                    ++ " 4< " ++ ReaderOut ++ "; read first <&4; printf \"a\\nb\\nc\\n\" >&3; "
                    "exec 3>&-; echo \"$first\"; cat <&4; wait $p'")).

%% report §11.2, Appendix E.23, E.17: as the host gives them, under a UTF-8
%% locale and under C, whose names the host takes as bytes: `ern run`
%% refuses an argument that is not UTF-8 by its position, and a job one of
%% its own words that is not UTF-8 by its text (§11), the environment
%% answers a value asked for, None for a name it has not, and faults the
%% asker of a value that is not UTF-8 (a regression test of the rule,
%% before which the value was left out), `Fs.makeTempDir` faulting so where
%% `TMPDIR` is one, and ern run exits with the status Os.exit gives. A
%% regression test, written after the code; where the host has no C.UTF-8
%% locale both runs read bytes. Its steps: the build and five runs in each
%% locale.
os_test_() ->
    ern_harness:counted_test({waits, 11}, fun os/0).

os() ->
    SourceRoot = "build/os/src",
    ok = filelib:ensure_path(SourceRoot),
    ok = file:write_file(SourceRoot ++ "/args.ern",
                         "export fn main() : Unit = {\n"
                         "    Io.println(Io.show(Os.arguments));\n"
                         "    Os.exit(List.size(Os.arguments))\n"
                         "}\n"),
    ok = file:write_file(SourceRoot ++ "/env.ern",
                         "export fn main() : Unit = {\n"
                         "    Io.println(Io.show(#(Os.getEnv(\"ERN_OK\"),\n"
                         "                         Os.getEnv(\"ERN_NONE\"))));\n"
                         "    Io.println(Io.show(Os.getEnv(\"ERN_BAD\")))\n"
                         "}\n"),
    ok = file:write_file(SourceRoot ++ "/temp.ern",
                         "export fn main() : Unit = Io.println(Io.show(Fs.makeTempDir(5000)))\n"),
    0 = build("--source-root build/os/src --build-root build/os build/os/src"),
    lists:foreach(
      fun(Locale) ->
          Launch = "env LC_ALL=" ++ Locale ++ " ../bin/ern run build/os/",
          ?assertEqual({2, <<"[\"a b\", \"--x\"]\n">>}, sh(Launch ++ "args.erc 'a b' --x")),
          ?assertEqual({1, <<"ern run: argument 2 is not UTF-8\n">>},
                       sh(Launch ++ "args.erc ok \"$(printf '\\377')\"")),
          ?assertEqual({1, <<"ern build: a word that is not UTF-8: n\\xFFme.ern\n">>},
                       sh("env LC_ALL=" ++ Locale
                          ++ " ../bin/ern build \"$(printf 'n\\377me.ern')\"")),
          {Status, Output} = sh("env ERN_OK=\"$(printf 'caf\\303\\251')\" "
                                "ERN_BAD=\"$(printf 'caf\\351')\" " ++ Launch ++ "env.erc"),
          ?assertNotEqual(0, Status),
          ?assertMatch({0, _}, binary:match(Output, <<"#(Some(\"caf", 16#e9/utf8,
                                                      "\"), None)\n">>)),
          ?assertMatch({_, _}, binary:match(Output, <<"faulted: the environment variable"
                                                      " ERN_BAD is not UTF-8">>)),
          {TempStatus, Temp} = sh("env TMPDIR=\"$(printf '/tmp/caf\\351')\" " ++ Launch
                                  ++ "temp.erc"),
          ?assertEqual(1, TempStatus),
          ?assertMatch({_, _}, binary:match(Temp, <<"faulted: the environment variable"
                                                    " TMPDIR is not UTF-8">>))
      end, ["C.UTF-8", "C"]).

%% report Appendix E.23, §11: a program's environment is the one ern was
%% started in, for Os.getEnv and for a program it starts: the host's
%% flags the launcher clears and what the host's own start sets or changes
%% reach it as given; and a started program has no signal ignored. A
%% regression test: BINDIR, EMU, PROGNAME and ROOTDIR were the host's, the
%% host's directories led PATH, ERL_LIBS was gone, and SIGFPE was ignored.
%% Written after the code; the crash dump's variable, which the launcher
%% sets for the host alone (report §10), joined it with the log's *The Full
%% Review's Questions, One by One*, and the release's flags, the host's
%% installation and its limit of ports, which it clears, after them
given_environment_test_() ->
    ern_harness:counted_test({waits, 2}, fun given_environment/0).

given_environment() ->
    SourceRoot = "build/given/src",
    ok = filelib:ensure_path(SourceRoot),
    Names = "[\"PATH\", \"BINDIR\", \"EMU\", \"ERL_LIBS\", \"ERL_CRASH_DUMP_SECONDS\","
            " \"ERL_OTP29_FLAGS\", \"ERL_ROOTDIR\", \"ERL_MAX_PORTS\"]",
    %% its run of the command given the harness's time for one wait
    ok = file:write_file(
           SourceRoot ++ "/given.ern",
           ["export fn main() : Unit = {\n"
            "    List.forEach(", Names, ", fn(name) =\n"
            "        Io.println(Option.withDefault(Os.getEnv(name), \"unset\")));\n"
            "    let script = \"echo \\\"$PATH\\\"; echo \\\"$BINDIR\\\";"
            " echo \\\"${EMU-unset}\\\"; echo \\\"$ERL_LIBS\\\";"
            " echo \\\"$ERL_CRASH_DUMP_SECONDS\\\"; echo \\\"$ERL_OTP29_FLAGS\\\";"
            " echo \\\"$ERL_ROOTDIR\\\"; echo \\\"$ERL_MAX_PORTS\\\";"
            " trap 'echo caught' FPE; kill -FPE $$; echo survived\";\n"
            "    let command = Os.command(\"sh\", [\"-c\", script]);\n"
            "    match Os.run(command, ", ern_harness:wait_ms_text(), ") {\n"
            "        Right(finished) ->\n"
            "            Io.print(String.fromUtf8Lossy(finished.stdout))\n"
            "      | Left(_) -> Io.println(\"not run\")\n"
            "    }\n"
            "}\n"]),
    0 = build("--source-root build/given/src --build-root build/given build/given/src"),
    %% under a shell of its own, since the host runs a command by `exec`
    {0, Output} = sh("sh -c 'echo \"$PATH\"; unset EMU;"
                     " BINDIR=mine ERL_LIBS=/given ERL_CRASH_DUMP_SECONDS=7"
                     " ERL_OTP29_FLAGS=+given ERL_ROOTDIR=/nonexistent ERL_MAX_PORTS=2048"
                     " ../bin/ern run build/given/given.erc'"),
    [Path | Lines] = binary:split(Output, <<"\n">>, [global, trim]),
    Given = [Path, <<"mine">>, <<"unset">>, <<"/given">>, <<"7">>, <<"+given">>,
             <<"/nonexistent">>, <<"2048">>],
    ?assertEqual(Given ++ Given ++ [<<"caught">>, <<"survived">>], Lines).

%% report Appendix E.23, §11: under `Only([])` a program's environment is
%% empty under `ern` too: what the launcher keeps for the runtime's helper
%% to give back, and the marks it keeps it under, reach no program that
%% starts with the command's variables alone. Written before the code
only_environment_test_() ->
    ern_harness:counted_test({waits, 2}, fun only_environment/0).

only_environment() ->
    SourceRoot = "build/only/src",
    ok = filelib:ensure_path(SourceRoot),
    ok = file:write_file(
           SourceRoot ++ "/only.ern",
           ["export fn main() : Unit = {\n"
            "    let command = Os.Command(..Os.command(\"env\", []), environment = Os.Only([]));\n"
            "    match Os.run(command, ", ern_harness:wait_ms_text(), ") {\n"
            "        Right(finished) ->\n"
            "            Io.println(Io.show(String.fromUtf8(finished.stdout)))\n"
            "      | Left(error) -> Io.println(Io.show(error))\n"
            "    }\n"
            "}\n"]),
    0 = build("--source-root build/only/src --build-root build/only build/only/src"),
    %% under a shell of its own, as given_environment/0 runs one
    {0, Output} = sh("sh -c 'BINDIR=mine ERL_LIBS=/given ../bin/ern run build/only/only.erc'"),
    ?assertEqual(<<"Some(\"\")\n">>, Output).

%% report §11, §12.5: `ern` starts the host without the limit of ports the
%% environment would give it, so that a run's host holds the host's own
%% limit, a bare `erl`'s, with ERL_MAX_PORTS set. The program prints the
%% host's limit through a `foreign fn` of the host's. A regression test,
%% written with the fix: ERL_MAX_PORTS=2048 moved the limit to 2048
host_port_limit_test_() ->
    ern_harness:counted_test({waits, 4}, fun host_port_limit/0).

host_port_limit() ->
    Dir = "build/port_limit",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/ports.ern",
                         "foreign fn host(item : Foreign.Term) : Int = \"erlang:system_info/1\"\n"
                         "export fn main() : Unit ="
                         " Io.println(Int.toString(host(Foreign.atom(\"port_limit\"))))\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/ports.ern"),
    Bare = "erl -noshell -eval"
           " 'io:format(\"~B~n\", [erlang:system_info(port_limit)]), halt().'",
    {0, Own} = sh("env -u ERL_AFLAGS -u ERL_FLAGS -u ERL_ZFLAGS -u ERL_OTP29_FLAGS"
                  " -u ERL_MAX_PORTS " ++ Bare),
    %% the test's premise, that the variable moves a bare host's limit
    ?assertEqual({0, <<"2048\n">>}, sh("env ERL_MAX_PORTS=2048 " ++ Bare)),
    ?assertNotEqual(<<"2048\n">>, Own),
    ?assertEqual({0, Own}, sh("env ERL_MAX_PORTS=2048 ../bin/ern run " ++ Dir ++ "/ports.erc")).

%% report Appendix E.23, §6.9: a program run end to end under a terminal
%% from Ernest: its process's site `Os.startTerminal`, its size set by
%% `Os.resize` before it reads a line, what it is given echoed with a
%% carriage return before each line feed, and its exit status last; a
%% resize of a program `Os.start` started answers `Left(NotATerminal)`, and
%% a size the host cannot take `Left(Invalid)`. Written with the code. Its
%% steps: the build and the run
terminal_program_test_() ->
    ern_harness:counted_test({waits, 2}, fun terminal_program/0).

terminal_program() ->
    SourceRoot = "build/sized/src",
    ok = filelib:ensure_path(SourceRoot),
    %% each wait given the harness's time for one wait
    Ms = ern_harness:wait_ms_text(),
    ok = file:write_file(
           SourceRoot ++ "/sized.ern",
           ["export fn main() : Unit = {\n"
            "    let size = Terminal.Size(rows = 24, columns = 80);\n"
            "    let script = \"read line; set -- $(stty size);"
            " echo \\\"$1 $2 $line\\\"; exit 3\";\n"
            "    let command = Os.command(\"sh\", [\"-c\", script]);\n"
            "    match Os.startTerminal(command, size) {\n"
            "        Right(sh) -> {\n"
            "            match Process.status(Process.fromAddress(sh)) {\n"
            "                Some(status) -> Io.println(status.site)\n"
            "              | None -> Io.println(\"none\")\n"
            "            };\n"
            "            Io.println(Io.show(Os.resize(sh, Terminal.Size(rows = 30,"
            " columns = 100))));\n"
            "            Io.println(Io.show(Os.write(sh, String.toUtf8(\"hi\\n\"), ", Ms, ")));\n"
            "            Io.println(Io.show(output(sh, <<>>)))\n"
            "        }\n"
            "      | Left(error) -> Io.println(Io.show(error))\n"
            "    };\n"
            "    match Os.start(Os.command(\"cat\", [])) {\n"
            "        Right(cat) -> Io.println(Io.show(Os.resize(cat, size)))\n"
            "      | Left(error) -> Io.println(Io.show(error))\n"
            "    };\n"
            "    match Os.startTerminal(command, Terminal.Size(rows = -1, columns = 80)) {\n"
            "        Right(_) -> Io.println(\"started\")\n"
            "      | Left(error) -> Io.println(Io.show(error))\n"
            "    }\n"
            "}\n"
            "\n"
            "fn output(program : Address(Os.ProgramMsg), acc : Bytes)"
            " : Either(Io.Error, #(Option(String), Int)) =\n"
            "    match Os.read(program, ", Ms, ") {\n"
            "        Right(Os.Stdout(bytes)) -> output(program, acc <> bytes)\n"
            "      | Right(Os.Stderr(_)) -> Left(Io.Other(\"standard error apart\"))\n"
            "      | Right(Os.Exited(status)) -> Right(#(String.fromUtf8(acc), status))\n"
            "      | Left(error) -> Left(error)\n"
            "    }\n"]),
    0 = build("--source-root build/sized/src --build-root build/sized build/sized/src"),
    ?assertEqual({0, <<"Os.startTerminal\nRight(Unit)\nRight(Unit)\n"
                       "Right(#(Some(\"hi\\r\\n30 100 hi\\r\\n\"), 3))\n"
                       "Left(Io.NotATerminal)\nIo.Invalid\n">>},
                 sh("../bin/ern run build/sized/sized.erc")).

%% report Appendix E.23: a program is killed by the host's kill signal, sent
%% to it and to its process group at once with no signal before it, at each
%% way it is killed: by `kill`, by its owner's end, and by the Ernest
%% program's end, by main's return, by a termination and by the runtime's
%% own kill by the host, under pipes and under a terminal.
%%
%% The program is a shell that writes a line to a log at each hangup,
%% interrupt and termination, with a shell of its group that does so at each
%% hangup and termination, a background child of a shell being unable to
%% take the interrupt; each holds a named pipe the test reads, whose end shows
%% that the group has ended, and the log is then empty. A signal the shells
%% do not handle, which no line would show, is not covered. Written after
%% the code. Its steps: the build, and for each of the ten runs its line,
%% the group's end and the run's end
killed_by_the_kill_signal_test_() ->
    ern_harness:counted_test({waits, 31}, fun killed_by_the_kill_signal/0).

killed_by_the_kill_signal() ->
    Dir = filename:absname("build/killed"),
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(
           filename:join(Dir, "killed.ern"),
           ["type Msg = Ended(Down)\n"
            "\n"
            "export fn main() : Unit receiving Msg =\n"
            "    match Os.arguments {\n"
            "        [kind, way, script, fifo, log] -> {\n"
            "            let command = Os.command(\"sh\", [script, fifo, log]);\n"
            "            match way {\n"
            "                \"kill\" -> {\n"
            "                    kill(Process.fromAddress(started(kind, command)));\n"
            "                    held()\n"
            "                }\n"
            "              | \"owner\" -> {\n"
            "                    let _ = spawnMonitored(fn() = {\n"
            "                        let _ = started(kind, command);\n"
            "                        Unit\n"
            "                    }, Ended);\n"
            "                    receive {\n"
            "                        Ended(_) -> held()\n"
            "                    }\n"
            "                }\n"
            "              | \"return\" -> {\n"
            "                    let _ = started(kind, command);\n"
            "                    Unit\n"
            "                }\n"
            "              | _ -> {\n"
            "                    let _ = started(kind, command);\n"
            "                    held()\n"
            "                }\n"
            "            }\n"
            "        }\n"
            "      | _ -> Unit\n"
            "    }\n"
            "\n"
            "fn started(kind : String, command : Os.Command) : Address(Os.ProgramMsg) = {\n"
            "    let result = if kind == \"terminal\" then\n"
            "        Os.startTerminal(command, Terminal.Size(rows = 24, columns = 80))\n"
            "    else\n"
            "        Os.start(command);\n"
            "    match result {\n"
            "        Right(program) -> {\n"
            "            awaited(program, \"\");\n"
            "            program\n"
            "        }\n"
            "      | Left(error) -> fault(\"not started: \" <> Io.show(error))\n"
            "    }\n"
            "}\n"
            "\n"
            "// Until both shells have said they handle their signals.\n"
            "fn awaited(program : Address(Os.ProgramMsg), seen : String) : Unit =\n"
            "    if String.contains(seen, \"parent\") && String.contains(seen, \"child\") then\n"
            "        Io.println(\"started\")\n"
            "    else\n"
            "        match Os.read(program, ", ern_harness:wait_ms_text(), ") {\n"
            "            Right(Os.Stdout(bytes)) ->\n"
            "                awaited(program, seen <> String.fromUtf8Lossy(bytes))\n"
            "          | other -> fault(\"before the start: \" <> Io.show(other))\n"
            "        }\n"
            "\n"
            "// Until the test gives a line or ends the input.\n"
            "fn held() : Unit = {\n"
            "    let _ = Io.readLine();\n"
            "    Unit\n"
            "}\n"]),
    %% the group's number is written apart from the log, for the cleanup
    ok = file:write_file(
           filename:join(Dir, "group.sh"),
           "exec 3> \"$1\"\n"
           "log=$2\n"
           "echo $$ > \"$log.group\"\n"
           "trap 'echo parent HUP >> \"$log\"' HUP\n"
           "trap 'echo parent INT >> \"$log\"' INT\n"
           "trap 'echo parent TERM >> \"$log\"' TERM\n"
           "sh -c 'trap \"echo child HUP >> \\\"$1\\\"\" HUP;"
           " trap \"echo child TERM >> \\\"$1\\\"\" TERM; echo child; sleep 1000 & wait'"
           " child \"$log\" &\n"
           "echo parent\n"
           "wait\n"),
    0 = build("--source-root " ++ Dir ++ " --build-root " ++ Dir ++ " " ++ Dir),
    Ways = [{"kill", none, 0}, {"owner", none, 0}, {"return", none, 0},
            {"termination", "TERM", 143}, {"wait", "KILL", 137}],
    [?assertEqual({Kind, Way, ended, <<>>}, {Kind, Way, Ended, Logged})
     || Kind <- ["pipes", "terminal"],
        {Way, Signal, Status} <- Ways,
        {Ended, Logged} <- [killed_run(Dir, Kind, Way, Signal, Status)]].

%% A run of the program of killed_by_the_kill_signal/0 that starts Kind of
%% program and ends it Way, Signal sent to the run where it is one and the
%% run's own status checked against Status: whether the group ended, and
%% what the log holds.
killed_run(Dir, Kind, Way, Signal, Status) ->
    Fifo = fifo(filename:join(Dir, "held")),
    Log = filename:join(Dir, Kind ++ "_" ++ Way ++ ".log"),
    _ = file:delete(Log),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, exit_status, binary]),
    Run = open_port({spawn_executable, filename:absname("../bin/ern")},
                    [{args, ["run", filename:join(Dir, "killed.erc"), Kind, Way,
                             filename:join(Dir, "group.sh"), Fifo, Log]},
                     exit_status, stderr_to_stdout, binary]),
    {os_pid, RunNumber} = erlang:port_info(Run, os_pid),
    try
        ?assertEqual(ok, said_line(Run, <<"started\n">>)),
        case Signal of
            none -> ok;
            _ -> [] = os:cmd("kill -" ++ Signal ++ " " ++ integer_to_list(RunNumber))
        end,
        ern_harness:step({ended, Reader}),
        Ended = receive
                    {Reader, {exit_status, 0}} -> ended
                after ern_harness:wait_ms() -> running
                end,
        %% the run holds until the test has seen the group end
        case {Signal, Way} of
            {none, "return"} -> ok;
            {none, _} -> true = port_command(Run, "\n");
            _ -> ok
        end,
        ern_harness:step({ended, Run}),
        ?assertEqual({Way, Status},
                     {Way, receive {Run, {exit_status, RunStatus}} -> RunStatus
                           after ern_harness:wait_ms() -> running
                           end}),
        {Ended, case file:read_file(Log) of
                    {ok, Bytes} -> Bytes;
                    {error, enoent} -> <<>>
                end}
    after
        %% a run or a group a failed step left is killed by its number
        case erlang:port_info(Run, os_pid) of
            {os_pid, _} -> os:cmd("kill -KILL " ++ integer_to_list(RunNumber));
            undefined -> ok
        end,
        case file:read_file(Log ++ ".group") of
            {ok, Group} -> os:cmd("kill -KILL -- -" ++ string:trim(binary_to_list(Group)));
            {error, _} -> ok
        end,
        [port_close(Port) || Port <- [Reader, Run], erlang:port_info(Port) =/= undefined]
    end.

%% report §11, Appendix E.23: `PWD` reaches a program as the launcher's
%% shell leaves it, naming the working directory, where it was given so,
%% unset, or naming another. Written after the code, which the shell
%% decides: the launcher cannot see what the shell replaced
pwd_is_the_shells_test_() ->
    ern_harness:counted_test({waits, 4}, fun pwd_is_the_shells/0).

pwd_is_the_shells() ->
    Dir = "build/pwd",
    ok = filelib:ensure_path(Dir ++ "/src"),
    ok = file:write_file(Dir ++ "/src/pwd.ern",
                         "export fn main() : Unit =\n"
                         "    Io.println(Option.withDefault(Os.getEnv(\"PWD\"),"
                         " \"unset\"))\n"),
    0 = build("--source-root " ++ Dir ++ "/src " ++ Dir ++ "/src"),
    Here = list_to_binary(filename:absname(Dir)),
    Run = fun(Setting) ->
              sh("sh -c 'cd " ++ Dir ++ " && " ++ Setting ++ " " ++ filename:absname("../bin/ern")
                 ++ " run src/pwd.erc'")
          end,
    Expected = {0, <<Here/binary, "\n">>},
    ?assertEqual(Expected, Run("env -u PWD")),
    ?assertEqual(Expected, Run("env PWD=/")),
    ?assertEqual(Expected, Run("env PWD=" ++ binary_to_list(Here))),
    file:del_dir_r(Dir).

%% report §11, §11.2, §8.4: the host's compiler takes no options from the
%% environment, and a foreign function's module is the host's own or on
%% the load path, never in the working directory, which is not on the
%% host's code path. A regression test: `ERL_COMPILER_OPTIONS` reached
%% every compile, so a parse transform it named failed the build, and a
%% `.beam` in the working directory answered a foreign function no
%% directory of the load path held. Its steps: the build and the run; the
%% stub's compile is no step.
host_takes_nothing_from_where_it_runs_test_() ->
    ern_harness:counted_test({waits, 2}, fun host_takes_nothing_from_where_it_runs/0).

host_takes_nothing_from_where_it_runs() ->
    Dir = "build/hostcwd",
    ok = filelib:ensure_path(Dir ++ "/src"),
    ok = file:write_file(Dir ++ "/src/plain.ern",
                         "foreign fn stub() : Int = \"ern_cwd_stub:value/0\"\n"
                         "export fn main() : Unit = Io.println(Int.toString(stub()))\n"),
    ok = file:write_file(Dir ++ "/ern_cwd_stub.erl",
                         "-module(ern_cwd_stub).\n-export([value/0]).\nvalue() -> 42.\n"),
    {ok, ern_cwd_stub} = compile:file(Dir ++ "/ern_cwd_stub.erl", [{outdir, Dir}]),
    Ern = filename:absname("../bin/ern"),
    {Built, BuildOutput} = sh("sh -c 'cd " ++ Dir ++ " && ERL_COMPILER_OPTIONS="
                              "\"[{parse_transform,ern_no_such_transform}]\" "
                              ++ Ern ++ " build --source-root src src/plain.ern'"),
    ?assertEqual({0, <<>>}, {Built, BuildOutput}),
    {Ran, RunOutput} = sh("sh -c 'cd " ++ Dir ++ " && " ++ Ern ++ " run src/plain.erc'"),
    ?assertEqual(1, Ran),
    ?assertNot(lists:member(<<"42">>, binary:split(RunOutput, <<"\n">>, [global]))),
    file:del_dir_r(Dir).

%% report §11, Appendix E.23, E.17: Os.workingDirectory is the absolute
%% path of the directory the program was started in, a relative path
%% given to Fs names a file under it, and ern refuses to start where the
%% directory's name is not UTF-8, in every locale: the launcher refuses
%% before the host starts, which under a UTF-8 locale hung as it booted.
%% Written with the code; a directory removed as the program starts is not
%% covered. Its steps: the build and two runs in each of the two locales.
working_directory_test_() ->
    ern_harness:counted_test({waits, 5}, fun working_directory/0).

working_directory() ->
    Dir = "build/cwd",
    ok = filelib:ensure_path(Dir ++ "/src"),
    %% its read given the harness's time for one wait
    ok = file:write_file(Dir ++ "/src/here.ern",
                         ["export fn main() : Unit = {\n"
                          "    Io.println(Path.toString(Os.workingDirectory));\n"
                          "    match Fs.read(Path(\"notes.txt\"), ",
                          ern_harness:wait_ms_text(), ") {\n"
                          "        Right(bytes) -> Io.println(Io.show(String.fromUtf8(bytes)))\n"
                          "      | Left(_) -> Io.println(\"no notes\")\n"
                          "    }\n"
                          "}\n"]),
    0 = build("--source-root build/cwd/src --build-root build/cwd build/cwd/src"),
    Cafe = <<"build/cwd/caf", 16#c3, 16#a9>>,
    [ok = make_dir(Path) || Path <- [Cafe, <<"build/cwd/bad", 16#e9>>]],
    ok = file:write_file(<<Cafe/binary, "/notes.txt">>, <<"buy milk">>),
    Launch = fun(Glob, Locale) ->
                 sh("sh -c 'cd build/cwd/" ++ Glob ++ " && env LC_ALL=" ++ Locale ++ " "
                    ++ filename:absname("../bin/ern") ++ " run "
                    ++ filename:absname("build/cwd/here.erc") ++ "'")
             end,
    Here = <<(list_to_binary(filename:absname("build/cwd")))/binary, "/caf", 16#c3, 16#a9>>,
    [?assertEqual({0, <<Here/binary, "\nSome(\"buy milk\")\n">>}, Launch("caf*", Locale))
     || Locale <- ["C.UTF-8", "C"]],
    [?assertEqual({1, <<"ern: the working directory's name is not UTF-8\n">>},
                  Launch("bad*", Locale))
     || Locale <- ["C.UTF-8", "C"]],
    %% the name other tests' wildcards cannot read, which the host warns of
    ok = file:del_dir(<<"build/cwd/bad", 16#e9>>).

%% report Appendix E.23: Os.workingDirectory names no symbolic link where
%% the program was started in a directory reached through one, a link to a
%% directory two levels down: it is the directory's own path, as the
%% shell's `pwd -P` gives it, and not the link's, which the shell's `pwd`
%% gives. A regression test, written after the code. Its steps: the build
%% and the run.
linked_working_directory_test_() ->
    ern_harness:counted_test({waits, 2}, fun linked_working_directory/0).

linked_working_directory() ->
    ern_helpers:tmp("ern_linked_cwd_", fun linked_working_directory/1).

linked_working_directory(Dir) ->
    ok = file:write_file(filename:join(Dir, "here.ern"),
                         "export fn main() : Unit =\n"
                         "    Io.println(Path.toString(Os.workingDirectory))\n"),
    0 = build("--source-root " ++ Dir ++ " --build-root " ++ Dir ++ " "
              ++ filename:join(Dir, "here.ern")),
    ok = filelib:ensure_path(filename:join([Dir, "real", "dir"])),
    Linked = filename:join(Dir, "linked"),
    ok = file:make_symlink("real/dir", Linked),
    {0, Output} = sh("sh -c 'cd " ++ Linked ++ " && pwd -P && pwd && "
                     ++ filename:absname("../bin/ern") ++ " run "
                     ++ filename:join(Dir, "here.erc") ++ "'"),
    [Resolved, Logical, Answer, <<>>] = binary:split(Output, <<"\n">>, [global]),
    ?assertEqual(list_to_binary(Linked), Logical),
    ?assert(lists:suffix("/real/dir", binary_to_list(Resolved))),
    ?assertEqual(Resolved, Answer),
    ?assertNotEqual(Logical, Answer).

%% report §11: `ern --version` and `ern --help` read nothing of the working
%% directory, and answer in one whose name is not UTF-8, where every job is
%% refused before the host starts. A regression test (the log's *The
%% Review's Fixes, First Round*), written after the code: both were refused
%% there; it does not cover a job's `--help`, which the launcher refuses as
%% it refuses the job. Its steps: the four commands.
launcher_options_test_() ->
    ern_harness:counted_test({waits, 4}, fun launcher_options/0).

launcher_options() ->
    Bad = <<"build/cwd_options/bad", 16#e9>>,
    ok = filelib:ensure_path("build/cwd_options"),
    ok = make_dir(Bad),
    Ern = fun(Words) ->
              sh("sh -c 'cd build/cwd_options/bad* && " ++ filename:absname("../bin/ern") ++ " "
                 ++ Words ++ "'")
          end,
    try
        ?assertEqual({0, iolist_to_binary(["ern ", ern_release:version_text(), "\n"])},
                     Ern("--version")),
        {0, Usage} = Ern("--help"),
        ?assertMatch(<<"Usage: ern <job> [options] ...\n", _/binary>>, Usage),
        [?assertEqual({1, <<"ern: the working directory's name is not UTF-8\n">>}, Ern(Words))
         || Words <- ["build x", "--version --help"]]
    after
        %% the name other tests' wildcards cannot read, which the host warns of
        ok = file:del_dir(Bad)
    end.

make_dir(Dir) ->
    case file:make_dir(Dir) of
        {error, eexist} -> ok;
        Other -> Other
    end.

%% report §11, docs/design/install.md: the launcher needs `iconv` to read the
%% working directory's name for a job, and names it where the path has
%% none; `--version` reads no working directory, and needs none. A
%% regression test: every working directory was refused as not UTF-8
launcher_names_a_missing_iconv_test() ->
    Bin = filename:absname("build/no_iconv"),
    _ = file:del_dir_r(Bin),
    ok = filelib:ensure_path(Bin),
    [ok = file:make_symlink(os:find_executable(Tool), filename:join(Bin, Tool))
     || Tool <- ["erl", "dirname", "readlink"]],
    Ern = fun(Words) -> sh("env PATH=" ++ Bin ++ " " ++ filename:absname("../bin/ern") ++ " "
                           ++ Words) end,
    ?assertEqual({1, <<"ern: iconv, which tells whether the working directory's name is UTF-8,"
                       " is not on the path\n">>},
                 Ern("build x")),
    ?assertMatch({0, <<"ern ", _/binary>>}, Ern("--version")),
    ok = file:del_dir_r(Bin).

%% report §12: the runtime runs one scheduler, and one for the host's long
%% native calls, for each processor its program may run on: under taskset
%% to one processor a run's host makes one of each, which its threads'
%% names in /proc show. A regression test, written after the code: the host
%% made one of each for every processor the machine could have, 32 on a VM
%% of 2 online. It does not cover getconf's count where there is no nproc,
%% nor a machine whose possible processors outnumber its online ones, which
%% this one may not be.
schedulers_follow_the_processors_test_() ->
    ern_harness:counted_test({waits, 3}, fun schedulers_follow_the_processors/0).

schedulers_follow_the_processors() ->
    Dir = "build/schedulers",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/held.ern",
                         "export fn main() : Unit = {\n"
                         "    Io.println(\"ready\");\n"
                         "    let _ = Io.readLine();\n"
                         "    Unit\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/held.ern"),
    Run = open_port({spawn_executable, os:find_executable("taskset")},
                    [{args, ["-c", "0", filename:absname("../bin/ern"), "run", Dir ++ "/held.erc"]},
                     exit_status, binary, use_stdio, {line, 80}]),
    ern_harness:step(ready),
    receive {Run, {data, {eol, <<"ready">>}}} -> ok
    after ern_harness:wait_ms() -> error(not_ready)
    end,
    %% taskset, the launcher, erl and erlexec each give way to the next, so
    %% the port's process is the host's
    {os_pid, Pid} = erlang:port_info(Run, os_pid),
    Names = [Name || Comm <- filelib:wildcard("/proc/" ++ integer_to_list(Pid) ++ "/task/*/comm"),
                     {ok, Name} <- [file:read_file(Comm)]],
    Count = fun(Prefix) -> length([N || N <- Names, string:prefix(N, Prefix) =/= nomatch]) end,
    ?assertEqual({1, 1}, {Count("erts_sched_"), Count("erts_dcpus_")}),
    true = port_command(Run, <<"\n">>),
    ern_harness:step(ended),
    receive {Run, {exit_status, Status}} -> ?assertEqual(0, Status)
    after ern_harness:wait_ms() -> error(not_ended)
    end.

%% report §12.1, §8.6, §11.2: a run whose standard output has lost its
%% reader ends at once, with status 141, as a shell reports a broken pipe,
%% and the host says nothing of its own. A regression test, written after
%% the code: the run went on to its end and then hung, and the host printed
%% its report of the failed write among the program's output.
stream_gone_test_() ->
    ern_harness:counted_test({waits, 2}, fun stream_gone/0).

stream_gone() ->
    Dir = "build/gone",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/chatty.ern",
                         "fn loop(n : Int) : Unit =\n"
                         "    if n == 0 then Io.printlnError(\"finished\")\n"
                         "    else { Io.println(\"line\"); loop(n - 1) }\n"
                         "export fn main() : Unit = loop(100000000)\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/chatty.ern"),
    {0, Output} = sh("sh -c '{ ../bin/ern run " ++ Dir ++ "/chatty.erc 2> " ++ Dir
                     ++ "/err; echo $? > " ++ Dir ++ "/status; } | head -1'"),
    ?assertEqual(<<"line\n">>, Output),
    ?assertEqual({ok, <<"141\n">>}, file:read_file(Dir ++ "/status")),
    ?assertEqual({ok, <<>>}, file:read_file(Dir ++ "/err")).

%% report §8.6, §11.8: a stream that can no longer be written when the
%% runtime flushes it ends the program with status 141, in place of what
%% ended it: a program whose one write is lost, whose entry point then
%% returns or calls Os.exit, on standard output and on standard error. A
%% regression test, written after the code: of twenty-four such runs eleven
%% ended with status 0, ten with 141, and three did not end.
%%
%% The reader closes its end of the pipe and then says so through a FIFO,
%% which the program's side waits on before the program starts. Each run is
%% one step of the harness's (ern_harness:wait_ms/0), after which a
%% program that has not ended is killed, its status 137 then among the
%% others'. Its steps: three builds and nine runs. The test does not cover
%% a device that fails, which only some hosts have one of, nor a reader
%% that goes while the program writes, which drained_output_test_ holds.
stream_lost_at_end_test_() ->
    ern_harness:counted_test({waits, 12}, fun stream_lost_at_end/0).

stream_lost_at_end() ->
    Dir = "build/lost",
    ok = filelib:ensure_path(Dir),
    Programs = [{"out", "Io.println(\"written\")", ""},
                {"err", "Io.printlnError(\"written\")", "2>&1 "},
                {"exit", "{ Io.println(\"written\"); Os.exit(3) }", ""}],
    [begin
         ok = file:write_file(Dir ++ "/" ++ Name ++ ".ern",
                              "export fn main() : Unit = " ++ Body ++ "\n"),
         0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/" ++ Name ++ ".ern")
     end || {Name, Body, _} <- Programs],
    %% the reader has gone before the program writes: it closes the pipe's
    %% one read end, then writes to the FIFO the program's side reads first
    Gone = fifo(Dir ++ "/gone"),
    Statuses = [begin
                    {0, <<>>} = sh("sh -c '{ read gone < " ++ Gone ++ "; timeout -s KILL "
                                   ++ integer_to_list(ern_harness:wait_ms() div 1000)
                                   ++ " ../bin/ern run " ++ Dir ++ "/" ++ Name ++ ".erc "
                                   ++ Redirect ++ "; echo $? > " ++ Dir
                                   ++ "/status; } | { exec <&-; echo > " ++ Gone ++ "; }'"),
                    {ok, Status} = file:read_file(Dir ++ "/status"),
                    ok = file:delete(Dir ++ "/status"),
                    {Name, Status}
                end || {Name, _, Redirect} <- Programs, _ <- [1, 2, 3]],
    ?assertEqual([{Name, <<"141\n">>} || {Name, _, _} <- Programs, _ <- [1, 2, 3]], Statuses).

%% report §12.1, §8.6, §11.8: the end of a program waits until its stream's
%% port has written what the program wrote, its reader taking a byte at a
%% time, slower than the program writes, so that the port still holds most
%% of it as the program returns: all of it is read and the run's status is
%% 0; and where the reader goes while the end waits, the stream that could
%% not be written ends the program with status 141, on standard output and
%% on standard error.
%%
%% A regression test, written after the code: the end polled the port's
%% queue every millisecond (the log's *The Sitting on §8.6's
%% Bookkeeping*); an end that did not wait would give status 0, since a
%% stream that is stopped writes out what its port holds once the outcome
%% is decided (ern_streams:stream_loop/2). It does not cover a device that
%% fails, which only some hosts have one of. Its steps: each program's
%% build and two runs.
drained_output_test_() ->
    ern_harness:counted_test({waits, 6}, fun drained_output/0).

drained_output() ->
    Dir = "build/drained",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    Count = 200000,
    Programs = [{"out", "Io.println", ""}, {"err", "Io.printlnError", "2>&1 >/dev/null "}],
    [begin
         ok = file:write_file(Dir ++ "/" ++ Name ++ ".ern",
                              ["export fn main() : Unit = ", Print, "(String.repeat(\"a\", ",
                               integer_to_list(Count), "))\n"]),
         0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/" ++ Name ++ ".ern"),
         Run = "{ ../bin/ern run " ++ Dir ++ "/" ++ Name ++ ".erc " ++ Redirect ++ "; echo $? > "
               ++ Dir ++ "/status; } | dd bs=1 ",
         ?assertEqual({0, iolist_to_binary([binary:copy(<<"a">>, Count), "\n"])},
                      sh("sh -c '" ++ Run ++ "status=none'")),
         ?assertEqual({Name, {ok, <<"0\n">>}}, {Name, file:read_file(Dir ++ "/status")}),
         %% the reader goes after 70,000 bytes, leaving more than the pipe
         %% holds unwritten
         {0, <<>>} = sh("sh -c '" ++ Run ++ "count=70000 of=/dev/null status=none'"),
         ?assertEqual({Name, {ok, <<"141\n">>}}, {Name, file:read_file(Dir ++ "/status")})
     end || {Name, Print, Redirect} <- Programs].

%% report §11, §11.8: a job ends once what it wrote is written, its reader
%% taking a byte at a time: `ern format -` writes a module of more than a
%% pipe holds, read whole with status 0, and where the reader goes while
%% the job's end waits, the job ends with status 141. A regression test,
%% written after the code: the job's end polled its port's queue every
%% millisecond (the log's *The Sitting on §8.6's Bookkeeping*); an end that
%% did not wait gave status 0.
job_output_drained_test_() ->
    ern_harness:counted_test({waits, 2}, fun job_output_drained/0).

job_output_drained() ->
    Dir = "build/job_drained",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    Source = [["fn f", integer_to_list(N), "(x : Int) : Int = x + ", integer_to_list(N), "\n\n"]
              || N <- lists:seq(1, 7000)],
    ok = file:write_file(Dir ++ "/many.ern", Source),
    Run = "{ ../bin/ern format - < " ++ Dir ++ "/many.ern; echo $? > " ++ Dir
          ++ "/status; } | dd bs=1 ",
    {0, Formatted} = sh("sh -c '" ++ Run ++ "status=none'"),
    ?assertEqual({ok, <<"0\n">>}, file:read_file(Dir ++ "/status")),
    ?assert(byte_size(Formatted) > 70000 + 65536),
    %% the reader goes after 70,000 bytes, leaving more than the pipe holds
    %% unwritten
    {0, <<>>} = sh("sh -c '" ++ Run ++ "count=70000 of=/dev/null status=none'"),
    ?assertEqual({ok, <<"141\n">>}, file:read_file(Dir ++ "/status")).

%% report §11, §8.6: what the host logged before a job's end is written
%% before the job ends, on a standard error slow to take each write: a
%% program has the host log twenty warnings and returns at once, so that
%% standard error's process still writes them as the end stops it, and
%% every one is written, with status 0. The device is slow by a library
%% the job's command alone loads before the C library (slow_device/0).
%%
%% A regression test, written after the code: the stop did not drain its
%% port, and the host's flush, which the job's halt no longer runs, wrote
%% the last warning; without the drain it was lost in each of nine runs.
%% It does not cover a reader that stops, a line said after the job's last
%% wait, nor standard output. Its steps: the build and the run.
slow_standard_error_test_() ->
    ern_harness:counted_test({waits, 2}, fun slow_standard_error/0).

slow_standard_error() ->
    Dir = "build/slow_stderr",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/warns.ern",
                         ["foreign fn warn(text : String) : Unit =\n"
                          "    \"logger:warning/1\"\n"
                          "export fn main() : Unit =\n"
                          "    List.forEach(List.range(1, 20),\n"
                          "                 fn(n) = warn(\"warning \" <> Int.toString(n)))\n"]),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/warns.ern"),
    Shim = filename:absname(Dir ++ "/slow_device.so"),
    ok = file:write_file(Shim ++ ".c", slow_device()),
    "" = os:cmd(lists:flatten(["cc -shared -fPIC -o ", Shim, " ", Shim, ".c -ldl"])),
    {0, Said} = sh("env LD_PRELOAD=" ++ Shim ++ " ../bin/ern run " ++ Dir ++ "/warns.erc"),
    Warnings = [Line || <<"warning ", _/binary>> = Line <- binary:split(Said, <<"\n">>, [global])],
    ?assertEqual([iolist_to_binary(["warning ", integer_to_list(N)]) || N <- lists:seq(1, 20)],
                 Warnings).

%% A library for LD_PRELOAD, as C: each write to descriptor 2 is held 20 ms
%% before the C library's makes it, as a slow terminal or a pipe whose
%% reader is behind holds it, and every other write is the C library's. The
%% 20 ms is the device's time for one write: longer than the job's end
%% takes from the stop of standard error's process to its halt, so that a
%% stop that leaves a write under way loses it.
slow_device() ->
    <<"#define _GNU_SOURCE
#include <dlfcn.h>
#include <sys/uio.h>
#include <time.h>
#include <unistd.h>

static void held(int fd)
{
    struct timespec pause = {0, 20000000L};
    if (fd == 2)
        nanosleep(&pause, NULL);
}

ssize_t writev(int fd, const struct iovec *iov, int count)
{
    static ssize_t (*host)(int, const struct iovec *, int);
    if (host == NULL)
        *(void **)&host = dlsym(RTLD_NEXT, \"writev\");
    held(fd);
    return host(fd, iov, count);
}

ssize_t write(int fd, const void *bytes, size_t count)
{
    static ssize_t (*host)(int, const void *, size_t);
    if (host == NULL)
        *(void **)&host = dlsym(RTLD_NEXT, \"write\");
    held(fd);
    return host(fd, bytes, count);
}
">>.

%% report Appendix E.18, §8.6, §11.2: a run whose program ends with more
%% written to a socket than its client has taken ends with status 0 once
%% the program has said its last line, while the client has read nothing.
%% The client then takes fewer bytes than were written, the socket's being
%% sent only until the runtime stops, and meets the connection's end.
%%
%% A regression test, written after the code: the job's halt ran the
%% host's flush, which waited without a limit for the socket's port to
%% write what it held, so that the run was held until the client read. It
%% does not cover a socket over TLS, a client that reads slowly, nor a run
%% ended by a termination, and it does not count the bytes the kernel's
%% buffers took, which no rule states. A node's end is ern_nodes_tests's
%% node_ends_over_an_unread_socket_test_, whose program this is. Its steps:
%% the build, the port's line, the connection, two lines, the run's end and
%% the client's reads.
run_ends_over_an_unread_socket_test_() ->
    ern_harness:counted_test({waits, 7}, fun run_ends_over_an_unread_socket/0).

run_ends_over_an_unread_socket() ->
    Root = filename:absname("build/unread_socket"),
    ok = del(Root),
    Program = ern_harness:unread_writer(Root),
    Megabytes = 32,
    Server = open_port({spawn, "../bin/ern run " ++ Program ++ " " ++ integer_to_list(Megabytes)},
                       [exit_status, stderr_to_stdout, binary]),
    try
        Client = ern_harness:connected(listening_port(Server), []),
        ?assertEqual(ok, said_line(Server, <<"accepted">>)),
        true = port_command(Server, "go\n"),
        ?assertEqual(ok, said_line(Server, <<"served: Right(Unit)">>)),
        ern_harness:step({ended, Server}),
        ?assertEqual(0, receive {Server, {exit_status, Status}} -> Status
                        after ern_harness:wait_ms() -> timeout
                        end),
        {Taken, End} = ern_harness:read_to_its_end(Client),
        ?assert(Taken < Megabytes * 1048576),
        ?assert(lists:member(End, [closed, econnreset])),
        ok = gen_tcp:close(Client)
    after
        %% a run a failed step left, its port still open, is killed by its
        %% process number
        case erlang:port_info(Server, os_pid) of
            {os_pid, OsPid} -> os:cmd("kill -KILL " ++ integer_to_list(OsPid));
            undefined -> ok
        end
    end.

%% report Appendix E.18: a program that writes more than the host takes,
%% closes its socket and ends cuts nothing off: `close` answers once the
%% bytes are with the kernel, so a far end outside the program, which
%% begins to read once the program says that it closes, takes every byte
%% and then the connection's close, and the run ends with status 0.
%%
%% Written first, a regression test: the close that was a send answered at
%% once, the run's halt cut what the host held, and the far end took a part
%% of the bytes and then an orderly close, as neither end could see. Its
%% steps: the build, the connection, the program's line, the far end's
%% reads and the run's end.
close_sends_before_the_run_ends_test_() ->
    ern_harness:counted_test({waits, 5}, fun close_sends_before_the_run_ends/0).

close_sends_before_the_run_ends() ->
    Dir = close_sends_built("build/close_sends"),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listen),
    Megabytes = 64,
    Program = close_sends_run(Dir, [Port, Megabytes]),
    try
        FarEnd = ern_harness:accepted(Listen),
        ?assertEqual(ok, said_line(Program, <<"closing\n">>)),
        ?assertEqual({Megabytes * 1048576, closed}, ern_harness:read_to_its_end(FarEnd)),
        ?assertEqual({0, <<>>}, ern_harness:collected(Program, 1)),
        ok = gen_tcp:close(FarEnd)
    after
        gen_tcp:close(Listen),
        killed(Program)
    end.

%% report Appendix E.18: over TLS too a program that writes more than the
%% host takes, closes its socket and ends cuts nothing off: `close` answers
%% once the bytes and the record that ends the connection are with the
%% kernel, so a far end outside the program, of the host's own `ssl`, which
%% begins to read once the program says that it closes, takes every byte,
%% the run ends with status 0, and the far end, reading on only then, reads
%% the record. The far end tells the record by how its process of the
%% connection ends: as the peer's close after the record, and as the
%% transport's close without it.
%%
%% Written first, a regression test of the close that waits for the record
%% alone: on the code before it, whose close waited for the host's close,
%% it passed too, in its first form, which read the close at once. Its
%% steps: the build, the connection's accept and its handshake, the
%% program's line, the far end's taking of the bytes, the run's end, the
%% far end's read of the close and the end of its process of the
%% connection.
%%
%% The far end reads the close only once the run has ended, so that the
%% record has come before it reads. Written first again, a regression test
%% of the far end: reading by the host's `ssl:recv`, it ended as the
%% transport's close in every run, the record having come
%% (ern_tcp_tests:tls_taken/2).
close_sends_its_record_before_the_run_ends_test_() ->
    ern_harness:counted_test({waits, 8}, fun close_sends_its_record_before_the_run_ends/0).

close_sends_its_record_before_the_run_ends() ->
    Dir = close_sends_built("build/close_sends_tls"),
    {ok, _} = application:ensure_all_started(ssl),
    #{server := {Certificate, Key}} = ern_tcp_tests:pki(),
    {ok, Listen} = ssl:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}},
                                  {certfile, Certificate}, {keyfile, Key}]),
    {ok, {_, Port}} = ssl:sockname(Listen),
    Megabytes = 64,
    Size = Megabytes * 1048576,
    Program = close_sends_run(Dir, [Port, Megabytes, tls]),
    try
        ok = ern_harness:step({accepted, Listen}),
        {ok, Handshaking} = ssl:transport_accept(Listen, ern_harness:wait_ms()),
        ok = ern_harness:step({handshake, Handshaking}),
        {ok, FarEnd} = ssl:handshake(Handshaking, ern_harness:wait_ms()),
        Connection = ern_tcp_tests:tls_connection_of(self()),
        ConnectionRef = erlang:monitor(process, Connection),
        ?assertEqual(ok, said_line(Program, <<"closing\n">>)),
        ok = ern_harness:step({taken, FarEnd}),
        ?assertEqual(Size, case ssl:recv(FarEnd, Size, ern_harness:wait_ms()) of
                               {ok, Bytes} -> byte_size(Bytes);
                               Failed -> Failed
                           end),
        ?assertEqual({0, <<>>}, ern_harness:collected(Program, 1)),
        ok = ern_harness:step({closed, FarEnd}),
        ?assertEqual({0, {error, closed}}, ern_tcp_tests:tls_taken(FarEnd, 0)),
        ok = ern_harness:step({ended, Connection}),
        ?assertEqual({shutdown, peer_close},
                     receive
                         {'DOWN', ConnectionRef, process, Connection, Why} -> Why
                     after ern_harness:wait_ms() ->
                         still_running
                     end)
    after
        ssl:close(Listen),
        killed(Program)
    end.

%% The program of the two tests above, built in Dir, a directory of each
%% test's own, since the two may run side by side.
close_sends_built(Dir) ->
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/close_sends.ern", [<<"
// Report Appendix E.18: a program that connects to the port it is given,
// over TLS where a third argument is given, writes the megabytes it is
// given in one write, says that it closes, and closes the socket as its
// last act.

export fn main() : Unit =
    match List.map(Os.arguments, String.toInt) {
        [Some(port), Some(megabytes)] -> sent(Tcp.connect(\"127.0.0.1\", port, waitMs()), megabytes)
      | [Some(port), Some(megabytes), _] ->
            sent(Tcp.connectTls(\"127.0.0.1\", port, Tcp.Unverified, waitMs()), megabytes)
      | _ -> Unit
    }

fn sent(connected : Either(Io.Error, Address(Tcp.SocketMsg)), megabytes : Int) : Unit =
    match connected {
        Right(socket) ->
            match Tcp.write(socket, Bytes.repeat(<<120>>, megabytes * 1048576), waitMs()) {
                Right(_) -> {
                    Io.println(\"closing\");
                    Tcp.close(socket)
                }
              | Left(error) ->
                    Io.println(Io.show(error))
            }
      | Left(error) ->
            Io.println(Io.show(error))
    }
">>, ern_harness:wait_ms_declaration()]),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/close_sends.ern"),
    Dir.

%% The program of close_sends_built/1 run with Arguments.
close_sends_run(Dir, Arguments) ->
    open_port({spawn_executable, filename:absname("../bin/ern")},
              [{args, ["run", "close_sends.erc"]
                      ++ [case Argument of
                              tls -> "tls";
                              _ -> integer_to_list(Argument)
                          end || Argument <- Arguments]},
               {cd, Dir}, exit_status, stderr_to_stdout, binary]).

%% A run a failed step left, its port still open, killed by its process
%% number.
killed(Program) ->
    case erlang:port_info(Program, os_pid) of
        {os_pid, OsPid} -> os:cmd("kill -KILL " ++ integer_to_list(OsPid));
        undefined -> ok
    end.

%% report §12.1: a program writing faster than its reader reads is held to
%% the reader's pace, so what it has written and the reader has not taken
%% is not held in the node. A regression test, written after the code: two
%% million lines to a pipe read late held about 650 MB, where the node
%% itself takes under 100.
%%
%% The reader takes a twentieth of the program's lines a byte at a time,
%% then stops and says so, holding the pipe open; the node's memory is read
%% at that word, and the reader then goes, which ends the program with
%% status 141. A byte at a time, the reader takes about a twenty-fourth of
%% what a program not held to its pace writes, so such a program has
%% written all its lines by the reader's word: made so, its print a send to
%% a stream that queued, the node held 683 MB there, and held to its pace
%% 84. The test does not cover a reader that takes nothing, nor standard
%% error. Its steps: the build, and the command that runs the program to
%% the reader's word and to its end.
paced_output_test_() ->
    ern_harness:counted_test({waits, 2}, fun paced_output/0).

paced_output() ->
    Dir = "build/paced",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir),
    Lines = 2000000,
    ok = file:write_file(Dir ++ "/flood.ern",
                         ["fn loop(n : Int) : Unit =\n"
                          "    if n == 0 then Unit\n"
                          "    else { Io.println(\"a line of output a slow reader takes late\");\n"
                          "        loop(n - 1) }\n"
                          "export fn main() : Unit = loop(", integer_to_list(Lines), ")\n"]),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/flood.ern"),
    Line = byte_size(<<"a line of output a slow reader takes late\n">>),
    {Taken, Go} = {fifo(Dir ++ "/taken"), fifo(Dir ++ "/go")},
    Reader = "{ dd bs=1 count=" ++ integer_to_list(Lines div 20 * Line) ++ " of=/dev/null "
             "status=none; echo > " ++ Taken ++ "; read go < " ++ Go ++ "; }",
    {0, Output} = sh("sh -c '{ ../bin/ern run " ++ Dir ++ "/flood.erc; echo $? > " ++ Dir
                     ++ "/status; } | " ++ Reader ++ " & read taken < " ++ Taken ++ "; "
                     "ps -eo rss,comm,args | grep \"beam.smp.*[f]lood.erc\" | head -1; "
                     "echo > " ++ Go ++ "; wait'"),
    [Rss | _] = string:lexemes(binary_to_list(Output), " \n"),
    ?assert(list_to_integer(Rss) < 250000),
    ?assertEqual({ok, <<"141\n">>}, file:read_file(Dir ++ "/status")).

%% report §11.2: a module a `foreign fn` names is the host's own or one on
%% the load path, and the working directory is neither. A regression test:
%% the host kept the working directory on its code path ahead of the load
%% path, so a module of that name there was the one called. It does not
%% cover `ern test` and `ern shell`, which set the path the same way. Its
%% steps: the two probes' compiles, the build and the run.
foreign_module_test_() ->
    ern_harness:counted_test({waits, 4}, fun foreign_module/0).

foreign_module() ->
    Dir = filename:absname("build/foreign"),
    ok = del(Dir),
    Ern = filename:absname("../bin/ern"),
    Probe = fun(Where, Number) ->
                ok = filelib:ensure_path(Where),
                ok = file:write_file(Where ++ "/ern_probe.erl",
                                     "-module(ern_probe).\n-export([n/0]).\nn() -> "
                                     ++ integer_to_list(Number) ++ ".\n"),
                {0, _} = sh("erlc -o " ++ Where ++ " " ++ Where ++ "/ern_probe.erl")
            end,
    Probe(Dir ++ "/prog", 1),
    Probe(Dir ++ "/work", 2),
    ok = file:write_file(Dir ++ "/prog/which.ern",
                         "foreign fn n() : Int = \"ern_probe:n/0\"\n"
                         "export fn main() : Unit = Io.println(Int.toString(n()))\n"),
    {0, _} = sh(Ern ++ " build --source-root " ++ Dir ++ "/prog " ++ Dir ++ "/prog/which.ern"),
    ?assertEqual({0, <<"1\n">>}, sh(Ern ++ " run ../prog/which.erc", [{cd, Dir ++ "/work"}])).

%% report §11: a job whose standard output or standard error has no reader
%% any more ends at once with status 141, and leaves no crash dump. A
%% regression test: every job but a program's run halted the host, which
%% wrote erl_crash.dump into the working directory; the release review
%% found the shell in line mode ending with status 0 and the host's report
%% of the failed write. The reader closes its end of the pipe and then says
%% so through a FIFO, which the job's side waits on before the job starts.
%% It does not cover a reader that goes while the job writes, nor one
%% stream gone and the other read. Its steps: the seven jobs and the
%% shell's.
closed_pipe_test_() ->
    ern_harness:counted_test({waits, 8}, fun closed_pipe/0).

closed_pipe() ->
    Dir = filename:absname("build/closed_pipe"),
    ok = del(Dir),
    Home = Dir ++ "/home",
    ok = filelib:ensure_path(Home),
    Ern = filename:absname("../bin/ern"),
    Gone = fifo(Dir ++ "/gone"),
    Closed = "{ exec <&-; echo > " ++ Gone ++ "; }",
    StatusOf = fun(Job) ->
                   {0, _} = sh("sh -c 'cd " ++ Dir ++ " && ( read gone < " ++ Gone ++ "; HOME="
                               ++ Home ++ " " ++ Ern ++ " " ++ Job
                               ++ " 2>&1; echo $? > status ) | " ++ Closed ++ "'"),
                   {ok, Text} = file:read_file(Dir ++ "/status"),
                   string:trim(Text)
               end,
    [?assertEqual({Job, <<"141">>}, {Job, StatusOf(Job)})
     || Job <- ["--version", "--help", "build missing.ern", "run missing.erc", "test --help",
                "doc " ++ filename:absname("../src/stdlib/list.ern"), "shell < /dev/null"]],
    ?assertNot(filelib:is_file(Dir ++ "/erl_crash.dump")),
    {0, _} = sh("sh -c 'cd " ++ Dir ++ " && ( read gone < " ++ Gone ++ "; echo 1 | HOME=" ++ Home
                ++ " " ++ Ern ++ " shell 2> err; echo $? > status ) | " ++ Closed ++ "'"),
    ?assertEqual({ok, <<"141\n">>}, file:read_file(Dir ++ "/status")),
    ?assertEqual({ok, <<>>}, file:read_file(Dir ++ "/err")).

%% report §11, §11.8: a job whose standard output or standard error is
%% closed as it begins ends with status 141 and writes nothing. A
%% regression test: the host opened /dev/null in the stream's place, and
%% the job wrote there and ended with status 0
closed_stream_test_() ->
    ern_harness:counted_test({waits, 3}, fun closed_stream/0).

closed_stream() ->
    Ern = filename:absname("../bin/ern"),
    ?assertEqual({141, <<>>}, sh(Ern ++ " --version >&- 2>/dev/null")),
    ?assertEqual({141, <<>>}, sh(Ern ++ " shell < /dev/null >/dev/null 2>&-")),
    ?assertEqual({0, <<>>}, sh(Ern ++ " --version >/dev/null")).

%% report §11, §11.2: what the host logs as a warning is written on the
%% job's standard error as the host formats it, as UTF-8, the time first
%% where the job's lines are stamped, as they are on a file, and nothing of
%% it on standard output; and what it logged before the job's end is
%% written before the job ends: a program whose last act has the host log a
%% warning, its text beyond Latin-1.
%%
%% Written before the code, under which the warning stood on standard
%% output and the program waited for the host's handler itself. It does not
%% cover an error the host logs of its own process, which takes the same
%% way.
host_warning_test_() ->
    ern_harness:counted_test({waits, 2}, fun host_warning/0).

host_warning() ->
    Dir = "build/warned",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/warned.ern",
                         "foreign fn warn(text : String) : Unit = \"logger:warning/1\"\n"
                         "export fn main() : Unit = {\n"
                         "    Io.println(\"written\");\n"
                         "    warn(\"a warning, caf\\u{e9} \\u{2603}\")\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/warned.ern"),
    {0, Output} = sh("sh -c '../bin/ern run " ++ Dir ++ "/warned.erc 2> " ++ Dir ++ "/err'"),
    ?assertEqual(<<"written\n">>, Output),
    {ok, Said} = file:read_file(Dir ++ "/err"),
    ?assertMatch({match, _}, re:run(Said, "^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d{3}Z "
                                    "=WARNING REPORT==== ")),
    ?assertEqual({match, [<<"a warning, café ☃"/utf8>>]},
                 re:run(Said, "^a warning.*$", [multiline, {capture, first, binary}])).

%% report §11: what the host logs as a warning is written as the host's own
%% handler writes it, and nothing of it on standard output. Text its
%% formatter gives that Unicode refuses is a line that says so, and the
%% warnings after it are written; a warning logged under a domain of its
%% own is written; and a report that names no function to format it is
%% formatted as the host formats its own, a line for each of its pairs.
%% Report §11: no blank line follows a report whose message ends a line,
%% as the emulator's of a process ended by a raise does; each begins with
%% the time, the job's lines stamped on a file (§11.2).
%%
%% A regression test: the first warning raised in the job's handler, which
%% the host removed for the rest of the job, writing its notice on standard
%% output past the job's streams; the host's filters dropped the warning of
%% a domain of its own; and the report was written as the map it is, its
%% label a line of it. It does not cover a formatter that crashes, which a
%% job's host is never given.
host_formatting_test_() ->
    ern_harness:counted_test({waits, 2}, fun host_formatting/0).

host_formatting() ->
    Dir = "build/host_formatting",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/formatted.ern",
                         "foreign fn warn(text : String) : Unit = \"logger:warning/1\"\n"
                         "foreign fn warnOf(format : String, args : List(Int)) : Unit =\n"
                         "    \"logger:warning/2\"\n"
                         "foreign fn warnIn(format : String, args : List(Int), "
                         "meta : Foreign.Term) : Unit =\n"
                         "    \"logger:warning/3\"\n"
                         "foreign fn report(report : Foreign.Term) : Unit = \"logger:warning/1\"\n"
                         "foreign fn mapOf(pairs : List(#(Foreign.Term, Foreign.Term))) : "
                         "Foreign.Term =\n"
                         "    \"maps:from_list/1\"\n"
                         "export fn main() : Unit = {\n"
                         "    warnOf(\"a char Unicode refuses: ~tc\", [55296]);\n"
                         "    warn(\"a warning after it\");\n"
                         "    let mylib = Foreign.atom(\"mylib\");\n"
                         "    let domain = mapOf([named(\"domain\", Foreign.term([mylib]))]);\n"
                         "    warnIn(\"a warning of a domain of its own\", [], domain);\n"
                         "    let label = Foreign.term(#(mylib, Foreign.atom(\"event\")));\n"
                         "    let pairs = Foreign.term([#(Foreign.atom(\"a\"), 1)]);\n"
                         "    report(mapOf([named(\"label\", label), named(\"report\", pairs)]));\n"
                         "    warnOf(\"a line ended~n\", [])\n"
                         "}\n"
                         "fn named(name : String, value : Foreign.Term) : "
                         "#(Foreign.Term, Foreign.Term) =\n"
                         "    #(Foreign.atom(name), value)\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/formatted.ern"),
    ?assertEqual({0, <<>>},
                 sh("sh -c '../bin/ern run " ++ Dir ++ "/formatted.erc 2> " ++ Dir ++ "/err'")),
    {ok, Said} = file:read_file(Dir ++ "/err"),
    ?assertEqual(<<"Z FORMATTER ERROR: bad return value\n"
                   "Z =WARNING REPORT====\na warning after it\n"
                   "Z =WARNING REPORT====\na warning of a domain of its own\n"
                   "Z =WARNING REPORT====\n    a: 1\n"
                   "Z =WARNING REPORT====\na line ended\n">>,
                 re:replace(re:replace(Said, "^\\d{4}-\\d\\d-\\d\\dT[0-9:.]{12}Z", "Z",
                                       [multiline, global, {return, binary}]),
                            "^(Z =WARNING REPORT====) .* ===$", "\\1",
                            [multiline, global, {return, binary}])).

%% report §11.2: a fault line writes a control character of the cause as
%% its escape, so that a fault is one line, its trace beneath it. A
%% regression test: a cause's line feed wrote a second line, which forged
%% another fault, and its escape reached the terminal as itself
fault_line_escaped_test_() ->
    ern_harness:counted_test({waits, 2}, fun fault_line_escaped/0).

fault_line_escaped() ->
    Dir = "build/escaped",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/forged.ern",
                         "export fn main() : Unit =\n"
                         "    fault(\"a\\u{1b}[31m\\nX.main faulted: forged\")\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/forged.ern"),
    ErrorFile = Dir ++ "/err",
    {1, _} = sh("../bin/ern run " ++ Dir ++ "/forged.erc 2> " ++ ErrorFile),
    {ok, Text} = file:read_file(ErrorFile),
    ?assertMatch({_, _}, binary:match(Text, <<"Forged.main faulted: a\\u{1B}[31m\\nX.main"
                                              " faulted: forged\n">>)),
    ?assertEqual(1, length(untraced(binary:split(Text, <<"\n">>, [global, trim])))).

%% report §11.2: where standard error is a file, a fault line begins with
%% the time, in UTC as RFC 3339 writes it; where it is a service manager's
%% journal, as JOURNAL_STREAM names it, it does not, and a terminal's is
%% ern_terminal_tests' to show. Written with the code. Report §7.3, §11.2:
%% beneath the line its trace, a frame a line, indented by four spaces and
%% not stamped, a regression test written after the code, where a cause
%% stated with its rule (§7.4) had none
stamped_test_() ->
    ern_harness:counted_test({waits, 3}, fun stamped/0).

stamped() ->
    Dir = "build/stamped",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/faulty.ern",
                         "export fn main() : Unit = {\n"
                         "    let z = List.size([]);\n"
                         "    let _ = 1 / z;\n"
                         "    Unit\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/faulty.ern"),
    ErrorFile = Dir ++ "/err",
    {1, _} = sh("../bin/ern run " ++ Dir ++ "/faulty.erc 2> " ++ ErrorFile),
    {ok, Stamped} = file:read_file(ErrorFile),
    ?assertMatch({match, _}, re:run(Stamped, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:"
                                             "[0-9]{2}\\.[0-9]{3}Z Faulty\\.main faulted: "
                                             "division by zero\n    erlang:'div'/2\n"
                                             "    Faulty\\.main:3\n(    [^\n]*\n)*$")),
    ok = file:write_file(ErrorFile, <<>>),
    {ok, #file_info{major_device = Device, inode = Inode}} = file:read_file_info(ErrorFile),
    {1, _} = sh("env JOURNAL_STREAM=" ++ integer_to_list(Device) ++ ":" ++ integer_to_list(Inode)
                ++ " ../bin/ern run " ++ Dir ++ "/faulty.erc 2> " ++ ErrorFile),
    ?assertMatch({ok, <<"Faulty.main faulted: division by zero\n    erlang:'div'/2\n"
                        "    Faulty.main:3\n", _/binary>>}, file:read_file(ErrorFile)).

%% report §6.3, §7.3, §11.2, §11.8: a fault that stands as the entry point
%% returns ends the entry process, and `ern run` exits with status 1. Where
%% standard error is a file, the fault's line begins with its report's
%% time, the moment the fault arose: before the time of the line of Io.log
%% written after it, once the clock has moved past it. The fault is one in
%% an adapted address's function (§6.5), applied in the sender, which
%% stands in the entry process's mailbox once its `send` returns
standing_stamped_test_() ->
    ern_harness:counted_test({waits, 2}, fun standing_stamped/0).

standing_stamped() ->
    Dir = "build/standing_stamped",
    ok = filelib:ensure_path(Dir),
    %% the sleep waits for the clock's next millisecond, so that the log's
    %% time is past the fault's, which only the clock tells of
    ok = file:write_file(Dir ++ "/standing.ern",
                         "type Msg = Go\n"
                         "export fn main() : Unit receiving Msg = {\n"
                         "    send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1);\n"
                         "    Clock.sleep(1);\n"
                         "    Io.log(\"returns\")\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/standing.ern"),
    ErrorFile = Dir ++ "/err",
    {1, _} = sh("../bin/ern run " ++ Dir ++ "/standing.erc 2> " ++ ErrorFile),
    {ok, Stamped} = file:read_file(ErrorFile),
    Time = "([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z) ",
    {match, [Logged, Faulted]} =
        re:run(Stamped, "^" ++ Time ++ "returns\n" ++ Time ++ "Standing\\.main faulted: standing\n"
                        "    Standing\\.main:3\n$", [{capture, all_but_first, binary}]),
    ?assert(Faulted < Logged).

%% report Appendix E.1, §11.2: where standard error is a file, a line of
%% Io.log begins with its time as the fault line of the same run does, in
%% UTC as RFC 3339 writes it, once for a text of two lines, and a line of
%% printlnError does not; where it is a journal, as JOURNAL_STREAM names
%% it, neither does, and a terminal's is ern_terminal_tests' to show
logged_test_() ->
    ern_harness:counted_test({waits, 3}, fun logged/0).

logged() ->
    Dir = "build/logged",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/logged.ern",
                         "export fn main() : Unit = {\n"
                         "    Io.log(\"one\");\n"
                         "    Io.printlnError(\"plain\");\n"
                         "    Io.log(\"two\\nlines\");\n"
                         "    let z = List.size([]);\n"
                         "    let _ = 1 / z;\n"
                         "    Unit\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/logged.ern"),
    ErrorFile = Dir ++ "/err",
    {1, _} = sh("../bin/ern run " ++ Dir ++ "/logged.erc 2> " ++ ErrorFile),
    {ok, Stamped} = file:read_file(ErrorFile),
    Time = "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z ",
    ?assertMatch({match, _}, re:run(Stamped, "^" ++ Time ++ "one\nplain\n" ++ Time
                                    ++ "two\nlines\n" ++ Time
                                    ++ "Logged\\.main faulted: division by zero\n")),
    ok = file:write_file(ErrorFile, <<>>),
    {ok, #file_info{major_device = Device, inode = Inode}} = file:read_file_info(ErrorFile),
    {1, _} = sh("env JOURNAL_STREAM=" ++ integer_to_list(Device) ++ ":" ++ integer_to_list(Inode)
                ++ " ../bin/ern run " ++ Dir ++ "/logged.erc 2> " ++ ErrorFile),
    ?assertMatch({ok, <<"one\nplain\ntwo\nlines\nLogged.main faulted: division by zero\n",
                        _/binary>>}, file:read_file(ErrorFile)).

%% report Appendix E.1, E.24, §11.2: a line of Io.log that a test captures
%% has no time, so that `ern test` of a program whose test holds the line
%% to its text passes where standard error is a file, a pipe or a journal,
%% as JOURNAL_STREAM names it, as at a terminal, which ern_terminal_tests
%% shows; nothing reaches standard error. A regression test: in a file and
%% in a pipe the captured line began with its time, and the test failed
captured_log_test_() ->
    ern_harness:counted_test({waits, 4}, fun captured_log/0).

captured_log() ->
    Dir = "build/captured_log",
    0 = build("--source-root fixtures/terminal --build-root " ++ Dir
              ++ " fixtures/terminal/captured_log.ern"),
    Test = "../bin/ern test " ++ Dir ++ "/captured_log.erc",
    Passed = <<"captures a log line: passed\n1 case, 0 failed\n">>,
    ErrorFile = Dir ++ "/err",
    ?assertEqual({0, Passed}, sh(Test ++ " 2> " ++ ErrorFile)),
    ?assertEqual({ok, <<>>}, file:read_file(ErrorFile)),
    %% the run's status is written into the pipe, since the shell's own
    %% would be cat's
    ?assertEqual({0, <<Passed/binary, "status 0\n">>},
                 sh("sh -c '{ " ++ Test ++ " 2>&1; echo status $?; } | cat'")),
    {ok, #file_info{major_device = Device, inode = Inode}} = file:read_file_info(ErrorFile),
    ?assertEqual({0, Passed},
                 sh("env JOURNAL_STREAM=" ++ integer_to_list(Device) ++ ":"
                    ++ integer_to_list(Inode) ++ " " ++ Test ++ " 2> " ++ ErrorFile)),
    ?assertEqual({ok, <<>>}, file:read_file(ErrorFile)).

%% report §8.6, §11.2: the host's termination and hangup end `ern run` by the
%% signal itself once its output is flushed, so that the process that started
%% it sees a signal's end, as a service manager counts a stop it asked for. A
%% regression test, written after the code: it exited with 128 plus the
%% signal's number, which a shell reads the same and a service manager as a
%% failure. Each signal is sent once the program has said it runs, since a
%% signal that comes as the host itself starts is dropped; sent two seconds
%% after the start, it came then under load. Its steps: the build, and for
%% each signal the wait for the program's line and its end.
signal_end_test_() ->
    ern_harness:counted_test({waits, 5}, fun signal_end/0).

signal_end() ->
    Dir = "build/signal_end",
    ok = filelib:ensure_path(Dir),
    %% the program's timer keeps its wait from being a deadlock (report
    %% §8.6), and is one step of the harness's: each signal is sent once the
    %% program's line is read, which the program writes as its wait begins
    ok = file:write_file(Dir ++ "/waits.ern",
                         ["export fn main() : Unit receiving Never = {\n"
                          "    Io.println(\"running\");\n"
                          "    Clock.sleep(", ern_harness:wait_ms_text(), ");\n"
                          "    Io.println(\"late\")\n"
                          "}\n"]),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/waits.ern"),
    Python = "import subprocess, signal\n"
             "for s in (signal.SIGTERM, signal.SIGHUP):\n"
             "    p = subprocess.Popen(['../bin/ern', 'run', '" ++ Dir ++ "/waits.erc'],\n"
             "                         stdout=subprocess.PIPE)\n"
             "    p.stdout.readline()\n"
             "    p.send_signal(s)\n"
             "    print(p.wait(timeout="
             ++ integer_to_list(ern_harness:wait_ms() div 1000) ++ "))\n",
    ok = file:write_file(Dir ++ "/signals.py", Python),
    ?assertEqual({0, <<"-15\n-1\n">>}, scripted("python3 " ++ Dir ++ "/signals.py", 4)).

%% report §8.6, §11.2, §11.8, Appendix E.23: `ern` ends by the signal only
%% where the signal ended the program. A termination that began the end
%% ends `ern` by it once the subscriber has answered; a subscriber's
%% Os.exit while the end waits gives its status, and a stream that could
%% no longer be written while it waited gives 141. Where an Os.exit or
%% main's return began the end, what began it stands: a termination that
%% comes while the end waits cuts the wait short, with the status of what
%% began it. One signal is sent there, since a second could reach a runner
%% already gone and end it by itself.
%%
%% A wait cut short, by the subscriber's Os.exit or by a termination, says
%% on standard error whom it left unanswered (§11.2). A regression test,
%% written after the fix: once a termination had come, `ern` ended by it
%% whatever ended the program; the cut-short line, written after the code.
%% Its steps: the build, and for each of the five runs the wait for its
%% line and its end.
end_status_test_() ->
    ern_harness:counted_test({waits, 11}, fun end_status/0).

end_status() ->
    Dir = "build/end_status",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/told.ern",
                         "type Msg = Terminating(Reply(Unit)) | Ready\n"
                         "export fn main() : Unit receiving Msg =\n"
                         "    match Os.arguments {\n"
                         "        [how, began] -> {\n"
                         "            let me = self();\n"
                         "            let _ = spawn(fn() : Unit receiving Msg = subscriber(how,"
                         " me));\n"
                         "            receive {\n"
                         "                Ready -> ended(began)\n"
                         "              | Terminating(reply) -> answer(reply, Unit)\n"
                         "            }\n"
                         "        }\n"
                         "      | _ -> Unit\n"
                         "    }\n"
                         "fn ended(began : String) : Unit receiving Msg =\n"
                         "    match began {\n"
                         "        \"termination\" -> {\n"
                         "            Io.println(\"running\");\n"
                         "            receive { Ready -> Unit }\n"
                         "        }\n"
                         "      | \"exit\" -> Os.exit(3)\n"
                         "      | _ -> Unit\n"
                         "    }\n"
                         "fn subscriber(how : String, main : Address(Msg)) : Unit receiving Msg"
                         " = {\n"
                         "    Os.subscribeTermination(Terminating);\n"
                         "    send(main, Ready);\n"
                         "    receive {\n"
                         "        Terminating(reply) -> told(how, reply)\n"
                         "      | Ready -> Unit\n"
                         "    }\n"
                         "}\n"
                         "fn told(how : String, reply : Reply(Unit)) : Unit receiving Msg = {\n"
                         "    Io.println(\"told\");\n"
                         "    match how {\n"
                         "        \"exit\" -> {\n"
                         "            let _ : Unit = Os.exit(5);\n"
                         "            answer(reply, Unit)\n"
                         "        }\n"
                         "      | \"answer\" -> answer(reply, Unit)\n"
                         "      | _ -> held(reply)\n"
                         "    }\n"
                         "}\n"
                         "fn held(reply : Reply(Unit)) : Unit receiving Msg =\n"
                         "    receive {\n"
                         "        Terminating(other) -> {\n"
                         "            answer(other, Unit);\n"
                         "            held(reply)\n"
                         "        }\n"
                         "      | Ready -> held(reply)\n"
                         "    }\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/told.ern"),
    Python = "import subprocess, signal, re\n"
             "def run(name, how, began, until, signals, close=False):\n"
             "    p = subprocess.Popen(['../bin/ern', 'run', '" ++ Dir ++ "/told.erc', how,"
             " began], stdout=subprocess.PIPE, stderr=subprocess.PIPE)\n"
             "    for line in p.stdout:\n"
             "        if line == until + b'\\n':\n"
             "            break\n"
             "    if close:\n"
             "        p.stdout.close()\n"
             "    for s in signals:\n"
             "        p.send_signal(s)\n"
             "    status = p.wait(timeout="
             ++ integer_to_list(ern_harness:wait_ms() div 1000) ++ ")\n"
             "    cut = [re.sub(rb'^\\S+Z ', b'', line).decode()\n"
             "           for line in p.stderr.read().splitlines() if b'cut short' in line]\n"
             "    print(name, status, *cut)\n"
             "run('answered', 'answer', 'termination', b'running', [signal.SIGTERM])\n"
             "run('exited', 'exit', 'termination', b'running', [signal.SIGTERM])\n"
             "run('gone', 'answer', 'termination', b'running', [signal.SIGTERM], True)\n"
             "run('exit began', 'hold', 'exit', b'told', [signal.SIGTERM])\n"
             "run('return began', 'hold', 'return', b'told', [signal.SIGTERM])\n",
    ok = file:write_file(Dir ++ "/statuses.py", Python),
    Cut = "the end was cut short, 1 subscriber unanswered: Told.main:6",
    ?assertEqual({0, iolist_to_binary(["answered -15\n",
                                       "exited 5 ", Cut, "\n",
                                       "gone 141\n",
                                       "exit began 3 ", Cut, "\n",
                                       "return began 0 ", Cut, "\n"])},
                 scripted("python3 " ++ Dir ++ "/statuses.py", 10)).

%% report §8.6, §11.2: a subscriber that faults while it is told has its
%% fault's line written before the line that says it ended without
%% answering, as they happened. A regression test, written after the fix:
%% under `ern run` the second came first in every run, the process that
%% told the subscriber learning of its end before the reaper had reported
%% the fault; it runs the program several times, since the order was one
%% of scheduling. Main returns once the keeper has subscribed, so that the
%% subscription is made before the end looks for it. Its steps: the build
%% and the five runs.
fault_before_its_end_test_() ->
    ern_harness:counted_test({waits, 6}, fun fault_before_its_end/0).

fault_before_its_end() ->
    Dir = "build/fault_before_its_end",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/faulty.ern",
                         "type Msg = Terminating(Reply(Unit)) | Ready\n"
                         "fn keeper(main : Address(Msg)) : Unit receiving Msg = {\n"
                         "    Os.subscribeTermination(Terminating);\n"
                         "    send(main, Ready);\n"
                         "    receive {\n"
                         "        Terminating(reply) -> {\n"
                         "            let _ = 1 / List.size([]);\n"
                         "            answer(reply, Unit)\n"
                         "        }\n"
                         "    }\n"
                         "}\n"
                         "export fn main() : Unit receiving Msg = {\n"
                         "    let me = self();\n"
                         "    let _ = spawn(fn() : Unit receiving Msg = keeper(me));\n"
                         "    receive { Ready -> Unit }\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/faulty.ern"),
    lists:foreach(
      fun(_) ->
          {0, Output} = sh("../bin/ern run " ++ Dir ++ "/faulty.erc"),
          ?assertEqual([<<"the end waits for 1 subscriber: Faulty.main:14">>,
                        <<"the process <process.N> of Faulty.main:14 faulted: division by"
                          " zero">>,
                        <<"the subscriber Faulty.main:14 ended without answering">>],
                       untraced(unstamped_lines(ern_helpers:unnumbered(Output))))
      end, lists:seq(1, 5)).

%% report §8.6, §6.9, §11.2, Appendix E.23: a subscriber that faults when
%% it is told restarts, its fault's line written as a restart's before the
%% line that it restarted without answering; its new run subscribes again,
%% is told, said as it is told, prints and answers, and the end waits for
%% it. A holder, a
%% second subscriber, answers once the new run has been told, so that the
%% end waits for that run whatever order the host schedules it in; which
%% of the two answers is said first is the host's scheduling, and the test
%% does not fix it. A regression test, written after the code: the
%% restarted run's subscription was never told, and the end went on
%% without it.
restarted_subscriber_test_() ->
    ern_harness:counted_test({waits, 2}, fun restarted_subscriber/0).

restarted_subscriber() ->
    Dir = "build/restarted_subscriber",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/restarted.ern",
                         "type Msg = Ready | Done | Add(Int) | Terminating(Reply(Unit))\n"
                         "fn hold(main : Address(Msg)) : Unit receiving Msg = {\n"
                         "    Os.subscribeTermination(Terminating);\n"
                         "    send(main, Ready);\n"
                         "    receive {\n"
                         "        Terminating(reply) -> receive { Done -> answer(reply, Unit) }\n"
                         "    }\n"
                         "}\n"
                         "fn keeper(holder : Address(Msg), main : Address(Msg)) : Unit receiving"
                         " Msg"
                         " = {\n"
                         "    Os.subscribeTermination(Terminating);\n"
                         "    send(main, Ready);\n"
                         "    count(holder, 0)\n"
                         "}\n"
                         "fn count(holder : Address(Msg), n : Int) : Unit receiving Msg ="
                         " receive {\n"
                         "    Add(k) -> count(holder, n + k)\n"
                         "  | Terminating(reply) -> if n > 0 then {\n"
                         "        let _ = 1 / List.size([]);\n"
                         "        answer(reply, Unit)\n"
                         "    } else {\n"
                         "        Io.println(\"told again\");\n"
                         "        send(holder, Done);\n"
                         "        answer(reply, Unit)\n"
                         "    }\n"
                         "}\n"
                         "export fn main() : Unit receiving Msg = {\n"
                         "    let me = self();\n"
                         "    let holder = spawn(fn() : Unit receiving Msg = hold(me));\n"
                         "    let limit = RestartLimit(restarts = 1, within = 5000);\n"
                         "    let k = spawn(restarting(limit, fn() : Unit receiving Msg"
                         " = keeper(holder, me)));\n"
                         "    send(k, Add(1));\n"
                         "    receive { Ready -> Unit };\n"
                         "    receive { Ready -> Unit }\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/restarted.ern"),
    ErrorFile = Dir ++ "/err",
    ?assertEqual({0, <<"told again\n">>},
                 sh("../bin/ern run " ++ Dir ++ "/restarted.erc 2> " ++ ErrorFile)),
    {ok, Said} = file:read_file(ErrorFile),
    [Waits, Faulted, Restarted, Too | Answers] =
        untraced(unstamped_lines(ern_helpers:unnumbered(Said))),
    ?assertEqual({<<"the end waits for 2 subscribers: Restarted.main:27, Restarted.main:29">>,
                  <<"the process <process.N> of Restarted.main:29 faulted, restarted: division"
                    " by zero">>,
                  <<"the subscriber Restarted.main:29 restarted without answering">>,
                  <<"the end waits for Restarted.main:29 too">>},
                 {Waits, Faulted, Restarted, Too}),
    ?assertEqual([<<"the subscriber Restarted.main:27 answered">>,
                  <<"the subscriber Restarted.main:29 answered">>],
                 lists:sort(Answers)).

%% report §8.6, §11.2: while the end waits for its subscribers, a fault is
%% the process's own, its line written as it happens and its monitors
%% reading Fault(cause). Main's return began the end here; the keeper, a
%% subscriber, has the worker fault once it is told and answers once the
%% worker's Down has come. A regression test, written after the code: a
%% fault while the end waited after main's return was read as ProgramEnd,
%% the worker's Down said so, and no line was written. Its steps:
%% waiting_program/1's build and the run.
fault_while_the_end_waits_test_() ->
    ern_harness:counted_test({waits, 2}, fun fault_while_the_end_waits/0).

fault_while_the_end_waits() ->
    Dir = "build/fault_while_the_end_waits",
    waiting_program(Dir),
    ErrorFile = Dir ++ "/err",
    ?assertEqual({0, <<"Fault(\"division by zero\")\n">>},
                 sh("../bin/ern run " ++ Dir ++ "/waited.erc return 2> " ++ ErrorFile)),
    {ok, Said} = file:read_file(ErrorFile),
    ?assertEqual([<<"the end waits for 1 subscriber: Waited.started:16">>,
                  <<"the process <process.N> of Waited.started:15 faulted: division by zero">>,
                  <<"the subscriber Waited.started:16 answered">>],
                 untraced(unstamped_lines(ern_helpers:unnumbered(Said)))).

%% report §8.6, §11.2: as above where a termination began the end, main a
%% subscriber too, which answers and returns; the keeper has the worker
%% fault once main has ended, and the worker's fault is still its own
%% while the end waits for the keeper. `ern` ends by the signal, -15 as
%% Python reads it. The signal is sent once main has said it runs, both
%% subscriptions made. A regression test, written after the code: the
%% fault, after main's death and of no subscriber, was read as ProgramEnd
%% and not reported. Which of main's answer and the worker's fault is said
%% first is a matter of scheduling, and the test does not fix it. Its
%% steps: waiting_program/1's build, the wait for main's line and the
%% program's end.
fault_while_a_termination_waits_test_() ->
    ern_harness:counted_test({waits, 3}, fun fault_while_a_termination_waits/0).

fault_while_a_termination_waits() ->
    Dir = "build/fault_while_a_termination_waits",
    waiting_program(Dir),
    ErrorFile = Dir ++ "/err",
    Python = "import subprocess, signal, sys\n"
             "with open('" ++ ErrorFile ++ "', 'wb') as err:\n"
             "    p = subprocess.Popen(['../bin/ern', 'run', '" ++ Dir ++ "/waited.erc',"
             " 'termination'], stdout=subprocess.PIPE, stderr=err)\n"
             "    running = p.stdout.readline()\n"
             "    p.send_signal(signal.SIGTERM)\n"
             "    rest = p.stdout.read()\n"
             "    sys.stdout.buffer.write(running + rest + b'%d\\n'"
             " % p.wait(timeout=" ++ integer_to_list(ern_harness:wait_ms() div 1000) ++ "))\n",
    ok = file:write_file(Dir ++ "/terminated.py", Python),
    ?assertEqual({0, <<"running\nFault(\"division by zero\")\n-15\n">>},
                 scripted("python3 " ++ Dir ++ "/terminated.py", 2)),
    {ok, Said} = file:read_file(ErrorFile),
    Faulted = <<"the process <process.N> of Waited.started:15 faulted: division by zero">>,
    KeeperAnswered = <<"the subscriber Waited.started:16 answered">>,
    [Waits | Lines] = untraced(unstamped_lines(ern_helpers:unnumbered(Said))),
    ?assertEqual(<<"the end waits for 2 subscribers: Waited.main, Waited.started:16">>, Waits),
    ?assertEqual(lists:sort([<<"the subscriber Waited.main answered">>, Faulted, KeeperAnswered]),
                 lists:sort(Lines)),
    %% the keeper answers once the worker's Down has come
    {BeforeAnswer, _} = lists:splitwith(fun(Line) -> Line =/= KeeperAnswered end, Lines),
    ?assert(lists:member(Faulted, BeforeAnswer)).

%% A program whose end waits for a keeper, a subscriber of
%% Os.subscribeTermination that, once it is told and main has ended, has a
%% worker fault, prints the worker's Down's reason, and answers. Its
%% argument says what begins the end: main's return, or, with `termination`,
%% a termination, main then a subscriber that answers and returns.
waiting_program(Dir) ->
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/waited.ern",
                         "type Msg = Terminating(Reply(Unit)) | Ready | MainEnded(Down)"
                         " | WorkerEnded(Down)\n"
                         "type Order = Fail\n"
                         "export fn main() : Unit receiving Msg =\n"
                         "    match Os.arguments {\n"
                         "        [\"termination\"] -> {\n"
                         "            Os.subscribeTermination(Terminating);\n"
                         "            started();\n"
                         "            Io.println(\"running\");\n"
                         "            receive { Terminating(reply) -> answer(reply, Unit) }\n"
                         "        }\n"
                         "      | _ -> started()\n"
                         "    }\n"
                         "fn started() : Unit receiving Msg = {\n"
                         "    let me = self();\n"
                         "    let worker = spawn(fails);\n"
                         "    let _ = spawn(fn() : Unit receiving Msg = keeper(me, worker));\n"
                         "    receive { Ready -> Unit }\n"
                         "}\n"
                         "fn fails() : Unit receiving Order =\n"
                         "    receive {\n"
                         "        Fail -> {\n"
                         "            let _ = 1 / List.size([]);\n"
                         "            Unit\n"
                         "        }\n"
                         "    }\n"
                         "fn keeper(main : Address(Msg), worker : Address(Order)) : Unit"
                         " receiving Msg"
                         " = {\n"
                         "    Os.subscribeTermination(Terminating);\n"
                         "    monitor(Process.fromAddress(main), MainEnded);\n"
                         "    monitor(Process.fromAddress(worker), WorkerEnded);\n"
                         "    send(main, Ready);\n"
                         "    receive {\n"
                         "        Terminating(reply) -> {\n"
                         "            receive { MainEnded(_) -> Unit };\n"
                         "            send(worker, Fail);\n"
                         "            receive {\n"
                         "                WorkerEnded(down) -> {\n"
                         "                    Io.println(Io.show(down.reason));\n"
                         "                    answer(reply, Unit)\n"
                         "                }\n"
                         "            }\n"
                         "        }\n"
                         "    }\n"
                         "}\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/waited.ern").

%% Report §11.2: the lines a run wrote on standard error, in their order,
%% without the time each begins with where it is a file, as ern_nodes_tests
%% reads a node's streams too.
-spec unstamped_lines(binary()) -> [binary()].
unstamped_lines(Text) ->
    [unstamped_line(Line) || Line <- binary:split(Text, <<"\n">>, [global, trim])].

unstamped_line(Line) ->
    re:replace(Line, ?STAMP, "", [{return, binary}]).

%% report §11.2: a runtime whose loads have brought one of the host's
%% limits to four fifths says so on standard error at a run's start, once
%% the units are loaded and the bindings have their values, once, written
%% as a fault's line is, its time first where standard error is a file. The
%% program's binding makes the atoms that bring the host there, as many as
%% the host's own counts say. A regression test, written after the code.
limits_line_test_() ->
    ern_harness:counted_test({waits, 2}, fun limits_line/0).

limits_line() ->
    Dir = "build/limits_line",
    ok = filelib:ensure_path(Dir),
    ok = file:write_file(Dir ++ "/atoms.ern",
                         "foreign fn made(text : String) : Foreign.Term ="
                         " \"erlang:binary_to_atom/1\"\n"
                         "foreign fn host(item : Foreign.Term) : Int = \"erlang:system_info/1\"\n"
                         "fn fill(count : Int) : Unit =\n"
                         "    if count <= 0 then Unit else {\n"
                         "        let _ = made(\"limits_line_\" <> Int.toString(count));\n"
                         "        fill(count - 1)\n"
                         "    }\n"
                         "// the atoms that bring the host's to four fifths of its limit\n"
                         "let filled : Unit =\n"
                         "    fill((4 * host(Foreign.atom(\"atom_limit\")) + 4) / 5\n"
                         "         - host(Foreign.atom(\"atom_count\")))\n"
                         "export fn main() : Unit = Io.println(\"ran\")\n"),
    0 = build("--source-root " ++ Dir ++ " " ++ Dir ++ "/atoms.ern"),
    {0, Output} = sh("../bin/ern run " ++ Dir ++ "/atoms.erc 2> " ++ Dir ++ "/err.txt"),
    ?assertEqual(<<"ran\n">>, Output),
    {ok, Said} = file:read_file(Dir ++ "/err.txt"),
    ?assertMatch({match, _},
                 re:run(Said, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z the host has used [0-9]+ of"
                              " its [0-9]+ atoms, which it never gives back\n$")).

%% report §11: the host's termination ends a job that runs no program at
%% once, by the signal, and the host prints nothing of its own. A regression
%% test: a build given it stopped where it was, printed the host's report,
%% and ended with status 0 as if it had built everything.
%%
%% The tree is large enough that the signal comes while it builds, once its
%% first module is written, which the build's --verbose line says (report
%% §11.1), read as it is written; standard error holds no line but the
%% build's own. The build's end after the signal is one step of the
%% harness's (ern_harness:wait_ms/0), after which it is killed, so that
%% one that does not end fails the test and is not left running. The test
%% does not cover a signal that comes as the host itself starts, which the
%% host drops (docs/otp_bugs.md, report 2). Its steps: the build to its
%% first module and its end.
job_signal_end_test_() ->
    ern_harness:counted_test({waits, 2}, fun job_signal_end/0).

job_signal_end() ->
    Dir = "build/job_signal_end",
    ok = del(Dir),
    ok = filelib:ensure_path(Dir ++ "/tree"),
    [ok = file:write_file(Dir ++ "/tree/m" ++ integer_to_list(Number) ++ ".ern",
                          "export fn f(n : Int) : Int = n + " ++ integer_to_list(Number) ++ "\n")
     || Number <- lists:seq(1, 100)],
    %% unbuffered, so that a line is read as it comes and none after it is
    %% read ahead of the signal
    Python = "import subprocess, signal\n"
             "p = subprocess.Popen(['../bin/ern', 'build', '--verbose', '--build-root', '"
             ++ Dir ++ "/out', '" ++ Dir ++ "/tree'], stderr=subprocess.PIPE, bufsize=0)\n"
             "said = []\n"
             "for line in p.stderr:\n"
             "    said.append(line)\n"
             "    if line.startswith(b'compiled '):\n"
             "        break\n"
             "p.send_signal(signal.SIGTERM)\n"
             "try:\n"
             "    said += p.communicate(timeout="
             ++ integer_to_list(ern_harness:wait_ms() div 1000) ++ ")[1].splitlines(True)\n"
             "except subprocess.TimeoutExpired:\n"
             "    p.kill()\n"
             "    said += p.communicate()[1].splitlines(True)\n"
             "own = (b'source root ', b'build root ', b'compiled ', b'read ', b'removed ')\n"
             "print(p.returncode, b''.join(line for line in said"
             " if not line.startswith(own)).decode())\n",
    ok = file:write_file(Dir ++ "/job.py", Python),
    ?assertEqual({0, <<"-15 \n">>}, scripted("python3 " ++ Dir ++ "/job.py", 2)).

%% report §4.2, §11.1: the two-module pair in directory mode
modules_test_() ->
    ern_harness:counted_test({waits, 2}, fun modules/0).

modules() ->
    {0, _} = sh("../bin/ern build --build-root build/modules fixtures/programs/modules"),
    {0, Output} = sh("../bin/ern run build/modules/main.erc"),
    ?assertEqual(expected("modules"), sorted_lines(Output)).

%% report §4.2, §11.1, Appendix E.1: a program shows an address of a
%% mailbox type another module keeps private, which its build describes
%% from the interface that carries the type. A regression test: the build
%% ended with an internal error, its link holding no such type
private_mailbox_shown_test_() ->
    ern_harness:counted_test({waits, 2}, fun private_mailbox_shown/0).

private_mailbox_shown() ->
    {0, Output} = private_mailbox_printed("shown"),
    ?assertMatch({match, _}, re:run(Output, "^<address\\.[0-9]+>\n$")).

%% report §4.2, §8.4, §11.1: an address of a mailbox type another module
%% keeps private, exposed to foreign code, keeps the check of each message
%% foreign code sends it: one of the type reaches the process, and one of
%% no constructor of it faults the process, the cause naming the type. A
%% regression test: the build ended with an internal error, as the shown
%% program's did
private_mailbox_exposed_test_() ->
    ern_harness:counted_test({waits, 2}, fun private_mailbox_exposed/0).

private_mailbox_exposed() ->
    {0, Output} = private_mailbox_printed("exposed"),
    ?assertEqual(lists:sort([<<"added 5">>,
                             <<"the process <process.N> of Exposed.main:12 faulted:"
                               " message does not match Plain.Msg">>,
                             <<"Fault(\"message does not match Plain.Msg\")">>]),
                 untraced(unstamped(sorted_lines(ern_helpers:unnumbered(Output))))).

%% report §3.11, §4.2, §8.7: `Peer.spawn` of a function whose mailbox type
%% another module keeps private compiles, the type known whole; the program
%% run alone lists no peer. A regression test: the bound check ended the
%% build with an internal error, finding no declaration of the type; it
%% does not cover a spawn that reaches a peer, which was run by hand on a
%% bare node and has no test
private_mailbox_spawned_test_() ->
    ern_harness:counted_test({waits, 2}, fun private_mailbox_spawned/0).

private_mailbox_spawned() ->
    ?assertEqual({0, <<"Io.NotListed\n">>}, private_mailbox_printed("spawned")).

%% What a program of fixtures/programs/private_mailbox printed, and its
%% status, the directory built under a root of the program's own, so that
%% each test's build is its own. Its build and its run are the two steps of
%% each test that calls it.
private_mailbox_printed(Name) ->
    Build = "build/private_mailbox/" ++ Name,
    0 = build("--build-root " ++ Build ++ " fixtures/programs/private_mailbox"),
    sh("../bin/ern run " ++ Build ++ "/" ++ Name ++ ".erc").

%% report §11.6: `ern format -` lays out standard input onto standard
%% output; with --check it writes nothing there, and says on standard
%% error that `-` is not in the layout, with the command that lays it out; a
%% module that does not parse gives its diagnostic under the name `-` on
%% standard error, itself as it came on standard output, and the status 1;
%% and `-` stands alone. A regression test, written after the code, and of
%% the module that did not parse, which wrote nothing to standard output,
%% and of `- x.ern`, which was refused as a missing file `-`.
format_input_test_() ->
    ern_harness:counted_test({waits, 6}, fun format_input/0).

format_input() ->
    Loose = "sh -c 'printf \"fn f(x) = x+1\\n\" | ../bin/ern format ",
    ?assertEqual({0, <<"fn f(x) =\n    x + 1\n">>}, sh(Loose ++ "-'")),
    ?assertEqual({1, <<>>}, sh(Loose ++ "--check - 2>/dev/null'")),
    ?assertEqual({1, <<"ern format: -: not in the layout; ern format - lays it out\n">>},
                 sh(Loose ++ "--check - >/dev/null'")),
    Broken = "sh -c 'printf \"fn h( = 1\\n\" | ../bin/ern format -",
    ?assertMatch({1, <<"-:1:7: [unexpected-token] expected a pattern instead of `=`\n", _/binary>>},
                 sh(Broken ++ " >/dev/null'")),
    ?assertEqual({1, <<"fn h( = 1\n">>}, sh(Broken ++ " 2>/dev/null'")),
    {_, Alone} = sh("../bin/ern format - ../examples/hello.ern"),
    ?assertMatch({_, _}, binary:match(Alone, <<"- stands alone, for standard input">>)).

%% report §11.6, §11.5: what the toolchain writes is UTF-8 whatever the
%% host's locale. A regression test: under the C locale a laid-out module
%% and a diagnostic's source line came out as Latin-1 and escapes, which an
%% earlier change to the ports had fixed unseen
locale_test_() ->
    ern_harness:counted_test({waits, 2}, fun locale/0).

locale() ->
    Source = <<"let s = \"caf", 16#C3, 16#A9, " ", 16#E2, 16#80, 16#A2, "\"\n">>,
    File = "build/locale.ern",
    ok = file:write_file(File, Source),
    ?assertEqual({0, Source}, sh("sh -c 'LC_ALL=C LANG=C ../bin/ern format - < " ++ File ++ "'")),
    ok = file:write_file(File, <<"let s : Int = \"caf", 16#C3, 16#A9, "\"\n">>),
    {1, Output} = sh("sh -c 'LC_ALL=C LANG=C ../bin/ern build --source-root build " ++ File ++ "'"),
    ?assertMatch({_, _}, binary:match(Output, <<"1 | let s : Int = \"caf", 16#C3, 16#A9, "\"">>)).

%% report §11.5: `ern build`, run as a command, prints a diagnostic as the
%% catalog of docs/diagnostics.md shows it, standard output and standard
%% error together, byte for byte as the catalog lays its console out
%% (ern_guide_tests:printed/1): the catalog's first example, whose message
%% quotes a character outside ASCII, `§`, whose source line holds it, and
%% whose caret stands under it. The catalog's own test builds its examples
%% in its host, so this one holds the command's printing, its device and
%% its encoding, to the catalog. A regression test, written after the code;
%% it holds one example, and the catalog's others stay its own test's
diagnostic_as_cataloged_test_() ->
    ern_harness:counted_test({waits, 1}, fun diagnostic_as_cataloged/0).

diagnostic_as_cataloged() ->
    ern_helpers:tmp("ern_cataloged_", fun diagnostic_as_cataloged/1).

diagnostic_as_cataloged(Dir) ->
    {Code, Console} = catalog_example(<<"### `illegal-character`: A character outside the"
                                        " language (">>),
    File = filename:join(Dir, "example.ern"),
    ok = file:write_file(File, Code),
    {1, Output} = sh("../bin/ern build --source-root " ++ Dir ++ " " ++ File),
    Printed = binary:replace(Output, list_to_binary(Dir ++ "/"), <<>>, [global]),
    ?assertEqual(Console, iolist_to_binary(["$ ern build example.ern\n",
                                            string:trim(Printed, trailing)])).

%% The program of the catalog's example under the heading that begins with
%% Heading, each line ended, and its console, the lines between its fences:
%% the heading's first two blocks (ern_helpers:blocks/1).
catalog_example(Heading) ->
    {ok, Text} = file:read_file("../docs/diagnostics.md"),
    Blocks = ern_helpers:blocks(lists:enumerate(binary:split(Text, <<"\n">>, [global]))),
    [{<<"ernest-rejected">>, Code}, {<<"console">>, Console} | _] =
        [{Info, Lines} || {_, <<Under:(byte_size(Heading))/binary, _/binary>>, Info, Lines}
                              <- Blocks, Under =:= Heading],
    {iolist_to_binary([[Line, <<"\n">>] || Line <- Code]),
     iolist_to_binary(lists:join(<<"\n">>, Console))}.

expected(Name) ->
    {ok, Bytes} = file:read_file("fixtures/outputs/" ++ Name ++ ".out"),
    sorted_lines(Bytes).

%% A text's lines, sorted, since the lines of different processes interleave
%% by scheduling.
sorted_lines(Bytes) ->
    lists:sort(binary:split(Bytes, <<"\n">>, [global, trim])).

%% Report §11.2: standard error's lines without the trace beneath each
%% fault's line, its frames each indented by four spaces, whose frames
%% above the program's name the host's and the runtime's lines;
%% stamped_test_ reads the trace itself.
untraced(Lines) ->
    [Line || Line <- Lines, not is_frame(Line)].

is_frame(<<"    ", _/binary>>) -> true;
is_frame(_) -> false.

%% Report §11.2: `ern run`'s fault lines as a terminal shows them, without
%% the time a line begins with where standard error is a file or a pipe,
%% as it is here; stamped_test_ checks the time itself.
unstamped(Lines) ->
    lists:sort([unstamped_line(Line) || Line <- Lines]).

%% Report §2.2: the lines of an example's module doc block, as the
%% toolchain's lexer reads them, each without its `//!` and the one space
%% after it, whatever blank lines and comments stand before and among them.
%% Example is a path under examples/, read from this directory.
doc(Example) ->
    doc_lines("../examples/" ++ Example).

doc_lines(Path) ->
    {ok, Text} = file:read_file(Path),
    {ok, [{module_doc, _, DocLines} | _]} = ern_lexer:tokenize(Text, [no_new_names]),
    [Line || {_, _, Line} <- DocLines].

%% The code blocks of an example's doc block, each its lines without the
%% four spaces that indent them.
blocks(Example) ->
    blocks(doc(Example), []).

blocks(Lines, Blocks) ->
    case lists:dropwhile(fun(Line) -> not is_code(Line) end, Lines) of
        [] ->
            lists:reverse(Blocks);
        Code ->
            {Block, Rest} = lists:splitwith(fun is_code/1, Code),
            blocks(Rest, [[Line || <<"    ", Line/binary>> <- Block] | Blocks])
    end.

is_code(<<"    ", _/binary>>) -> true;
is_code(_) -> false.

%% The code block of an example's doc block that begins with First, whole.
-spec block(string(), binary()) -> [binary()].
block(Example, First) ->
    [Block] = [Block || [Line | _] = Block <- blocks(Example), Line =:= First],
    Block.

%% The commands of the doc block's code blocks that begin with one, each
%% after its `$ `, in order, each with the lines below it up to the next.
runs(Example) ->
    lists:append([commands(Block) || [<<"$ ", _/binary>> | _] = Block <- blocks(Example)]).

commands([<<"$ ", Command/binary>> | Rest]) ->
    {Printed, Next} = lists:splitwith(fun(<<"$ ", _/binary>>) -> false; (_) -> true end, Rest),
    [{Command, Printed} | commands(Next)];
commands([]) ->
    [].

%% The lines an example's doc block shows Command printing, as a terminal
%% shows them, in their order.
-spec shown(string(), binary() | string()) -> [binary()].
shown(Example, Command) ->
    [Printed] = [Printed || {Shown, Printed} <- runs(Example),
                            Shown =:= iolist_to_binary(Command)],
    Printed.

%% Whether an example's doc block quotes Text as code, `Text`, its lines
%% joined as a reader reads them, each without the spaces it begins with,
%% so that a span a line break parts is found, in a list item too.
-spec quotes(string(), iodata()) -> boolean().
quotes(Example, Text) ->
    is_quoted(doc(Example), Text).

is_quoted(Lines, Text) ->
    Joined = iolist_to_binary(lists:join(<<" ">>, [string:trim(Line, leading, " ")
                                                   || Line <- Lines])),
    binary:match(Joined, iolist_to_binary(["`", Text, "`"])) =/= nomatch.

%% Report §11.1, §11.2: each run an example's doc block shows, run as a
%% reader runs it from examples/: the commands of each block that begins
%% with one, in order, from a directory of the test's own that holds a
%% copy of the example at its path under examples/, `ern` this checkout's
%% launcher. What each command printed, standard error's lines without
%% the time each begins with, is compared with the lines below it, Normal
%% applied to both and each process's number masked in both, since it is
%% the host's count (ern_helpers:unnumbered/1); the statuses are answered
%% in order. One step for each command.
as_shown(Example) ->
    as_shown(Example, fun(Lines) -> Lines end).

as_shown(Example, Normal) ->
    Dir = shown_copy(Example),
    [begin
         {Status, Output} = sh(launched(Command), [{cd, Dir}]),
         ?assertEqual({Command, Normal([ern_helpers:unnumbered(Line) || Line <- Printed])},
                      {Command, Normal(unstamped_lines(ern_helpers:unnumbered(Output)))}),
         Status
     end || {Command, Printed} <- runs(Example)].

%% A directory of the test's own, made anew, that holds a copy of Example
%% at its path under examples/.
shown_copy(Example) ->
    Dir = filename:absname("build/shown/" ++ filename:rootname(Example)),
    ok = del(Dir),
    Copy = filename:join(Dir, Example),
    ok = filelib:ensure_dir(Copy),
    {ok, _} = file:copy("../examples/" ++ Example, Copy),
    Dir.

%% A command a doc block shows, its `ern` this checkout's launcher.
launched(<<"ern ", Rest/binary>>) ->
    filename:absname("../bin/ern") ++ " " ++ binary_to_list(Rest);
launched(Command) ->
    binary_to_list(Command).

%% Report Appendix E.3: word_frequency's lines, the hash map's counts as a
%% set, since the order a hash map gives its keys in is its own.
hashed_as_set(Lines) ->
    [case Line of
         <<"by hash: ", Counts/binary>> ->
             {by_hash, lists:sort(binary:split(Counts, <<", ">>, [global]))};
         _ -> Line
     end || Line <- Lines].


%% A build in this node, as `ern build` does it: a launch of `ern` costs
%% the start of a host, which the builds here, which only ready what a test
%% runs through the launcher, need not pay. The launcher's own build is
%% tested where it is the point, a word it refuses and a directory's build.
%% One step of the harness's (ern_harness:built/1).
-spec build(string()) -> integer().
build(Args) ->
    ern_harness:built(string:lexemes(Args, " ")).

%% A command run by the host's shell to its end: its status, and what it
%% wrote, its standard error beside its standard output, Options given to
%% its port beside. One step of the harness's (ern_harness:collected/2).
-spec sh(string()) -> {integer(), binary()}.
sh(Command) ->
    sh(Command, []).

-spec sh(string(), [term()]) -> {integer(), binary()}.
sh(Command, Options) ->
    Shell = open_port({spawn, Command}, [exit_status, stderr_to_stdout, binary | Options]),
    ern_harness:collected(Shell, 1).

%% A script run by the host's shell to its end, as sh/1 runs a command,
%% which gives each of Steps waits of its own, its runs of `ern` and their
%% ends, the harness's time for one wait: Steps steps of the harness's,
%% which cannot see them.
scripted(Command, Steps) ->
    Shell = open_port({spawn, Command}, [exit_status, stderr_to_stdout, binary]),
    ern_harness:collected(Shell, Steps).

%% A FIFO at Path, made anew: two sides of a test's command line meet at
%% it, the one that reads it waiting until the other has written its line.
%% The host's `mkfifo` is run by os:cmd, as its `kill` is, since it returns
%% once its one call to the system has and waits on nothing a test runs.
fifo(Path) ->
    _ = file:delete(Path),
    [] = os:cmd("mkfifo " ++ Path),
    Path.

%% The output of a command that must succeed. Where it does not, its whole
%% output is printed before the test fails, since EUnit shows a value that
%% does not match cut short, and a failure that comes under load alone may
%% not come again.
-spec succeed(string()) -> binary().
succeed(Command) ->
    succeed(Command, []).

-spec succeed(string(), [term()]) -> binary().
succeed(Command, Options) ->
    case sh(Command, Options) of
        {0, Output} ->
            Output;
        {Status, Output} ->
            io:format(user, "~n~ts ended with status ~B:~n~ts~n", [Command, Status, Output]),
            ?assertEqual(0, Status)
    end.
