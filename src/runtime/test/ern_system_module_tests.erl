%% Report §8.2: the system modules, Terminal, Os, Fs and Tcp, in programs
%% run as the runner runs them (ern_program:run/3).
-module(ern_system_module_tests).

-include_lib("eunit/include/eunit.hrl").

%%
%% Report §12.1: the terminal, read as lines or as keys.
%%

%% report §12.1: keys and lines are the same terminal, so the process that
%% claims it the other way faults, naming the side that holds it
terminal_is_lines_or_keys_test() ->
    {Result1, _} = ern_program:run_at_terminal(
        "type Msg = Pressed(Terminal.Event)\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let _ = Io.readLine();\n"
        "    let _ = Terminal.subscribe(Pressed);\n"
        "    receive { Pressed(_) -> Unit }\n"
        "}\n"),
    ?assertMatch({fault, <<"the terminal is already read as lines">>, _}, Result1).

%% report §12.1, §7.4: a claim of the terminal the other way faults the
%% process that makes it, and the first claim stands: a worker that
%% subscribes after main read a line faults, and main reads on. A
%% regression test: the entry process faulted, whoever asked
terminal_claim_faults_its_caller_test() ->
    ?assertEqual({ok, <<"the terminal is already read as lines\nread on\n">>},
                 ern_program:run_at_terminal(
                     "type Msg = Pressed(Terminal.Event)\n"
                     "type MainMsg = Ended(Down)\n"
                     "fn watch() : Unit receiving Msg = {\n"
                     "    let _ = Terminal.subscribe(Pressed);\n"
                     "    Unit\n"
                     "}\n"
                     "export fn main() : Unit receiving MainMsg = {\n"
                     "    let _ = Io.readLine();\n"
                     "    let _ = spawnMonitored(watch, Ended);\n"
                     "    receive {\n"
                     "        Ended(Down(reason = Fault(c), site = _)) ->\n"
                     "            Io.println(c)\n"
                     "      | Ended(_) -> Io.println(\"ended\")\n"
                     "    };\n"
                     "    let _ = Io.readLine();\n"
                     "    Io.println(\"read on\")\n"
                     "}\n")).

%%
%% Report Appendix E.23: Os.run, each program run through ern_exec.
%%

%% A program that prints what Os.run answered for one command.
os_run(Program, Arguments, Input, Ms) ->
    ern_program:run(
        ["fn show(r : Either(Io.Error, Os.Finished)) : String = match r {\n"
         "    Right(f) -> Int.toString(f.status) <> \"|\" <> Io.show(String.fromUtf8(f.stdout))\n"
         "        <> \"|\" <> Io.show(String.fromUtf8(f.stderr))\n"
         "  | Left(e) -> Io.show(e)\n"
         "}\n"
         "export fn main() : Unit = Io.println(show(Os.run(Os.Command(..Os.command(",
         Program, ", ", Arguments, "), input = ", Input, "), ", Ms, ")))\n"]).

%% Appendix E.23: the exit status, the output and the standard error, apart
os_run_status_and_streams_test() ->
    {ok, Output} = os_run("\"sh\"", "[\"-c\", \"echo out; echo err >&2; exit 2\"]", "<<>>", "5000"),
    ?assertEqual(<<"2|Some(\"out\\n\")|Some(\"err\\n\")\n">>, Output).

%% Appendix E.23: the program reads its input and then the end of it, so
%% one that reads to the end, as sort does, ends
os_run_input_then_end_test() ->
    {ok, Output} = os_run("\"sort\"", "[]", "String.toUtf8(\"b\\na\\n\")", "5000"),
    ?assertEqual(<<"0|Some(\"a\\nb\\n\")|Some(\"\")\n">>, Output).

%% Appendix E.23: each argument reaches the program as it is, no shell
%% between, so a space or a `;` is part of the argument
os_run_arguments_as_they_are_test() ->
    {ok, Output} = os_run("\"printf\"", "[\"%s|\", \"a b\", \"c;d\", \"$HOME\"]", "<<>>", "5000"),
    ?assertEqual(<<"0|Some(\"a b|c;d|$HOME|\")|Some(\"\")\n">>, Output).

%% Appendix E.23: a program a signal ended has 128 and the signal's number
os_run_signal_status_test() ->
    {ok, Output} = os_run("\"sh\"", "[\"-c\", \"kill -TERM $$\"]", "<<>>", "5000"),
    ?assertEqual(<<"143|Some(\"\")|Some(\"\")\n">>, Output).

%% Appendix E.23: NotFound for a program not found, an empty name among
%% them, Denied for one that may not be run, and Invalid for an argument no
%% program could be given. A regression test of the empty name, which
%% faulted as the helper's failure
os_run_refusals_test() ->
    ?assertEqual({ok, <<"Io.NotFound\n">>},
                 os_run("\"no-such-program-ern\"", "[]", "<<>>", "5000")),
    ?assertEqual({ok, <<"Io.NotFound\n">>}, os_run("\"\"", "[]", "<<>>", "5000")),
    ?assertEqual({ok, <<"Io.Denied\n">>}, os_run("\"/dev/null\"", "[]", "<<>>", "5000")),
    ?assertEqual({ok, <<"Io.Invalid\n">>},
                 os_run("\"echo\"", "[\"a\\u{0}b\"]", "<<>>", "5000")).

%% Appendix E.23: Timeout when the time runs out first, and the program,
%% still running, killed, so the mark it would leave is never made. The
%% shell writes its number first, which the run's second holds, and the
%% test waits for the shell's end by that number: it ends long before its
%% own sleep would.
%%
%% Under load the shell may not have written its number within that
%% second. The test then cannot wait for the shell's end, since the kill
%% is asynchronous (§6.9) and the shell may still live as the run answers:
%% that run asserts Timeout and that no mark has been made, which the
%% shell's sleep holds, and does not check the kill.
os_run_timeout_kills_test() ->
    Dir = ern_program:scratch(),
    [Mark, Number] = [filename:join(Dir, Name) || Name <- ["mark", "number"]],
    Shell = "echo $$ > " ++ Number ++ ".new; mv " ++ Number ++ ".new " ++ Number
        ++ "; sleep 5; touch " ++ Mark,
    {ok, Output} = os_run("\"sh\"", "[\"-c\", \"" ++ Shell ++ "\"]", "<<>>", "1000"),
    ?assertEqual(<<"Io.Timeout\n">>, Output),
    case file:read_file(Number) of
        {ok, Written} ->
            Ended = ern_waits:number_ended(string:trim(binary_to_list(Written))),
            Marked = filelib:is_file(Mark),
            ok = file:del_dir_r(Dir),
            ?assertEqual({ended, false}, {Ended, Marked});
        {error, enoent} ->
            %% no number written: the kill is not checked
            Marked = filelib:is_file(Mark),
            ok = file:del_dir_r(Dir),
            ?assertNot(Marked)
    end.

%% Appendix E.23 and E.0 shape rule 8: a run given 0 milliseconds or fewer
%% has run out as it begins, answering Timeout before any other answer and
%% starting nothing, so a program that is not there is never looked for. A
%% regression test, before which the run started the program first and
%% answered NotFound
os_run_given_no_time_test() ->
    ?assertEqual({ok, <<"Io.Timeout\n">>},
                 os_run("\"no-such-program-ern\"", "[]", "<<>>", "0")),
    ?assertEqual({ok, <<"Io.Timeout\n">>},
                 os_run("\"no-such-program-ern\"", "[]", "<<>>", "-1")).

%% Appendix E.23: a program whose caller dies is killed with it. The
%% caller reads the number the shell writes first and hands it on, which
%% the program prints; the test waits for the shell's end by that number,
%% which comes long before its own sleep would, and finds no mark
os_run_dies_with_its_caller_test() ->
    Mark = filename:join(ern_program:scratch(), "mark"),
    {ok, Output} = ern_program:run(
        [read_to(),
         "type Msg = Started(String)\n"
         "export fn main() : Unit receiving Msg = {\n"
         "    let me = self();\n"
         "    let w = spawn(fn() = match Os.start(Os.command(\"sh\",\n"
         "        [\"-c\", \"echo $$; sleep 5; touch " ++ Mark ++ "\"])) {\n"
         "        Right(p) -> {\n"
         "            send(me, Started(readTo(p, \"\\n\", \"\")));\n"
         "            let _ = Os.read(p, 5000);\n"
         "            Unit\n"
         "        }\n"
         "      | Left(_) -> Unit\n"
         "    });\n"
         "    receive { Started(number) -> Io.print(number) };\n"
         "    kill(Process.fromAddress(w))\n"
         "}\n"]),
    Ended = ern_waits:number_ended(string:trim(binary_to_list(Output))),
    Marked = filelib:is_file(Mark),
    ok = file:del_dir_r(filename:dirname(Mark)),
    ?assertEqual({ended, false}, {Ended, Marked}).

%% Appendix E.23: run kills the program's process once it has read the exit
%% status, so that it leaves no process behind: what the caller owns after
%% it, if anything, is the process the kill is still ending. A regression
%% test: before the rule, the process lived on after its exit; a run that
%% times out kills it as before, which os_run_timeout_kills_test reads of
%% the program
os_run_leaves_no_process_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Ended(Down)\n"
        "fn ended(left : List(Process)) : Unit receiving Msg = match left {\n"
        "    [] -> Unit\n"
        "  | _ :: rest -> receive { Ended(_) -> ended(rest) }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let command = Os.command(\"true\", []);\n"
        "    let ran = Os.run(command, 5000);\n"
        "    let left = Process.owned(Process.current());\n"
        "    List.forEach(left, fn(p) = monitor(p, Ended));\n"
        "    ended(left);\n"
        "    let ownsNothing = List.isEmpty(Process.owned(Process.current()));\n"
        "    Io.println(Io.show(#(Either.isRight(ran), ownsNothing)))\n"
        "}\n"),
    ?assertEqual(<<"#(true, true)\n">>, Output).

%% report §8.6, Appendix E.23: a program running is a source, so a caller
%% that only waits for it is in no deadlock
os_run_is_a_source_test() ->
    ?assertEqual({ok, <<"0|Some(\"\")|Some(\"\")\n">>},
                 os_run("\"sleep\"", "[\"0.5\"]", "<<>>", "5000")).

%%
%% Report Appendix E.23: a running program is a process, Os.start's
%% address, read and fed piece by piece. Regression tests, written after
%% the code; the host's output order within one stream is its own, and a
%% name the host gives twice in the environment is not covered here.
%%

%% Appendix E.23: each read answers the next piece from either stream, in
%% the order the host delivered them, and last the exit status. The program
%% writes each piece once the one before it is read, told so on its input
os_start_reads_in_order_test() ->
    {ok, Output} = ern_program:run(
        "fn text(b : Bytes) : String = Option.withDefault(String.fromUtf8(b), \"?\")\n"
        "fn read(p : Address(Os.ProgramMsg)) : Unit = match Os.read(p, 5000) {\n"
        "    Right(Os.Stdout(b)) -> { Io.print(\"out \" <> text(b)); told(p) }\n"
        "  | Right(Os.Stderr(b)) -> { Io.print(\"err \" <> text(b)); told(p) }\n"
        "  | Right(Os.Exited(s)) -> Io.println(\"exit \" <> Int.toString(s))\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"
        "fn told(p : Address(Os.ProgramMsg)) : Unit = {\n"
        "    let _ = Os.write(p, <<10>>, 5000);\n"
        "    read(p)\n"
        "}\n"
        "export fn main() : Unit = match Os.start(Os.command(\"sh\",\n"
        "    [\"-c\", \"echo a; read x; echo b >&2; read x; echo c; exit 4\"])) {\n"
        "    Right(p) -> read(p)\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"),
    ?assertEqual(<<"out a\nerr b\nout c\nexit 4\n">>, Output).

%% Appendix E.23: the host takes the program's output only while a read
%% waits, so a program that writes more than a pipe holds, and that no one
%% reads, waits on its output and has not gone on to leave its mark. An
%% absence: the same program, its output read, ends within the time it is
%% timed at first, so the test waits twice that, rounded up to the
%% millisecond, before it looks for the mark
os_start_output_waits_for_a_read_test() ->
    Scratch = ern_program:scratch(),
    Mark = filename:join(Scratch, "mark"),
    Timed = filename:join(Scratch, "timed"),
    {ok, Output} = ern_program:run(
        [
        "fn drain(p : Address(Os.ProgramMsg), n : Int) : Int = match Os.read(p, 5000) {\n"
        "    Right(Os.Exited(_)) -> n\n"
        "  | Right(_) -> drain(p, n + 1)\n"
        "  | Left(_) -> -1\n"
        "}\n"
        "fn marked() : Bool = Either.isRight(Fs.stat(Path(\"", Mark, "\"), 1000))\n"
        "fn writer(mark : String) : Address(Os.ProgramMsg) =\n"
        "    match Os.start(Os.command(\"sh\",\n"
        "        [\"-c\", \"head -c 1000000 /dev/zero; touch \" <> mark])) {\n"
        "        Right(p) -> p\n"
        "      | Left(e) -> fault(Io.show(e))\n"
        "    }\n"
        "export fn main() : Unit receiving Never = {\n"
        "    let before = Clock.monotonic();\n"
        "    let _ = drain(writer(\"", Timed, "\"), 0);\n"
        "    let took = Clock.monotonic() - before;\n"
        "    let p = writer(\"", Mark, "\");\n"
        "    Clock.sleep(2 * (took + 1));\n"
        "    let unread = marked();\n"
        "    let pieces = drain(p, 0);\n"
        "    Io.println(Io.show(#(unread, pieces > 0, marked())))\n"
        "}\n"]),
    ok = file:del_dir_r(Scratch),
    ?assertEqual(<<"#(false, true, true)\n">>, Output).

%% Appendix E.23: the program reads `input`, then what write gives it,
%% until closeInput; what is written after that is dropped, and the write
%% answers Left(Closed)
os_start_write_then_close_test() ->
    {ok, Output} = ern_program:run(
        [
        "fn collect(p : Address(Os.ProgramMsg), got : Bytes) : Bytes =\n"
        "    match Os.read(p, 5000) {\n"
        "    Right(Os.Stdout(b)) -> collect(p, got <> b)\n"
        "  | _ -> got\n"
        "}\n"
        "export fn main() : Unit = match Os.start(Os.Command(..Os.command(\"cat\", []),\n"
        "    input = String.toUtf8(\"a\"))) {\n"
        "    Right(p) -> {\n"
        "        let taken = Os.write(p, String.toUtf8(\"b\"), 5000);\n"
        "        Os.closeInput(p);\n"
        "        let dropped = Os.write(p, String.toUtf8(\"c\"), 5000);\n"
        "        Io.println(Io.show(#(taken, dropped, String.fromUtf8(collect(p, <<>>)))))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"]),
    ?assertEqual(<<"#(Right(Unit), Left(Io.Closed), Some(\"ab\"))\n">>, Output).

%% Appendix E.23: under pipes `closeInput` returns once the end of the input
%% stands behind the bytes written before: `cat`, behind on a megabyte whose
%% write may time out first, writes back every byte of it, and a write after
%% the close answers Left(Closed), from the closer and from a process it
%% starts once the close has returned. Written before the code, a regression
%% test, which the old code passed
os_close_input_under_pipes_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Written(Either(Io.Error, Unit))\n"
        "fn size(p : Address(Os.ProgramMsg), count : Int) : Int = match Os.read(p, 5000) {\n"
        "    Right(Os.Stdout(b)) -> size(p, count + Bytes.size(b))\n"
        "  | _ -> count\n"
        "}\n"
        "export fn main() : Unit receiving Msg = match Os.start(Os.command(\"cat\", [])) {\n"
        "    Right(p) -> {\n"
        "        let _ = Os.write(p, Bytes.repeat(<<120>>, 1048576), 1);\n"
        "        Os.closeInput(p);\n"
        "        let closer = Os.write(p, <<121>>, 5000);\n"
        "        let me = self();\n"
        "        let _ = spawn(fn() = send(me, Written(Os.write(p, <<122>>, 5000))));\n"
        "        let other = receive { Written(written) -> written };\n"
        "        Io.println(Io.show(#(closer, other, size(p, 0))))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"),
    ?assertEqual(<<"#(Left(Io.Closed), Left(Io.Closed), 1048576)\n">>, Output).

%% Appendix E.23: under a terminal `closeInput` returns once the terminal is
%% hung up, so that what follows it by another way comes after the hangup:
%% the termination another program sends straight after reaches the program
%% after the hangup, which has ended it, its status 129 and not 143. Written
%% before the code, under which `closeInput` was a send: in a scratch copy
%% whose helper waited 20 ms before each hangup, the old code ended 143 in
%% 20 runs of 20, and the new 129 in 20 of 20; without the wait the old
%% code ended 129 in 55 runs of 55
os_close_input_hangs_up_first_test() ->
    {ok, Output} = ern_program:run(
        [rest(), read_to(),
         "export fn main() : Unit =\n"
         "    match Os.startTerminal(Os.command(\"sh\", [\"-c\", \"echo $$; exec sleep 1000\"]),\n"
         "                           Terminal.Size(rows = 24, columns = 80)) {\n"
         "        Right(p) -> {\n"
         "            let number = String.trim(readTo(p, \"\\r\\n\", \"\"));\n"
         "            Os.closeInput(p);\n"
         "            let _ = Os.run(Os.command(\"kill\", [\"-TERM\", number]), 5000);\n"
         "            Io.println(rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ?assertEqual(<<"exit 129\n">>, Output).

%% Appendix E.23, report §8.6: a program whose last act is `closeInput`
%% ends, under pipes and under a terminal, where the close waits for the
%% hangup, and no deadlock is found. Written before the code, a regression
%% test, which the old code passed, its close a send; the runtime's look
%% while the close waits is ern_os_tests'
os_last_act_closes_input_test() ->
    ?assertEqual({ok, <<>>}, ern_program:run(
        "export fn main() : Unit = match Os.start(Os.command(\"cat\", [])) {\n"
        "    Right(cat) ->\n"
        "        match Os.startTerminal(Os.command(\"cat\", []),\n"
        "                               Terminal.Size(rows = 24, columns = 80)) {\n"
        "            Right(terminal) -> {\n"
        "                Os.closeInput(cat);\n"
        "                Os.closeInput(terminal)\n"
        "            }\n"
        "          | Left(_) -> Unit\n"
        "        }\n"
        "  | Left(_) -> Unit\n"
        "}\n")).

%% Appendix E.23, report §6.9: a running program is a process, which
%% `monitor` watches and `kill` stops, the program and its process group
%% with it; one that has answered its exit status lives on, answering it
%% again, until it is killed
os_program_is_a_process_test() ->
    Dir = ern_program:scratch(),
    Pids = filename:join(Dir, "pids"),
    {ok, Output} = ern_program:run(
        [
        "type Msg = Ended(Down)\n"
        "fn started(script : String) : Address(Os.ProgramMsg) receiving Msg =\n"
        "    match Os.start(Os.command(\"sh\", [\"-c\", script])) {\n"
        "        Right(p) -> p\n"
        "      | Left(_) -> fault(\"not started\")\n"
        "    }\n"
        "fn reason() : String receiving Msg =\n"
        "    receive { Ended(Down(reason = r, site = _)) -> Io.show(r) }\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let sleeper = started(\"tail -f /dev/null & echo $$ $! > ", Pids,
        "; echo written; wait\");\n"
        "    // the process numbers are written once the shell says so\n"
        "    let _ = Os.read(sleeper, 5000);\n"
        "    monitor(Process.fromAddress(sleeper), Ended);\n"
        "    kill(Process.fromAddress(sleeper));\n"
        "    Io.println(reason());\n"
        "    let quick = started(\"exit 0\");\n"
        "    monitor(Process.fromAddress(quick), Ended);\n"
        "    let _ = Os.read(quick, 5000);\n"
        "    Io.println(Io.show(Os.read(quick, 5000)));\n"
        "    kill(Process.fromAddress(quick));\n"
        "    Io.println(reason())\n"
        "}\n"]),
    ?assertEqual(<<"Killed\nRight(Os.Exited(0))\nKilled\n">>, Output),
    {ok, Written} = file:read_file(Pids),
    ok = file:del_dir_r(Dir),
    [begin
         ?assertEqual(ended, ern_waits:number_ended(binary_to_list(Pid)))
     end || Pid <- binary:split(Written, [<<" ">>, <<"\n">>], [global, trim_all])].

%% Appendix E.23, E.0 shape rule 8: a read whose milliseconds pass answers
%% Timeout and the program runs on, the next read taking what it wrote. The
%% program writes once the read has timed out, told so on its input. A
%% regression test: before the rule, the start's time killed the program
os_read_time_limit_test() ->
    {ok, Output} = ern_program:run(
        "export fn main() : Unit = match Os.start(Os.command(\"sh\",\n"
        "    [\"-c\", \"read x; echo late\"])) {\n"
        "    Right(p) -> {\n"
        "        Io.println(Io.show(Os.read(p, 50)));\n"
        "        let _ = Os.write(p, <<10>>, 5000);\n"
        "        Io.println(Io.show(Os.read(p, 5000)));\n"
        "        Io.println(Io.show(Os.read(p, 5000)))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"),
    ?assertEqual(<<"Left(Io.Timeout)\nRight(Os.Stdout(<<108, 97, 116, 101, 10>>))\n"
                   "Right(Os.Exited(0))\n">>,
                 Output).

%%
%% Report Appendix E.23: a command's environment and working directory, and
%% a signal named. Regression tests, written after the code.
%%

%% What one command answered: its status and its output, trimmed, or why
%% it did not run.
ran() ->
    "fn ran(program : String, arguments : List(String),\n"
    "       environment : Os.Environment, directory : Path) : String =\n"
    "    match Os.run(Os.Command(..Os.command(program, arguments), =environment,\n"
    "                            workingDirectory = directory), 5000) {\n"
    "        Right(f) -> Int.toString(f.status) <> \" \"\n"
    "            <> String.trim(String.fromUtf8Lossy(f.stdout))\n"
    "      | Left(e) -> Io.show(e)\n"
    "    }\n".

%% What a running program wrote from here, and its exit status.
rest() ->
    "fn rest(p : Address(Os.ProgramMsg), text : String) : String = match Os.read(p, 5000) {\n"
    "    Right(Os.Stdout(b)) -> rest(p, text <> String.fromUtf8Lossy(b))\n"
    "  | Right(Os.Exited(s)) -> text <> \"exit \" <> Int.toString(s)\n"
    "  | other -> text <> Io.show(other)\n"
    "}\n".

%% What a running program wrote from here until it has written a word.
read_to() ->
    "fn readTo(p : Address(Os.ProgramMsg), word : String, text : String) : String =\n"
    "    if String.contains(text, word) then text else match Os.read(p, 5000) {\n"
    "        Right(Os.Stdout(b)) -> readTo(p, word, text <> String.fromUtf8Lossy(b))\n"
    "      | other -> text <> Io.show(other)\n"
    "    }\n".

%% Appendix E.23: the interrupt sent to a program once it has exited, which
%% its number, the first line it wrote, tells through a watcher of the
%% process (ern_waits:number_ended/1); no read takes the exit meanwhile. A
%% program that has not exited within the watcher's ten seconds faults
%% the caller.
closed() ->
    "foreign fn exited(number : String) : Foreign.Term = \"ern_waits:number_ended/1\"\n"
    "fn closed(p : Address(Os.ProgramMsg), number : String) : Either(Io.Error, Unit) =\n"
    "    if exited(String.trim(number)) == Foreign.atom(\"ended\") then\n"
    "        Os.signal(p, Os.Interrupt)\n"
    "    else\n"
    "        fault(\"the program has not exited\")\n".

%% Appendix E.23: the Ernest string of a Python program that starts a
%% process holding its standard input in a session of its own, out of the
%% program's process group, which the program's exit does not kill. The
%% program writes its number once that process has left the group, and
%% exits; the process ends as its input ends.
holding_input() ->
    "\"import os\\n"
    "left, leaving = os.pipe()\\n"
    "if os.fork() == 0:\\n"
    "    os.setsid()\\n"
    "    os.close(leaving)\\n"
    "    try:\\n"
    "        while os.read(0, 65536):\\n"
    "            pass\\n"
    "    finally:\\n"
    "        os._exit(0)\\n"
    "os.close(leaving)\\n"
    "os.read(left, 1)\\n"
    "print(os.getpid(), flush=True)\\n\"".

%% An executable script at Path, its text the shell's.
script(Path, Text) ->
    ok = file:write_file(Path, ["#!/bin/sh\n", Text, "\n"]),
    ok = file:change_mode(Path, 8#755).

%% Appendix E.23: each variable of `environment` is set over the environment
%% the program inherits, the last of two with one name standing, the rest
%% inherited; a name without `/` is found in the directories of the `PATH`
%% the program starts with
os_command_environment_test() ->
    Dir = ern_program:scratch(),
    script(filename:join(Dir, "tool"), "echo tool"),
    {ok, Output} = ern_program:run(
        [ran(),
         "export fn main() : Unit = {\n"
         "    Io.println(ran(\"sh\", [\"-c\", \"echo $A $B\"],\n"
         "        Os.Inherited([#(\"A\", \"1\"), #(\"B\", \"2\"), #(\"A\", \"3\")]),\n"
         "        Os.workingDirectory));\n"
         "    Io.println(ran(\"sh\", [\"-c\", \"echo $HOME\"], Os.Inherited([#(\"A\", \"1\")]),\n"
         "        Os.workingDirectory));\n"
         "    Io.println(ran(\"tool\", [], Os.Inherited([#(\"PATH\", \"", Dir, "\")]),\n"
         "        Os.workingDirectory))\n"
         "}\n"]),
    ok = file:del_dir_r(Dir),
    ?assertEqual(iolist_to_binary(["0 3 2\n0 ", os:getenv("HOME"), "\n0 tool\n"]), Output).

%% Appendix E.23: under `Only` the program's environment is its variables
%% and no other, the last of two with one name standing, so that `Only([])`
%% gives it none, the variables the host's own start set among them; a
%% name without `/` is found in the host's default directories where the
%% program starts with no `PATH`, as `env` is here, and in the directories
%% of the `PATH` it is given; and a program under a terminal starts with
%% the command's environment as under `start`. Written before the code
os_command_only_environment_test() ->
    Dir = ern_program:scratch(),
    script(filename:join(Dir, "tool"), "echo tool"),
    {ok, Output} = ern_program:run(
        [ran(), rest(),
         "export fn main() : Unit = {\n"
         "    Io.println(ran(\"env\", [], Os.Only([]), Os.workingDirectory));\n"
         "    let repeated = [#(\"A\", \"1\"), #(\"B\", \"2\"), #(\"A\", \"3\")];\n"
         "    Io.println(ran(\"env\", [], Os.Only(repeated), Os.workingDirectory));\n"
         "    Io.println(ran(\"tool\", [], Os.Only([#(\"PATH\", \"", Dir, "\")]),\n"
         "        Os.workingDirectory));\n"
         "    let only = Os.Only([#(\"C\", \"4\")]);\n"
         "    let command = Os.Command(..Os.command(\"env\", []), environment = only);\n"
         "    let size = Terminal.Size(rows = 24, columns = 80);\n"
         "    Io.println(match Os.startTerminal(command, size) {\n"
         "        Right(p) -> rest(p, \"\")\n"
         "      | Left(e) -> Io.show(e)\n"
         "    })\n"
         "}\n"]),
    ok = file:del_dir_r(Dir),
    ?assertEqual(<<"0 \n0 A=3\nB=2\n0 tool\nC=4\r\nexit 0\n">>, Output).

%% Appendix E.23: the program runs in `workingDirectory`, a relative one
%% resolved against `Os.workingDirectory`, and a relative name with `/` is
%% resolved against it, after the directory is entered; a relative
%% directory of `PATH` is not covered
os_command_working_directory_test() ->
    Dir = ern_program:scratch(),
    Sub = filename:join(Dir, "sub"),
    ok = file:make_dir(Sub),
    script(filename:join(Sub, "tool"), "pwd -P"),
    {ok, Cwd} = file:get_cwd(),
    %% the scratch directory named from the working directory, up to the
    %% root and down again
    Relative = filename:join(lists:duplicate(length(filename:split(Cwd)) - 1, "..")
                             ++ tl(filename:split(Sub))),
    {ok, Output} = ern_program:run(
        [ran(),
         "export fn main() : Unit = {\n"
         "    Io.println(ran(\"pwd\", [\"-P\"], Os.Inherited([]), Path(\"", Relative, "\")));\n"
         "    Io.println(ran(\"./tool\", [], Os.Inherited([]), Path(\"", Sub, "\")))\n"
         "}\n"]),
    Physical = string:trim(os:cmd("cd " ++ Sub ++ " && pwd -P")),
    ok = file:del_dir_r(Dir),
    ?assertEqual(iolist_to_binary(["0 ", Physical, "\n0 ", Physical, "\n"]), Output).

%% Appendix E.23: a working directory the program cannot be started in
%% answers Other, the directory and Io.errorText of the answer Fs gives for
%% its path on one line, before the program is looked for: `no such file or
%% directory` for no directory and for a path through a file, `the wrong
%% kind of file` for a file. A variable whose name is empty or holds `=` or
%% U+0000, or whose value holds U+0000, under either environment, and a
%% directory that holds U+0000 answer Invalid. A directory the program may
%% not enter is not covered, since the superuser enters any. Written before
%% the code, a regression test: the text wrote the answer's constructor,
%% `build: NotFound`
os_command_refusals_test() ->
    Dir = ern_program:scratch(),
    ok = file:write_file(filename:join(Dir, "file"), <<>>),
    {ok, Output} = ern_program:run(
        [ran(),
         "export fn main() : Unit = {\n"
         "    Io.println(ran(\"no-such-program-ern\", [], Os.Inherited([]), Path(\"", Dir,
         "/none\")));\n"
         "    Io.println(ran(\"true\", [], Os.Inherited([]), Path(\"", Dir, "/file\")));\n"
         "    Io.println(ran(\"true\", [], Os.Inherited([]), Path(\"", Dir, "/file/x\")));\n"
         "    Io.println(ran(\"true\", [], Os.Inherited([#(\"\", \"x\")]), Os.workingDirectory));\n"
         "    Io.println(ran(\"true\", [], Os.Only([#(\"A=B\", \"x\")]), Os.workingDirectory));\n"
         "    Io.println(ran(\"true\", [], Os.Inherited([#(\"A\\u{0}\", \"x\")]),\n"
         "        Os.workingDirectory));\n"
         "    Io.println(ran(\"true\", [], Os.Only([#(\"A\", \"x\\u{0}\")]),\n"
         "        Os.workingDirectory));\n"
         "    Io.println(ran(\"true\", [], Os.Inherited([]), Path(\"a\\u{0}b\")))\n"
         "}\n"]),
    ok = file:del_dir_r(Dir),
    ?assertEqual(iolist_to_binary(["Io.Other(\"", Dir, "/none: no such file or directory\")\n"
                                   "Io.Other(\"", Dir, "/file: the wrong kind of file\")\n"
                                   "Io.Other(\"", Dir, "/file/x: no such file or directory\")\n"
                                   "Io.Invalid\nIo.Invalid\nIo.Invalid\nIo.Invalid\n"
                                   "Io.Invalid\n"]),
                 Output).

%% Appendix E.23: `signal` sends the program the signal it names: one it
%% does not handle ends it, its status 128 and the signal's number, and one
%% it handles is its own; once it has exited the answer is Closed
os_signal_test() ->
    {ok, Output} = ern_program:run(
        [rest(),
         "fn ended(signal : Os.Signal) : String =\n"
         "    match Os.start(Os.command(\"sleep\", [\"10\"])) {\n"
         "        Right(p) -> {\n"
         "            let sent = Os.signal(p, signal);\n"
         "            let last = Os.read(p, 5000);\n"
         "            let again = Os.signal(p, signal);\n"
         "            kill(Process.fromAddress(p));\n"
         "            Io.show(#(sent, last, again))\n"
         "        }\n"
         "      | Left(e) -> Io.show(e)\n"
         "    }\n"
         "export fn main() : Unit = {\n"
         "    Io.println(ended(Os.Termination));\n"
         "    Io.println(ended(Os.Hangup));\n"
         "    Io.println(ended(Os.Interrupt));\n"
         "    match Os.start(Os.command(\"sh\",\n"
         "        [\"-c\", \"trap 'exit 7' HUP; echo ready;\"\n"
         "         <> \" sleep 10 > /dev/null 2>&1 & wait\"])) {\n"
         "        Right(p) -> {\n"
         "            let ready = Os.read(p, 5000);\n"
         "            let sent = Os.signal(p, Os.Hangup);\n"
         "            Io.println(Io.show(#(ready, sent)) <> \" \" <> rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"
         "}\n"]),
    ?assertEqual(<<"#(Right(Unit), Right(Os.Exited(143)), Left(Io.Closed))\n"
                   "#(Right(Unit), Right(Os.Exited(129)), Left(Io.Closed))\n"
                   "#(Right(Unit), Right(Os.Exited(130)), Left(Io.Closed))\n"
                   "#(Right(Os.Stdout(<<114, 101, 97, 100, 121, 10>>)), Right(Unit)) exit 7\n">>,
                 Output).

%% Appendix E.23: a signal goes to the program alone, not to the processes
%% it started: the shell's child, which a signal to the group would end,
%% reads the line its parent writes to it at the termination
os_signal_to_the_program_alone_test() ->
    Dir = ern_program:scratch(),
    Fifo = filename:join(Dir, "fifo"),
    {ok, Output} = ern_program:run(
        [rest(),
         "export fn main() : Unit =\n"
         "    match Os.start(Os.command(\"sh\", [\"-c\", \"mkfifo $0; trap 'echo > $0' TERM;\"\n"
         "        <> \" (trap 'echo child-term; exit' TERM; echo ready; read line < $0;\"\n"
         "        <> \" echo child-saw) & wait; wait\", \"", Fifo, "\"])) {\n"
         "        Right(p) -> {\n"
         "            let ready = Os.read(p, 5000);\n"
         "            let sent = Os.signal(p, Os.Termination);\n"
         "            Io.println(Io.show(#(ready, sent)) <> \" \" <> rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ok = file:del_dir_r(Dir),
    ?assertEqual(<<"#(Right(Os.Stdout(<<114, 101, 97, 100, 121, 10>>)), Right(Unit))"
                   " child-saw\nexit 0\n">>,
                 Output).

%% Appendix E.23: a signal to a program that has exited answers Closed
%% though no read has yet taken its exit, which no read asks for here. The
%% shell writes its number and exits, and the signal is sent once the
%% shell has ended; its status is 0
os_signal_after_an_unread_exit_test() ->
    {ok, Output} = ern_program:run(
        [rest(), read_to(), closed(),
         "export fn main() : Unit =\n"
         "    match Os.start(Os.command(\"sh\", [\"-c\", \"echo $$\"])) {\n"
         "        Right(p) -> {\n"
         "            let sent = closed(p, readTo(p, \"\\n\", \"\"));\n"
         "            Io.println(Io.show(sent) <> \" \" <> rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ?assertEqual(<<"Left(Io.Closed) exit 0\n">>, Output).

%% Appendix E.23: a write to a program that has exited answers Closed
%% though no read has yet taken its exit, and though a process the program
%% started holds its input open, out of its process group, which the exit
%% does not kill. The signal is sent once the program has ended, and
%% answers Closed; its status is 0
os_write_after_an_unread_exit_test() ->
    {ok, Output} = ern_program:run(
        [rest(), read_to(), closed(),
         "export fn main() : Unit =\n"
         "    match Os.start(Os.command(\"python3\", [\"-c\", ", holding_input(), "])) {\n"
         "        Right(p) -> {\n"
         "            let sent = closed(p, readTo(p, \"\\n\", \"\"));\n"
         "            let written = Os.write(p, <<120>>, 5000);\n"
         "            Io.println(Io.show(#(sent, written)) <> \" \" <> rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ?assertEqual(<<"#(Left(Io.Closed), Left(Io.Closed)) exit 0\n">>, Output).

%% Appendix E.23: a write to a running program answers Closed only once no
%% process holds its standard input open: the shell has closed its own, and
%% the child it started, which holds it, takes the bytes. A regression test:
%% the helper did so before the sentence said it; a terminal a child holds
%% is not covered
os_write_to_an_input_a_child_holds_test() ->
    {ok, Output} = ern_program:run(
        [rest(), read_to(),
         "export fn main() : Unit =\n"
         "    match Os.start(Os.command(\"sh\", [\"-c\", \"exec 3<&0;\"\n"
         "        <> \" (read line <&3; echo got $line) & exec 0<&- 3<&-; echo ready; wait\"])) {\n"
         "        Right(p) -> {\n"
         "            let text = readTo(p, \"\\n\", \"\");\n"
         "            let written = Os.write(p, <<120, 10>>, 5000);\n"
         "            Io.println(Io.show(written) <> \" \" <> rest(p, text))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ?assertEqual(<<"Right(Unit) ready\ngot x\nexit 0\n">>, Output).

%% Appendix E.23: a resize and a write to a program under a terminal that
%% has exited answer Closed though no read has yet taken its exit, and
%% though a process the program started holds the terminal open, out of
%% the program's session and so of its process group, which neither the
%% exit nor the hangup it sends reaches. The hangup `closeInput` makes ends
%% the run, as the program has exited
os_resize_after_an_unread_exit_test() ->
    {ok, Output} = ern_program:run(
        [rest(), read_to(), closed(),
         "export fn main() : Unit =\n"
         "    match Os.startTerminal(Os.command(\"python3\", [\"-c\", ", holding_input(), "]),\n"
         "        Terminal.Size(rows = 24, columns = 80)) {\n"
         "        Right(p) -> {\n"
         "            let sent = closed(p, readTo(p, \"\\r\\n\", \"\"));\n"
         "            let resized = Os.resize(p, Terminal.Size(rows = 30, columns = 100));\n"
         "            let written = Os.write(p, <<120>>, 5000);\n"
         "            Os.closeInput(p);\n"
         "            Io.println(Io.show(#(sent, resized, written)) <> \" \" <> rest(p, \"\"))\n"
         "        }\n"
         "      | Left(e) -> Io.println(Io.show(e))\n"
         "    }\n"]),
    ?assertEqual(<<"#(Left(Io.Closed), Left(Io.Closed), Left(Io.Closed)) exit 0\n">>, Output).

%% Appendix E.23, report §8.6: Os.exit ends the program with its status,
%% from any process, the output written before it flushed; a status
%% outside 0 to 255 faults the caller (§7.4)
os_exit_test() ->
    ?assertEqual({{exit, 3}, <<"bye\n">>},
                 ern_program:run(
                     "export fn main() : Unit = {\n"
                     "    Io.println(\"bye\");\n"
                     "    Os.exit(3)\n"
                     "}\n")),
    ?assertEqual({{exit, 5}, <<>>},
                 ern_program:run(
                     "export fn main() : Unit receiving Unit = {\n"
                     "    let _ = spawn(fn() = Os.exit(5));\n"
                     "    receive { _ -> Unit }\n"
                     "}\n")),
    ?assertMatch({{fault, <<"an exit status is from 0 to 255">>, _}, <<>>},
                 ern_program:run("export fn main() : Unit = Os.exit(256)\n")).

%% report §11.2: where Os.exit faults its caller, as in the shell and under
%% `ern test`, it ends only the process that calls it
os_exit_faults_where_asked_test() ->
    ?assertMatch({{fault, <<"exited with status 2">>, _}, <<>>},
                 ern_program:run(
                     ['M'], "export fn main() : Unit = Os.exit(2)\n",
                     #{exit => fault})).

%% Appendix E.23, report §11.2: Os.arguments is what the program was run
%% with, and the empty list where it was run with none
os_arguments_test() ->
    Main = "export fn main() : Unit = Io.println(Io.show(Os.arguments))\n",
    ?assertEqual({ok, <<"[\"a\", \"b c\", \"--x\"]\n">>},
                 ern_program:run(
                     ['M'], Main, #{arguments => [<<"a">>, <<"b c">>, <<"--x">>]})),
    ?assertEqual({ok, <<"[]\n">>}, ern_program:run(Main)).

%%
%% Report Appendix E.17: Fs.
%%

%% Appendix E.17: a path that holds U+0000 names no file, `Invalid`. A
%% regression test for the host's own term, badarg, answered as the cause
fs_path_with_nul_test() ->
    {ok, Output} = ern_program:run(
        "export fn main() : Unit =\n"
        "    Io.println(Io.show(Fs.read(Path(\"a\\u{0}b\"), 1000)))\n"),
    ?assertEqual(<<"Left(Io.Invalid)\n">>, Output).

%% Appendix E.17, E.1: a path with a name longer than the host holds, 256
%% bytes where Linux holds 255, or longer as a whole than the host holds,
%% past Linux's 4096 bytes, is Other in the host's words. A regression
%% test: both were Invalid, which Io.errorText writes `invalid argument`
fs_path_too_long_test() ->
    {ok, Output} = ern_program:run(
        "export fn main() : Unit = {\n"
        "    Io.println(Io.show(Fs.read(Path(String.repeat(\"a\", 256)), 1000)));\n"
        "    Io.println(Io.show(Fs.read(Path(String.repeat(\"a/\", 2100) <> \"a\"), 1000)))\n"
        "}\n"),
    TooLong = <<"Left(Io.Other(\"file name too long\"))\n">>,
    ?assertEqual(<<TooLong/binary, TooLong/binary>>, Output).

%% Appendix E.17, §12.1: a name in a directory that is not UTF-8 makes
%% Fs.list answer NotUtf8 with its bytes; a regression test for the host's
%% warning printed in its place, and of the rule, before which the name was
%% left out
fs_list_names_a_name_not_utf8_test() ->
    Dir = ern_program:scratch(),
    ok = file:write_file(<<(list_to_binary(Dir))/binary, "/caf", 16#e9>>, <<>>),
    ok = file:write_file(filename:join(Dir, "ok"), <<>>),
    {ok, Output} = ern_program:run(
        ["export fn main() : Unit = match Fs.list(Path(\"", Dir,
         "\"), 1000) {\n"
         "    Right(entries) -> Io.println(Io.show(List.map(entries,\n"
         "        fn(e) = Path.name(e.path))))\n"
         "  | Left(e) -> Io.println(Io.show(e))\n"
         "}\n"]),
    ok = file:del_dir_r(Dir),
    ?assertEqual(<<"Io.NotUtf8(<<99, 97, 102, 233>>)\n">>, Output).

%%
%% Report Appendix E.18: Tcp.
%%

%% report Appendix E.18: a socket is owned by the process that opened it and
%% killed when its owner dies; `give` makes another its owner, and a socket
%% given to a process that has ended is killed at once. A regression test:
%% a socket outlived a handler that faulted, one leaked connection each
socket_owner_test() ->
    {ok, Output} = ern_program:run(
        "type Msg = Opened(Address(Tcp.SocketMsg)) | Ended(Down)\n"
        "fn opener(port : Int, to : Address(Msg)) : Unit =\n"
        "    match Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "        Right(s) -> send(to, Opened(s))\n"
        "      | Left(_) -> Unit\n"
        "    }\n"
        "fn keeper() : Unit receiving Int = receive { _ -> Unit }\n"
        "fn giver(port : Int, keep : Process, to : Address(Msg)) : Unit =\n"
        "    match Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "        Right(s) -> {\n"
        "            Tcp.give(s, keep);\n"
        "            send(to, Opened(s))\n"
        "        }\n"
        "      | Left(_) -> Unit\n"
        "    }\n"
        "fn opened() : Address(Tcp.SocketMsg) receiving Msg = receive { Opened(s) -> s }\n"
        "fn ends(s : Address(Tcp.SocketMsg), ms : Int) : String receiving Msg = {\n"
        "    monitor(Process.fromAddress(s), Ended);\n"
        "    receive { Ended(_) -> \"ended\" | after ms -> \"alive\" }\n"
        "}\n"
        "fn check(port : Int) : Unit receiving Msg = {\n"
        "    let me = self();\n"
        "    let first = spawnMonitored(fn() = opener(port, me), Ended);\n"
        "    let orphan = opened();\n"
        "    receive { Ended(_) -> Unit };\n"
        "    Io.println(\"opener's: \" <> ends(orphan, 2000));\n"
        "    let keep = spawn(keeper);\n"
        "    let _ = spawnMonitored(fn() = giver(port, Process.fromAddress(keep), me), Ended);\n"
        "    let given = opened();\n"
        "    receive { Ended(_) -> Unit };\n"
        "    Io.println(\"given, giver gone: \" <> ends(given, 300));\n"
        "    send(keep, 1);\n"
        "    Io.println(\"given, keeper gone: \" <> ends(given, 2000));\n"
        "    match Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "        Right(s) -> {\n"
        "            Tcp.give(s, Process.fromAddress(first));\n"
        "            Io.println(\"given to the dead: \" <> ends(s, 2000))\n"
        "        }\n"
        "      | Left(_) -> Unit\n"
        "    }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(listener) -> {\n"
        "        let _ = Either.map(Tcp.port(listener), check);\n"
        "        Tcp.closeListener(listener)\n"
        "    }\n"
        "  | Left(_) -> Unit\n"
        "}\n"),
    ?assertEqual(<<"opener's: ended\ngiven, giver gone: alive\ngiven, keeper gone: ended\n"
                   "given to the dead: ended\n">>, Output).

%% report Appendix E.18, §8.6: a program whose last act is `closeListener`
%% ends, its close a call on the listener that answers once the listener
%% has ended, and no deadlock is found. Written with the code, a regression
%% test; a close that waits on an accept the listener holds, and the
%% runtime's look during it, are ern_tcp_tests'
last_act_closes_the_listener_test() ->
    ?assertEqual({ok, <<>>}, ern_program:run(
        "export fn main() : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(listener) -> Tcp.closeListener(listener)\n"
        "  | Left(error) -> Io.println(Io.show(error))\n"
        "}\n")).

%% report Appendix E.18: over TLS from Ernest, `listenTls` and `connectTls`
%% answer the addresses `listen` and `connect` answer, which `accept`,
%% `port`, `read`, `write` and `close` take, each opened at its function's
%% site; a missing key answers `Left(Other(text))`, the file's name and
%% `no such file or directory`, `Io.errorText` of what `Fs` answers for the
%% path, and a `connectTls` where nothing listens `Left(Refused)`. Written
%% after the code, a regression test of the requests the module sends TCP's
%% process, the file named after the code too; the cases of the runtime's
%% own are ern_tcp_tests'
tcp_tls_test() ->
    #{dir := Dir, ca := Ca, server := {Certificate, Key}} = ern_tcp_tests:pki(),
    {ok, Output} = ern_program:run(
        ["fn site(p : Process) : String = match Process.status(p) {\n"
         "    Some(Process.Status(site = s, queued = _, activity = _)) -> s\n"
         "  | None -> \"none\"\n"
         "}\n"
         "fn echoed() : Either(Io.Error, #(Bytes, List(String))) = {\n"
         "    let certificate = Path(\"", Certificate, "\");\n"
         "    let listener <- Tcp.listenTls(\"127.0.0.1\", 0, certificate, Path(\"", Key, "\"));\n"
         "    let port <- Tcp.port(listener);\n"
         "    let _ = spawn(fn() = match Tcp.accept(listener, 5000) {\n"
         "        Right(accepted) -> {\n"
         "            let _ = Either.andThen(Tcp.read(accepted, 5000),\n"
         "                                   fn(bytes) = Tcp.write(accepted, bytes, 5000));\n"
         "            Tcp.close(accepted)\n"
         "        }\n"
         "      | Left(_) -> Unit\n"
         "    });\n"
         "    let check = Tcp.Verified(Path(\"", Ca, "\"));\n"
         "    let client <- Tcp.connectTls(\"localhost\", port, check, 5000);\n"
         "    let _ <- Tcp.write(client, String.toUtf8(\"ping\"), 5000);\n"
         "    let received <- Tcp.read(client, 5000);\n"
         "    let sites = List.map([Process.fromAddress(listener), Process.fromAddress(client)],"
         " site);\n"
         "    Tcp.close(client);\n"
         "    Tcp.closeListener(listener);\n"
         "    Right(#(received, sites))\n"
         "}\n"
         "fn refused(answer : Either(Io.Error, a)) : String = match answer {\n"
         "    Left(Io.Other(text)) -> text\n"
         "  | Left(error) -> Io.show(error)\n"
         "  | Right(_) -> \"right\"\n"
         "}\n"
         "export fn main() : Unit = {\n"
         "    Io.println(Io.show(echoed()));\n"
         "    let missing = Path(\"", filename:join(Dir, "missing.key"), "\");\n"
         "    let served = Path(\"", Certificate, "\");\n"
         "    Io.println(refused(Tcp.listenTls(\"127.0.0.1\", 0, served, missing)));\n"
         "    Io.println(refused(Tcp.connectTls(\"127.0.0.1\", 1, Tcp.Unverified, 1000)))\n"
         "}\n"]),
    ?assertEqual(iolist_to_binary(["Right(#(<<112, 105, 110, 103>>, [\"Tcp.listenTls\","
                                   " \"Tcp.connectTls\"]))\n",
                                   filename:join(Dir, "missing.key"),
                                   ": no such file or directory\nIo.Refused\n"]),
                 Output).

%% report Appendix E.18: a `connectTls` whose handshake the far end closes
%% before it is done answers `Left(Closed)`, whether it checks the far end's
%% certificate or not; the far end reads the client's first bytes and
%% closes. Written after the code, a regression test of the host's
%% `{error, closed}` passed through
connect_tls_closed_in_handshake_test() ->
    #{ca := Ca} = ern_tcp_tests:pki(),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, Port} = inet:port(Listen),
    Self = self(),
    _ = spawn(fun() -> Self ! {far_end, [read_and_closed(Listen), read_and_closed(Listen)]} end),
    {ok, Output} = ern_program:run(
        ["fn shown(answer : Either(Io.Error, Address(Tcp.SocketMsg))) : String = match answer {\n"
         "    Right(socket) -> {\n"
         "        Tcp.close(socket);\n"
         "        \"Right\"\n"
         "    }\n"
         "  | Left(error) -> Io.show(error)\n"
         "}\n"
         "export fn main() : Unit = {\n"
         "    let port = ", integer_to_list(Port), ";\n"
         "    let check = Tcp.Verified(Path(\"", Ca, "\"));\n"
         "    Io.println(shown(Tcp.connectTls(\"localhost\", port, check, 5000)));\n"
         "    Io.println(shown(Tcp.connectTls(\"localhost\", port, Tcp.Unverified, 5000)))\n"
         "}\n"]),
    Read = ern_waits:wait(far_end),
    gen_tcp:close(Listen),
    ?assertEqual(<<"Io.Closed\nIo.Closed\n">>, Output),
    ?assertEqual([read, read], Read).

%% The far end of one connection Listen accepts, which reads the client's
%% first bytes, its hello, and closes.
read_and_closed(Listen) ->
    {ok, Accepted} = gen_tcp:accept(Listen, 5000),
    {ok, _} = gen_tcp:recv(Accepted, 0, 5000),
    ok = gen_tcp:close(Accepted),
    read.

%% report Appendix E.18: `listen`, `listenTls`, `connect` and `connectTls`
%% read a host as `ipAddress` reads an address and look up any other text
%% as a name. A text `ipAddress` does not read and the host's own reader of
%% addresses takes for one answers `Left(Invalid)`, each form E.18 names:
%% fewer than four numbers, octal, hexadecimal, a leading zero, a sign and
%% a zone, and so does any other that holds `:` or `%`, a zone the host's
%% reader refuses and the system's resolver reads among them, or whose last
%% label, the last that is not empty of what its `.` separate, is digits
%% alone. So does an IPv6 address in `fe80::/10`, a link-local one,
%% `fe80::1` and `febf::1` at the two ends of the range, which each host
%% system refused in its own way, `connectTls` with `Left(Other(text))`.
%%
%% No request reaches TCP's process, so neither TLS form reads a
%% file, and a connect given no time answers `Left(Timeout)` first. An
%% address `ipAddress` reads, IPv4's and IPv6's, still listens and
%% connects, and `localhost` is looked up. A text no rule refuses goes
%% on to TCP's process, which reads the check's file before any lookup, so
%% no lookup is made, `fec0::1`, the address after the link-local ones,
%% among them. Written with the code, and the link-local addresses after it
tcp_host_read_as_ip_address_test() ->
    Forms = ["127.1", "0177.0.0.1", "0x7f.0.0.1", "2130706433", "127.0.0.010", "0", "+127.0.0.1",
             "127.0.0.+1", "fe80::1%eth0", "::1%1", "::ffff:127.0.0.1%1", "2001:db8::1%0",
             "1::2::3", "127.0.0.1%1", "a:b", "192.0.2.08", "999.1.1.1", "1.2.3.4.5",
             "127.0.0.1.", "example.1", "fe80::1", "febf::1"],
    Onward = ["127.0.0.1", "::1", "localhost", "1e3", "a.0x1", "example.com", ".", "", "fec0::1"],
    Texts = fun(Hosts) -> ["[\"", lists:join("\", \"", Hosts), "\"]"] end,
    ern_helpers:tmp(
      "ern_tcp_host_",
      fun(Dir) ->
          Missing = filename:join(Dir, "missing.pem"),
          {ok, Output} = ern_program:run(
              ["fn shown(answer : Either(Io.Error, a)) : String = match answer {\n"
               "    Right(_) -> \"Right\"\n"
               "  | Left(error) -> Io.show(error)\n"
               "}\n"
               "fn opened(host : String, port : Int, missing : Path) : String =\n"
               "    String.join([host, shown(Tcp.listen(host, 0)),\n"
               "                 shown(Tcp.listenTls(host, 0, missing, missing)),\n"
               "                 shown(Tcp.connect(host, port, 1000)),\n"
               "                 shown(Tcp.connectTls(host, port, Tcp.Verified(missing), 1000))],"
               " \" \")\n"
               "fn reached(host : String) : String = match Tcp.listen(host, 0) {\n"
               "    Right(listener) -> {\n"
               "        let connected = Either.andThen(Tcp.port(listener),\n"
               "                                       fn(port) = Tcp.connect(host, port, 1000));\n"
               "        let _ = Either.map(connected, Tcp.close);\n"
               "        Tcp.closeListener(listener);\n"
               "        host <> \" \" <> shown(connected)\n"
               "    }\n"
               "  | Left(error) -> host <> \" \" <> Io.show(error)\n"
               "}\n"
               "fn checked(host : String, port : Int, missing : Path) : String =\n"
               "    host <> \" \"\n"
               "        <> shown(Tcp.connectTls(host, port, Tcp.Verified(missing), 1000))\n"
               "export fn main() : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
               "    Right(listener) -> {\n"
               "        let port = Either.withDefault(Tcp.port(listener), 0);\n"
               "        let missing = Path(\"", Missing, "\");\n"
               "        List.forEach(", Texts(Forms), ",\n"
               "                     fn(host) = Io.println(opened(host, port, missing)));\n"
               "        Io.println(shown(Tcp.connect(\"127.1\", port, 0)) <> \" \"\n"
               "                   <> shown(Tcp.connectTls(\"127.1\", port, Tcp.Unverified, 0)));\n"
               "        List.forEach([\"127.0.0.1\", \"::1\", \"localhost\"],"
               " fn(host) = Io.println(reached(host)));\n"
               "        List.forEach(", Texts(Onward), ",\n"
               "                     fn(host) = Io.println(checked(host, port, missing)));\n"
               "        Tcp.closeListener(listener)\n"
               "    }\n"
               "  | Left(error) -> Io.println(Io.show(error))\n"
               "}\n"]),
          Invalid = " Io.Invalid Io.Invalid Io.Invalid Io.Invalid\n",
          ?assertEqual(iolist_to_binary([[[Form, Invalid] || Form <- Forms],
                                         "Io.Timeout Io.Timeout\n",
                                         "127.0.0.1 Right\n::1 Right\nlocalhost Right\n",
                                         [[Host, " Io.Other(\"", Missing,
                                           ": no such file or directory\")\n"]
                                          || Host <- Onward]]),
                       Output)
      end).

%% Appendix E.18, E.21, E.23: a listener, a socket and a running program are
%% processes of the program's: Process.live lists them, and Process.status
%% gives the function that opened each as its site. A regression test: the
%% runtime did not know them
opened_processes_are_live_test() ->
    {ok, Output} = ern_program:run(
        [
        "fn site(p : Process) : String = match Process.status(p) {\n"
        "    Some(Process.Status(site = s, queued = _, activity = _)) -> s\n"
        "  | None -> \"none\"\n"
        "}\n"
        "fn listed(p : Process) : Bool = List.any(Process.live(), fn(q) = q == p)\n"
        "export fn main() : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> match Tcp.port(l) {\n"
        "        Right(port) -> match Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "            Right(c) -> {\n"
        "                let pl = Process.fromAddress(l);\n"
        "                let pc = Process.fromAddress(c);\n"
        "                Io.println(Io.show(#(site(pl), site(pc), listed(pl), listed(pc))));\n"
        "                match Os.start(Os.command(\"cat\", [])) {\n"
        "                    Right(p) -> Io.println(site(Process.fromAddress(p)))\n"
        "                  | Left(e) -> Io.println(Io.show(e))\n"
        "                }\n"
        "            }\n"
        "          | Left(e) -> Io.println(Io.show(e))\n"
        "        }\n"
        "      | Left(e) -> Io.println(Io.show(e))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"]),
    ?assertEqual(<<"#(\"Tcp.listen\", \"Tcp.connect\", true, true)\nOs.start\n">>, Output).

%% Appendix E.18, report §6.9: an accepted socket's site is the function
%% that opened it, which Process.status gives: `Tcp.accept` for one a timed
%% accept answered, and `Tcp.acceptForever` for one an accept without a
%% time answered. Written with the site; a socket over TLS is not covered
accepted_sockets_sites_test() ->
    {ok, Output} = ern_program:run(
        [
        "fn site(p : Process) : String = match Process.status(p) {\n"
        "    Some(Process.Status(site = s, queued = _, activity = _)) -> s\n"
        "  | None -> \"none\"\n"
        "}\n"
        "fn accepted(l : Address(Tcp.ListenerMsg),\n"
        "            port : Int) : Either(Io.Error, #(String, String)) = {\n"
        "    let _ <- Tcp.connect(\"127.0.0.1\", port, 1000);\n"
        "    let timed <- Tcp.accept(l, 1000);\n"
        "    let _ <- Tcp.connect(\"127.0.0.1\", port, 1000);\n"
        "    let forever <- Tcp.acceptForever(l);\n"
        "    Right(#(site(Process.fromAddress(timed)), site(Process.fromAddress(forever))))\n"
        "}\n"
        "export fn main() : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> Io.println(Io.show(Either.andThen(Tcp.port(l), fn(p) = accepted(l, p))))\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"]),
    ?assertEqual(<<"Right(#(\"Tcp.accept\", \"Tcp.acceptForever\"))\n">>, Output).

%% Appendix E.21, report §8.4: `Process.status` answers `None` for a process
%% the runtime did not start, here the host's process that serves the
%% program's group as its leader, which foreign code gives as a `Process`
%% and as an `Address(Never)`. A regression test, written after the code;
%% such a process on another node is not covered
host_process_has_no_status_test() ->
    {ok, Output} = ern_program:run(
        "foreign fn leader() : Process = \"erlang:group_leader/0\"\n"
        "foreign fn leaderAddress() : Address(Never) = \"erlang:group_leader/0\"\n"
        "export fn main() : Unit = {\n"
        "    Io.println(Io.show(Process.status(leader())));\n"
        "    Io.println(Io.show(Process.status(Process.fromAddress(leaderAddress()))))\n"
        "}\n"),
    ?assertEqual(<<"None\nNone\n">>, Output).

%% Appendix E.21, E.18, E.23: `Process.owned` answers the listener, the
%% socket and the running program a process opened, told apart by their
%% sites, a socket given to another process no longer among them once it
%% has taken the gift, which a write after it orders; and none
%% once the process has ended, what it owned ending with it. A regression
%% test, written after the code; the tables and a proxy's process, which
%% the libraries make, are ern_shell_tests' owned_said_test_'s
owned_test() ->
    {ok, Output} = ern_program:run(
        [
        "type Msg = Opened(listener : Process, socket : Address(Tcp.SocketMsg)) | Ended(Down)\n"
        "fn sites(ps : List(Process)) : List(String) =\n"
        "    List.sort(List.filterMap(ps, fn(p) = Option.map(Process.status(p),"
        " fn(s) = s.site)))\n"
        "fn opener(main : Address(Msg)) : Unit receiving Unit =\n"
        "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> match Either.andThen(Tcp.port(l), fn(port) ="
        " Tcp.connect(\"127.0.0.1\", port, 1000)) {\n"
        "        Right(c) -> {\n"
        "            let _ = Os.start(Os.command(\"cat\", []));\n"
        "            send(main, Opened(listener = Process.fromAddress(l), socket = c));\n"
        "            receive { _ -> Unit }\n"
        "        }\n"
        "      | Left(_) -> Unit\n"
        "    }\n"
        "  | Left(_) -> Unit\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let main = self();\n"
        "    let o = spawn(fn() = opener(main));\n"
        "    let p = Process.fromAddress(o);\n"
        "    receive {\n"
        "        Opened(=listener, socket = c) -> {\n"
        "            Io.println(Io.show(sites(Process.owned(p))));\n"
        "            Tcp.give(c, Process.current());\n"
        "            let _ = Tcp.write(c, <<>>, 1000);\n"
        "            Io.println(Io.show(sites(Process.owned(p))));\n"
        "            monitor(p, Ended);\n"
        "            monitor(listener, Ended);\n"
        "            kill(Process.fromAddress(o));\n"
        "            receive { _ -> Unit };\n"
        "            receive { _ -> Unit };\n"
        "            Io.println(Io.show(#(Process.owned(p), Process.status(listener))))\n"
        "        }\n"
        "      | Ended(_) -> Unit\n"
        "    }\n"
        "}\n"]),
    ?assertEqual(<<"[\"Os.start\", \"Tcp.connect\", \"Tcp.listen\"]\n"
                   "[\"Os.start\", \"Tcp.listen\"]\n"
                   "#([], None)\n">>, Output).

%% Appendix E.21, report §6.9, §7.3: `Process.run` answers the value its
%% function returned, or the reason its process ended with before it
%% returned, a fault and a kill. The fault is the process's own, reported
%% under the site where `run` is written, as a spawn's is, and the
%% process's site is that one, where `run` is called and where it is named
%% as a value. A process its function spawns lives on; what it opens ends
%% with it, the listener's end found by its monitor. A regression test,
%% written after the code; a site passed in a session's input is
%% ern_shell_tests' run_site_test_'s
process_run_test() ->
    Self = self(),
    Faults = fun({'FaultReport', _, Site, Cause, _, _, _, _, _, _}, _) ->
                     Self ! {fault, Site, Cause}
             end,
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down)\n"
        "type Waits = Waits\n"
        "fn waits() : Unit receiving Waits = receive { Waits -> Unit }\n"
        "fn site() : Option(String) =\n"
        "    Option.map(Process.status(Process.current()), fn(status) = status.site)\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    Io.println(Io.show(Process.run(fn() = 6 * 7)));\n"
        "    Io.println(Io.show(Process.run(fn() : Int = fault(\"boom\"))));\n"
        "    Io.println(Io.show(Process.run(fn() = kill(Process.current()))));\n"
        "    Io.println(Io.show(Process.run(site)));\n"
        "    Io.println(Io.show(List.map([site], Process.run)));\n"
        "    match Process.run(fn() = Process.fromAddress(spawn(waits))) {\n"
        "        Right(spawned) -> {\n"
        "            Io.println(Io.show(Option.isSome(Process.status(spawned))));\n"
        "            kill(spawned)\n"
        "        }\n"
        "      | Left(reason) -> Io.println(Io.show(reason))\n"
        "    };\n"
        "    match Process.run(fn() = Tcp.listen(\"127.0.0.1\", 0)) {\n"
        "        Right(Right(listener)) -> {\n"
        "            monitor(Process.fromAddress(listener), Ended);\n"
        "            receive { Ended(_) -> Io.println(\"ended\") }\n"
        "        }\n"
        "      | _ -> Io.println(\"no listener\")\n"
        "    }\n"
        "}\n",
        #{faults => Faults, stderr => fun(_) -> ok end}),
    ?assertEqual(<<"Right(42)\n"
                   "Left(Fault(\"boom\"))\n"
                   "Left(Killed)\n"
                   "Right(Some(\"M.main:10\"))\n"
                   "[Right(Some(\"M.main:11\"))]\n"
                   "true\n"
                   "ended\n">>, Output),
    ?assertEqual([{<<"M.main:8">>, <<"boom">>}],
                 [receive {fault, Site, Cause} -> {Site, Cause} after 0 -> none end]).

%% Appendix E.21, E.24, report §6.3: `Process.run` answers
%% `Left(Fault(cause))` where a fault stood in the process's mailbox as `f`
%% returned, the value `f` returned dropped, and `Test.faults` reads that
%% answer as the fault asked for. The fault is one in an adapted address's
%% function (§6.5), applied in the sender, which stands in `f`'s process's
%% mailbox once its `send` returns
process_run_standing_fault_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Go\n"
        "fn work() : Int receiving Msg = {\n"
        "    send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1);\n"
        "    42\n"
        "}\n"
        "export fn main() : Unit = {\n"
        "    Io.println(Io.show(Process.run(work)));\n"
        "    Io.println(Io.show(Test.faults(work, \"standing\")))\n"
        "}\n",
        #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"Left(Fault(\"standing\"))\nTest.Passed\n">>, Output).

%% Appendix E.21, report §6.9: the process `Process.run` started is killed
%% where its caller ends while it waits, and where its caller restarts,
%% here at its sibling's fault under OneForAll (Appendix E.22), which a
%% plain monitor is not told of; `Process.owned` does not list it among the
%% caller's. A regression test, written after the code
process_run_caller_ends_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Started(Process) | Ended(Down)\n"
        "type ChildMsg = Go(Address(Msg)) | Boom\n"
        "type Waits = Waits\n"
        "let sup : Address(Supervisor.GroupMsg) = spawn(Supervisor.group(Supervisor.OneForAll,\n"
        "    RestartLimit(restarts = 3, within = 5000)))\n"
        "let a : Address(ChildMsg) = spawn(Supervisor.child(sup, runs))\n"
        "let b : Address(ChildMsg) = spawn(Supervisor.child(sup, runs))\n"
        "fn waits() : Unit receiving Waits = receive { Waits -> Unit }\n"
        "fn started(main : Address(Msg)) : Unit receiving Waits = {\n"
        "    send(main, Started(Process.current()));\n"
        "    waits()\n"
        "}\n"
        "fn runs() : Unit receiving ChildMsg = receive {\n"
        "    Go(main) -> {\n"
        "        let _ = Process.run(fn() = started(main));\n"
        "        Unit\n"
        "    }\n"
        "  | Boom -> fault(\"boom\")\n"
        "}\n"
        "fn ended(worker : Process) : Unit receiving Msg = {\n"
        "    monitor(worker, Ended);\n"
        "    receive { Ended(down) -> Io.println(Io.show(down.reason)) | Started(_) -> Unit }\n"
        "}\n"
        "fn worker() : Process receiving Msg =\n"
        "    receive { Started(process) -> process | Ended(_) -> worker() }\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let main = self();\n"
        "    let caller = spawn(fn() = {\n"
        "        let _ = Process.run(fn() = started(main));\n"
        "        Unit\n"
        "    });\n"
        "    let killed = worker();\n"
        "    Io.println(Io.show(Process.owned(Process.fromAddress(caller))));\n"
        "    kill(Process.fromAddress(caller));\n"
        "    ended(killed);\n"
        "    send(a, Go(main));\n"
        "    let restarted = worker();\n"
        "    send(b, Boom);\n"
        "    ended(restarted)\n"
        "}\n",
        #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"[]\nKilled\nKilled\n">>, Output).

%% Appendix E.21, report §6.9, §7.3: `Process.runEach` answers what each
%% process ended with, as `Process.run` answers it, in the order of the
%% list: a value, a fault and a kill. The fault is the runner's own,
%% reported under the site where `runEach` is written, its trace holding
%% the library's frame beneath the function's, and each runner's site is
%% that one, where `runEach` is called and where it is named as a value.
%% The empty list answers `[]`
process_run_each_test() ->
    Self = self(),
    Faults = fun({'FaultReport', _, Site, Cause, _, Trace, _, _, _, _}, _) ->
                     Frames = binary:split(Trace, <<"\n">>, [global, trim_all]),
                     Self ! {fault, Site, Cause, lists:last(Frames)}
             end,
    {ok, Output} = ern_program:run(['M'],
        "fn worked(n : Int) : Int =\n"
        "    if n == 0 then fault(\"boom\")\n"
        "    else if n < 0 then { kill(Process.current()); n }\n"
        "    else n\n"
        "fn site(n : Int) : String =\n"
        "    \"\\{n} \" <> Option.withDefault(Option.map(Process.status(Process.current()),\n"
        "                                                fn(status) = status.site), \"\")\n"
        "export fn main() : Unit = {\n"
        "    Io.println(Io.show(Process.runEach([1, 0, -1, 2], worked)));\n"
        "    Io.println(Io.show(Process.runEach([], worked)));\n"
        "    Io.println(Io.show(Process.runEach([1, 2], site)));\n"
        "    let each = Process.runEach;\n"
        "    Io.println(Io.show(each([3], site)))\n"
        "}\n",
        #{faults => Faults, stderr => fun(_) -> ok end}),
    ?assertEqual(<<"[Right(1), Left(Fault(\"boom\")), Left(Killed), Right(2)]\n"
                   "[]\n"
                   "[Right(\"1 M.main:11\"), Right(\"2 M.main:11\")]\n"
                   "[Right(\"3 M.main:12\")]\n">>, Output),
    ?assertMatch([{<<"M.main:9">>, <<"boom">>, <<"Process.runEach:", _/binary>>}],
                 [receive {fault, Site, Cause, Outermost} -> {Site, Cause, Outermost}
                  after 0 -> none
                  end]).

%% Appendix E.21: `Process.runEach([], f)` starts no process, the library's
%% own among them, and answers `[]`, where one element has the caller ask
%% the reaper for the library's process, which starts the runner. The
%% caller's sends are traced, a spawn being an ask of the reaper's
process_run_each_empty_starts_none_test() ->
    RunEach = ern_named:function('ern@process', runEach),
    ?assertEqual({[], 0},
                 spawns_traced(fun() -> RunEach([], fun(_) -> 0 end, <<"M.main:1">>) end)),
    ?assertEqual({[{'Right', 1}], 1},
                 spawns_traced(fun() -> RunEach([1], fun(N) -> N end, <<"M.main:1">>) end)).

%% What Run answered as a program's main and the spawns its process asked
%% the reaper for (ern_rt:spawn_with_monitors/4), every trace message of
%% the run delivered before the answer was sent.
spawns_traced(Run) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               erlang:trace(self(), true, [send, {tracer, Self}]),
               Answer = Run(),
               erlang:trace(self(), false, [send]),
               Delivered = erlang:trace_delivered(self()),
               receive {trace_delivered, _, Delivered} -> ok end,
               Self ! {ran, Answer}
           end, <<"main">>, ern_helpers:quiet()),
    receive
        {ran, Answer} -> {Answer, spawns_counted(0)}
    after 5000 -> error(no_run)
    end.

spawns_counted(Count) ->
    receive
        {trace, _, send, Message, _} when element(1, Message) =:= spawn ->
            spawns_counted(Count + 1);
        {trace, _, send, _, _} ->
            spawns_counted(Count)
    after 0 -> Count
    end.

%% Appendix E.21: the processes `Process.runEach` starts all run at once:
%% each waits until every one has told the hub it runs, so runners run one
%% after another would wait for ever, and the run would end in a deadlock
%% (report §8.6)
process_run_each_at_once_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type HubMsg = Arrived(Address(RunnerMsg))\n"
        "type RunnerMsg = Go\n"
        "fn hub(waiting : Int, arrived : List(Address(RunnerMsg))) : Unit receiving HubMsg =\n"
        "    if waiting == 0 then\n"
        "        List.forEach(arrived, fn(runner) = send(runner, Go))\n"
        "    else receive { Arrived(runner) -> hub(waiting - 1, runner :: arrived) }\n"
        "export fn main() : Unit = {\n"
        "    let hub = spawn(fn() = hub(3, []));\n"
        "    Io.println(Io.show(Process.runEach([1, 2, 3], fn(n) = {\n"
        "        send(hub, Arrived(self()));\n"
        "        receive { Go -> n }\n"
        "    })))\n"
        "}\n",
        #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"[Right(1), Right(2), Right(3)]\n">>, Output).

%% Appendix E.21, report §6.9: the processes `Process.runEach` started are
%% killed where its caller ends while it waits, and where its caller
%% restarts, here at its sibling's fault under OneForAll (Appendix E.22);
%% `Process.owned` does not list them among the caller's. Each runner's
%% `Down` names the site where `runEach` is written. The caller waits on
%% the library's process beside the runners, its callee with no limit,
%% whose site is in `runEach`'s body and which `Process.live` lists
process_run_each_caller_ends_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Started(Process) | Ended(Down)\n"
        "type ChildMsg = Go(Address(Msg)) | Boom\n"
        "type Waits = Waits\n"
        "let sup : Address(Supervisor.GroupMsg) = spawn(Supervisor.group(Supervisor.OneForAll,\n"
        "    RestartLimit(restarts = 3, within = 5000)))\n"
        "let a : Address(ChildMsg) = spawn(Supervisor.child(sup, runs))\n"
        "let b : Address(ChildMsg) = spawn(Supervisor.child(sup, runs))\n"
        "fn started(main : Address(Msg)) : Unit receiving Waits = {\n"
        "    send(main, Started(Process.current()));\n"
        "    receive { Waits -> Unit }\n"
        "}\n"
        "fn runs() : Unit receiving ChildMsg = receive {\n"
        "    Go(main) -> {\n"
        "        let _ = Process.runEach([1, 2], fn(_) = started(main));\n"
        "        Unit\n"
        "    }\n"
        "  | Boom -> fault(\"boom\")\n"
        "}\n"
        "fn ended(workers : List(Process)) : Unit receiving Msg = {\n"
        "    List.forEach(workers, fn(worker) = monitor(worker, Ended));\n"
        "    List.forEach(workers, fn(_) = receive {\n"
        "        Ended(down) -> Io.println(\"\\{down.site} \" <> Io.show(down.reason))\n"
        "    })\n"
        "}\n"
        "fn workers(count : Int) : List(Process) receiving Msg =\n"
        "    if count == 0 then [] else receive {\n"
        "        Started(process) -> process :: workers(count - 1)\n"
        "      | Ended(_) -> workers(count)\n"
        "    }\n"
        "fn judge(caller : Process) : String =\n"
        "    match Option.map(Process.status(caller), fn(status) = status.activity) {\n"
        "        Some(Process.Calling(callee = Some(callee), limited = false)) -> {\n"
        "            let listed = List.contains(Process.live(), callee);\n"
        "            match Process.status(callee) {\n"
        "                Some(status) ->\n"
        "                    Io.show(#(String.startsWith(status.site, \"Process.runEach:\"),"
        " listed))\n"
        "              | None -> \"the judge has ended\"\n"
        "            }\n"
        "        }\n"
        "      | activity -> Io.show(activity)\n"
        "    }\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let main = self();\n"
        "    let caller = spawn(fn() = {\n"
        "        let _ = Process.runEach([1, 2], fn(_) = started(main));\n"
        "        Unit\n"
        "    });\n"
        "    let killed = workers(2);\n"
        "    Io.println(judge(Process.fromAddress(caller)));\n"
        "    Io.println(Io.show(Process.owned(Process.fromAddress(caller))));\n"
        "    kill(Process.fromAddress(caller));\n"
        "    ended(killed);\n"
        "    send(a, Go(main));\n"
        "    let restarted = workers(2);\n"
        "    send(b, Boom);\n"
        "    ended(restarted)\n"
        "}\n",
        #{stderr => fun(_) -> ok end}),
    ?assertEqual(<<"#(true, true)\n"
                   "[]\n"
                   "M.main:45 Killed\n"
                   "M.main:45 Killed\n"
                   "M.runs:14 Killed\n"
                   "M.runs:14 Killed\n">>, Output).

%% Appendix E.18: a write answers Right(Unit) once the socket has taken the
%% bytes, and Left(Closed) once the connection has closed; the far end's
%% close is learned here by a read, so that the answer does not depend on
%% when the host reports it
tcp_write_answers_closed_test() ->
    {ok, Output} = ern_program:run(
        [
        "export fn main() : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> match Tcp.port(l) {\n"
        "        Right(port) -> {\n"
        "            let _ = spawn(fn() = match Tcp.accept(l, 5000) {\n"
        "                Right(s) -> {\n"
        "                    let _ = Tcp.read(s, 5000);\n"
        "                    Tcp.close(s)\n"
        "                }\n"
        "              | Left(_) -> Unit\n"
        "            });\n"
        "            match Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "                Right(c) -> {\n"
        "                    let taken = Tcp.write(c, <<1>>, 5000);\n"
        "                    let ended = Tcp.read(c, 5000);\n"
        "                    Io.println(Io.show(#(taken, ended, Tcp.write(c, <<2>>, 5000))))\n"
        "                }\n"
        "              | Left(e) -> Io.println(Io.show(e))\n"
        "            }\n"
        "        }\n"
        "      | Left(e) -> Io.println(Io.show(e))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"]),
    ?assertEqual(<<"#(Right(Unit), Left(Io.Closed), Left(Io.Closed))\n">>, Output).

%%
%% Report §12.1, Appendix E.18, E.23: a write returns once its stream has
%% taken the bytes, and waits while the stream is behind. Regression
%% tests, written after the code: each write returned at once, and what the
%% reader had not taken was held in the node.
%%

%% A writer of four megabytes, and whether it has finished while nothing
%% reads, then after everything is read. An absence: the same writes, read
%% as they come, are timed first, and the writer read by no one is looked
%% at once twice that time, rounded up to the millisecond, has passed.
paced(Setup) ->
    ern_program:run(
        ["type Msg = Done | Gone(Down)\n",
         Setup,
         "fn chunk() : Bytes = String.toUtf8(String.repeat(\"x\", 65536))\n"
         "fn writes(write : (Bytes) -> Either(Io.Error, Unit), n : Int) : Unit =\n"
         "    if n == 0 then Unit else { let _ = write(chunk()); writes(write, n - 1) }\n"
         "fn done() : Bool receiving Msg =\n"
         "    receive { Done -> true | after 0 -> false }\n"]).

%% Appendix E.23: a program that stops reading its input, since no one
%% reads its output, holds its writer, and a write after its exit answers
%% Left(Closed)
os_write_waits_test() ->
    {ok, Output} = paced(
        "fn drain(p : Address(Os.ProgramMsg), n : Int) : Int = match Os.read(p, 5000) {\n"
        "    Right(Os.Stdout(b)) -> drain(p, n + Bytes.size(b))\n"
        "  | _ -> n\n"
        "}\n"
        "fn written() : Address(Os.ProgramMsg) receiving Msg =\n"
        "    match Os.start(Os.command(\"cat\", [])) {\n"
        "        Right(p) -> {\n"
        "            let me = self();\n"
        "            let _ = spawn(fn() = {\n"
        "                writes(fn(b) = Os.write(p, b, 30000), 64);\n"
        "                Os.closeInput(p);\n"
        "                send(me, Done)\n"
        "            });\n"
        "            p\n"
        "        }\n"
        "      | Left(e) -> fault(Io.show(e))\n"
        "    }\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let before = Clock.monotonic();\n"
        "    let _ = drain(written(), 0);\n"
        "    receive { Done -> Unit };\n"
        "    let took = Clock.monotonic() - before;\n"
        "    let p = written();\n"
        "    Clock.sleep(2 * (took + 1));\n"
        "    let early = done();\n"
        "    let n = drain(p, 0);\n"
        "    receive { Done -> Unit };\n"
        "    Io.println(Io.show(#(early, n)));\n"
        "    Io.println(Io.show(Os.write(p, <<1>>, 5000)))\n"
        "}\n"),
    ?assertEqual(<<"#(false, 4194304)\nLeft(Io.Closed)\n">>, Output).

%% Appendix E.18: a socket whose far end does not read holds its writer,
%% and a write to a socket that has been closed answers `Left(Closed)`
tcp_write_waits_test() ->
    {ok, Output} = paced(
        "fn drain(s : Address(Tcp.SocketMsg), n : Int) : Int =\n"
        "    if n >= 4194304 then n\n"
        "    else match Tcp.read(s, 5000) {\n"
        "        Right(b) -> drain(s, n + Bytes.size(b))\n"
        "      | Left(_) -> n\n"
        "    }\n"
        "fn written(l : Address(Tcp.ListenerMsg),\n"
        "           port : Int) : Address(Tcp.SocketMsg) receiving Msg = {\n"
        "    let me = self();\n"
        "    let _ = spawn(fn() = match\n"
        "        Tcp.connect(\"127.0.0.1\", port, 1000) {\n"
        "        Right(c) -> {\n"
        "            writes(fn(b) = Tcp.write(c, b, 30000), 64);\n"
        "            send(me, Done)\n"
        "        }\n"
        "      | Left(_) -> Unit\n"
        "    });\n"
        "    match Tcp.accept(l, 5000) {\n"
        "        Right(s) -> s\n"
        "      | Left(e) -> fault(Io.show(e))\n"
        "    }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> match Tcp.port(l) {\n"
        "        Right(port) -> {\n"
        "            let before = Clock.monotonic();\n"
        "            let timed = written(l, port);\n"
        "            let _ = drain(timed, 0);\n"
        "            receive { Done -> Unit };\n"
        "            let took = Clock.monotonic() - before;\n"
        "            Tcp.close(timed);\n"
        "            let s = written(l, port);\n"
        "            Clock.sleep(2 * (took + 1));\n"
        "            let early = done();\n"
        "            let n = drain(s, 0);\n"
        "            receive { Done -> Unit };\n"
        "            // the socket's process ends as it closes\n"
        "            monitor(Process.fromAddress(s), Gone);\n"
        "            Tcp.close(s);\n"
        "            receive { Gone(_) -> Unit };\n"
        "            Io.println(Io.show(#(early, n)));\n"
        "            Io.println(Io.show(Tcp.write(s, <<1>>, 5000)))\n"
        "        }\n"
        "      | Left(e) -> Io.println(Io.show(e))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"),
    ?assertEqual(<<"#(false, 4194304)\nLeft(Io.Closed)\n">>, Output).

%% Appendix E.18, E.23, E.0 shape rule 8: a request given no time answers
%% `Left(Timeout)` before any other answer, on a process that has ended as
%% well: a read and a write on a closed socket, an accept on a closed
%% listener, and a read and a write on a killed program, each run by
%% `Process.run`, which would answer a fault. A regression test of the
%% rule, before which each faulted with `callee had ended`, as
%% `Address.callForever` does on an ended process (§6.6); a socket or a
%% listener over TLS and a program of `Os.startTerminal` are not covered
ended_given_no_time_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Gone = Gone(Down)\n"
        "fn ended(p : Process) : Unit receiving Gone = {\n"
        "    monitor(p, Gone);\n"
        "    receive { Gone(_) -> Unit }\n"
        "}\n"
        "fn sockets() : Unit receiving Gone = match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "    Right(l) -> match Either.andThen(Tcp.port(l), fn(port) ="
        " Tcp.connect(\"127.0.0.1\", port, 5000)) {\n"
        "        Right(c) -> {\n"
        "            Tcp.close(c);\n"
        "            ended(Process.fromAddress(c));\n"
        "            Io.println(Io.show(Process.run(fn() = Tcp.read(c, 0))));\n"
        "            Io.println(Io.show(Process.run(fn() = Tcp.write(c, <<1>>, 0))));\n"
        "            Tcp.closeListener(l);\n"
        "            ended(Process.fromAddress(l));\n"
        "            Io.println(Io.show(Process.run(fn() = Tcp.accept(l, 0))))\n"
        "        }\n"
        "      | Left(e) -> Io.println(Io.show(e))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"
        "fn program() : Unit receiving Gone = match Os.start(Os.command(\"cat\", [])) {\n"
        "    Right(p) -> {\n"
        "        kill(Process.fromAddress(p));\n"
        "        ended(Process.fromAddress(p));\n"
        "        Io.println(Io.show(Process.run(fn() = Os.read(p, 0))));\n"
        "        Io.println(Io.show(Process.run(fn() = Os.write(p, <<1>>, 0))))\n"
        "    }\n"
        "  | Left(e) -> Io.println(Io.show(e))\n"
        "}\n"
        "export fn main() : Unit receiving Gone = {\n"
        "    sockets();\n"
        "    program()\n"
        "}\n",
        #{stderr => fun(_) -> ok end}),
    ?assertEqual(binary:copy(<<"Right(Left(Io.Timeout))\n">>, 5), Output).
