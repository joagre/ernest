%% The terminal path of report §12.1, through the pseudo-terminal harness
%% `ern_pty`: keys as they are pressed, nothing echoed, `Escape` delivered
%% once no sequence can follow it, and line mode with echo restored when
%% the program ends. The harness is an Ernest program that runs the program
%% under test with `Os.startTerminal` (Appendix E.23).
-module(ern_terminal_tests).

-include_lib("eunit/include/eunit.hrl").

-define(CLEAR, <<"\e[2J\e[H">>).

%% The time a line of the runtime's begins with where its stream is no
%% terminal (report §11.2).
-define(STAMP, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z ").

%% report §12.1, Appendix E.16: every key pressed reaches the subscriber, a character
%% as itself, an arrow whole rather than as Escape and two characters, and
%% an Escape that stands alone as the key; nothing is echoed. The terminal
%% answers its size, and a window that changes arrives as `Resized`. A
%% paste arrives as one `Pasted` with its line endings as line feeds, not
%% as the keys of its characters.
keys_test_() ->
    ern_harness:counted_test({waits, 8}, fun keys/0).

keys() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {0, Screen} = pty("../bin/ern run build/terminal/probe.erc",
                      [{expect, "ready"},
                       {send, "78"},        % x
                       {expect, "char x"},
                       {send, "1b5b41"},    % ArrowUp, in one burst
                       {expect, "up"},
                       {send, "1b5b42"},    % ArrowDown
                       {expect, "down"},
                       {resize, "30x100"},
                       {expect, "resized"},
                       %% a paste, its two lines separated as a terminal
                       %% sends them, between the brackets §12.1 asks for
                       {send, "1b5b3230307e61" ++ "0d" ++ "621b5b3230317e"},
                       {expect, "pasted"},
                       {send, "1b"}]),
    Lines = lines(Screen),
    %% report Appendix E.16: the size the program was given, its keys, and the new
    %% size when the window changed; nothing was echoed, since an echoed key
    %% would stand in a line of its own or before the line the program
    %% printed, and these are all the lines
    ?assertEqual([<<"ready 24x80">>, <<"char x">>, <<"up">>, <<"down">>,
                  <<"resized 30x100">>, <<"pasted a|b">>, <<"escape">>], Lines),
    %% an arrow is not split: no Escape arrived before the one that was sent
    ?assertEqual(1, ern_pty:count(Screen, <<"escape">>)).

%% report §12.1: a paste whose end the terminal does not send ends when no
%% more of it arrives, and the keys after it are keys; an end that comes
%% later is nothing, which a key after it, shown, marks. A regression test:
%% the paste took in every key after it
unended_paste_test_() ->
    ern_harness:counted_test({waits, 6}, fun unended_paste/0).

unended_paste() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {0, Screen} = pty("../bin/ern run build/terminal/probe.erc",
                      [{expect, "ready"},
                       {send, "1b5b3230307e6869"},    % a paste's start, and `hi`
                       {expect, "pasted hi"},
                       {send, "78"},                  % x
                       {expect, "char x"},
                       {send, "1b5b3230317e"},        % the paste's end, too late
                       {send, "79"},                  % y
                       {expect, "char y"},
                       {send, "1b"}]),
    ?assertEqual([<<"ready 24x80">>, <<"pasted hi">>, <<"char x">>, <<"char y">>,
                  <<"escape">>],
                 lines(Screen)).

%% report §12.1, Appendix E.16: where standard input is not a terminal a
%% subscription is refused, and the program goes on to say so; where
%% standard output is not one, the size is `Left(NotATerminal)`, a
%% regression test of the rule, before which it was `None`
not_a_terminal_test_() ->
    ern_harness:counted_test({waits, 2}, fun not_a_terminal/0).

not_a_terminal() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    ?assertEqual({0, <<"no terminal, no size\n">>},
                 ern_pty:sh("echo x | ../bin/ern run build/terminal/probe.erc")).

%% report §12.1, Appendix E.16: with standard input a terminal, the size is
%% `Left(NotATerminal)` where standard output is a pipe, and where the
%% terminal has no rows or no columns, though keys are read in both. A
%% regression test: the host answered the terminal's size through a pipe,
%% so the shell painted its region into it
no_size_test_() ->
    ern_harness:counted_test({waits, 7}, fun no_size/0).

no_size() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    Steps = [{expect, "ready"}, {send, "1b"}, {expect, "escape"}],
    {0, Piped} = pty("../bin/ern run build/terminal/probe.erc | cat", Steps),
    ?assertEqual([<<"ready no size">>, <<"escape">>], lines(Piped)),
    {0, Sizeless} = ern_pty:run("../bin/ern run build/terminal/probe.erc", Steps, [{size, 0, 0}]),
    ?assertEqual([<<"ready no size">>, <<"escape">>], lines(Sizeless)).

%% report §12.1: the terminal is asked to bracket a paste only where standard
%% output is the terminal too, so that where it is a pipe nothing of the
%% mode lands among the program's bytes, which keys still reach. A
%% regression test: the mode's start and its end were written into a
%% standard output sent elsewhere
paste_mode_at_a_terminal_alone_test_() ->
    ern_harness:counted_test({waits, 4}, fun paste_mode_at_a_terminal_alone/0).

paste_mode_at_a_terminal_alone() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {0, Piped} = pty("../bin/ern run build/terminal/probe.erc | cat",
                     [{expect, "ready"}, {send, "78"}, {expect, "char x"}, {send, "1b"}]),
    ?assertEqual([<<"ready no size">>, <<"char x">>, <<"escape">>], lines(Piped)),
    ?assertEqual(nomatch, re:run(Piped, "\e\\[\\?2004[hl]", [{capture, none}])).

%% report §11.2: at a terminal a fault line is as the reader watches it
%% happen, without the time it begins with in a file. Written with the code.
unstamped_at_a_terminal_test_() ->
    ern_harness:counted_test({waits, 3}, fun unstamped_at_a_terminal/0).

unstamped_at_a_terminal() ->
    ok = build("fixtures/terminal/faulty.ern", "fixtures/terminal"),
    {1, Screen} = pty("../bin/ern run build/terminal/faulty.erc",
                      [{expect, "division by zero"}]),
    ?assertMatch({match, _}, re:run(Screen, "^Faulty\\.main faulted: division by zero",
                                    [multiline])).

%% report Appendix E.1, §11.2: at a terminal a line of Io.log is bare, as
%% a fault line is, and so is a line of printlnError
logged_at_a_terminal_test_() ->
    ern_harness:counted_test({waits, 3}, fun logged_at_a_terminal/0).

logged_at_a_terminal() ->
    ok = build("fixtures/terminal/logged.ern", "fixtures/terminal"),
    {0, Screen} = pty("../bin/ern run build/terminal/logged.erc", [{expect, "lines"}]),
    ?assertEqual([<<"one">>, <<"plain">>, <<"two">>, <<"lines">>], lines(Screen)).

%% report Appendix E.1, E.24, §11.2: at a terminal a line of Io.log that a
%% test captures is bare, and `ern test` of a program whose test holds it
%% to its text passes, as it does where standard error is a file, a pipe
%% or a journal, which ern_integration_tests shows
captured_log_at_a_terminal_test_() ->
    ern_harness:counted_test({waits, 3}, fun captured_log_at_a_terminal/0).

captured_log_at_a_terminal() ->
    ok = build("fixtures/terminal/captured_log.ern", "fixtures/terminal"),
    {0, Screen} = pty("../bin/ern test build/terminal/captured_log.erc", [{expect, "1 case"}]),
    ?assertEqual([<<"captures a log line: passed">>, <<"1 case, 0 failed">>], lines(Screen)).

%% report §12.1: a key is read as UTF-8 whatever the host's locale, and the
%% terminal's interrupt arrives as `Interrupt` to a program that reads
%% keys. A regression test: the interrupt's signal was turned back on for
%% all but the shell, and ended such a program, where §12.1 delivers it
utf8_key_interrupt_test_() ->
    ern_harness:counted_test({waits, 5}, fun utf8_key_interrupt/0).

utf8_key_interrupt() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {Status, Screen} = pty("LANG=C ../bin/ern run build/terminal/probe.erc",
                           [{expect, "ready"},
                            {send, "c3a9"},     % é, two bytes
                            {expect, "char"},
                            {send, "03"},       % the interrupt
                            {expect, "interrupt"},
                            {send, "1b"}]),
    ?assertMatch({_, _}, binary:match(Screen, <<"char ", 16#e9/utf8>>)),
    ?assertEqual(0, Status).

%% report §12.1: the runtime restores line mode with echo when the program
%% ends, so the terminal is the one the program found, and ends the paste
%% mode it began, once, after what the program wrote; that last a
%% regression test of the end's write, written with a change to it, which
%% does not cover an end that a termination or a hangup began
terminal_restored_test_() ->
    ern_harness:counted_test({waits, 3}, fun terminal_restored/0).

terminal_restored() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {_, Screen} = pty("stty -a; ../bin/ern run build/terminal/probe.erc; stty -a",
                      [{expect, "ready"}, {send, "1b"}]),
    %% the terminal is described before and after, and is never left without
    %% echo; `-echoe` and its like are not `-echo`
    ?assert(ern_pty:count(
        Screen, <<"ready">>) =:= 1 andalso ern_pty:count(Screen, <<"escape">>) =:= 1),
    ?assertEqual(nomatch, re:run(Screen, "(^|[ \t])-echo([ \t;\r\n]|$)", [{capture, none}])),
    ?assert(ern_pty:count(Screen, <<"speed">>) >= 2),
    ?assertEqual(1, ern_pty:count(Screen, ern_pty:paste_off())),
    {Escape, _} = binary:match(Screen, <<"escape">>),
    {PasteOff, _} = binary:match(Screen, ern_pty:paste_off()),
    ?assert(Escape < PasteOff).

%% report §12.1: the terminal's settings a program found are the ones it
%% leaves, not stty's defaults. A regression test: the end ran `stty sane`,
%% which turned off the user's `tostop` among others. The
%% program's output goes through a pipe, since the host puts back the
%% terminal it found as it halts where its own output is the terminal
settings_kept_test_() ->
    ern_harness:counted_test({waits, 3}, fun settings_kept/0).

settings_kept() ->
    ok = build("fixtures/terminal/probe.ern", "fixtures/terminal"),
    {_, Screen} = pty("stty tostop; ../bin/ern run build/terminal/probe.erc | cat; stty -a",
                      [{expect, "ready"}, {send, "1b"}]),
    ?assertMatch({match, _}, re:run(Screen, "(^|[ \t])tostop([ \t;\r\n]|$)")),
    ?assertEqual(nomatch, re:run(Screen, "-tostop", [{capture, none}])).

%% report §12.1: the settings the program found are given back by the
%% holder the first subscription opens, which outlives a host that is
%% killed, `kill -KILL`, and gives them back as its input ends with the
%% host, so that the terminal is never left without echo or line mode. The
%% program's output goes through a pipe, whose end waits for the holder's,
%% so that the terminal is described once the holder has ended. A
%% regression test, written after the fix: the end gave the settings back,
%% and a host killed left the terminal raw
killed_host_restored_test_() ->
    ern_harness:counted_test({waits, 3}, fun killed_host_restored/0).

killed_host_restored() ->
    ok = build("fixtures/terminal/killed.ern", "fixtures/terminal"),
    {0, Screen} = pty("stty -a; sh -c 'ERN_HOST=$$ exec ../bin/ern run build/terminal/killed.erc'"
                      " | cat; stty -a",
                      [{expect, "ready"}, {send, "78"}]),
    ?assertEqual(1, ern_pty:count(Screen, <<"ready">>)),
    ?assertEqual(nomatch, re:run(Screen, "(^|[ \t])-(echo|icanon)([ \t;\r\n]|$)",
                                 [{capture, none}])),
    ?assert(ern_pty:count(Screen, <<"speed">>) >= 2).

%% report §8.6, §12.1, §12.4: a termination during the end's flush ends the
%% program without it at a terminal whose reader has stopped: what it had
%% still to write is lost, the end of the paste mode among it, and the
%% terminal's settings are given back.
%%
%% The harness reads nothing from the program's `ready` on. The program
%% writes a megabyte, says so by a named pipe of the test's that `cat`
%% reads, and writes a byte, which waits behind a write of the megabyte's
%% under way; its end waits for a subscriber that never answers. A
%% termination begins the end, and the subscriber is told, which it says by
%% a pipe too; a hangup and a termination follow, one cutting the wait and
%% the other ending the flush, in whichever order the host delivers them,
%% since two different signals are never merged into one. A watcher tells
%% the end while the harness reads nothing (ern_pty:watched/5); then the
%% harness reads again, and the status is the termination's.
stalled_terminal_ends_at_once_test_() ->
    ern_harness:counted_test({waits, 3}, fun stalled_terminal_ends_at_once/0).

stalled_terminal_ends_at_once() ->
    ok = build("fixtures/terminal/stalled.ern", "fixtures/terminal"),
    Base = ern_helpers:tmp("terminal_stalled_"),
    [Written, Told, Watched, Ended] =
        [filename:join(Base, Name ++ ".pipe") || Name <- ["written", "told", "watched", "ended"]],
    lists:foreach(fun(Pipe) -> [] = os:cmd("mkfifo " ++ Pipe) end, [Written, Told, Watched, Ended]),
    Watcher = filename:join(Base, "watcher"),
    {Status, Screen} = ern_pty:watched(Watcher, Watched, Ended,
                                       "exec ../bin/ern run build/terminal/stalled.erc " ++ Written
                                       ++ " " ++ Told ++ " " ++ ern_harness:wait_ms_text(),
                                       [{expect, "ready"},
                                        stall,
                                        {send, "78"},
                                        {put, Written},
                                        {signal, "termination"},
                                        {put, Told},
                                        {signal, "hangup"},
                                        {signal, "termination"},
                                        {put, Ended},
                                        release]),
    ?assertEqual(143, Status),
    ?assertEqual(ern_pty:settings(Watcher, found), ern_pty:settings(Watcher, left)),
    ?assertEqual(nomatch, binary:match(Screen, ern_pty:paste_off())),
    ?assert(ern_pty:count(Screen, <<"x">>) < 1048576).

%% report §12.1, §12.5: at a full table of ports, which a node's `limits`
%% makes small, a subscription answers the host's refusal,
%% `Left(Other(text))`, and claims nothing; once a port is given back the
%% next is refused too, its holder taking the port and the keys' first
%% input finding none to open; once a second is, the next is granted, and
%% the program ends with the terminal given back. A regression test,
%% written after the code: the terminal's process died of the host's
%% `system_limit` as it opened `stty`, and so did the keys' reader as it
%% opened its input; and then the second subscription was granted, and the
%% keys' first read faulted the entry process. A key the table leaves no
%% room to read after the first is ern_tty_tests' to hold, since the first
%% read gives its port back as it ends
full_port_table_test_() ->
    ern_harness:counted_test({waits, 3}, fun full_port_table/0).

full_port_table() ->
    Program = on_node("fixtures/terminal/limited.ern"),
    Base = ern_helpers:tmp("terminal_limited_"),
    Node = ern_harness:made(Base, "node", none),
    ern_harness:edit(Node, fun(Conf) -> Conf#{<<"limits">> => #{<<"ports">> => 1024}} end),
    {0, Screen} = pty("../bin/ern run --config-dir " ++ Node
                      ++ " " ++ Program ++ "; echo status $?; stty -a",
                      [{expect, "Right(Unit)"}]),
    [Refused, RefusedAgain, Granted | _] = lines(Screen),
    Refusal = <<"Left(Io.Other(\"a system limit was hit, probably not enough ports\"))">>,
    ?assertEqual(Refusal, Refused),
    ?assertEqual(Refusal, RefusedAgain),
    ?assertEqual(<<"Right(Unit)">>, Granted),
    ?assertEqual(1, ern_pty:count(Screen, <<"status 0">>)),
    ?assertEqual(nomatch, re:run(Screen, "(^|[ \t])-(echo|icanon)([ \t;\r\n]|$)",
                                 [{capture, none}])).

%% report §12.1, §11.8, §8.6: keys the host can no longer read end the
%% program by the hangup's signal, with no fault: a program subscribed to
%% the keys, its terminal hung up under it, exits with status 129 and
%% writes nothing on its standard error, a file, whether its failed read or
%% the hangup came first.
%%
%% A regression test, written after the code, under which the program
%% exited 1 or 129 by the scheduler's order. It does not cover a terminal
%% whose read fails while it is still there, a device failing, which no
%% test can make.
terminal_gone_test_() ->
    ern_harness:counted_test({waits, 3}, fun terminal_gone/0).

terminal_gone() ->
    ok = build("fixtures/terminal/gone.ern", "fixtures/terminal"),
    Err = filename:join(ern_helpers:run_dir(), "terminal_gone_" ++ os:getpid() ++ ".err"),
    {129, _} = pty("exec ../bin/ern run build/terminal/gone.erc 2> " ++ Err,
                   [{expect, "Right(Unit)"}, hangup]),
    ?assertEqual({ok, <<>>}, file:read_file(Err)).

%% report §12.1, §11.8, §8.6: a shell on a node, whose hangup is a reload,
%% ends when its terminal is hung up, by the hangup's signal, status 129,
%% its keys no longer read or the reload's line no longer written on its
%% screen, and says so on its standard error, a file. The node's line of the
%% reload stands there at most once, before the shell's line or after it,
%% since the host's signal server reloads apart from the shell's end.
%%
%% A regression test, written after the code, under which the shell's keys
%% ended and the shell went on with no terminal, holding its node.
shell_terminal_gone_test_() ->
    ern_harness:counted_test({waits, 2}, fun shell_terminal_gone/0).

shell_terminal_gone() ->
    Base = ern_helpers:tmp("terminal_shell_gone_"),
    Home = filename:join(Base, "home"),
    ok = filelib:ensure_path(Home),
    Node = ern_harness:made(Base, "node", none),
    Err = filename:join(Base, "shell.err"),
    {129, _} = pty("HOME=" ++ Home ++ " exec ../bin/ern shell --config-dir " ++ Node
                   ++ " 2> " ++ Err,
                   [{expect, "> "}, hangup]),
    {ok, Said} = file:read_file(Err),
    Lines = [re:replace(Line, ?STAMP, "", [{return, binary}])
             || Line <- binary:split(Said, <<"\n">>, [global, trim])],
    ?assertEqual([<<"the shell ends: its terminal is gone">>],
                 Lines -- [<<"ernest.conf was read again">>]).

%% report §12.1, §11.8, §8.6: a stream that can no longer be written ends
%% the program by the hangup's signal where it was a terminal as the job
%% started. A program on a node, whose hangup is a reload, writes to its
%% standard output once its terminal has been hung up, and exits with status
%% 129, writing no fault on its standard error, a file, where the reload's
%% line may stand. It does not cover a terminal whose write fails while it
%% is still there, a device failing, which no test can make.
write_terminal_gone_test_() ->
    ern_harness:counted_test({waits, 3}, fun write_terminal_gone/0).

write_terminal_gone() ->
    Program = on_node("fixtures/terminal/writes.ern"),
    Base = ern_helpers:tmp("terminal_write_gone_"),
    Node = ern_harness:made(Base, "node", none),
    Pipe = filename:join(Base, "written.pipe"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Err = filename:join(Base, "node.err"),
    {129, _} = pty("exec ../bin/ern run --config-dir " ++ Node ++ " " ++ Program ++ " "
                   ++ Pipe ++ " " ++ ern_harness:wait_ms_text() ++ " 2> " ++ Err,
                   [{expect, "ready"}, hangup, {put, Pipe}]),
    {ok, Said} = file:read_file(Err),
    Lines = [re:replace(Line, ?STAMP, "", [{return, binary}])
             || Line <- binary:split(Said, <<"\n">>, [global, trim])],
    ?assert(lists:member(Lines, [[], [<<"ernest.conf was read again">>]])).

%% report §11, §12.1, §11.8: a warning the host logs is written on the
%% job's standard error, and one it can no longer write there ends the
%% program as a write of the program's own does. A program, its standard
%% output a file and its standard error the terminal, has the host log a
%% warning once the terminal has been hung up, and then waits for a message
%% none sends; it exits with status 129, and the file holds nothing. It runs
%% in a session of its own, so that the hangup's signal, which would end it
%% with the same status, reaches only the terminal's session, whose leader
%% ignores it. Outside the process group the harness kills at its bound,
%% the program is bounded by its own two waits. It does not cover a job
%% outside a run, which ends at once.
%%
%% Written before the code, under which the host wrote its warning on
%% standard output, the file, and the program went on.
log_terminal_gone_test_() ->
    ern_harness:counted_test({waits, 3}, fun log_terminal_gone/0).

log_terminal_gone() ->
    ok = build("fixtures/terminal/warns.ern", "fixtures/terminal"),
    Base = ern_helpers:tmp("terminal_log_gone_"),
    Pipe = filename:join(Base, "written.pipe"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Out = filename:join(Base, "written.out"),
    {129, _} = pty("trap '' HUP; (exec setsid ../bin/ern run build/terminal/warns.erc " ++ Pipe
                   ++ " " ++ ern_harness:wait_ms_text() ++ " > " ++ Out ++ ")",
                   [{expect, "ready"}, hangup, {put, Pipe}]),
    ?assertEqual({ok, <<>>}, file:read_file(Out)).

%% report §12.1, §11.8, §8.6: a shell whose terminal can no longer be
%% written ends by the hangup's signal, status 129, though no hangup's
%% signal reached it, and says so on its standard error, a file. It runs in
%% a session of its own, so that the hangup signals only the terminal's
%% session, whose leader ignores it. Its inputs come from a file, so that no
%% keys are read, and the one it runs writes to the screen once the
%% terminal has been hung up. The shell runs in a subshell that execs it, so
%% that the leader's note of the signal that ends it goes to the leader's
%% own standard error, the terminal that has gone. Outside the process group
%% the harness kills at its bound, the shell is bounded by its input's own
%% wait and the end of its inputs after it.
%%
%% A regression test, written after the code, under which the shell wrote
%% its screen through the host's own output, which said that its writer had
%% crashed, and the shell ended with status 0.
shell_write_terminal_gone_test_() ->
    ern_harness:counted_test({waits, 2}, fun shell_write_terminal_gone/0).

shell_write_terminal_gone() ->
    Base = ern_helpers:tmp("terminal_shell_write_gone_"),
    Home = filename:join(Base, "home"),
    ok = filelib:ensure_path(Home),
    Pipe = filename:join(Base, "written.pipe"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Inputs = filename:join(Base, "inputs"),
    Reader = ["Os.command(\"cat\", [\"", Pipe, "\"])"],
    Written = ["Io.println(\"ready\"); let _ = Os.run(", Reader, ", ",
               ern_harness:wait_ms_text(), "); Io.println(\"written\")"],
    ok = file:write_file(Inputs, ["{ ", Written, " }\n"]),
    Err = filename:join(Base, "shell.err"),
    {129, _} = pty("trap '' HUP; (HOME=" ++ Home ++ " exec setsid ../bin/ern shell < "
                   ++ Inputs ++ " 2> " ++ Err ++ ")",
                   [{expect, "ready"}, hangup, {put, Pipe}]),
    {ok, Said} = file:read_file(Err),
    ?assertEqual(<<"the shell ends: its terminal is gone\n">>, Said).

%% report §12.1, §11.8, §8.6, §12.5: a shell on a node, whose hangup is a
%% reload, ends when its terminal can no longer be written, by the hangup's
%% signal, status 129, and says so on its standard error, a file. Its inputs
%% come from a file, so that no keys are read, and the one it runs waits for
%% a message none sends. The write is the node's line of the reload, which a
%% shell's node says on the shell's screen (§12.1), and which is lost there,
%% so the file holds the shell's line alone.
%%
%% A regression test, written after the code, under which the shell went on.
shell_reload_terminal_gone_test_() ->
    ern_harness:counted_test({waits, 2}, fun shell_reload_terminal_gone/0).

shell_reload_terminal_gone() ->
    Base = ern_helpers:tmp("terminal_shell_reload_gone_"),
    Home = filename:join(Base, "home"),
    ok = filelib:ensure_path(Home),
    Node = ern_harness:made(Base, "node", none),
    Inputs = filename:join(Base, "inputs"),
    ok = file:write_file(Inputs, "{ Io.println(\"ready\"); receive { Unit -> Unit } }\n"),
    Err = filename:join(Base, "shell.err"),
    {129, _} = pty("HOME=" ++ Home ++ " exec ../bin/ern shell --config-dir " ++ Node
                   ++ " < " ++ Inputs ++ " 2> " ++ Err,
                   [{expect, "ready"}, hangup]),
    {ok, Said} = file:read_file(Err),
    ?assertEqual(<<"the shell ends: its terminal is gone\n">>, Said).

%% report §12.1, Appendix E.16: the game is played by the arrows, `Escape`
%% leaves, and the board's rows each start at the left, which full raw mode
%% would have broken
snake_test_() ->
    ern_harness:counted_test({waits, 5}, fun snake/0).

snake() ->
    ok = build("../examples/snake.ern", "../examples"),
    %% the board is drawn before the first key, and a move is given fifteen
    %% of the game's ticks to show, which its status line counts.
    %% It runs the program compiled here, not one another suite left in
    %% build/, which a run of this area alone does not have
    {0, Screen} = pty("../bin/ern run build/examples/snake.erc",
                      [{expect, "tick "},
                       {send, "1b5b42"},    % ArrowDown
                       {expect, "tick 15 "},
                       {send, "1b5b44"},    % ArrowLeft
                       {expect, "tick 30 "},
                       {send, "1b"}]),
    %% the frames that show the board, however many the game drew between
    %% the keys: under the host's modified timing, fewer
    Boards = [Frame || Frame <- binary:split(Screen, ?CLEAR, [global]),
                       binary:match(Frame, <<"@">>) =/= nomatch],
    ?assertMatch({_, _}, binary:match(hd(Boards), <<"\r\n">>)),
    ?assertMatch({_, _}, binary:match(hd(Boards), <<"tick ">>)),
    %% down first, then left: the head's row changes, and after that its
    %% column shrinks
    Heads = [head(Board) || Board <- Boards],
    {_, StartRow} = hd(Heads),
    {_, [{Turned, _} | After]} = lists:splitwith(fun({_, RowIndex}) ->
                                                     RowIndex =:= StartRow
                                                 end, Heads),
    ?assert(lists:any(fun({Column, _}) -> Column < Turned end, After)).

%% report §12.1, Appendix E.13, E.15, E.16, examples/snake.ern: the frame
%% snake's doc block shows is the one the game draws at a terminal of 12
%% rows and 60 columns after 20 ticks with no key pressed, known by its
%% status line; the seed and the ticks fix the apple and the snake. Its
%% lines are the bytes the game writes, which the screen shows as they are,
%% since none is wider than the terminal. A regression test, written with
%% the doc block. Its steps: the build, the frame and the end.
snake_frame_test_() ->
    ern_harness:counted_test({waits, 3}, fun snake_frame/0).

snake_frame() ->
    ok = build("../examples/snake.ern", "../examples"),
    {0, Screen} = ern_pty:run("../bin/ern run build/examples/snake.erc",
                              [{expect, "tick 20 "}, {send, "1b"}], [{size, 12, 60}]),
    [Frame] = [Frame || Frame <- binary:split(Screen, ?CLEAR, [global]),
                        binary:match(Frame, <<"tick 20 ">>) =/= nomatch],
    ?assertEqual(ern_integration_tests:shown("snake.ern", "ern run snake.erc"),
                 binary:split(Frame, <<"\r\n">>, [global, trim])).

%% report §12.1, examples/snake.ern: at a terminal of 12 rows and 40
%% columns the game keeps its board's top row, since it cuts its status
%% line to the board's width and no line wraps to scroll the board up. The
%% harness's screen is the one the run leaves, and it drops a character
%% past the last column where a terminal wraps it, so the test holds the
%% bytes: the frame's eleven lines of 40 characters, which twelve rows
%% hold with the cursor's. A regression test: the status line was 53
%% characters, and the board's top row scrolled away.
snake_narrow_test_() ->
    ern_harness:counted_test({waits, 3}, fun snake_narrow/0).

snake_narrow() ->
    ok = build("../examples/snake.ern", "../examples"),
    {0, Screen} = ern_pty:run("../bin/ern run build/examples/snake.erc",
                              [{expect, "tick 20 "}, {send, "1b"}], [{size, 12, 40}]),
    [Frame] = [Frame || Frame <- binary:split(Screen, ?CLEAR, [global]),
                        binary:match(Frame, <<"tick 20 ">>) =/= nomatch],
    Lines = binary:split(Frame, <<"\r\n">>, [global, trim]),
    ?assertEqual({lists:duplicate(11, 40), <<"tick 20   player 1: 0   (arrows steer, E">>},
                 {[string:length(Line) || Line <- Lines], lists:last(Lines)}).

%% report §12.1: C-c, which the terminal delivers as `Interrupt` while a
%% subscriber claims it, leaves the game as `Escape` does. A regression
%% test: the game ignored it
snake_interrupt_test_() ->
    ern_harness:counted_test({waits, 3}, fun snake_interrupt/0).

snake_interrupt() ->
    ok = build("../examples/snake.ern", "../examples"),
    {0, _} = pty("../bin/ern run build/examples/snake.erc",
                 [{expect, "tick "}, {send, "03"}]).

%% The head's column and row in a frame.
head(Frame) ->
    Rows = binary:split(Frame, <<"\r\n">>, [global]),
    hd([{Column, RowIndex} || {RowIndex, Row} <- lists:zip(lists:seq(0, length(Rows) - 1), Rows),
                              {Column, _} <- [binary:match(Row, <<"@">>)]]).

build(Source, SourceRoot) ->
    build(Source, SourceRoot, "build/" ++ filename:basename(SourceRoot)).

build(Source, SourceRoot, BuildRoot) ->
    {0, _} = ern_pty:sh(
        "../bin/ern build --source-root " ++ SourceRoot
        ++ " --build-root " ++ BuildRoot ++ " " ++ Source),
    ok.

%% Report §11.2: a fixture of fixtures/terminal built for a run with
%% `--config-dir`, the path of its compiled form. Such a node reads every
%% module of its load path, the program's root among it, and refuses one
%% compiled against another standard library, so the program has a root of
%% its own: in build/terminal, which each test builds one fixture into,
%% another test's fixture built before the library changed would end the
%% run.
on_node(Source) ->
    Name = filename:basename(Source, ".ern"),
    Root = "build/on_node/" ++ Name,
    ok = build(Source, "fixtures/terminal", Root),
    filename:join(Root, Name ++ ".erc").

%% A command with a terminal of its own: {exit status, the screen}.
pty(Command, Steps) ->
    ern_pty:run(Command, Steps, []).

lines(Screen) ->
    [Line || Line <- binary:split(modeless(Screen), <<"\r\n">>, [global]), Line =/= <<>>].

%% Report §12.1: what the runtime says to the terminal itself, the
%% bracketed-paste mode, which a terminal takes and shows nothing of.
modeless(Screen) ->
    re:replace(Screen, "\e\\[\\?[0-9]+[hl]", "", [global, {return, binary}]).

