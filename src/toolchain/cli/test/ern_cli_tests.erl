%% The command line, report §11: every job of `ern`, build, doc, format,
%% run, test, shell and config, run in this node as the launcher runs it,
%% with what each refuses, writes and reports.
-module(ern_cli_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%%
%% Helpers: a fresh directory per test, sources written into it, and a job
%% run in this node with what it wrote captured
%%

%% Unique to this host and this run, under the run's own directory, which
%% `make` removes when the run ends (RUN_UNIT_TESTS), or the host's for a run
%% of a test by itself.
tmp() ->
    ern_helpers:tmp("ern_cli_").

write(Dir, Relative, Text) ->
    ern_helpers:write(Dir, Relative, Text).

hello() ->
    "export fn main() : Unit = Io.println(\"hello, world\")\n".

%% The two-module program of the guide, as sources.
pair(Dir) ->
    write(Dir, "src/net/http.ern",
          "export type Request = Request(method : String, path : String)\n"
          "export fn parse(s : String) : Option(Request) =\n"
          "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\")) else None\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = match Net.Http.parse(\"GET /\") {\n"
          "    Some(Net.Http.Request(method = m, path = p)) -> Io.println(m <> \" \" <> p)\n"
          "  | None -> Io.println(\"bad request\")\n"
          "}\n"),
    Dir.

%% A job run in this node as the launcher runs it, its error device
%% standard error or ErrorDevice, with the directories it added to the
%% host's code path taken off after: a run's and a test's load path stays
%% on it (ern_cli's host_path/1), where a later test's job would find a
%% module by a directory this one named. They are taken off one by one,
%% since the host refuses a whole path that holds a directory gone since.
ern(Args) ->
    ern(Args, standard_error).

ern(Args, ErrorDevice) ->
    Path = code:get_path(),
    try
        ern_cli:ern(Args, ErrorDevice)
    after
        [code:del_path(Added) || Added <- code:get_path() -- Path]
    end.

%% The jobs of `ern`, in the order its help names them.
jobs() ->
    ["build", "doc", "format", "run", "test", "shell", "config", "reload", "stop", "unpack"].

%% A job run with the captured output as its error device, so a test
%% reads what the user sees on standard error.
ern_err(Args) -> ern(Args, group_leader()).
build_err(Args) -> ern_err(["build" | Args]).

%% A job's status and what it wrote on standard output and standard error,
%% as EUnit captured them after what the test captured before.
said(Args) ->
    Before = captured(),
    Status = ern_err(Args),
    After = captured(),
    {Status, binary:part(After, byte_size(Before), byte_size(After) - byte_size(Before))}.

%% A job's arguments, its status, and where what it said, as said/1 gives
%% it, holds Text, as binary:match/2 answers, so that a check names the job.
said_holding(Args, Text) ->
    {Status, Said} = said(Args),
    {Args, Status, binary:match(Said, Text)}.

%% What a job said and its status where it refused its command line with
%% the one line Line.
refusal(Job, Line) ->
    {1, iolist_to_binary(["ern ", Job, ": ", Line, "\n"])}.

%% Where what EUnit captured of the test's output holds Text, as
%% binary:match/2 answers.
said_text(Text) ->
    binary:match(captured(), Text).

%% What EUnit captured of the test's output (ern_helpers:captured_output/0).
captured() ->
    ern_helpers:captured_output().

%% A job run with its standard error captured apart from its standard
%% output, which EUnit captures: what it wrote there, and its status.
standard_error_of(Args) ->
    Device = ern_helpers:device(),
    Status = ern(Args, Device),
    {unicode:characters_to_list(ern_helpers:device_bytes(Device)), Status}.

%% A job's status, what it wrote on standard output after what the test
%% captured before, and what it wrote on standard error.
streams_of(Args) ->
    Before = captured(),
    {Errors, Status} = standard_error_of(Args),
    After = captured(),
    {Status, binary:part(After, byte_size(Before), byte_size(After) - byte_size(Before)),
     unicode:characters_to_binary(Errors)}.

%% Lines as a stream holds them, each ended.
lines(Lines) ->
    lists:append([Line ++ "\n" || Line <- Lines]).

%% Run Run with Dir the working directory, which is put back after.
in_directory(Dir, Run) ->
    {ok, Cwd} = file:get_cwd(),
    ok = file:set_cwd(Dir),
    try Run() after file:set_cwd(Cwd) end.

%% Run Run with TMPDIR, the directory for temporary files, naming
%% Temporary, and TMPDIR put back after as it was.
with_temporary(Temporary, Run) ->
    Given = os:getenv("TMPDIR"),
    true = os:putenv("TMPDIR", Temporary),
    try
        Run()
    after
        case Given of
            false -> os:unsetenv("TMPDIR");
            _ -> os:putenv("TMPDIR", Given)
        end
    end.

%%
%% Every job, report §11: what each reads, writes and refuses
%%

%% report §11.6: ern format lays out a module in place, every module under
%% a directory, and with --check says each one not laid out, changing
%% none, the status 1; a module that does not parse is left as it is, its
%% diagnostic written. Regression test; the layout is ern_format_tests'.
format_lays_out_in_place_test() ->
    Dir = tmp(),
    Loose = write(Dir, "loose.ern", "fn f(x) = x+1\n"),
    Neat = write(Dir, "neat.ern", "fn g(y) =\n    y\n"),
    ?assertEqual({1, not_in_layout(Loose)}, said(["format", "--check", Dir])),
    ?assertEqual({ok, <<"fn f(x) = x+1\n">>}, file:read_file(Loose)),
    ?assertEqual(0, ern_err(["format", "--check", Neat])),
    ?assertEqual(0, ern_err(["format", Loose, Neat])),
    ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>}, file:read_file(Loose)),
    ?assertEqual({ok, <<"fn g(y) =\n    y\n">>}, file:read_file(Neat)),
    Broken = write(Dir, "broken.ern", "fn h( = 1\n"),
    ?assertEqual(1, ern_err(["format", Broken])),
    ?assertEqual({ok, <<"fn h( = 1\n">>}, file:read_file(Broken)),
    ?assertMatch({_, _}, said_text(<<"broken.ern:1:">>)),
    ?assertEqual(1, ern_err(["format"])).

%% report §11.6: --check says a module whose clauses start their bodies in
%% two places, as the layout before the clauses of a construct were laid
%% out alike had them, and ern format lays every body of the construct on
%% the line after its arrow, a block's brace kept on its own
format_check_clauses_test() ->
    Dir = tmp(),
    Before = "fn f(x) =\n    match x {\n        Some(y) -> {\n            let z = y;\n"
             "            z\n        }\n      | None -> 0\n    }\n",
    Module = write(Dir, "clauses.ern", Before),
    ?assertEqual({1, not_in_layout(Module)}, said(["format", "--check", Module])),
    ?assertEqual({ok, list_to_binary(Before)}, file:read_file(Module)),
    ?assertEqual(0, ern_err(["format", Module])),
    ?assertEqual({ok, <<"fn f(x) =\n    match x {\n        Some(y) -> {\n            let z = y;\n"
                        "            z\n        }\n      | None ->\n            0\n    }\n">>},
                 file:read_file(Module)),
    ?assertEqual(0, ern_err(["format", "--check", Module])).

%% report §11.6: --check says a module that holds a field given or matched
%% by its own name alone, which is not in the layout, and ern format writes
%% the field as a pun
format_check_pun_test() ->
    Dir = tmp(),
    Before = "fn f(seen) =\n    Snapshot(seen = seen)\n",
    Module = write(Dir, "pun.ern", Before),
    ?assertEqual({1, not_in_layout(Module)}, said(["format", "--check", Module])),
    ?assertEqual({ok, list_to_binary(Before)}, file:read_file(Module)),
    ?assertEqual(0, ern_err(["format", Module])),
    ?assertEqual({ok, <<"fn f(seen) =\n    Snapshot(=seen)\n">>}, file:read_file(Module)),
    ?assertEqual(0, ern_err(["format", "--check", Module])).

%% report §11.6: a module already in the layout is not written back, named
%% alone or under a directory: its file is the one it was, so that a
%% layout of every source writes none it leaves as it was. A regression
%% test, written after the code; a module that does not parse, which is
%% left as it is, is format_lays_out_in_place_test's
format_leaves_a_module_in_the_layout_test() ->
    Dir = tmp(),
    Neat = write(Dir, "neat.ern", "fn g(y) =\n    y\n"),
    {ok, #file_info{inode = Inode}} = file:read_file_info(Neat),
    ?assertEqual(0, ern_err(["format", Neat])),
    ?assertEqual(0, ern_err(["format", Dir])),
    ?assertMatch({ok, #file_info{inode = Inode}}, file:read_file_info(Neat)),
    ?assertEqual({ok, <<"fn g(y) =\n    y\n">>}, file:read_file(Neat)).

%% report §11.6: `--verbose` writes on standard error a line for each
%% module written back, its path as a diagnostic names it, and none for
%% one already in the layout; without it the job says nothing. Written
%% before the code, which took no `--verbose`
format_verbose_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/neat.ern", "fn g(y) =\n    y\n"),
        write(".", "src/x.ern", "fn f(x)=x\n"),
        ?assertEqual({0, <<"formatted src/x.ern\n">>}, said(["format", "--verbose", "src"])),
        write(".", "src/x.ern", "fn f(x)=x\n"),
        ?assertEqual({0, <<>>}, said(["format", "src"])),
        ?assertEqual({ok, <<"fn f(x) =\n    x\n">>}, file:read_file("src/x.ern"))
    end).

%% report §11.6: a directory named under which no `.ern` stands is said on
%% standard error, with `--check` or without and with `--verbose` or
%% without, the directory written as a build writes it (§11.1), and fails
%% nothing: the job goes on with the other paths named, whose status is
%% the job's. A regression test: each said nothing, so that a check of a
%% wrong directory passed
format_no_source_test() ->
    in_directory(tmp(), fun() ->
        ok = filelib:ensure_path("empty"),
        write(".", "notes/a.txt", "a\n"),
        write(".", "src/x.ern", "fn f(x)=x\n"),
        Line = <<"ern format: empty holds no .ern\n">>,
        ?assertEqual({0, Line}, said(["format", "empty"])),
        ?assertEqual({0, Line}, said(["format", "--check", "empty"])),
        ?assertEqual({0, <<"ern format: notes holds no .ern\n">>},
                     said(["format", "--check", "--verbose", "notes"])),
        ?assertEqual({1, <<Line/binary, (not_in_layout("src/x.ern"))/binary>>},
                     said(["format", "--check", "empty", "src"])),
        ?assertEqual({ok, <<"fn f(x)=x\n">>}, file:read_file("src/x.ern")),
        Outside = filename:absname("empty"),
        in_directory(tmp(), fun() ->
            ?assertEqual({0, list_to_binary(["ern format: ", Outside, " holds no .ern\n"])},
                         said(["format", Outside]))
        end),
        ?assertEqual({0, <<Line/binary, "formatted src/x.ern\n">>},
                     said(["format", "--verbose", "src", "empty"])),
        ?assertEqual({ok, <<"fn f(x) =\n    x\n">>}, file:read_file("src/x.ern"))
    end).

%% report §11.6: a directory named is no source root, so a module under it
%% whose name would take a prelude namespace from there is laid out as any
%% other, and a path component that breaks the shape is still refused. A
%% regression test: `util/list.ern` named as `util` was refused as taking
%% the prelude namespace List
format_directory_is_no_root_test() ->
    Dir = tmp(),
    List = write(Dir, "util/list.ern", "fn f(x) = x+1\n"),
    ?assertEqual(0, ern_err(["format", Dir ++ "/util"])),
    ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>}, file:read_file(List)),
    write(Dir, "util/Bad/x.ern", "fn f(x) = x\n"),
    ?assertEqual(1, ern_err(["format", Dir ++ "/util"])),
    ?assertMatch({_, _}, said_text(<<"path component `Bad` must be lowercase">>)).

%% report §11.6: ern format keeps a doc block that leads a type's one
%% alternative on its own line, and the alternative under it
format_keeps_a_led_alternative_test() ->
    Dir = tmp(),
    Source = "type T =\n    /// The one.\n    A(x : Int)\n",
    Module = write(Dir, "t.ern", Source),
    ?assertEqual(0, ern_err(["format", "--check", Module])),
    Loose = write(Dir, "u.ern", "type T =\n/// The one.\nA(x : Int)\n"),
    ?assertEqual(0, ern_err(["format", Loose])),
    ?assertEqual({ok, list_to_binary(Source)}, file:read_file(Loose)).

%% The line `ern format --check` says of the module at Path, not in the
%% layout, where Path is a word a shell reads as it is written.
not_in_layout(Path) ->
    list_to_binary(["ern format: ", Path, ": not in the layout; ern format ", Path,
                    " lays it out\n"]).

%% report §11.6, §11.7: `--check` writes nothing to standard output, and
%% says each module not in the layout on standard error, a line each, with
%% the command that lays it out: the path as §11.5 writes one, and in the
%% command as §11.7 writes a path a help writes into a command, between
%% single quotes where it holds a space or a quote, and with `./` before
%% it where it begins with `-`. Written before the code, which wrote the
%% path alone on standard output
format_check_says_why_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/main.ern", "fn f(x) = x+1\n"),
        write(".", "src/neat.ern", "fn g(y) =\n    y\n"),
        write(".", "my dir/x.ern", "fn f(x) = x+1\n"),
        write(".", "it's/x.ern", "fn f(x) = x+1\n"),
        write(".", "-w/x.ern", "fn f(x) = x+1\n"),
        ?assertEqual({1, <<>>, <<"ern format: src/main.ern: not in the layout; ern format"
                                 " src/main.ern lays it out\n">>},
                     streams_of(["format", "--check", "src"])),
        ?assertEqual({0, <<>>, <<>>}, streams_of(["format", "--check", "src/neat.ern"])),
        ?assertEqual({1, <<>>, <<"ern format: my dir/x.ern: not in the layout; ern format"
                                 " 'my dir/x.ern' lays it out\n">>},
                     streams_of(["format", "--check", "my dir/x.ern"])),
        ?assertEqual({1, <<>>, <<"ern format: it's/x.ern: not in the layout; ern format"
                                 " 'it'\\''s/x.ern' lays it out\n">>},
                     streams_of(["format", "--check", "it's/x.ern"])),
        ?assertEqual({1, <<>>, <<"ern format: -w/x.ern: not in the layout; ern format"
                                 " ./-w/x.ern lays it out\n">>},
                     streams_of(["format", "--check", "./-w"])),
        ?assertEqual({ok, <<"fn f(x) = x+1\n">>}, file:read_file("src/main.ern"))
    end).

%% report §11.1: a module whose Erlang name, `ern@` and its path, passes
%% the host's 255 characters is refused at its file. A regression test:
%% the checker refused it at the source's first character, and the
%% emitter had crashed making the name before
module_name_the_host_cannot_hold_test() ->
    Dir = tmp(),
    Relative = lists:duplicate(130, $a) ++ "/" ++ lists:duplicate(130, $b) ++ ".ern",
    File = write(Dir, Relative, "export fn main() : Unit = Unit\n"),
    ?assertEqual(1, ern_err(["build", "--source-root", Dir, File])),
    ?assertMatch({_, _},
                 said_text(list_to_binary(Relative ++ ": the module's Erlang name, `ern@` and"
                                          " its path, is 265 characters long, and the"
                                          " host's names are at most 255"))).

%% report §11: a file a job writes is written whole, beside its place and
%% renamed into it, which keeps what the file was: a module reached by a
%% link is laid out where the link leads and the link stays, a module keeps
%% its mode, and nothing is left beside it. A regression test, written
%% after the code; a job ended between the write and the rename, which
%% leaves the file beside it that no job reads, is not covered
format_writes_whole_test() ->
    Dir = tmp(),
    Target = write(Dir, "target.ern", "fn f(x) = x+1\n"),
    ok = file:change_mode(Target, 8#640),
    Link = filename:join(Dir, "link.ern"),
    ok = file:make_symlink("target.ern", Link),
    ?assertEqual(0, ern_err(["format", Link])),
    ?assertEqual({ok, "target.ern"}, file:read_link(Link)),
    ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>}, file:read_file(Target)),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Target),
    ?assertEqual(8#640, Mode band 8#777),
    {ok, Names} = file:list_dir(Dir),
    ?assertEqual(["link.ern", "target.ern"], lists:sort(Names)).

%% report §11: two jobs writing one file at once each write it whole, and
%% the file is one of theirs. A regression test: they wrote beside it under
%% one name, and the second rename found the first had taken it, status 70
writes_at_once_test_() ->
    {timeout, 60, fun writes_at_once/0}.

writes_at_once() ->
    Dir = tmp(),
    File = write(Dir, "twice.ern", "export fn f() : Int = 1\n"),
    Args = ["build", "--source-root", Dir, File],
    Self = self(),
    %% a build that raises answers its raise, which the status's check shows
    Build = fun() -> Self ! {built, try ern(Args) catch Class:Reason -> {Class, Reason} end} end,
    lists:foreach(fun(Count) ->
                      %% a changed source, so that every build writes
                      write(Dir, "twice.ern", "export fn f() : Int = " ++ integer_to_list(Count)
                                              ++ "\n"),
                      [spawn(Build) || _ <- lists:seq(1, 8)],
                      ?assertEqual(lists:duplicate(8, 0),
                                   [receive {built, Status} -> Status end || _ <- lists:seq(1, 8)])
                  end, lists:seq(1, 5)),
    {ok, Names} = file:list_dir(Dir),
    ?assertEqual(["twice.erc", "twice.ern"], lists:sort(Names)).

%% report §11: `ern test` runs a module of more tests than the host holds
%% values live at once. A regression test: the list of a module's tests was
%% one expression, which the host refused past about a thousand, and
%% `ern build` failed with status 70
many_tests_test_() ->
    {timeout, 60, fun many_tests/0}.

many_tests() ->
    Dir = tmp(),
    File = write(Dir, "many.ern",
                 [["let t", integer_to_list(Index), " : Test.Case(Never) =\n",
                   "    Test.Case(name = \"t", integer_to_list(Index),
                   "\", run = fn() = Test.Passed)\n"] || Index <- lists:seq(1, 1100)]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(0, ern(["test", filename:join(Dir, "many.erc")])).

%% report §11: a `.erc` that is no compiled module is refused by `ern doc`,
%% `ern run` and `ern test` alike, by its name, and so is a module the host
%% compiled from Erlang, and one whose atom chunk is empty. A regression
%% test: `ern doc` failed with status 70, and a run's refusal quoted the
%% file's bytes, then the host module's bytes, and an empty atom chunk
%% ended each job with status 70
not_a_compiled_module_test() ->
    Dir = tmp(),
    Junk = write(Dir, "junk.erc", "garbage\n"),
    {ok, HostBeam} = file:read_file(code:which(lists)),
    Beam = write(Dir, "lists.erc", HostBeam),
    Empty = write(Dir, "empty.erc", empty_atoms()),
    lists:foreach(fun({Job, Erc}) ->
                      {Status, Said} = said([Job, Erc]),
                      Line = iolist_to_binary(["ern ", Job, ": ", Erc,
                                               " is not a compiled module\n"]),
                      ?assertMatch({Job, Erc, 1, {_, _}},
                                   {Job, Erc, Status, binary:match(Said, Line)})
                  end, [{Job, Erc} || Job <- ["doc", "run", "test"], Erc <- [Junk, Beam, Empty]]).

%% report §11.1, §11.2, §11.5: a `.erc` whose atom chunk is empty is no
%% compiled module to a build and to a run: a module's own is compiled
%% again, a dependency's on the load path is refused as the build refuses
%% any file that is no module, and so is a run's dependency, each named
%% from the working directory. A regression test: each job ended with
%% status 70, and a run named a dependency it refused by its absolute path
empty_atoms_build_test() ->
    Dir = tmp(),
    write(Dir, "src/dep.ern", "export fn f() : String = \"one\"\n"),
    write(Dir, "src/top.ern", "export fn main() : Unit = Io.println(Dep.f())\n"),
    write(Dir, "app/top.ern", "export fn main() : Unit = Io.println(Dep.f())\n"),
    in_directory(Dir, fun() ->
                          write(".", "src/dep.erc", empty_atoms()),
                          ?assertEqual(0, build_err(["src"])),
                          {ok, Dep} = file:read_file("src/dep.erc"),
                          ?assertMatch({ok, _}, ern_interface:read(Dep)),
                          write(".", "src/dep.erc", empty_atoms()),
                          ?assertEqual(1, ern_err(["run", "src/top.erc"])),
                          write(".", "lib/dep.erc", empty_atoms()),
                          ?assertEqual(1, build_err(["--load-path", "lib", "app"]))
                      end),
    Said = captured(),
    ?assertMatch({_, _}, binary:match(Said, <<"ern run: src/dep.erc: not a compiled module\n">>)),
    ?assertMatch({_, _}, binary:match(Said, <<"ern build: no module Dep, which Top names:"
                                              " lib/dep.erc: not a compiled module; compile Dep"
                                              " first\n">>)).

%% report §11, §11.2, §11.5: a `.erc` the host refuses to load, one whose
%% code is zeros, is refused as no compiled module and named from the
%% working directory, as the user named it, and the host's own report of
%% the refusal is not written. A regression test: the refusal named it by
%% its absolute path, and then in the host's word, `cannot load top.erc:
%% badfile`
cannot_load_named_test() ->
    Dir = tmp(),
    Source = write(Dir, "top.ern", "export fn main() : Unit = Io.println(\"top\")\n"),
    ?assertEqual(0, build_err(["--source-root", Dir, Source])),
    Erc = filename:join(Dir, "top.erc"),
    {ok, Beam} = file:read_file(Erc),
    ok = file:write_file(Erc, damaged(zeros, Beam)),
    ?assertEqual("ern run: top.erc is not a compiled module\n1\n",
                 os:cmd("cd " ++ Dir ++ " && " ++ filename:absname("bin/ern")
                        ++ " run top.erc 2>&1; echo $?")).

%% report §11, §12.3: the host's report of a `.erc` whose code it refuses,
%% one whose code is zeros, is not written, where a foreign function's
%% module's is (foreign_unloadable_said/0): `ern test` and the shell's
%% `:load` refuse the file as no compiled module, `Code.load` answers
%% `Invalid`, and `ern build` compiles again the source it is the `.erc`
%% of. `ern run`'s refusal is cannot_load_named's. Each runs through
%% bin/ern, its standard error the user's
unloadable_erc_unreported_test_() ->
    {timeout, 60, fun unloadable_erc_unreported/0}.

unloadable_erc_unreported() ->
    Dir = tmp(),
    write(Dir, "src/top.ern", "export fn main() : Unit = Io.println(\"top\")\n"),
    Loader = write(Dir, "loader.ern",
                   "export fn main() : Unit =\n"
                   "    Io.println(Io.show(Code.load(Path(\"build/top.erc\"))))\n"),
    ?assertEqual(0, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, build_err(["--source-root", Dir, Loader])),
    Erc = filename:join(Dir, "build/top.erc"),
    {ok, Beam} = file:read_file(Erc),
    ok = file:write_file(Erc, damaged(zeros, Beam)),
    Ern = fun(Command) ->
              os:cmd("cd " ++ Dir ++ " && " ++ Command ++ " 2>&1; echo $?")
          end,
    Bin = filename:absname("bin/ern"),
    ?assertEqual("ern test: build/top.erc is not a compiled module\n1\n",
                 Ern(Bin ++ " test build/top.erc")),
    ?assertEqual("Left(Io.Invalid)\n0\n", Ern(Bin ++ " run loader.erc")),
    Shell = Ern("printf ':load Top\\n' | HOME=" ++ Dir ++ " " ++ Bin ++ " shell --load-path build"),
    ?assertMatch({"> build/top.erc: not a compiled module\n" ++ _, nomatch, nomatch},
                 {string:find(Shell, "> build/top.erc: not a compiled module\n"),
                  string:find(Shell, "REPORT"), string:find(Shell, "beam_load")}),
    ?assertEqual("0\n", Ern(Bin ++ " build --build-root build src")).

%% report §11, §11.4: a `.erc` whose code the host will not load, its code
%% chunk gone, empty or zeros, is no compiled module to `ern run` and
%% `ern test`, which refuse it by its name, and `ern doc` writes its page,
%% read from its documentation. A regression test: a run and a test
%% refused it in the host's word, `cannot load top.erc: badfile`
code_not_loadable_test() ->
    Dir = tmp(),
    Source = write(Dir, "top.ern", "/// The top.\nexport fn main() : Unit = Io.println(\"top\")\n"),
    ?assertEqual(0, build_err(["--source-root", Dir, Source])),
    Erc = filename:join(Dir, "top.erc"),
    {ok, Beam} = file:read_file(Erc),
    lists:foreach(fun(Damage) ->
                      ok = file:write_file(Erc, damaged(Damage, Beam)),
                      lists:foreach(fun(Job) ->
                                        {Status, Said} = said([Job, Erc]),
                                        Line = iolist_to_binary(["ern ", Job, ": ", Erc,
                                                                 " is not a compiled module\n"]),
                                        ?assertMatch({Damage, Job, 1, {_, _}},
                                                     {Damage, Job, Status,
                                                      binary:match(Said, Line)})
                                    end, ["run", "test"]),
                      {Written, Page} = said(["doc", Erc]),
                      ?assertMatch({Damage, 0, {_, _}},
                                   {Damage, Written,
                                    binary:match(Page, <<"# Ernest module Top\n">>)})
                  end, [gone, empty, zeros]).

%% report §11, §11.1, §11.5: a `.erc` whose code the host will not load is
%% no compiled module to the build of its source, which compiles it again
%% and writes nothing of the host's report of its code; a dependency's on
%% the load path is read for its interface alone, so that the build of a
%% module that uses it stands, and a run refuses it, named from the
%% working directory. A regression test: the build found the module current
code_not_loadable_build_test() ->
    Dir = tmp(),
    write(Dir, "src/dep.ern", "export fn f() : String = \"one\"\n"),
    write(Dir, "lib/dep.ern", "export fn f() : String = \"one\"\n"),
    write(Dir, "app/top.ern", "export fn main() : Unit = Io.println(Dep.f())\n"),
    in_directory(Dir, fun() ->
                          ?assertEqual(0, build_err(["src"])),
                          ?assertEqual(0, build_err(["lib"])),
                          ok = file:delete("lib/dep.ern"),
                          {ok, Beam} = file:read_file("src/dep.erc"),
                          ok = file:write_file("src/dep.erc", damaged(gone, Beam)),
                          ok = file:write_file("lib/dep.erc", damaged(gone, Beam)),
                          ?assertEqual(0, build_err(["--load-path", "lib", "app"])),
                          ?assertEqual(1, ern_err(["run", "--load-path", "lib", "app/top.erc"]))
                      end),
    ?assertMatch({_, _}, said_text(<<"ern run: lib/dep.erc: not a compiled module\n">>)),
    Said = os:cmd("cd " ++ Dir ++ " && " ++ filename:absname("bin/ern")
                  ++ " build --verbose src 2>&1; echo $?"),
    ?assertEqual("source root src\nbuild root src\n"
                 "compiled Dep from src/dep.ern to src/dep.erc\n0\n", Said),
    {ok, Built} = file:read_file(filename:join(Dir, "src/dep.erc")),
    ?assert(ern_chunk:is_loadable('ern@dep', Built)).

%% A compiled module whose code the host will not load: its code chunk
%% gone, empty, or zeros of its length.
damaged(Damage, Beam) ->
    {ok, _, Chunks} = beam_lib:all_chunks(Beam),
    {ok, Damaged} = beam_lib:build_module([Chunk || {Id, Code} <- Chunks,
                                                    Chunk <- damaged_chunk(Damage, Id, Code)]),
    Damaged.

damaged_chunk(gone, "Code", _) -> [];
damaged_chunk(empty, "Code", _) -> [{"Code", <<>>}];
damaged_chunk(zeros, "Code", Code) -> [{"Code", binary:copy(<<0>>, byte_size(Code))}];
damaged_chunk(_, Id, Chunk) -> [{Id, Chunk}].

%% A compiled module whose atom chunk is empty: the header, then the
%% chunk's name and a size of no bytes.
empty_atoms() ->
    <<"FOR1", 12:32, "BEAM", "AtU8", 0:32>>.

%% report §11.1: a name that is not UTF-8, of a `.ern` or of a directory
%% that holds one, is an error; one of another file is passed over. A
%% regression test: the host left such a name out with a warning of its own
%% on standard output
name_not_utf8_test() ->
    Dir = tmp(),
    write(Dir, "src/ok.ern", "export let x : Int = 1\n"),
    ok = file:write_file(filename:join(Dir, <<"src/notes", 16#FF, ".txt">>), <<>>),
    ?assertEqual(0, build_err([Dir ++ "/src"])),
    ok = file:write_file(filename:join(Dir, <<"src/n", 16#FF, "me.ern">>), <<>>),
    ?assertEqual(1, build_err([Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"a name that is not UTF-8: ">>)),
    ?assertMatch({_, _}, said_text(<<"src/n\\xFFme.ern">>)).

%% report §11: a word of the command line that is not UTF-8, as the host
%% gives one, is refused before the job begins, each byte past ASCII
%% written `\xHH`. A regression test: every job ended with an internal
%% error and status 70
word_not_utf8_test() ->
    Word = {error, "n", <<16#FF, "me.ern">>},
    ?assertEqual(1, ern_err([Word])),
    ?assertMatch({0, _}, said_text(<<"ern: a word that is not UTF-8: n\\xFFme.ern\n">>)),
    lists:foreach(fun(Job) ->
                      {Status, Said} = said([Job, Word]),
                      Line = iolist_to_binary(["ern ", Job,
                                               ": a word that is not UTF-8: n\\xFFme.ern\n"]),
                      ?assertMatch({Job, 1, {_, _}}, {Job, Status, binary:match(Said, Line)})
                  end, jobs()).

%% report §11, §2.1: a refusal holds no control character. One in a path
%% is written as its bytes in UTF-8, each `\xHH`, and a backslash as
%% itself: an escape, a line feed, a tab, DEL and U+009B in the name of a
%% file that is not there, and in a directory a node's job is given
refusal_control_written_test() ->
    Dir = tmp(),
    lists:foreach(fun({Name, Written}) ->
                      ?assertEqual(refusal("build", Dir ++ "/" ++ Written
                                                    ++ ": no such file or directory"),
                                   said(["build", Dir ++ "/" ++ Name]))
                  end,
                  [{"a\eb.ern", "a\\x1Bb.ern"}, {"a\nb.ern", "a\\x0Ab.ern"},
                   {"a\tb.ern", "a\\x09b.ern"}, {"a\x7Fb.ern", "a\\x7Fb.ern"},
                   {[$a, 16#9B, $b | ".ern"], "a\\xC2\\x9Bb.ern"}, {"a\\b.ern", "a\\b.ern"}]),
    ?assertEqual(refusal("stop", Dir ++ "/c\\x1Bg: no such file or directory, which"
                                 " --config-dir names"),
                 said(["stop", "--config-dir", Dir ++ "/c\eg"])).

%% report §11: a refusal writes a bidirectional control, U+061C, U+200E,
%% U+200F, U+202A to U+202E and U+2066 to U+2069, and a line or a paragraph
%% separator, U+2028 and U+2029, as its bytes in UTF-8, each `\xHH`, as it
%% writes a control character, here in the name of a file that is not
%% there; U+00A0 and U+00E9, beside them, are written as themselves
refusal_bidirectional_written_test() ->
    Dir = tmp(),
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, {1, unicode:characters_to_binary(
                                                ["ern build: ", Dir, "/a", Written,
                                                 "b.ern: no such file or directory\n"])}},
                                   {Char, said(["build", Dir ++ [$/, $a, Char, $b | ".ern"]])})
                  end,
                  [{16#061C, "\\xD8\\x9C"}, {16#200E, "\\xE2\\x80\\x8E"},
                   {16#200F, "\\xE2\\x80\\x8F"}, {16#202A, "\\xE2\\x80\\xAA"},
                   {16#202B, "\\xE2\\x80\\xAB"}, {16#202C, "\\xE2\\x80\\xAC"},
                   {16#202D, "\\xE2\\x80\\xAD"}, {16#202E, "\\xE2\\x80\\xAE"},
                   {16#2066, "\\xE2\\x81\\xA6"}, {16#2067, "\\xE2\\x81\\xA7"},
                   {16#2068, "\\xE2\\x81\\xA8"}, {16#2069, "\\xE2\\x81\\xA9"},
                   {16#2028, "\\xE2\\x80\\xA8"}, {16#2029, "\\xE2\\x80\\xA9"},
                   {16#001B, "\\x1B"}, {16#00A0, [16#00A0]}, {16#00E9, [16#00E9]}]).

%% report §11, §2.1: a refusal writes a format character, Unicode's
%% category Cf, as its bytes in UTF-8, each `\xHH`, as it writes a control
%% character, here in the name of a file that is not there, one beyond
%% U+FFFF among them. A regression test: the line held each as itself
refusal_format_written_test() ->
    Dir = tmp(),
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, {1, unicode:characters_to_binary(
                                                ["ern build: ", Dir, "/a", Written,
                                                 "b.ern: no such file or directory\n"])}},
                                   {Char, said(["build", Dir ++ [$/, $a, Char, $b | ".ern"]])})
                  end,
                  [{16#FEFF, "\\xEF\\xBB\\xBF"}, {16#200B, "\\xE2\\x80\\x8B"},
                   {16#00AD, "\\xC2\\xAD"}, {16#2060, "\\xE2\\x81\\xA0"},
                   {16#200D, "\\xE2\\x80\\x8D"}, {16#E0001, "\\xF3\\xA0\\x80\\x81"}]).

%% report §11, §2.1: a word of the command line is written so in a
%% refusal of a command line's form and in the refusal before a job, each
%% naming the help, with nothing after it
usage_refusal_control_written_test() ->
    ?assertEqual({1, <<"ern build: --bo\\x1Bgus is not an option of ern build; ern build --help"
                       " describes the job\n">>},
                 said(["build", "--bo\egus"])),
    ?assertEqual({1, <<"ern: no job bu\\x09ild; the jobs are build, doc, format, run, test, shell,"
                       " config, reload, stop, unpack, install and uninstall; ern --help describes"
                       " them\n">>},
                 said(["bu\tild"])).

%% report §11, §11.1, §2.1: a word or a name that is not UTF-8 writes each
%% byte past ASCII `\xHH`, and each control byte too
not_utf8_control_written_test() ->
    ?assertEqual({1, <<"ern: a word that is not UTF-8: n\\x1B\\xFFme.ern\n">>},
                 said([{error, "n\e", <<16#FF, "me.ern">>}])),
    Dir = tmp(),
    ok = filelib:ensure_path(filename:join(Dir, "src")),
    ok = file:write_file(filename:join(Dir, <<"src/n", 27, 16#FF, "me.ern">>), <<>>),
    ?assertEqual(refusal("build", "a name that is not UTF-8: " ++ Dir
                                  ++ "/src/n\\x1B\\xFFme.ern"),
                 said(["build", Dir ++ "/src"])).

%% report §11, §11.9, §2.1: a manifest's refusal writes so the path of its
%% directory and a field's name read from the file
package_refusal_control_written_test() ->
    Dir = tmp(),
    write(Dir ++ "/p\eq", "package.conf",
          ["{\"x\\u001by\": 1, \"ernest\": \"", element(1, running_release()),
           "\", \"packages\": []}\n"]),
    ?assertEqual(refusal("run", Dir ++ "/p\\x1Bq/package.conf: the file has the unknown"
                                " field x\\x1By"),
                 said(["run", "--package-dir", Dir ++ "/p\eq", "x.erc"])).

%% report §11, §11.9, §2.1: a value a manifest's refusal quotes is written
%% as JSON writes it, each control character as its escape there, DEL and
%% U+009B among them, in the capitals of `\u001B`, and a bidirectional
%% control so too, `\u202E`
package_refusal_quoted_control_test() ->
    Dir = tmp(),
    write(Dir, "package.conf", ["{\"ernest\": \"0.1\x7F", <<16#9B/utf8>>, "\\u001b\\u202e\","
                                " \"packages\": []}\n"]),
    ?assertEqual(refusal("run", Dir ++ "/package.conf: ernest is not three numbers joined by"
                                " `.`, none written with a leading zero:"
                                " \"0.1\\u007F\\u009B\\u001B\\u202E\""),
                 said(["run", "--package-dir", Dir, "x.erc"])).

%% report §11, §11.9, §2.1: a value a manifest's refusal quotes is written
%% as JSON writes it, each format character as its escape there, `\uFEFF`,
%% and one beyond U+FFFF as its pair of surrogates, `\uDB40\uDC01`. A
%% regression test: the value held each as itself
package_refusal_quoted_format_test() ->
    Dir = tmp(),
    write(Dir, "package.conf", ["{\"ernest\": \"0.1", <<16#FEFF/utf8>>, "\\u200b",
                                <<16#E0001/utf8>>, "\", \"packages\": []}\n"]),
    ?assertEqual(refusal("run", Dir ++ "/package.conf: ernest is not three numbers joined by"
                                " `.`, none written with a leading zero:"
                                " \"0.1\\uFEFF\\u200B\\uDB40\\uDC01\""),
                 said(["run", "--package-dir", Dir, "x.erc"])).

%% report §11, §11.5, §2.1: an error's first line writes its file so, a
%% module of a directory the build walks among them
directory_error_control_written_test() ->
    Dir = tmp(),
    write(Dir ++ "/d\x7Fd", "m.ern", "export let x = = 1\n"),
    {1, Said} = said(["build", Dir ++ "/d\x7Fd"]),
    ?assertEqual([list_to_binary(Dir ++ "/d\\x7Fd/m.ern:1:16: [unexpected-token] expected an"
                                       " expression instead of `=`"),
                  <<"1 | export let x = = 1">>],
                 lists:sublist(binary:split(Said, <<"\n">>, [global]), 2)),
    ?assertEqual(nomatch, binary:match(Said, <<16#7F>>)).

%% report §11, §11.1, §2.1: a `--verbose` line writes a path so
verbose_control_written_test() ->
    Dir = tmp(),
    write(Dir ++ "/v\ev", "m.ern", "export let x : Int = 1\n"),
    Written = Dir ++ "/v\\x1Bv",
    ?assertEqual({0, list_to_binary(["source root ", Written, "\nbuild root ", Written,
                                     "\ncompiled M from ", Written, "/m.ern to ", Written,
                                     "/m.erc\n"])},
                 said(["build", "--verbose", "--source-root", Dir ++ "/v\ev",
                       Dir ++ "/v\ev/m.ern"])).

%% report §11, §11.6, §11.7, §2.1: a line of `ern format --check` writes
%% its path so, and, since the path holds a character the job escapes, no
%% command that lays the module out
format_check_control_written_test() ->
    Dir = tmp(),
    write(Dir ++ "/f\tf", "m.ern", "export let x : Int =  1\n"),
    ?assertEqual({1, list_to_binary(["ern format: ", Dir, "/f\\x09f/m.ern: not in the layout\n"])},
                 said(["format", "--check", Dir ++ "/f\tf"])).

%% report §11.1, §11.5, §2.1: `--emit-erl`'s first line names the source as
%% §11.5 writes a path, so that a line feed in it does not end the comment
emit_erl_control_written_test() ->
    Dir = tmp(),
    Source = write(Dir ++ "/e\ne", "m.ern", "export let x : Int = 1\n"),
    ?assertEqual({0, <<>>},
                 said(["build", "--emit-erl", "--source-root", Dir ++ "/e\ne", Source])),
    {ok, Erl} = file:read_file(Dir ++ "/e\ne/m.erl"),
    ?assertEqual(list_to_binary("%% Generated by ern build from " ++ Dir ++ "/e\\x0Ae/m.ern"),
                 hd(binary:split(Erl, <<"\n">>))).

%% report §11.4, §11.5, §2.1: a document's last line, and the comment that
%% heads a manual page, name the source as §11.5 writes a path
doc_control_written_test() ->
    Dir = tmp(),
    Source = write(Dir ++ "/d\ed", "m.ern", "//! M.\n\n/// One.\nexport let x : Int = 1\n"),
    Generated = ["Generated by ern ", ern_release:version_text(), " from ", Dir,
                 "/d\\x1Bd/m.ern."],
    {0, Page} = said(["doc", "--source-root", Dir ++ "/d\ed", Source]),
    Last = iolist_to_binary(["\n", Generated, "\n"]),
    ?assertEqual(Last, binary:part(Page, byte_size(Page), -byte_size(Last))),
    {0, Manual} = said(["doc", "--man", "--source-root", Dir ++ "/d\ed", Source]),
    ?assertEqual(iolist_to_binary([".\\\" ", Generated]), hd(binary:split(Manual, <<"\n">>))).

%% report §11.6: a file named alone is a module when its name ends in
%% `.ern` and is otherwise one word, and those under a directory are found
%% as `ern build` finds them (§11.1); a file that is none is refused and
%% left as it is, the refusal naming the file. A regression test: `ern
%% format` laid out any file named, and a refusal named only the component
format_finds_modules_as_build_test() ->
    Dir = tmp(),
    Text = "fn f(x) = x+1\n",
    Notes = write(Dir, "notes.txt", Text),
    Upper = write(Dir, "Bad.ern", Text),
    Under = write(Dir, "src/Sub/ok.ern", Text),
    [?assertMatch({_, 1, {_, _}}, said_holding(["format" | Args], Refusal))
     || {Args, Refusal} <- [{[Notes], <<"notes.txt does not end in .ern">>},
                            {[Upper], <<"Bad.ern: path component `Bad` must be lowercase">>},
                            {[Dir ++ "/src"],
                             <<"Sub/ok.ern: path component `Sub` must be lowercase">>}]],
    [?assertEqual({ok, list_to_binary(Text)}, file:read_file(File))
     || File <- [Notes, Upper, Under]].

%% report §11.1: a file outside the source root is refused with the option
%% that names another. A regression test: the refusal named no fix
outside_the_source_root_test() ->
    Dir = tmp(),
    Outside = write(Dir, "Bad.ern", "fn f(x) = x+1\n"),
    ok = filelib:ensure_path(Dir ++ "/src"),
    {1, Said} = said(["build", "--source-root", Dir ++ "/src", Outside]),
    ?assertMatch({_, _}, binary:match(Said, <<"; --source-root names another">>)).

%% report §11: a file its owner may not write is refused, and nothing is
%% left beside it; so is one in a directory that cannot be written. A
%% regression test: `ern format` of a read-only file failed with status 70
%% and left its temporary file
read_only_refused_test() ->
    Dir = tmp(),
    File = write(Dir, "ro.ern", "fn f(x) = x+1\n"),
    ok = file:change_mode(File, 8#444),
    {1, Said} = said(["format", File]),
    ?assertMatch({_, _}, binary:match(Said, <<"ro.ern: permission denied">>)),
    ?assertEqual({ok, ["ro.ern"]}, file:list_dir(Dir)),
    Closed = filename:join(Dir, "closed"),
    Inside = write(Closed, "c.ern", "fn f(x) = x+1\n"),
    ok = file:change_mode(Closed, 8#555),
    try
        ?assertEqual(1, ern_err(["format", Inside])),
        ?assertEqual({ok, ["c.ern"]}, file:list_dir(Closed))
    after
        ok = file:change_mode(Closed, 8#755)
    end.

%% report §11.8: a file a job cannot read, and a directory it cannot make,
%% are refused with the host's reason and status 1: a source `ern build`
%% and `ern format` read, a module's directory under the build root, and
%% the directory the configuration's is made in. A regression test: each
%% ended as a failure of ern itself, status 70
cannot_read_or_make_test() ->
    Dir = tmp(),
    Refused = fun(Args, Refusal) -> ?assertMatch({_, 1, {_, _}}, said_holding(Args, Refusal)) end,
    Source = write(Dir, "closed.ern", "export let x : Int = 1\n"),
    ok = file:change_mode(Source, 8#000),
    try
        Refused(["build", "--source-root", Dir, Source], <<"closed.ern: permission denied">>),
        Refused(["format", Source], <<"closed.ern: permission denied">>)
    after
        ok = file:change_mode(Source, 8#644)
    end,
    write(Dir, "src/deep/m.ern", "export let x : Int = 1\n"),
    BuildRoot = filename:join(Dir, "out"),
    ok = file:make_dir(BuildRoot),
    ok = file:change_mode(BuildRoot, 8#555),
    try
        Refused(["build", "--build-root", BuildRoot, Dir ++ "/src"],
                <<"out/deep: permission denied">>),
        Refused(["config", "--config-dir", BuildRoot ++ "/.ernest"],
                <<"out/.ernest: permission denied">>)
    after
        ok = file:change_mode(BuildRoot, 8#755)
    end.

%% report §11, §11.5: a file written whole is written by a rename beside
%% it, so a directory that takes no new file is the refusal's, named with
%% the file, and not the file, which may be writable. A regression test,
%% written after the code: `ern format` named a writable file, and `ern
%% build` a `.erc` that did not exist; it assumes a user the directory's
%% mode binds, which root is not
read_only_directory_test() ->
    Dir = tmp(),
    Closed = filename:join(Dir, "closed"),
    Module = write(Closed, "m.ern", "export fn one() : Int = { 1 }\n"),
    ok = file:change_mode(Closed, 8#555),
    try
        in_directory(Dir, fun() ->
                              ?assertEqual(1, ern_err(["format", "closed/m.ern"])),
                              ?assertEqual(1, build_err(["--source-root", "closed",
                                                         "closed/m.ern"]))
                          end)
    after
        ok = file:change_mode(Closed, 8#755)
    end,
    {ok, <<"export fn one() : Int = { 1 }\n">>} = file:read_file(Module),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, Line))
     || Line <- [<<"ern format: closed: permission denied, and m.ern is written whole by a rename"
                   " there\n">>,
                 <<"ern build: closed: permission denied, and m.erc is written whole by a rename"
                   " there\n">>]].

%% report §11, §11.7: a missing file is refused in one form, `path: no such
%% file`, and an option that names a directory refuses a file, `path: not a
%% directory`. A regression test, written after the code: `ern format` and
%% `ern build` wrote `no such file or directory`, `ern run` `no such file
%% path`, and a file given to --load-path was refused as no directory
missing_paths_test() ->
    Dir = tmp(),
    File = write(Dir, "a.erc", "not a module"),
    ?assertEqual(1, ern_err(["build", Dir ++ "/none.ern"])),
    ?assertEqual(1, ern_err(["format", Dir ++ "/none.ern"])),
    ?assertEqual(1, ern_err(["run", Dir ++ "/none.erc"])),
    ?assertEqual(1, ern_err(["doc", Dir ++ "/none.erc"])),
    ?assertEqual(1, ern_err(["run", "--load-path", File, Dir ++ "/none.erc"])),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, list_to_binary(Line)))
     || Line <- ["ern build: " ++ Dir ++ "/none.ern: no such file or directory\n",
                 "ern format: " ++ Dir ++ "/none.ern: no such file or directory\n",
                 "ern run: " ++ Dir ++ "/none.erc: no such file or directory\n",
                 "ern doc: " ++ Dir ++ "/none.erc: no such file or directory\n",
                 "ern run: " ++ File ++ ": not a directory, which --load-path names\n"]].

%% report §11.1, §4.1: a single file's build that uses a module not yet
%% compiled whose source uses it back reports the cycle, as a directory's
%% build does, and not a module to compile first. A regression test,
%% written after the code: each file's build said to compile the other
%% first
single_file_cycle_test() ->
    Dir = tmp(),
    write(Dir, "src/a.ern", "export fn one() : Int = B.two() - 1\n"),
    write(Dir, "src/b.ern", "export fn two() : Int = A.one() + 1\n"),
    ?assertEqual(1, build_err(["--source-root", Dir ++ "/src", Dir ++ "/src/a.ern"])),
    ?assertEqual(1, build_err(["--source-root", Dir ++ "/src", Dir ++ "/src/b.ern"])),
    Said = captured(),
    ?assertEqual(2, length(binary:matches(Said, <<"ern build: module cycle: A, B\n">>))),
    ?assertEqual(nomatch, binary:match(Said, <<"first">>)).

%% report §4.2, §11.1: a single file's build given no source root, whose
%% module therefore takes the working directory's, `Src.Main`, resolves
%% `Net.Http` from the module's place to its sibling `Src.Net.Http`, and
%% asks for that module compiled first, as a build given the working
%% directory does. A regression test, written after the code: the name
%% named nothing, with a help naming a nearer source root
sibling_resolved_without_a_source_root_test() ->
    Dir = pair(tmp()),
    in_directory(Dir, fun() ->
                          ?assertEqual(1, build_err(["src/main.ern"])),
                          ?assertEqual(1, build_err(["--source-root", ".", "src/main.ern"]))
                      end),
    Said = captured(),
    ?assertEqual(2, length(binary:matches(Said, <<"ern build: no module Src.Net.Http, which"
                                                  " Src.Main names: src/net/http.erc: no such"
                                                  " file or directory; compile Src.Net.Http"
                                                  " first\n">>))),
    ?assertEqual(nomatch, binary:match(Said, <<"unknown name">>)).

%% report §11.2: a `.erc` opened as a module keeps §11.1's path shape, which
%% is checked before its path is held to its namespace, and refused as
%% `ern build` refuses a source's. A regression test, written after the
%% code: `ern run Hello.erc` said the file was not at the path of its
%% namespace
run_path_shape_test() ->
    Dir = tmp(),
    write(Dir, "hello.ern", "export fn main() : Unit = Io.println(\"hello\")\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Dir ++ "/hello.ern"])),
    ok = file:rename(Dir ++ "/hello.erc", Dir ++ "/Hello.erc"),
    in_directory(Dir, fun() -> ?assertEqual(1, ern_err(["run", "Hello.erc"])) end),
    ?assertMatch({_, _}, said_text(<<"ern run: Hello.erc: path component `Hello` must be"
                                     " lowercase\n">>)).

%% report §11.3: `--config-dir dir/` names the directory dir. A regression
%% test: the directory was made, then refused as one that exists
config_dir_slash_test() ->
    ConfigDir = tmp() ++ "/.ernest",
    ?assertEqual(0, ern_err(["config", "--config-dir", ConfigDir ++ "/"])),
    ?assert(filelib:is_regular(ConfigDir ++ "/ernest.conf")).

%% report §11.1: a name that is not UTF-8 is named, bytes and all, where a
%% directory's name holding it is not UTF-8 either. A regression test: the
%% name's text was made from the directory's as though that were UTF-8,
%% and the build ended as a failure of ern itself
nested_name_not_utf8_test() ->
    Dir = tmp(),
    Inner = filename:join(Dir, <<"b", 16#FF>>),
    ok = file:make_dir(Inner),
    ok = file:write_file(filename:join(Inner, <<"d", 16#FE, ".ern">>), <<>>),
    ?assertEqual(1, build_err([Dir])),
    ?assertMatch({_, _}, said_text(<<"/b\\xFF/d\\xFE.ern">>)).

%% report §11.1: a path component outside Latin-1 is refused by the shape
%% rule, as any other that is not words. A regression test: the rule's
%% test could not read such a component, and the build ended as a failure
%% of ern itself
component_outside_latin1_test() ->
    Dir = tmp(),
    File = write(Dir, "\x{3b1}\x{3b2}.ern", "export let x : Int = 1\n"),
    ?assertEqual(1, build_err(["--source-root", Dir, File])),
    ?assertMatch({_, _}, said_text(<<"must be words joined by `_`">>)),
    Upper = write(Dir, "sub/\x{3b1}B.ern", "export let x : Int = 1\n"),
    ?assertEqual(1, build_err(["--source-root", Dir, Upper])),
    ?assertMatch({_, _}, said_text(<<"must be lowercase">>)).

%% report §11.8, §11.5: a source that is not UTF-8 is refused where its
%% first such byte stands, its line shown, status 1. A regression test: the
%% line could not be shown, and the build ended as a failure of ern itself
source_not_utf8_test() ->
    Dir = tmp(),
    Source = write(Dir, "bad.ern", <<"fn main() : Unit = ", 16#FF, "\n">>),
    ?assertEqual(1, build_err(["--source-root", Dir, Source])),
    ?assertMatch({_, _}, said_text(<<"bad.ern:1:20: [invalid-utf8] input is not valid UTF-8">>)).

%%
%% ern build, report §11.1
%%

%% report §11.1: the standard library's own build takes its namespaces from
%% its .erc files and not from an installed copy, so a copy that cannot be
%% read, as one a build of ern in another chunk format wrote, does not stop
%% the build that replaces it, and the copy's directory is the library's
%% again after. A regression test: such a copy stopped `make` until
%% build/stdlib was removed by hand. Not covered: a copy read while another
%% root builds, which is the library's and must be readable. A build of the
%% whole library, about a second and a half alone, runs beside every other
%% suite under `make test-full`, past eunit's five seconds once
stdlib_build_sets_its_copy_aside_test_() ->
    {timeout, 60, fun stdlib_build_sets_its_copy_aside/0}.

stdlib_build_sets_its_copy_aside() ->
    Installed = filename:join(tmp(), "stdlib"),
    ok = filelib:ensure_path(Installed),
    ok = file:write_file(filename:join(Installed, "unreadable.erc"), <<"not a module">>),
    Library = ern_prelude:set_stdlib_directory(Installed),
    try
        ?assertEqual(0, ern_build:compile("ern build", [{build_root, Installed}],
                                          "src/stdlib", standard_error)),
        ?assertEqual(Installed, ern_prelude:stdlib_directory())
    after
        ern_prelude:set_stdlib_directory(Library)
    end.

%% report §11.1: the standard library's own build checks each module after
%% those it depends on and emits it once every module of the library its
%% forms name is checked, its code calling each by the position that
%% module's interface gives, so that a module named by a prelude name or an
%% operator alone, `Int.compare` through a requirement, which is no
%% dependency of §11.1's, is called rightly whatever order the build
%% checks the library in: the library compiled in the order a build takes
%% and in the latest its dependencies allow, each module as late as the
%% modules that use it let it come, gives the same units.
%%
%% A regression test for a defect the order a build took met by chance;
%% each module the library names by name alone, `Int` by a hole of an
%% `Int` in `Test`, is one it depends on through another, checked before
%% it in either order, so the test holds the order's not mattering, not a
%% module reached by name alone
stdlib_order_test_() ->
    {timeout, 120, fun stdlib_order/0}.

stdlib_order() ->
    SourceRoot = ern_job:absolute("src/stdlib"),
    BuildRoot = ern_job:absolute("build/stdlib"),
    Modules = [ern_build:module_of(ern_job:absolute(File), SourceRoot)
               || File <- ern_job:sources(SourceRoot)],
    {Parsed, []} = ern_build:parse_all(Modules, SourceRoot, ern_build:load_path_of([])),
    Taken = ern_build:order(Parsed),
    Latest = latest(Taken, []),
    ?assertNotEqual(Taken, Latest),
    Units = fun(Order) ->
                    {[], Compiled} = ern_build:compiled_in_order(Order, SourceRoot, BuildRoot),
                    maps:map(fun(_, Beam) -> {ok, {_, Md5}} = beam_lib:md5(Beam), Md5 end,
                             Compiled)
            end,
    ?assertEqual(Units(Taken), Units(Latest)).

%% Modules in an order in which each comes after those it depends on and as
%% late as those that depend on it let it, chosen from the end, the first
%% of Taken that may come last taking each place.
latest([], Placed) ->
    Placed;
latest(Remaining, Placed) ->
    [Last | _] = [Module || #build_module{namespace = Namespace} = Module <- Remaining,
                            not lists:any(fun(#build_module{dependencies = Dependencies}) ->
                                              lists:member(Namespace, Dependencies)
                                          end, Remaining)],
    latest(lists:delete(Last, Remaining), [Last | Placed]).

%% report §11.4, §2.5: a module of the standard library's own source root
%% whose only use of `Int` is a hole, `\{count}`, compiled alone against
%% the library's build, as `ern doc` of its file compiles it, the installed
%% library set aside: its code calls `Int.toString`, whose module its
%% source names nowhere, and its page is written. Its file stands outside
%% the root, where no build of the library meets it. A regression test:
%% the emit of such a module found no `Int` to place the call in
stdlib_hole_alone_test() ->
    File = write(tmp(), "holes.ern", "/// Writes a count.\n"
                                     "export fn said(count : Int) : String =\n"
                                     "    \"count is \\{count}\"\n"),
    SourceRoot = ern_job:absolute("src/stdlib"),
    BuildRoot = ern_job:absolute("build/stdlib"),
    Module = #build_module{namespace = ['Holes'], file = File, relative = "holes.ern"},
    {Order, []} = ern_build:parse_all([Module], SourceRoot, ern_build:load_path_of([BuildRoot])),
    {[], #{['Holes'] := Beam}} = ern_build:compiled_in_order(Order, SourceRoot, BuildRoot),
    Page = unicode:characters_to_binary(ern_page:page(Beam, File)),
    ?assertMatch({_, _}, binary:match(Page, <<"Holes.said(count : Int) : String">>)),
    ?assertMatch({_, _}, binary:match(Page, <<"Writes a count.">>)).

%% report §11.1, §11.2, §8.1: a file compiles to .erc beside it and runs
single_file_test() ->
    Dir = tmp(),
    File = write(Dir, "hello.ern", hello()),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assert(filelib:is_regular(filename:join(Dir, "hello.erc"))),
    ?assertEqual(0, ern(["run", filename:join(Dir, "hello.erc")])),
    ?assertEqual(<<"hello, world\n">>, captured()).

%% report §4.1, §4.2, §11.1: a module is one file carrying a namespace;
%% directory mode compiles in dependency order into a
%% mirrored build tree; §11.2 loads the dependency by namespace
directory_mode_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assert(filelib:is_regular(Dir ++ "/build/net/http.erc")),
    ?assert(filelib:is_regular(Dir ++ "/build/main.erc")),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"GET /\n">>, captured()).

%% report §11.1: output mirrors the source root, not the directory argument
source_root_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         "--build-root", Dir ++ "/build", Dir ++ "/src/net"])),
    ?assert(filelib:is_regular(Dir ++ "/build/net/http.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/build/http.erc")).

%% report §11.1, §8.4, §4.2, §11.5, Appendix E.1: a dependent describes an
%% exported abstract type whose fields name a private type, to print it or
%% check it, through the private types the interface carries, and naming
%% one is refused as private.
%% A regression test: printing an address of `Supervisor.GroupMsg`, whose `Join`
%% names the private `WatcherMsg`, stopped `ern build` with an internal
%% error, and binding one stopped the shell; it does not cover a foreign
%% value checked against such a type, which takes the same descriptor
abstract_private_fields_test() ->
    Dir = tmp(),
    write(Dir, "box.ern", "type Secret = Secret(Int)\n\n"
                          "export abstract type Box = Box(Secret)\n\n"
                          "export fn box(count : Int) : Box = Box(Secret(count))\n"),
    write(Dir, "main.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Io.show(Box.box(3)));\n"
          "    let group = spawn(Supervisor.group(Supervisor.OneForOne,\n"
          "                                       RestartLimit(restarts = 3, within = 5000)));\n"
          "    Io.println(Io.show(String.startsWith(Io.show(group), \"<address\")))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Dir])),
    ?assertEqual(0, ern(["run", filename:join(Dir, "main.erc")])),
    ?assertEqual(<<"<abstract>\ntrue\n">>, captured()),
    Peek = write(Dir, "peek.ern", "export fn peek(secret : Box.Secret) : Int = 0\n"),
    ?assertEqual(1, build_err(["--source-root", Dir, Peek])),
    ?assertMatch({_, _}, said_text(<<"Box.Secret is a type Box keeps private">>)).

%% report §11.1: a dependency outside the compiled subtree must have been
%% compiled into the build directory already
dependency_not_built_test() ->
    Dir = pair(tmp()),
    {1, Said} = said(["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/build",
                      Dir ++ "/src/main.ern"]),
    ?assertEqual(<<"ern build: no module Net.Http, which Main names: ",
                   (list_to_binary(Dir))/binary,
                   "/build/net/http.erc: no such file or directory; compile Net.Http first\n">>,
                 Said),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         "--build-root", Dir ++ "/build", Dir ++ "/src/net"])),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         "--build-root", Dir ++ "/build", Dir ++ "/src/main.ern"])).

%% report §11.1, §11.2: a dependency's compiled form of another format,
%% which another build of `ern` wrote, is named with the build it records
%% after its path, as `ern run` names one, with a version and with none,
%% and with the build's advice. Written with the code
dependency_another_build_test() ->
    Dir = pair(tmp()),
    Args = ["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/build",
            Dir ++ "/src/main.ern"],
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         "--build-root", Dir ++ "/build", Dir ++ "/src/net"])),
    Http = Dir ++ "/build/net/http.erc",
    {ok, Beam} = file:read_file(Http),
    Refusal = fun(Said) ->
                  iolist_to_binary(["ern build: no module Net.Http, which Main names: ", Http,
                                    ": ", Said, "; compile Net.Http first\n"])
              end,
    ok = file:write_file(Http, ern_helpers:forge(Beam, fun(Chunk) ->
                                                            Chunk#{format => 0,
                                                                   compiler => <<"0.14.0+0a1b">>}
                                                        end)),
    ?assertEqual({1, Refusal("compiled by ern 0.14.0, and this is ern " ?VERSION)}, said(Args)),
    ok = file:write_file(Http, ern_helpers:forge(Beam, fun(_) -> #{format => 0} end)),
    ?assertEqual({1, Refusal("compiled by another build of ern")}, said(Args)),
    ok = file:write_file(Http, Beam),
    ?assertEqual(0, ern(Args)).

%% report §11, §11.2: a dependency on the load path whose compiled form
%% another build of `ern` wrote, in this format, is refused by `ern build`
%% and `ern doc` as one they cannot read, naming the build it records,
%% another version and the same version's code changed, with the build's
%% advice; once the dependency is built again, both take it. A regression
%% test: the build read its interface and said nothing, and the run then
%% refused the dependency however often the program was built
dependency_written_by_another_build_test() ->
    Dir = tmp(),
    write(Dir, "greet/src/greet.ern", "export fn hello() : String = \"hello\"\n"),
    write(Dir, "app/main.ern", "export fn main() : Unit = Io.println(Greet.hello())\n"),
    Library = ["--source-root", Dir ++ "/greet/src", "--build-root", Dir ++ "/greet/build",
               Dir ++ "/greet/src"],
    ?assertEqual(0, ern(["build" | Library])),
    Greet = Dir ++ "/greet/build/greet.erc",
    {ok, Beam} = file:read_file(Greet),
    Refusal = fun(Job, Said) ->
                  iolist_to_binary([Job, ": no module Greet, which Main names: ", Greet, ": ",
                                    Said, "; compile Greet first\n"])
              end,
    Forms = [{fun(Chunk) -> Chunk#{compiler => <<"0.14.0+0a1b">>} end,
              "compiled by ern 0.14.0, and this is ern " ?VERSION},
             {fun(Chunk) -> Chunk#{compiler => <<?VERSION "+another">>} end,
              "compiled by another build of ern " ?VERSION}],
    in_directory(
      Dir ++ "/app",
      fun() ->
              lists:foreach(
                fun({Forged, Said}) ->
                        ok = file:write_file(Greet, ern_helpers:forge(Beam, Forged)),
                        ?assertEqual({1, Refusal("ern build", Said)},
                                     said(["build", "--load-path", "../greet/build",
                                           "main.ern"])),
                        ?assertNot(filelib:is_regular("main.erc")),
                        ?assertEqual({1, Refusal("ern doc", Said)},
                                     said(["doc", "--load-path", "../greet/build", "main.ern"]))
                end, Forms)
      end),
    ?assertEqual(0, ern(["build" | Library])),
    in_directory(Dir ++ "/app",
                 fun() ->
                         ?assertEqual(0, ern(["build", "--load-path", "../greet/build",
                                              "main.ern"])),
                         ?assertEqual(0, ern(["doc", "--load-path", "../greet/build",
                                              "main.ern"]))
                 end).

%% report §11, §11.1: what a dependency's compiled form records beside its
%% interface, the modules it uses and the source it was compiled from, is
%% read only once the build that wrote it is tested: `ern build --verbose`
%% says no `read` of a form another build wrote, which it refuses; and a
%% form whose source's path is no text, or no UTF-8, or whose modules used
%% or definitions referenced are no list of pairs, is refused as a form the
%% build cannot read, naming the build it records. A regression test: the
%% build said `read Greet` and then refused Greet, and such a form ended
%% the build with an internal error, or, its references no list, was read
dependency_build_tested_first_test() ->
    Dir = tmp(),
    write(Dir, "greet/src/greet.ern", "export fn hello() : String = \"hello\"\n"),
    write(Dir, "app/main.ern", "export fn main() : Unit = Io.println(Greet.hello())\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/greet/src",
                         "--build-root", Dir ++ "/greet/build", Dir ++ "/greet/src"])),
    Greet = Dir ++ "/greet/build/greet.erc",
    {ok, Beam} = file:read_file(Greet),
    Another = "compiled by another build of ern " ?VERSION,
    Forms = [{#{compiler => <<"0.14.0+0a1b">>},
              "compiled by ern 0.14.0, and this is ern " ?VERSION},
             {#{compiler => <<"9.9.9+00">>, source_path => 42},
              "compiled by ern 9.9.9, and this is ern " ?VERSION},
             {#{source_path => 42}, Another},
             {#{source_path => <<255, 254>>}, Another},
             {#{deps => 42}, Another},
             {#{deps => [x]}, Another},
             {#{references => 42}, Another}],
    in_directory(
      Dir ++ "/app",
      fun() ->
              lists:foreach(
                fun({Records, Said}) ->
                        ok = file:write_file(Greet, ern_helpers:forge(Beam, fun(Chunk) ->
                                                                                maps:merge(Chunk,
                                                                                           Records)
                                                                            end)),
                        ?assertEqual({1, iolist_to_binary(
                                           ["source root .\nbuild root .\n",
                                            "ern build: no module Greet, which Main names: ", Greet,
                                            ": ", Said, "; compile Greet first\n"])},
                                     said(["build", "--verbose", "--load-path", "../greet/build",
                                           "main.ern"]))
                end, Forms)
      end).

%% report §11.1: the cleanup keeps a compiled form whose records are not of
%% their kind, its source's path no text, as one this build of `ern` cannot
%% read, and removes a stale one that another build wrote, as it removes
%% any stale form. A regression test: the first ended the build with an
%% internal error
cleanup_keeps_unread_records_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", hello()),
    write(Dir, "src/util.ern", "export fn one() : Int = 1\n"),
    Build = ["build", "--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(Build)),
    Util = Dir ++ "/build/util.erc",
    {ok, Beam} = file:read_file(Util),
    ok = file:delete(Dir ++ "/src/util.ern"),
    Forged = fun(Records) ->
                     ok = file:write_file(Util, ern_helpers:forge(Beam, fun(Chunk) ->
                                                                            maps:merge(Chunk,
                                                                                       Records)
                                                                        end))
             end,
    Forged(#{source_path => 42}),
    ?assertEqual({0, <<>>}, said(Build)),
    ?assert(filelib:is_regular(Util)),
    Forged(#{compiler => <<"0.14.0+0a1b">>}),
    ?assertEqual({0, <<"removed ", (list_to_binary(Util))/binary, "\n">>}, said(Build)).

%% report §11, §11.1: a build that will not write over a .erc that holds
%% another module writes the namespace the form holds in the job's own
%% escape, since a .erc may come from anywhere. A regression test: the
%% namespace reached the terminal as the form held it
held_another_escaped_test() ->
    Dir = tmp(),
    write(Dir, "src/greet.ern", "export fn hello() : String = \"hello\"\n"),
    Build = ["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/build",
             Dir ++ "/src/greet.ern"],
    ?assertEqual(0, ern(Build)),
    Greet = Dir ++ "/build/greet.erc",
    {ok, Beam} = file:read_file(Greet),
    ok = file:write_file(Greet, ern_helpers:forge(Beam, fun(#{interface := Interface} = Chunk) ->
                                                            Chunk#{interface =>
                                                                       setelement(2, Interface,
                                                                                  ['G\e[2J'])}
                                                        end)),
    ?assertEqual({1, iolist_to_binary(["ern build: ", Greet, " holds G\\x1B[2J, not Greet;"
                                       " remove it to build Greet there\n"])},
                 said(Build)).

%% report §11.1: path components below the root are words joined by single
%% `_`, each a lowercase letter then lowercase letters and digits
path_shape_test() ->
    Dir = tmp(),
    File = write(Dir, "Net/http.ern", hello()),
    {1, Upper} = said(["build", "--source-root", Dir, File]),
    ?assertMatch({_, _}, binary:match(Upper, <<"Net/http.ern: path component `Net` must be"
                                               " lowercase">>)),
    ?assertNot(filelib:is_regular(filename:join(Dir, "Net/http.erc"))),
    WordsDir = tmp(),
    ?assertEqual(0, ern(["build", "--source-root", WordsDir,
                         write(WordsDir, "http_server.ern", hello())])),
    ?assert(filelib:is_regular(filename:join(WordsDir, "http_server.erc"))),
    %% a word begins with a letter, and a `_` stands between two words
    lists:foreach(fun(Name) ->
                      WrongDir = tmp(),
                      {Status, Said} = said(["build", "--source-root", WrongDir,
                                             write(WrongDir, Name ++ ".ern", hello())]),
                      ?assertMatch({Name, 1, {_, _}},
                                   {Name, Status,
                                    binary:match(Said, <<"must be words joined by `_`">>)}),
                      ?assertNot(filelib:is_regular(filename:join(WrongDir, Name ++ ".erc")))
                  end, ["9x", "http_2", "_http", "http_", "ordered__set"]).

%% report §4.2, §11.2: `word_count.ern` provides `WordCount`, which another
%% module names, `ern run` finds by its namespace, and `ern doc` writes at
%% its path; the compiled module is `ern@word_count`, the path with `@`
words_name_a_segment_test() ->
    Dir = tmp(),
    write(Dir, "src/word_count.ern", "export fn size() : Int = 2\n"),
    write(Dir, "src/net/http_client.ern", "export fn port() : Int = 80\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Int.toString(WordCount.size() + Net.HttpClient.port()))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assert(filelib:is_regular(filename:join(Dir, "build/word_count.erc"))),
    ?assert(filelib:is_regular(filename:join(Dir, "build/net/http_client.erc"))),
    ?assertEqual(0, ern_err(["run", Dir ++ "/build/main.erc"])),
    ?assertMatch({_, _}, said_text(<<"82\n">>)),
    ?assertEqual(0, ern(["doc", "--build-root", Dir ++ "/pages", Dir ++ "/src"])),
    ?assert(filelib:is_regular(filename:join(Dir, "pages/word_count.md"))),
    ?assert(filelib:is_regular(filename:join(Dir, "pages/net/http_client.md"))),
    ?assertEqual("word_count", ern_namespace:module_path(['WordCount'])),
    ?assertEqual('ern@net@http_client', ern_namespace:erlang_module(['Net', 'HttpClient'])).

%% report §11.1, §3.10: a module depends on each module that declares a type
%% the interface of a module it depends on names, so a type reached through
%% another module's function is declared where it is used: `==` on a value
%% holding a function is refused, a field of it selects, the `.erc` records
%% the declaring module, and a change to that module's interface compiles
%% the dependent again. A regression test: the checker was given the
%% interfaces of the modules a source named alone, read a type it had no
%% declaration for as a built-in one, and let `==` through (the log's *A
%% Type Reached Through Another Module's Interface*)
reached_interface_test() ->
    Dir = tmp(),
    write(Dir, "src/boxes.ern", "export type Box = Box(f : (Int) -> Int)\n"),
    write(Dir, "src/maker.ern", "export fn make() : Boxes.Box = Boxes.Box(f = fn(n) = n + 1)\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Bool.toString(Maker.make() == Maker.make()))\n"),
    BuildCommand = ["build", "--build-root", Dir ++ "/build", Dir ++ "/src"],
    {1, Compared} = said(BuildCommand),
    ?assertMatch({_, _}, binary:match(Compared, <<"`==` is not defined on Boxes.Box">>)),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Int.toString(Maker.make().f(1)))\n"),
    ?assertEqual(0, ern(BuildCommand)),
    ?assertEqual({0, <<"2\n">>}, said(["run", Dir ++ "/build/main.erc"])),
    {ok, Beam} = file:read_file(filename:join(Dir, "build/main.erc")),
    {ok, #{deps := DependencyHashes}} = ern_interface:read(Beam),
    ?assertEqual([['Boxes'], ['Maker']],
                 lists:sort([Dependency || {Dependency, _} <- DependencyHashes])),
    write(Dir, "src/boxes.ern", "export type Box = Box(f : Int)\n"),
    write(Dir, "src/maker.ern", "export fn make() : Boxes.Box = Boxes.Box(f = 1)\n"),
    {1, Changed} = said(BuildCommand),
    ?assertMatch({_, _}, binary:match(Changed, <<"main.ern:2:">>)).

%% report §11.1: directory mode passes over a file or directory whose name
%% begins with a dot, as Emacs's lock file, a dangling link named `.#` and
%% the file's name. A regression test, written after the fix, of a lock
%% file that stopped `make`; a name beginning with `#` ends in `#` and is
%% no `.ern`, so it is not covered.
dot_names_passed_over_test() ->
    Dir = tmp(),
    write(Dir, "main.ern", hello()),
    ok = file:make_symlink("someone@host.4242", filename:join(Dir, ".#main.ern")),
    write(Dir, ".cache/stale.ern", "not Ernest"),
    ?assertEqual(0, ern(["build", Dir])),
    ?assert(filelib:is_regular(filename:join(Dir, "main.erc"))),
    ?assertNot(filelib:is_regular(filename:join(Dir, ".cache/stale.erc"))).

%% report §11.1, §4.2: the segment a path component names is the one the
%% path check accepts, since the shell's `:load` completion asks for it
%% rather than restating the rule; a regression test of the one owner
segment_test() ->
    ?assertEqual({ok, "Http"}, ern_namespace:segment("http")),
    ?assertEqual({ok, "V2"}, ern_namespace:segment("v2")),
    ?assertEqual({ok, "HttpServer"}, ern_namespace:segment("http_server")),
    ?assertEqual(error, ern_namespace:segment("Net")),
    ?assertEqual(error, ern_namespace:segment("9x")),
    ?assertEqual(error, ern_namespace:segment("http_2")).

%% report §11.1, §11.4: the sweeps of `ern build` and `ern doc` pass over
%% a name under the build root that is not UTF-8, a `.erc`'s and a
%% document's,
%% and the host says nothing of it. A regression test: the host printed
%% its own WARNING REPORT during `ern build` and `ern doc`
sweep_passes_over_a_name_not_utf8_test() ->
    Dir = tmp(),
    write(Dir, "src/util.ern", "export let u : Int = 1\n"),
    ok = filelib:ensure_path(Dir ++ "/build"),
    [ok = file:write_file(<<(list_to_binary(Dir))/binary, "/build/caf", 16#e9, Extension/binary>>,
                          <<>>)
     || Extension <- [<<".erc">>, <<".md">>]],
    Given = " --source-root " ++ Dir ++ "/src --build-root " ++ Dir ++ "/build " ++ Dir ++ "/src",
    Output = os:cmd("bin/ern build" ++ Given ++ " 2>&1; echo status $?; bin/ern doc" ++ Given
                    ++ " 2>&1; echo status $?"),
    ?assertEqual("status 0\nstatus 0\n", Output).

%% report §11.1: in a directory build, a module whose dependency is
%% refused fails alone, and every other module is compiled and its errors
%% reported. A regression test: a stale `util.erc` that `a.ern` used
%% stopped the build before `y.ern`'s type error was reported
refused_dependency_fails_its_module_alone_test() ->
    Dir = tmp(),
    Util = write(Dir, "src/util.ern", "export let u : Int = 1\n"),
    Build = ["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/build",
             Dir ++ "/src"],
    ?assertEqual(0, ern(Build)),
    ok = file:delete(Util),
    write(Dir, "src/a.ern", "export let a : Int = Util.u\n"),
    write(Dir, "src/y.ern", "export let y : Int = \"no\"\n"),
    ?assertEqual(1, ern_err(Build)),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"y.ern:1:22: [type-mismatch] the value does not"
                                                " have the declared type">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"ern build: no module Util, which A names: ">>)).

%% report §11.1, §11.6: in a directory build or format a path that breaks
%% the path shape fails its file alone, named from the working directory,
%% and the other modules are built or laid out. A regression test: the
%% first such path stopped the job, and nothing was compiled or laid out
misnamed_path_fails_its_file_alone_test() ->
    Dir = tmp(),
    write(Dir, "src/Sub/ok.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/Bad.ern", "export fn h() : Int = 3\n"),
    write(Dir, "src/good.ern", "export fn g() : Int = 2\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assert(filelib:is_regular(Dir ++ "/build/good.erc")),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"src/Bad.ern: path component `Bad`">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"src/Sub/ok.ern: path component `Sub`">>)),
    write(Dir, "loose/Bad.ern", "fn h() = 3\n"),
    Loose = write(Dir, "loose/good.ern", "fn g( x) = x\n"),
    ?assertEqual(1, ern_err(["format", Dir ++ "/loose"])),
    ?assertEqual({ok, <<"fn g(x) =\n    x\n">>}, file:read_file(Loose)).

%% report §11.7: a `--load-path`, `--source-root` or `--config-dir` that
%% names no directory is refused, naming it, and `ern config`'s
%% `--config-dir` names the one it makes. A regression test: each was
%% taken without a word
missing_directory_refused_test() ->
    Dir = tmp(),
    Source = write(Dir, "main.ern", "export fn main() : Unit = Unit\n"),
    Missing = filename:join(Dir, "nowhere"),
    [begin
         ?assertEqual(1, ern_err(Job ++ [Option, Missing] ++ Rest)),
         ?assertMatch({_, _}, said_text(list_to_binary(Missing ++ ": no such file or directory,"
                                                       " which " ++ Option ++ " names")))
     end || {Job, Option, Rest} <- [{["build"], "--load-path", [Source]},
                                    {["build"], "--source-root", [Source]},
                                    {["run"], "--config-dir", [Source]}]],
    ?assertEqual(0, ern_err(["config", "--config-dir", Missing])),
    ?assert(filelib:is_dir(Missing)).

%% report §11.1: a module left uncompiled because a module it uses failed
%% is said in a line of its own, and one left uncompiled because a module
%% it uses was itself left uncompiled says so. A regression test: it was
%% passed over in silence, and only the dependency's error was shown; and
%% the second said `which failed` of a module that had not
uncompiled_dependent_is_said_test() ->
    Dir = tmp(),
    write(Dir, "src/util.ern", "export fn f() : Int = \"x\"\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Util.f()))\n"),
    write(Dir, "src/top.ern", "export fn top() : Unit = Main.main()\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"ern build: Main is not compiled, since it names Util, which"
                                     " failed\n">>)),
    ?assertMatch({_, _}, said_text(<<"ern build: Top is not compiled, since it names Main, which is"
                                     " not compiled\n">>)).

%% report §11: a link where `ern build` writes a `.erc` is replaced by the
%% module, and what the link named is left as it was. A regression test:
%% the build wrote through a link planted in the build tree
build_replaces_a_link_test() ->
    Dir = tmp(),
    write(Dir, "src/util.ern", "export fn one() : Int = 1\n"),
    write(Dir, "victim/notes.txt", "mine\n"),
    ok = file:make_symlink("../victim/notes.txt", filename:join(Dir, "src/util.erc")),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    ?assertEqual({ok, <<"mine\n">>}, file:read_file(filename:join(Dir, "victim/notes.txt"))),
    ?assertMatch({ok, #file_info{type = regular}},
                 file:read_link_info(filename:join(Dir, "src/util.erc"))).

%% report §11.1, §11.2: `ern run` checks a module against the installed
%% standard library whatever the working directory, the library's own
%% source root among them. A regression test: run from `src/stdlib/`, every
%% program was refused as compiled against another standard library
run_in_the_stdlib_root_test() ->
    Dir = tmp(),
    File = write(Dir, "hello.ern", hello()),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual({0, <<"hello, world\n">>},
                 in_directory("src/stdlib",
                              fun() -> said(["run", filename:join(Dir, "hello.erc")]) end)).

%% report §11.1: single-file mode with no --source-root uses the current
%% directory, so `ern build a.ern` in a project's directory works
default_root_test() ->
    Dir = tmp(),
    write(Dir, "hello.ern", hello()),
    in_directory(Dir, fun() -> ?assertEqual(0, ern(["build", "hello.ern"])) end),
    ?assert(filelib:is_regular(filename:join(Dir, "hello.erc"))).

%% report §11.2: `ern run` given a module's source says to build it first,
%% and given any other file that is no `.erc` says only that; report
%% §11.7: a source whose path holds a space stands in the command between
%% single quotes. A regression test: the source was refused without the
%% step that was missing; the quotes written before the code, which wrote
%% the path as it is
run_a_source_test() ->
    Dir = tmp(),
    Source = write(Dir, "greet.ern", hello()),
    Spaced = write(Dir, "a greeting.ern", hello()),
    Notes = write(Dir, "notes.txt", "x\n"),
    {1, Built} = said(["run", Source]),
    ?assertMatch({_, _}, binary:match(Built, iolist_to_binary([" does not end in .erc; build it"
                                                               " first: ern build ", Source]))),
    ?assertEqual(refusal("run", Spaced ++ " does not end in .erc; build it first: ern build '"
                                ++ Spaced ++ "'"),
                 said(["run", Spaced])),
    ?assertEqual(refusal("run", Notes ++ " does not end in .erc"), said(["run", Notes])).

%% report §11.1: in single-file mode without --source-root a file's
%% namespace is its path from the current directory; a directory of it
%% that breaks the path shape is refused with the source root that leaves
%% it out of the namespace, the deepest such, by `ern build` and `ern doc`
%% alike, and the file's own name with none. A regression test: the
%% refusal named no root
single_file_root_test() ->
    Dir = tmp(),
    write(Dir, "app/net/http.ern", "export let port : Int = 80\n"),
    write(Dir, "tA/main.ern", hello()),
    write(Dir, "a/Bc/De/main.ern", hello()),
    write(Dir, "ok/Main.ern", hello()),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern(["build", "app/net/http.ern"])),
        {ok, Beam} = file:read_file("app/net/http.erc"),
        ?assertMatch({ok, #{interface := #interface{namespace = ['App', 'Net', 'Http']}}},
                     ern_interface:read(Beam)),
        [?assertMatch({_, 1, {_, _}}, said_holding(Args, Refusal))
         || {Args, Refusal} <-
                [{["build", "tA/main.ern"],
                  <<"tA/main.ern: path component `tA` must be lowercase; --source-root tA"
                    " leaves it out of the namespace">>},
                 {["doc", "tA/main.ern"], <<"; --source-root tA leaves it out">>},
                 {["build", "a/Bc/De/main.ern"],
                  <<"path component `De` must be lowercase; --source-root a/Bc/De leaves">>},
                 {["build", "ok/Main.ern"], <<"path component `Main` must be lowercase\n">>}]]
    end).

%% report §11.1, §11.7: the source root a single file's refusal names
%% after --source-root is a word a shell reads back as the path, between
%% single quotes where it holds a space; one that needs none, as it is,
%% is single_file_root_test's. A regression test: the root was written bare
single_file_root_quoted_test() ->
    Dir = tmp(),
    write(Dir, "My Projects/hello.ern", hello()),
    in_directory(Dir, fun() ->
        ?assertMatch({_, 1, {_, _}},
                     said_holding(["build", "My Projects/hello.ern"],
                                  <<"My Projects/hello.ern: path component `My Projects` must be"
                                    " lowercase; --source-root 'My Projects' leaves it out of"
                                    " the namespace">>))
    end).

%%
%% The load path and the libraries, report §11.1, §11.2
%%

%% The fenced code blocks of Appendix D, in order.
appendix_d_blocks() ->
    {ok, Report} = file:read_file("report/library.md"),
    [_, AfterD] = binary:split(Report, <<"## Appendix D.">>),
    [AppendixD | _] = binary:split(AfterD, <<"## Appendix E.">>),
    Parts = binary:split(AppendixD, <<"```">>, [global]),
    [strip_fence_line(Part) || {Index, Part} <- lists:zip(lists:seq(1, length(Parts)), Parts),
                               Index rem 2 =:= 0].

strip_fence_line(Block) ->
    [_Info, Code] = binary:split(Block, <<"\n">>),
    Code.

%% report Appendix D, §11.1, §11.2, §4.7: the foreign library Appendix D
%% writes out is compiled as a root of its own, a program is compiled
%% against its interface with --load-path and run with it, and prints what
%% the appendix's main says
appendix_d_library_test() ->
    Dir = tmp(),
    [Library, Main | _] = appendix_d_blocks(),
    write(Dir, "lib/ets.ern", Library),
    write(Dir, "src/main.ern", Main),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build/lib", Dir ++ "/lib"])),
    ?assertEqual(0, ern(["build", "--load-path", Dir ++ "/build/lib", "--build-root",
                         Dir ++ "/build/src", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", "--load-path", Dir ++ "/build/lib",
                         Dir ++ "/build/src/main.erc"])),
    ?assertEqual(<<"1\n">>, captured()).

%% report Appendix D, Appendix G.1: the library Appendix D writes out is
%% src/libs/ets/ets.ern line for line, its comments and doc blocks aside,
%% which the appendix writes shorter than the source's. A regression test,
%% written after the appendix had left `owned` out, and `new` and
%% `contains` as they had been; the doc blocks are not held
appendix_d_is_the_library_test() ->
    [Listed | _] = appendix_d_blocks(),
    {ok, Source} = file:read_file("src/libs/ets/ets.ern"),
    ?assertEqual(code_lines(Source), code_lines(Listed)).

%% A source's lines of code, each blank line, comment and doc block's line
%% left out.
code_lines(Source) ->
    [Line || Line <- binary:split(Source, <<"\n">>, [global]),
             Trimmed <- [string:trim(Line)],
             Trimmed =/= <<>>, string:prefix(Trimmed, <<"//">>) =:= nomatch].

%% A module of the host's, its one function exported and given as its
%% text, compiled into the directory Ebin.
compiled_erlang(Ebin, Module, Export, Function) ->
    Source = write(tmp(), Module ++ ".erl",
                   ["-module(", Module, ").\n-export([", Export, "]).\n", Function, "\n"]),
    ok = filelib:ensure_path(Ebin),
    {ok, _} = compile:file(Source, [{outdir, Ebin}]),
    ok.

%% report §11.2, §8.4: an Erlang module a `foreign fn` names is found as a
%% `.beam` in a directory of the load path. A regression test: nothing put a
%% user's own Erlang module where the host could find it
foreign_beam_on_load_path_test() ->
    Dir = tmp(),
    compiled_erlang(Dir ++ "/beams", "ern_cli_helper", "twice/1", "twice(N) -> 2 * N."),
    write(Dir, "src/main.ern",
          "foreign fn twice(n : Int) : Int = \"ern_cli_helper:twice/1\"\n"
          "export fn main() : Unit = Io.println(Int.toString(twice(21)))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", "--load-path", Dir ++ "/beams", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"42\n">>, captured()).

%% report §12.3, §11: what reaches standard error where a foreign
%% function's module is on the load path and the host cannot load it. Of
%% one whose on_load function fails, the host's warning of the failure
%% once, as the run loads the unit that calls the module, that of the call
%% being a repeat, and the fault with its trace, a raise's. The function of
%% one answers an error and that of the other raises, whose process's crash
%% report is not written; that case written with the code.
%%
%% Of a file the host refuses, the emulator's report of the refusal, which
%% holds the host's reason, as the run loads the unit, at the call and as
%% the cause is worded, each before or after the fault's line, and the
%% fault. The emulator's reports reach the host's logger after it makes
%% them, and one made as the job ends may not be written, so one to three
%% are held: of a file that is no compiled module, `corrupt file
%% header`, and of a copy of another module's, `module name in object code
%% is` that module. Each runs through bin/ern, its standard error the
%% user's, each line's time, each report's and the host's line of its
%% source left out
foreign_unloadable_said_test_() ->
    {timeout, 60, fun foreign_unloadable_said/0}.

foreign_unloadable_said() ->
    Dir = tmp(),
    Beams = Dir ++ "/beams",
    compiled_erlang(Beams, "ern_cli_on_load", "seven/0",
                    "-on_load(init/0).\ninit() -> {error, {load_failed, \"no NIF here\"}}.\n"
                    "seven() -> 7."),
    compiled_erlang(Beams, "ern_cli_raising", "seven/0",
                    "-on_load(init/0).\ninit() -> error(no_library).\nseven() -> 7."),
    write(Beams, "ern_cli_junk.beam", "not a beam file"),
    compiled_erlang(Dir ++ "/real", "ern_cli_real", "seven/0", "seven() -> 7."),
    {ok, _} = file:copy(Dir ++ "/real/ern_cli_real.beam", Beams ++ "/ern_cli_copy.beam"),
    [write(Dir, "src/" ++ Name ++ ".ern",
           ["foreign fn seven() : Int = \"", Module, ":seven/0\"\n"
            "export fn main() : Unit = Io.println(Int.toString(seven()))\n"])
     || {Name, Module} <- [{"failing", "ern_cli_on_load"}, {"raising", "ern_cli_raising"},
                           {"junk", "ern_cli_junk"}, {"copy", "ern_cli_copy"}]],
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Said = fun(Name) ->
               Written = os:cmd("bin/ern run --load-path " ++ Beams ++ " " ++ Dir ++ "/build/"
                                ++ Name ++ ".erc 2>&1 >/dev/null; echo $?"),
               Unstamped = re:replace(Written, "^\\d{4}-\\d\\d-\\d\\dT[0-9:.]{12}Z", "Z",
                                      [multiline, global, {return, binary}]),
               Headed = re:replace(Unstamped, "^(Z =(WARNING|ERROR) REPORT====) .* ===$", "\\1",
                                   [multiline, global, {return, binary}]),
               re:replace(Headed, "^beam/beam_load\\.c\\(\\d+\\)", "beam/beam_load.c(N)",
                          [multiline, global, {return, binary}])
           end,
    %% a report's further lines begin with a space, as the host lays a term out
    [?assertEqual({1, iolist_to_binary(["Z ", Main, ".main faulted: foreign function ", Module,
                                        ":seven/0: ", Module, "'s on_load function failed\n"
                                        "    ", Module, ":seven/0\n    ", Main, ".seven:1\n"
                                        "    ", Main, ".main:2\n1\n"])},
                  {length(binary:matches(Written, <<"=WARNING REPORT====">>)),
                   re:replace(Written, ["^Z =WARNING REPORT====\n"
                                        "The on_load function for module ", Module, " returned:\n",
                                        Reason, ".*\n( .*\n)*"],
                              "", [multiline, global, {return, binary}])})
     || {Name, Main, Module, Reason} <- [{"failing", "Failing", "ern_cli_on_load",
                                          "{error,{load_failed,\"no NIF here\"}}"},
                                         {"raising", "Raising", "ern_cli_raising",
                                          "{no_library,\\["}],
        Written <- [Said(Name)]],
    Refused = fun(Module, Reason) ->
                      iolist_to_binary(["Z =ERROR REPORT====\nbeam/beam_load.c(N): Error loading"
                                        " module ", Module, ":\n  ", Reason, "\n"])
              end,
    [?assertEqual({true, iolist_to_binary(["Z ", Main, ".main faulted: foreign function ", Module,
                                           ":seven/0: the host cannot load ", Module, ".beam\n"
                                           "    ", Module, ":seven/0\n    ", Main, ".seven:1\n"
                                           "    ", Main, ".main:2\n1\n"])},
                  {lists:member(length(binary:matches(Written, Refusal)), [1, 2, 3]),
                   binary:replace(Written, Refusal, <<>>, [global])})
     || {Name, Main, Module, Reason} <- [{"junk", "Junk", "ern_cli_junk", "corrupt file header"},
                                         {"copy", "Copy", "ern_cli_copy",
                                          "module name in object code is ern_cli_real"}],
        Written <- [Said(Name)],
        Refusal <- [Refused(Module, Reason)]].

%% report §11, §12.3: a module's `on_load` warning is written where it says
%% something new, a text written before the last among them, and dropped
%% where it repeats the last. The module's function answers what a file
%% holds, which the test changes between the program's calls: a call waits
%% for a line of standard input, and the test gives the next once it has
%% read the warning of the last, so that they come in one order. Each call
%% stands in a process of its own, which faults. The last call's warning
%% repeats, with nothing to wait for. Written with the code
failed_on_load_anew_test_() ->
    {timeout, 60, fun failed_on_load_anew/0}.

failed_on_load_anew() ->
    Dir = tmp(),
    Beams = Dir ++ "/beams",
    Fails = fun(Reason) -> write(Dir, "reason", Reason) end,
    compiled_erlang(Beams, "ern_cli_changing", "seven/0",
                    ["-on_load(init/0).\n"
                     "init() ->\n    {ok, Reason} = file:read_file(\"", Dir, "/reason\"),\n"
                     "    {error, {load_failed, binary_to_list(Reason)}}.\n"
                     "seven() -> 7."]),
    write(Dir, "src/changing.ern",
          "foreign fn seven() : Int = \"ern_cli_changing:seven/0\"\n"
          "\n"
          "fn called() : Unit = Io.println(Int.toString(seven()))\n"
          "\n"
          "export fn main() : Unit receiving Down =\n"
          "    match Io.readLine() {\n"
          "        Some(\"call\") -> {\n"
          "            monitor(Process.fromAddress(spawn(called)), fn(down) = down);\n"
          "            receive { _ -> main() }\n"
          "        }\n"
          "      | _ -> Unit\n"
          "    }\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Fails("first"),
    Run = open_port({spawn_executable, "bin/ern"},
                    [{args, ["run", "--load-path", Beams, Dir ++ "/build/changing.erc"]},
                     exit_status, stderr_to_stdout, binary]),
    Loaded = warned(Run, <<>>, ["first"]),
    Fails("second"),
    true = port_command(Run, "call\n"),
    Changed = warned(Run, Loaded, ["first", "second"]),
    Fails("first"),
    true = port_command(Run, "call\n"),
    Back = warned(Run, Changed, ["first", "second", "first"]),
    true = port_command(Run, "call\nend\n"),
    {Status, Written} = ended(Run, Back),
    Faults = binary:matches(Written, <<"ern_cli_changing's on_load function failed\n">>),
    ?assertEqual({0, ["first", "second", "first"], 3},
                 {Status, warnings(Written), length(Faults)}).

%% What Run wrote, Written its beginning, once it holds the warnings of
%% Reasons, or more; a run that ends before fails the test.
warned(Run, Written, Reasons) ->
    case warnings(Written) of
        Warnings when length(Warnings) >= length(Reasons) ->
            ?assertEqual(Reasons, Warnings),
            Written;
        _ ->
            receive
                {Run, {data, Data}} -> warned(Run, <<Written/binary, Data/binary>>, Reasons);
                {Run, {exit_status, Status}} -> error({ended, Status, Written})
            end
    end.

%% The status Run ended with, and all it wrote, Written its beginning.
ended(Run, Written) ->
    receive
        {Run, {data, Data}} -> ended(Run, <<Written/binary, Data/binary>>);
        {Run, {exit_status, Status}} -> {Status, Written}
    end.

%% The reason in each of the host's warnings of ern_cli_changing's failed
%% `on_load`, in their order.
warnings(Written) ->
    case re:run(Written, "=WARNING REPORT==== .* ===\n"
                         "The on_load function for module ern_cli_changing returned:\n"
                         "{error,{load_failed,\"(.*)\"}}\n",
                [global, {capture, all_but_first, list}]) of
        {match, Warnings} -> [Reason || [Reason] <- Warnings];
        nomatch -> []
    end.

%% report §11: the filter of a job's reports answers two warnings of one
%% text that two processes log at once as one, `ignore` being the handlers'
%% to write; writes a warning where the job's table has ended, and raises
%% nothing, which would take the filter out; and drops no crash of the
%% host's loader's own but the one of an `on_load` function's process.
%% Written with the code
failed_on_load_filter_test() ->
    Warning = #{msg => {report, #{label => {error_logger, warning_msg},
                                  format => "The on_load function for module ~s returned:~n~P\n",
                                  args => [ern_cli_gone, {error, gone}, 10]}}},
    Warned = ets:new(warned, [public]),
    Loggers = [spawn_monitor(fun() ->
                                 receive go -> exit(ern_cli:said_otherwise(Warning, Warned)) end
                             end) || _ <- lists:seq(1, 50)],
    [Logger ! go || {Logger, _} <- Loggers],
    Answers = [receive {'DOWN', Ref, process, _, Answer} -> Answer end || {_, Ref} <- Loggers],
    ?assertEqual([ignore | lists:duplicate(49, stop)], lists:sort(Answers)),
    Crash = fun(Function) ->
                ern_cli:said_otherwise(
                    #{msg => {"Error in process ~p with exit value:~n~p~n",
                              [self(), {boom, [{ern_cli_gone, init, 0, []},
                                               {code_server, Function, 1, []}]}]},
                      meta => #{error_logger => #{emulator => true}}}, Warned)
            end,
    ?assertEqual([stop, ignore],
                 [Crash('-schedule_on_load/4-fun-0-'), Crash('-handle_call/3-fun-0-')]),
    true = ets:delete(Warned),
    ?assertEqual(ignore, ern_cli:said_otherwise(Warning, Warned)).

%% report §11.2, §8.4: `--libs-dir dir` adds the `ebin` directory of each
%% application under `dir`, one named `name-version` and one `name`, so
%% that a `foreign fn` finds its module there, under `ern run` and under
%% `ern test`; a directory with no `ebin` and a file beside them add
%% nothing. Each job's module is one of its own, since a module the host
%% has loaded stays loaded after the job that found it. The shell's is
%% ern_shell_tests' libs_dir_in_the_shell. Written after the code, so a regression test.
%% Not covered: a node's `--libs-dir`, a bare node's among them, which
%% takes the load path a program's run takes
libs_dir_test() ->
    Dir = tmp(),
    Libs = Dir ++ "/lib",
    compiled_erlang(Libs ++ "/helper-1.0/ebin", "ern_cli_libs_helper", "twice/1",
                    "twice(N) -> 2 * N."),
    compiled_erlang(Libs ++ "/other/ebin", "ern_cli_libs_other", "three/0", "three() -> 3."),
    ok = filelib:ensure_path(Libs ++ "/notes"),
    write(Libs, "README", "no application\n"),
    write(Dir, "src/main.ern",
          "foreign fn twice(n : Int) : Int = \"ern_cli_libs_helper:twice/1\"\n"
          "foreign fn three() : Int = \"ern_cli_libs_other:three/0\"\n"
          "export fn main() : Unit = Io.println(Int.toString(twice(three() * 7)))\n"),
    Tested = Dir ++ "/tested",
    compiled_erlang(Tested ++ "/checks-0.2.1/ebin", "ern_cli_libs_checks", "four/0",
                    "four() -> 4."),
    write(Dir, "src/checked.ern",
          "foreign fn four() : Int = \"ern_cli_libs_checks:four/0\"\n\n"
          "let found : Test.Case(Never) =\n"
          "    Test.Case(name = \"found\", run = fn() = Test.equal(four(), 4))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["run", "--libs-dir", Libs, Dir ++ "/build/main.erc"])),
    ?assertEqual(0, ern_err(["test", "--libs-dir", Tested, Dir ++ "/build/checked.erc"])),
    ?assertEqual(<<"42\nfound: passed\n1 case, 0 failed\n">>, captured()),
    ?assertEqual([Libs ++ "/helper-1.0/ebin", Libs ++ "/other/ebin" | ern_tree:libraries()],
                 ern_build:directories(ern_build:load_path([{libs_dir, Libs}]))).

%% report §11.2: the host finds an application's `priv` beside its `ebin`
%% under `--libs-dir`, and beside a directory named `ebin` that
%% `--load-path` names, the application named by the directory that holds
%% it; a `--load-path` directory of another name has none by the name of the
%% directory that holds it, and one by its own, `plum`, where no `ebin` has
%% that name. The build of a library of the toolchain's holds none, so that
%% a program's application of its name, `json`, is found. A foreign function
%% of each application's asks the host for its `priv`, an application's name
%% apart for each, since the host holds a job's path while it runs. Written
%% after the code, but for `json`, a regression test
priv_beside_ebin_test() ->
    Dir = tmp(),
    Applications = [{"apple", "lib/apple-1.0/ebin", ["--libs-dir", Dir ++ "/lib"]},
                    {"json", "lib/json-1.0/ebin", ["--libs-dir", Dir ++ "/lib"]},
                    {"pear", "pear/ebin", ["--load-path", Dir ++ "/pear/ebin"]},
                    {"quince", "quince/beams", ["--load-path", Dir ++ "/quince/beams"]},
                    {"plum", "flat/plum", ["--load-path", Dir ++ "/flat/plum"]}],
    [begin
         Ebin = filename:join(Dir, Beams),
         compiled_erlang(Ebin, "ern_cli_priv_" ++ Name, "dir/0",
                         ["dir() ->\n    case code:priv_dir(", Name, ") of\n"
                          "        {error, Error} -> atom_to_binary(Error);\n"
                          "        Priv -> list_to_binary(Priv)\n    end."]),
         ok = filelib:ensure_path(filename:join(filename:dirname(Ebin), "priv")),
         write(Dir, "src/priv_" ++ Name ++ ".ern",
               ["foreign fn dir() : String = \"ern_cli_priv_", Name, ":dir/0\"\n"
                "export fn main() : Unit = Io.println(dir())\n"])
     end || {Name, Beams, _} <- Applications],
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual([{0, iolist_to_binary([Dir, "/lib/apple-1.0/priv\n"])},
                  {0, iolist_to_binary([Dir, "/lib/json-1.0/priv\n"])},
                  {0, iolist_to_binary([Dir, "/pear/priv\n"])},
                  {0, <<"bad_name\n">>},
                  {0, iolist_to_binary([Dir, "/flat/plum/priv\n"])}],
                 [said(["run" | Option] ++ [Dir ++ "/build/priv_" ++ Name ++ ".erc"])
                  || {Name, _, Option} <- Applications]).

%% report §11.2: a module of the host's beside the program's, in a load path
%% directory whose name no `ebin` has, is named by the host by the
%% directory's own path, so that one that goes two directories up from
%% code:which/1 finds the `priv` beside the directory. A regression test: a
%% form of the directory that names no application, given to the host for
%% each, put a segment `.` in the path, and the module landed one too deep
directory_above_a_beam_test() ->
    Dir = tmp(),
    compiled_erlang(Dir ++ "/build", "ern_cli_above", "dir/0",
                    "dir() -> list_to_binary(filename:dirname(filename:dirname("
                    "code:which(?MODULE))))."),
    write(Dir, "src/main.ern",
          "foreign fn dir() : String = \"ern_cli_above:dir/0\"\n"
          "export fn main() : Unit = Io.println(dir())\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({0, iolist_to_binary([Dir, "\n"])}, said(["run", Dir ++ "/build/main.erc"])).

%% report §11.1, §11.2, Appendix G: the build of each library of the
%% toolchain's own ends the load path, so that a program using
%% `Markdown`, which uses `Ansi`, is built, run and tested with no
%% `--load-path`, and `--verbose` says where each was read from, as from
%% any root. Written after the code, so a regression test; the shell's is
%% ern_shell_tests' libraries_in_the_shell, and a bare node's load path is
%% not covered, which is the same function's
libraries_on_load_path_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Int.toString(List.size(Markdown.parse(\"# Title\\n\\nText.\\n\"))))\n"),
    write(Dir, "src/checked.ern",
          "let parsed : Test.Case(Never) =\n"
          "    Test.Case(name = \"parsed\",\n"
          "              run = fn() = Test.equal(List.size(Markdown.parse(\"# Title\\n\")), 1))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(0, ern_err(["test", Dir ++ "/build/checked.erc"])),
    ?assertEqual(<<"2\nparsed: passed\n1 case, 0 failed\n">>, captured()),
    ?assertEqual(0, build_err(["--verbose", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, list_to_binary(["read ", Name, " from ",
                                                              ern_job:shown(File), "\n"])))
     || {Name, File} <- [{"Markdown", ern_tree:build("libs/markdown/markdown.erc")},
                         {"Ansi", ern_tree:build("libs/ansi/ansi.erc")}]].

%% report §11.2: a library's shim is the toolchain's and the host's own, found
%% before a `.beam` of its name on another root of the load path, though the
%% library's build ends that path for its modules. A regression test, written
%% after the code; the shim moved beside its library, where the program's would
%% have been found first. In a host of its own, where the shim is not loaded yet
own_shim_before_a_program_beam_test() ->
    Dir = tmp(),
    compiled_erlang(Dir ++ "/beams", "ern_json", "format/1", "format(_) -> <<\"the program's\">>."),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.print(Json.format(Json.Integer(1)))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual("1\n", os:cmd("bin/ern run --load-path " ++ Dir ++ "/beams " ++ Dir
                               ++ "/build/main.erc")).

%% report §11.1, §11.2: a program's own module of a library's name, at its
%% root, is found before the toolchain's library, whose build ends the load
%% path: `Json.parse` is the program's, which answers an `Int`, and not
%% the library's, which answers an `Either`. Written after the code, so a
%% regression test. The program's `Json`, which the run loads into this
%% host, is taken out after, so that a later test's job here loads the
%% library's
own_module_before_library_test() ->
    try own_module_before_library() after ern_helpers:unloaded('ern@json') end.

own_module_before_library() ->
    Dir = tmp(),
    write(Dir, "src/json.ern", "export fn parse(text : String) : Int = String.size(text)\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Json.parse(\"seven\")))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"5\n">>, captured()).

%% report §4.2: a module is hidden by a module of its namespace alone, and a
%% directory hides nothing: a program's `time/zone.ern` provides `Time.Zone`
%% beside the library's `Time`, so that `Time.Zone.name()` is the program's
%% and `Time.toCivil(0)` the library's, built and run. Written after the
%% code, which found a module by its own path already, so a regression test
module_under_a_library_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/time/zone.ern", "export fn name() : String = \"UTC\"\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    let civil = Time.toCivil(0);\n"
          "    Io.println(Time.Zone.name() <> \" \" <> Int.toString(civil.year))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"UTC 1970\n">>, captured()).

%% The refusal of a program's `ansi.ern`, or of its compiled form, which
%% hides the library Ansi, which the library Markdown uses (Appendix G.3).
hides_ansi(File) ->
    File ++ ": Ansi hides the library Ansi, which the library Markdown names;"
        " give ansi another name".

%% A module's compiled form under the source root Under, written as a
%% build of the toolchain that held no module to the refusal of one that
%% hides a library's would have left it, and found current: compiled in
%% memory as `ern build` compiles a module (ern_build:compiled_in_order/3),
%% which refuses nothing, since the refusal is the job's and comes before
%% the compile. Its source stays.
current_form(Under, Relative, Text) ->
    Source = write(Under, Relative, Text),
    SourceRoot = ern_job:absolute(Under),
    {[#build_module{namespace = Namespace}] = Order, []} =
        ern_build:parse_all([ern_build:module_of(ern_job:absolute(Source), SourceRoot)],
                            SourceRoot, ern_build:load_path_of([SourceRoot])),
    {[], #{Namespace := Beam}} = ern_build:compiled_in_order(Order, SourceRoot, SourceRoot),
    Erc = filename:rootname(Source) ++ ".erc",
    ok = file:write_file(Erc, Beam),
    Erc.

%% report §11.1, §4.2: `ern build` refuses a module whose namespace is that
%% of a library's module another library depends on, where a module in the
%% job's reach uses that library: a program's `ansi.ern` beside a module
%% that uses the library Markdown, which uses the library Ansi. Its refusal
%% is its only error, though it does not parse, and it alone fails, the
%% module that uses it named as not compiled and the other built. Built
%% again with no `.erc` of it, and with one found current, it is refused the
%% same way, and the build writes over nothing; in single-file mode too,
%% where the module itself uses Markdown. Written before the code, which
%% built it, after which the library that used the hidden one never ran
tree_hiding_a_library_refused_test() ->
    Dir = tmp(),
    write(Dir, "ansi.ern", "export fn mine( = 1\n"),
    write(Dir, "other.ern", markdown_user()),
    write(Dir, "main.ern", "export fn main() : Unit = Io.println(Ansi.mine())\n"),
    Built = fun(Args) ->
                {1, Said} = in_directory(Dir, fun() -> said(["build" | Args]) end),
                Said
            end,
    Refused = list_to_binary(["ern build: ", hides_ansi("ansi.ern"), "\n"]),
    Skipped = <<"ern build: Main is not compiled, since it names Ansi, which failed\n">>,
    ?assertEqual(<<Refused/binary, Skipped/binary>>, Built(["."])),
    ?assert(filelib:is_regular(Dir ++ "/other.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/ansi.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/main.erc")),
    ?assertEqual(<<Refused/binary, Skipped/binary>>, Built(["."])),
    Erc = current_form(Dir, "ansi.ern", "export fn mine() : String = \"the program's\"\n"),
    {ok, Form} = file:read_file(Erc),
    Verbose = Built(["--verbose", "."]),
    ?assertMatch(<<"source root .\nbuild root .\n", _/binary>>, Verbose),
    Last = byte_size(Refused) + byte_size(Skipped),
    ?assertEqual(<<Refused/binary, Skipped/binary>>,
                 binary:part(Verbose, byte_size(Verbose) - Last, Last)),
    ?assertEqual({ok, Form}, file:read_file(Erc)),
    ?assertNot(filelib:is_regular(Dir ++ "/main.erc")),
    write(Dir, "ansi.ern",
          "export fn mine() : String = Int.toString(List.size(Markdown.parse(\"x\")))\n"),
    ?assertEqual(Refused, Built(["ansi.ern"])),
    ?assertEqual({ok, Form}, file:read_file(Erc)).

%% report §4.2, §11.1: a program whose job's reach holds no module of a
%% library that depends on Ansi builds its own `ansi.ern`, documents it and
%% runs it: `ern build` of the directory, and `ern doc` of the module and
%% of the directory. Written before the code, which refused it
own_ansi_beside_no_dependent_test() ->
    Dir = tmp(),
    write(Dir, "ansi.ern", "/// The program's own.\nexport fn mine() : Int = 7\n"),
    write(Dir, "main.ern", "export fn main() : Unit = Io.println(Int.toString(Ansi.mine()))\n"),
    in_directory(Dir, fun() ->
                          ?assertEqual(0, ern_err(["build", "."])),
                          ?assertEqual(0, ern_err(["run", "main.erc"])),
                          ?assertEqual(<<"7\n">>, captured()),
                          ?assertEqual(0, ern_err(["doc", "ansi.ern"])),
                          ?assertEqual(0, ern_err(["doc", "."]))
                      end),
    ?assert(filelib:is_regular(filename:join(Dir, "ansi.md"))).

%% A program's module that uses the library Markdown, which uses the
%% library Ansi.
markdown_user() ->
    "export fn main() : Unit = Io.println(Int.toString(List.size(Markdown.parse(\"x\"))))\n".

%% A directory of its own holding `other.ern`, which uses Markdown, and a
%% current compiled form of a program's documented `ansi.ern`.
ansi_beside_markdown() ->
    Dir = tmp(),
    write(Dir, "other.ern", markdown_user()),
    current_form(Dir, "ansi.ern", "/// The program's own.\nexport fn mine() : String = \"mine\"\n"),
    Dir.

%% report §11.1, §4.2: `ern doc` refuses such a module as `ern build` does
%% where the job's reach holds a module that uses Markdown, in a directory;
%% given its source alone, whose reach holds none, and given its `.erc`,
%% which it tests not, it writes its page. Written before the code
doc_of_a_module_hiding_a_library_test() ->
    in_directory(ansi_beside_markdown(), fun() ->
        {0, Read} = said(["doc", "ansi.ern"]),
        ?assertMatch(<<"# Ernest module Ansi\n", _/binary>>, Read),
        ?assertEqual(refusal("doc", hides_ansi("ansi.ern")), said(["doc", "."])),
        {0, Given} = said(["doc", "ansi.erc"]),
        ?assertMatch(<<"# Ernest module Ansi\n", _/binary>>, Given)
    end).

%% report §11.4: in a directory a module refused as hiding a library's
%% fails that file alone, so the other module's document is written and
%% _index.md lists it; a document of the refused module that stands from
%% before is left as it is, and listed, and a link at its place is none
%% and is not listed. Written with the code, before which `ern doc` of a
%% directory wrote nothing where a module failed
doc_beside_a_module_hiding_a_library_test() ->
    Dir = ansi_beside_markdown(),
    Documented = fun() -> in_directory(Dir, fun() -> ern_err(["doc", "."]) end) end,
    Index = filename:join(Dir, "_index.md"),
    ?assertEqual(1, Documented()),
    ?assert(filelib:is_regular(filename:join(Dir, "other.md"))),
    ?assertNot(filelib:is_regular(filename:join(Dir, "ansi.md"))),
    ?assertEqual({ok, <<"# Modules\n\n- [Other](other.md)\n">>}, file:read_file(Index)),
    Earlier = write(Dir, "ansi.md", "# Ernest module Ansi\n"),
    ?assertEqual(1, Documented()),
    ?assertEqual({ok, <<"# Ernest module Ansi\n">>}, file:read_file(Earlier)),
    ?assertEqual({ok, <<"# Modules\n\n- [Ansi](ansi.md)\n- [Other](other.md)\n">>},
                 file:read_file(Index)),
    Elsewhere = filename:join(Dir, "elsewhere.md"),
    ok = file:rename(Earlier, Elsewhere),
    ok = file:make_symlink(Elsewhere, Earlier),
    ?assertEqual(1, Documented()),
    ?assertEqual({ok, <<"# Modules\n\n- [Other](other.md)\n">>}, file:read_file(Index)).

%% report §11.2: `ern run` and `ern test`, given a program that uses
%% Markdown, whose root holds a compiled form of a program's Ansi, refuse it
%% before anything runs, naming the file found as §11.1 names the module
%% that hides the library's, where they said Markdown was compiled against
%% another Ansi, which no build of the program can mend. Written before the
%% code. A node's start, which reads every module of its load path, is not
%% covered, nor `ern shell` given a file, which ern_shell_tests holds
run_finding_a_module_hiding_a_library_test() ->
    Dir = tmp(),
    write(Dir, "main.ern", markdown_user()),
    write(Dir, "check.ern",
          "let parsed : Test.Case(Never) =\n"
          "    Test.Case(name = \"parsed\",\n"
          "              run = fn() = Test.equal(List.size(Markdown.parse(\"x\")), 1))\n"),
    ?assertEqual(0, ern(["build", Dir])),
    ?assertEqual(0, ern_err(["test", Dir ++ "/check.erc"])),
    current_form(Dir, "ansi.ern", "export fn mine() : String = \"the program's\"\n"),
    Found = ern_job:shown(Dir ++ "/ansi.erc"),
    ?assertEqual(1, ern_err(["run", Dir ++ "/main.erc"])),
    ?assertEqual(1, ern_err(["test", Dir ++ "/check.erc"])),
    ?assertEqual(list_to_binary(["parsed: passed\n1 case, 0 failed\n",
                                 "ern run: ", hides_ansi(Found), "\n",
                                 "ern test: ", hides_ansi(Found), "\n"]),
                 captured()).

%% Under a directory of its own, `leaf/leaf.ern`, built where it stands,
%% whose `Leaf` uses the library Crypto, beside `app/`, where a program's
%% modules are written: the directory of `app/`.
leaf_beside_app() ->
    Dir = tmp(),
    write(Dir, "leaf/leaf.ern",
          "export fn digest(text : String) : Bytes = Crypto.sha256(String.toUtf8(text))\n"),
    ?assertEqual(0, ern_err(["build", Dir ++ "/leaf"])),
    filename:join(Dir, "app").

%% The refusal of a program's `crypto.ern`, or of its compiled form, File,
%% which hides the library Crypto, on which the module Dependent depends.
hides_crypto(File, Dependent) ->
    File ++ ": Crypto hides the library Crypto, which the module " ++ Dependent
        ++ " names; give crypto another name".

%% A program's `main.ern` that uses `Leaf` and the program's own `Crypto`.
main_using_leaf() ->
    "export fn main() : Unit = {\n"
    "    Io.println(Io.show(Bytes.size(Leaf.digest(\"abc\"))));\n"
    "    Io.println(Crypto.rot13(\"abc\"))\n"
    "}\n".

%% report §11.1, §4.2: `ern build` and `ern doc` refuse a program's module
%% at the namespace of a library's module on which a compiled module the
%% job takes from a `--load-path` root depends, a module of no library and
%% no named package, naming that module by itself: a program's `crypto.ern`
%% that uses `Leaf`, which uses the library Crypto, as a file and in a
%% directory, where the build said `module cycle: Crypto, Leaf`; and one
%% that names nothing of the load path, beside a `main.ern` that uses
%% `Leaf`, in a directory, where the build passed, `Main` named as not
%% compiled. Nothing is written. Written with the code
load_path_module_hiding_refused_test() ->
    App = leaf_beside_app(),
    write(App, "crypto.ern",
          "export fn main() : Unit = Io.println(Io.show(Bytes.size(Leaf.digest(\"a\"))))\n"),
    in_directory(App, fun() ->
        Refused = refusal("build", hides_crypto("crypto.ern", "Leaf")),
        ?assertEqual(Refused, said(["build", "--load-path", "../leaf", "crypto.ern"])),
        ?assertEqual(Refused, said(["build", "--load-path", "../leaf", "."])),
        write(".", "crypto.ern", "export fn rot13(text : String) : String = text\n"),
        write(".", "main.ern", main_using_leaf()),
        Lines = [hides_crypto("crypto.ern", "Leaf"),
                 "Main is not compiled, since it names Crypto, which failed"],
        [?assertEqual(refused_lines(Job, Lines), said([Job, "--load-path", "../leaf", "."]))
         || Job <- ["build", "doc"]],
        ?assertEqual([], filelib:wildcard("*.erc"))
    end).

%% report §11.2, §11.1: a program built a file at a time, whose
%% `crypto.ern` names nothing of the load path and whose `main.ern` and
%% `check.ern` use `Leaf` from a `--load-path` root, which uses the library
%% Crypto, builds, since a build tests only the sources it is given; `ern
%% run` and `ern test` then refuse it before anything runs, naming the
%% file found as §11.1 names a module that hides the library's, where they
%% said Leaf was compiled against another Crypto, which no build mends. A
%% module of the program's own build compiled against another interface of
%% its `Crypto` is still told to build again, which mends it there.
%% Written with the code. The program's `Crypto`, which a run loads into
%% this host, is taken out after, so that a later test's job here, `ern
%% unpack`'s digest among them, loads the library's
load_path_module_hiding_run_test() ->
    try load_path_module_hiding_run() after ern_helpers:unloaded('ern@crypto') end.

load_path_module_hiding_run() ->
    App = leaf_beside_app(),
    write(App, "crypto.ern", "export fn rot13(text : String) : String = text\n"),
    write(App, "main.ern", main_using_leaf()),
    write(App, "check.ern",
          "let digested : Test.Case(Never) =\n"
          "    Test.Case(name = \"digested\",\n"
          "              run = fn() = Test.equal(Bytes.size(Leaf.digest(\"a\")), 32))\n"),
    in_directory(App, fun() ->
        [?assertEqual({0, <<>>}, said(["build", "--load-path", "../leaf", File]))
         || File <- ["crypto.ern", "main.ern", "check.ern"]],
        [?assertEqual(refusal(Job, hides_crypto("crypto.erc", "Leaf")),
                      said([Job, "--load-path", "../leaf", File]))
         || {Job, File} <- [{"run", "main.erc"}, {"test", "check.erc"}]],
        write(".", "user.ern", "export fn main() : Unit = Io.println(Crypto.rot13(\"abc\"))\n"),
        ?assertEqual({0, <<>>}, said(["build", "user.ern"])),
        write(".", "crypto.ern", "export fn rot13(text : String) : Int = 13\n"),
        ?assertEqual({0, <<>>}, said(["build", "crypto.ern"])),
        ?assertEqual(refusal("run", "User was compiled against another Crypto; build User again"),
                     said(["run", "--load-path", "../leaf", "user.erc"]))
    end).

%% report §11.2, §4.2: the same program, built a file at a time, whose
%% `crypto.ern` exports the library Crypto's signatures, so that `Leaf` was
%% compiled against its interface, is refused by `ern run` and `ern test`
%% before anything runs all the same, naming the file found. Written before
%% the code, where the run printed 3, `Leaf.digest` calling the program's
%% `sha256`, and the test's case failed. The program's `Crypto` is taken out
%% after, as above
load_path_module_hiding_whatever_its_interface_test() ->
    try load_path_module_hiding_whatever_its_interface()
    after ern_helpers:unloaded('ern@crypto')
    end.

load_path_module_hiding_whatever_its_interface() ->
    App = leaf_beside_app(),
    write(App, "crypto.ern",
          "export fn sha1(bytes : Bytes) : Bytes = bytes\n"
          "export fn sha256(bytes : Bytes) : Bytes = bytes\n"
          "export fn randomBytes(count : Int) : Bytes = <<>>\n"
          "export fn bitXor(left : Bytes, right : Bytes) : Bytes = left\n"),
    write(App, "main.ern",
          "export fn main() : Unit = Io.println(Io.show(Bytes.size(Leaf.digest(\"abc\"))))\n"),
    write(App, "check.ern",
          "let digested : Test.Case(Never) =\n"
          "    Test.Case(name = \"digested\",\n"
          "              run = fn() = Test.equal(Bytes.size(Leaf.digest(\"a\")), 32))\n"),
    in_directory(App, fun() ->
        [?assertEqual({0, <<>>}, said(["build", "--load-path", "../leaf", File]))
         || File <- ["crypto.ern", "main.ern", "check.ern"]],
        [?assertEqual(refusal(Job, hides_crypto("crypto.erc", "Leaf")),
                      said([Job, "--load-path", "../leaf", File]))
         || {Job, File} <- [{"run", "main.erc"}, {"test", "check.erc"}]]
    end).

%% report §4.2, §11.1, §11.2: a `--load-path` root built where it stands,
%% whose `crypto.ern` hides the library Crypto and whose `leaf.ern` uses
%% it, taken by a program whose `main.ern` and `check.ern` use `Leaf`
%% alone: `Leaf` was compiled against its root's Crypto and not the
%% library's, so the program builds, runs and is tested. Written before the
%% code, where the run and the test refused the root's `crypto.erc`, saying
%% that `Leaf` names the library's. The root's `Crypto` is taken out after,
%% as above
load_path_root_hiding_its_own_test() ->
    try load_path_root_hiding_its_own() after ern_helpers:unloaded('ern@crypto') end.

load_path_root_hiding_its_own() ->
    Dir = tmp(),
    write(Dir, "lp/crypto.ern", "export fn mine(bytes : Bytes) : Bytes = bytes\n"),
    write(Dir, "lp/leaf.ern", "export fn digest(bytes : Bytes) : Bytes = Crypto.mine(bytes)\n"),
    ?assertEqual(0, ern_err(["build", Dir ++ "/lp"])),
    App = filename:join(Dir, "app"),
    write(App, "main.ern", "export fn main() : Unit = Io.println(Io.show(Leaf.digest(<<1>>)))\n"),
    write(App, "check.ern",
          "let digested : Test.Case(Never) =\n"
          "    Test.Case(name = \"digested\",\n"
          "              run = fn() = Test.equal(Leaf.digest(<<1>>), <<1>>))\n"),
    in_directory(App, fun() ->
        ?assertEqual({0, <<>>}, said(["build", "--load-path", "../lp", "."])),
        ?assertEqual({0, <<"<<1>>\n">>}, said(["run", "--load-path", "../lp", "main.erc"])),
        ?assertEqual({0, <<"digested: passed\n1 case, 0 failed\n">>},
                     said(["test", "--load-path", "../lp", "check.erc"]))
    end).

%% report §4.2, §11.2: such a root whose `ansi.ern` hides the library Ansi
%% and whose `leaf.ern` uses it, taken by a program that uses `Leaf` and
%% the library Markdown, which depends on the library's Ansi, is refused
%% before anything runs, naming Markdown, and not `Leaf`, which was
%% compiled against its root's Ansi. Written before the code, where the
%% refusal named `Leaf`. The root's `Ansi` and `Leaf` are taken out after
load_path_root_hiding_a_library_dependency_test() ->
    try load_path_root_hiding_a_library_dependency()
    after [ern_helpers:unloaded(Unit) || Unit <- ['ern@ansi', 'ern@leaf']]
    end.

load_path_root_hiding_a_library_dependency() ->
    Dir = tmp(),
    write(Dir, "lp/ansi.ern", "export fn mine(text : String) : String = text\n"),
    write(Dir, "lp/leaf.ern", "export fn shout(text : String) : String = Ansi.mine(text)\n"),
    ?assertEqual(0, ern_err(["build", Dir ++ "/lp"])),
    App = filename:join(Dir, "app"),
    write(App, "main.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Leaf.shout(\"a\"));\n"
          "    Io.println(Io.show(List.size(Markdown.parse(\"x\"))))\n"
          "}\n"),
    in_directory(App, fun() ->
        ?assertEqual({0, <<>>}, said(["build", "--load-path", "../lp", "."])),
        Found = ern_job:shown(filename:join(Dir, "lp/ansi.erc")),
        ?assertEqual(refusal("run", Found ++ ": Ansi hides the library Ansi, which the library"
                                    " Markdown names; give ansi another name"),
                     said(["run", "--load-path", "../lp", "main.erc"]))
    end).

%% report §11.1, §4.2: a module that hides a library's module no library
%% depends on, `Json`, is built and documented, and so is one under the
%% namespace of a library another library depends on, `ansi/palette.ern`
%% beside the library Ansi, which hides nothing; and a library's own module
%% that another library depends on, Ansi, built from its own source root,
%% is not refused. Written with the code, so a regression test; the run of
%% the first is own_module_before_library_test's, and of a module under a
%% library's namespace module_under_a_library_namespace_test's
hiding_allowed_test() ->
    Dir = tmp(),
    write(Dir, "json.ern", "export fn parse(text : String) : Int = String.size(text)\n"),
    write(Dir, "ansi/palette.ern", "export fn name() : String = \"plain\"\n"),
    ?assertEqual(0, ern_err(["build", Dir])),
    ?assertEqual(0, ern_err(["doc", Dir])),
    ?assert(filelib:is_regular(Dir ++ "/json.erc")),
    ?assert(filelib:is_regular(Dir ++ "/ansi/palette.erc")),
    Ansi = filename:join([ern_tree:tree(), "src", "libs", "ansi"]),
    Build = Dir ++ "/library",
    ?assertEqual(0, ern_err(["build", "--source-root", Ansi, "--build-root", Build, Ansi])),
    ?assertEqual(0, ern_err(["doc", "--source-root", Ansi, "--build-root", Build, Ansi])),
    ?assert(filelib:is_regular(Build ++ "/ansi.erc")),
    ?assert(filelib:is_regular(Build ++ "/ansi.md")),
    ?assertEqual(<<>>, captured()).

%% report §11.1: the refusal names the library of the first module, in the
%% load path's order, that depends on the hidden one, the hidden one's own
%% library among them, and a library's module no module of the libraries
%% depends on is not refused: three libraries built as the toolchain's are,
%% `zed`, whose `Zed.Extra` uses `Zed`, and `alpha` and `beta`, each of
%% which uses `Zed`, given as the load path's libraries. Written with the
%% code, so a regression test
first_dependent_named_test() ->
    Dir = tmp(),
    [_, Beta, Zed] = Libraries = zed_libraries(Dir),
    Program = Dir ++ "/program/zed.ern",
    Refusal = fun(Dependent) ->
                      ern_job:shown(Program) ++ ": Zed hides the library Zed, which the library "
                          ++ Dependent ++ " names; give zed another name"
              end,
    LoadPath = ern_build:load_path_of([]),
    Hiding = fun(Namespace, Source, Given) ->
                     ern_build:hiding(Program, Namespace, Source, Given, LoadPath,
                                      fun() -> [] end)
             end,
    ?assertEqual(Refusal("Alpha"), Hiding(['Zed'], Program, Libraries)),
    ?assertEqual(Refusal("Beta"), Hiding(['Zed'], Program, [Beta, Zed])),
    ?assertEqual(Refusal("Zed"), Hiding(['Zed'], Program, [Zed])),
    ?assertEqual(Refusal("Alpha"), Hiding(['Zed'], none, Libraries)),
    ?assertEqual(none, Hiding(['Alpha'], Program, Libraries)),
    ?assertEqual(none, Hiding(['Zed', 'Extra'], Program, Libraries)),
    ?assertEqual(none, Hiding(['Gamma'], Program, Libraries)).

%% Under Dir, three libraries built as the toolchain's are, `alpha`, `beta`
%% and `zed`, in their order on the load path: `Zed.Extra` uses `Zed`, and
%% `Alpha` and `Beta` each use `Zed`. Their builds.
zed_libraries(Dir) ->
    Libraries = [filename:join([Dir, "build", Name]) || Name <- ["alpha", "beta", "zed"]],
    [Alpha, Beta, Zed] = Libraries,
    write(Dir, "zed/zed.ern", "export fn one() : Int = 1\n"),
    write(Dir, "zed/zed/extra.ern", "export fn two() : Int = Zed.one() + 1\n"),
    write(Dir, "alpha/alpha.ern", "export fn three() : Int = Zed.one() + 2\n"),
    write(Dir, "beta/beta.ern", "export fn four() : Int = Zed.one() + 3\n"),
    Built = fun(Name, Build, LoadPath) ->
                    Source = filename:join(Dir, Name),
                    ?assertEqual(0, ern_err(["build", "--source-root", Source, "--build-root",
                                             Build | LoadPath] ++ [Source]))
            end,
    Built("zed", Zed, []),
    Built("alpha", Alpha, ["--load-path", Zed]),
    Built("beta", Beta, ["--load-path", Zed]),
    Libraries.

%% report §11.1, §11.2: a compiled module the job takes from a root of the
%% load path that is no library's build, no named package's and none of
%% the job's own is named by itself, the first in the load path's order:
%% by its root's place, before the libraries, and under one root by its
%% namespace; one under the job's own root, and one that does not depend on
%% the hidden module, is not named. The run's refusal names the form found
%% so among the modules the run takes, a library's module counted only
%% where the run takes it, and is none where only the job's own depend on
%% it. Written with the code, and the run's part changed with the code that
%% counts what the run takes
load_path_module_named_first_test() ->
    Dir = tmp(),
    Libraries = zed_libraries(Dir),
    [Alpha | _] = Libraries,
    [Own, First, Second] = [filename:join(Dir, Root) || Root <- ["own", "first", "second"]],
    LoadPath = ern_build:with_root(Own, ern_build:load_path_of([First, Second | Libraries])),
    Form = fun(Root, Namespace, Uses) ->
                   #taken_form{namespace = Namespace, uses = Uses,
                               file = filename:join(Root, ern_namespace:module_path(Namespace)
                                                    ++ ".erc")}
           end,
    Middle = [Form(First, ['Mid', 'B'], [['Zed']]), Form(First, ['Mid', 'A'], [['Zed']]),
              Form(First, ['Mid', 'C'], [['Io']])],
    Leaf = Form(Second, ['Leaf'], [['Zed']]),
    Mine = Form(Own, ['Mine'], [['Zed']]),
    Refusal = fun(File, Dependent) ->
                      ern_job:shown(File) ++ ": Zed hides the library Zed, which " ++ Dependent
                          ++ " names; give zed another name"
              end,
    Program = Own ++ "/zed.ern",
    Hiding = fun(Taken) ->
                     ern_build:hiding(Program, ['Zed'], Program, Libraries, LoadPath,
                                      fun() -> Taken end)
             end,
    ?assertEqual(Refusal(Program, "the module Mid.A"), Hiding([Leaf, Mine | Middle])),
    ?assertEqual(Refusal(Program, "the module Leaf"), Hiding([Mine, Leaf])),
    ?assertEqual(Refusal(Program, "the library Alpha"), Hiding([Mine])),
    Found = Own ++ "/zed.erc",
    Taken = fun(Forms) ->
                    ern_build:taken_hiding(Found, #{interface => #interface{namespace = ['Zed']}},
                                           Libraries, LoadPath, fun() -> Forms end)
            end,
    AlphaForm = Form(Alpha, ['Alpha'], [['Zed']]),
    ?assertEqual(Refusal(Found, "the module Mid.A"), Taken([AlphaForm, Leaf, Mine | Middle])),
    ?assertEqual(Refusal(Found, "the module Leaf"), Taken([AlphaForm, Mine, Leaf])),
    ?assertEqual(Refusal(Found, "the library Alpha"), Taken([Mine, AlphaForm])),
    ?assertEqual(none, Taken([Mine])).

%% report §4.2: the root is one namespace, which the source root's modules
%% and a load path root's stand in together: the program's `geo/a.ern`
%% beside a `--load-path` root's `geo.erc` and `geo/b.erc` provides
%% `Geo.A`, and all three are found; the program's own `geo.ern` then
%% hides the load path's `Geo` alone, and `Geo.B` stays the load path's.
%% Written after the code, so a regression test
one_namespace_at_the_root_test() ->
    Dir = tmp(),
    write(Dir, "lib/geo.ern", "export fn name() : String = \"the load path's Geo\"\n"),
    write(Dir, "lib/geo/b.ern", "export fn name() : String = \"the load path's Geo.B\"\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/other", Dir ++ "/lib"])),
    write(Dir, "src/geo/a.ern", "export fn name() : String = \"the program's Geo.A\"\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Geo.name());\n"
          "    Io.println(Geo.A.name());\n"
          "    Io.println(Geo.B.name())\n"
          "}\n"),
    BuiltAndRun = fun() ->
                          ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build",
                                               "--load-path", Dir ++ "/other",
                                               Dir ++ "/src"])),
                          ?assertEqual(0, ern_err(["run", "--load-path", Dir ++ "/other",
                                                   Dir ++ "/build/main.erc"]))
                  end,
    BuiltAndRun(),
    write(Dir, "src/geo.ern", "export fn name() : String = \"the program's Geo\"\n"),
    BuiltAndRun(),
    ?assertEqual(<<"the load path's Geo\nthe program's Geo.A\nthe load path's Geo.B\n"
                   "the program's Geo\nthe program's Geo.A\nthe load path's Geo.B\n">>,
                 captured()).

%% report §11.1, §4.2: a module whose source the source root holds is the
%% source root's, compiled or not: a single file's build that uses one the
%% build root holds no `.erc` of refuses, as where no later root holds one,
%% and reads no module of its namespace under a later root, neither the
%% library `Json` nor a `--load-path` root's `Util`, and writes nothing;
%% `ern doc` of the file refuses it so too. Written before the code, which
%% read the later root's; the half of `ern doc` after it, a regression test
source_root_module_not_compiled_test() ->
    Dir = tmp(),
    write(Dir, "json.ern", "export fn parse(text : String) : Int = String.size(text)\n"),
    write(Dir, "main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Json.parse(\"seven\")))\n"),
    write(Dir, "lib/util.ern", "export fn one() : Int = 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/other", Dir ++ "/lib"])),
    write(Dir, "src/util.ern", "export fn one() : Int = 1\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Util.one()))\n"),
    in_directory(Dir, fun() ->
                          ?assertEqual(1, build_err(["main.ern"])),
                          ?assertEqual(1, build_err(["--source-root", "src", "--build-root",
                                                     "build", "--load-path", "other",
                                                     "src/main.ern"])),
                          ?assertEqual(1, ern_err(["doc", "main.ern"]))
                      end),
    ?assertEqual(<<"ern build: no module Json, which Main names: json.erc: no such file or"
                   " directory; compile Json first\n"
                   "ern build: no module Util, which Main names: build/util.erc: no such file or"
                   " directory; compile Util first\n"
                   "ern doc: no module Json, which Main names: json.erc: no such file or"
                   " directory; compile Json first\n">>,
                 captured()),
    ?assertNot(filelib:is_regular(Dir ++ "/main.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/build/main.erc")).

%% report §11.1: a build of a directory under the source root compiles its
%% sources and no other of the source root's, so that a module of it that
%% uses one outside it that is not compiled fails alone, refused as a
%% single file's build refuses it, though the library `Json` stands on the
%% load path, and the rest are built. Written before the code
directory_under_the_source_root_test() ->
    Dir = tmp(),
    write(Dir, "src/json.ern", "export fn parse(text : String) : Int = String.size(text)\n"),
    write(Dir, "src/app/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Json.parse(\"seven\")))\n"),
    write(Dir, "src/app/other.ern", "export fn main() : Unit = Io.println(\"other\")\n"),
    in_directory(Dir, fun() ->
                          ?assertEqual(1, build_err(["--source-root", "src", "src/app"]))
                      end),
    ?assertEqual(<<"ern build: no module Json, which App.Main names: src/json.erc: no such"
                   " file or directory; compile Json first\n">>,
                 captured()),
    ?assert(filelib:is_regular(Dir ++ "/src/app/other.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/src/app/main.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/src/json.erc")).

%% report §11.1: a single-file build refuses a module of the source root it
%% is not given, on which the one it is given depends, whose source has
%% changed since its `.erc`, naming the two files and the module to compile
%% again, and writes nothing; once that module is compiled again, the build
%% compiles against it. Written before the code, which compiled against
%% the `.erc` as it stood
stale_dependency_refused_test() ->
    Dir = tmp(),
    write(Dir, "util.ern", "export fn one() : Int = 1\n"),
    write(Dir, "main.ern", "export fn main() : Unit = Io.println(Int.toString(Util.one()))\n"),
    ?assertEqual(0, ern(["build", Dir])),
    {ok, Before} = file:read_file(Dir ++ "/main.erc"),
    write(Dir, "util.ern", "export fn one() : Int = 2\n"),
    write(Dir, "main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Util.one() + 1))\n"),
    ?assertEqual({1, list_to_binary(["ern build: ", Dir, "/util.erc was compiled from ", Dir,
                                     "/util.ern, which has changed since; compile Util again"
                                     " first\n"])},
                 said(["build", "--source-root", Dir, Dir ++ "/main.ern"])),
    ?assertEqual({ok, Before}, file:read_file(Dir ++ "/main.erc")),
    ?assertEqual({0, <<>>}, said(["build", "--source-root", Dir, Dir ++ "/util.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "--source-root", Dir, Dir ++ "/main.ern"])),
    ?assertEqual({0, <<"3\n">>}, said(["run", Dir ++ "/main.erc"])).

%% report §11.2: two directories of one application's name under a
%% `--libs-dir` are refused, naming them, and nothing runs: `foo-1.0`
%% beside `foo-1.1`, and `foo` beside `foo-1.0`, a directory without a
%% `-` being of the name it has; `foo-bar` beside `foo-1.0` too, a
%% directory's application being its name up to its first `-`, as the host
%% names it. Three of one name are named all, and an application's name
%% that is not UTF-8 is refused as a module's is; `foo` beside `bar-1.0` is
%% two applications, and runs. Written after the code, so a regression
%% test, but for `foo-bar`, written before it
libs_dir_one_of_each_name_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern", "export fn main() : Unit = Io.println(\"ran\")\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Main])),
    Launched = fun(Applications) ->
                       Libs = tmp(),
                       [ok = filelib:ensure_path(filename:join([Libs, Application, "ebin"]))
                        || Application <- Applications],
                       {said(["run", "--libs-dir", Libs, Dir ++ "/main.erc"]), Libs}
               end,
    Held = fun(Names) ->
                   fun(Libs) ->
                           Libs ++ " holds more than one directory of the application foo, "
                               ++ Names ++ ", which --libs-dir names"
                   end
           end,
    [?assertEqual({Applications, refusal("run", Refusal(Libs))}, {Applications, Said})
     || {Applications, Refusal} <-
            [{["foo-1.1", "foo-1.0"], Held("foo-1.0 and foo-1.1")},
             {["foo-1.0", "foo"], Held("foo and foo-1.0")},
             {["foo-2", "foo", "foo-1.0.3"], Held("foo, foo-1.0.3 and foo-2")},
             {[<<"f", 16#FF, "o">>],
              fun(Libs) -> "a name that is not UTF-8: " ++ Libs ++ "/f\\xFFo" end},
             {["foo-bar", "foo-1.0"], Held("foo-1.0 and foo-bar")}],
        {Said, Libs} <- [Launched(Applications)]],
    ?assertMatch({{0, <<"ran\n">>}, _}, Launched(["foo", "bar-1.0"])).

%% report §11.2: the directories `--load-path` and `--libs-dir` add stand in
%% the load path in the order the options are given, so that of two
%% modules of the host's of one name, the first option's is called.
%% Written after the code, so a regression test
libs_dir_in_order_test() ->
    Dir = tmp(),
    [begin
         compiled_erlang(Dir ++ "/" ++ Module ++ "/beams", Module, "which/0", "which() -> 1."),
         compiled_erlang(Dir ++ "/" ++ Module ++ "/lib/" ++ Module ++ "/ebin", Module, "which/0",
                         "which() -> 2."),
         write(Dir, "src/" ++ Module ++ ".ern",
               ["foreign fn which() : Int = \"", Module, ":which/0\"\n"
                "export fn main() : Unit = Io.println(Int.toString(which()))\n"])
     end || Module <- ["ern_cli_first", "ern_cli_second"]],
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", "--load-path", Dir ++ "/ern_cli_first/beams",
                         "--libs-dir", Dir ++ "/ern_cli_first/lib",
                         Dir ++ "/build/ern_cli_first.erc"])),
    ?assertEqual(0, ern(["run", "--libs-dir", Dir ++ "/ern_cli_second/lib",
                         "--load-path", Dir ++ "/ern_cli_second/beams",
                         Dir ++ "/build/ern_cli_second.erc"])),
    ?assertEqual(<<"1\n2\n">>, captured()).

%% report §11.7: `--libs-dir` names a directory that is there, is given
%% once, and is an option of `ern run`, `ern test` and `ern shell` alone.
%% Written after the code, so a regression test
libs_dir_refused_test() ->
    Dir = tmp(),
    Missing = filename:join(Dir, "nowhere"),
    Refused = [{["run", "--libs-dir", Missing, "x.erc"],
                list_to_binary("ern run: " ++ Missing ++ ": no such file or directory, which"
                               " --libs-dir names")},
               {["test", "--libs-dir", Dir, "--libs-dir", Dir, "x.erc"],
                <<"ern test: --libs-dir is given more than once">>},
               {["build", "--libs-dir", Dir, "src"],
                <<"ern build: --libs-dir is not an option of ern build; ern run, ern test and"
                  " ern shell take it">>},
               {["doc", "--libs-dir", Dir, "src"],
                <<"ern doc: --libs-dir is not an option of ern doc; ern run, ern test and ern"
                  " shell take it">>}],
    [?assertMatch({_, 1, {_, _}}, said_holding(Args, Text)) || {Args, Text} <- Refused].

%% report §11.2: `ern run`, `ern test` and `ern shell` refuse a `--libs-dir`
%% under which no directory holds `ebin`, which would add nothing, before
%% anything runs or the shell starts: an application's own directory, which
%% holds `ebin` itself, with what to write after it, the directory above
%% it, `./` before one that begins with `-` and quoted where it holds a
%% space (§11.7); and without it an empty directory, one whose directories
%% hold no `ebin`, and an `ebin` itself. The directory above the
%% application's runs and tests as before
libs_dir_no_application_test() ->
    Dir = tmp(),
    write(Dir, "given.ern", hello()),
    [ok = filelib:ensure_path(filename:join(Dir, Path))
     || Path <- ["erl/epx/ebin", "-erl/epx/ebin", "a b/app/ebin", "empty", "notes/docs"]],
    write(Dir, "notes/README", "no application\n"),
    Refused = fun(Libs) -> ["no directory under ", Libs, " holds ebin, which --libs-dir names"]
              end,
    Advised = fun(Libs, Parent) ->
                      [Refused(Libs), "; --libs-dir takes the directory that holds the"
                       " application: --libs-dir ", Parent]
              end,
    in_directory(Dir, fun() ->
                              ?assertEqual(0, ern_err(["build", "given.ern"])),
                              [?assertEqual({Job, Libs, refusal(Job, Line)},
                                            {Job, Libs,
                                             said([Job, "--libs-dir", Libs, "given.erc"])})
                               || Job <- ["run", "test", "shell"],
                                  {Libs, Line} <- [{"erl/epx", Advised("erl/epx", "erl")},
                                                   {"-erl/epx", Advised("-erl/epx", "./-erl")},
                                                   {"a b/app", Advised("a b/app", "'a b'")},
                                                   {"empty", Refused("empty")},
                                                   {"notes", Refused("notes")},
                                                   {"erl/epx/ebin", Refused("erl/epx/ebin")}]],
                              ?assertEqual({0, <<"hello, world\n">>},
                                           said(["run", "--libs-dir", "erl", "given.erc"])),
                              ?assertEqual({0, <<"no tests\n">>},
                                           said(["test", "--libs-dir", "erl", "given.erc"]))
                      end).

%% report §11.1, §11.5: without the root that holds a module's dependency,
%% the dependency's module is found nowhere, which the error names: a
%% module of no library's name, since the build of each library of the
%% toolchain's own ends the load path
load_path_needed_test() ->
    Dir = tmp(),
    write(Dir, "lib/tally.ern", "export fn one() : Int = 1\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Tally.one()))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build/lib", Dir ++ "/lib"])),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build/src", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"no module Tally under the source root or on the load"
                                      " path">>)).

%%
%% Namespaces, report §4.2
%%

%% report §4.8, §3.10, §4.2: an operator and an ordering on a type of a
%% compiled module resolve through its interface and call into its module;
%% a member it lacks is an error
operators_across_modules_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/vec.ern",
          "export type Vec = Vec(Int)\n"
          "export fn Vec.+(Vec(a), Vec(b)) : Vec = Vec(a + b)\n"
          "export fn Vec.*(Vec(a), Vec(b)) : Float = Int.toFloat(a * b)\n"
          "export fn Vec.compare(Vec(a), Vec(b)) : Ordering = compare(a, b)\n"
          "export fn show(Vec(n)) : String = Int.toString(n)\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    let a = Geo.Vec.Vec(1);\n"
          "    let b = Geo.Vec.Vec(2);\n"
          "    Io.println(Geo.Vec.show(a + b));\n"
          "    Io.println(Float.toString((a * b) + 0.5));\n"
          "    Io.println(Bool.toString(a < b))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"3\n2.5\ntrue\n">>, captured()),
    write(Dir, "src/bad.ern", "export fn f(a : Geo.Vec.Vec, b) = a - b\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"bad.ern:1:35: [undefined-operator] `-` is not defined on"
                                     " Geo.Vec.Vec\n">>)),
    ?assertNot(filelib:is_regular(Dir ++ "/build/bad.erc")).

%% report §3.10, §4.5, §11.2: a type member of another module is reached
%% by `compare` and `<` on the type, and loads from the module that owns
%% it
type_member_across_modules_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/stack.ern",
          "export abstract type Stack(a) = Stack(List(a))\n"
          "export let empty : Stack(a) = Stack([])\n"
          "export fn push(x : a, Stack(xs) : Stack(a)) : Stack(a) = Stack(x :: xs)\n"
          "export fn Stack.compare(Stack(xs) : Stack(a), Stack(ys) : Stack(a)) : Ordering =\n"
          "    compare(List.size(xs), List.size(ys))\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    let s = Lib.Stack.push(1, Lib.Stack.empty);\n"
          "    let t = Lib.Stack.push(2, s);\n"
          "    Io.println(Io.show(compare(t, s)));\n"
          "    Io.println(Io.show(s < t));\n"
          "    Io.println(Io.show(#(s, 2)))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    %% report Appendix E.1: an abstract value outside its module
    ?assertEqual(<<"Greater\ntrue\n#(<abstract>, 2)\n">>, captured()).

%% report §4.4, Appendix E.1, §4.9: outside its module an abstract value is
%% shown as `<abstract>`, and no generic function shows it by its
%% representation, `Io.show` at a type variable no requirement names being a
%% type error. A regression test: before the rule, through a type variable
%% its constructor was shown
abstract_shown_outside_its_module_test() ->
    Dir = tmp(),
    Stack = "export abstract type Stack(a) = Stack(List(a))\n"
            "export let one : Stack(Int) = Stack([1])\n",
    write(Dir, "src/lib/stack.ern", Stack),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Io.show(Lib.Stack.one))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"<abstract>\n">>, captured()),
    Refused = tmp(),
    write(Refused, "src/lib/stack.ern", Stack),
    write(Refused, "src/main.ern",
          "fn shown(x : a) : String = Io.show(x)\n\n"
          "export fn main() : Unit = Io.println(shown(Lib.Stack.one))\n"),
    ?assertEqual(1, build_err(["--build-root", Refused ++ "/build", Refused ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"Io.show needs a.show, which shown does not declare">>)).

%% report Appendix E.1, §3.8: a value of a foreign type is shown as the
%% host writes its term, `Foreign.Term` and a type a module declares alike,
%% inside another value too, and an Ernest value the term holds as the
%% host's term for it (report §12.2), `Foreign.term(Some("x"))` as
%% `{'Some',<<"x">>}`
foreign_shown_as_host_term_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "foreign type Handle\n\n"
          "foreign fn handle(items : List(Int)) : Handle = \"erlang:list_to_tuple/1\"\n\n"
          "export fn main() : Unit = {\n"
          "    Io.println(Io.show(#(Foreign.term(1), [Foreign.atom(\"a\")], handle([1, 2]))));\n"
          "    Io.println(Io.show(Foreign.term(Some(\"x\"))))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"#(1, [a], {1,2})\n{'Some',<<\"x\">>}\n">>, captured()).

%% report §4.2: `T.name` is the module T's `name`, a dotted name's first
%% segment being a namespace, beside the module's own type `T`, whose
%% member prefix `-` reaches (§4.5). A regression test: the build left
%% module T out wherever the module declared a type T, and `Stack.other`
%% was an unknown name
type_name_shares_a_module_test() ->
    Dir = tmp(),
    write(Dir, "src/stack.ern", "export fn other() : Int = 7\n"),
    write(Dir, "src/main.ern",
          "type Stack = Stack(List(Int))\n\n"
          "fn Stack.negate(s : Stack) : Int = match s { Stack(xs) -> List.size(xs) }\n\n"
          "export fn main() : Unit =\n"
          "    Io.println(Int.toString(Stack.other() + -Stack([1])))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"8\n">>, captured()).

%% report §4.2, §11.1: a module may not take a prelude namespace, and the
%% file that does fails alone: main.ern, which names the standard
%% library's `Io`, is built
prelude_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/io.ern", "export fn println(s : String) : Unit = Unit\n"),
    write(Dir, "src/main.ern", hello()),
    ?assertEqual(refusal("build", Dir ++ "/src/io.ern: Io is the standard library's namespace,"
                                  " and no segment of a module's; give io another name"),
                 said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertNot(filelib:is_regular(Dir ++ "/build/io.erc")),
    ?assert(filelib:is_regular(Dir ++ "/build/main.erc")),
    %% nor the name of the prelude itself, which `Prelude.X` reaches
    PreludeDir = tmp(),
    write(PreludeDir, "src/prelude.ern", "export fn f() : Int = 1\n"),
    ?assertEqual(1, build_err(["--build-root", PreludeDir ++ "/build", PreludeDir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"src/prelude.ern: Prelude is the prelude's namespace,"
                                     " and no segment of a module's; give prelude another"
                                     " name\n">>)).

%% report §4.2, Appendix E.27: the refusal names whose namespace a file at
%% the source root takes: `Address`, a prelude type with members, is the
%% prelude's, `Io`, `Test` and `Peer` the standard library's. A
%% regression test, written after the code; it does not cover a namespace
%% that both take, such as `Int`, which is named as the prelude's.
taken_namespace_names_owner_test() ->
    lists:foreach(
      fun(File) ->
          Dir = tmp(),
          write(Dir, "src/" ++ File, "export fn f() : Int = 1\n"),
          ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"]))
      end, ["address.ern", "io.ern", "test.ern", "peer.ern"]),
    Output = captured(),
    [?assertMatch({_, _},
                  binary:match(Output, iolist_to_binary(["/src/", File, ": ", Segment, " is ",
                                                         Whose, " namespace, and no segment of"
                                                         " a module's; give ",
                                                         filename:rootname(File),
                                                         " another name\n"])))
     || {File, Segment, Whose} <- [{"address.ern", "Address", "the prelude's"},
                                   {"io.ern", "Io", "the standard library's"},
                                   {"test.ern", "Test", "the standard library's"},
                                   {"peer.ern", "Peer", "the standard library's"}]],
    ?assertEqual(nomatch, binary:match(Output, <<"Io is the prelude's namespace">>)),
    %% report §8.2, §9: the prelude binds no system reference, so `Sys` is free
    Dir = tmp(),
    write(Dir, "src/sys.ern", "export fn f() : Int = 1\n"),
    ?assertEqual(0, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])).

%% report §4.2: a module may not stand under a taken namespace, the
%% standard library's or the prelude's, and the file that does fails alone;
%% a prelude type without members takes no namespace, so a module may stand
%% under it, `down/x.ern`, and a third module reaches it. A regression test,
%% written after the code: `fs/entry.ern` built as `Fs.Entry`, which no
%% module reached; it does not cover the shell's load of such a file, which
%% reads its namespace by the same function
module_under_taken_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/fs/entry.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/int/parse.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/down/x.ern", "export fn f() : Int = 42\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Down.X.f()))\n"),
    Taken = <<"fs/entry.ern: Fs is the standard library's namespace, and no segment of a"
              " module's; give fs another name\n">>,
    {1, Built} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertMatch({_, _}, binary:match(Built, Taken)),
    ?assertMatch({_, _}, binary:match(Built, <<"int/parse.ern: Int is the prelude's namespace,"
                                               " and no segment of a module's; give int another"
                                               " name\n">>)),
    ?assertNot(filelib:is_regular(Dir ++ "/build/fs/entry.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/build/int/parse.erc")),
    ?assertEqual({0, <<"42\n">>}, said(["run", Dir ++ "/build/main.erc"])),
    %% a file built alone is refused the same way
    {1, Alone} = said(["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/alone",
                       Dir ++ "/src/fs/entry.ern"]),
    ?assertMatch({_, _}, binary:match(Alone, Taken)).

%% report §4.2, §11.1: no segment of a module namespace, at any depth, is a
%% taken one: `fides/io.ern` takes the standard library's `Io`,
%% `fides/ernest.ern` the toolchain's `Ernest`, and `fides/io/x.ern` stands
%% under `Io`, each refused as `io.ern` is and alone, in one text at every
%% depth, which names the segment, whose it is, and the part of the path to
%% rename. A regression test, written after the code, but for the one text,
%% written before it
taken_at_depth_test() ->
    Dir = tmp(),
    write(Dir, "src/fides/io.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/fides/ernest.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/fides/io/x.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/main.ern", hello()),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Output = captured(),
    [?assertMatch({_, _}, binary:match(Output, Refusal))
     || Refusal <- [<<"fides/io.ern: Io is the standard library's namespace, and no segment of a"
                      " module's; give io another name\n">>,
                    <<"fides/ernest.ern: Ernest is the toolchain's namespace, and no segment of a"
                      " module's; give ernest another name\n">>,
                    <<"fides/io/x.ern: Io is the standard library's namespace, and no segment of"
                      " a module's; give io another name\n">>]],
    ?assert(filelib:is_regular(Dir ++ "/build/main.erc")).

%% report §4.2, §11.5: a qualified name unknown under the namespace of a
%% module at the root that hides a library's has a help naming the two,
%% keyed by the name's first segment, so a nested name has it too, and the
%% module by the file the build took for it, its source under the source
%% root or its compiled form on the load path. Written before the code,
%% which named the library alone
library_hidden_help_test() ->
    Dir = tmp(),
    write(Dir, "lib/json.ern", "export fn mine() : Int = 1\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit =\n"
                               "    Io.println(Int.toString(Json.Pretty.nosuch()))\n"),
    Help = fun(File) ->
               iolist_to_binary(["  | = help: Json here is ", File, ", which hides the library"
                                 " Json; give it another name to reach the library's\n"])
           end,
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern_err(["build", "--source-root", "lib", "lib/json.ern"])),
        {1, Compiled} = said(["build", "--load-path", "lib", "src/main.ern"]),
        ?assertMatch({_, _}, binary:match(Compiled, <<"unknown name Json.Pretty.nosuch\n">>)),
        ?assertMatch({_, _}, binary:match(Compiled, Help("lib/json.erc"))),
        write(".", "src/json.ern", "export fn mine() : Int = 1\n"),
        {1, Source} = said(["build", "src"]),
        ?assertMatch({_, _}, binary:match(Source, Help("src/json.ern")))
    end).

%% report §4.2: a prelude type without members takes no namespace, so a
%% program's modules may be named after it: `Down.describe` is the module's
%% function, and `Down(...)` still builds the prelude's type. `never.ern`'s
%% `compare` is its own, not a member of the built-in type. A regression
%% test: `down.ern`, `reason.ern` and `never.ern` were refused
prelude_type_without_members_is_no_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/down.ern", "export fn describe(d : Down) : String = d.site\n"),
    write(Dir, "src/reason.ern", "export let answer : Int = 42\n"),
    write(Dir, "src/never.ern", "export fn compare(a : Int, b : Int) : Int = a - b\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    let me = Process.current();\n"
          "    let down = Down(process = me, reason = Killed, site = \"here\");\n"
          "    Io.println(Down.describe(down));\n"
          "    Io.println(Int.toString(Reason.answer + Never.compare(3, 1)))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"here\n44\n">>, captured()).

%% report §4.2, §9.5: §9 fills the namespace `Reply` with nothing, so a
%% module `reply.ern` at the source root provides it, as `down.ern` provides
%% `Down`: `Reply.describe` is the module's function, and `Reply(Int)` is
%% still the prelude's type, whose caller `Process.fromReply` gives. A
%% regression test, written as `Reply.process` left the prelude for
%% Appendix E.21's `Process.fromReply`
reply_is_no_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/reply.ern",
          "export fn describe(reply : Reply(Int)) : String =\n"
          "    if Process.fromReply(reply) == Process.current() then\n"
          "        \"mine\"\n"
          "    else\n"
          "        \"the caller's\"\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    let echo = spawn(fn() = receive {\n"
          "        reply -> {\n"
          "            Io.println(Reply.describe(reply));\n"
          "            answer(reply, 1)\n"
          "        }\n"
          "    });\n"
          "    Io.println(Int.toString(Address.callForever(echo, fn(reply) = reply)))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"the caller's\n1\n">>, captured()).

%% report §4.2: `Prelude.send` is the prelude's `send` at run time too, past
%% a function of the module's own by that name
prelude_value_runs_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "fn send(n : Int) : Int = n\n"
          "export fn main() : Unit receiving String = {\n"
          "    let say = Prelude.send;\n"
          "    let me = self();\n"
          "    Prelude.send(me, Int.toString(send(1)));\n"
          "    say(me, \"two\");\n"
          "    receive { s -> Io.println(s) };\n"
          "    receive { s -> Io.println(s) }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"1\ntwo\n">>, captured()).

%% The parent of the tests below: `main.ern` exports `Stack`, whose member
%% `Stack.compare` its namespace shares with the module `main/stack.ern`.
stack_parent() ->
    "export type Stack = Stack(items : List(Int))\n"
    "\n"
    "export fn Stack.compare(left : Stack, right : Stack) : Ordering =\n"
    "    compare(List.size(left.items), List.size(right.items))\n"
    "\n"
    "export fn empty() : Stack = Stack(items = [])\n".

%% report §4.2, §4.5, §11.5: the module of a type's name shares the type's
%% namespace, and a third module reaches the member by `compare` and the
%% module's functions by the prefix, `Main.Stack.push`. A regression test,
%% written after the code: the checker took `Main.Stack.push` for a
%% member, which worked by accident; it does not cover a member of a
%% private type
shared_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", stack_parent()),
    write(Dir, "src/main/stack.ern",
          "export fn push(stack : Main.Stack, item : Int) : Main.Stack =\n"
          "    Main.Stack(items = item :: stack.items)\n"
          "\n"
          "export fn size(stack : Main.Stack) : Int = List.size(stack.items)\n"),
    write(Dir, "src/user.ern",
          "export fn main() : Unit = {\n"
          "    let one = Main.Stack.push(Main.empty(), 1);\n"
          "    let two = Main.Stack.push(one, 2);\n"
          "    Io.println(Io.show(compare(one, two)));\n"
          "    Io.println(Io.show(two));\n"
          "    Io.println(Int.toString(Main.Stack.size(two)))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/user.erc"])),
    ?assertEqual(<<"Less\nMain.Stack(items = [2, 1])\n2\n">>,
                 captured()).

%% report §4.2, §4.5, §11.1: a module that names a member of a type
%% through the type's namespace depends on the module that declares the
%% type, though the module of the type's name exists and uses nothing of
%% it, so that the name is refused as the member's it is. A regression
%% test, written after the code: the build took the module of the name for
%% the dependency, and the member was unknown
member_reached_through_its_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", stack_parent()),
    write(Dir, "src/main/stack.ern", "export fn one() : Int = 1\n"),
    write(Dir, "src/user.ern",
          "export fn main() : Unit = {\n"
          "    let compare = Main.Stack.compare;\n"
          "    let _ = compare;\n"
          "    Io.println(Int.toString(Main.Stack.one()))\n"
          "}\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"user.ern:2:19: [named-member] `Main.Stack.compare` names a"
                                     " member, which an expression reaches through `compare`\n">>)).

%% report §4.2, §11.5: `Main.Stack.compare`, where the module of the type's
%% name keeps a `compare` private beside the type's exported member, is
%% that module's function and refused as private, with its export's help,
%% read from the module's source and from its compiled form's interface on
%% the load path alike. A regression test: the module's private function
%% was taken for the member, refused with the help `write compare(1, 2)`
private_module_value_beside_member_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", stack_parent()),
    write(Dir, "src/main/stack.ern",
          "fn compare(left : Int, right : Int) : Ordering = Less\n"
          "\n"
          "export fn one() : Int = 1\n"),
    User = "export fn f() : Ordering = Main.Stack.compare(1, 2)\n",
    write(Dir, "src/user.ern", User),
    Refused = <<":1:28: [private-name] Main.Stack.compare is a function Main.Stack keeps private\n"
                "1 | export fn f() : Ordering = Main.Stack.compare(1, 2)\n"
                "  |                            ^^^^^^^^^^^^^^^^^^\n"
                "  | = help: `export fn compare` in Main.Stack exports it\n">>,
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"user.ern", Refused/binary>>)),
    ok = file:delete(Dir ++ "/src/user.ern"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Alone = tmp(),
    write(Alone, "src/other.ern", User),
    ?assertEqual(1, build_err(["--source-root", Alone ++ "/src", "--build-root",
                               Alone ++ "/build", "--load-path", Dir ++ "/build",
                               Alone ++ "/src/other.ern"])),
    ?assertMatch({_, _}, said_text(<<"other.ern", Refused/binary>>)).

%% report §4.2: a module calls the module of its own type's name by the
%% qualified name the two share, `Window.open` in `epx.ern` beside its
%% private type `Window`, which has no member `open`. A regression test,
%% written after the code: the checker took the function for the type's
%% member, and the compiler crashed
parent_calls_its_child_test() ->
    Dir = tmp(),
    write(Dir, "src/epx.ern",
          "type Window = Window(id : Int)\n"
          "\n"
          "export fn main() : Unit = {\n"
          "    let window = Window(id = Window.open());\n"
          "    Io.println(Io.show(window))\n"
          "}\n"),
    write(Dir, "src/epx/window.ern", "export fn open() : Int = 42\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/epx.erc"])),
    ?assertEqual(<<"Epx.Window(id = 42)\n">>, captured()).

%% report §4.2, §4.5, Appendix H: a `compare` or a `negate` that the module
%% of a type's name declares, a function or a top-level `let`, is that
%% module's and no member of the type, which keeps its own: `compare` and
%% `<` on `Main.Stack` reach the member that `main.ern` declares, and
%% `Main.Stack.compare`, `Main.Stack.negate` and the fill `Ops(..Main.Stack)`
%% (§5.6) are `main/stack.ern`'s, in directory mode and in single-file
%% mode, the parent compiled from another source root and on the load
%% path. Written with the rule
module_value_beside_member_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", stack_parent()),
    Child = "export fn push(stack : Main.Stack, item : Int) : Main.Stack =\n"
            "    Main.Stack(items = item :: stack.items)\n"
            "\n"
            "export fn compare(left : Main.Stack, right : Main.Stack) : Ordering = Greater\n"
            "\n"
            "export let negate = 5\n",
    write(Dir, "src/main/stack.ern", Child),
    write(Dir, "src/user.ern",
          "type Ops(a) = Ops(compare : (a, a) -> Ordering)\n"
          "\n"
          "export fn main() : Unit = {\n"
          "    let one = Main.Stack.push(Main.empty(), 1);\n"
          "    let two = Main.Stack.push(one, 2);\n"
          "    let ops : Ops(Main.Stack) = Ops(..Main.Stack);\n"
          "    Io.println(Io.show(compare(one, two)));\n"
          "    Io.println(Io.show(one < two));\n"
          "    Io.println(Io.show(Main.Stack.compare(one, two)));\n"
          "    Io.println(Io.show(ops.compare(one, two)));\n"
          "    Io.println(Int.toString(Main.Stack.negate))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/user.erc"])),
    ?assertEqual(<<"Less\ntrue\nGreater\nGreater\n5\n">>, captured()),
    Alone = tmp(),
    write(Alone, "src/main/stack.ern", Child),
    ?assertEqual(0, ern(["build", "--source-root", Alone ++ "/src", "--build-root",
                         Alone ++ "/build", "--load-path", Dir ++ "/build",
                         Alone ++ "/src/main/stack.ern"])),
    ?assert(filelib:is_regular(Alone ++ "/build/main/stack.erc")).

%% report §4.2, §4.5, §11.1: in the module that declares a type, `Stack.compare`
%% names the module of the type's name's `compare` where that module exports
%% one, which the module then depends on; a cycle through it is refused as
%% any cycle is; and where the module exports none it is the member's name,
%% refused as one, and no dependency. Written with the rule
own_type_name_beside_module_test() ->
    Dir = tmp(),
    Main = fun(Body) ->
                   "export type Stack = Stack(items : List(Int))\n"
                   "\n"
                   "export fn Stack.compare(left : Stack, right : Stack) : Ordering = Equal\n"
                   "\n"
                   "export fn main() : Unit = Io.println(Io.show(" ++ Body ++ "))\n"
           end,
    write(Dir, "src/main.ern", Main("Stack.compare(1, 2)")),
    write(Dir, "src/main/stack.ern",
          "export fn compare(left : Int, right : Int) : Ordering = Greater\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"Greater\n">>, captured()),
    write(Dir, "src/main/stack.ern",
          "export fn compare(left : Main.Stack, right : Main.Stack) : Ordering = Greater\n"),
    write(Dir, "src/main.ern", Main("Stack.compare(Stack(items = []), Stack(items = []))")),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"ern build: module cycle: Main, Main.Stack\n">>)),
    write(Dir, "src/main/stack.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"main.ern:5:46: [named-member] `Main.Stack.compare` names a"
                                     " member, which an expression reaches through `compare`\n">>)).

%% report §11.1, §4.2: a `use` whose target names nothing, and a qualified
%% name of the same shape, name no module, the module before the last
%% segment neither: a misspelt one is refused as the unknown module or name
%% it is, where it was a module cycle and nothing compiled, where a module
%% that failed hid it, and where a single source asked for that module's
%% `.erc`. A target that names that module's type names the module, and the
%% cycle through it is refused. Written with the fix
named_nothing_names_no_module_test() ->
    Dir = tmp(),
    write(Dir, "src/app.ern", "export fn main() : Unit = Io.println(Handler.greet())\n"),
    write(Dir, "src/app/models/user.ern", "export fn one() : Int = 1\n"),
    write(Dir, "src/app/handler.ern", "use App.Modles\n\nexport fn greet() : String = \"hi\"\n"),
    {1, Misspelt} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertMatch({_, _}, binary:match(Misspelt, <<"src/app/handler.ern:1:5: [unknown-module] no"
                                                  " module App.Modles under the source root or"
                                                  " on the load path\n">>)),
    ?assertMatch({_, _}, binary:match(Misspelt, <<"\nern build: App is not compiled, since it"
                                                  " names App.Handler, which failed\n">>)),
    write(Dir, "src/app/handler.ern",
          "export fn greet() : String = Int.toString(App.Modles.User.one())\n"),
    {1, Qualified} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertMatch({_, _}, binary:match(Qualified, <<"[unknown-name] unknown name"
                                                   " App.Modles.User.one\n">>)),
    write(Dir, "src/app.ern", "export type Modles = Modles\n\n"
                              "export fn main() : Unit = Io.println(Handler.greet())\n"),
    write(Dir, "src/app/handler.ern", "use App.Modles\n\nexport fn greet() : String = \"hi\"\n"),
    ?assertEqual({1, <<"ern build: module cycle: App, App.Handler\n">>},
                 said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Failed = tmp(),
    write(Failed, "src/geo.ern", "export fn area() : Int = \"x\"\n"),
    write(Failed, "src/app/al.ern", "use Geo.Shapez\n\nexport fn f() : Int = 1\n"),
    {1, Hidden} = said(["build", "--build-root", Failed ++ "/build", Failed ++ "/src"]),
    ?assertMatch({_, _}, binary:match(Hidden, <<"src/app/al.ern:1:5: [unknown-module] no module"
                                                " Geo.Shapez under the source root or on the"
                                                " load path\n">>)),
    ?assertEqual(nomatch, binary:match(Hidden, <<"is not compiled">>)),
    Alone = tmp(),
    write(Alone, "src/geo.ern", "export fn area() : Int = 1\n"),
    write(Alone, "src/app/al.ern", "use Geo.Nothing\n\nexport fn f() : Int = 1\n"),
    {1, Single} = said(["build", "--source-root", Alone ++ "/src", "--build-root",
                        Alone ++ "/build", Alone ++ "/src/app/al.ern"]),
    ?assertMatch({_, _}, binary:match(Single, <<"src/app/al.ern:1:5: [unknown-module] no module"
                                                " Geo.Nothing under the source root or on the"
                                                " load path\n">>)).

%% report §4.2, §4.5: a `compare` that the module of a type's name exports,
%% where the type declares none, is that module's function and no member of
%% the type, so `compare` on the type is refused as on any type without
%% one. A regression test: the module's `compare` was taken for the type's
%% member, and the program ran it
module_compare_is_no_member_test() ->
    Dir = tmp(),
    write(Dir, "src/shapes.ern", "export type Stack = Stack(List(Int))\n"),
    write(Dir, "src/shapes/stack.ern",
          "export fn compare(left : Shapes.Stack, right : Shapes.Stack) : Ordering = Less\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Io.show(compare(Shapes.Stack([]), Shapes.Stack([1]))))\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"main.ern:2:24: [missing-member] compare needs"
                                     " Shapes.Stack.compare, and Shapes.Stack has no compare\n">>)).

%% report §4.2, §11.1: in the module that declares a type, `Stack.compare`
%% where the type derives `equality` and no `compare` is the module of the
%% type's name's, as beside a type that derives nothing, so that a build
%% of the type's module alone, the other not compiled, refuses the
%% dependency as not compiled. A regression test: the build took a type
%% with any `derives` for one with the member `compare`, and the name was
%% unknown
equality_type_name_beside_module_test() ->
    Dir = tmp(),
    write(Dir, "src/main/stack.ern", "export fn one() : Int = 1\n"),
    Refused = <<"ern build: no module Main.Stack, which Main names: ", (list_to_binary(Dir))/binary,
                "/build/main/stack.erc: no such file or directory; compile Main.Stack first\n">>,
    [begin
         write(Dir, "src/main.ern",
               ["export abstract type Stack = Stack(Int)", Derives, "\n"
                "\n"
                "export fn f(left : Int, right : Int) : Ordering = Stack.compare(left, right)\n"]),
         ?assertEqual({Derives, {1, Refused}},
                      {Derives, said(["build", "--source-root", Dir ++ "/src",
                                      "--build-root", Dir ++ "/build", Dir ++ "/src/main.ern"])})
     end || Derives <- ["", " derives equality"]].

%% report §4.2, §4.9, §11.5: a call of a function of the module of a type's
%% name whose requirement the caller does not declare is the module's
%% function, named whole, `Main.Stack.least`. A regression test, written
%% after the code: the checker took it for the type's member
shared_namespace_requirement_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", stack_parent()),
    write(Dir, "src/main/stack.ern",
          "export fn least(left : a, right : a) : a needs a.compare =\n"
          "    if left < right then left else right\n"),
    write(Dir, "src/user.ern",
          "fn f(left : b, right : b) : b = Main.Stack.least(left, right)\n" ++ hello()),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"user.ern:1:33: [undeclared-requirement] Main.Stack.least"
                                     " needs b.compare, which f does not declare\n">>)).

%% report §4.2: a module under the parent's namespace is reached from the
%% parent by its last segment, the shortest resolving form, its functions,
%% its types, and its constructors alike
nested_module_test() ->
    Dir = tmp(),
    write(Dir, "src/main/stack.ern",
          "export type Item = Item(Int)\n"
          "export fn push(i : Item) : Int = match i { Item(n) -> n + 1 }\n"),
    write(Dir, "src/main.ern",
          "fn count(i : Stack.Item) : Int = Stack.push(i)\n"
          "export fn main() : Unit =\n"
          "    Io.println(Int.toString(count(Stack.Item(1))))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"2\n">>, captured()).

%% report §4.2: a qualified name resolves from the writer's namespace
%% outward, its first segment climbing and the rest descending. In
%% `Top.Shell.Complete`, `Command.parse` is the sibling's function,
%% `Region.Region` the sibling's type, and its constructor in an expression
%% and a pattern, `..Command` a fill from the sibling, `Shell.attach` the
%% parent's function and `Int.toString` the standard library's; `Top`
%% reaches its grandchild by `Shell.Complete.run`. A regression test,
%% written after the code; it does not cover a module of a load path root,
%% which the climb asks of as it asks of a source
relative_lookup_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern", "export fn main() : Unit = Io.println(Shell.Complete.run())\n"),
    write(Dir, "src/top/shell.ern",
          "export fn attach() : String = \"attach\"\n"
          "\n"
          "export fn parsed() : String = Command.parse()\n"),
    write(Dir, "src/top/shell/command.ern", "export fn parse() : String = \"parse\"\n"),
    write(Dir, "src/top/shell/region.ern", "export type Region = Region(Int)\n"),
    write(Dir, "src/top/shell/complete.ern",
          "type Parsing = Parsing(parse : () -> String)\n"
          "\n"
          "fn width(region : Region.Region) : Int = match region { Region.Region(n) -> n }\n"
          "\n"
          "export fn run() : String = {\n"
          "    let filled = Parsing(..Command);\n"
          "    filled.parse() <> \" \" <> Shell.attach() <> \" \" <> Shell.parsed() <> \" \"\n"
          "        <> Int.toString(width(Region.Region(3)))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/top.erc"])),
    ?assertEqual(<<"parse attach parse 3\n">>, captured()).

%% report §5.6, §11.1: a fill names a module's namespace, `..Net.Http`,
%% and the module is a dependency as any module a qualified name names. A
%% regression test, written after the fix: the build took the namespace
%% before the name for the module's, found none, and the fill lacked every
%% field
fill_from_a_module_test() ->
    Dir = tmp(),
    write(Dir, "src/net/http.ern", "export fn parse() : String = \"parse\"\n"),
    write(Dir, "src/main.ern",
          "type Parsing = Parsing(parse : () -> String)\n"
          "\n"
          "export fn main() : Unit = {\n"
          "    let filled = Parsing(..Net.Http);\n"
          "    Io.println(filled.parse())\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"parse\n">>, captured()).

%% report §4.2: where two namespaces hold a first segment, the nearer wins.
%% In `Top.Shell.User`, `Util.name` is `Top.Shell.Util`'s, and `Top.Util`,
%% whose first segment is found at the root, reaches the farther
%% `Top.Util`; the root's `Util`, which `Main` reaches by `Util.name`, no
%% name in `Top.Shell` reaches. A regression test, written after the code
nearer_namespace_wins_test() ->
    Dir = tmp(),
    write(Dir, "src/util.ern", "export fn name() : String = \"root\"\n"),
    write(Dir, "src/top/util.ern", "export fn name() : String = \"top\"\n"),
    write(Dir, "src/top/shell/util.ern", "export fn name() : String = \"shell\"\n"),
    write(Dir, "src/top/shell/user.ern",
          "export fn both() : String = Util.name() <> \" \" <> Top.Util.name()\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Util.name() <> \" \" <> Top.Shell.User.both())\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"root shell top\n">>, captured()).

%% report §4.2, §11.5: a qualified name unknown in the nearer namespace its
%% first segment found, where a module of that segment stands at the root,
%% which is out of reach from the writer, has a help naming the hiding
%% module: `Util.g` in `Top.Shell` is `Top.Shell.Util`'s, and the root's
%% `Util` declares it. The root holds the libraries of the toolchain's own,
%% each under a root of the load path, and a type's name is helped as a
%% value's: `Json.Value` in `Top.Shell`, beside `top/shell/json/`, which
%% holds a module and so is `Top.Shell.Json`, names the root's `Json` no
%% more. Where no module of the first segment stands at the root, nothing
%% is out of reach, and the unknown name has no help
hidden_name_help_test() ->
    Calls = "export fn main() : Unit = Io.println(Int.toString(Util.g()))\n",
    Hides = fun(Name) ->
                    iolist_to_binary(["help: ", Name, " here is Top.Shell.", Name, ", which hides"
                                      " the root's ", Name, " from Top.Shell; give it another"
                                      " name to reach the root's\n"])
            end,
    [begin
         Dir = tmp(),
         [write(Dir, "src/" ++ File, Text) || {File, Text} <- Files],
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertMatch({Files, {_, _}}, {Files, binary:match(Said, Unknown)}),
         ?assertMatch({Files, true},
                      {Files, case Help of
                                  none -> binary:match(Said, <<"help:">>) =:= nomatch;
                                  _ -> binary:match(Said, Help) =/= nomatch
                              end})
     end
     || {Files, Unknown, Help} <-
            [{[{"util.ern", "export fn g() : Int = 1\n"},
               {"top/shell/util.ern", "export fn f() : Int = 2\n"},
               {"top/shell.ern", Calls}],
              <<"shell.ern:1:51: [unknown-name] unknown name Top.Shell.Util.g\n">>, Hides("Util")},
             {[{"top/shell/json/pretty.ern", "export fn pretty() : String = \"pretty\"\n"},
               {"top/shell.ern", "export fn valued(value : Json.Value) : Int = 0\n"}],
              <<"shell.ern:1:26: [unknown-name] unknown type Top.Shell.Json.Value\n">>,
              Hides("Json")},
             {[{"top/shell/util.ern", "export fn f() : Int = 2\n"},
               {"top/shell.ern", Calls}],
              <<"shell.ern:1:51: [unknown-name] unknown name Top.Shell.Util.g\n">>, none}]].

%% report §11.5: `ern build` helps an unknown qualified name, a type's
%% among them, with the nearest name of its kind its namespace exports,
%% the standard library's, a program's module's and the prelude's alike,
%% written in its shortest form where the error stands; where none is
%% near, `fold` 0.833 like `foldLeft`, with the names that begin with the
%% one written, and else with none, nor with `:browse`, the prompt's; a
%% conversion named as another language names it, `Int.parse`, or under
%% its argument's namespace, `Option.toEither`, with the conversion in
%% their place; a help §4.2 gives stands in the place of each, the one
%% that names a nearer module hiding the root's, though `totals` is near
%% `total` at 0.944, and the one that names a module hiding a library's
nearest_name_help_test() ->
    Dir = tmp(),
    write(Dir, "src/shapes.ern", "export type Shape = Circle(Float) | Square(Float)\n"
                                 "export fn area(s : Shape) : Float = 1.0\n"),
    write(Dir, "src/top/shell/codec.ern", "export fn encode(n : Int) : String = \"x\"\n"),
    write(Dir, "src/top/shell.ern", "export fn coded() : String = Codec.encod(1)\n"),
    write(Dir, "src/main.ern",
          "fn a() : Float = Shapes.areaa(Shapes.Circle(1.0))\n"
          "fn b() : Shapes.Shape = Shapes.Circel(1.0)\n"
          "fn c() : Unit = List.foreach([1], fn(x) = Unit)\n"
          "fn d() : Int = List.fold([1], 0, fn(s, x) = s + x)\n"
          "fn e(s : Shapes.Shap) : Int = 0\n"
          "fn f() : Int = Prelude.zz\n"
          "fn g() : Unit = { let _ = Prelude.spwan(fn() = Unit); Unit }\n"
          "fn h(text : String) : Option(Int) = Int.parse(text)\n"
          "fn i() : Either(String, Int) = Option.toEither(Some(1), \"none\")\n"
          "export fn main() : Unit = Unit\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    [?assertMatch({Line, {_, _}}, {Line, binary:match(Said, Line)})
     || Line <- [<<"main.ern:1:18: [unknown-name] unknown name Shapes.areaa\n">>,
                 <<"help: the nearest name Shapes exports is `Shapes.area`\n">>,
                 <<"main.ern:2:25: [unknown-name] unknown constructor Shapes.Circel\n">>,
                 <<"help: the nearest name Shapes exports is `Shapes.Circle`\n">>,
                 <<"help: the nearest name List exports is `List.forEach`\n">>,
                 <<"main.ern:4:16: [unknown-name] unknown name List.fold\n">>,
                 <<"help: the names List exports that begin with `fold` are `List.foldLeft` and"
                   " `List.foldRight`\n">>,
                 <<"main.ern:5:10: [unknown-name] unknown type Shapes.Shap\n">>,
                 <<"help: the nearest name Shapes exports is `Shapes.Shape`\n">>,
                 <<"main.ern:6:16: [unknown-name] unknown name Prelude.zz\n">>,
                 <<"main.ern:7:27: [unknown-name] unknown name Prelude.spwan\n">>,
                 <<"help: the nearest name Prelude exports is `spawn`\n">>,
                 <<"main.ern:8:37: [unknown-name] unknown name Int.parse\n">>,
                 <<"help: the conversion from String to Int is `String.toInt`\n">>,
                 <<"main.ern:9:32: [unknown-name] unknown name Option.toEither\n">>,
                 <<"help: the conversion from Option to Either is `Either.fromOption`\n">>,
                 <<"shell.ern:1:30: [unknown-name] unknown name Top.Shell.Codec.encod\n">>,
                 <<"help: the nearest name Top.Shell.Codec exports is `Codec.encode`\n">>]],
    ?assertEqual([nomatch],
                 [binary:match(Error, <<"help:">>)
                  || Error <- binary:split(Said, <<"\n\n">>, [global]),
                     binary:match(Error, <<"unknown name Prelude.zz\n">>) =/= nomatch]),
    Hidden = tmp(),
    write(Hidden, "src/util.ern", "export fn total() : Int = 1\n"),
    write(Hidden, "src/top/shell/util.ern", "export fn totals() : Int = 2\n"),
    write(Hidden, "src/top/shell.ern",
          "export fn main() : Unit = Io.println(Int.toString(Util.total()))\n"),
    write(Hidden, "src/json.ern", "export fn encode(n : Int) : String = \"x\"\n"),
    write(Hidden, "src/user.ern", "export fn coded() : String = Json.encod(1)\n"),
    {1, HiddenSaid} = said(["build", "--build-root", Hidden ++ "/build", Hidden ++ "/src"]),
    [?assertMatch({Line, {_, _}}, {Line, binary:match(HiddenSaid, Line)})
     || Line <- [<<"help: Util here is Top.Shell.Util, which hides the root's Util from"
                   " Top.Shell; give it another name to reach the root's\n">>,
                 <<"json.ern, which hides the library Json; give it another name to reach the"
                   " library's\n">>]],
    ?assertEqual(nomatch, binary:match(HiddenSaid, <<"nearest">>)).

%% report §5.6, §4.2, §11.5: a fill's namespace whose first segment is
%% found nowhere, every field given beside it, is refused as a qualified
%% name's is, by naming the module; one that names a module of the tree, a
%% type it exports or a type of the module's own builds
fill_namespace_found_nowhere_test() ->
    Dir = tmp(),
    Ops = "type Rank = Rank(Int) derives compare\n"
          "type Ops = Ops(compare : (Int, Int) -> Ordering)\n"
          "type RankOps = RankOps(compare : (Rank, Rank) -> Ordering)\n",
    write(Dir, "src/geo.ern", "export type Point = Point(x : Int)\n"),
    write(Dir, "src/main.ern", Ops ++ "fn f() : Ops = Ops(..Nope, =compare)\n"
                                      "export fn main() : Unit = Unit\n"),
    Build = ["build", "--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertMatch({_, 1, {_, _}},
                 said_holding(Build, <<"main.ern:4:22: [unknown-module] no module Nope under the"
                                       " source root or on the load path\n">>)),
    write(Dir, "src/main.ern", Ops ++ "fn f() : Ops = Ops(..Geo, =compare)\n"
                                      "fn g() : Ops = Ops(..Geo.Point, =compare)\n"
                                      "fn h() : RankOps = RankOps(..Rank, =compare)\n"
                                      "export fn main() : Unit = {\n"
                                      "    let _ = #(f(), g(), h());\n"
                                      "    Unit\n"
                                      "}\n"),
    ?assertMatch({0, _}, said(Build)).

%% report §11.5, §5.6: a fill's namespace that a field is filled from,
%% whose first segment is found nowhere, is refused as a qualified name's
%% is, by naming the module: at each use with the help that names the
%% nearest namespace, `List` for `Lst`, where one is near, and where none
%% is once in the module, at its first use, a call's later use among them.
%% A module at the source root, which the build compiles first, is found,
%% and a field it lacks is §5.6's refusal. A regression test: each was
%% refused as a namespace that lacks the field
fill_namespace_found_nowhere_filled_test() ->
    Dir = tmp(),
    write(Dir, "src/geo.ern", "export fn origin() : Int = 0\n"),
    write(Dir, "src/main.ern", "type R = R(reverse : (List(Int)) -> List(Int))\n"
                               "type G = G(origin : () -> Int, width : () -> Int)\n"
                               "fn a() : R = R(..Lst)\n"
                               "fn b() : R = R(..Lst)\n"
                               "fn c() : R = R(..Zzqx)\n"
                               "fn d() : List(Int) = Zzqx.reverse([1])\n"
                               "fn e() : R = R(..Zzqx)\n"
                               "fn f() : G = G(..Geo)\n"
                               "export fn main() : Unit = Unit\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    Count = fun(Text) -> length(binary:matches(Said, Text)) end,
    Nowhere = fun(Segment) ->
                  <<" no module ", Segment/binary, " under the source root or on the load path\n">>
              end,
    ?assertEqual([1, 1, 2, 1, 1, 1, 0],
                 [Count(<<"main.ern:3:18: [unknown-module]", (Nowhere(<<"Lst">>))/binary>>),
                  Count(<<"main.ern:4:18: [unknown-module]", (Nowhere(<<"Lst">>))/binary>>),
                  Count(<<"help: the nearest name is `List`\n">>),
                  Count(<<"main.ern:5:18: [unknown-module]", (Nowhere(<<"Zzqx">>))/binary>>),
                  Count(Nowhere(<<"Zzqx">>)),
                  Count(<<"main.ern:8:18: [fill-lacks-field] `G(..Geo)` lacks width: Geo has no"
                          " width\n">>),
                  Count(<<"lacks reverse">>)]).

%% report §4.2, §5.6: under a `use`, its target's last segment names the
%% target throughout the module, a module's and a directory's: before a
%% function, a value, a type, an alias, a constructor in an expression and
%% in a pattern, as a fill's namespace and before a module under the
%% target. The `use` stands beside a type of that name, on which a member
%% is declared; one under which no name is written is accepted, and its
%% module is a dependency all the same, which a directory's namespace is not
use_names_its_target_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/secret_box.ern",
          "export type Key = Key(Int)\n"
          "export type alias Bytes = List(Int)\n"
          "export fn seal(text : String, key : Key) : String = text <> Int.toString(size(key))\n"
          "export fn size(key : Key) : Int = match key {\n"
          "    Key(n) -> n\n"
          "}\n"
          "export fn count(bytes : Bytes) : Int = List.size(bytes)\n"),
    write(Dir, "src/lib/secret_box/nonce.ern", "export let length : Int = 24\n"),
    write(Dir, "src/lib/dir/inner.ern", "export fn inner() : Int = 7\n"),
    write(Dir, "src/lib/unused.ern", "export let one : Int = 1\n"),
    write(Dir, "src/main.ern",
          "use Lib.SecretBox\n"
          "use Lib.Dir\n"
          "use Lib.Unused\n"
          "\n"
          "type SecretBox = SecretBox(Int)\n"
          "\n"
          "fn SecretBox.+(a : SecretBox, b : SecretBox) : SecretBox = match #(a, b) {\n"
          "    #(SecretBox(x), SecretBox(y)) -> SecretBox(x + y)\n"
          "}\n"
          "\n"
          "type Sizes = Sizes(size : (SecretBox.Key) -> Int)\n"
          "\n"
          "fn unwrap(key : SecretBox.Key) : Int = match key {\n"
          "    SecretBox.Key(n) -> n\n"
          "}\n"
          "\n"
          "export fn main() : Unit = {\n"
          "    let sizes = Sizes(..SecretBox);\n"
          "    let SecretBox(sum) = SecretBox(1) + SecretBox(2);\n"
          "    let bytes : SecretBox.Bytes = [1, 2];\n"
          "    Io.println(SecretBox.seal(\"sealed \", SecretBox.Key(4)));\n"
          "    Io.println(Int.toString(sizes.size(SecretBox.Key(3)) + unwrap(SecretBox.Key(5))\n"
          "                            + sum + SecretBox.count(bytes) + Dir.Inner.inner()\n"
          "                            + SecretBox.Nonce.length))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {ok, Main} = file:read_file(Dir ++ "/build/main.erc"),
    {ok, #{deps := Dependencies}} = ern_interface:read(Main),
    ?assertEqual([['Lib', 'Dir', 'Inner'], ['Lib', 'SecretBox'], ['Lib', 'SecretBox', 'Nonce'],
                  ['Lib', 'Unused']],
                 lists:sort([Dependency || {Dependency, _} <- Dependencies])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertMatch({_, _}, said_text(<<"sealed 4\n44\n">>)).

%% report §4.2, §11.5: a `use` that §4.2 refuses is reported at its target
%% and alone: a target that names no namespace by its whole name; one that
%% names a type, an alias or a constructor, with the help that writes the
%% `use` of its module, or that names it where that `use` would shorten
%% nothing; one whose shortest resolving form is one segment, however it
%% is written; and a second `use` of one last segment, the first labeled,
%% with the help that tells two targets apart
use_refused_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/lib/secret_box.ern", "export type Key = Key(Int)\n"
                                              "export type alias Bytes = List(Int)\n"
                                              "export type Shape = Circle | Dot\n"),
         write(Dir, "src/stack.ern", "export type Item = Item(Int)\n"),
         write(Dir, "src/top/shell/command.ern", "export let one : Int = 1\n"),
         write(Dir, "src/other/secret_box.ern", "export let two : Int = 2\n"),
         write(Dir, "src/" ++ File, Uses ++ "\nexport fn main() : Unit = Unit\n"
                                             "fn wrong() : Int = \"s\"\n"),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertEqual({Uses, [Error | Lines]},
                      {Uses, [Line || Line <- [Error | Lines],
                                      binary:match(Said, Line) =/= nomatch]}),
         ?assertEqual({Uses, 1}, {Uses, length(binary:matches(Said, <<": [">>))})
     end
     || {File, Uses, Error, Lines} <-
            [{"main.ern", "use Lib.Nope\nuse Io\n",
              <<"main.ern:1:5: [unknown-module] no module Lib.Nope under the source root or on the"
                " load path\n1 | use Lib.Nope\n  |     ^^^^^^^^\n">>, []},
             {"main.ern", "use Lib.SecretBox.Key\n",
              <<"main.ern:1:5: [use-of-declaration] Lib.SecretBox.Key is a type, which no `use`"
                " names\n">>,
              [<<"help: write `use Lib.SecretBox`, and `SecretBox.Key` then names it\n">>]},
             {"main.ern", "use Lib.SecretBox.Bytes\n",
              <<"main.ern:1:5: [use-of-declaration] Lib.SecretBox.Bytes is an alias, which no"
                " `use` names\n">>,
              [<<"help: write `use Lib.SecretBox`, and `SecretBox.Bytes` then names it\n">>]},
             {"main.ern", "use Lib.SecretBox.Circle\n",
              <<"main.ern:1:5: [use-of-declaration] Lib.SecretBox.Circle is a constructor, which"
                " no `use` names\n">>,
              [<<"help: write `use Lib.SecretBox`, and `SecretBox.Circle` then names it\n">>]},
             {"main.ern", "use Stack.Item\n",
              <<"main.ern:1:5: [use-of-declaration] Stack.Item is a type, which no `use`"
                " names\n">>,
              [<<"help: `Stack.Item` names it without a `use`\n">>]},
             {"main.ern", "use Io\n",
              <<"main.ern:1:5: [use-shortens-nothing] a `use` of Io shortens nothing\n">>,
              [<<"help: `Io` names it already\n">>]},
             {"top/shell.ern", "use Top.Shell.Command\n",
              <<"top/shell.ern:1:5: [use-shortens-nothing] a `use` of Top.Shell.Command shortens"
                " nothing\n">>,
              [<<"help: `Command` names it already\n">>]},
             {"top/shell.ern", "use Command\n",
              <<"top/shell.ern:1:5: [use-shortens-nothing] a `use` of Top.Shell.Command shortens"
                " nothing\n">>,
              [<<"help: `Command` names it already\n">>]},
             {"main.ern", "use Lib.SecretBox\nuse Lib.SecretBox\n",
              <<"main.ern:2:5: [duplicate-use] Lib.SecretBox has two `use`s\n">>,
              [<<"1 | use Lib.SecretBox\n  |     ------------- first written here\n">>]},
             {"main.ern", "use Lib.SecretBox\nuse Other.SecretBox\n",
              <<"main.ern:2:5: [duplicate-use] the `use`s of Lib.SecretBox and Other.SecretBox"
                " both give the name SecretBox\n">>,
              [<<"  |     ------------- first written here\n">>,
               <<"help: name them `Lib.SecretBox` and `Other.SecretBox`\n">>]}]].

%% report §11.5, §4.2: the help of a `use` refused at its target writes
%% the name that names it where the `use` stands, in its shortest resolving
%% form: under a `use` that gives it, `Box.Key`, and the prelude's and the
%% module's own plain, the module's own named plain in the message too, a
%% one-segment target among them; none where another `use` hides that
%% name's first segment. A target that names what its module keeps private
%% is refused as a private name; a `use` that would shorten nothing where
%% another gives its last segment is the second `use` of that segment, in
%% either order; and a target whose first segment is another `use`'s last
%% has the help that writes it whole where so written it names a
%% namespace, and none where it names nothing. Written with the fix
use_refused_help_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/lib/secret_box.ern", "export type Key = Key(Int)\n"
                                              "type Hidden = Hidden\n"
                                              "export fn hidden() : Int = match Hidden {\n"
                                              "    Hidden -> 1\n"
                                              "}\n"),
         write(Dir, "src/stack.ern", "export type Item = Item(Int)\n"),
         write(Dir, "src/other/stack.ern", "export let two : Int = 2\n"),
         write(Dir, "src/lib/box.ern", "export let one : Int = 1\n"),
         write(Dir, "src/top/box.ern", "export let three : Int = 3\n"),
         write(Dir, "src/net/http/client.ern", "export let four : Int = 4\n"),
         write(Dir, "src/" ++ File, Uses ++ "\ntype Foo = Foo\n\n"
                                             "export fn main() : Unit = Unit\n"),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertEqual({Uses, Lines}, {Uses, [Line || Line <- Lines,
                                                     binary:match(Said, Line) =/= nomatch]}),
         ?assertEqual({Uses, 1}, {Uses, length(binary:matches(Said, <<": [">>))}),
         ?assertEqual({Uses, length(Lines) - 1},
                      {Uses, length(binary:matches(Said, <<"help: ">>))})
     end
     || {File, Uses, Lines} <-
            [{"main.ern", "use Lib.SecretBox\nuse Lib.SecretBox.Key\n",
              [<<"main.ern:2:5: [use-of-declaration] Lib.SecretBox.Key is a type, which no `use`"
                 " names\n">>,
               <<"help: `SecretBox.Key` names it\n">>]},
             {"main.ern", "use Prelude.Some\n",
              [<<"main.ern:1:5: [use-of-declaration] Prelude.Some is a constructor, which no"
                 " `use` names\n">>,
               <<"help: `Some` names it without a `use`\n">>]},
             {"main.ern", "use Prelude.Option\n",
              [<<"[use-of-declaration] Prelude.Option is a type, which no `use` names\n">>,
               <<"help: `Option` names it without a `use`\n">>]},
             {"main.ern", "use Other.Stack\nuse Stack.Item\n",
              [<<"main.ern:2:5: [use-of-declaration] Stack.Item is a type, which no `use`"
                 " names\n">>]},
             {"main.ern", "use Lib.SecretBox.Hidden\n",
              [<<"main.ern:1:5: [private-name] Lib.SecretBox.Hidden is a type Lib.SecretBox"
                 " keeps private\n">>,
               <<"help: `export type Hidden` in Lib.SecretBox exports it\n">>]},
             {"main.ern", "use Main.Foo\n",
              [<<"main.ern:1:5: [use-of-declaration] Foo is a type, which no `use` names\n">>,
               <<"help: `Foo` names it without a `use`\n">>]},
             {"main.ern", "use Foo\n",
              [<<"main.ern:1:5: [use-of-declaration] Foo is a type, which no `use` names\n">>,
               <<"help: `Foo` names it without a `use`\n">>]},
             {"top/app.ern", "use Lib.Box\nuse Top.Box\n",
              [<<"top/app.ern:2:5: [duplicate-use] the `use`s of Lib.Box and Top.Box both give"
                 " the name Box\n">>,
               <<"help: name them `Lib.Box` and `Box`\n">>]},
             {"top/app.ern", "use Top.Box\nuse Lib.Box\n",
              [<<"top/app.ern:2:5: [duplicate-use] the `use`s of Top.Box and Lib.Box both give"
                 " the name Box\n">>,
               <<"help: name them `Box` and `Lib.Box`\n">>]},
             {"main.ern", "use Net.Http\nuse Http.Client\n",
              [<<"main.ern:2:5: [unknown-module] no module Http.Client under the source root or"
                 " on the load path\n">>,
               <<"help: write `use Net.Http.Client`\n">>]},
             {"main.ern", "use Net.Http\nuse Http.Nope\n",
              [<<"main.ern:2:5: [unknown-module] no module Http.Nope under the source root or on"
                 " the load path\n">>]}]].

%% report §4.2, §11.5: a `use`'s target is written in its shortest
%% resolving form, and one written longer is a `use` §4.2 refuses, reported
%% alone at its target, as any name so written is, the first refused `use`
%% in source order the one reported, whichever refusal it is
use_target_written_longer_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/top/lib/d.ern", "export fn f() : Int = 1\n"),
         write(Dir, "src/top/app.ern", Uses ++ "\n"
                                       "export fn g() : Int = D.f()\n"
                                       "fn h() : Int = \"s\"\n"),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertEqual({Uses, Lines},
                      {Uses, [Line || Line <- Lines, binary:match(Said, Line) =/= nomatch]}),
         ?assertEqual({Uses, 1}, {Uses, length(binary:matches(Said, <<": [">>))})
     end
     || {Uses, Lines} <-
            [{"use Top.Lib.D\n",
              [<<"app.ern:1:5: [overqualified-name] Top.Lib.D is written longer than its"
                 " shortest resolving form\n">>,
               <<"help: write `Lib.D`\n">>]},
             {"use Top.Lib.D\nuse Io\n",
              [<<"app.ern:1:5: [overqualified-name] Top.Lib.D is written longer than its"
                 " shortest resolving form\n">>]},
             {"use Io\nuse Top.Lib.D\n",
              [<<"app.ern:1:5: [use-shortens-nothing] a `use` of Io shortens nothing\n">>]}]].

%% report §11.5, §4.2: the help for two `use`s of one last segment names
%% each target by the fewest of its last segments, two or more, that tell
%% it from the other, one segment before the last, two, or every one, and
%% by its whole name where fewer do not, with each `use` those names need,
%% written in its shortest resolving form from Top.App; where the names
%% need no `use`, whole names or names its namespace reaches, it names them
%% alone
use_two_of_one_segment_help_test() ->
    Modules = ["a/b/c/d", "a/b/x/d", "x/y/z/d", "a/q/c/d", "a/d", "x/d", "a/b/d", "top/lib/d",
               "top/c/d"],
    [begin
         Dir = tmp(),
         [write(Dir, "src/" ++ Module ++ ".ern", "export let one : Int = 1\n")
          || Module <- Modules],
         write(Dir, "src/top/app.ern", Uses ++ "\nexport fn main() : Unit = Unit\n"),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertMatch({Uses, {_, _}}, {Uses, binary:match(Said, <<"help: ", Help/binary, "\n">>)})
     end
     || {Uses, Help} <-
            [{"use A.B.C.D\nuse A.B.X.D\n",
              <<"write `use A.B.C` and `use A.B.X`, and name them `C.D` and `X.D`">>},
             {"use A.B.C.D\nuse X.Y.Z.D\n",
              <<"write `use A.B.C` and `use X.Y.Z`, and name them `C.D` and `Z.D`">>},
             {"use A.B.C.D\nuse A.Q.C.D\n",
              <<"write `use A.B` and `use A.Q`, and name them `B.C.D` and `Q.C.D`">>},
             {"use A.D\nuse X.D\n", <<"name them `A.D` and `X.D`">>},
             {"use A.B.D\nuse X.D\n", <<"write `use A.B`, and name them `B.D` and `X.D`">>},
             {"use Lib.D\nuse C.D\n", <<"name them `Lib.D` and `C.D`">>},
             {"use Lib.D\nuse X.Y.Z.D\n",
              <<"write `use X.Y.Z`, and name them `Lib.D` and `Z.D`">>}]].

%% report §4.2, §11.5: a `use` hides the namespace the lookup outward
%% would find by its last segment. A name unknown under the target has the
%% help that names the two: where the hidden module stands at the root, it
%% drops the `use`; where it stands nearer, it writes the name with another
%% first segment that reaches it, after `..` for a fill's namespace, which
%% the build takes. The target's name written whole under the `use` is
%% longer than its shortest resolving form, the `use`'s, and a help that
%% writes code writes it so
use_hides_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/box.ern", "export fn open() : Int = 1\n"),
         write(Dir, "src/lib/box.ern", "export type Key = Key(Int)\n"
                                       "export fn seal() : Int = 2\n"),
         write(Dir, "src/top/box.ern", "export fn open() : Int = 3\n"),
         write(Dir, "src/" ++ File, "use Lib.Box\n\n" ++ Body),
         {Status, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertEqual({Body, Expected},
                      {Body, {Status, [Line || Line <- Lines,
                                               binary:match(Said, Line) =/= nomatch]}})
     end
     || {File, Body, {_, Lines} = Expected} <-
            [{"main.ern", "export fn main() : Int = Box.open()\n",
              {1, [<<"main.ern:3:26: [unknown-name] unknown name Lib.Box.open\n">>,
                   <<"help: Box here is Lib.Box, which this module's `use` names; drop the `use`"
                     " to reach the root's Box\n">>]}},
             {"top/app.ern", "export fn main() : Int = Box.open()\n",
              {1, [<<"app.ern:3:26: [unknown-name] unknown name Lib.Box.open\n">>,
                   <<"help: Box here is Lib.Box, which this module's `use` names; write"
                     " `Top.Box.open` to reach Top.Box\n">>]}},
             {"top/app.ern",
              "type Ops = Ops(open : () -> Int)\n\nfn ops() : Ops = Ops(..Box.Nope)\n",
              {1, [<<"app.ern:5:24: [unknown-name] unknown type Lib.Box.Nope\n">>,
                   <<"help: Box here is Lib.Box, which this module's `use` names; write"
                     " `..Top.Box.Nope` to reach Top.Box\n">>]}},
             {"top/app.ern", "export fn main() : Int = Box.seal() + Top.Box.open()\n", {0, []}},
             {"top/app.ern", "export fn main() : Int = Lib.Box.seal()\n",
              {1, [<<"app.ern:3:26: [overqualified-name] Lib.Box.seal is written longer than its"
                     " shortest resolving form\n">>,
                   <<"help: write `Box.seal`\n">>]}},
             {"top/app.ern", "export fn key(x : Int) : Box.Key = Box.Key(=x)\n",
              {1, [<<"[one-positional-field] Lib.Box.Key has one positional field\n">>,
                   <<"help: write `Box.Key(x)`\n">>]}}]].

%% report §4.2, §11.5: under a `use`, where the target exports a name near
%% the one written, the help begins with the nearest name's in place of its
%% first clause and keeps the way to the hidden module after its `;`; and
%% the help names the `use` the name was written through, the longest
%% target before it, whatever the order of the targets' last segments.
%% Written with the fix
use_hides_near_name_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/box.ern", "export fn open() : Int = 1\n"),
         write(Dir, "src/lib/box.ern", "export fn opened() : Int = 2\n"),
         write(Dir, "src/lib/box/inner.ern", "export fn one() : Int = 4\n"),
         write(Dir, "src/lib/box/a.ern", "export fn one() : Int = 5\n"),
         write(Dir, "src/top/box.ern", "export fn open() : Int = 3\n"),
         write(Dir, "src/top/inner.ern", "export fn one() : Int = 6\n"),
         write(Dir, "src/top/a.ern", "export fn one() : Int = 7\n"),
         write(Dir, "src/" ++ File, Uses ++ "\n" ++ Body),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertEqual({Body, Lines},
                      {Body, [Line || Line <- Lines, binary:match(Said, Line) =/= nomatch]})
     end
     || {File, Uses, Body, Lines} <-
            [{"main.ern", "use Lib.Box\n", "export fn main() : Int = Box.open()\n",
              [<<"help: the nearest name Lib.Box exports is `Box.opened`; drop the `use` to"
                 " reach the root's Box\n">>]},
             {"top/app.ern", "use Lib.Box\n", "export fn main() : Int = Box.open()\n",
              [<<"help: the nearest name Lib.Box exports is `Box.opened`; write"
                 " `Top.Box.open` to reach Top.Box\n">>]},
             {"top/app.ern", "use Lib.Box\nuse Lib.Box.Inner\n",
              "export fn main() : Int = Inner.nope()\n",
              [<<"help: Inner here is Lib.Box.Inner, which this module's `use` names; write"
                 " `Top.Inner.nope` to reach Top.Inner\n">>]},
             {"top/app.ern", "use Lib.Box\nuse Lib.Box.A\n",
              "export fn main() : Int = A.nope()\n",
              [<<"help: A here is Lib.Box.A, which this module's `use` names; write"
                 " `Top.A.nope` to reach Top.A\n">>]}]].

%% report §11.5: where one module the job reaches, and no other, has a
%% first segment found nowhere as the last of two or more, the help writes
%% its `use` and the module the `use` then names, at each use, and no name
%% under it, which the help does not read: `Order.None` where `Shop.Order`
%% exports no `None` has it too; where two have it, neither is named, and
%% the segment is refused once. Written with the fix, and a regression
%% test of issue 125: the help wrote `Order.None` then names it, which the
%% `use` it wrote refused again
module_named_by_its_last_segment_test() ->
    Dir = tmp(),
    write(Dir, "src/shop/order.ern", "export fn parse(s : String) : Int = 1\n"),
    write(Dir, "src/main.ern", "export fn main() : Int = Order.parse(\"x\")\n\n"
                               "fn other() : Int = Order.parse(\"y\")\n\n"
                               "fn none() : Unit = Io.println(Io.show(Order.None))\n"),
    Help = <<"help: write `use Shop.Order`, and `Order` then names it\n">>,
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertEqual(3, length(binary:matches(Said, Help))),
    ?assertEqual(nomatch, binary:match(Said, <<"Order.None` then">>)),
    ?assertEqual(3, length(binary:matches(Said, <<"[unknown-module] no module Order under the"
                                                  " source root or on the load path\n">>))),
    write(Dir, "src/other/order.ern", "export fn x() : Int = 1\n"),
    {1, Two} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertEqual(nomatch, binary:match(Two, <<"help:">>)),
    ?assertEqual(1, length(binary:matches(Two, <<"[unknown-module]">>))).

%% report §11.5, §4.2: the help writes no `use` that does not reach the one
%% module whose last segment is the first found nowhere: from `Top.App`,
%% beside `Top.Shop`, `use Shop.Order` names `Top.Shop.Order`, so
%% `Order.parse` with `shop/order.ern` at the root has the help it would
%% have without that module, none here, and is refused once; from `Top.App`
%% the help writes the `use` of `Top.Shop.Order` as `Shop.Order`, which
%% reaches it. A regression test: the help wrote `use Shop.Order`, which
%% was refused as `no module Top.Shop.Order`
use_help_out_of_reach_test() ->
    Dir = tmp(),
    write(Dir, "src/shop/order.ern", "export fn parse(s : String) : Int = 1\n"),
    write(Dir, "src/top/shop.ern", "export fn x() : Int = 1\n"),
    write(Dir, "src/top/app.ern", "export fn main() : Int = Order.parse(\"x\")\n\n"
                                  "fn other() : Int = Order.parse(\"y\")\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    ?assertEqual(nomatch, binary:match(Said, <<"help:">>)),
    ?assertEqual(1, length(binary:matches(Said, <<"app.ern:1:26: [unknown-module] no module Order"
                                                  " under the source root or on the load"
                                                  " path\n">>))),
    ?assertEqual(1, length(binary:matches(Said, <<"[unknown-module]">>))),
    Nested = tmp(),
    write(Nested, "src/top/shop.ern", "export fn x() : Int = 1\n"),
    write(Nested, "src/top/shop/order.ern", "export fn parse(s : String) : Int = 1\n"),
    write(Nested, "src/top/app.ern", "export fn main() : Int = Order.parse(\"x\")\n\n"
                                     "fn other() : Int = Order.parse(\"y\")\n"),
    {1, Reached} = said(["build", "--build-root", Nested ++ "/build", Nested ++ "/src"]),
    ?assertEqual(2, length(binary:matches(Reached, <<"help: write `use Shop.Order`, and `Order`"
                                                     " then names it\n">>))).

%% report §11.5, §4.2: a first segment found nowhere is helped with the
%% nearest of the namespaces a qualified name may begin with there, the
%% standard library's and the modules beside the writer's, `Address` for
%% `Adress` and `Shapes` for `Shape`; an order another module's type lacks
%% is given in that module's source, which the build compiles, the file
%% written as the diagnostic writes it, and a foreign type's without
%% `derives compare`; a foreign member another module keeps private is
%% exported as a foreign declaration, and so is a foreign function that is
%% no member, and a derived `compare` with its type
build_helps_of_other_modules_test() ->
    Dir = tmp(),
    write(Dir, "src/shapes.ern", "export type Stack = Stack(List(Int))\n"
                                 "export foreign type Handle\n"
                                 "export foreign fn handle() : Handle = \"erlang:self/0\"\n"
                                 "export type Money = Money(Int)\n"
                                 "foreign fn Money.+(left : Money, right : Money) : Money ="
                                 " \"erlang:max/2\"\n"
                                 "foreign fn helper() : Int = \"erlang:system_time/0\"\n"
                                 "type Msg = Tick(count : Int) derives compare\n"
                                 "export fn loop() : Unit receiving Msg ="
                                 " receive { Tick(count = _) -> loop() }\n"),
    write(Dir, "src/main.ern",
          "fn a() : Unit = Adress.call(1)\n"
          "fn b() : Int = Shape.area()\n"
          "fn c() : Bool = Shapes.Stack([1]) < Shapes.Stack([2])\n"
          "fn d() : Bool = Shapes.handle() < Shapes.handle()\n"
          "fn e() : Shapes.Money = Shapes.Money(1) + Shapes.Money(2)\n"
          "fn g() = {\n    let m = receive { x -> x };\n    Shapes.loop();\n    m < m\n}\n"
          "fn h() : Int = Shapes.helper()\n"
          "export fn main() : Unit = Unit\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    Shapes = list_to_binary(ern_job:path_text(filename:join(Dir, "src/shapes.ern"))),
    [?assertMatch({Line, {_, _}}, {Line, binary:match(Said, Line)})
     || Line <- [<<"main.ern:1:17: [unknown-module] no module Adress under the source root or on"
                   " the load path\n">>,
                 <<"help: the nearest name is `Address`\n">>,
                 <<"help: the nearest name is `Shapes`\n">>,
                 <<"help: give Stack a compare in ", Shapes/binary, ", `derives compare` on its"
                   " declaration or `export fn Stack.compare`\n">>,
                 <<"help: give Handle a compare in ", Shapes/binary,
                   ", `export fn Handle.compare`\n">>,
                 <<"main.ern:5:25: [private-name] Shapes.Money.+ is a member Shapes keeps"
                   " private\n">>,
                 <<"help: `export foreign fn Money.+` in Shapes exports it\n">>,
                 <<"Shapes.Msg.compare is a member Shapes keeps private\n">>,
                 <<"help: `export type Msg` in Shapes exports it\n">>,
                 <<"Shapes.helper is a function Shapes keeps private\n">>,
                 <<"help: `export foreign fn helper` in Shapes exports it\n">>]].

%% report §11.5, §4.4, §3.10: an abstract type of another module that
%% derives no equality, refused at `==`, at the equality constraint and at
%% a `derives equality` over a field, is helped with its declaration, where
%% the build compiles its source and the declaration may take the mark, in
%% that source, the file written as the diagnostic writes it; one that may
%% not, as it holds a function, and one compiled elsewhere, of which the
%% build has no source, are named with no help
build_helps_of_equality_test() ->
    Dir = tmp(),
    Extra = filename:join(Dir, "extra"),
    compiled_elsewhere(filename:join(Dir, "far"), "far.ern",
                       "export abstract type Far = Far(Int)\n"
                       "export fn make() : Far = Far(1)\n",
                       filename:join(Extra, "far.erc")),
    write(Dir, "src/stack.ern", "export abstract type Stack(a) = Stack(List(a))\n"
                                "export fn of(item : a) : Stack(a) = Stack([item])\n"
                                "export abstract type Ticket = Ticket(note : () -> Int)\n"
                                "export fn ticket() : Ticket = Ticket(note = fn() = 1)\n"),
    write(Dir, "src/holder.ern", "export abstract type Holder = Holder(Stack.Stack(Int))"
                                 " derives equality\n"),
    write(Dir, "src/main.ern",
          "fn a() : Bool = Stack.of(1) == Stack.of(2)\n"
          "fn b() : Bool = List.contains([Stack.of(1)], Stack.of(1))\n"
          "fn c() : Bool = Stack.ticket() == Stack.ticket()\n"
          "fn d() : Bool = Far.make() == Far.make()\n"
          "export fn main() : Unit = Unit\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", "--load-path", Extra,
                      Dir ++ "/src"]),
    Help = <<"help: end Stack's declaration in ",
             (list_to_binary(ern_job:path_text(filename:join(Dir, "src/stack.ern"))))/binary,
             " with `derives equality`\n">>,
    [?assertMatch({Line, {_, _}}, {Line, binary:match(Said, Line)})
     || Line <- [<<"main.ern:1:17: [no-equality] `==` is not defined on Stack.Stack(Int), an"
                   " abstract type that derives no equality\n">>,
                 <<"main.ern:2:31: [no-equality] Stack.Stack(Int), an abstract type that derives no"
                   " equality, does not support equality, which List.contains requires of its first"
                   " argument\n">>,
                 <<"main.ern:3:17: [no-equality] `==` is not defined on Stack.Ticket, an abstract"
                   " type that derives no equality\n">>,
                 <<"main.ern:4:17: [no-equality] `==` is not defined on Far.Far, an abstract type"
                   " that derives no equality\n">>,
                 <<"holder.ern:1:38: [underivable-member] Holder cannot derive equality:"
                   " Stack.Stack(Int) has no equality\n">>]],
    ?assertEqual(3, length(binary:matches(Said, Help))),
    ?assertEqual(3, length(binary:matches(Said, <<"help: ">>))).

%% report §11.5, §4.2: an unknown name before a field's selection, which
%% with its first letter in uppercase names a module the build finds from
%% the writer, under the source root, the nearer by the climb, or compiled
%% on the load path, that exports the field, has the help that writes it
%% qualified, though nothing names the module qualified; a field the module
%% keeps private, or does not declare, has none
lowercase_module_at_the_roots_test() ->
    Dir = tmp(),
    Extra = filename:join(Dir, "extra"),
    compiled_elsewhere(filename:join(Dir, "far"), "far.ern", "export fn size() : Int = 3\n",
                       filename:join(Extra, "far.erc")),
    write(Dir, "src/shapes.ern", "export fn area() : Int = 1\nfn hidden() : Int = 2\n"),
    write(Dir, "src/geo.ern", "export fn size() : Int = 1\n"),
    write(Dir, "src/net/geo.ern", "export let width : Int = 4\n"),
    write(Dir, "src/net/main.ern",
          "fn a() : Int = shapes.area()\n"
          "fn b() : Int = shapes.hidden()\n"
          "fn c() : Int = shapes.zz()\n"
          "fn d() : Int = geo.width\n"
          "fn e() : Int = geo.size()\n"
          "fn g() : Int = far.size()\n"
          "export fn main() : Unit = Unit\n"),
    {1, Said} = said(["build", "--source-root", Dir ++ "/src", "--build-root", Dir ++ "/build",
                      "--load-path", Extra, Dir ++ "/src/net/main.ern"]),
    Helped = [{Line, Help} || Error <- binary:split(Said, <<"\n\n">>, [global]),
                              [Line | _] <- [binary:split(Error,
                                                          <<": [unknown-name] unknown name">>)],
                              Help <- [case binary:match(Error, <<"= help: ">>) of
                                           nomatch -> none;
                                           {At, Length} ->
                                               hd(binary:split(binary:part(Error, At + Length,
                                                                           byte_size(Error) - At
                                                                           - Length),
                                                               <<"\n">>))
                                       end],
                              binary:match(Error, <<": [unknown-name] unknown name">>) =/= nomatch],
    Upper = <<"a module's name begins with an uppercase letter, ">>,
    ?assertEqual([<<Upper/binary, "`Shapes.area`">>, none, none, <<Upper/binary, "`Geo.width`">>,
                  none, <<Upper/binary, "`Far.size`">>],
                 [Help || {_, Help} <- Helped]).

%% report §11.5, §4.2: a qualified name whose first segment is found
%% nowhere, neither under the source root nor on the load path, is refused
%% by naming the module, for a type, a name and a constructor alike, and
%% a pattern's constructor among them, with the help that names the
%% nearest namespace where one is near, `List` for `Lsit`, and none where
%% none is, where it is refused once, at its first use, a type's and a
%% name's alike. A name that a module found does not hold is unknown, and
%% so is one under a namespace found that is no module, `Geo.Shape` beside
%% `geo/a.ern`. A directory that holds no module is passed over, so its
%% namespace is found nowhere
module_found_nowhere_named_test() ->
    Nowhere = fun(Segment) -> <<"no module ", Segment/binary,
                                " under the source root or on the load path\n">>
              end,
    [begin
         Dir = tmp(),
         [write(Dir, "src/" ++ File, Text) || {File, Text} <- Files],
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertMatch({Files, []},
                      {Files, [Line || Line <- Lines, binary:match(Said, Line) =:= nomatch]}),
         ?assertMatch({Files, []},
                      {Files, [Line || Line <- Absent, binary:match(Said, Line) =/= nomatch]}),
         ?assertMatch({Files, nomatch},
                      {Files, binary:match(binary:replace(Said, <<"help: the nearest name is"
                                                                 " `List`\n">>, <<>>),
                                           <<"help:">>)})
     end
     || {Files, Lines, Absent} <-
            [{[{"typed.ern", "fn sum(point : Geo.Point) : Int =\n    point.x + point.y\n\n"
                             "export fn main() : Unit =\n"
                             "    Io.println(Int.toString(sum(Geo.origin())))\n"}],
              [<<"typed.ern:1:16: [unknown-module] ", (Nowhere(<<"Geo">>))/binary>>],
              [<<"typed.ern:5:33: ">>]},
             {[{"made.ern", "fn made() : Int = {\n    let p = Geo.Point(1, 2);\n    0\n}\n\n"
                            "fn matched(n : Int) : Int = match n { Grid.Origin -> 0 | _ -> 1 }\n"}],
              [<<"made.ern:2:13: [unknown-module] ", (Nowhere(<<"Geo">>))/binary>>,
               <<"made.ern:6:39: [unknown-module] ", (Nowhere(<<"Grid">>))/binary>>],
              []},
             {[{"listed.ern",
                "export fn main() : Unit = Io.println(Int.toString(Lsit.size([1])))\n"}],
              [<<"listed.ern:1:51: [unknown-module] ", (Nowhere(<<"Lsit">>))/binary>>,
               <<"help: the nearest name is `List`\n">>],
              []},
             {[{"geo/notes.txt", "no module\n"},
               {"named.ern", "export fn main() : Unit = Io.println(Geo.Shape.area())\n"}],
              [<<"named.ern:1:38: [unknown-module] ", (Nowhere(<<"Geo">>))/binary>>],
              []},
             {[{"geo/a.ern", "export fn a() : Int = 1\n"},
               {"named.ern", "export fn main() : Unit = Io.println(Geo.Shape.area())\n"}],
              [<<"named.ern:1:38: [unknown-name] unknown name Geo.Shape.area\n">>],
              []},
             {[{"listed.ern",
                "export fn main() : Unit = Io.println(Int.toString(List.foo([1])))\n"}],
              [<<"listed.ern:1:51: [unknown-name] unknown name List.foo\n">>],
              []},
             {[{"geo.ern", "export fn origin() : Int = 0\n"},
               {"typed.ern", "fn sum(point : Geo.Point) : Int = 0\n\n"
                             "export fn main() : Unit = Io.println(Int.toString(Geo.width()))\n"}],
              [<<"typed.ern:1:16: [unknown-name] unknown type Geo.Point\n">>,
               <<"typed.ern:3:51: [unknown-name] unknown name Geo.width\n">>],
              []}]],
    %% a module on the load path is found there
    LoadDir = tmp(),
    write(LoadDir, "geo_lib/geo.ern", "export fn origin() : Int = 0\n"),
    write(LoadDir, "src/named.ern",
          "export fn main() : Unit = Io.println(Int.toString(Geo.width()))\n"),
    ?assertEqual(0, ern(["build", "--build-root", LoadDir ++ "/libs", LoadDir ++ "/geo_lib"])),
    {1, Loaded} = said(["build", "--load-path", LoadDir ++ "/libs", "--build-root",
                        LoadDir ++ "/build", LoadDir ++ "/src"]),
    ?assertMatch({_, _}, binary:match(Loaded, <<"named.ern:1:51: [unknown-name] unknown name"
                                                " Geo.width\n">>)).

%% report §11.5: the prelude's type was once `Optional`, and a program
%% written for it is refused with the namespace it now has as the nearest.
%% A regression test of the rename to `Option`
old_option_name_has_the_nearest_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Io.show(Optional.map(Some(1), fn(x) = x)))\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    [?assertMatch({Line, {_, _}}, {Line, binary:match(Said, Line)})
     || Line <- [<<"main.ern:1:46: [unknown-module] no module Optional under the source root or on"
                   " the load path\n">>,
                 <<"help: the nearest name is `Option`\n">>]].

%% report §11.5: a first segment found nowhere with no namespace near is
%% refused once in a module, at its first use, and so once in each module
%% of a job that uses it; one with a namespace near is refused at each use
%% with its help, and so is an unknown name of a module found. A
%% regression test: `Http` was refused at each of its uses
module_found_nowhere_refused_once_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", "export fn main() : Unit = {\n"
                               "    Io.println(Http.reason(200));\n"
                               "    Io.println(Http.reason(404));\n"
                               "    Io.println(Http.errorText(Http.Malformed));\n"
                               "    Io.println(Strng.fromInt(1));\n"
                               "    Io.println(Strng.fromInt(2));\n"
                               "    Io.println(Strng.fromInt(3));\n"
                               "    Io.println(List.foo);\n"
                               "    Io.println(List.foo)\n"
                               "}\n"),
    write(Dir, "src/other.ern", "export fn other() : Unit = Io.println(Http.reason(500))\n\n"
                                "export fn more() : Unit = Io.println(Http.reason(501))\n"),
    {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
    Count = fun(Text) -> length(binary:matches(Said, Text)) end,
    Http = <<" no module Http under the source root or on the load path\n">>,
    ?assertEqual([1, 1, 2], [Count(<<"main.ern:2:16: [unknown-module]", Http/binary>>),
                             Count(<<"other.ern:1:39: [unknown-module]", Http/binary>>),
                             Count(Http)]),
    ?assertEqual([3, 3, 2],
                 [Count(<<"no module Strng under the source root or on the load path\n">>),
                  Count(<<"help: the nearest name is `String`\n">>),
                  Count(<<"unknown name List.foo\n">>)]).

%% report §11.5, §11.9: a module whose first segments are found nowhere at
%% many sites lists the source root and the load path once, and reads the
%% installation's manifest once, whatever the count of its refusals; each
%% refusal keeps its help. A regression test: each refusal listed them, and
%% read the manifest, again
module_found_nowhere_listed_once_test() ->
    in_directory(tmp(), fun() ->
        write(".", "package.conf", manifest_of([])),
        write(".", "shop/order.ern", "export fn count() : Int =\n    1\n"),
        Module = fun(Count) ->
                     [["export fn f", integer_to_list(N), "(x : Int) : Int =\n    Nowhere",
                       integer_to_list(N), ".f(x)\n\n"] || N <- lists:seq(1, Count)]
                         ++ "export fn g() : Int =\n    Order.count()\n\n"
                            "export fn h() : Int =\n    Strng.length(\"\")\n"
                 end,
        Asked = fun(Count) ->
                    write(".", "m.ern", Module(Count)),
                    {1, Said} = said(["build", "m.ern"]),
                    ?assertMatch({_, _}, binary:match(Said, <<"help: write `use Shop.Order`,">>)),
                    ?assertMatch({_, _}, binary:match(Said, <<"help: the nearest name is"
                                                              " `String`">>)),
                    {local_calls_of({ern_build, modules_under, 3}, ["build", "m.ern"]),
                     calls_of({ern_package, installed_versions, 0}, ["build", "m.ern"])}
                end,
        {Listed, 1} = Asked(2),
        ?assertEqual({Listed, 1}, Asked(8))
    end).

%% report §4.2: the climb finds a module namespace and never a type's, and
%% a namespace holds a module at some depth. In `Top.User`, beside `Top`'s
%% type `Stack` with its member `compare`, `Stack.name` is the root module
%% `Stack`'s; `top/util/`, which holds no module, is no namespace, so
%% `Util.name` climbs past it to the root's `Util`; and `top/net/`, which
%% holds `http.ern` alone, is `Top.Net`, which `Net.Http.get` reaches. A
%% regression test, written after the code
climb_finds_modules_test() ->
    Dir = tmp(),
    write(Dir, "src/stack.ern", "export fn name() : String = \"module\"\n"),
    write(Dir, "src/util.ern", "export fn name() : String = \"root\"\n"),
    write(Dir, "src/top.ern",
          "export type Stack = Stack(Int)\n"
          "\n"
          "export fn Stack.compare(left : Stack, right : Stack) : Ordering = Equal\n"),
    write(Dir, "src/top/util/notes.txt", "no module\n"),
    write(Dir, "src/top/net/http.ern", "export fn get() : String = \"http\"\n"),
    write(Dir, "src/top/user.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Stack.name() <> \" \" <> Util.name() <> \" \" <> Net.Http.get())\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/top/user.erc"])),
    ?assertEqual(<<"module root http\n">>, captured()).

%% report §4.2, §11.5: a name written longer than its shortest resolving
%% form is an error at the name, which names it whole, with a help line
%% that writes the short one: a type's, a constructor's in a pattern, a
%% fill's namespace and a function's alike, `Shell.Region` as
%% `Top.Shell.Region`. A regression test, written after the code
too_long_name_test() ->
    Dir = tmp(),
    write(Dir, "src/top/shell/command.ern", "export fn parse() : String = \"parse\"\n"),
    write(Dir, "src/top/shell/region.ern", "export type Region = Region(Int)\n"),
    write(Dir, "src/top/shell/user.ern",
          "type Parsing = Parsing(parse : () -> String)\n"
          "\n"
          "fn width(region : Shell.Region.Region) : Int =\n"
          "    match region { Top.Shell.Region.Region(n) -> n }\n"
          "\n"
          "export fn run() : String = {\n"
          "    let filled = Parsing(..Top.Shell.Command);\n"
          "    Top.Shell.Command.parse() <> Int.toString(width(Region.Region(3)))\n"
          "}\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Output = captured(),
    Long = <<" is written longer than its shortest resolving form\n">>,
    [?assertMatch({_, _}, binary:match(Output, <<"user.ern:", Where/binary,
                                                 ": [overqualified-name] ", Name/binary,
                                                 Long/binary>>))
     || {Where, Name} <- [{<<"3:19">>, <<"Top.Shell.Region.Region">>},
                          {<<"4:20">>, <<"Top.Shell.Region.Region">>},
                          {<<"7:28">>, <<"Top.Shell.Command">>},
                          {<<"8:5">>, <<"Top.Shell.Command.parse">>}]],
    [?assertMatch({_, _}, binary:match(Output, <<"help: write `", Short/binary, "`\n">>))
     || Short <- [<<"Region.Region">>, <<"Command">>, <<"Command.parse">>]],
    ?assertNot(filelib:is_regular(Dir ++ "/build/top/shell/user.erc")).

%% report §4.2: a module's own value is written qualified only where a
%% binding hides its plain name, and then in its shortest form: in
%% `Top.Shell.User`, `User.name` beside a parameter `name`, and
%% `Top.Shell.User.name` is an error whose help writes `User.name`. A
%% regression test, written after the code
own_value_shortest_test() ->
    Dir = tmp(),
    Shown = "fn name() : String = \"user\"\n"
            "\n"
            "fn shown(name : String) : String = name <> User.name()\n"
            "\n",
    write(Dir, "src/top/shell/user.ern",
          Shown ++ "fn longer(name : String) : String = name <> Top.Shell.User.name()\n"
                   "\n"
                   "export fn main() : Unit = Io.println(shown(\"a\") <> longer(\"b\"))\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"user.ern:5:45: [overqualified-name]"
                                                " Top.Shell.User.name is written longer than its"
                                                " shortest resolving form\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"help: write `User.name`\n">>)),
    write(Dir, "src/top/shell/user.ern",
          Shown ++ "export fn main() : Unit = Io.println(shown(\"a\"))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/top/shell/user.erc"])),
    ?assertMatch({_, _}, said_text(<<"\nauser\n">>)).

%% report §4.2, §11.5: a help that writes the source's code back writes
%% each name as the source does, in its shortest form: `compare(Util.one,
%% Util.two)` for `Int.compare(Util.one, Util.two)` in `Top.User`. A
%% regression test, written after the fix: the help wrote `Top.Util.one`,
%% which the build refuses as too long
help_writes_names_as_written_test() ->
    Dir = tmp(),
    write(Dir, "src/top/util.ern", "export let one : Int = 1\n\nexport let two : Int = 2\n"),
    write(Dir, "src/top/user.ern",
          "export fn later() : Bool = Int.compare(Util.one, Util.two) == Greater\n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertMatch({_, _}, said_text(<<"help: write `compare(Util.one, Util.two)`\n">>)).

%% report §11.1, §4.2: a `.erc` records each qualifier its source writes
%% with the namespace it resolves to, and a module is recompiled when one
%% would now resolve to another: `Top.Shell.Util` added beside
%% `Top.Shell.User` takes `Util.name` from `Top.Util`, though neither the
%% source nor `Top.Util` changed. A regression test, written after the code;
%% it does not cover a name that would now resolve to none
recompiled_on_resolution_test() ->
    Dir = tmp(),
    write(Dir, "src/top/util.ern", "export fn name() : String = \"top\"\n"),
    write(Dir, "src/top/shell/user.ern", "export fn main() : Unit = Io.println(Util.name())\n"),
    Args = ["--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(["build" | Args])),
    User = Dir ++ "/build/top/shell/user.erc",
    {ok, Before} = file:read_file(User),
    ?assertMatch({ok, #{resolved := [{['Io'], ['Io']}, {['Util'], ['Top', 'Util']}]}},
                 ern_interface:read(Before)),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Before}, file:read_file(User)),
    write(Dir, "src/top/shell/util.ern", "export fn name() : String = \"shell\"\n"),
    ?assertEqual(0, ern(["build" | Args])),
    {ok, After} = file:read_file(User),
    ?assertMatch({ok, #{resolved := [{['Io'], ['Io']}, {['Util'], ['Top', 'Shell', 'Util']}]}},
                 ern_interface:read(After)),
    ?assertEqual(0, ern(["run", User])),
    ?assertMatch({_, _}, said_text(<<"shell\n">>)).

%% report §11.1, §4.2: a `.erc` records each `use`'s target with the
%% namespace it resolves to, in place of the qualifiers the `use` routes,
%% and a module whose targets resolve as they did is not compiled again;
%% one is recompiled when a target would now resolve to another:
%% `Top.Util.Deep` added takes `use Util.Deep` in `Top.Shell.User` from the
%% root's `Util.Deep`, though neither the source nor that module changed
recompiled_on_use_resolution_test() ->
    Dir = tmp(),
    write(Dir, "src/util/deep.ern", "export fn name() : String = \"root\"\n"),
    write(Dir, "src/top/shell/user.ern",
          "use Util.Deep\n\nexport fn main() : Unit = Io.println(Deep.name())\n"),
    Args = ["--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(["build" | Args])),
    User = Dir ++ "/build/top/shell/user.erc",
    {ok, Before} = file:read_file(User),
    ?assertMatch({ok, #{resolved := [{{use, ['Util', 'Deep']}, ['Util', 'Deep']},
                                     {['Io'], ['Io']}]}},
                 ern_interface:read(Before)),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Before}, file:read_file(User)),
    write(Dir, "src/top/util/deep.ern", "export fn name() : String = \"top\"\n"),
    ?assertEqual(0, ern(["build" | Args])),
    {ok, After} = file:read_file(User),
    ?assertMatch({ok, #{resolved := [{{use, ['Util', 'Deep']}, ['Top', 'Util', 'Deep']},
                                     {['Io'], ['Io']}]}},
                 ern_interface:read(After)),
    ?assertEqual(0, ern(["run", User])),
    ?assertMatch({_, _}, said_text(<<"top\n">>)).

%% report §4.4, §3.5: an abstract type's constructor is not visible
%% outside its module, and its fields have no selector there
abstract_outside_its_module_test() ->
    [begin
         Dir = tmp(),
         write(Dir, "src/main.ern", Main ++ hello()),
         write(Dir, "src/other.ern", Other),
         {1, Said} = said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertMatch({Other, {_, _}}, {Other, binary:match(Said, Refusal)})
     end
     || {Main, Other, Refusal} <-
            [{"export abstract type Stack(a) = Stack(List(a))\n"
              "export let empty = Stack([])\n",
              "export fn f() : Main.Stack(Int) = Main.Stack([])\n",
              <<"Main.Stack is the constructor of an abstract type and is not visible outside"
                " its module">>},
             {"export abstract type Box = Box(n : Int)\n"
              "export let one = Box(n = 1)\n"
              "export fn inside(b : Box) : Int = b.n\n",
              "export fn g() : Int = Main.one.n\n",
              <<"Main.Box is abstract, and its fields are its module's alone">>}]].

%% report §3.5, §5.6, §11.5: a field selected of a value whose type another
%% module keeps private, which that module's exported function receives,
%% and a record update's path through it, are refused at the selector and
%% at the path with the help that exports the type, that module compiled
%% from source by the same build or compiled before on the load path. A
%% regression test: the build ended with an internal error,
%% `{undeclared_type,"Epx.Msg"}`
private_fields_outside_its_module_test() ->
    Dir = tmp(),
    Epx = "type Msg = Tick(count : Int)\n"
          "export fn arm() : Unit receiving Msg = send(self(), Tick(count = 1))\n",
    Main = "type Box(a) = Box(inner : a)\n"
           "export fn main() = {\n"
           "    Epx.arm();\n"
           "    receive {\n"
           "        m -> {\n"
           "            Io.println(Int.toString(m.count));\n"
           "            Io.println(Io.show(Box(..Box(inner = m), inner.count = 7)))\n"
           "        }\n"
           "    }\n"
           "}\n",
    write(Dir, "src/epx.ern", Epx),
    write(Dir, "src/main.ern", Main),
    write(Dir, "lib/epx.ern", Epx),
    write(Dir, "app/main.ern", Main),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/lib-build", Dir ++ "/lib"])),
    Refused = <<" [private-name] Epx.Msg is a type Epx keeps private, and its fields are its"
                " module's alone\n">>,
    Help = <<"  | = help: `export type Msg` in Epx exports it\n">>,
    [begin
         {1, Said} = said(["build" | Args]),
         ?assertEqual({Args, [<<":6:39:">>, <<":7:54:">>]},
                      {Args, [binary:part(Said, Start - 6, 6)
                              || {Start, _} <- binary:matches(Said, Refused)]}),
         ?assertEqual({Args, 2}, {Args, length(binary:matches(Said, Help))})
     end
     || Args <- [["--build-root", Dir ++ "/build", Dir ++ "/src"],
                 ["--build-root", Dir ++ "/app-build", "--load-path", Dir ++ "/lib-build",
                  Dir ++ "/app"]]].

%% report §4.2: type names that differ only in case are distinct, and a
%% type whose name differs only in case from a child module's segment does
%% not take that module's namespace: `STACK` in main.ern beside
%% main/stack.ern compiles, `STACK.negate` is main's own member, which
%% prefix `-` reaches (§4.5), and `Stack.one` is the child module's. A
%% regression test, written after the code; single-file mode is not covered.
case_distinct_names_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "export type STACK = STACK(Int)\n"
          "export type Stack2 = A\n"
          "export type STACK2 = B\n"
          "export fn STACK.negate(s : STACK) : Int = match s { STACK(n) -> n }\n"
          "export fn main() : Unit = Io.println(Int.toString(\n"
          "    -STACK(3) * 100 + -STACK(4) * 10\n"
          "    + Stack.one()))\n"),
    write(Dir, "src/main/stack.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"341\n">>, captured()).

%% report §4.2: a module that names itself qualified, past a binding that
%% hides the plain name, is not a module cycle
self_qualified_module_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", "export fn g() : Int = 1\n"
                               "export fn f() : Int = { let g = 0; Main.g() + g }\n"
                               "export fn main() : Unit ="
                               " Io.println(Int.toString(f()))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])).

%% report §4.2: the standard library's own source root may take prelude
%% namespaces, and no other root may. A build of the whole library, so the
%% time stdlib_build_sets_its_copy_aside_test_ has
stdlib_root_test_() ->
    {timeout, 60, fun stdlib_root/0}.

stdlib_root() ->
    Dir = tmp(),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", "src/stdlib"])),
    ?assert(filelib:is_regular(Dir ++ "/build/bool.erc")),
    write(Dir, "src/bool.ern", "export fn not(b : Bool) : Bool = b\n"),
    ?assertEqual(refusal("build", Dir ++ "/src/bool.ern: Bool is the prelude's namespace, and no"
                                  " segment of a module's; give bool another name"),
                 said(["build", "--build-root", Dir ++ "/b2", Dir ++ "/src"])).

%% report §4.2, §11.1: a file under the standard library's source root is
%% compiled with that root, the default for it; another root is an error
stdlib_file_takes_its_root_test() ->
    Dir = tmp(),
    ?assertEqual(0, ern(["build", "--build-root", Dir,
                         "src/stdlib/option.ern"])),
    %% report §11.1: and `ern doc` of it finds its dependencies under build/stdlib
    ?assertEqual(0, ern(["doc", "src/stdlib/float.ern"])),
    ?assertMatch({_, _}, said_text(<<"# Ernest module Float">>)),
    ?assert(filelib:is_regular(Dir ++ "/option.erc")),
    ?assertEqual(refusal("build", "src/stdlib/option.ern is in the standard library's source"
                                  " root; omit --source-root"),
                 said(["build", "--source-root", ".", "--build-root", Dir,
                       "src/stdlib/option.ern"])).

%% report §4.2, §11.1: `Ernest`, the toolchain's namespace, is taken with
%% every namespace under it: `ernest.ern` at a source root and
%% `ernest/shell.ern` under it are refused as `io.ern` is, each naming
%% whose namespace it takes, and the file beside them is built; a file
%% under the shell's own source root is compiled with that root, the
%% default for it, and another root is an error, as for the standard
%% library's. Written with the code
ernest_namespace_taken_test() ->
    Dir = tmp(),
    write(Dir, "src/ernest.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/ernest/shell.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/main.ern", hello()),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Output = captured(),
    [?assertMatch({_, _}, binary:match(Output, iolist_to_binary([Path, ": Ernest is the"
                                                                 " toolchain's namespace, and no"
                                                                 " segment of a module's; give"
                                                                 " ernest another name\n"])))
     || Path <- ["/src/ernest.ern", "/src/ernest/shell.ern"]],
    ?assert(filelib:is_regular(Dir ++ "/build/main.erc")),
    ?assertEqual([], filelib:wildcard("**/*.erc", Dir ++ "/build") -- ["main.erc"]),
    Style = "src/shell/ernest/shell/style.ern",
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/shell", Style])),
    ?assert(filelib:is_regular(Dir ++ "/shell/ernest/shell/style.erc")),
    ?assertEqual(1, build_err(["--source-root", "src", "--build-root", Dir ++ "/other",
                               Style])),
    ?assertMatch({_, _}, said_text(<<"style.ern is in the shell's source root;"
                                     " omit --source-root">>)).

%% report §11.1: a path under one of the toolchain's own source roots, with
%% no --source-root, takes that root, and with no --build-root that root's
%% build beside the toolchain, `build/stdlib` for the standard library's and
%% `build/shell` for the shell's; any other root builds into itself, and
%% --build-root names another for every root. Read by the functions the
%% build asks, so that nothing is built into the tree. Written with the code
own_roots_build_roots_test() ->
    Tree = ern_tree:tree(),
    Style = filename:join([Tree, "src", "shell", "ernest", "shell", "style.ern"]),
    List = filename:join([Tree, "src", "stdlib", "list.ern"]),
    BuildRoot = fun(Options, Path) ->
                ern_build:build_root(Options, ern_build:source_root(Options, Path, "."))
            end,
    ?assertEqual(ern_tree:build("shell"), BuildRoot([], Style)),
    ?assertEqual(ern_tree:build("stdlib"), BuildRoot([], List)),
    Dir = tmp(),
    ?assertEqual(ern_job:absolute(Dir), BuildRoot([{source_root, Dir}], Dir ++ "/main.ern")),
    [?assertEqual(ern_job:absolute(Dir ++ "/out"), BuildRoot([{build_root, Dir ++ "/out"}], Path))
     || Path <- [Style, List]].

%% report §4.2: each of the toolchain's own source roots provides its own
%% namespaces alone: the standard library's the prelude's and its own, so
%% that `ernest.ern` and `ernest/shell.ern` under it are refused as under
%% any root, and the shell's `Ernest` alone, so that a file outside
%% `Ernest` under it is refused, a namespace of the standard library's
%% among them. Each is read by its path alone, which names a file that
%% nothing writes into the tree. Written with the code
own_roots_provide_their_namespaces_test() ->
    Stdlib = filename:join([ern_tree:tree(), "src", "stdlib"]),
    Shell = filename:join([ern_tree:tree(), "src", "shell"]),
    Refusal = fun(SourceRoot, Relative) ->
                  try ern_build:module_of(filename:join(SourceRoot, Relative), SourceRoot, file) of
                      _ -> accepted
                  catch
                      throw:{cli_error, Message} -> Message
                  end
              end,
    ?assertEqual("src/stdlib/ernest.ern: Ernest is the toolchain's namespace, and no segment of"
                 " a module's; give ernest another name",
                 Refusal(Stdlib, "ernest.ern")),
    ?assertEqual("src/stdlib/ernest/shell.ern: Ernest is the toolchain's namespace, and no"
                 " segment of a module's; give ernest another name",
                 Refusal(Stdlib, "ernest/shell.ern")),
    ?assertEqual(accepted, Refusal(Stdlib, "list.ern")),
    ?assertEqual(accepted, Refusal(Stdlib, "int.ern")),
    ?assertEqual("src/shell/io.ern is in the shell's source root, which provides Ernest alone",
                 Refusal(Shell, "io.ern")),
    ?assertEqual("src/shell/tool/main.ern is in the shell's source root, which provides Ernest"
                 " alone",
                 Refusal(Shell, "tool/main.ern")),
    ?assertEqual(accepted, Refusal(Shell, "ernest/shell/style.ern")).

%% report §4.2: a program names nothing under `Ernest`, the toolchain's
%% own: a name there is unknown, the message saying why, though the load
%% path holds a build of the shell's, and no dependency is looked for
%% under it. A regression test: `Ernest.Shell.Style.quiet` built where the
%% load path held the shell's build, and a build without one advised
%% compiling `Ernest` first; it does not cover the shell's prompt, whose
%% inputs the checker reads by the same function
program_names_nothing_under_ernest_test() ->
    Dir = tmp(),
    Style = "src/shell/ernest/shell/style.ern",
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/shell", Style])),
    write(Dir, "src/main.ern", "export fn main() : Unit = Io.println(Ernest.Shell.Style.quiet)\n"),
    [begin
         {1, Said} = said(["build" | LoadPath] ++ ["--build-root", Dir ++ "/build", Dir ++ "/src"]),
         ?assertMatch({LoadPath, {_, _}},
                      {LoadPath, binary:match(Said, <<"unknown name Ernest.Shell.Style.quiet: a"
                                                      " name under Ernest is the toolchain's own,"
                                                      " and no program's">>)}),
         ?assertEqual({LoadPath, nomatch}, {LoadPath, binary:match(Said, <<"compile ">>)})
     end || LoadPath <- [[], ["--load-path", Dir ++ "/shell"]]].

%% report §4.2: a module may not take a namespace of a standard library
%% module written in Ernest
stdlib_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/foreign.ern", "export fn atom(s : String) : String = s\n"),
    ?assertEqual(refusal("build", Dir ++ "/src/foreign.ern: Foreign is the standard library's"
                                  " namespace, and no segment of a module's; give foreign another"
                                  " name"),
                 said(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])).

%% report §4.2: no standard module is named `Erl`, so `erl.ern` at a source
%% root is a program's own. A regression test
erl_namespace_free_test() ->
    Dir = tmp(),
    write(Dir, "src/erl.ern", "export fn atom(s : String) : String = s\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])).

%%
%% Deadlock reports, report §12.4
%%

%% A deadlock's report, What beginning with its fault's line Head, split
%% at its trace's one frame, a frame of Function: the frame's line, and
%% the lines the report lists beneath it with what follows them.
deadlock_listed(Head, Function, What) ->
    Size = byte_size(Head),
    <<Head:Size/binary, Trace/binary>> = unicode:characters_to_binary(What),
    [Frame, Listed] = binary:split(Trace, <<"\n">>),
    Prefix = iolist_to_binary(["    ", Function, ":"]),
    PrefixSize = byte_size(Prefix),
    <<Prefix:PrefixSize/binary, Line/binary>> = Frame,
    {binary_to_integer(Line), Listed}.

%% report §8.6, §11.2: ern reports a deadlock as the entry process's
%% fault and exits 1
deadlock_faults_the_entry_process_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern",
          "type Msg = Ping\nexport fn main() : Unit receiving Msg = receive { Ping -> Unit }\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, Said} = said(["run", Dir ++ "/build/main.erc"]),
    ?assertMatch({_, <<>>},
                 deadlock_listed(<<"Main.main faulted: deadlock\n">>, "Main.main", Said)).

%% report §12.4, §11.2: a deadlock's report lists, beneath the trace, the
%% processes it left waiting but the one it faults, a line for each group
%% of one spawn site, one waiting frame and one callee's site, with their
%% count, in the order of the sites, the frame the first of the program's
%% in the process's stack: two accounts each calling the other, each line
%% naming the other's site, and three workers of one site waiting in one
%% frame, in a receive, which have no callee, under `ern run`, and under
%% `ern test`, where the deadlock is the test's fault. Written with the
%% code
deadlock_lists_the_waiting_test() ->
    Dir = tmp(),
    Program = "type AccountMsg = Peer(Address(AccountMsg)) | Audit(Reply(Int))\n"
              "type Waits = Waits\n"
              "fn account(balance : Int) : Unit receiving AccountMsg = receive {\n"
              "    Peer(other) -> audited(balance, other)\n"
              "  | Audit(reply) -> { answer(reply, balance); account(balance) }\n"
              "}\n"
              "fn audited(balance : Int, other : Address(AccountMsg)) : Unit\n"
              "        receiving AccountMsg = {\n"
              "    let theirs = Address.callForever(other, Audit);\n"
              "    audited(balance + theirs, other)\n"
              "}\n"
              "fn worker() : Unit receiving Waits = receive { Waits -> Unit }\n"
              "fn locked() : Unit = {\n"
              "    let a = spawn(fn() = account(1));\n"
              "    let b = spawn(fn() = account(2));\n"
              "    send(a, Peer(b));\n"
              "    send(b, Peer(a));\n"
              "    List.forEach([1, 2, 3], fn(_) = { let _ = spawn(worker); Unit })\n"
              "}\n",
    Waiting = <<"    1 process of Locks.locked:14 waits in Locks.audited:9 on Locks.locked:15\n"
                "    1 process of Locks.locked:15 waits in Locks.audited:9 on Locks.locked:14\n"
                "    3 processes of Locks.locked:18 wait in Locks.worker:12\n">>,
    write(Dir, "src/locks.ern",
          Program ++ "export fn main() : Unit receiving Waits = {\n"
                     "    locked();\n"
                     "    receive { Waits -> Unit }\n"
                     "}\n"
                     "let stuck = Test.Case(name = \"stuck\",\n"
                     "    run = fn() : Test.Result receiving Waits = {\n"
                     "    locked();\n"
                     "    receive { Waits -> Test.Passed }\n"
                     "})\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/locks.erc"]),
    ?assertMatch({_, Waiting},
                 deadlock_listed(<<"Locks.main faulted: deadlock\n">>, "Locks.main", Errors)),
    {1, Tested} = said(["test", Dir ++ "/build/locks.erc"]),
    ?assertMatch({_, <<Waiting:(byte_size(Waiting))/binary, "1 case, 1 failed\n">>},
                 deadlock_listed(<<"stuck: faulted: deadlock\n">>, "Locks.stuck", Tested)).

%% Appendix E.21, report §12.4: a frame of a process that waits in a
%% `receive` names the `receive`'s own line, after the calls before it in
%% its function and in a function whose body the `receive` is, the
%% faulting process's trace among them. Written with the change: such a
%% frame named the last call before the wait, `Waits.worker:5`, or its
%% function's head, `Waits.plain:15`
deadlock_names_the_receive_test() ->
    Dir = tmp(),
    write(Dir, "src/waits.ern",
          "type Msg = Ping | Stop\n"
          "\n"
          "fn worker() : Unit receiving Msg = {\n"
          "    let a = 1 + 2;\n"
          "    Io.println(Int.toString(a));\n"
          "    let b = a * 3;\n"
          "    let c = b + 1;\n"
          "\n"
          "    receive {\n"
          "        Ping -> Io.println(Int.toString(c))\n"
          "      | Stop -> Unit\n"
          "    }\n"
          "}\n"
          "\n"
          "fn plain() : Unit receiving Msg =\n"
          "    receive {\n"
          "        Ping -> Unit\n"
          "      | Stop -> Unit\n"
          "    }\n"
          "\n"
          "export fn main() : Unit receiving Down = {\n"
          "    let w = spawn(worker);\n"
          "    let p = spawn(plain);\n"
          "    monitor(Process.fromAddress(w), fn(d) = d);\n"
          "    receive {\n"
          "        d -> Io.println(\"down\")\n"
          "    }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/waits.erc"]),
    ?assertEqual({25, <<"    1 process of Waits.main:22 waits in Waits.worker:9\n"
                        "    1 process of Waits.main:23 waits in Waits.plain:16\n">>},
                 deadlock_listed(<<"Waits.main faulted: deadlock\n">>, "Waits.main", Errors)).

%% report §12.4: a deadlock's lines are ordered by their sites' lines as
%% numbers, a spawn on line 9 before one on line 10, whose order as text is
%% the reverse. A regression test: the lines were ordered as text
deadlock_lines_by_number_test() ->
    Dir = tmp(),
    write(Dir, "src/pair.ern",
          "type Waits = Waits\n"
          "fn worker() : Unit receiving Waits = receive { Waits -> Unit }\n"
          "// the two spawns below stand on lines 9 and 10\n"
          "//\n"
          "//\n"
          "//\n"
          "//\n"
          "fn pair() : Unit = {\n"
          "    let _ = spawn(worker);\n"
          "    let _ = spawn(worker);\n"
          "    Unit\n"
          "}\n"
          "export fn main() : Unit receiving Waits = {\n"
          "    pair();\n"
          "    receive { Waits -> Unit }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/pair.erc"]),
    ?assertMatch({_, <<"    1 process of Pair.pair:9 waits in Pair.worker:2\n"
                       "    1 process of Pair.pair:10 waits in Pair.worker:2\n">>},
                 deadlock_listed(<<"Pair.main faulted: deadlock\n">>, "Pair.main", Errors)).

%% report §12.4: a group of a deadlock's lines is split by its callee's
%% site, each line naming its callee by its spawn site and the entry
%% process by its site, the entry point's name with no line: four clients
%% of one site waiting in one frame, two calling one server, one another
%% and one main, the lines ordered by the callees' sites, main's first, as
%% one without a line, and the servers' lines as numbers, 9 before 10.
%% Written with the code
deadlock_lines_by_callee_test() ->
    Dir = tmp(),
    write(Dir, "src/split.ern",
          "type Req = Get(Reply(Int)) | Other\n"
          "fn server() : Unit receiving Req = receive { Other -> Unit }\n"
          "fn client(server : Address(Req)) : Unit = {\n"
          "    let _ = Address.callForever(server, Get);\n"
          "    Unit\n"
          "}\n"
          "// the two servers below stand on lines 9 and 10\n"
          "fn split(me : Address(Req)) : Unit = {\n"
          "    let a = spawn(server);\n"
          "    let b = spawn(server);\n"
          "    List.forEach([a, b, b, me], fn(s) = { let _ = spawn(fn() = client(s)); Unit })\n"
          "}\n"
          "export fn main() : Unit receiving Req = {\n"
          "    split(self());\n"
          "    receive { Other -> Unit }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/split.erc"]),
    {_, Listed} = deadlock_listed(<<"Split.main faulted: deadlock\n">>, "Split.main", Errors),
    ?assertEqual(<<"    1 process of Split.split:9 waits in Split.server:2\n"
                   "    1 process of Split.split:10 waits in Split.server:2\n"
                   "    1 process of Split.split:11 waits in Split.client:4 on Split.main\n"
                   "    1 process of Split.split:11 waits in Split.client:4 on Split.split:9\n"
                   "    2 processes of Split.split:11 wait in Split.client:4 on Split.split:10\n">>,
                 Listed).

%% report §12.4, §8.6, Appendix E.21: a caller waiting in `Process.run` waits in
%% a call on the library's own process, which the line names by its site,
%% the spawn's line in `run`'s body in the library's source; that process
%% waits in the library's frame, and the process that runs `f` has the
%% site where `run` is written. The library's lines are matched as numbers
%% of any value, so that its source may move, the judge's site the same in
%% its own line and in its caller's. Written with the code
deadlock_line_of_a_run_test() ->
    Dir = tmp(),
    write(Dir, "src/run.ern",
          "type Waits = Waits\n"
          "fn runs() : Unit = {\n"
          "    let _ = Process.run(fn() : Unit receiving Waits = receive { Waits -> Unit });\n"
          "    Unit\n"
          "}\n"
          "export fn main() : Unit receiving Waits = {\n"
          "    let _ = spawn(runs);\n"
          "    receive { Waits -> Unit }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/run.erc"]),
    {_, Listed} = deadlock_listed(<<"Run.main faulted: deadlock\n">>, "Run.main", Errors),
    ?assertMatch({match, _},
                 re:run(Listed, "\\A    1 process of Process\\.run:([0-9]+) waits in"
                                " Process\\.judged:[0-9]+\n"
                                "    1 process of Run\\.main:7 waits in Run\\.runs:3"
                                " on Process\\.run:\\1\n"
                                "    1 process of Run\\.runs:3 waits in Run\\.runs:3\n\\z")).

%% report §12.4, Appendix E.18: a listener is among the processes a
%% deadlock lists, its line its count and its site with no frame. A
%% regression test, written after the code; a listener of `Tcp.listenTls`
%% is not covered
deadlock_line_of_a_listener_test() ->
    Lines = deadlock_lines("listening",
                           "    let _ = Tcp.listen(\"127.0.0.1\", 0);\n"
                           "    let _ = Tcp.listen(\"127.0.0.1\", 0);\n"),
    ?assertEqual(<<"    2 processes of Tcp.listen wait\n">>, Lines).

%% report §12.4, Appendix E.18: a socket is among the processes a deadlock
%% lists, its line its count and its site with no frame, the one the
%% connect opened and the one the accept opened told apart by their sites,
%% beside their listener's. A regression test, written after the code; a
%% socket over TLS is not covered
deadlock_line_of_a_socket_test() ->
    Lines = deadlock_lines("connected",
                           "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
                           "        Right(listener) -> match Tcp.port(listener) {\n"
                           "            Right(port) -> {\n"
                           "                let _ = Tcp.connect(\"127.0.0.1\", port, 5000);\n"
                           "                let _ = Tcp.accept(listener, 5000);\n"
                           "                Unit\n"
                           "            }\n"
                           "          | Left(_) -> Unit\n"
                           "        }\n"
                           "      | Left(_) -> Unit\n"
                           "    };\n"),
    ?assertEqual(<<"    1 process of Tcp.accept waits\n"
                   "    1 process of Tcp.connect waits\n"
                   "    1 process of Tcp.listen waits\n">>, Lines).

%% report §12.4, §8.6, Appendix E.23: a running program is among the
%% processes a deadlock lists, its line its count and its site with no
%% frame, once a read has answered its exit, before which it is no
%% deadlock (§8.6). A regression test, written after the code; a program of
%% `Os.startTerminal` is not covered
deadlock_line_of_a_program_test() ->
    Lines = deadlock_lines("started",
                           "    match Os.start(Os.command(\"true\", [])) {\n"
                           "        Right(program) -> exited(program)\n"
                           "      | Left(_) -> Unit\n"
                           "    };\n"),
    ?assertEqual(<<"    1 process of Os.start waits\n">>, Lines).

%% report §12.4, §8.6, Appendix E.17: an open file is among the processes
%% a deadlock lists, its line its count and its site with no frame, and
%% counts as a socket does: the look reads a deadlock beside it. Written
%% with the code
deadlock_line_of_an_open_file_test() ->
    Lines = deadlock_lines("opened", "    let _ = Fs.open(Path(\"/proc/cpuinfo\"), 5000);\n"),
    ?assertEqual(<<"    1 process of Fs.open waits\n">>, Lines).

%% The lines of the deadlock a program's `main` ends in once Opening has
%% run, its entry process waiting in a `receive` for what no one sends,
%% the trace's frame left out.
deadlock_lines(Name, Opening) ->
    Dir = tmp(),
    Module = [string:to_upper(hd(Name)) | tl(Name)],
    write(Dir, "src/" ++ Name ++ ".ern",
          "type Waits = Waits\n"
          "fn exited(program : Address(Os.ProgramMsg)) : Unit = match Os.read(program, 5000) {\n"
          "    Right(Os.Exited(_)) -> Unit\n"
          "  | Right(_) -> exited(program)\n"
          "  | Left(error) -> fault(Io.show(error))\n"
          "}\n"
          "export fn main() : Unit receiving Waits = {\n" ++ Opening ++
          "    receive { Waits -> Unit }\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, _, Errors} = streams_of(["run", Dir ++ "/build/" ++ Name ++ ".erc"]),
    {_, Lines} = deadlock_listed(list_to_binary(Module ++ ".main faulted: deadlock\n"),
                                 Module ++ ".main", Errors),
    Lines.

%% report §11.2, §12.4: under `ern test` the test's name alone is its
%% process's spawn site, so a process that calls the test's process names
%% it so: here the test's `run` spawns a client that calls it with
%% `callForever`, and then waits in a `receive` for something else, so that
%% the test faults with a deadlock, the client's waiting line beneath its
%% trace.
%%
%% The client's own fault, carried from the test's (§6.6), is every other
%% fault of §11.2: written on standard error where it comes before the kill
%% that ends the processes the case started, and its line names the case;
%% it counts nothing (§11.8). Nothing orders the client's fault and the
%% kill, so standard error holds the client's line or nothing.
%%
%% A regression test, written after the code. It does not cover a doc
%% example's case, which runs as a program of its own, or which of the two
%% a run takes
deadlock_line_on_a_test_test() ->
    Dir = tmp(),
    write(Dir, "src/asks.ern",
          "type Req = Get(Reply(Int)) | Other\n"
          "fn client(server : Address(Req)) : Unit = {\n"
          "    let _ = Address.callForever(server, Get);\n"
          "    Unit\n"
          "}\n"
          "let stuck = Test.Case(name = \"stuck\", run = fn() : Test.Result receiving Req = {\n"
          "    let me = self();\n"
          "    let _ = spawn(fn() = client(me));\n"
          "    receive { Other -> Test.Passed }\n"
          "})\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {1, Said, Errors} = streams_of(["test", Dir ++ "/build/asks.erc"]),
    Client = <<"the process <process.N> of Asks.stuck:8 faulted: deadlock, the fault of the"
               " callee stuck, started by the case \"stuck\"">>,
    Faulted = <<Client/binary, "\n    Asks.client:3\n">>,
    ?assertMatch(Fault when Fault =:= <<>>; Fault =:= Faulted,
                            ern_helpers:unnumbered(Errors)),
    {_, Listed} = deadlock_listed(<<"stuck: faulted: deadlock\n">>, "Asks.stuck", Said),
    ?assertEqual(<<"    1 process of Asks.stuck:8 waits in Asks.client:3 on stuck\n"
                   "1 case, 1 failed\n">>,
                 Listed).

%% report §11.2, §11.8, §6.9: the fault a case's end brings, of a process
%% the case started that waits on the case's process in `callForever` as
%% the case returns, counts nothing, whether it comes before the kill that
%% ends the case's processes or the kill comes first; where it is written,
%% its line names the case alone. The client's starter subscribes to the
%% program's end and holds it until the client has ended (Appendix E.23),
%% which met the fault before the end while the two outlived their case;
%% the kill ends both now. Written before the code, under which the fault
%% counted as one after its case had ended
fault_after_its_case_test() ->
    Dir = tmp(),
    write(Dir, "src/waits.ern",
          "type Msg = Get(Reply(Int)) | Terminating(Reply(Unit)) | Gone(Down)\n"
          "fn client(server : Address(Msg)) : Unit = {\n"
          "    let _ = Address.callForever(server, Get);\n"
          "    Unit\n"
          "}\n"
          "fn keeper(server : Address(Msg)) : Unit receiving Msg = {\n"
          "    Os.subscribeTermination(Terminating);\n"
          "    let _ = spawnMonitored(fn() = client(server), Gone);\n"
          "    receive { Terminating(reply) -> receive { Gone(_) -> answer(reply, Unit) } }\n"
          "}\n"
          "let waited = Test.Case(name = \"waited\", run = fn() : Test.Result receiving Msg = {\n"
          "    let me = self();\n"
          "    let _ = spawn(fn() = keeper(me));\n"
          "    receive { Get(_) -> Test.Passed }\n"
          "})\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {0, Said, Errors} = streams_of(["test", Dir ++ "/build/waits.erc"]),
    ?assertMatch(Fault when Fault =:= <<>>;
                            Fault =:= <<"the process <process.N> of Waits.keeper:8 faulted:"
                                        " callee returned without answering, the callee"
                                        " waited, started by the case \"waited\"\n">>,
                 ern_helpers:unnumbered(untraced(Errors))),
    ?assertEqual(<<"waited: passed\n1 case, 0 failed\n">>, Said).

%% report §11.2: no process the case's end kills faults with `callee was
%% killed` for a callee the end killed. The case leaves a caller waiting in
%% `callForever` on a process it spawned first, with a hundred processes
%% spawned between the two, so that a kill that takes them one after
%% another, in the order they were spawned, ends the callee long before
%% the caller. A regression test: the caller's fault was written ahead of
%% the case's line in 20 runs of 20
callee_killed_by_its_case_end_test() ->
    Dir = tmp(),
    write(Dir, "src/crowd.ern",
          "type Asked = Ask(Reply(Int)) | Stop\n"
          "type Waits = Waits\n"
          "fn held() : Unit receiving Asked = receive { Stop -> Unit }\n"
          "fn caller(callee : Address(Asked)) : Unit = {\n"
          "    let _ = Address.callForever(callee, Ask);\n"
          "    Unit\n"
          "}\n"
          "fn worker() : Unit receiving Waits = receive { Waits -> Unit }\n"
          "let crowd = Test.Case(name = \"crowd\",\n"
          "    run = fn() : Test.Result receiving Waits = {\n"
          "    let callee = spawn(held);\n"
          "    List.forEach(List.range(1, 100), fn(_) = { let _ = spawn(worker); Unit });\n"
          "    let _ = spawn(fn() = caller(callee));\n"
          "    receive { Waits -> Test.Passed }\n"
          "})\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({1, <<"crowd: faulted: deadlock\n"
                       "    Crowd.crowd:14\n"
                       "    1 process of Crowd.crowd:11 waits in Crowd.held:3\n"
                       "    100 processes of Crowd.crowd:12 wait in Crowd.worker:8\n"
                       "    1 process of Crowd.crowd:13 waits in Crowd.caller:5 on Crowd.crowd:11\n"
                       "1 case, 1 failed\n">>},
                 said(["test", Dir ++ "/build/crowd.erc"])).

%% report §11.2 *Loading and reloading*, Appendix E.28: no process the kill
%% of a refused load takes faults with `callee was killed` for a callee it
%% killed. The load's bindings leave a caller waiting in `callForever` on a
%% process spawned first, with a hundred processes spawned between the
%% two, and then deadlock, which refuses the load. A regression test: the
%% caller's fault was written ahead of the load's answer in 20 runs of 20
callee_killed_by_a_refused_load_test() ->
    Dir = tmp(),
    write(Dir, "src/crowded.ern",
          "type Asked = Ask(Reply(Int)) | Stop\n"
          "type Waits = Waits\n"
          "fn held() : Unit receiving Asked = receive { Stop -> Unit }\n"
          "fn caller(callee : Address(Asked)) : Unit = {\n"
          "    let _ = Address.callForever(callee, Ask);\n"
          "    Unit\n"
          "}\n"
          "fn worker() : Unit receiving Waits = receive { Waits -> Unit }\n"
          "let callee = spawn(held)\n"
          "let crowd = List.forEach(List.range(1, 100), fn(_) = { let _ = spawn(worker); Unit })\n"
          "let calling = spawn(fn() = caller(callee))\n"
          "let stuck = Address.callForever(callee, Ask)\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Io.show(Code.load(Path(\"" ++ Dir ++ "/build/crowded.erc\"))))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({0, <<"Left(Io.Other(\"Crowded.stuck:12 faulted: deadlock\"))\n">>},
                 said(["run", Dir ++ "/build/main.erc"])).

%%
%% ern run and ern test, report §11.2
%%

%% report §11.2: a failed test's text prints as it was written (a
%% regression test: text outside ASCII printed as its UTF-8 bytes)
test_runner_unicode_test() ->
    Dir = tmp(),
    write(Dir, "src/checks.ern",
          <<"let dash = Test.Case(name = \"dash\", run = fn() =\n"
            "    Test.Failed(\"a — b\"))\n"/utf8>>),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/checks.erc"])),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"dash: failed: a — b\n"/utf8>>)).

%% report §8.6, §11.2, Appendix E.23: under `ern test` a program is told of
%% its end as one `ern run` runs is: a subscriber the initializers started
%% is told once the tests have run, and the run ends once it has answered.
%% Written after the code. The subscriber is the initializers', since one a
%% test started is killed as the test ends (§11.2).
%%
%% The case passes once the subscriber has answered that it has
%% subscribed, since nothing orders a spawned process's acts before its
%% spawner's next (§6.2): an end begun as the case passes could find no
%% subscription. So the test does not cover an end that races a
%% subscription
test_told_of_the_end_test() ->
    Dir = tmp(),
    File = write(Dir, "told.ern",
                 "type Msg = Ready(Reply(Unit)) | Terminating(Reply(Unit))\n"
                 "fn keeper() : Unit receiving Msg = {\n"
                 "    Os.subscribeTermination(Terminating);\n"
                 "    kept()\n"
                 "}\n"
                 "fn kept() : Unit receiving Msg = receive {\n"
                 "    Ready(reply) -> { answer(reply, Unit); kept() }\n"
                 "  | Terminating(reply) -> { Io.println(\"told\"); answer(reply, Unit) }\n"
                 "}\n"
                 "let held = spawn(keeper)\n"
                 "let started = Test.Case(name = \"started\", run = fn() = {\n"
                 "    Address.callForever(held, Ready);\n"
                 "    Test.Passed\n"
                 "})\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    %% standard error is the test's too, where the end's lines go
    ?assertEqual(0, ern_err(["test", filename:join(Dir, "told.erc")])),
    Output = captured(),
    [?assertMatch({_, _}, binary:match(Output, Line))
     || Line <- [<<"started: passed\n">>, <<"told\n">>,
                 <<"the end waits for 1 subscriber: Told.held:10\n">>,
                 <<"the subscriber Told.held:10 answered\n">>]].

%% report Appendix E.24, §11.2: a test runs in a process whose mailbox type
%% is its own, so one may receive what a process it spawned sends it.
%% Written after the code
test_receives_test() ->
    Dir = tmp(),
    File = write(Dir, "waits.ern",
                 "type Go = Go\n"
                 "let waits = Test.Case(name = \"waits\", run = fn() = {\n"
                 "    let me = self();\n"
                 "    let _ = spawn(fn() = send(me, Go));\n"
                 "    receive { Go -> Test.Passed }\n"
                 "})\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(0, ern(["test", filename:join(Dir, "waits.erc")])),
    ?assertMatch({_, _}, said_text(<<"waits: passed\n">>)).

%% report Appendix E.24, §11.2: ern test runs every top-level let of type Test.Case,
%% exported or not, each in its own process, reports each, and exits 1
%% unless every one passed; a test's own fault is its line, its trace
%% beneath it, four spaces in, the test's lambda's frame by its
%% definition's name and its line (Appendix E.21), a regression test of
%% the trace, written after the code, where the line came alone
tests_reported_one_by_one_test() ->
    Dir = tmp(),
    write(Dir, "src/checks.ern",
          "fn add(a : Int, b : Int) : Int = a + b\n"
          "let addsTwo = Test.Case(name = \"adds two\", run = fn() =\n"
          "    if add(1, 1) == 2 then Test.Passed else Test.Failed(\"not two\"))\n"
          "export let wrong = Test.Case(name = \"wrong\", run = fn() =\n"
          "    Test.Failed(\"expected 3\"))\n"
          "let divides = Test.Case(name = \"divides\", run = fn() =\n"
          "    if 1 / (add(1, 1) - 2) == 0 then Test.Passed else Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/checks.erc"])),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"adds two: passed\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"wrong: failed: expected 3\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"divides: faulted: division by zero\n"
                                                "    erlang:'div'/2\n    Checks.divides:7\n">>)),
    write(Dir, "src2/ok.ern",
          "let fine = Test.Case(name = \"fine\", run = fn() = Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build2", Dir ++ "/src2"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build2/ok.erc"])).

%% report §11.2, §6.3, Appendix E.24: a test that returns with a fault
%% standing has faulted, whatever it returned: its case's line is `name:
%% faulted: cause` with the trace beneath it, the case is counted failed and
%% the job exits 1, and nothing reaches standard error. The fault is one in
%% an adapted address's function (§6.5), applied in the sender, which
%% stands in the case's process's mailbox once its `send` returns, its
%% trace that function's frame
test_returns_with_a_fault_standing_test() ->
    Dir = tmp(),
    File = write(Dir, "own.ern",
                 "type Msg = Go\n"
                 "let own : Test.Case(Msg) = Test.Case(name = \"own\", run = fn() = {\n"
                 "    send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1);\n"
                 "    Test.Passed\n"
                 "})\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "own.erc")]),
    ?assertEqual({1, <<>>}, {Status, unicode:characters_to_binary(Errors)}),
    ?assertEqual(<<"own: faulted: standing\n    Own.own:3\n1 case, 1 failed\n">>, captured()).

%% report §11.2, §11.8, §6.3: a fault an initializer leaves standing in the
%% entry process is met as the tests' entry returns, after every case has
%% run: it is reported as `ern run` reports it and counts as a fault outside
%% a case, the doc examples run after the tests, and the job writes its
%% count last and exits 1. Each example's program meets the same fault as
%% its entry returns, after its case has passed, and counts it so. The
%% fault is one in an adapted address's function (§6.5), applied in the
%% sender, which stands in its mailbox once its `send` returns. Written
%% before the code, on which it failed: the job wrote the tests' fault and
%% no count, ran no example and exited 1
initializer_fault_standing_counted_test() ->
    Dir = tmp(),
    File = write(Dir, "ini.ern",
                 "/// The number given.\n"
                 "///\n"
                 "/// ```ernest\n"
                 "/// Ini.id(3)\n"
                 "/// // => 3\n"
                 "/// ```\n"
                 "export fn id(n : Int) : Int = n\n"
                 "\n"
                 "let standing : Unit =\n"
                 "    send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1)\n"
                 "\n"
                 "let same = Test.Case(name = \"same\", run = fn() = Test.equal(id(1), 1))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Status, Output, Errors} = streams_of(["test", filename:join(Dir, "ini.erc")]),
    ?assertEqual({1, <<"same: passed\n"
                       "Ini.id example 1: passed\n"
                       "2 cases, 0 failed, 2 faults outside a case\n">>,
                  <<"the tests of Ini faulted: standing\n"
                    "Ini.id example 1 faulted: standing\n">>},
                 {Status, Output, untraced(Errors)}).

%% report §11.2, §11.8, Appendix E.24: under `ern test` a service binding
%% starts its service as under `ern run`, which a test calls, again where
%% the service's restart answers the call `None` (§6.6) while it lives; a
%% fault of a process the initializers started, the service's own after it
%% restarts, is reported as `ern run` reports it, and the job exits with
%% status 1 though every case passed. A regression test, written after the code
%% (the log's *Reload, Services and Tests*, *Refined at the build*): four
%% faults of a service left the status 0
service_fault_fails_the_run_test() ->
    Dir = tmp(),
    Service = "export type HouseMsg = Ask(Reply(Int)) | Boom\n"
              "fn serve() : Unit receiving HouseMsg =\n"
              "    receive {\n"
              "        Ask(reply) -> { answer(reply, 7); serve() }\n"
              "      | Boom -> fault(\"boom\")\n"
              "    }\n"
              "export let house =\n"
              "    spawn(restarting(RestartLimit(restarts = 3, within = 5000), serve))\n",
    File = write(Dir, "svc.ern",
                 [Service,
                  "let asks = Test.Case(name = \"asks\", run = fn() =\n"
                  "    Test.equal(Address.call(house, Ask, 1000), Some(7)))\n"
                  "fn asked() : Option(Int) =\n"
                  "    match Address.call(house, Ask, 1000) {\n"
                  "        None ->\n"
                  "            match Process.status(Process.fromAddress(house)) {\n"
                  "                Some(_) -> asked()\n"
                  "              | None -> None\n"
                  "            }\n"
                  "      | answered -> answered\n"
                  "    }\n"
                  "let booms = Test.Case(name = \"booms\", run = fn() = {\n"
                  "    send(house, Boom);\n"
                  "    Test.equal(asked(), Some(7))\n"
                  "})\n"]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "svc.erc")]),
    ?assertEqual(1, Status),
    ?assertEqual(<<"asks: passed\nbooms: passed\n2 cases, 0 failed, 1 fault outside a case\n">>,
                 captured()),
    ?assertMatch({_, _}, binary:match(ern_helpers:unnumbered(Errors),
                                      <<"the process <process.N> of Svc.house:8 faulted,"
                                        " restarted: boom">>)).

%% report §11.2, §11.8, Appendix E.24: a fault a process `Test.faults`
%% started meets, or one a case started, directly or through a process it
%% started, fails nothing: here the inner process's fault has no order with
%% the case's end, and counts nothing whether it comes before the case's
%% end, after it, or never, the kill coming first. Written after the code,
%% so a regression test; the inner process's fault once counted where it
%% came after its case's end
met_fault_fails_nothing_test() ->
    Dir = tmp(),
    Expected = write(Dir, "expected.ern",
                     "type Msg = Ended(Down)\n"
                     "let expected = Test.Case(name = \"expected\", run = fn() =\n"
                     "    Test.faults(fn() = fault(\"boom\"), \"boom\"))\n"
                     "let provoked = Test.Case(name = \"provoked\", run = fn() = {\n"
                     "    let _ = spawnMonitored(fn() = {\n"
                     "        let _ = spawn(fn() = fault(\"provoked\"));\n"
                     "        fault(\"provoked\")\n"
                     "    }, Ended);\n"
                     "    receive { Ended(_) -> Test.Passed }\n"
                     "})\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Expected])),
    ?assertEqual(0, ern(["test", filename:join(Dir, "expected.erc")])).

%% report §11.2, §11.8, §6.9: a process a case left waiting is killed as
%% the case's process ends, and the case has ended once it has, so a later
%% case finds it ended: its send reaches no one, nothing faults, and the
%% job exits with status 0. Written before the code, under which the
%% process faulted as the later case woke it and the job exited with
%% status 1
fault_after_its_case_fails_nothing_test() ->
    Dir = tmp(),
    After = write(Dir, "after.ern",
                  "type Go = Go\n"
                  "let board : Ets.Table(Int, Address(Go)) = Ets.new()\n"
                  "let parks = Test.Case(name = \"parks\", run = fn() = {\n"
                  "    let parked = spawn(fn() = receive { Go -> fault(\"after its case\") });\n"
                  "    Ets.put(board, 1, parked);\n"
                  "    Test.Passed\n"
                  "})\n"
                  "let wakes = Test.Case(name = \"wakes\", run = fn() =\n"
                  "    match Ets.get(board, 1) {\n"
                  "        Some(parked) -> {\n"
                  "            monitor(Process.fromAddress(parked), fn(d : Down) = d);\n"
                  "            send(parked, Go);\n"
                  "            receive { _ -> Test.Passed }\n"
                  "        }\n"
                  "      | None -> Test.Failed(\"none parked\")\n"
                  "    })\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, After])),
    ?assertEqual({0, <<"parks: passed\nwakes: passed\n2 cases, 0 failed\n">>, <<>>},
                 streams_of(["test", filename:join(Dir, "after.erc")])).

%% report §11.2, Appendix E.0 shape rule 6: `ern test` runs the module's
%% doc examples after its tests, each a case named by the declaration it
%% documents and its number among that declaration's, the module's own by
%% `module` and the module's name: one whose `// => v` holds passes, one
%% whose value shows otherwise fails with `expected v, got w`, and one that
%% does not compile fails with the diagnostic's place and message; the
%% status is 1. A module whose examples all hold passes, status 0. A
%% regression test, written after the code; it does not cover an example of
%% a constructor or a field, which counts as its type's, nor a run with
%% `--config-dir`
doc_examples_run_test() ->
    Dir = tmp(),
    Documented = fun(Shown) ->
                     "//! Adds one.\n"
                     "//!\n"
                     "//! ```ernest\n"
                     "//! Adds.f(1)\n"
                     "//! // => 2\n"
                     "//! ```\n"
                     "\n"
                     "/// One more than `n`.\n"
                     "///\n"
                     "/// ```ernest\n"
                     "/// Adds.f(3)\n"
                     "/// // => " ++ Shown ++ "\n"
                     "/// ```\n"
                     "///\n"
                     "/// ```ernest\n"
                     "/// Adds.twice(3)\n"
                     "/// ```\n"
                     "export fn f(n : Int) : Int = n + 1\n"
                 end,
    write(Dir, "src/adds.ern",
          Documented("3") ++
          "\n"
          "let one = Test.Case(name = \"one\", run = fn() = Test.equal(f(0), 1))\n"
          "\n"
          "let two = Test.Case(name = \"two\", run = fn() = Test.equal(f(1), 2))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/adds.erc"])),
    ?assertEqual(<<"one: passed\n"
                   "two: passed\n"
                   "module Adds example 1: passed\n"
                   "Adds.f example 1: failed: expected 3, got 4\n"
                   "Adds.f example 2: failed: 16:1: [unknown-name] unknown name Adds.twice\n"
                   "5 cases, 2 failed\n">>,
                 captured()),
    write(Dir, "held/adds.ern",
          [lists:flatten(string:replace(Documented("4"), "Adds.twice(3)", "Adds.f(3) + 1"))]),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/held_build", Dir ++ "/held"])),
    ?assertEqual(0, ern(["test", Dir ++ "/held_build/adds.erc"])),
    ?assertMatch({_, _}, said_text(<<"Adds.f example 2: compiled\n">>)).

%% report §11.2: a doc example that does not compile fails with the
%% diagnostic's line, counted as a frame counts its lines, the line of the
%% module's source, and its column in the example's own line, before its
%% message: a reserved word refused by the parser, a type error on an
%% example's first line, a type error on its second line, and an unknown
%% name on a later line of a block whose declarations stand before it.
%% Written before the code, which wrote the message alone
doc_example_failure_says_where_test() ->
    Dir = tmp(),
    write(Dir, "src/stock.ern",
          "/// Stock.\n"
          "///\n"
          "/// ```ernest\n"
          "/// let after = 1;\n"
          "/// after\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Stock.changed(1) + \"a\"\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Stock.changed(\n"
          "///     \"a\")\n"
          "/// // => 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 2\n"
          "///\n"
          "/// Stock.changed(\n"
          "///     nowhere)\n"
          "/// ```\n"
          "export fn changed(n : Int) : Int = n + 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/stock.erc"])),
    ?assertEqual(<<"Stock.changed example 1: failed: 4:5: [reserved-word] `after` is a reserved"
                   " word, and names nothing\n"
                   "Stock.changed example 2: failed: 9:20: [type-mismatch] both operands of `+`"
                   " must have the same type: expected Int, found String\n"
                   "Stock.changed example 3: failed: 14:5: [type-mismatch] the argument does not"
                   " fit Stock.changed: expected Int, found String\n"
                   "Stock.changed example 4: failed: 22:5: [unknown-name] unknown name nowhere\n"
                   "4 cases, 4 failed\n">>,
                 captured()).

%% report §2.2, §11.2: an example has no page, so a `//!` in it is refused,
%% one in the module's own doc block among them; and an example's line in
%% a doc block that blank lines stand among is the line of the source that
%% holds it, a blank line adding none to the example
doc_example_module_doc_comment_test() ->
    Dir = tmp(),
    write(Dir, "src/adds.ern",
          "//! Sums.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! //! A module's, in an example.\n"
          "//! fn g() : Int = 1\n"
          "//!\n"
          "//! g()\n"
          "//! // => 1\n"
          "//! ```\n"
          "\n"
          "/// One more.\n"
          "\n"
          "/// ```ernest\n"
          "/// 1 +\n"
          "\n"
          "/// nope\n"
          "/// ```\n"
          "export fn f(n : Int) : Int = n + 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/adds.erc"])),
    ?assertEqual(<<"module Adds example 1: failed: 4:1: [detached-doc-block] a doc block documents"
                   " nothing here; an input and an example have no module doc block; a comment is"
                   " written `//`\n"
                   "Adds.f example 1: failed: 16:1: [unknown-name] unknown name nope\n"
                   "2 cases, 2 failed\n">>,
                 captured()).

%% report §2.2, §11.5, §11.2: a `///` in a doc example's body documents
%% nothing and is refused as `detached-doc-block`, which `// refused:`
%% names; an example that begins `use =` has the help `=` has after a
%% name, as at the prompt; and a `let` before the body that binds a
%% pattern has the help that ends it with `;`. Written with the fix
doc_example_parse_helps_test() ->
    Dir = tmp(),
    write(Dir, "src/adds.ern",
          "/// One more.\n"
          "///\n"
          "/// ```ernest\n"
          "/// 1;\n"
          "/// /// D.\n"
          "/// 2\n"
          "/// // refused: detached-doc-block\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// use = 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let #(a, b) = #(1, 2)\n"
          "/// a + b\n"
          "/// ```\n"
          "export fn f(n : Int) : Int = n + 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/adds.erc"])),
    ?assertEqual(<<"Adds.f example 1: refused\n"
                   "Adds.f example 2: failed: 11:5: [unexpected-token] expected a type name"
                   " instead of `=`; there is no assignment: `let` binds a name, and equality is"
                   " written `==`\n"
                   "Adds.f example 3: failed: 15:5: [unexpected-token] expected a name instead of"
                   " `#(`; end the `let` with `;`, and the example's body begins at it\n"
                   "3 cases, 2 failed\n">>,
                 captured()).

%% report §11.2: a doc example whose last line is `// refused: c` is
%% compiled and not run, and its case's line says `refused` where its
%% first diagnostic has the error code `c`; the case counts as passed, so
%% the status is 0. Written before the code, for an abstract type that
%% promises no equality outside its module
doc_example_refused_passes_test() ->
    Dir = tmp(),
    write(Dir, "src/secret.ern", secret_module("Secret.make(<<1>>) == Secret.make(<<1>>)\n"
                                               "/// // refused: no-equality\n")),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/secret.erc"])),
    ?assertEqual(<<"Secret.make example 1: refused\n"
                   "1 case, 0 failed\n">>,
                 captured()).

%% report §11.2: a doc example's last line is read without the spaces and
%% tabs it ends with, so that `// refused: c` followed by a space and a
%% tab expects the refusal `c`. Written before the code, which took the
%% blanks as part of the code
doc_example_refused_trailing_blanks_test() ->
    Dir = tmp(),
    write(Dir, "src/secret.ern", secret_module("Secret.make(<<1>>) == Secret.make(<<1>>)\n"
                                               "/// // refused: no-equality\s\t\n")),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/secret.erc"])),
    ?assertEqual(<<"Secret.make example 1: refused\n"
                   "1 case, 0 failed\n">>,
                 captured()).

%% report §11.2: a doc example's last line is read without the spaces and
%% tabs it ends with, so that `// => v` followed by spaces expects `v`.
%% Written before the code, which took the blanks as part of the value
doc_example_value_trailing_blanks_test() ->
    Dir = tmp(),
    write(Dir, "src/adds.ern",
          "/// One more than `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Adds.f(1)\n"
          "/// // => 2\s\s\n"
          "/// ```\n"
          "export fn f(n : Int) : Int = n + 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/adds.erc"])),
    ?assertEqual(<<"Adds.f example 1: passed\n"
                   "1 case, 0 failed\n">>,
                 captured()).

%% report §11.2: a doc example whose last line is `// refused: c` fails
%% where it compiles, and where its first diagnostic has another error
%% code, with that diagnostic's place, code and message as an example
%% that does not compile writes them, the help that qualifies a name the
%% module exports among them. Written before the code
doc_example_refusal_fails_otherwise_test() ->
    Dir = tmp(),
    write(Dir, "src/secret.ern", secret_module("Secret.make(<<1>>)\n"
                                               "/// // refused: no-equality\n"
                                               "/// ```\n"
                                               "///\n"
                                               "/// ```ernest\n"
                                               "/// Secret.mak(<<1>>) == Secret.make(<<1>>)\n"
                                               "/// // refused: no-equality\n"
                                               "/// ```\n"
                                               "///\n"
                                               "/// ```ernest\n"
                                               "/// make(<<1>>)\n"
                                               "/// // refused: no-equality\n")),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/secret.erc"])),
    ?assertEqual(<<"Secret.make example 1: failed: expected the refusal no-equality, and it"
                   " compiled\n"
                   "Secret.make example 2: failed: expected the refusal no-equality, got 11:1:"
                   " [unknown-name] unknown name Secret.mak; the nearest name Secret exports is"
                   " `Secret.make`\n"
                   "Secret.make example 3: failed: expected the refusal no-equality, got 16:1:"
                   " [unknown-name] unknown name make; write `Secret.make`\n"
                   "3 cases, 3 failed\n">>,
                 captured()).

%% report §11.2, §11.5: a doc example whose `// refused: c` names no error
%% code of Appendix I fails before it is compiled, naming the nearest code
%% by the measure for a near name where one is near, and ending at `is no
%% error code` where none is; each example names a function the module
%% does not export, which it would fail with were it compiled. Written
%% before the code
doc_example_unknown_error_code_test() ->
    Dir = tmp(),
    write(Dir, "src/secret.ern", secret_module("Secret.mak(<<1>>)\n"
                                               "/// // refused: no-equalty\n"
                                               "/// ```\n"
                                               "///\n"
                                               "/// ```ernest\n"
                                               "/// Secret.mak(<<1>>)\n"
                                               "/// // refused: no-equal-secrets\n")),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/secret.erc"])),
    ?assertEqual(<<"Secret.make example 1: failed: no-equalty is no error code; the nearest is"
                   " no-equality\n"
                   "Secret.make example 2: failed: no-equal-secrets is no error code\n"
                   "2 cases, 2 failed\n">>,
                 captured()).

%% report §11.2: a doc example refused in one of its own declarations,
%% before its body, is refused with that declaration's diagnostic, and
%% passes where its `// refused: c` names that diagnostic's error code.
%% Written before the code
doc_example_refused_in_declaration_test() ->
    Dir = tmp(),
    write(Dir, "src/secret.ern",
          secret_module("fn same(a : Secret.Secret, b : Secret.Secret) : Bool =\n"
                        "///     a == b\n"
                        "///\n"
                        "/// same(Secret.make(<<1>>), Secret.make(<<1>>))\n"
                        "/// // refused: no-equality\n")),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/secret.erc"])),
    ?assertEqual(<<"Secret.make example 1: refused\n"
                   "1 case, 0 failed\n">>,
                 captured()).

%% A module that exports an abstract type, `Secret`, which derives no
%% equality, and `make`, whose doc block holds Example, one example or
%% several, each after the first fenced by Example itself, its lines after
%% the first written with their `/// `.
secret_module(Example) ->
    "export abstract type Secret = Secret(Bytes)\n"
    "\n"
    "/// A secret of `bytes`.\n"
    "///\n"
    "/// ```ernest\n"
    "/// " ++ Example ++
    "/// ```\n"
    "export fn make(bytes : Bytes) : Secret = Secret(bytes)\n".

%% report §11.2, Appendix E.24: a failed `Test.equal` and a failed doc
%% example say where the two texts part after a beginning they share, the
%% first grapheme that differs or the one past the shorter's end, and say
%% nothing more where the texts differ at once. A regression test, written
%% after the code; it does not cover a grapheme of several code points
failure_says_where_test() ->
    Dir = tmp(),
    write(Dir, "src/marks.ern",
          "//! Texts that part.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! \"abcd\"\n"
          "//! // => \"abxd\"\n"
          "//! ```\n"
          "//!\n"
          "//! ```ernest\n"
          "//! 12\n"
          "//! // => 123\n"
          "//! ```\n"
          "//!\n"
          "//! ```ernest\n"
          "//! 3\n"
          "//! // => 4\n"
          "//! ```\n"
          "\n"
          "let lists = Test.Case(name = \"lists\", run = fn() = Test.equal([1, 2, 3], [1, 2, 4]))\n"
          "\n"
          "let texts = Test.Case(name = \"texts\", run = fn() = Test.equal(\"ab\", \"abc\"))\n"
          "\n"
          "let numbers = Test.Case(name = \"numbers\", run = fn() = Test.equal(3, 4))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/marks.erc"])),
    ?assertEqual(<<"lists: failed: expected [1, 2, 4], got [1, 2, 3], differing at character 8\n"
                   "texts: failed: expected \"abc\", got \"ab\", differing at character 4\n"
                   "numbers: failed: expected 4, got 3\n"
                   "module Marks example 1: failed: expected \"abxd\", got \"abcd\", "
                   "differing at character 4\n"
                   "module Marks example 2: failed: expected 123, got 12, "
                   "differing at character 3\n"
                   "module Marks example 3: failed: expected 4, got 3\n"
                   "6 cases, 6 failed\n">>,
                 captured()).

%% report Appendix E.24, E.1, §4.4: a failed `Test.equal` whose two texts
%% are the same, as two values of an abstract type that derives equality
%% outside its module write the same, alone, in a list or inside another
%% type's value, says `got another value written the same`; where the texts
%% differ it names both as before, and inside its module the value is
%% written in full
equal_written_the_same_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/stack.ern",
          "export abstract type Stack(a) = Stack(List(a)) derives equality\n"
          "\n"
          "export fn fromList(list : List(a)) : Stack(a) = Stack(list)\n"
          "\n"
          "let inside =\n"
          "    Test.Case(name = \"inside\", run = fn() = Test.equal(Stack([1]), Stack([2])))\n"),
    write(Dir, "src/main.ern",
          "fn stack(int : Int) : Lib.Stack.Stack(Int) = Lib.Stack.fromList([int])\n"
          "\n"
          "let alone = Test.Case(name = \"alone\", run = fn() = Test.equal(stack(1), stack(2)))\n"
          "\n"
          "let listed =\n"
          "    Test.Case(name = \"listed\",\n"
          "              run = fn() = Test.equal([stack(1), stack(3)], [stack(2), stack(4)]))\n"
          "\n"
          "let held =\n"
          "    Test.Case(name = \"held\",\n"
          "              run = fn() = Test.equal(Some(stack(1)), Some(stack(2))))\n"
          "\n"
          "let differing =\n"
          "    Test.Case(name = \"differing\",\n"
          "              run = fn() = Test.equal(#(stack(1), 1), #(stack(1), 2)))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/main.erc"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/lib/stack.erc"])),
    ?assertEqual(<<"alone: failed: expected <abstract>, got another value written the same\n"
                   "listed: failed: expected [<abstract>, <abstract>], "
                   "got another value written the same\n"
                   "held: failed: expected Some(<abstract>), got another value written the same\n"
                   "differing: failed: expected #(<abstract>, 2), got #(<abstract>, 1), "
                   "differing at character 15\n"
                   "4 cases, 4 failed\n"
                   "inside: failed: expected Lib.Stack.Stack([2]), got Lib.Stack.Stack([1]), "
                   "differing at character 18\n"
                   "1 case, 1 failed\n">>,
                 captured()).

%% report §11.2, Appendix E.0 shape rule 6: a doc example that shows a
%% value runs in a process whose mailbox type is that of the function it is
%% compiled into, as a test runs: one that sets an alarm with a wrap and
%% cancels it, and one that receives what the wrap delivers, outside the
%% module and inside it for a private declaration, run and pass. Written
%% with the rule, and run against the wrapper that ran an example at Never,
%% where each failed with `docExample needs mailbox Rings.Ring, and the
%% mailbox here is Never`. It does not cover an example whose mailbox type
%% is process-only, nor a run with `--config-dir`
doc_example_mailbox_test() ->
    Dir = tmp(),
    write(Dir, "src/rings.ern",
          "/// A ring at the time it rang.\n"
          "export type Ring = Rang(Int)\n"
          "\n"
          "/// Rings in `ms` milliseconds.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Clock.cancel(Rings.ring(60000))\n"
          "/// // => true\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// {\n"
          "///     let _ = Rings.ring(1);\n"
          "///     receive { Rings.Rang(time) -> time > 0 }\n"
          "/// }\n"
          "/// // => true\n"
          "/// ```\n"
          "export fn ring(ms : Int) : Clock.Alarm receiving Ring = Clock.alarm(ms, Rang)\n"
          "\n"
          "/// Rings at once.\n"
          "///\n"
          "/// ```ernest\n"
          "/// {\n"
          "///     let _ = now();\n"
          "///     receive { Rang(_) -> \"rang\" }\n"
          "/// }\n"
          "/// // => \"rang\"\n"
          "/// ```\n"
          "fn now() : Clock.Alarm receiving Ring = ring(0)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/rings.erc"])),
    ?assertEqual(<<"Rings.ring example 1: passed\n"
                   "Rings.ring example 2: passed\n"
                   "Rings.now example 1: passed\n"
                   "3 cases, 0 failed\n">>,
                 captured()).

%% report §11.2: over a directory, each module's examples run after its
%% tests under the module's name, a module with examples and no test among
%% them, and a module with neither is passed over. A regression test,
%% written after the code
doc_examples_of_a_directory_test() ->
    Dir = tmp(),
    write(Dir, "src/a.ern",
          "/// One.\n"
          "///\n"
          "/// ```ernest\n"
          "/// A.one()\n"
          "/// // => 1\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"
          "\n"
          "let ones = Test.Case(name = \"ones\", run = fn() = Test.equal(one(), 1))\n"),
    write(Dir, "src/b.ern",
          "/// Two.\n"
          "///\n"
          "/// ```ernest\n"
          "/// B.two()\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn two() : Int = 2\n"),
    write(Dir, "src/c.ern", "export fn three() : Int = 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build"])),
    ?assertEqual(<<"A\nones: passed\nA.one example 1: passed\nB\nB.two example 1: passed\n"
                   "3 cases, 0 failed\n">>,
                 captured()).

%% report §11.2: each doc example runs in an empty directory of its own,
%% made for it under the directory for temporary files and removed after it,
%% whether it passed, failed or faulted, and the module's tests run in the
%% working directory: an example that makes a file passes again on a second
%% run in the same directory, a second example does not find the first's
%% file, the working directory holds no example's file after the runs, and
%% the directory for temporary files holds none of theirs. A regression
%% test, written after the code; it does not cover a run with `--config-dir`
doc_example_directory_test() ->
    Dir = tmp(),
    write(Dir, "src/notes.ern",
          "/// Makes `note.txt` where it runs, which holds nothing before it.\n"
          "///\n"
          "/// ```ernest\n"
          "/// #(Fs.list(Path(\".\"), 5000), Notes.note())\n"
          "/// // => #(Right([]), Right(Unit))\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Fs.stat(Path(\"note.txt\"), 5000)\n"
          "/// // => Left(Io.NotFound)\n"
          "/// ```\n"
          "export fn note() : Either(Io.Error, Unit) =\n"
          "    Fs.makeFile(Path(\"note.txt\"), String.toUtf8(\"note\"), 5000)\n"
          "\n"
          "let here = Test.Case(name = \"here\", run = fn() =\n"
          "    Test.equal(Fs.read(Path(\"marker.txt\"), 5000), Right(String.toUtf8(\"here\"))))\n"),
    write(Dir, "src/faulty.ern",
          "/// Makes `left.txt` where it runs.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Faulty.leave()\n"
          "/// // => Left(Exists)\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let _ = Faulty.leave();\n"
          "/// Faulty.divide(1, 0)\n"
          "/// // => 0\n"
          "/// ```\n"
          "export fn leave() : Either(Io.Error, Unit) =\n"
          "    Fs.makeFile(Path(\"left.txt\"), String.toUtf8(\"left\"), 5000)\n"
          "\n"
          "/// `n` over `d`.\n"
          "export fn divide(n : Int, d : Int) : Int = n / d\n"),
    write(Dir, "marker.txt", "here"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Temporary = filename:join(Dir, "temporary"),
    ok = file:make_dir(Temporary),
    with_temporary(Temporary, fun() ->
        in_directory(Dir, fun() ->
                              ?assertEqual(0, ern(["test", "build/notes.erc"])),
                              ?assertEqual(0, ern(["test", "build/notes.erc"])),
                              ?assertEqual(1, ern(["test", "build/faulty.erc"]))
                          end)
    end),
    Output = captured(),
    Notes = <<"here: passed\nNotes.note example 1: passed\nNotes.note example 2: passed\n">>,
    ?assertMatch([_, _], binary:matches(Output, Notes)),
    ?assertMatch({_, _}, binary:match(Output, <<"Faulty.leave example 1: failed: expected"
                                                " Left(Exists), got Right(Unit)\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"Faulty.leave example 2: faulted: division by"
                                                " zero\n">>)),
    {ok, Left} = file:list_dir(Dir),
    ?assertEqual(["build", "marker.txt", "src", "temporary"], lists:sort(Left)),
    ?assertEqual({ok, []}, file:list_dir(Temporary)).

%% report §11.2: each doc example's directory, made under the directory for
%% temporary files, which other users share, is its owner's alone, mode
%% 0700, whatever the umask, as the configuration directory `ern config`
%% makes is, so that no other user can put a link where the example writes.
%% A regression test, written after the code: the directory took the
%% umask's mode; it does not cover a directory another user writes to as
%% it is made, which a test cannot time, and assumes a umask that leaves
%% the group or others some right, as 002 and 022 do
doc_example_directory_mode_test() ->
    Temporary = filename:join(tmp(), "temporary"),
    ok = file:make_dir(Temporary),
    Example = #example{test_case = {'Case', <<"module Modes example 1">>, fun() -> 'Passed' end},
                       frames = fun(Trace) -> Trace end},
    ModeOf = fun(_) ->
                 {ok, Working} = file:get_cwd(),
                 {ok, #file_info{mode = Mode}} = file:read_file_info(Working),
                 {Working, Mode band 8#777}
             end,
    with_temporary(Temporary, fun() ->
        {Working, Mode} = ern_examples:in_directory(Example, ModeOf, standard_error),
        ?assertEqual(8#700, Mode),
        ?assertEqual(Temporary, filename:dirname(Working)),
        ?assertEqual({ok, []}, file:list_dir(Temporary))
    end).

%% report §11.2: a private declaration's doc example is compiled inside its
%% module, where it names the module's private function and type plain,
%% and an exported declaration's in a module of its own, where a private
%% name is unknown; inside, the module's source is the one its `.erc` was
%% compiled from, and a module whose source has changed since, or is gone,
%% is refused before anything runs; the units the examples were compiled in
%% go with the run. A regression test, written after the code: a private
%% declaration's example failed with `unknown name`, and the refusal before
%% the run written before its code, where the private examples alone
%% failed; it does not cover a private member's or a field's example, and a
%% module whose initializers act is doc_example_initializers_test's
private_doc_example_test() ->
    Dir = tmp(),
    Source = "/// A number held.\n"
             "///\n"
             "/// ```ernest\n"
             "/// Box(twice(3))\n"
             "/// // => Doubles.Box(6)\n"
             "/// ```\n"
             "type Box = Box(Int)\n"
             "\n"
             "/// Twice `n`.\n"
             "///\n"
             "/// ```ernest\n"
             "/// twice(2)\n"
             "/// // => 4\n"
             "/// ```\n"
             "fn twice(n : Int) : Int = n * 2\n"
             "\n"
             "/// Four times `n`.\n"
             "///\n"
             "/// ```ernest\n"
             "/// Doubles.quadruple(1)\n"
             "/// // => 4\n"
             "/// ```\n"
             "///\n"
             "/// ```ernest\n"
             "/// twice(1)\n"
             "/// // => 2\n"
             "/// ```\n"
             "export fn quadruple(n : Int) : Int = twice(twice(n))\n"
             "\n"
             "let quadrupled = Test.Case(name = \"quadrupled\", run = fn() =\n"
             "    Test.equal(quadruple(2), 8))\n",
    write(Dir, "src/doubles.ern", Source),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/doubles.erc"])),
    ?assertEqual(<<"quadrupled: passed\n"
                   "Doubles.Box example 1: passed\n"
                   "Doubles.twice example 1: passed\n"
                   "Doubles.quadruple example 1: passed\n"
                   "Doubles.quadruple example 2: failed: 25:1: [unknown-name] unknown name twice\n"
                   "5 cases, 1 failed\n">>,
                 captured()),
    %% the units the private examples were compiled in go with the run
    ?assertEqual([], [Module || {Module, _} <- code:all_loaded(),
                                lists:prefix("ern@doubles$", atom_to_list(Module))]),
    write(Dir, "src/doubles.ern", Source ++ "\n// changed\n"),
    Compiled = ern_job:shown(Dir ++ "/build/doubles.erc") ++ " was compiled from "
        ++ ern_job:shown(Dir ++ "/src/doubles.ern"),
    ?assertEqual(refusal("test", Compiled ++ ", which has changed since; compile Doubles again"
                                 " first"),
                 said(["test", Dir ++ "/build/doubles.erc"])),
    ok = file:delete(Dir ++ "/src/doubles.ern"),
    ?assertEqual(refusal("test", Compiled ++ ", which is not there"),
                 said(["test", Dir ++ "/build/doubles.erc"])).

%% report §11.2: under a directory, a module whose source has changed
%% since its `.erc` was compiled is refused at its turn, before its
%% initializers run and before its name is written, as `ern test
%% file.erc` refuses it, and the job ends there, writing no count.
%% Written before the code, which ran the module's tests from its `.erc`
test_changed_source_in_a_directory_test() ->
    Dir = tmp(),
    Passes = "export fn id(n : Int) : Int = n\n"
        "let same = Test.Case(name = \"same\", run = fn() = Test.equal(id(1), 1))\n",
    write(Dir, "src/a.ern", Passes),
    write(Dir, "src/b.ern", "let loud = { Io.println(\"b begins\"); 1 }\n" ++ Passes),
    write(Dir, "src/c.ern", Passes),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern_err(["build", "--build-root", "build", "src"])),
        write(".", "src/b.ern", "let loud = { Io.println(\"b begins\"); 2 }\n" ++ Passes),
        ?assertEqual({1, <<"A\nsame: passed\nern test: build/b.erc was compiled from"
                           " src/b.ern, which has changed since; compile B again first\n">>},
                     said(["test", "build"]))
    end).

%% report §11.2, §11.5: an exported declaration's doc example, and the
%% module's own, stand outside the module and name its declarations as a
%% caller does, so one that names an exported function plain fails with
%% the help that qualifies it, and one that names a private one plain is
%% given none, since no caller can name it. A regression test: the failure
%% said nothing of the qualified name
example_names_the_module_qualified_test() ->
    Dir = tmp(),
    write(Dir, "src/checks.ern",
          "//! Sums.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! add(1, 2)\n"
          "//! // => 3\n"
          "//! ```\n"
          "\n"
          "/// The sum of `a` and `b`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// add(1, 2)\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Checks.add(1, 2)\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// added(1)\n"
          "/// // => 1\n"
          "/// ```\n"
          "export fn add(a : Int, b : Int) : Int = added(a) + b\n"
          "\n"
          "fn added(a : Int) : Int = a\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/checks.erc"])),
    ?assertEqual(<<"module Checks example 1: failed: 4:1: [unknown-name] unknown name add; write"
                   " `Checks.add`\n"
                   "Checks.add example 1: failed: 11:1: [unknown-name] unknown name add; write"
                   " `Checks.add`\n"
                   "Checks.add example 2: passed\n"
                   "Checks.add example 3: failed: 21:1: [unknown-name] unknown name added\n"
                   "4 cases, 3 failed\n">>,
                 captured()).

%% report §11.2, §4.2: a private declaration's doc example in Io itself is
%% compiled inside Io with `Io.show` written plain, as Io writes its own
%% declaration where no binding hides it, and checks there. A regression
%% test, written after the code, for what ern_doc_tests wrote and `ern
%% test` did not: the example's module named `Io.show` qualified, which Io
%% refuses. It does not cover the example's run, since a module of a
%% standard library namespace is built in the library's source root alone,
%% which holds no private declaration with an example
private_io_example_test() ->
    {ok, Source} = file:read_file("src/stdlib/io.ern"),
    {{Text, _}, {value, <<"\"1\"">>}} = ern_examples:laid_out(['Io'], <<Source/binary, "\n">>,
                                                              <<"show(1)\n// => \"1\"">>),
    {ok, Declarations} = ern_parser:parse_string(iolist_to_binary(Text)),
    ?assertMatch({ok, _, _, _}, ern_typecheck:check(['Io'], Declarations, [])),
    {{Outside, _}, _} = ern_examples:laid_out(['$Example1'], <<>>, <<"1\n// => 1">>),
    ?assertMatch({_, _}, binary:match(iolist_to_binary(Outside), <<"= Io.show({ 1\n})">>)).

%% report §11.2, §4.4, §11.4: an abstract type's constructors' and fields'
%% doc examples run, compiled inside the module, where the constructor is
%% visible, after the type's own, which is compiled outside it; the page
%% `ern doc` writes names no constructor of the type, as before. A
%% regression test, written after the code: the documentation chunk held
%% no constructor of an abstract type, so `ern test` ran none of their
%% examples; it does not cover the shell's `:doc`, which renders the
%% type's entry as the page does
abstract_constructor_examples_test() ->
    Dir = tmp(),
    write(Dir, "src/stacks.ern",
          "/// A stack of numbers.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Stacks.size(Stacks.empty)\n"
          "/// // => 0\n"
          "/// ```\n"
          "export abstract type Stack =\n"
          "    /// A stack holding its items, the top first.\n"
          "    ///\n"
          "    /// ```ernest\n"
          "    /// size(Stack(items = [1, 2]))\n"
          "    /// // => 2\n"
          "    /// ```\n"
          "    Stack(\n"
          "        /// The items, the top first.\n"
          "        ///\n"
          "        /// ```ernest\n"
          "        /// Stack(items = [3]).items\n"
          "        /// // => [4]\n"
          "        /// ```\n"
          "        items : List(Int))\n"
          "\n"
          "/// The stack with nothing on it.\n"
          "export let empty : Stack = Stack(items = [])\n"
          "\n"
          "/// How many items the stack holds.\n"
          "export fn size(stack : Stack) : Int = List.size(stack.items)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/stacks.erc"])),
    Lines = <<"Stacks.Stack example 1: passed\n"
              "Stacks.Stack example 2: passed\n"
              "Stacks.Stack example 3: failed: expected [4], got [3], differing at character 2\n"
              "3 cases, 1 failed\n">>,
    ?assertEqual(Lines, captured()),
    ?assertEqual(0, ern(["doc", Dir ++ "/build/stacks.erc"])),
    <<Lines:(byte_size(Lines))/binary, Page/binary>> = captured(),
    ?assertMatch({_, _}, binary:match(Page, <<"abstract type Stack\n">>)),
    ?assertEqual(nomatch, binary:match(Page, <<"holding its items">>)),
    ?assertEqual(nomatch, binary:match(Page, <<"the top first">>)).

%% report §11.2, Appendix E.23: each doc example runs as a program of its
%% own in its empty directory, which `Os.workingDirectory` names and a
%% relative path is read under, so that an example that writes under
%% `Os.workingDirectory` leaves nothing in the run's directory and passes
%% on a second run; where its directory cannot be made, the example fails
%% saying so. A regression test, written after the code: the examples ran
%% in the tests' launch, where `Os.workingDirectory` named the run's
%% directory and the file was left there; it does not cover a directory
%% that cannot be removed, nor a run with `--config-dir`
doc_example_working_directory_test() ->
    Dir = tmp(),
    write(Dir, "src/places.ern",
          "/// Makes `x.txt` under the working directory, which is empty before it.\n"
          "///\n"
          "/// ```ernest\n"
          "/// #(Fs.list(Os.workingDirectory, 5000), Places.make())\n"
          "/// // => #(Right([]), Right(Unit))\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let _ = Places.make();\n"
          "/// Fs.read(Path(\"x.txt\"), 5000) == Right(String.toUtf8(\"x\"))\n"
          "/// // => true\n"
          "/// ```\n"
          "export fn make() : Either(Io.Error, Unit) =\n"
          "    Fs.makeFile(Os.workingDirectory <> Path(\"x.txt\"), String.toUtf8(\"x\"), 5000)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Temporary = filename:join(Dir, "temporary"),
    ok = file:make_dir(Temporary),
    with_temporary(Temporary, fun() ->
        in_directory(Dir, fun() ->
                              ?assertEqual(0, ern(["test", "build/places.erc"])),
                              ?assertEqual(0, ern(["test", "build/places.erc"]))
                          end)
    end),
    Passed = <<"Places.make example 1: passed\nPlaces.make example 2: passed\n"
                "2 cases, 0 failed\n">>,
    ?assertEqual(<<Passed/binary, Passed/binary>>, captured()),
    {ok, Left} = file:list_dir(Dir),
    ?assertEqual(["build", "src", "temporary"], lists:sort(Left)),
    ?assertEqual({ok, []}, file:list_dir(Temporary)),
    {1, Unmade} = with_temporary(filename:join(Dir, "none"), fun() ->
        said(["test", Dir ++ "/build/places.erc"])
    end),
    ?assertMatch({_, _}, binary:match(Unmade, iolist_to_binary(
                                                ["Places.make example 1: failed: its directory"
                                                 " cannot be made under ", Dir,
                                                 "/none: no such file or directory\n"]))).

%% report §11.2: a doc example whose directory cannot be removed after its
%% launch has ended is said on the job's standard error, here an example
%% that leaves a file in its directory and the directory read-only, so
%% that the file cannot be deleted. A regression test, written after the
%% code: the line was sent to the ended launch's standard error process,
%% and lost. It assumes a user the directory's mode binds, which root is
%% not.
doc_example_kept_directory_test() ->
    Dir = tmp(),
    write(Dir, "src/kept.ern",
          "/// Leaves a file in a directory it makes read-only.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Kept.keep()\n"
          "/// // => Right(Unit)\n"
          "/// ```\n"
          "export fn keep() : Either(Io.Error, Unit) = {\n"
          "    let _ <- Fs.makeFile(Path(\"kept.txt\"), String.toUtf8(\"kept\"), 5000);\n"
          "    Fs.setMode(Os.workingDirectory, 0o555, 5000)\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Temporary = filename:join(Dir, "temporary"),
    ok = file:make_dir(Temporary),
    try
        {Said, Status} = with_temporary(Temporary, fun() ->
            standard_error_of(["test", Dir ++ "/build/kept.erc"])
        end),
        ?assertEqual(0, Status),
        ?assertEqual(<<"Kept.keep example 1: passed\n1 case, 0 failed\n">>, captured()),
        {ok, [Kept]} = file:list_dir(Temporary),
        Line = iolist_to_binary(["ern test: the directory of Kept.keep example 1, ",
                                 filename:join(Temporary, Kept), ", cannot be removed: "]),
        ?assertMatch({0, _}, binary:match(unicode:characters_to_binary(Said), Line))
    after
        [ok = file:change_mode(filename:join(Temporary, Left), 8#700)
         || {ok, Names} <- [file:list_dir(Temporary)], Left <- Names],
        ok = file:del_dir_r(Temporary)
    end.

%% report §12.5, §11.2: a line a node says while no launch is in progress,
%% between two launches of `ern test` over a directory, before the first
%% and after the last, is written on the job's own standard error, the
%% device the job was given, and one said in a launch goes through the
%% launch's standard error as before. A regression test, written after the
%% code: the line was sent to the ended launch's standard error process,
%% and lost. It says the line from the test after the job's launch has
%% ended; a node's own line between two launches, whose time a test cannot
%% hold, is not covered.
said_outside_a_launch_test() ->
    Dir = tmp(),
    write(Dir, "src/a.ern",
          "let ones = Test.Case(name = \"ones\", run = fn() = Test.equal(1, 1))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Self = self(),
    Device = ern_helpers:device(),
    ?assertEqual(0, ern(["test", Dir ++ "/build"], Device)),
    ok = ern_carrier:say("the peer store connected"),
    ?assertEqual(<<"the peer store connected\n">>, ern_helpers:device_bytes(Device)),
    ?assertEqual(<<"A\nones: passed\n1 case, 0 failed\n">>, captured()),
    Inside = ern_rt:run_main(fun() -> ern_carrier:say("said in a launch") end, <<"main">>,
                             #{stderr => fun(Bytes) -> Self ! {stderr, Bytes} end}),
    ?assertEqual(ok, Inside),
    ?assertEqual(<<"said in a launch\n">>, receive {stderr, Bytes} -> Bytes end).

%% report §11.2, §8.5: the module's initializers run once for its tests and
%% once for each doc example that runs, in the example's program, after the
%% tests' lines; a private declaration's example, compiled inside the module
%% in a unit of its own, evaluates the module's bindings once, in that unit,
%% and an example that does not run initializes nothing. A regression test,
%% written after the code: a private declaration's example evaluated the
%% module's initializers again in the tests' launch; an initializer that
%% faults in an example's directory is doc_example_program_ends_test's
doc_example_initializers_test() ->
    Dir = tmp(),
    write(Dir, "src/inits.ern",
          "let greeted : Unit = Io.println(\"initialized\")\n"
          "\n"
          "/// Twice `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// twice(2)\n"
          "/// // => 4\n"
          "/// ```\n"
          "fn twice(n : Int) : Int = n * 2\n"
          "\n"
          "/// Four times `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Inits.quadruple(1)\n"
          "/// // => 4\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Inits.quadruple(2)\n"
          "/// ```\n"
          "export fn quadruple(n : Int) : Int = twice(twice(n))\n"
          "\n"
          "let quadrupled = Test.Case(name = \"quadrupled\", run = fn() =\n"
          "    Test.equal(quadruple(2), 8))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/inits.erc"])),
    ?assertEqual(<<"initialized\n"
                   "quadrupled: passed\n"
                   "initialized\n"
                   "Inits.twice example 1: passed\n"
                   "initialized\n"
                   "Inits.quadruple example 1: passed\n"
                   "Inits.quadruple example 2: compiled\n"
                   "4 cases, 0 failed\n">>,
                 captured()).

%% report §11.2, §8.5: a doc example whose program ends before the example
%% returns fails with `faulted` and the cause, as a test's line is, the
%% fault's trace beneath it, and the next example runs: an initializer that
%% faults in the example's empty directory, where the tests' launch found
%% its file, and one that kills the entry process there; the fault is not
%% reported on standard error too. An example that itself faults keeps its
%% line, and the next runs after it. The status is 1 for each module.
%%
%% A regression test, written after the code: the initializer's fault was
%% reported on standard error as `ern run` reports it and ended the
%% module's run, with no line for the example and none after it, and the
%% kill printed `killed`; it does not cover a signal or a stream that can
%% no longer be written during an example's launch, which end the module's
%% run, nor a run with `--config-dir`
doc_example_program_ends_test() ->
    Dir = tmp(),
    write(Dir, "src/configs.ern",
          "let config : Bytes = match Fs.read(Path(\"config.txt\"), 5000) {\n"
          "    Right(bytes) -> bytes\n"
          "  | Left(error) -> fault(\"config.txt cannot be read: \" <> Io.show(error))\n"
          "}\n"
          "\n"
          "/// The size of `config.txt` where the module is initialized.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Configs.size()\n"
          "/// // => 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Configs.size() + 1\n"
          "/// ```\n"
          "export fn size() : Int = Bytes.size(config)\n"
          "\n"
          "let sized = Test.Case(name = \"sized\", run = fn() = Test.equal(size(), 2))\n"),
    write(Dir, "src/kills.ern",
          "let initializing : Address(Never) = self()\n"
          "\n"
          "let checked : Unit = match Fs.stat(Path(\"config.txt\"), 5000) {\n"
          "    Right(_) -> Unit\n"
          "  | Left(_) -> kill(Process.fromAddress(initializing))\n"
          "}\n"
          "\n"
          "/// Nothing, where `config.txt` is.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Kills.nothing()\n"
          "/// // => Unit\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Kills.nothing()\n"
          "/// ```\n"
          "export fn nothing() : Unit = checked\n"),
    write(Dir, "src/divides.ern",
          "/// `n` over `d`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Divides.divide(1, 0)\n"
          "/// // => 0\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Divides.divide(4, 2)\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn divide(n : Int, d : Int) : Int = n / d\n"),
    write(Dir, "config.txt", "ab"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Errors = in_directory(Dir, fun() ->
                                   [standard_error_of(["test", "build/" ++ Module ++ ".erc"])
                                    || Module <- ["configs", "kills", "divides"]]
                               end),
    ?assertEqual([{"", 1}, {"", 1}, {"", 1}], Errors),
    Output = captured(),
    ?assertEqual(<<"sized: passed\n"
                   "Configs.size example 1: faulted: config.txt cannot be read: Io.NotFound\n"
                   "Configs.size example 2: compiled\n"
                   "3 cases, 1 failed\n"
                   "Kills.nothing example 1: killed\n"
                   "Kills.nothing example 2: compiled\n"
                   "2 cases, 1 failed\n"
                   "Divides.divide example 1: faulted: division by zero\n"
                   "Divides.divide example 2: passed\n"
                   "2 cases, 1 failed\n">>,
                 untraced(Output)),
    ?assertMatch({_, _}, binary:match(Output, <<"Io.NotFound\n    Configs.config:3\n"
                                                "Configs.size example 2">>)),
    %% report §11.2, Appendix E.21: the example's frame names its case and
    %% the line of the source its code stands on, and no frame of the
    %% function that shows its value is left
    ?assertMatch({_, _}, binary:match(Output, <<"zero\n    erlang:'div'/2\n    Divides.divide:12\n"
                                                "    Divides.divide example 1:4\n"
                                                "Divides.divide example 2: passed\n">>)).

%% report §2.2, §11.2: the examples `ern test` runs are a doc block's fenced
%% `ernest` blocks as CommonMark finds them: a fence of tildes, a fence of
%% four backticks closed by four, an info string with spaces after its
%% word, and a fence indented in a list item, whose content loses the
%% fence's indentation, each run, and one example's closing fence does not
%% end at the next's. A regression test, written after the code: `ern test`
%% found the examples by a pattern that ran only three backticks and
%% `ernest` at a line's start, so the first three never ran and the list
%% item's ran on into the next fence; it does not cover a fence in a block
%% quote, whose markers the reader does not take off
doc_example_fences_test() ->
    Dir = tmp(),
    write(Dir, "src/tilde.ern",
          "//! Tildes.\n"
          "//!\n"
          "//! ~~~ernest\n"
          "//! Tilde.twice(3)\n"
          "//! // => 7\n"
          "//! ~~~\n"
          "//!\n"
          "//! ````ernest\n"
          "//! Tilde.twice(3)\n"
          "//! // => 8\n"
          "//! ````\n"
          "//!\n"
          "//! ```ernest  \n"
          "//! Tilde.twice(3)\n"
          "//! // => 9\n"
          "//! ```\n"
          "\n"
          "/// Twice.\n"
          "export fn twice(x : Int) : Int =\n"
          "    x * 2\n"),
    write(Dir, "src/fence.ern",
          "//! Fences.\n"
          "//!\n"
          "//! - an item:\n"
          "//!\n"
          "//!   ```ernest\n"
          "//!   Fence.twice(2)\n"
          "//!   // => 5\n"
          "//!   ```\n"
          "//!\n"
          "//! ~~~ernest\n"
          "//! Fence.twice(3)\n"
          "//! // => 7\n"
          "//! ~~~\n"
          "//!\n"
          "//! ```ernest\n"
          "//! Fence.twice(1)\n"
          "//! // => 2\n"
          "//! ```\n"
          "\n"
          "/// Twice.\n"
          "export fn twice(x : Int) : Int =\n"
          "    x * 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build"])),
    ?assertEqual(<<"Fence\n"
                   "module Fence example 1: failed: expected 5, got 4\n"
                   "module Fence example 2: failed: expected 7, got 6\n"
                   "module Fence example 3: passed\n"
                   "Tilde\n"
                   "module Tilde example 1: failed: expected 7, got 6\n"
                   "module Tilde example 2: failed: expected 8, got 6\n"
                   "module Tilde example 3: failed: expected 9, got 6\n"
                   "6 cases, 5 failed\n">>,
                 captured()).

%% report §11.2, Appendix E.21: the trace of a doc example's fault names
%% the example by its case and each of its frames by the line of the
%% module's source its code stands on, a function the example declares
%% among them, and a private declaration's example, compiled inside the
%% module, alike; no frame names the functions the example is compiled
%% in. Report §11.2: an example is read by its tokens, so a body with a
%% blank line in it follows a declared type. A regression test, written
%% after the code: the frames named `$Example1.docShown:5`, and an
%% expression with a blank line was read whole, the type in it; it does not
%% cover a source that changed since the build, whose frames name the case
%% without a line
doc_example_frames_test() ->
    Dir = tmp(),
    write(Dir, "src/frames.ern",
          "/// Divides.\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 0\n"
          "///\n"
          "/// let h = half(4);\n"
          "/// h + 1\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"
          "\n"
          "/// Twice.\n"
          "///\n"
          "/// ```ernest\n"
          "/// twice(1) / 0\n"
          "/// // => 0\n"
          "/// ```\n"
          "fn twice(n : Int) : Int = n * 2\n"
          "\n"
          "/// A pair.\n"
          "///\n"
          "/// ```ernest\n"
          "/// type Two = Two(first : Int, second : Int)\n"
          "///\n"
          "/// let two = {\n"
          "///     let a = Frames.one();\n"
          "///\n"
          "///     Two(first = a, second = 2)\n"
          "/// };\n"
          "/// two.second - two.first\n"
          "/// // => 1\n"
          "/// ```\n"
          "export fn pair() : Int = twice(1)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/frames.erc"])),
    ?assertEqual(<<"Frames.one example 1: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    Frames.one example 1:4\n"
                   "    Frames.one example 1:6\n"
                   "Frames.twice example 1: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    Frames.twice example 1:15\n"
                   "Frames.pair example 1: passed\n"
                   "3 cases, 2 failed\n">>,
                 captured()).

%% report §11.2: the module's own doc examples are named `module` and the
%% module's name, so where a module declares a type and a module of the
%% type's name stands beside it, each with an example, the type's case is
%% `Shapes.Circle example 1` and the module's
%% `module Shapes.Circle example 1`; and a frame of a module's own example
%% in a trace names its case so, `module Halves example 1:4`. A regression
%% test: both cases were named `Shapes.Circle example 1`, issue 17
module_example_named_module_test() ->
    Dir = tmp(),
    write(Dir, "src/shapes.ern",
          "/// A shape.\n"
          "///\n"
          "/// ```ernest\n"
          "/// 1 + 1\n"
          "/// // => 2\n"
          "/// ```\n"
          "export type Circle = Circle(radius : Int)\n"),
    write(Dir, "src/shapes/circle.ern",
          "//! The circle's own functions.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! 2 + 2\n"
          "//! // => 4\n"
          "//! ```\n"
          "\n"
          "/// The area, rounded down.\n"
          "export fn area(circle : Shapes.Circle) : Int =\n"
          "    3 * circle.radius * circle.radius\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build"])),
    Shapes = <<"Shapes\n"
               "Shapes.Circle example 1: passed\n"
               "Shapes.Circle\n"
               "module Shapes.Circle example 1: passed\n"
               "2 cases, 0 failed\n">>,
    ?assertEqual(Shapes, captured()),
    write(Dir, "faults/halves.ern",
          "//! Halves.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! fn split(n : Int) : Int = n / 0\n"
          "//!\n"
          "//! split(4)\n"
          "//! // => 2\n"
          "//! ```\n"
          "\n"
          "/// Half of `n`.\n"
          "export fn half(n : Int) : Int = n / 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/faults_build", Dir ++ "/faults"])),
    ?assertEqual(1, ern(["test", Dir ++ "/faults_build/halves.erc"])),
    ?assertEqual(<<Shapes/binary,
                   "module Halves example 1: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    module Halves example 1:4\n"
                   "    module Halves example 1:6\n"
                   "1 case, 1 failed\n">>,
                 captured()).

%% report §11.2, §11.4: a member's doc example is named by the member's
%% heading, its form with each operand written as its type as a caller
%% writes it, beside a function's by its qualified name, each in the order
%% the module writes them. Written with the rule
member_example_named_by_heading_test() ->
    Dir = tmp(),
    write(Dir, "src/geo.ern",
          "export type Box(a) = Box(List(a))\n"
          "\n"
          "/// Joins two boxes.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Geo.size(Geo.Box([1]) <> Geo.Box([2]))\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn Box.<>(Box(xs) : Box(a), Box(ys) : Box(a)) : Box(a) = Box(xs <> ys)\n"
          "\n"
          "/// The items.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Geo.size(Geo.Box([1, 2, 3]))\n"
          "/// // => 3\n"
          "/// ```\n"
          "export fn size(Box(xs) : Box(a)) : Int = List.size(xs)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build"])),
    ?assertEqual(<<"Geo\n"
                   "Geo.Box(a) <> Geo.Box(a) example 1: passed\n"
                   "Geo.size example 1: passed\n"
                   "2 cases, 0 failed\n">>,
                 captured()).

%% report §11.2: nothing a doc example leaves reaches the next, since each
%% runs as a program of its own: a process the first left holding an offer
%% has ended with its program, so the second's offer of the same service is
%% taken. A regression test, written after the code: the second example was
%% answered `Left(holder)`, the first's process; it does not cover a run
%% with `--config-dir`, whose connections the examples' launches share
doc_example_leaves_nothing_test() ->
    Dir = tmp(),
    write(Dir, "src/holds.ern",
          "/// Offers `squares` at a process that waits.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Holds.hold()\n"
          "/// // => Right(Unit)\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Holds.hold()\n"
          "/// // => Right(Unit)\n"
          "/// ```\n"
          "export fn hold() : Either(Process, Unit) =\n"
          "    Peer.offer(Peer.service(\"squares\"), spawn(fn() : Unit receiving Int = receive {\n"
          "        _ -> Unit\n"
          "    }))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/holds.erc"])),
    ?assertEqual(<<"Holds.hold example 1: passed\nHolds.hold example 2: passed\n"
                   "2 cases, 0 failed\n">>,
                 captured()).

%% report §11.2, §11.1: a doc example's module may name any module the
%% build root holds, as a module may, one its documented module does not
%% use among them, and the example's program initializes it: a parent's
%% example names its child, and the child's names its parent, which its
%% own code does not use, under `ern test` of each file and of the
%% directory; a module whose code uses the parent names it in its example,
%% as it could before. A regression test, written after the code: the
%% parent's and the child's examples failed with `unknown name`, the
%% example being checked against the documented module and those it uses
%% alone; it does not cover a run with `--config-dir`
doc_example_names_a_module_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern",
          "/// One.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.Child.twice(Top.one())\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"),
    write(Dir, "src/top/child.ern",
          "let said : Unit = Io.println(\"Child initialized\")\n"
          "\n"
          "/// Twice `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.Child.twice(Top.one())\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn twice(n : Int) : Int = n * 2\n"),
    write(Dir, "src/top/user.ern",
          "/// Three.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.User.three() - Top.one()\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn three() : Int = Top.one() + 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/top.erc"])),
    ?assertEqual(0, ern(["test", Dir ++ "/build/top/child.erc"])),
    ?assertEqual(<<"Child initialized\n"
                   "Top.one example 1: passed\n"
                   "1 case, 0 failed\n"
                   "Child initialized\n"
                   "Child initialized\n"
                   "Top.Child.twice example 1: passed\n"
                   "1 case, 0 failed\n">>,
                 captured()),
    ?assertEqual(0, ern(["test", Dir ++ "/build"])),
    ?assertMatch({_, _}, said_text(<<"Top\n"
                                     "Child initialized\n"
                                     "Top.one example 1: passed\n"
                                     "Top.Child\n"
                                     "Child initialized\n"
                                     "Child initialized\n"
                                     "Top.Child.twice example 1: passed\n"
                                     "Top.User\n"
                                     "Top.User.three example 1: passed\n">>)).

%% report §11.2, §11.1: a module a doc example names is found on the load
%% path as a module the documented one uses is: with the child under a
%% `--load-path` root alone and the parent alone in the directory, the
%% parent's example passes under `ern test` of the file and of the
%% directory, and without the root it fails with `unknown name`. A
%% regression test, written after the code: the example failed with
%% `unknown name` with the root given; it does not cover `--libs-dir`,
%% whose roots are the load path's as `--load-path`'s are
doc_example_names_a_module_on_the_load_path_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern",
          "/// One.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.Child.twice(Top.one())\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"),
    write(Dir, "lib/top/child.ern", "export fn twice(n : Int) : Int = n * 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/libs", Dir ++ "/lib"])),
    LoadPath = ["--load-path", Dir ++ "/libs"],
    ?assertEqual(0, ern(["test" | LoadPath] ++ [Dir ++ "/build/top.erc"])),
    ?assertEqual(0, ern(["test" | LoadPath] ++ [Dir ++ "/build"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/top.erc"])),
    ?assertEqual(<<"Top.one example 1: passed\n"
                   "1 case, 0 failed\n"
                   "Top\n"
                   "Top.one example 1: passed\n"
                   "1 case, 0 failed\n"
                   "Top.one example 1: failed: 4:1: [unknown-name] unknown name Top.Child.twice\n"
                   "1 case, 1 failed\n">>,
                 captured()).

%% report §11.2, §11.5: a qualified name in a doc example that no module of
%% the build root or the load path holds fails the example, naming the
%% module where its first segment is found nowhere and with `unknown name`
%% under a module found, and the next example runs. A regression test,
%% written after the code
doc_example_names_no_module_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern",
          "/// One.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Nowhere.thing()\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.Nowhere.thing()\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.one()\n"
          "/// // => 1\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/top.erc"])),
    ?assertEqual(<<"Top.one example 1: failed: 4:1: [unknown-module] no module Nowhere under the"
                   " source root or on the load path\n"
                   "Top.one example 2: failed: 8:1: [unknown-name] unknown name Top.Nowhere.thing\n"
                   "Top.one example 3: passed\n"
                   "3 cases, 2 failed\n">>,
                 captured()).

%% report §11.2, §4.1, §4.2: a private declaration's doc example, compiled
%% inside its module, may name a module as an exported declaration's may,
%% from the module's place, `Child` for `Top.Child`, and its program
%% initializes it; one that names a module that uses the documented module
%% fails as a cycle, since the example's module is the documented one. A
%% regression test, written after the code: the first example failed with
%% `unknown name`; it does not cover a cycle through a module between the
%% two
private_doc_example_names_a_module_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern",
          "/// Three.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Child.twice(three())\n"
          "/// // => 6\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// User.four()\n"
          "/// ```\n"
          "fn three() : Int = 3\n"
          "\n"
          "export fn one() : Int = 1\n"),
    write(Dir, "src/top/child.ern",
          "let said : Unit = Io.println(\"Child initialized\")\n"
          "\n"
          "export fn twice(n : Int) : Int = n * 2\n"),
    write(Dir, "src/top/user.ern", "export fn four() : Int = Top.one() + 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/top.erc"])),
    ?assertEqual(<<"Child initialized\n"
                   "Top.three example 1: passed\n"
                   "Top.three example 2: failed: module cycle: Top, Top.User\n"
                   "2 cases, 1 failed\n">>,
                 captured()).

%% report §11.2, §4.2: an example in a module of its own has the `use`s it
%% writes and none of the module's: the module's own example and an
%% exported declaration's, each a `use` paragraph with a declaration after
%% it, pass, and an exported declaration's that names the module's `use`d
%% short name without a `use` of its own fails as a module found nowhere.
%% Written after the code
doc_example_writes_use_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/deep/box.ern", "export fn wrap(n : Int) : Int = n + 1\n"),
    write(Dir, "src/main.ern",
          "//! Wraps.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! use Lib.Deep.Box\n"
          "//!\n"
          "//! fn two() : Int = 2\n"
          "//!\n"
          "//! Box.wrap(two())\n"
          "//! // => 3\n"
          "//! ```\n"
          "\n"
          "use Lib.Deep.Box\n"
          "\n"
          "/// Wraps `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// use Lib.Deep.Box\n"
          "///\n"
          "/// fn one() : Int = 1\n"
          "///\n"
          "/// Box.wrap(Main.wrapped(one()))\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Box.wrap(1)\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn wrapped(n : Int) : Int = Box.wrap(n)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"module Main example 1: passed\n"
                   "Main.wrapped example 1: passed\n"
                   "Main.wrapped example 2: failed: 26:1: [unknown-module] no module Box under"
                   " the source root or on the load path; write `use Lib.Deep.Box`, and"
                   " `Box` then names it\n"
                   "3 cases, 1 failed\n">>,
                 captured()).

%% report §11.2, §4.2, §11.5: an example compiled inside its module has
%% the module's `use`s, so a private declaration's example names the
%% module's `use`d short name and passes; and a `use` it writes before its
%% expression, with a blank line after it or none, is refused as a `use`
%% after a declaration is, its case's line giving the message ``a `use`
%% stands in no example of a private declaration`` and the help ``an
%% example of a private declaration has its module's `use`s``. A
%% regression test, written after the code: the case's line gave no help;
%% and written with the message, which was the parser's, ``the name `use`
%% cannot follow an expression``, false of a `use` that begins the example
private_doc_example_has_module_uses_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/deep/box.ern", "export fn wrap(n : Int) : Int = n + 1\n"),
    write(Dir, "src/main.ern",
          "use Lib.Deep.Box\n"
          "\n"
          "/// Wraps `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Box.wrap(wrapped(1))\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// use Lib.Deep.Box\n"
          "///\n"
          "/// Box.wrap(1)\n"
          "/// // => 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// use Lib.Deep.Box\n"
          "/// Box.wrap(1)\n"
          "/// // => 2\n"
          "/// ```\n"
          "fn wrapped(n : Int) : Int = Box.wrap(n)\n"
          "\n"
          "export fn twice(n : Int) : Int = wrapped(wrapped(n))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"Main.wrapped example 1: passed\n"
                   "Main.wrapped example 2: failed: 11:1: [unexpected-token] a `use` stands in"
                   " no example of a private declaration; an example of a private declaration"
                   " has its module's `use`s\n"
                   "Main.wrapped example 3: failed: 18:1: [unexpected-token] a `use` stands in"
                   " no example of a private declaration; an example of a private declaration"
                   " has its module's `use`s\n"
                   "3 cases, 2 failed\n">>,
                 captured()).

%% report §11.2: a trace names a frame of an example's own code by its case
%% and the line of the module's source, where a `use` paragraph stands
%% before the example's declarations as where none does. Written after the
%% code
doc_example_use_frames_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/deep/box.ern", "export fn wrap(n : Int) : Int = n + 1\n"),
    write(Dir, "src/main.ern",
          "/// Divides.\n"
          "///\n"
          "/// ```ernest\n"
          "/// use Lib.Deep.Box\n"
          "///\n"
          "/// fn half(n : Int) : Int = Box.wrap(n) / 0\n"
          "///\n"
          "/// let h = half(4);\n"
          "/// h + 1\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"Main.one example 1: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    Main.one example 1:6\n"
                   "    Main.one example 1:8\n"
                   "1 case, 1 failed\n">>,
                 captured()).

%% report §11.2: an example is read by its tokens, its `use`s and
%% declarations followed by its body, with no line break deciding: a body
%% on the line after a declaration and on the declaration's own line pass,
%% and so does one that begins with a `fn` or a `let` that a `;` ends; a
%% `(` or a `-` after a declaration continues it, so those examples have no
%% body and are refused where they end, as is one of a declaration alone,
%% with the help that says where the body goes; a `;` after a type
%% declaration begins the body, which the block refuses at the `;`, naming
%% nothing the example does not write. Written before the code, which
%% parted an example at its blank lines
doc_example_read_by_tokens_test() ->
    Dir = tmp(),
    write(Dir, "src/seam.ern",
          "/// Three.\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn double(x : Int) : Int = x * 2\n"
          "/// double(Seam.f())\n"
          "/// // => 6\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn double(x : Int) : Int = x * 2 double(Seam.f())\n"
          "/// // => 6\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn double(x : Int) : Int = x * 2;\n"
          "/// (double(Seam.f()))\n"
          "/// // => 6\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let a = Seam.f();\n"
          "/// -a\n"
          "/// // => -3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn double(x : Int) : Int = x * 2\n"
          "/// (double(Seam.f()))\n"
          "/// // => 6\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let a = Seam.f()\n"
          "/// -a\n"
          "/// // => -3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// type Box = Box(Int)\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// type T = A;\n"
          "/// 1\n"
          "/// // => 1\n"
          "/// ```\n"
          "export fn f() : Int = 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/seam.erc"])),
    ?assertEqual(<<"Seam.f example 1: passed\n"
                   "Seam.f example 2: passed\n"
                   "Seam.f example 3: passed\n"
                   "Seam.f example 4: passed\n"
                   "Seam.f example 5: failed: 28:19: [missing-block-value] an example ends with"
                   " an expression, not a declaration; write the body after the declarations,"
                   " and end a `fn` or a `let` before it with `;`\n"
                   "Seam.f example 6: failed: 34:3: [missing-block-value] an example ends with"
                   " an expression, not a declaration; write the body after the declarations,"
                   " and end a `fn` or a `let` before it with `;`\n"
                   "Seam.f example 7: failed: 39:20: [missing-block-value] an example ends with"
                   " an expression, not a declaration; write the body after the declarations,"
                   " and end a `fn` or a `let` before it with `;`\n"
                   "Seam.f example 8: failed: 43:11: [unexpected-token] expected an expression"
                   " instead of `;`\n"
                   "8 cases, 4 failed\n">>,
                 captured()).

%% report §11.2, §11.5: the case's line writes a diagnostic's help after
%% the message and `; `, a checker's and a parser's alike; report §4.8: a
%% `receive` in the example's body, whose message type is not determined,
%% names no function, and has the annotation's help, while one in a `fn`
%% the example declares names that `fn`. Written before the code, which
%% wrote only a `use`'s help and the one that qualifies a name the module
%% exports, and named the function the example is compiled into
doc_example_line_writes_help_test() ->
    Dir = tmp(),
    write(Dir, "src/paint.ern",
          "/// ```ernest\n"
          "/// type Color = Red | Green\n"
          "/// red\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let x = 1\n"
          "/// x = 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// let m = receive { x -> x };\n"
          "/// m.field\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn get() = { let m = receive { x -> x }; m.field }\n"
          "/// get()\n"
          "/// ```\n"
          "export fn f() : Int = 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/paint.erc"])),
    ?assertEqual(<<"Paint.f example 1: failed: 3:1: [unknown-name] unknown name red; the"
                   " constructor is `Red`\n"
                   "Paint.f example 2: failed: 8:3: [unexpected-token] expected `;` or the end of"
                   " input instead of `=`; there is no assignment: `let` binds a name, and"
                   " equality is written `==`\n"
                   "Paint.f example 3: failed: 13:3: [undetermined-type] the type whose field"
                   " field is read is not determined; annotate the local, `let m : ... = ...`, or"
                   " match the message with a constructor's pattern\n"
                   "Paint.f example 4: failed: 17:44: [undetermined-type] the type whose field"
                   " field is read is not determined in get; give get its mailbox type,"
                   " `receiving ...`, or match the message with a constructor's pattern\n"
                   "4 cases, 4 failed\n">>,
                 captured()).

%% report §11.5, §5.2, §5.4: a call given an argument, whose callee is a
%% call that answers Unit, has the help that says statements are separated
%% by `;`, which the case's line writes (§11.2): a parenthesized expression
%% on the line after a statement whose `;` is left out calls the
%% statement's value
doc_example_unit_callee_test() ->
    Dir = tmp(),
    write(Dir, "src/c.ern",
          "/// ```ernest\n"
          "/// fn greet() : Unit = Io.println(\"hi\")\n"
          "/// (greet());\n"
          "/// C.three()\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Io.println(\"a\")\n"
          "/// (1 + 2) * 3\n"
          "/// // => 9\n"
          "/// ```\n"
          "export fn three() : Int = 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/c.erc"])),
    ?assertEqual(<<"C.three example 1: failed: 2:21: [not-a-function] the callee is not a function;"
                   " it has type Unit; statements are separated by `;`\n"
                   "C.three example 2: failed: 9:1: [not-a-function] the callee is not a function;"
                   " it has type Unit; statements are separated by `;`\n"
                   "2 cases, 2 failed\n">>,
                 captured()).

%% report §11.2, §11.5: a diagnostic stands in the example's own lines,
%% which hold no `}` of the function the example is compiled into, so a
%% body unfinished where the example ends is refused at the end of input,
%% on the example's last line past its end, whether a `// =>` line follows
%% or not; and the refusal after a statement names the end of input where
%% a block's names its `}`. Written before the code, which refused it at
%% that function's `}`, on the line after the example's
doc_example_unfinished_body_test() ->
    Dir = tmp(),
    write(Dir, "src/ends.ern",
          "/// ```ernest\n"
          "/// 1 +\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Ends.three(\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// 1 +\n"
          "/// // => 1\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Ends.three(\n"
          "/// // => 3\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// 1 }\n"
          "/// ```\n"
          "export fn three() : Int = 3\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/ends.erc"])),
    ?assertEqual(<<"Ends.three example 1: failed: 2:4: [unexpected-token] expected an expression"
                   " instead of the end of input\n"
                   "Ends.three example 2: failed: 6:12: [unexpected-token] expected an expression"
                   " instead of the end of input\n"
                   "Ends.three example 3: failed: 10:4: [unexpected-token] expected an expression"
                   " instead of the end of input\n"
                   "Ends.three example 4: failed: 15:12: [unexpected-token] expected an"
                   " expression instead of the end of input\n"
                   "Ends.three example 5: failed: 20:3: [unexpected-token] expected `;` or the"
                   " end of input instead of `}`\n"
                   "5 cases, 5 failed\n">>,
                 captured()).

%% report §11.2, §11.5: a `use` that an example in a module of its own
%% writes after its first declaration, or in its body, is refused with the
%% help ``a `use` stands before its module's first declaration``, which
%% its case's line writes after the message, in the module's own example
%% as in an exported declaration's; one inside its module is refused as
%% ``a `use` stands in no example of a private declaration``, with the
%% help ``an example of a private declaration has its module's `use`s``.
%% And an example that begins with a `use` and has no blank line
%% before its body passes. A regression test, written after the code: the
%% case's line of an example in a module of its own gave no help; and,
%% written with the message of a `use` inside its module, which was the
%% parser's, ``the type name `Lib` cannot follow an expression``
doc_example_use_has_its_help_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/deep/box.ern", "export fn wrap(n : Int) : Int = n + 1\n"),
    write(Dir, "src/main.ern",
          "//! Wraps.\n"
          "//!\n"
          "//! ```ernest\n"
          "//! fn two() : Int = 2\n"
          "//! use Lib.Deep.Box\n"
          "//! Box.wrap(two())\n"
          "//! // => 3\n"
          "//! ```\n"
          "\n"
          "/// Wraps `n`.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Main.wrapped(1);\n"
          "/// use Lib.Deep.Box\n"
          "/// Box.wrap(1)\n"
          "/// // => 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// use Lib.Deep.Box\n"
          "/// let one = 1\n"
          "/// Box.wrap(Main.wrapped(one))\n"
          "/// // => 3\n"
          "/// ```\n"
          "export fn wrapped(n : Int) : Int = n + 1\n"
          "\n"
          "/// Twice.\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn one() : Int = 1\n"
          "/// use Lib.Deep.Box\n"
          "/// Box.wrap(twice(one()))\n"
          "/// // => 3\n"
          "/// ```\n"
          "fn twice(n : Int) : Int = n * 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"module Main example 1: failed: 5:5: [unexpected-token] the type name `Lib`"
                   " cannot follow an expression; a `use` stands before its module's first"
                   " declaration\n"
                   "Main.wrapped example 1: failed: 14:5: [unexpected-token] the type name `Lib`"
                   " cannot follow an expression; a `use` stands before its module's first"
                   " declaration\n"
                   "Main.wrapped example 2: passed\n"
                   "Main.twice example 1: failed: 31:5: [unexpected-token] a `use` stands in no"
                   " example of a private declaration; an example of a private declaration has"
                   " its module's `use`s\n"
                   "4 cases, 3 failed\n">>,
                 captured()).

%% report §11.2, §2.2: an `ernest` fence that opens on its doc block's
%% last line holds an empty example, which fails as one that ends with no
%% expression, its line written without a place, since no line of the
%% source holds it. Written with the fix: the case's place was looked for
%% past the block's last line, and `ern test` ended with status 70
doc_example_fence_on_last_line_test() ->
    Dir = tmp(),
    write(Dir, "src/open.ern", "/// One.\n///\n/// ```ernest\nexport fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({1, <<"Open.one example 1: failed: [missing-block-value] an example ends with an"
                       " expression, not a declaration; write the body after the declarations,"
                       " and end a `fn` or a `let` before it with `;`\n"
                       "1 case, 1 failed\n">>},
                 said(["test", Dir ++ "/build/open.erc"])).

%% report §11.2, Appendix E.21: a diagnostic on the line where an
%% example's body begins after a declaration names that line and the
%% column the example's own line has, and a trace's frames there name the
%% line, in a module of its own and inside the module alike. Written
%% before the code, which put the head of the example's function on a line
%% of its own
doc_example_seam_line_test() ->
    Dir = tmp(),
    write(Dir, "src/frames.ern",
          "/// Halves.\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 2 half(1) + \"a\"\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 0 half(4)\n"
          "/// // => 2\n"
          "/// ```\n"
          "export fn one() : Int = 1\n"
          "\n"
          "/// Twice.\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 2 twice(1) + \"a\"\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// fn half(n : Int) : Int = n / 0 half(twice(4))\n"
          "/// // => 2\n"
          "/// ```\n"
          "fn twice(n : Int) : Int = n * 2\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern(["test", Dir ++ "/build/frames.erc"])),
    ?assertEqual(<<"Frames.one example 1: failed: 4:42: [type-mismatch] both operands of `+` must"
                   " have the same type: expected Int, found String\n"
                   "Frames.one example 2: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    Frames.one example 2:8\n"
                   "    Frames.one example 2:8\n"
                   "Frames.twice example 1: failed: 16:43: [type-mismatch] both operands of `+`"
                   " must have the same type: expected Int, found String\n"
                   "Frames.twice example 2: faulted: division by zero\n"
                   "    erlang:'div'/2\n"
                   "    Frames.twice example 2:20\n"
                   "    Frames.twice example 2:20\n"
                   "4 cases, 4 failed\n">>,
                 captured()).

%% report §11.2: a module's doc examples are checked in one environment,
%% seeded once with the interfaces of the modules it uses and once more
%% with its own, each example adding only those of the modules it names
%% beyond them: over two examples of an exported function, one naming a
%% module the documented one does not use, and one of a private function,
%% each interface is seeded once. A regression test, seen to fail without
%% the mend: each example seeded the interfaces of the whole reach again,
%% so the work grew with the examples times the reach.
examples_seeded_once_test() ->
    Dir = tmp(),
    write(Dir, "src/base.ern", "export fn one() : Int = 1\n"),
    write(Dir, "src/other.ern", "export fn three() : Int = 3\n"),
    write(Dir, "src/top.ern",
          "/// Two.\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.two()\n"
          "/// // => 2\n"
          "/// ```\n"
          "///\n"
          "/// ```ernest\n"
          "/// Top.two() + Other.three()\n"
          "/// // => 5\n"
          "/// ```\n"
          "export fn two() : Int = one() + Base.one()\n"
          "\n"
          "/// One.\n"
          "///\n"
          "/// ```ernest\n"
          "/// one() + Base.one()\n"
          "/// // => 2\n"
          "/// ```\n"
          "fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Seeded = {ern_typecheck, seeded, 2},
    Collector = spawn_link(fun() -> seeded_namespaces([]) end),
    1 = erlang:trace_pattern(Seeded, [{['$1', '_'], [], [{message, '$1'}]}], [local]),
    1 = erlang:trace(self(), true, [call, arity, {tracer, Collector}]),
    try
        ?assertEqual(0, ern(["test", Dir ++ "/build/top.erc"]))
    after
        erlang:trace(self(), false, [call]),
        erlang:trace_pattern(Seeded, false, [local])
    end,
    Delivered = erlang:trace_delivered(self()),
    receive {trace_delivered, _, Delivered} -> ok end,
    Collector ! {namespaces, self()},
    ?assertEqual([['Base'], ['Other'], ['Top']],
                 receive {namespaces, Namespaces} -> lists:sort(Namespaces) end).

%% The namespaces of the interfaces each traced call of seeded/2 was given.
seeded_namespaces(Acc) ->
    receive
        {trace, _, call, {ern_typecheck, seeded, 2}, Interfaces} ->
            seeded_namespaces([Namespace || #interface{namespace = Namespace} <- Interfaces]
                              ++ Acc);
        {namespaces, Pid} ->
            Pid ! {namespaces, Acc}
    end.

%% report Appendix E.24, §4.9: `Test.equal` passes where the actual value
%% equals the expected one and otherwise fails naming both as `Io.show`
%% writes them, the expected first, at a type the program declares and
%% through a function that names `a.show` alike. Written with the function
test_equal_test() ->
    Dir = tmp(),
    File = write(Dir, "equals.ern",
                 "type Point = Point(x : Int, y : Int)\n"
                 "fn same(value : a) : Test.Result needs a.show = Test.equal(value, value)\n"
                 "let sums = Test.Case(name = \"sums\", run = fn() = Test.equal(1 + 1, 3))\n"
                 "let points = Test.Case(name = \"points\", run = fn() =\n"
                 "    Test.equal(Point(x = 1, y = 2), Point(x = 1, y = 3)))\n"
                 "let itself = Test.Case(name = \"itself\", run = fn() = same([Some(1)]))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern(["test", filename:join(Dir, "equals.erc")])),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"sums: failed: expected 3, got 2\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"points: failed: expected "
                                                "Equals.Point(x = 1, y = 3), "
                                                "got Equals.Point(x = 1, y = 2), "
                                                "differing at character 25\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"itself: passed\n">>)).

%% report Appendix E.24, §11.2: `Test.faults` passes where the call faults
%% with the cause given, and otherwise fails naming what came instead,
%% another cause, a return or the reason; where another fault came, the
%% case's line carries that fault's trace beneath it, its frame the
%% call's, and no other case's does; `ern test` reports no fault of a
%% process `Test.faults` started, and a fault outside it, of a worker a
%% test spawned, on standard error as before, naming the case, its trace
%% beneath it. A
%% regression test, written after the code, the trace beneath the line
%% written with it; the faults a `Test.faults` run's own spawns meet are
%% the worker's case, their sites the program's
test_faults_test() ->
    Dir = tmp(),
    File = write(Dir, "faults.ern",
                 "type Ended = Ended(Down)\n"
                 "let divides = Test.Case(name = \"divides\", run = fn() =\n"
                 "    Test.faults(fn() = 1 / 0, \"division by zero\"))\n"
                 "let wrong = Test.Case(name = \"wrong\", run = fn() =\n"
                 "    Test.faults(fn() = 1.0 / 0.0, \"division by zero\"))\n"
                 "let returns = Test.Case(name = \"returns\", run = fn() =\n"
                 "    Test.faults(fn() = 1 + 1, \"division by zero\"))\n"
                 "let killed = Test.Case(name = \"killed\", run = fn() =\n"
                 "    Test.faults(fn() = kill(Process.fromAddress(self())), \"division by"
                 " zero\"))\n"
                 "let worker = Test.Case(name = \"worker\", run = fn() = {\n"
                 "    let _ = spawnMonitored(fn() = Io.println(Int.toString(1 / 0)), Ended);\n"
                 "    receive { Ended(_) -> Test.Passed }\n"
                 "})\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "faults.erc")]),
    ?assertEqual(1, Status),
    Output = captured(),
    ?assertEqual(<<"divides: passed\n"
                   "wrong: failed: expected the fault division by zero,"
                   " got the fault float arithmetic error\n"
                   "returns: failed: expected the fault division by zero, got a return\n"
                   "killed: failed: expected the fault division by zero, got Killed\n"
                   "worker: passed\n"
                   "5 cases, 3 failed\n">>,
                 untraced(Output)),
    ?assertMatch([<<"divides: passed">>,
                  <<"wrong: failed: ", _/binary>>,
                  <<"    Faults.wrong:5", _/binary>> | _],
                 binary:split(Output, <<"\n">>, [global])),
    ?assertMatch([<<"returns: ", _/binary>>, <<"killed: ", _/binary>>,
                  <<"worker: passed">>, <<"5 cases, 3 failed">>, <<>>],
                 lists:dropwhile(fun(Line) -> not is_returns(Line) end,
                                 binary:split(Output, <<"\n">>, [global]))),
    %% report §11.2: a spawned process's line names the process and its site
    ?assertEqual(<<"the process <process.N> of Faults.worker:11 faulted: division by zero,"
                   " started by the case \"worker\"\n">>,
                 ern_helpers:unnumbered(untraced(Errors))),
    ?assertMatch([<<"the process <process.N> of Faults.worker:11 faulted: division by zero,"
                    " started by the case \"worker\"">>,
                  <<"    ", _/binary>> | _],
                 binary:split(ern_helpers:unnumbered(Errors), <<"\n">>, [global])),
    ?assertEqual(nomatch, binary:match(unicode:characters_to_binary(Errors), <<"Test.faults">>)).

%% report Appendix E.24, E.21, §6.9, §8.6: where the caller of `Test.faults`
%% ends before the call's process, here faulted by the deadlock its wait
%% makes, the call's process is killed and the process that judged it ends,
%% so that the next test finds each process `Test.faults` started ending:
%% the call's at the site where `Test.faults` calls `Process.run`, and the
%% judge's at `Process.run`'s own. The second test monitors each it finds
%% and waits for their ends, which a process left waiting would turn into
%% that test's own deadlock. A regression test, written after the code: both
%% processes outlived the caller. It does not cover a caller the interrupt
%% ends in the shell.
test_faults_caller_ends_first_test() ->
    Dir = tmp(),
    File = write(Dir, "outlived.ern",
                 "type Ended = Ended(Down)\n"
                 "type Waits = Waits\n"
                 "fn waitsForever() : Unit receiving Waits = receive { Waits -> Unit }\n"
                 "let first = Test.Case(name = \"first\", run = fn() =\n"
                 "    Test.faults(waitsForever, \"division by zero\"))\n"
                 "let second = Test.Case(name = \"second\", run = fn() = {\n"
                 "    let started = List.filter(Process.live(), fn(process) =\n"
                 "        match Process.status(process) {\n"
                 "            Some(status) -> String.startsWith(status.site, \"Test.faults\")"
                 " || String.startsWith(status.site, \"Process.run\")\n"
                 "          | None -> false\n"
                 "        });\n"
                 "    List.forEach(started, fn(process) = monitor(process, Ended));\n"
                 "    ended(List.size(started))\n"
                 "})\n"
                 "fn ended(count : Int) : Test.Result receiving Ended =\n"
                 "    if count == 0 then Test.Passed\n"
                 "    else receive { Ended(_) -> ended(count - 1) }\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {_Errors, Status} = standard_error_of(["test", filename:join(Dir, "outlived.erc")]),
    ?assertEqual(1, Status),
    ?assertEqual(<<"first: faulted: deadlock\nsecond: passed\n2 cases, 1 failed\n">>,
                 untraced(captured())).

%% report Appendix E.24, §6.9: "Once `ends` has answered `Passed`, a
%% message the caller sends to a watcher arrives after the watcher's
%% `Down` of that end": a server that monitors a worker the test kills has
%% the worker's `Down` when the test next calls it, in each of 300 rounds,
%% every one of which missed without the wait. Written with the code; a
%% `Down` from another node is not covered
test_ends_orders_a_down_before_the_next_call_test() ->
    Dir = tmp(),
    File = write(Dir, "order.ern",
                 [
                 "type CounterMsg = Count(Reply(Int)) | Ended(Down)\n"
                 "\n"
                 "type Work = Work\n"
                 "\n"
                 "fn counting(count : Int) : Unit receiving CounterMsg =\n"
                 "    receive {\n"
                 "        Count(reply) -> {\n"
                 "            answer(reply, count);\n"
                 "            counting(count)\n"
                 "        }\n"
                 "      | Ended(_) ->\n"
                 "            counting(count + 1)\n"
                 "    }\n"
                 "\n"
                 "fn working() : Unit receiving Work =\n"
                 "    receive {\n"
                 "        Work -> Unit\n"
                 "    }\n"
                 "\n"
                 "// A server's count of the `Down`s it has, asked once `ends` has answered.\n"
                 "fn round() : Bool = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let server = spawn(fn() = {\n"
                 "        monitor(worker, Ended);\n"
                 "        counting(0)\n"
                 "    });\n"
                 "    let _ = Address.call(server, Count, 1000);\n"
                 "    kill(worker);\n"
                 "    let ended = Test.ends(worker, 5000);\n"
                 "    let seen = Address.call(server, Count, 1000) == Some(1);\n"
                 "    kill(Process.fromAddress(server));\n"
                 "    ended == Test.Passed && seen\n"
                 "}\n"
                 "\n"
                 "fn missed(left : Int, misses : Int) : Int =\n"
                 "    if left == 0 then misses else missed(left - 1, if round() then misses else "
                 "misses + 1)\n"
                 "\n"
                 "let order = Test.Case(name = \"order\", run = fn() = Test.equal(missed(300, 0), "
                 "0))\n"
                 ]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "order.erc")]),
    ?assertEqual({0, ""}, {Status, Errors}),
    ?assertEqual(<<"order: passed\n1 case, 0 failed\n">>, captured()).

%% report Appendix E.24, §6.9: `Test.ends` answers `Failed("the process did
%% not end")` where the milliseconds pass before the process ends, and
%% `Failed("a Down was not placed")` where they pass before a watcher's
%% slow wrap gives its `Down`; `Failed("a process of another node")` and
%% `Failed("the caller's own process")` at once (texts); at 0 milliseconds
%% or less as once they had passed (zero); a `Down` whose watcher ended
%% first is dropped (dropped), and so is one whose watcher restarted first
%% (restarted); one whose wrap faulted is placed as the fault, the
%% watcher's next call answered `None` (faulted); the `Down` of a monitor
%% made once the process had ended, which gives `Unknown`, is not waited
%% for, its wrap sleeping (late); and a
%% restart of the process is not an end (restart). Written with the code
test_ends_answers_test() ->
    Dir = tmp(),
    File = write(Dir, "ends.ern",
                 [
                 "type CounterMsg = Count(Reply(Int)) | Ended(Down) | Fail\n"
                 "\n"
                 "type Work = Work\n"
                 "\n"
                 "type Server = Boom\n"
                 "\n"
                 "foreign fn far() : Process =\n"
                 "    \"ern_helpers:far_process/0\"\n"
                 "\n"
                 "fn counting(count : Int) : Unit receiving CounterMsg =\n"
                 "    receive {\n"
                 "        Count(reply) -> {\n"
                 "            answer(reply, count);\n"
                 "            counting(count)\n"
                 "        }\n"
                 "      | Ended(_) ->\n"
                 "            counting(count + 1)\n"
                 "      | Fail ->\n"
                 "            fault(\"boom\")\n"
                 "    }\n"
                 "\n"
                 "fn working() : Unit receiving Work =\n"
                 "    receive {\n"
                 "        Work -> Unit\n"
                 "    }\n"
                 "\n"
                 "fn serve() : Unit receiving Server =\n"
                 "    receive {\n"
                 "        Boom -> fault(\"boom\")\n"
                 "    }\n"
                 "\n"
                 "// A watcher of `worker` whose wrap sleeps before it gives the `Down`.\n"
                 "fn watching(worker : Process) : Unit receiving CounterMsg = {\n"
                 "    monitor(worker, fn(down) = {\n"
                 "        Clock.sleep(60000);\n"
                 "        Ended(down)\n"
                 "    });\n"
                 "    counting(0)\n"
                 "}\n"
                 "\n"
                 "fn slowWatcher(worker : Process) : Address(CounterMsg) =\n"
                 "    spawn(fn() = watching(worker))\n"
                 "\n"
                 "let texts = Test.Case(name = \"texts\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let unended = Test.ends(worker, 100);\n"
                 "    let watcher = slowWatcher(worker);\n"
                 "    let _ = Address.call(watcher, Count, 1000);\n"
                 "    kill(worker);\n"
                 "    let unplaced = Test.ends(worker, 100);\n"
                 "    Test.equal(#(unended, unplaced, Test.ends(far(), 1000), "
                 "Test.ends(Process.current(), 1000)),\n"
                 "               #(Test.Failed(\"the process did not end\"),\n"
                 "                 Test.Failed(\"a Down was not placed\"),\n"
                 "                 Test.Failed(\"a process of another node\"),\n"
                 "                 Test.Failed(\"the caller's own process\")))\n"
                 "})\n"
                 "\n"
                 "let zero = Test.Case(name = \"zero\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let began = Clock.monotonic();\n"
                 "    let unended = Test.ends(worker, 0);\n"
                 "    let answered = Clock.monotonic() - began < 30000;\n"
                 "    kill(worker);\n"
                 "    let settled = Test.ends(worker, 5000);\n"
                 "    Test.equal(#(unended, answered, settled, Test.ends(worker, 0), "
                 "Test.ends(worker, -5)),\n"
                 "               #(Test.Failed(\"the process did not end\"),\n"
                 "                 true,\n"
                 "                 Test.Passed,\n"
                 "                 Test.Passed,\n"
                 "                 Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let dropped = Test.Case(name = \"dropped\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let watcher = slowWatcher(worker);\n"
                 "    let _ = Address.call(watcher, Count, 1000);\n"
                 "    kill(worker);\n"
                 "    let unplaced = Test.ends(worker, 100);\n"
                 "    kill(Process.fromAddress(watcher));\n"
                 "    Test.equal(#(unplaced, Test.ends(worker, 5000)),\n"
                 "               #(Test.Failed(\"a Down was not placed\"), Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let restarted = Test.Case(name = \"restarted\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let watcher =\n"
                 "        spawn(restarting(RestartLimit(restarts = 3, within = 5000), fn() = "
                 "watching(worker)));\n"
                 "    let _ = Address.call(watcher, Count, 1000);\n"
                 "    kill(worker);\n"
                 "    let unplaced = Test.ends(worker, 100);\n"
                 "    send(watcher, Fail);\n"
                 "    Test.equal(#(unplaced, Test.ends(worker, 5000)),\n"
                 "               #(Test.Failed(\"a Down was not placed\"), Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let faulted = Test.Case(name = \"faulted\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let watcher = spawn(fn() = {\n"
                 "        monitor(worker, fn(down) = {\n"
                 "            let zero = List.size([]);\n"
                 "            let _ = 1 / zero;\n"
                 "            Ended(down)\n"
                 "        });\n"
                 "        counting(0)\n"
                 "    });\n"
                 "    let _ = Address.call(watcher, Count, 1000);\n"
                 "    kill(worker);\n"
                 "    let ended = Test.ends(worker, 5000);\n"
                 "    Test.equal(#(ended, Address.call(watcher, Count, 1000)), #(Test.Passed, "
                 "None))\n"
                 "})\n"
                 "\n"
                 "let late = Test.Case(name = \"late\", run = fn() = {\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    kill(worker);\n"
                 "    let settled = Test.ends(worker, 5000);\n"
                 "    let watcher = slowWatcher(worker);\n"
                 "    let _ = Address.call(watcher, Count, 1000);\n"
                 "    Test.equal(#(settled, Test.ends(worker, 5000)), #(Test.Passed, "
                 "Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let restart = Test.Case(name = \"restart\", run = fn() = {\n"
                 "    let server = spawn(restarting(RestartLimit(restarts = 3, within = 5000), "
                 "serve));\n"
                 "    send(server, Boom);\n"
                 "    Test.equal(Test.ends(Process.fromAddress(server), 200), Test.Failed(\"the "
                 "process did not end\"))\n"
                 "})\n"
                 ]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "ends.erc")]),
    ?assertEqual(0, Status),
    ?assertEqual(<<"texts: passed\nzero: passed\ndropped: passed\nrestarted: passed\n"
                   "faulted: passed\nlate: passed\nrestart: passed\n7 cases, 0 failed\n">>,
                 captured()),
    Started = [<<"the process <process.N> of Ends.restarted:87 faulted, restarted: boom,"
                 " started by the case \"restarted\"">>,
               <<"the process <process.N> of Ends.faulted:98 faulted: division by zero,"
                 " started by the case \"faulted\"">>,
               <<"the process <process.N> of Ends.restart:122 faulted, restarted: boom,"
                 " started by the case \"restart\"">>],
    Lines = binary:split(ern_helpers:unnumbered(Errors), <<"\n">>, [global]),
    ?assertMatch([_, _, _], [Line || Line <- Lines, lists:member(Line, Started)]).

%% report Appendix E.24: before it asks `check`, `Test.reaches` answers
%% `Failed("the caller's own process")` where one of the processes is the
%% caller's, whatever comes after it, and otherwise `Failed("a process has
%% no status")` where one has none, one that has ended and one of another
%% node (own, noStatus); it answers that at once where one ends during the
%% wait (during), and `Failed("got ss")` once the milliseconds pass with no
%% ask passing, the statuses written as `Io.show` writes them (timeOver);
%% at 0 milliseconds or less, and given no processes whatever the
%% milliseconds, it answers at the call, `check` asked once (zero,
%% zeroFails, empty). Written with the code
test_reaches_answers_test() ->
    Dir = tmp(),
    File = write(Dir, "texts.ern",
                 [
                 "type Poke = Poke | Stop\n"
                 "\n"
                 "type Counted = Ask(Reply(Int)) | Asked(Reply(Int))\n"
                 "\n"
                 "foreign fn far() : Process =\n"
                 "    \"ern_helpers:far_process/0\"\n"
                 "\n"
                 "fn counting(count : Int) : Unit receiving Counted =\n"
                 "    receive {\n"
                 "        Ask(reply) -> {\n"
                 "            answer(reply, count + 1);\n"
                 "            counting(count + 1)\n"
                 "        }\n"
                 "      | Asked(reply) -> {\n"
                 "            answer(reply, count);\n"
                 "            counting(count)\n"
                 "        }\n"
                 "    }\n"
                 "\n"
                 "fn asks(counter : Address(Counted)) : Int =\n"
                 "    Option.withDefault(Address.call(counter, Asked, 1000), 0)\n"
                 "\n"
                 "fn stopped() : Unit receiving Poke =\n"
                 "    receive {\n"
                 "        Stop -> Unit\n"
                 "    }\n"
                 "\n"
                 "fn ended() : Process = {\n"
                 "    let gone = Process.fromAddress(spawn(fn() = Unit));\n"
                 "    let _ = Test.ends(gone, 5000);\n"
                 "    gone\n"
                 "}\n"
                 "\n"
                 "let own =\n"
                 "    Test.Case(name = \"own\",\n"
                 "              run = fn() =\n"
                 "                  Test.equal(#(Test.reaches([Process.current()], fn(_) = true, "
                 "1000),\n"
                 "                               Test.reaches([ended(), Process.current()], fn(_) "
                 "= true, 1000)),\n"
                 "                             #(Test.Failed(\"the caller's own process\"),\n"
                 "                               Test.Failed(\"the caller's own process\"))))\n"
                 "\n"
                 "let noStatus =\n"
                 "    Test.Case(name = \"noStatus\",\n"
                 "              run = fn() =\n"
                 "                  Test.equal(#(Test.reaches([ended()], fn(_) = true, 1000),\n"
                 "                               Test.reaches([far()], fn(_) = true, 1000)),\n"
                 "                             #(Test.Failed(\"a process has no status\"),\n"
                 "                               Test.Failed(\"a process has no status\"))))\n"
                 "\n"
                 "let during = Test.Case(name = \"during\", run = fn() = {\n"
                 "    let worker = spawn(stopped);\n"
                 "    let result =\n"
                 "        Test.reaches([Process.fromAddress(worker)],\n"
                 "                     fn(_) = {\n"
                 "                         send(worker, Stop);\n"
                 "                         false\n"
                 "                     },\n"
                 "                     5000);\n"
                 "    Test.equal(result, Test.Failed(\"a process has no status\"))\n"
                 "})\n"
                 "\n"
                 "let timeOver = Test.Case(name = \"timeOver\", run = fn() = {\n"
                 "    let sleeper = Process.fromAddress(spawn(stopped));\n"
                 "    let began = Clock.monotonic();\n"
                 "    let result = Test.reaches([sleeper], fn(_) = false, 100);\n"
                 "    if Clock.monotonic() - began >= 100 then result else Test.Passed\n"
                 "})\n"
                 "\n"
                 "let zero = Test.Case(name = \"zero\", run = fn() = {\n"
                 "    let sleeper = Process.fromAddress(spawn(stopped));\n"
                 "    let counter = spawn(fn() = counting(0));\n"
                 "    let _ = Test.reaches([sleeper], fn(_) = Address.call(counter, Ask, 1000) == "
                 "Some(0), 0);\n"
                 "    Test.equal(#(asks(counter),\n"
                 "                 Test.reaches([sleeper], fn(_) = true, 0),\n"
                 "                 Test.reaches([sleeper], fn(_) = true, -5)),\n"
                 "               #(1, Test.Passed, Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let zeroFails = Test.Case(name = \"zeroFails\", run = fn() = {\n"
                 "    let sleeper = Process.fromAddress(spawn(stopped));\n"
                 "    Test.reaches([sleeper], fn(_) = false, 0)\n"
                 "})\n"
                 "\n"
                 "let empty = Test.Case(name = \"empty\", run = fn() = {\n"
                 "    let counter = spawn(fn() = counting(0));\n"
                 "    let began = Clock.monotonic();\n"
                 "    let failed = Test.reaches([], fn(_) = Address.call(counter, Ask, 1000) == "
                 "Some(0), 60000);\n"
                 "    let passed = Test.reaches([], fn(statuses) = List.isEmpty(statuses), "
                 "60000);\n"
                 "    Test.equal(#(failed, passed, asks(counter), Clock.monotonic() - began < "
                 "30000),\n"
                 "               #(Test.Failed(\"got []\"), Test.Passed, 1, true))\n"
                 "})\n"
                 ]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "texts.erc")]),
    ?assertEqual({1, ""}, {Status, Errors}),
    Statuses = fun(Case, Line) ->
                   ["got [Process.Status(site = \"Texts.", Case, ":", Line, "\", queued = 0, "
                    "activity = Process.Receiving, memory = M)]"]
               end,
    ?assertEqual(iolist_to_binary(["own: passed\nnoStatus: passed\nduring: passed\n"
                                   "timeOver: failed: ", Statuses("timeOver", "63"), "\n"
                                   "zero: passed\n"
                                   "zeroFails: failed: ", Statuses("zeroFails", "80"), "\n"
                                   "empty: passed\n7 cases, 2 failed\n"]),
                 re:replace(captured(), "memory = [0-9]+", "memory = M",
                            [global, {return, binary}])).

%% report Appendix E.24: `Test.capture` answers its call's value and what
%% the caller's chain wrote to each stream while the call ran, a server the
%% case started before the call among them; the later of two captures takes
%% the chain's writes until it returns; what was captured stands among
%% neither stream's lines, while a line after the capture does; and where
%% the caller faults inside the call, what was captured is written after
%% all. A regression test, written after the code; the page's example meets
%% a shell's live region (ern_site_shell_tests), and no case writes from a
%% process of another chain, a service's.
test_capture_test() ->
    Dir = tmp(),
    File = write(Dir, "cap.ern",
                 ["type EchoMsg = Say(text : String, reply : Reply(Unit))\n"
                  "fn echo() : Unit receiving EchoMsg =\n"
                  "    receive {\n"
                  "        Say(=text, =reply) -> {\n"
                  "            Io.printlnError(\"echo: \" <> text);\n"
                  "            answer(reply, Unit);\n"
                  "            echo()\n"
                  "        }\n"
                  "    }\n"
                  "fn text(bytes : Bytes) : String = String.fromUtf8Lossy(bytes)\n"
                  "let both = Test.Case(name = \"both\", run = fn() = {\n"
                  "    let #(value, captured) = Test.capture(fn() = {\n"
                  "        Io.println(\"out\");\n"
                  "        Io.printlnError(\"err\");\n"
                  "        42\n"
                  "    });\n"
                  "    Test.equal(#(value, text(captured.stdout), text(captured.stderr)),\n"
                  "               #(42, \"out\\n\", \"err\\n\"))\n"
                  "})\n"
                  "let earlier = Test.Case(name = \"earlier\", run = fn() = {\n"
                  "    let server = spawn(echo);\n"
                  "    let #(_, captured) = Test.capture(fn() =\n"
                  "        Address.callForever(server, fn(reply) = Say(text = \"hi\", =reply)));\n"
                  "    Test.equal(text(captured.stderr), \"echo: hi\\n\")\n"
                  "})\n"
                  "let nested = Test.Case(name = \"nested\", run = fn() = {\n"
                  "    let #(inner, outer) = Test.capture(fn() = {\n"
                  "        Io.printlnError(\"a\");\n"
                  "        let #(_, inner) = Test.capture(fn() = Io.printlnError(\"b\"));\n"
                  "        Io.printlnError(\"c\");\n"
                  "        inner\n"
                  "    });\n"
                  "    Test.equal(#(text(inner.stderr), text(outer.stderr)),\n"
                  "               #(\"b\\n\", \"a\\nc\\n\"))\n"
                  "})\n"
                  "let later = Test.Case(name = \"later\", run = fn() = {\n"
                  "    let _ = Test.capture(fn() = Io.printlnError(\"hidden\"));\n"
                  "    Io.printlnError(\"shown\");\n"
                  "    Test.Passed\n"
                  "})\n"
                  "let faulted = Test.Case(name = \"faulted\", run = fn() = {\n"
                  "    let _ = Test.capture(fn() = {\n"
                  "        Io.printlnError(\"written back\");\n"
                  "        fault(\"inside\")\n"
                  "    });\n"
                  "    Test.Passed\n"
                  "})\n"]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "cap.erc")]),
    ?assertEqual(1, Status),
    ?assertMatch(<<"both: passed\nearlier: passed\nnested: passed\nlater: passed\n"
                   "faulted: faulted: inside\n", _/binary>>,
                 captured()),
    ?assertEqual(<<"shown\nwritten back\n">>, unicode:characters_to_binary(Errors)).

%% report Appendix E.24, §8.6: a capture whose caller the program's end
%% ends, its caller waiting inside it as `main` returns, writes what it
%% took to standard error before the run stops its streams, every line in
%% order. A thousand lines take the collector a thousand writes back, so
%% that an end that did not wait for it would stop the streams among them.
%% It does not show the wait for a collector whose caller ended before the
%% end began, which `test_capture_test`'s faulted case meets under load.
capture_at_the_end_test() ->
    Dir = tmp(),
    File = write(Dir, "held.ern",
                 ["type HolderMsg = Hold(Reply(Unit))\n"
                  "fn printLine(number : Int) : Unit =\n"
                  "    Io.printlnError(Int.toString(number))\n"
                  "fn holding() : Unit receiving HolderMsg =\n"
                  "    receive {\n"
                  "        Hold(reply) -> {\n"
                  "            let _ = Test.capture(fn() = {\n"
                  "                List.forEach(List.range(1, 1000), printLine);\n"
                  "                answer(reply, Unit);\n"
                  "                holding()\n"
                  "            });\n"
                  "            Unit\n"
                  "        }\n"
                  "    }\n"
                  "export fn main() : Unit = {\n"
                  "    let holder = spawn(holding);\n"
                  "    Address.callForever(holder, Hold)\n"
                  "}\n"]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["run", filename:join(Dir, "held.erc")]),
    ?assertEqual(0, Status),
    ?assertEqual(iolist_to_binary([[integer_to_list(N), "\n"] || N <- lists:seq(1, 1000)]),
                 unicode:characters_to_binary(Errors)).

%% report Appendix E.24: `Test.reaches` asks `check` in the caller's
%% process, first at the call (caller); gives it a status for each element
%% of the list, in its order (order); asks again once the host has run a
%% process on a message it leaves queued, and only then (again); lets
%% several waits watch one process at once, two waits passing on one run
%% (twoWaits); and watches a process on through its restart, which is no
%% end (restarts). Written with the code; that it asks nothing again where
%% the host only worked in a process is ern_rt_tests'
test_reaches_asks_test() ->
    Dir = tmp(),
    File = write(Dir, "asks.ern",
                 [
                 "type Poke = Poke | Stop\n"
                 "\n"
                 "type Counted = Ask(Reply(Int)) | Asked(Reply(Int))\n"
                 "\n"
                 "type Twice = Done(Test.Result)\n"
                 "\n"
                 "type Server = Boom\n"
                 "\n"
                 "fn counting(count : Int) : Unit receiving Counted =\n"
                 "    receive {\n"
                 "        Ask(reply) -> {\n"
                 "            answer(reply, count + 1);\n"
                 "            counting(count + 1)\n"
                 "        }\n"
                 "      | Asked(reply) -> {\n"
                 "            answer(reply, count);\n"
                 "            counting(count)\n"
                 "        }\n"
                 "    }\n"
                 "\n"
                 "fn asked(counter : Address(Counted)) : Int =\n"
                 "    Option.withDefault(Address.call(counter, Ask, 1000), 0)\n"
                 "\n"
                 "fn asks(counter : Address(Counted)) : Int =\n"
                 "    Option.withDefault(Address.call(counter, Asked, 1000), 0)\n"
                 "\n"
                 "fn stopped() : Unit receiving Poke =\n"
                 "    receive {\n"
                 "        Stop -> Unit\n"
                 "    }\n"
                 "\n"
                 "fn queued(statuses : List(Process.Status)) : Int =\n"
                 "    List.foldLeft(statuses, 0, fn(sum, status : Process.Status) = sum + "
                 "status.queued)\n"
                 "\n"
                 "fn isCalling(statuses : List(Process.Status)) : Bool =\n"
                 "    List.all(statuses, fn(status : Process.Status) = match status.activity {\n"
                 "        Process.Calling() -> true\n"
                 "      | _ -> false\n"
                 "    })\n"
                 "\n"
                 "fn serve() : Unit receiving Server =\n"
                 "    receive {\n"
                 "        Boom -> fault(\"boom\")\n"
                 "    }\n"
                 "\n"
                 "let caller = Test.Case(name = \"caller\", run = fn() = {\n"
                 "    let me = Process.current();\n"
                 "    let sleeper = Process.fromAddress(spawn(stopped));\n"
                 "    let counter = spawn(fn() = counting(0));\n"
                 "    let result =\n"
                 "        Test.reaches([sleeper], fn(_) = asked(counter) == 1 && Process.current() "
                 "== me, 1000);\n"
                 "    Test.equal(#(result, asks(counter)), #(Test.Passed, 1))\n"
                 "})\n"
                 "\n"
                 "let order = Test.Case(name = \"order\", run = fn() = {\n"
                 "    let first = Process.fromAddress(spawn(stopped));\n"
                 "    let second = Process.fromAddress(spawn(fn() = stopped()));\n"
                 "    let sites =\n"
                 "        fn(processes) =\n"
                 "            List.filterMap(processes,\n"
                 "                           fn(process) =\n"
                 "                               Option.map(Process.status(process), fn(status) "
                 "= status.site));\n"
                 "    let expected = sites([first, second, first]);\n"
                 "    let result =\n"
                 "        Test.reaches([first, second, first],\n"
                 "                     fn(statuses) =\n"
                 "                         List.map(statuses, fn(status : Process.Status) = "
                 "status.site) == expected,\n"
                 "                     1000);\n"
                 "    Test.equal(#(result, List.size(expected), expected == sites([second, first, "
                 "second])),\n"
                 "               #(Test.Passed, 3, false))\n"
                 "})\n"
                 "\n"
                 "let again = Test.Case(name = \"again\", run = fn() = {\n"
                 "    let server = spawn(stopped);\n"
                 "    let counter = spawn(fn() = counting(0));\n"
                 "    let result =\n"
                 "        Test.reaches([Process.fromAddress(server)],\n"
                 "                     fn(statuses) = if asked(counter) == 1 then {\n"
                 "                         send(server, Poke);\n"
                 "                         false\n"
                 "                     } else\n"
                 "                         queued(statuses) == 1,\n"
                 "                     5000);\n"
                 "    Test.equal(#(result, asks(counter)), #(Test.Passed, 2))\n"
                 "})\n"
                 "\n"
                 "let twoWaits = Test.Case(name = \"twoWaits\", run = fn() : Test.Result receiving "
                 "Twice = {\n"
                 "    let me = self();\n"
                 "    let server = spawn(stopped);\n"
                 "    let each =\n"
                 "        fn() =\n"
                 "            send(me,\n"
                 "                 Done(Test.reaches([Process.fromAddress(server)],\n"
                 "                                   fn(statuses) = queued(statuses) == 1,\n"
                 "                                   5000)));\n"
                 "    let first = Process.fromAddress(spawn(each));\n"
                 "    let second = Process.fromAddress(spawn(each));\n"
                 "    let both = Test.reaches([first, second], isCalling, 5000);\n"
                 "    send(server, Poke);\n"
                 "    let one = receive {\n"
                 "        Done(result) -> result\n"
                 "    };\n"
                 "    let other = receive {\n"
                 "        Done(result) -> result\n"
                 "    };\n"
                 "    Test.equal(#(both, one, other), #(Test.Passed, Test.Passed, Test.Passed))\n"
                 "})\n"
                 "\n"
                 "let restarts = Test.Case(name = \"restarts\", run = fn() = {\n"
                 "    let server = spawn(restarting(RestartLimit(restarts = 3, within = 5000), "
                 "serve));\n"
                 "    let counter = spawn(fn() = counting(0));\n"
                 "    let result =\n"
                 "        Test.reaches([Process.fromAddress(server)],\n"
                 "                     fn(statuses) = if asked(counter) == 1 then {\n"
                 "                         send(server, Boom);\n"
                 "                         false\n"
                 "                     } else\n"
                 "                         List.all(statuses,\n"
                 "                                  fn(status : Process.Status) =\n"
                 "                                      status.activity == Process.Receiving),\n"
                 "                     5000);\n"
                 "    Test.equal(#(result, asks(counter) > 1), #(Test.Passed, true))\n"
                 "})\n"
                 ]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "asks.erc")]),
    ?assertEqual(0, Status),
    ?assertEqual(<<"caller: passed\norder: passed\nagain: passed\ntwoWaits: passed\n"
                   "restarts: passed\n5 cases, 0 failed\n">>, captured()),
    ?assertNotEqual(nomatch, string:find(Errors, "faulted, restarted: boom, started by the case "
                                                 "\"restarts\"")).

%% report Appendix E.21, E.24, §12.9: a process that waits in
%% `Test.reaches` or `Test.ends` is `Calling`, with no `callee`, `limited`
%% `true`, and `since` the moment of its call, as another process's wait
%% on it reads it, but not while `check` runs, when it reads itself
%% `Running` (reaching, ending); and neither wait reads the caller's
%% mailbox, three messages it holds before the waits still held after them
%% and taken in their order (queuedKept). The other process reads it in a
%% wait of its own, since `Process.status` may show `Running` while the
%% host works in a waiting process (E.21). Written with the code; that a
%% restart asked for reaches either wait is ern_rt_tests'
test_waits_mark_their_caller_test() ->
    Dir = tmp(),
    File = write(Dir, "waiter.ern",
                 [
                 "type Poke = Poke | Stop\n"
                 "\n"
                 "type Kept = Keep(Option(Process.Activity)) | "
                 "Kept(Reply(List(Option(Process.Activity))))\n"
                 "\n"
                 "type Own = Number(Int)\n"
                 "\n"
                 "type Work = Work\n"
                 "\n"
                 "fn keeping(kept : List(Option(Process.Activity))) : Unit receiving Kept =\n"
                 "    receive {\n"
                 "        Keep(activity) ->\n"
                 "            keeping(kept <> [activity])\n"
                 "      | Kept(reply) -> {\n"
                 "            answer(reply, kept);\n"
                 "            keeping(kept)\n"
                 "        }\n"
                 "    }\n"
                 "\n"
                 "fn activityOf(process : Process) : Option(Process.Activity) =\n"
                 "    Option.map(Process.status(process), fn(status) = status.activity)\n"
                 "\n"
                 "// Whether the one process's status shows it `Calling`, its activity kept where "
                 "it does.\n"
                 "fn keptCalling(keeper : Address(Kept), statuses : List(Process.Status)) : Bool "
                 "=\n"
                 "    match statuses {\n"
                 "        [Process.Status(activity = Process.Calling() as activity)] -> {\n"
                 "            send(keeper, Keep(Some(activity)));\n"
                 "            true\n"
                 "        }\n"
                 "      | _ ->\n"
                 "            false\n"
                 "    }\n"
                 "\n"
                 "// What the keeper kept, each activity named, a `Calling` of a wait in `Test` by "
                 "whether its\n"
                 "// `since` lies between `began` and `finished`.\n"
                 "fn keptNames(keeper : Address(Kept), began : Int, finished : Int) : List(String) "
                 "=\n"
                 "    List.map(Option.withDefault(Address.call(keeper, Kept, 1000), []),\n"
                 "             fn(activity) = match activity {\n"
                 "                 Some(Process.Running) ->\n"
                 "                     \"running\"\n"
                 "               | Some(Process.Calling(callee = None, limited = true, =since)) "
                 "->\n"
                 "                     if since >= began && since <= finished then\n"
                 "                         \"calling since the call\"\n"
                 "                     else\n"
                 "                         \"calling since another time\"\n"
                 "               | other ->\n"
                 "                     Io.show(other)\n"
                 "             })\n"
                 "\n"
                 "fn queued(statuses : List(Process.Status)) : Int =\n"
                 "    List.foldLeft(statuses, 0, fn(sum, status : Process.Status) = sum + "
                 "status.queued)\n"
                 "\n"
                 "fn stopped() : Unit receiving Poke =\n"
                 "    receive {\n"
                 "        Stop -> Unit\n"
                 "    }\n"
                 "\n"
                 "fn working() : Unit receiving Work =\n"
                 "    receive {\n"
                 "        Work -> Unit\n"
                 "    }\n"
                 "\n"
                 "let reaching = Test.Case(name = \"reaching\", run = fn() = {\n"
                 "    let me = Process.current();\n"
                 "    let keeper = spawn(fn() = keeping([]));\n"
                 "    let server = spawn(stopped);\n"
                 "    let looker = spawn(fn() = receive {\n"
                 "        Poke -> {\n"
                 "            let _ = Test.reaches([me], fn(statuses) = keptCalling(keeper, "
                 "statuses), 5000);\n"
                 "            send(server, Poke)\n"
                 "        }\n"
                 "      | Stop ->\n"
                 "            Unit\n"
                 "    });\n"
                 "    let began = Clock.monotonic();\n"
                 "    let result =\n"
                 "        Test.reaches([Process.fromAddress(server)],\n"
                 "                     fn(statuses) = {\n"
                 "                         send(keeper, Keep(activityOf(Process.current())));\n"
                 "                         if queued(statuses) == 1 then\n"
                 "                             true\n"
                 "                         else {\n"
                 "                             send(looker, Poke);\n"
                 "                             false\n"
                 "                         }\n"
                 "                     },\n"
                 "                     5000);\n"
                 "    let finished = Clock.monotonic();\n"
                 "    Test.equal(#(result, keptNames(keeper, began, finished)),\n"
                 "               #(Test.Passed, [\"running\", \"calling since the call\", "
                 "\"running\"]))\n"
                 "})\n"
                 "\n"
                 "let ending = Test.Case(name = \"ending\", run = fn() = {\n"
                 "    let me = Process.current();\n"
                 "    let keeper = spawn(fn() = keeping([]));\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    let _ = spawn(fn() = {\n"
                 "        let _ = Test.reaches([me], fn(statuses) = keptCalling(keeper, statuses), "
                 "5000);\n"
                 "        kill(worker)\n"
                 "    });\n"
                 "    let began = Clock.monotonic();\n"
                 "    let ended = Test.ends(worker, 5000);\n"
                 "    let finished = Clock.monotonic();\n"
                 "    Test.equal(#(ended, keptNames(keeper, began, finished)),\n"
                 "               #(Test.Passed, [\"calling since the call\"]))\n"
                 "})\n"
                 "\n"
                 "let queuedKept = Test.Case(name = \"queuedKept\", run = fn() : Test.Result "
                 "receiving Own = {\n"
                 "    send(self(), Number(1));\n"
                 "    send(self(), Number(2));\n"
                 "    send(self(), Number(3));\n"
                 "    let server = spawn(stopped);\n"
                 "    let reached =\n"
                 "        Test.reaches([Process.fromAddress(server)],\n"
                 "                     fn(statuses) =\n"
                 "                         if queued(statuses) == 1 then\n"
                 "                             true\n"
                 "                         else {\n"
                 "                             send(server, Poke);\n"
                 "                             false\n"
                 "                         },\n"
                 "                     5000);\n"
                 "    let worker = Process.fromAddress(spawn(working));\n"
                 "    kill(worker);\n"
                 "    let ended = Test.ends(worker, 5000);\n"
                 "    let own = Option.map(Process.status(Process.current()), fn(status) = "
                 "status.queued);\n"
                 "    let first = receive {\n"
                 "        Number(n) -> n\n"
                 "    };\n"
                 "    let second = receive {\n"
                 "        Number(n) -> n\n"
                 "    };\n"
                 "    let third = receive {\n"
                 "        Number(n) -> n\n"
                 "    };\n"
                 "    Test.equal(#(reached, ended, own, [first, second, third]),\n"
                 "               #(Test.Passed, Test.Passed, Some(3), [1, 2, 3]))\n"
                 "})\n"
                 ]),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Errors, Status} = standard_error_of(["test", filename:join(Dir, "waiter.erc")]),
    ?assertEqual({0, ""}, {Status, Errors}),
    ?assertEqual(<<"reaching: passed\nending: passed\nqueuedKept: passed\n3 cases, 0 failed\n">>,
                 captured()).

%% report §11.2, Appendix E.24: no job reports a fault `Test.faults`
%% expects: under `ern run` a `main` whose call of it passes prints
%% `Test.Passed` and writes nothing on standard error, as `ern test` writes
%% nothing. A regression test, written after the code; the shell's is
%% test/ern_shell_tests.erl's
run_reports_no_expected_fault_test() ->
    Dir = tmp(),
    File = write(Dir, "expects.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Test.faults(fn() = 1 / 0, \"division by zero\")))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual({"", 0}, standard_error_of(["run", filename:join(Dir, "expects.erc")])),
    ?assertEqual(<<"Test.Passed\n">>, captured()).

%% report §11.2, §11.8: given a directory, `ern test` runs the tests of every
%% `.erc` under it in the order of their paths, a name that begins with a
%% dot and a link to a directory passed over; each module's name stands on
%% a line before its tests' lines; a module without tests is passed over
%% and not run, so its initializer writes nothing; a module's own
%% initializers run before its tests; the status is 1 where a test failed
%% and 0 where every one passed; and a directory without a test prints `no
%% tests`. A regression test, written after the code. It does not show
%% that each module has a runtime of its own beyond its initializers
%% running again
test_directory_test() ->
    Dir = tmp(),
    write(Dir, "src/stack.ern",
          "export let base = { Io.println(\"stack begins\"); 2 }\n"
          "export fn double(n : Int) : Int = n * base\n"
          "let doubles = Test.Case(name = \"doubles\", run = fn() =\n"
          "    if double(2) == 4 then Test.Passed else Test.Failed(\"not 4\"))\n"),
    write(Dir, "src/plain.ern",
          "export let loud = { Io.println(\"plain begins\"); 1 }\n"),
    write(Dir, "src/net/http.ern",
          "let wrong = Test.Case(name = \"wrong\", run = fn() = Test.Failed(\"expected 3\"))\n"
          "let fine = Test.Case(name = \"fine\", run = fn() =\n"
          "    if Stack.double(1) == 2 then Test.Passed else Test.Failed(\"not 2\"))\n"),
    Build = Dir ++ "/build",
    ?assertEqual(0, ern(["build", "--build-root", Build, Dir ++ "/src"])),
    %% what the walk passes over: a name that begins with a dot, and a link
    %% to a directory, each holding a module whose test would fail
    {ok, _} = file:copy(Build ++ "/net/http.erc", write(Dir, "build/.hidden/net/http.erc", "")),
    ok = file:make_symlink("net", Build ++ "/linked"),
    ?assertEqual(1, ern(["test", Build])),
    ?assertEqual(<<"Net.Http\n"
                   "stack begins\n"
                   "wrong: failed: expected 3\n"
                   "fine: passed\n"
                   "Stack\n"
                   "stack begins\n"
                   "doubles: passed\n"
                   "3 cases, 1 failed\n">>,
                 captured()),
    ok = file:delete(Build ++ "/net/http.erc"),
    ok = file:delete(Build ++ "/linked"),
    ?assertEqual({0, <<"Stack\nstack begins\ndoubles: passed\n1 case, 0 failed\n">>},
                 said(["test", Build])),
    Empty = filename:join(Dir, "empty"),
    ok = file:make_dir(Empty),
    ?assertEqual({0, <<"no tests\n">>}, said(["test", Empty])).

%% report §11.2: `ern test` over a directory runs each module as a program
%% of its own, and reads each `.erc` once for the job, however many
%% modules after it use it: over a chain of three modules and one of six,
%% each using the one before and each with a test and a doc example, every
%% file is read once. A trace session of the test's own counts the reads.
%% A regression test: each module's run read again, and loaded again,
%% every module it reaches, so a chain's first module was read once more
%% for each module after it; and, written with the read that names each
%% module before the runs, each file was read twice, to find its module
%% and to load it
directory_reads_each_module_alike_test() ->
    ?assertEqual([1], chain_reads(3)),
    ?assertEqual(chain_reads(3), chain_reads(6)).

%% report §11.2: a directory may hold several roots, each module run from
%% its own: two builds of one source, in roots at different depths, hold
%% the same code with different source paths, and the second root's run
%% takes each module with the chunk of the file it loaded it from. Each
%% module's heading names its file after it, since another file holds a
%% module of its name. A regression test, written with the load that reads
%% the chunk it kept: the unit kept both chunks, and the second root's run
%% ended as a defect of `ern`; and, written with the heading's file, the
%% two runs were headed alike, `Top` and `Top`
two_builds_of_one_source_test() ->
    Dir = tmp(),
    write(Dir, "src/top.ern",
          "export fn one() : Int = 1\n"
          "let first = Test.Case(name = \"one\", run = fn() = Test.equal(one(), 1))\n"),
    write(Dir, "src/user.ern",
          "export fn two() : Int = Top.one() + 1\n"
          "let second = Test.Case(name = \"two\", run = fn() = Test.equal(two(), 2))\n"),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern(["build", "--build-root", "d/b1", "src"])),
        ?assertEqual(0, ern(["build", "--build-root", "d/x/b2", "src"])),
        ?assertEqual({0, <<"Top (d/b1/top.erc)\none: passed\nUser (d/b1/user.erc)\n"
                           "two: passed\nTop (d/x/b2/top.erc)\none: passed\n"
                           "User (d/x/b2/user.erc)\ntwo: passed\n4 cases, 0 failed\n">>},
                     said(["test", "d"])),
        %% a module no other file holds is headed by its name alone
        ok = file:delete("d/x/b2/user.erc"),
        ?assertEqual({0, <<"Top (d/b1/top.erc)\none: passed\nUser\ntwo: passed\n"
                           "Top (d/x/b2/top.erc)\none: passed\n3 cases, 0 failed\n">>},
                     said(["test", "d"]))
    end).

%% How often `ern test` over a built chain of Count modules read each of
%% their `.erc` files, the counts in order without repeats.
chain_reads(Count) ->
    Dir = tmp(),
    [write(Dir, "src/c" ++ integer_to_list(N) ++ ".ern", chained(N))
     || N <- lists:seq(1, Count)],
    Build = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["build", "--build-root", Build, Dir ++ "/src"])),
    Self = self(),
    Counter = spawn(fun() -> read_counter(Self, #{}) end),
    Session = trace:session_create(?MODULE, Counter, []),
    try
        1 = trace:function(Session, {file, read_file, 1}, true, [global]),
        _ = trace:process(Session, all, true, [call]),
        ?assertMatch({0, _}, said(["test", Build])),
        Delivered = trace:delivered(Session, all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Counter ! {counts, Self},
        Counts = receive {counts, Counter, Counted} -> Counted end,
        ?assertEqual(Count, map_size(Counts)),
        lists:usort(maps:values(Counts))
    after
        trace:session_destroy(Session),
        exit(Counter, kill)
    end.

%% The source of the chain's module N, which uses the one before it.
chained(1) ->
    chained_module(1, "n");
chained(N) ->
    chained_module(N, "C" ++ integer_to_list(N - 1) ++ ".plus(n)").

chained_module(N, Body) ->
    Name = "C" ++ integer_to_list(N),
    Value = integer_to_list(N + 1),
    "/// The number and the chain's length to here.\n"
    "///\n"
    "/// ```ernest\n"
    "/// " ++ Name ++ ".plus(1)\n"
    "/// // => " ++ Value ++ "\n"
    "/// ```\n"
    "export fn plus(n : Int) : Int = " ++ Body ++ " + 1\n"
    "let adds = Test.Case(name = \"adds\", run = fn() = Test.equal(plus(1), " ++ Value ++ "))\n".

%% Counts the reads of each `.erc` traced to it, by the file's name, until
%% Owner asks for them.
read_counter(Owner, Counts) ->
    receive
        {trace, _, call, {file, read_file, [File]}} ->
            Name = unicode:characters_to_list(filename:basename(File)),
            case filename:extension(Name) of
                ".erc" -> read_counter(Owner, maps:update_with(Name, fun(C) -> C + 1 end, 1,
                                                                Counts));
                _ -> read_counter(Owner, Counts)
            end;
        {counts, Owner} ->
            Owner ! {counts, self(), Counts}
    end.

%% report §11.2, §11.9: `ern run` given many directories on its load path
%% asks of each whether it gives up its application in time that does not
%% grow with their count: the applications its `ebin` roots hold are
%% gathered once. A trace session of the test's own counts the names of
%% directories taken, which grew as the square of the directories' count.
%% Written with the fix: 1,600 directories took 2.3 s, where 100 took 0.25
run_load_path_asked_once_test() ->
    Dir = tmp(),
    write(Dir, "src/main.ern", "export fn main() : Unit = Io.println(\"ran\")\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Once = basenames_taken(Dir, 100),
    Twice = basenames_taken(Dir, 200),
    ?assert(Twice < 3 * Once).

%% How often `ern run` of Dir's program, given Count empty directories on its
%% load path, took a path's last name, filename:basename/1.
basenames_taken(Dir, Count) ->
    Paths = lists:append([["--load-path", filename:join([Dir, "dirs", integer_to_list(N)])]
                          || N <- lists:seq(1, Count)]),
    [ok = filelib:ensure_path(Path) || Path <- Paths, Path =/= "--load-path"],
    Self = self(),
    Counter = spawn(fun() -> call_counter(Self, 0) end),
    Session = trace:session_create(?MODULE, Counter, []),
    try
        1 = trace:function(Session, {filename, basename, 1}, true, [global]),
        _ = trace:process(Session, all, true, [call]),
        ?assertMatch({0, _}, said(["run" | Paths ++ [Dir ++ "/build/main.erc"]])),
        Delivered = trace:delivered(Session, all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Counter ! {count, Self},
        receive {count, Counter, Counted} -> Counted end
    after
        trace:session_destroy(Session),
        exit(Counter, kill)
    end.

%% Counts the calls traced to it until Owner asks for their count.
call_counter(Owner, Count) ->
    receive
        {trace, _, call, _} -> call_counter(Owner, Count + 1);
        {count, Owner} -> Owner ! {count, self(), Count}
    end.

%% report §11.2, §8.6: `ern test` runs its tests one at a time in the order
%% the module declares them, printing each line as the test ends, after
%% what the test wrote; a deadlock while a test runs is that test's fault,
%% and the run goes on with the next. A regression test: the lines were
%% printed after every test had run, and a deadlock ended the whole run.
test_runner_streams_test_() ->
    {timeout, 60, fun test_runner_streams/0}.

test_runner_streams() ->
    Dir = tmp(),
    write(Dir, "src/checks.ern",
          "type Msg = Go | Ask(reply : Reply(Int))\n"
          "fn waiter() : Unit receiving Msg = receive { Go -> Unit }\n"
          "let first = Test.Case(name = \"first\", run = fn() = {\n"
          "    Io.println(\"inside first\");\n"
          "    Test.Passed\n"
          "})\n"
          "let stuck = Test.Case(name = \"stuck\", run = fn() = {\n"
          "    let w = spawn(waiter);\n"
          "    if Address.callForever(w, fn(r) = Ask(reply = r)) == 0 then\n"
          "        Test.Passed\n"
          "    else\n"
          "        Test.Passed\n"
          "})\n"
          "let last = Test.Case(name = \"last\", run = fn() = Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern_err(["test", Dir ++ "/build/checks.erc"])),
    ?assertEqual(<<"inside first\nfirst: passed\nstuck: faulted: deadlock\nlast: passed\n"
                   "3 cases, 1 failed\n">>,
                 untraced(captured())).

%% report §8.6, §11.2: while the end waits, a process that waits with
%% nothing in flight is no deadlock. Under `ern test` a deadlock while a
%% test runs is that test's fault, which shows it: a termination comes
%% while a test waits, and the subscriber it started, told, keeps its reply
%% unanswered; the test is not faulted, and a second termination ends the
%% run. The second comes once the reaper has looked for a deadlock twice
%% while the end waits, which ern_waits shows, the wait being for an
%% absence that nothing else shows. A regression test, written after the
%% code: the test that stood here passed with nothing keeping the look from
%% finding a deadlock while the end waits, since only under `ern test` is a
%% deadlock then anyone's fault.
no_deadlock_while_the_end_waits_test_() ->
    {timeout, 60, fun no_deadlock_while_the_end_waits/0}.

no_deadlock_while_the_end_waits() ->
    Dir = tmp(),
    write(Dir, "src/ending.ern",
          "type Msg = Terminating(Reply(Unit)) | Go\n"
          "foreign fn send(name : Foreign.Term, word : Foreign.Term) : Foreign.Term"
          " = \"erlang:send/2\"\n"
          "fn said(word : String) : Unit = {\n"
          "    let _ = send(Foreign.term(Foreign.atom(\"ern_cli_tests_ending\")),\n"
          "                 Foreign.term(Foreign.atom(word)));\n"
          "    Unit\n"
          "}\n"
          "fn held(reply : Reply(Unit)) : Unit receiving Msg = receive {\n"
          "    Terminating(other) -> { answer(other, Unit); held(reply) }\n"
          "  | Go -> held(reply)\n"
          "}\n"
          "fn keeper() : Unit receiving Msg = {\n"
          "    Os.subscribeTermination(Terminating);\n"
          "    said(\"subscribed\");\n"
          "    receive {\n"
          "        Terminating(reply) -> { said(\"told\"); held(reply) }\n"
          "      | Go -> Unit\n"
          "    }\n"
          "}\n"
          "let waits : Test.Case(Msg) = Test.Case(name = \"waits\", run = fn() = {\n"
          "    let _ = spawn(keeper);\n"
          "    receive { Go -> Test.Passed }\n"
          "})\n"),
    Ending = spawn(fun() ->
                       receive subscribed -> ok end,
                       ok = ern_rt:signal(sigterm),
                       receive told -> ok end,
                       ern_waits:looked(2),
                       ok = ern_rt:signal(sigterm)
                   end),
    register(ern_cli_tests_ending, Ending),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(143, ern_err(["test", Dir ++ "/build/ending.erc"])),
    ?assertEqual(nomatch, said_text(<<"deadlock">>)).

%% report §11.2, §11.8: `ern` ends by the signal itself, and by the status
%% that stands for it where the helper that sends the signal cannot start:
%% a host of its own, its table of ports full, ends by sigterm's 143. A
%% regression test, written after the code: the host's refusal of the
%% helper's port raised, and the host halted with status 1. It does not
%% cover a helper that starts and then fails, whose answer ern_os's tests
%% hold.
died_at_a_full_port_table_test() ->
    Paths = lists:append([["-pa", filename:dirname(code:which(Module))]
                          || Module <- [ern_os, ern_signals]]),
    Ends = "Full = fun F() -> try open_port({fd, 2, 2}, [out]) of _ -> F() "
           "catch error:system_limit -> full end end, "
           "full = Full(), ern_signals:die(sigterm, 143).",
    Host = open_port({spawn_executable, filename:join([code:root_dir(), "bin", "erl"])},
                     [{args, ["-noshell", "+Q", "1024" | Paths] ++ ["-eval", Ends]},
                      {env, [{"ERL_CRASH_DUMP_SECONDS", "0"}]}, exit_status]),
    ?assertEqual(143, receive {Host, {exit_status, Status}} -> Status end).

%% report §11, §12.5: what the host logs as a warning a job writes on
%% standard error, where the job has started no run and the host's table
%% of processes is full too: a host of its own, its streams and its log
%% handler taken as a job takes them (ern_out:take/0), fills its table,
%% logs a warning, frees the table and logs another, and both are written.
%% A regression test, written after the code: the handler's first event
%% started the process that says it, the spawn raised at the full table,
%% and the host's logger, removing the handler, could not start its own
%% process and ended the host. It does not cover the reports a job drops
%% (ern_cli:said_otherwise/2), whose filter this host does not install.
logged_at_a_full_table_test() ->
    Paths = lists:append([["-pa", filename:dirname(code:which(Module))]
                          || Module <- [ern_out, ern_rt, ern_tty, ern_job_line]]),
    Logs = "ErrorDevice = ern_out:take(), {module, _} = code:ensure_loaded(ern_job_line), "
           "Fill = fun F(Held) -> try spawn(fun() -> receive stop -> ok end end) of "
           "P -> F([P | Held]) catch error:system_limit -> Held end end, "
           "Held = Fill([]), logger:warning(\"at a full table\"), "
           "Refs = [begin R = monitor(process, P), P ! stop, R end || P <- Held], "
           "[receive {'DOWN', R, _, _, _} -> ok end || R <- Refs], "
           "logger:warning(\"after it\"), ok = ern_rt:wait_for_later(), "
           "[] = ern_out:finish(ErrorDevice), halt(0).",
    Host = open_port({spawn_executable, filename:join([code:root_dir(), "bin", "erl"])},
                     [{args, ["-noshell", "-noinput", "+P", "1024" | Paths] ++ ["-eval", Logs]},
                      {env, [{"ERL_CRASH_DUMP_SECONDS", "0"}]}, binary, stderr_to_stdout,
                      exit_status]),
    {Status, Written} = host_written(Host, <<>>),
    ?assertEqual({0, [<<"at a full table">>, <<"after it">>]},
                 {Status, [Line || Line <- binary:split(Written, <<"\n">>, [global]),
                                   lists:member(Line, [<<"at a full table">>, <<"after it">>])]}).

%% report §11.8, §8.6: a job's streams are written out before it ends, each
%% whatever the other's state, and the signal that ended the job stands over
%% a stream found gone as its end waited. A host of its own takes its streams
%% as a job does (ern_out:take/0), its standard output a pipe whose reader
%% has gone and its standard error a file. It says a line on standard error,
%% writes one on standard output, whose device is held until the end's wait
%% on it is in its mailbox (ern_out:finish/1), and ends by a signal. The line
%% is written, the wait answers that standard output has gone, and the status
%% is the signal's.
%%
%% A regression test, written after the code: the end sent its signal before
%% the streams were written out, and a stream found gone ended the job before
%% the other was, so a shell's line of its end could be lost to the hangup.
%% It forces the order the race made. It does not cover the loss itself,
%% which the host's writer thread makes a race, nor ern_cli:start/0's end,
%% which the terminal tests hold.
finished_beside_a_gone_stream_test() ->
    Dir = tmp(),
    Pipe = filename:join(Dir, "out.pipe"),
    "" = os:cmd("mkfifo " ++ Pipe),
    Err = filename:join(Dir, "err"),
    Paths = lists:append([["-pa", filename:dirname(code:which(Module))]
                          || Module <- [ern_out, ern_rt, ern_tty, ern_cli, ern_os, ern_signals]]),
    Ends = "ErrorDevice = ern_out:take(), Out = group_leader(), "
           "ok = io:put_chars(ErrorDevice, <<\"said\\n\">>), "
           "true = erlang:suspend_process(Out), "
           "Out ! {io_request, self(), written, {put_chars, latin1, <<\"lost\\n\">>}}, "
           "1 = erlang:trace(Out, true, ['receive', {tracer, self()}]), Self = self(), "
           "spawn(fun() -> Self ! {finished, ern_out:finish(ErrorDevice)} end), "
           "receive {trace, Out, 'receive', {finish, _, _}} -> ok end, "
           "true = erlang:resume_process(Out), "
           "[stdout] = receive {finished, Gone} -> Gone end, "
           "ern_signals:die(sigterm, 143).",
    %% The pipe is opened for reading and writing, standard output on it, and
    %% the reading end closed, so the host's first write finds no reader.
    Opened = "exec 3<>\"$1\" >\"$1\" 2>\"$2\" 3<&-; shift 2; exec \"$@\"",
    Host = open_port({spawn_executable, "/bin/sh"},
                     [{args, ["-c", Opened, "sh", Pipe, Err,
                              filename:join([code:root_dir(), "bin", "erl"]),
                              "-noshell", "-noinput" | Paths] ++ ["-eval", Ends]},
                      {env, [{"ERL_CRASH_DUMP_SECONDS", "0"}]}, binary, exit_status]),
    {Status, _} = host_written(Host, <<>>),
    ?assertEqual({143, {ok, <<"said\n">>}}, {Status, file:read_file(Err)}).

%% What a host of its own wrote on its standard output and its standard
%% error, and the status it ended with.
host_written(Host, Written) ->
    receive
        {Host, {data, Bytes}} -> host_written(Host, <<Written/binary, Bytes/binary>>);
        {Host, {exit_status, Status}} -> {Status, Written}
    end.

%% report §11.2: a module without tests says so, and one two of whose tests
%% have one name is refused before any runs. A regression test: the first
%% printed nothing, and the second two lines no reader could tell apart
test_names_test() ->
    Dir = tmp(),
    None = write(Dir, "none.ern", "export fn two() : Int =\n    2\n"),
    Twice = write(Dir, "twice.ern",
                  "let a =\n"
                  "    Test.Case(name = \"adds two\", run = fn() = Test.Passed)\n\n"
                  "let b =\n"
                  "    Test.Case(name = \"adds two\", run = fn() = Test.Failed(\"no\"))\n"),
    Build = fun(File) ->
                ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
                filename:rootname(File) ++ ".erc"
            end,
    ?assertEqual(0, ern(["test", Build(None)])),
    ?assertEqual(1, ern_err(["test", Build(Twice)])),
    Output = captured(),
    ?assertMatch({_, _}, binary:match(Output, <<"no tests\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"ern test: two tests are named \"adds two\"">>)),
    ?assertEqual(nomatch, binary:match(Output, <<"failed">>)).

%% report §11.2, §11.8, §6.9: as a case's process ends, every process the
%% case started, directly or through one it started, is killed, and the
%% case has ended once they have, so the next case runs after their ends:
%% here the first case leaves two processes waiting, one started by the
%% other, and a keeper the initializers started monitors each while it
%% lives; the next case asks the keeper, which answers once both `Down`s
%% have come, each with the reason `Killed`.
%%
%% A fault of a process the initializers started has its plain line, and
%% counts, so that a run whose cases all passed ends with status 1; the
%% case waits on that process's end, so that the fault is reported before
%% the job ends. Each job that ran a case ends with one line that counts
%% them, `failed` and the faults outside a case among them. Written before
%% the code, which left the two running until the module's run ended
test_count_and_case_test() ->
    Dir = tmp(),
    write(Dir, "src/leaves.ern",
          "type Go = Go\n"
          "type Ready = Ready\n"
          "type Kept = Hold(#(Process, Reply(Unit))) | Reasons(Reply(List(Reason))) | Gone(Down)\n"
          "fn keeping(reasons : List(Reason)) : Unit receiving Kept =\n"
          "    receive {\n"
          "        Hold(#(p, reply)) -> {\n"
          "            monitor(p, Gone);\n"
          "            answer(reply, Unit);\n"
          "            keeping(reasons)\n"
          "        }\n"
          "      | Gone(down) -> keeping(down.reason :: reasons)\n"
          "      | Reasons(reply) -> both(reply, reasons)\n"
          "    }\n"
          "fn both(reply : Reply(List(Reason)), reasons : List(Reason)) : Unit receiving Kept =\n"
          "    if List.size(reasons) == 2 then answer(reply, reasons)\n"
          "    else receive { Gone(down) -> both(reply, down.reason :: reasons) }\n"
          "let keeper = spawn(fn() = keeping([]))\n"
          "fn held(p : Address(Go)) : Unit =\n"
          "    Address.callForever(keeper, fn(reply) = Hold(#(Process.fromAddress(p), reply)))\n"
          "fn outer(starter : Address(Ready)) : Unit receiving Go = {\n"
          "    held(spawn(fn() = receive { Go -> Unit }));\n"
          "    send(starter, Ready);\n"
          "    receive { Go -> Unit }\n"
          "}\n"
          "let leaves = Test.Case(name = \"leaves two waiting\", run = fn() = {\n"
          "    let me = self();\n"
          "    let p = spawn(fn() = outer(me));\n"
          "    receive { Ready -> { held(p); Test.Passed } }\n"
          "})\n"
          "let sees = Test.Case(name = \"sees both killed\", run = fn() =\n"
          "    Test.equal(Address.callForever(keeper, Reasons), [Killed, Killed]))\n"),
    write(Dir, "src/init.ern",
          "type Watch = Gone(Down)\n"
          "export fn id(n : Int) : Int = n\n"
          "let started = spawn(fn() = { let _ = 1 / id(0); Unit })\n"
          "let waits = Test.Case(name = \"waits\", run = fn() : Test.Result receiving Watch = {\n"
          "    monitor(Process.fromAddress(started), Gone);\n"
          "    receive { Gone(_) -> Test.Passed }\n"
          "})\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({0, <<"leaves two waiting: passed\n"
                       "sees both killed: passed\n"
                       "2 cases, 0 failed\n">>, <<>>},
                 streams_of(["test", Dir ++ "/build/leaves.erc"])),
    {1, Initialized, InitErrors} = streams_of(["test", Dir ++ "/build/init.erc"]),
    ?assertEqual(<<"waits: passed\n1 case, 0 failed, 1 fault outside a case\n">>, Initialized),
    ?assertEqual(<<"the process <process.N> of Init.started:3 faulted: division by zero\n">>,
                 ern_helpers:unnumbered(untraced(InitErrors))).

%% report §11.2, §8.6: a server a case left accepting on a listener is
%% killed with the listener as the case's process ends, so that its
%% pending accept no longer keeps a later case's deadlock from being
%% found: the later case, a `receive` with nothing to wake it, faults with
%% `deadlock`, and its report lists no process of the earlier case. The
%% first case passes once the server listens. A regression test, written
%% before the code, under which the run waited for ever; the job runs
%% bounded (bounded_job/2)
test_leaves_a_listener_test_() ->
    {timeout, 60, fun test_leaves_a_listener/0}.

test_leaves_a_listener() ->
    Dir = tmp(),
    File = write(Dir, "serves.ern",
                 "type Up = Up\n"
                 "fn serve(starter : Address(Up)) : Unit = match Tcp.listen(\"127.0.0.1\", 0) {\n"
                 "    Right(listener) -> {\n"
                 "        send(starter, Up);\n"
                 "        let _ = Tcp.acceptForever(listener);\n"
                 "        Unit\n"
                 "    }\n"
                 "  | Left(error) -> fault(Io.show(error))\n"
                 "}\n"
                 "let listens = Test.Case(name = \"listens\", run = fn() = {\n"
                 "    let me = self();\n"
                 "    let _ = spawn(fn() = serve(me));\n"
                 "    receive { Up -> Test.Passed }\n"
                 "})\n"
                 "let waits = Test.Case(name = \"waits\", run = fn() : Test.Result receiving Up =\n"
                 "    receive { _ -> Test.Passed })\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {1, Said, Errors} = bounded_job(["test", filename:join(Dir, "serves.erc")], 30000),
    ?assertEqual(<<>>, Errors),
    <<"listens: passed\n", Waited/binary>> = Said,
    {_, Listed} = deadlock_listed(<<"waits: faulted: deadlock\n">>, "Serves.waits", Waited),
    ?assertEqual(<<"2 cases, 1 failed\n">>, Listed).

%% A job run as streams_of/1 runs it, given Ms milliseconds to end: where
%% it has not ended by then, termination ends its run (report §8.6) and the
%% test fails, so that a run that waits for ever fails its test rather than
%% outliving it.
bounded_job(Args, Ms) ->
    Self = self(),
    {Job, MonitorRef} = spawn_monitor(fun() -> Self ! {self(), streams_of(Args)} end),
    receive
        {Job, Streams} ->
            receive {'DOWN', MonitorRef, process, Job, _} -> Streams end;
        {'DOWN', MonitorRef, process, Job, Reason} ->
            erlang:error({job_ended, Reason})
    after Ms ->
        ok = ern_rt:signal(sigterm),
        receive {'DOWN', MonitorRef, process, Job, _} -> ok end,
        erlang:error({job_waited_beyond, Ms, Args})
    end.

%% report §11.2, §6.9: every process a case started, directly or through
%% one it started, is killed as the case's process ends, however fast its
%% chain spawns: each of five cases starts a relay, whose every process
%% starts the next and returns, and the case after it finds no process of
%% the relay alive, by the spawn site `Process.status` gives. A spawn on
%% its way as the kill begins, its spawner killed or ended of itself,
%% starts nothing, though a look for the case's chain missed it. A
%% regression test, written before the fix, under which the module failed
%% in 20 runs of 20, a relay outliving its case
test_ends_a_relay_test() ->
    Dir = tmp(),
    File = write(Dir, "relays.ern",
                 "fn relay() : Unit = {\n"
                 "    let _ = spawn(relay);\n"
                 "    Unit\n"
                 "}\n"
                 "fn relaying() : Int =\n"
                 "    List.size(List.filter(Process.live(), fn(p) = match Process.status(p) {\n"
                 "        Some(status) -> String.startsWith(status.site, \"Relays.relay:\")\n"
                 "      | None -> false\n"
                 "    }))\n"
                 "fn starts(name : String) : Test.Case(Never) =\n"
                 "    Test.Case(name = name, run = fn() = {\n"
                 "        let _ = spawn(relay);\n"
                 "        Test.Passed\n"
                 "    })\n"
                 "fn finds(name : String) : Test.Case(Never) =\n"
                 "    Test.Case(name = name, run = fn() = Test.equal(relaying(), 0))\n"
                 "let one = starts(\"one\")\n"
                 "let afterOne = finds(\"none after one\")\n"
                 "let two = starts(\"two\")\n"
                 "let afterTwo = finds(\"none after two\")\n"
                 "let three = starts(\"three\")\n"
                 "let afterThree = finds(\"none after three\")\n"
                 "let four = starts(\"four\")\n"
                 "let afterFour = finds(\"none after four\")\n"
                 "let five = starts(\"five\")\n"
                 "let afterFive = finds(\"none after five\")\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    Said = iolist_to_binary([[Name, ": passed\nnone after ", Name, ": passed\n"]
                             || Name <- ["one", "two", "three", "four", "five"]]),
    ?assertEqual({0, <<Said/binary, "10 cases, 0 failed\n">>, <<>>},
                 streams_of(["test", filename:join(Dir, "relays.erc")])).

%% report §11.2, §11.8: a directory's job ends with one line for every
%% module's cases and the faults outside them, an initializer's own fault
%% among them, and none for each module; a job that ran no case writes
%% `no tests` alone, or nothing where an initializer's fault ended it; a
%% module two of whose tests have one name ends a directory's job at its
%% turn, as one that cannot be loaded does, the module after it not run
%% and no count written. Written before the code, which wrote no count and
%% went on past such a module
test_count_of_a_directory_test() ->
    Dir = tmp(),
    Passes = "export fn id(n : Int) : Int = n\n"
        "let same = Test.Case(name = \"same\", run = fn() = Test.equal(id(1), 1))\n",
    write(Dir, "faults/a.ern", Passes),
    write(Dir, "faults/b.ern",
          "export fn id(n : Int) : Int = n\n"
          "let broken = 1 / id(0)\n"
          "let same = Test.Case(name = \"same\", run = fn() = Test.equal(id(1), 1))\n"),
    write(Dir, "faults/c.ern",
          "type Watch = Gone(Down)\n"
          "export fn id(n : Int) : Int = n\n"
          "let started = spawn(fn() = { let _ = 1 / id(0); Unit })\n"
          "let waits = Test.Case(name = \"waits\", run = fn() : Test.Result receiving Watch = {\n"
          "    monitor(Process.fromAddress(started), Gone);\n"
          "    receive { Gone(_) -> Test.Passed }\n"
          "})\n"),
    write(Dir, "none/empty.ern", "export fn nothing() : Int = 0\n"),
    write(Dir, "twins/a.ern", Passes),
    write(Dir, "twins/b.ern",
          "export fn id(n : Int) : Int = n\n"
          "let one = Test.Case(name = \"twin\", run = fn() = Test.equal(id(1), 1))\n"
          "let two = Test.Case(name = \"twin\", run = fn() = Test.equal(id(1), 1))\n"),
    write(Dir, "twins/c.ern", Passes),
    in_directory(Dir, fun() ->
        [?assertEqual(0, ern_err(["build", Root])) || Root <- ["faults", "none", "twins"]],
        {1, Faulted, Errors} = streams_of(["test", "faults"]),
        ?assertEqual(<<"A\nsame: passed\nB\nC\nwaits: passed\n"
                       "2 cases, 0 failed, 2 faults outside a case\n">>, Faulted),
        ?assertEqual(<<"B.broken:2 faulted: division by zero\n"
                       "the process <process.N> of C.started:3 faulted: division by zero\n">>,
                     ern_helpers:unnumbered(untraced(Errors))),
        {1, <<>>, Broken} = streams_of(["test", "faults/b.erc"]),
        ?assertEqual(<<"B.broken:2 faulted: division by zero\n">>, untraced(Broken)),
        ?assertEqual({0, <<"no tests\n">>}, said(["test", "none/empty.erc"])),
        ?assertEqual({0, <<"no tests\n">>}, said(["test", "none"])),
        ?assertEqual({1, <<"A\nsame: passed\nB\nern test: two tests are named \"twin\"\n">>},
                     said(["test", "twins"]))
    end).

%% report §8.5, §11.2: a top-level binding that faults is reported under
%% its name and line by `ern run` and `ern test`, where `main`'s site and
%% the test runner's internal name stood. A regression test; the shell's
%% start is ern_shell_tests' faulting_binding_named
faulting_binding_named_test() ->
    Dir = tmp(),
    File = write(Dir, "init.ern", "fn zero() : Int = List.size([])\n\n"
                                  "let bad : Int = 1 / zero()\n\n"
                                  "export fn main() : Unit ="
                                  " Io.println(Int.toString(bad))\n\n"
                                  "let t : Test.Case(Never) =\n"
                                  "    Test.Case(name = \"one\", run = fn() = Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    Erc = filename:join(Dir, "init.erc"),
    ?assertEqual(1, ern_err(["run", Erc])),
    ?assertEqual(1, ern_err(["test", Erc])),
    Output = captured(),
    ?assertEqual(2, length(binary:matches(Output, <<"Init.bad:3 faulted: division by zero">>))),
    ?assertEqual(nomatch, binary:match(Output, <<"Init.main">>)),
    ?assertEqual(nomatch, binary:match(Output, <<"$tests">>)),
    %% a binding the host's own names collide with is named as written: a
    %% regression test, `record_info` was named `record_info$`
    Host = tmp(),
    HostFile = write(Host, "init.ern", "fn zero() : Int = List.size([])\n\n"
                                       "let record_info : Int = 1 / zero()\n\n"
                                       "export fn main() : Unit ="
                                       " Io.println(Int.toString(record_info))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Host, HostFile])),
    ?assertEqual(1, ern_err(["run", filename:join(Host, "init.erc")])),
    ?assertMatch({_, _}, said_text(<<"Init.record_info:3 faulted: division by zero">>)).

%% report §11.2, Appendix E.23: under `ern test` Os.arguments is the empty
%% list, and Os.exit faults the test that calls it and the run goes on.
%% Written after the code, it found that a test faulting at once was
%% reported twice, its line and a fault on standard error, since it could
%% fault before the runner knew it as the test that runs.
test_runner_os_test() ->
    Dir = tmp(),
    write(Dir, "src/checks.ern",
          "let none = Test.Case(name = \"none\", run = fn() =\n"
          "    if Os.arguments == [] then Test.Passed else Test.Failed(\"arguments\"))\n"
          "let exits = Test.Case(name = \"exits\", run = fn() = Os.exit(2))\n"
          "let later = Test.Case(name = \"later\", run = fn() = Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern_err(["test", Dir ++ "/build/checks.erc"])),
    ?assertEqual(<<"none: passed\nexits: faulted: exited with status 2\nlater: passed\n"
                   "3 cases, 1 failed\n">>,
                 untraced(captured())).

%% report §11.2: `ern test` writes a test's name as it writes a cause, its
%% control characters escaped. A regression test: the name reached the
%% terminal as it was
test_name_escaped_test() ->
    Dir = tmp(),
    write(Dir, "src/names.ern",
          "let t = Test.Case(name = \"red\\u{1b}[31mX\\nsecond\",\n"
          "             run = fn() = Test.Passed)\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["test", Dir ++ "/build/names.erc"])),
    ?assertEqual(<<"red\\u{1B}[31mX\\nsecond: passed\n1 case, 0 failed\n">>, captured()).

%% report §11, §11.2: `ern test` writes a test's name and a fault's cause
%% in Ernest's escape, a bidirectional control and a line or a paragraph
%% separator as `\u{...}`, as it writes a control character: U+202E is
%% written `\u{202E}`
test_bidirectional_escaped_test() ->
    Dir = tmp(),
    write(Dir, "src/turned.ern",
          "let t = Test.Case(name = \"a\\u{202e}b\",\n"
          "                  run = fn() = fault(\"c\\u{2028}d\\u{61c}e\"))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern_err(["test", Dir ++ "/build/turned.erc"])),
    ?assertEqual(<<"a\\u{202E}b: faulted: c\\u{2028}d\\u{61C}e\n1 case, 1 failed\n">>,
                 untraced(captured())).

%% report §11.2, Appendix E.23: the words after `ern run`'s file are the
%% program's, whatever they look like, and the job's options come before
%% the file; an argument that is not UTF-8, as the host gives one, is
%% refused by its position before anything runs; and `ern run` exits with
%% the status Os.exit gives. A regression test, written after the code; the
%% host's own forms of an argument are ern_integration_tests' to cover.
run_arguments_test() ->
    Dir = tmp(),
    write(Dir, "src/args.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Io.show(Os.arguments));\n"
          "    Os.exit(List.size(Os.arguments))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Erc = Dir ++ "/build/args.erc",
    ?assertEqual(3, ern(["run", "--load-path", Dir ++ "/build", Erc,
                         "--main", "x", "a b"])),
    ?assertEqual(1, ern_err(["run", Erc, "ok", {incomplete, "caf", <<16#e9>>}])),
    ?assertEqual(<<"[\"--main\", \"x\", \"a b\"]\nern run: argument 2 is not UTF-8\n">>,
                 captured()).

%% report §11, §11.2: `--` ends a job's options, and after `ern run`'s
%% file a `--` is the program's as every word there is. A regression test,
%% written after the code; and a word after `--` spelled as an option with
%% a value is a path, which the spelling check passed over too late
double_dash_test() ->
    Dir = tmp(),
    write(Dir, "src/args.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Io.show(Os.arguments));\n"
          "    Os.exit(List.size(Os.arguments))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", "--",
                         Dir ++ "/src"])),
    ?assertEqual(2, ern(["run", "--", Dir ++ "/build/args.erc", "--", "--main"])),
    ?assertEqual(<<"[\"--\", \"--main\"]\n">>, captured()),
    ?assertEqual({"ern build: --verbose=x: no such file or directory\n", 1},
                 standard_error_of(["build", "--", "--verbose=x"])).

%%
%% The launcher, report §12.5
%%

%% report §12.5, §11.2: a `--config-dir` after `ern run`'s file is the
%% program's word, so the launcher's first start, which answers the flags
%% a node's host boots with, runs no program: parsed as that start parses
%% it, the job has no configuration directory and answers none, the
%% program not run; and
%% through the launcher the program runs once, with the standard input it
%% is given. A regression test: the launcher read every word, and the
%% first start ran the program to its end, its effects made and its input
%% read, before the second ran it again with nothing left to read
program_config_dir_test() ->
    Dir = tmp(),
    write(Dir, "src/reads.ern",
          "export fn main() : Unit =\n"
          "    match Io.readLine() {\n"
          "        Some(line) -> Io.println(\"read: \" <> line)\n"
          "      | None -> Io.println(\"nothing to read\")\n"
          "    }\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Erc = Dir ++ "/build/reads.erc",
    persistent_term:put({ern_cli, flags}, true),
    try
        ?assertThrow({config_dir_flags, []}, ern(["run", Erc, "--config-dir", Dir]))
    after
        persistent_term:erase({ern_cli, flags})
    end,
    ?assertEqual(<<>>, captured()),
    ?assertEqual("read: secret\n",
                 os:cmd("printf 'secret\\n' | bin/ern run " ++ Erc ++ " --config-dir "
                        ++ Dir)).

%% bin/ern, report §12.5, §11.2: the launcher passes over the value of each
%% option of `ern run` that takes one as it looks for `--config-dir` among
%% the job's own words, so its list is held equal to the options the job's
%% usage gives a value, `--config-dir` aside. Written with the list
launcher_run_options_test() ->
    {Help, 0} = help_of("run"),
    {match, Usage} = re:run(Help, "\\[--([a-z-]+) [^]\\s]+\\]",
                            [global, {capture, all_but_first, list}]),
    {ok, Launcher} = file:read_file("bin/ern"),
    {match, [Line]} = re:run(Launcher, "^ *(--[a-z-]+(?: \\| --[a-z-]+)*)\\) value=1 ;;$",
                             [multiline, {capture, all_but_first, list}]),
    ?assertEqual(lists:sort([Name || [Name] <- Usage, Name =/= "config-dir"]),
                 lists:sort([Name || "--" ++ Name <- string:split(Line, " | ", all)])).

%% bin/ern, report §12.5, §11.2: the launcher's first start answers the
%% flags the host boots with for each job that may start a carrier, `ern
%% run`, `ern test` and `ern shell` given `--config-dir`, and the launcher
%% gives them to the second start; the limits `ernest.conf` names are among
%% them, `+P` the processes and `+Q` the ports, each the least power of two
%% at or above the number given. A regression test, written after the code;
%% what the host then holds is ern_nodes_tests' limits/1. The launcher runs
%% both starts (launched/1), so the test does not cover the first start's
%% line as it writes it, only what the launcher reads of it.
node_limit_flags_test() ->
    {Node, Erc} = limited_node(),
    [begin
         {_, Second} = launched(Words),
         ?assertEqual({Words, []},
                      {Words, [Flags || Flags <- ["\n-proto_dist\nern_tls\n", "\n+P\n65536\n",
                                                  "\n+Q\n8192\n"],
                                        string:find(Second, Flags) =:= nomatch]})
     end || Words <- ["run --config-dir " ++ Node ++ " " ++ Erc,
                      "test --config-dir " ++ Node ++ " " ++ Erc,
                      "shell --config-dir " ++ Node]].

%% bin/ern, report §12.5, §12: the launcher's first start, which runs no
%% program, boots its host with one scheduler of each kind, a normal, a
%% dirty CPU and a dirty IO one, as the host counts them. A regression
%% test, written after the code: the first start's host had one of each
%% for every processor, whose waking made each start several times slower
%% on a busy machine, and node_limit_flags_test, which waits on three,
%% passed EUnit's limit. It does not cover the time a start takes.
first_start_runs_one_scheduler_test() ->
    {Node, Erc} = limited_node(),
    ?assertMatch({"[1,1,1]", _}, launched("run --config-dir " ++ Node ++ " " ++ Erc)).

%% A node's configuration directory whose `ernest.conf` names limits, and a
%% program that does nothing, built.
limited_node() ->
    Dir = tmp(),
    Node = filename:join(Dir, "node"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Node])),
    Conf = filename:join(Node, "ernest.conf"),
    ok = file:write_file(Conf, json:encode((conf_of(Node))#{<<"limits">> =>
                                                                 #{<<"processes">> => 50000,
                                                                   <<"ports">> => 4097}})),
    write(Dir, "src/waits.ern", "export fn main() : Unit = Unit\n"),
    ?assertEqual(0, ern_err(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {Node, Dir ++ "/build/waits.erc"}.

%% bin/ern given Words, with a stand-in for erl first on its path. For the
%% first start the stand-in runs the host, which writes its schedulers of
%% each kind as it boots; for the second it writes the words it was given,
%% one a line, and runs nothing. Answers the schedulers, `[1,1,1]` for one
%% of each, and the second start's words, each line ended.
launched(Words) ->
    Dir = tmp(),
    Counts = filename:join(Dir, "schedulers"),
    Second = filename:join(Dir, "second"),
    Counted = "file:write_file(\"" ++ Counts ++ "\", io_lib:format(\"~w\","
              " [[erlang:system_info(Kind) || Kind <- [schedulers, dirty_cpu_schedulers,"
              " dirty_io_schedulers]]]))",
    StandIn = write(Dir, "erl", ["#!/bin/sh\n"
                                 "case \" $* \" in\n"
                                 "    *\" -run ern_cli config_dir_flags \"*)\n"
                                 "        exec ", os:find_executable("erl"), " -eval '",
                                 Counted, "' \"$@\" ;;\n"
                                 "esac\n"
                                 "printf '%s\\n' \"$@\" > ", Second, "\n"]),
    ok = file:change_mode(StandIn, 8#755),
    ?assertEqual({Words, ""}, {Words, os:cmd("PATH=" ++ Dir ++ ":$PATH bin/ern " ++ Words
                                             ++ " < /dev/null")}),
    {ok, Schedulers} = file:read_file(Counts),
    {ok, Given} = file:read_file(Second),
    {binary_to_list(Schedulers), "\n" ++ binary_to_list(Given)}.

%% bin/ern, report §12.5, §11: the launcher's first start writes the flags
%% alone on standard output, whatever the host logs as it works: a process
%% beside it logs a warning once the first start has begun its work, which
%% the host's trace of its call that sets its flag shows, and standard
%% output holds the flags' one line. A regression test, written after the
%% code: the first start kept the host's own log handler, which writes on
%% standard output, and a warning before the flags made the launcher drop
%% every flag. It does not cover what the host logs as it boots, before the
%% first start begins.
first_start_writes_the_flags_alone_test() ->
    Dir = tmp(),
    Node = filename:join(Dir, "node"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Node])),
    write(Dir, "src/waits.ern", "export fn main() : Unit = Unit\n"),
    ?assertEqual(0, ern_err(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    %% the warning waits for the first start's call that sets the flag,
    %% which the host's trace of the call tells it
    Warns = "W = spawn(fun() -> receive {trace, _, call, _} -> logger:warning(\"a warning\") end"
            " end), 1 = erlang:trace_pattern({persistent_term, put, 2},"
            " [{[{ern_cli, flags}, true], [], []}], [global]),"
            " erlang:trace(all, true, [call, {tracer, W}])",
    Flags = os:cmd("ERL_CRASH_DUMP_SECONDS=0 erl +B +S 1:1 +SDcpu 1:1 +SDio 1"
                   " -boot no_dot_erlang -noshell -noinput"
                   " -pa build/toolchain/*/ebin -pa build/shared/ebin -pa build/nodes/ebin"
                   " -pa build/runtime/ebin -pa build/shell/ebin"
                   " -eval '" ++ Warns ++ "' -run ern_cli config_dir_flags -extra run --config-dir "
                   ++ Node ++ " " ++ Dir ++ "/build/waits.erc < /dev/null 2> /dev/null"),
    ?assertMatch({"ern-config-dir-flags '-proto_dist'" ++ _, nomatch},
                 {Flags, string:find(Flags, "\n")}).

%%
%% The build's order, recompiling and the sweep, report §11.1
%%

%% report §4.1, §11.1: a module cycle is an error naming the modules
module_cycle_test() ->
    Dir = tmp(),
    write(Dir, "a.ern", "export fn f() : Int = B.g()\n"),
    write(Dir, "b.ern", "export fn g() : Int = A.f()\n"),
    ?assertEqual(1, ern(["build", "--build-root", Dir ++ "/build", Dir])).

%% report §4.1, §11.1: a module cycle refused leaves nothing behind in the
%% process that compiled. A regression test: the graph the order is found
%% in was left undeleted when the cycle was refused, a table each time,
%% which a shell that compiles on `:load` would keep for the session
module_cycle_leaves_no_table_test() ->
    Dir = tmp(),
    write(Dir, "a.ern", "export fn f() : Int = B.g()\n"),
    write(Dir, "b.ern", "export fn g() : Int = A.f()\n"),
    Args = ["--build-root", Dir ++ "/build", Dir],
    ?assertEqual(1, build_err(Args)),
    Tables = length(ets:all()),
    ?assertEqual(1, build_err(Args)),
    ?assertEqual(Tables, length(ets:all())).

%% report §11.1: a build reads each file of the standard library at most
%% once, and builds the prelude's environment at most once, however many
%% modules it checks, and none at all where the host holds them from an
%% earlier job. Counted by a trace of the build's process, of each read of
%% a file and each build of the environment, and not by time. A regression
%% test: the build read every file of the library about five times a
%% module, and built the environment again for each module it checked
stdlib_read_once_a_build_test() ->
    Dir = tmp(),
    write(Dir, "src/first.ern", "export fn value(n : Int) : Int = List.size(List.reverse([n]))\n"),
    write(Dir, "src/second.ern", "export fn value(n : Int) : Int = First.value(n) + 1\n"),
    write(Dir, "src/third.ern",
          "export fn shown(n : Int) : String = Int.toString(Second.value(n))\n"),
    Stdlib = ern_prelude:stdlib_directory(),
    Self = self(),
    Counter = spawn(fun() -> traced_calls(#{}) end),
    Session = trace:session_create(?MODULE, Counter, []),
    try
        {module, _} = code:ensure_loaded(ern_typecheck),
        [1 = trace:function(Session, MFA, true, [local])
         || MFA <- [{file, read_file, 1}, {file, read_file, 2},
                    {ern_typecheck, prelude_env, 0}]],
        1 = trace:process(Session, Self, true, [call, set_on_spawn]),
        ?assertEqual(0, build_err(["--build-root", Dir ++ "/build", Dir ++ "/src"])),
        1 = trace:process(Session, Self, false, [call, set_on_spawn]),
        Delivered = erlang:trace_delivered(all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Counter ! {calls, Self},
        Calls = receive {calls, Counter, Counted} -> Counted end,
        ?assert(filelib:is_regular(Dir ++ "/build/third.erc")),
        ?assertMatch({[], Built} when Built =< 1,
                     {[{File, Count} || {{read, File}, Count} <- maps:to_list(Calls),
                                        filename:dirname(File) =:= Stdlib, Count > 1],
                      maps:get(prelude_env, Calls, 0)})
    after
        trace:session_destroy(Session),
        exit(Counter, kill)
    end.

%% The calls a trace sends, each read of a file by its path and each build
%% of the prelude's environment, counted until the test asks for them.
traced_calls(Calls) ->
    Counted = fun(Call) -> maps:update_with(Call, fun(Count) -> Count + 1 end, 1, Calls) end,
    receive
        {trace, _, call, {file, read_file, [File | _]}} ->
            traced_calls(Counted({read, filename:absname(File)}));
        {trace, _, call, {ern_typecheck, prelude_env, []}} ->
            traced_calls(Counted(prelude_env));
        {calls, Asker} ->
            Asker ! {calls, self(), Calls}
    end.

%% Three roots: lib holds B, src holds A, which uses B, built into build,
%% and earlier holds an A that uses nothing. B is compiled first alone, and
%% A against it.
load_path_cycle_roots(Dir) ->
    [Library, Source, Build, Earlier] =
        [filename:join(Dir, Leaf) || Leaf <- ["lib", "src", "build", "earlier"]],
    write(Library, "b.ern", "export fn twice(x : Int) : Int = x * 2\n"),
    ?assertEqual(0, build_err(["--source-root", Library, Library])),
    write(Source, "a.ern", "export fn main() : Unit = Io.println(Int.toString(B.twice(2)))\n"),
    ?assertEqual(0, build_err(["--source-root", Source, "--build-root", Build, "--load-path",
                               Library, Source])),
    write(Earlier, "a.ern", "export fn main() : Unit = Io.println(\"earlier\")\n"),
    ?assertEqual(0, build_err(["--source-root", Earlier, Earlier])),
    write(Library, "b.ern", "export fn twice(x : Int) : Int = x * 2\n\n"
                            "export fn run() : Unit = A.main()\n"),
    {Library, Source, Build, Earlier}.

%% report §11.1, §4.1: a cycle through the load path's modules is refused
%% as one among the sources is, naming its modules, and no build holds one:
%% B, which uses A, is refused against the A of build, which uses B, and A
%% is refused against that B once B is compiled against an A that does
%% not. A regression test, written after the fix: both builds were made,
%% the build reading no dependency a load-path module records
load_path_cycle_refused_test() ->
    {Library, Source, Build, Earlier} = load_path_cycle_roots(tmp()),
    ?assertEqual(1, build_err(["--source-root", Library, "--load-path", Build, Library])),
    ?assertEqual(0, build_err(["--source-root", Library, "--load-path", Earlier, Library])),
    ?assertEqual(1, build_err(["--source-root", Source, "--build-root", Build, "--load-path",
                               Library, Source])),
    ?assertEqual(<<"ern build: module cycle: A, B\nern build: module cycle: A, B\n">>,
                 captured()).

%% report §11.1, §11.2, §4.1: `ern run` of a module whose files hold a cycle,
%% each compiled against another form of the other, which no build saw
%% whole, refuses it as `ern build` does before anything runs. A regression
%% test, written after the fix: the run loaded the modules for ever, one
%% using the other, and never ended; eunit's time bounds the test
run_of_a_load_path_cycle_refused_test() ->
    {Library, _Source, Build, Earlier} = load_path_cycle_roots(tmp()),
    ?assertEqual(0, build_err(["--source-root", Library, "--load-path", Earlier, Library])),
    ?assertEqual(1, ern_err(["run", "--load-path", Library, filename:join(Build, "a.erc")])),
    ?assertEqual(<<"ern run: module cycle: A, B\n">>, captured()).

%% report §11.1: a module is recompiled when its source, a dependency's
%% interface, the hash of a definition its forms reference, the standard
%% library's interfaces, or the compiler changed, and not when a
%% dependency's bodies changed only where its forms reference nothing
recompile_rule_test() ->
    Dir = pair(tmp()),
    write(Dir, "src/net/http.ern",
          "export type Request = Request(method : String, path : String)\n"
          "export fn parse(s : String) : Option(Request) =\n"
          "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\")) else None\n"
          "export fn version() : Int = 1\n"),
    Args = ["--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(["build" | Args])),
    {ok, Main1} = file:read_file(Dir ++ "/build/main.erc"),
    {ok, Http1} = file:read_file(Dir ++ "/build/net/http.erc"),
    %% nothing changed: nothing rewritten
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Main1}, file:read_file(Dir ++ "/build/main.erc")),
    %% a body change in the dependency that the dependent's forms do not
    %% name: it is rebuilt, its dependent is not
    write(Dir, "src/net/http.ern",
          "export type Request = Request(method : String, path : String)\n"
          "export fn parse(s : String) : Option(Request) =\n"
          "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\")) else None\n"
          "export fn version() : Int = 2\n"),
    ?assertEqual(0, ern(["build" | Args])),
    {ok, Http2} = file:read_file(Dir ++ "/build/net/http.erc"),
    ?assertNotEqual(Http1, Http2),
    ?assertEqual({ok, Main1}, file:read_file(Dir ++ "/build/main.erc")),
    %% a body change to what the dependent's forms name changes its hash:
    %% the dependent is rebuilt, its forms naming the new hash (Appendix H)
    write(Dir, "src/net/http.ern",
          "export type Request = Request(method : String, path : String)\n"
          "export fn parse(s : String) : Option(Request) =\n"
          "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\"))\n"
          "    else if s == \"\" then None else None\n"
          "export fn version() : Int = 2\n"),
    ?assertEqual(0, ern(["build" | Args])),
    {ok, Main2} = file:read_file(Dir ++ "/build/main.erc"),
    ?assertNotEqual(Main1, Main2),
    {ok, Http3} = file:read_file(Dir ++ "/build/net/http.erc"),
    {ok, #recorded{definitions = HttpDefinitions}} = ern_canonical:read(Http3),
    {ok, #{references := References}} = ern_interface:read(Main2),
    ?assertEqual(lists:sort([{QualifiedName, Hash}
                             || #definition{qualified_name = QualifiedName, hash = Hash}
                                    <- HttpDefinitions,
                                lists:member(lists:last(QualifiedName), [parse, 'Request'])]),
                 References),
    {ok, #recorded{definitions = MainDefinitions}} = ern_canonical:read(Main2),
    ?assertMatch([#definition{qualified_name = ['Main', main]}], MainDefinitions),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Main2}, file:read_file(Dir ++ "/build/main.erc")),
    %% an interface change in the dependency: the dependent is rebuilt
    write(Dir, "src/net/http.ern",
          "export type Request = Request(method : String, path : String)\n"
          "export fn parse(s : String) : Option(Request) =\n"
          "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\"))\n"
          "    else if s == \"\" then None else None\n"
          "export fn version() : String = \"2\"\n"),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertNotEqual({ok, Main2}, file:read_file(Dir ++ "/build/main.erc")),
    {ok, Main3} = file:read_file(Dir ++ "/build/main.erc"),
    %% a module built against other standard library interfaces is rebuilt
    ok = file:write_file(Dir ++ "/build/main.erc",
                         ern_helpers:forge(Main3,
                                           fun(Chunk) -> Chunk#{stdlib => <<"another">>} end)),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Main3}, file:read_file(Dir ++ "/build/main.erc")),
    %% a module built by another version of ern is rebuilt
    ok = file:write_file(Dir ++ "/build/main.erc",
                         ern_helpers:forge(Main3,
                                           fun(Chunk) -> Chunk#{compiler => <<"0.0.0">>} end)),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Main3}, file:read_file(Dir ++ "/build/main.erc")),
    %% and one built by another build of this version, whose code changed: a
    %% regression test, since the version alone was compared and a changed
    %% compiler kept what it had built before
    ok = file:write_file(Dir ++ "/build/main.erc",
                         ern_helpers:forge(Main3,
                                           fun(Chunk) -> Chunk#{compiler => <<?VERSION>>} end)),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertEqual({ok, Main3}, file:read_file(Dir ++ "/build/main.erc")).

%% report §8.7: a run holds every definition of its build in the code
%% table, each found by its identity in the unit and the function that hold
%% it, as the unit's chunk of canonical forms names it, and the standard
%% library's with them; a foreign declaration's module is found by its
%% qualified name in the units the code of the unit that names it calls,
%% the module's own and those it calls, a unit of the standard library
%% calling none the walk follows. A regression test, written after the
%% code; the spawn by identity that reads the table is ern_peer_tests' and
%% ern_nodes_tests'.
code_table_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern",
          "export type Shape = Square(Int) | Rect(w : Int, h : Int)\n"
          "export fn area(shape : Shape) : Int = match shape {\n"
          "    Square(side) -> side * side\n"
          "  | Rect(=w, =h) -> w * h\n"
          "}\n"
          "fn even(n : Int) : Bool = if n == 0 then true else odd(n - 1)\n"
          "fn odd(n : Int) : Bool = if n == 0 then false else even(n - 1)\n"
          "export fn isEven(n : Int) : Bool = even(n)\n"
          "export let unit : Shape = Square(1)\n"
          "export foreign fn sum(list : List(Int)) : Int = \"lists:sum/1\"\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(Io.show(Geo.Shape.area(Geo.Shape.unit)))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    Held = fun(Unit, File) ->
                   {ok, Beam} = file:read_file(Dir ++ "/build/" ++ File),
                   {ok, #recorded{definitions = Definitions}} = ern_canonical:read(Beam),
                   [{Definition, Unit} || Definition <- Definitions]
           end,
    Definitions = Held('ern@geo@shape', "geo/shape.erc") ++ Held('ern@main', "main.erc"),
    ?assertEqual(7, length(Definitions)),
    [Main] = [Hash
              || {#definition{qualified_name = ['Main', main], hash = Hash}, _} <- Definitions],
    %% report §11.1: the unit names its functions by their number
    {MainFunction, 0} = ern_code:function('ern@main', ['Main', main]),
    #held_function{unit = 'ern@main', function = MainFunction, arity = 0,
                   reach = {MainBindings, []}} = ern_code:spawnable({hash, Main}),
    lists:foreach(
      fun({#definition{kind = function, hash = Hash}, Unit}) ->
              #held_function{unit = Unit, function = Function, arity = Arity} =
                  ern_code:spawnable({hash, Hash}),
              ?assert(lists:member({Function, Arity}, Unit:module_info(functions)));
         %% the binding main reads, by its identity, in main's reach
         ({#definition{qualified_name = QualifiedName, kind = binding, hash = Hash}, _}) ->
              ?assertEqual([{QualifiedName, Hash}], MainBindings);
         ({#definition{kind = type, hash = Hash}, _}) ->
              ?assertEqual(none, ern_code:spawnable({hash, Hash}))
      end, Definitions),
    Called = ern_code:called('ern@main'),
    ?assertMatch(#{'ern@main' := true, 'ern@geo@shape' := true}, Called),
    ?assertMatch([{_, lists, sum}], ern_code:foreign(Called, ['Geo', 'Shape', sum])),
    %% the standard library's definitions, which its units hold as a
    %% program's do
    {ok, ListBeam} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "list.erc")),
    {ok, #recorded{definitions = ListDefinitions}} = ern_canonical:read(ListBeam),
    [Map] = [Hash || #definition{qualified_name = ['List', map], hash = Hash} <- ListDefinitions],
    {MapFunction, 2} = ern_code:function('ern@list', ['List', map]),
    ?assertMatch(#held_function{unit = 'ern@list', function = MapFunction, arity = 2},
                 ern_code:spawnable({hash, Map})).

%% report §8.7, §11.1, Appendix H: a library under its own root is hashed as
%% a program's code is, and a program built against it with --load-path
%% names its definitions by the hashes its `.erc` holds; so do the
%% libraries the repository builds, `Markdown` naming `Ansi`'s
library_hashed_test() ->
    Dir = tmp(),
    write(Dir, "lib/util.ern", "export fn twice(n : Int) : Int = n * 2\n"),
    write(Dir, "app/main.ern", "export fn main() : Unit = "
                               "Io.println(Io.show(Util.twice(21)))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/lib-build", Dir ++ "/lib"])),
    ?assertEqual(0, ern(["build", "--load-path", Dir ++ "/lib-build", "--build-root",
                         Dir ++ "/app-build", Dir ++ "/app"])),
    {ok, Util} = file:read_file(Dir ++ "/lib-build/util.erc"),
    {ok, Main} = file:read_file(Dir ++ "/app-build/main.erc"),
    {ok, #recorded{definitions = [#definition{qualified_name = ['Util', twice], hash = Twice}]}} =
        ern_canonical:read(Util),
    {ok, #recorded{definitions = [#definition{form = Form}]}} = ern_canonical:read(Main),
    <<131, Named/binary>> = term_to_binary({hash, Twice}),
    ?assertMatch({_, _}, binary:match(term_to_binary(Form), Named)),
    {ok, #{references := [{['Util', twice], Twice}]}} = ern_interface:read(Main),
    Read = fun(ErlangModule) ->
                   {ok, File} = ern_code:own_file(ErlangModule),
                   {ok, Bytes} = file:read_file(File),
                   Bytes
           end,
    {ok, #recorded{definitions = AnsiDefinitions}} = ern_canonical:read(Read('ern@ansi')),
    {ok, #{references := References}} = ern_interface:read(Read('ern@markdown')),
    Ansi = [Reference || {['Ansi' | _], _} = Reference <- References],
    ?assertNotEqual([], Ansi),
    ?assertEqual([], Ansi -- [{QualifiedName, Hash}
                              || #definition{qualified_name = QualifiedName, hash = Hash}
                                     <- AnsiDefinitions]).

%% report §11.2, Appendix H: a module the shell compiles from its source, as
%% `:load` does, holds its forms and hashes as a built one does, a module
%% it uses named by the hash the session holds
shell_load_hashed_test() ->
    Dir = tmp(),
    write(Dir, "geo.ern", "export fn area(w : Int, h : Int) : Int = w * h\n"),
    write(Dir, "room.ern", "export fn floor() : Int = Geo.area(3, 4)\n"),
    LoadPath = ern_build:load_path_of([Dir]),
    %% each source as the shell's load finds it (ern_build:source_module/4)
    Found = fun(Name) ->
                    {{ok, Module}, _} =
                        ern_build:source_module(ern_build:module_of(Dir ++ "/" ++ Name, Dir), Dir,
                                                LoadPath, #{}),
                    Module
            end,
    {ok, ['Geo'], Geo, _} = ern_build:compile_source(Found("geo.ern"), Dir, LoadPath, #{}, #{},
                                                     own),
    {ok, #{interface := GeoInterface}} = ern_interface:read(Geo),
    {ok, ['Room'], Room, _} = ern_build:compile_source(Found("room.ern"), Dir, LoadPath,
                                                       #{['Geo'] => GeoInterface}, #{}, own),
    {ok, #recorded{definitions = [#definition{hash = Area}]}} = ern_canonical:read(Geo),
    ?assertEqual(Area, maps:get(['Geo', area], ern_interface:identities(GeoInterface))),
    {ok, #{references := [{['Geo', area], Area}]}} = ern_interface:read(Room),
    {ok, #recorded{definitions = [#definition{qualified_name = ['Room', floor]}]}} =
        ern_canonical:read(Room).

%% report §11.1: a module is recompiled when the code of the compiler that
%% built it changed, so the modules hashed are every module of the toolchain
%% that the compiling modules call. A regression test: six were left out,
%% and a change to one of them, `ern_docs` among them, left every .erc
%% current. The build is a module of its own, `ern_build`, whose calls are
%% followed too; `ern_cli`'s other jobs, which call the runtime and the
%% shell, are not hashed, so a change to them recompiles nothing
compiler_modules_closed_test() ->
    Modules = ern_build:compiler_modules(),
    ?assertNot(lists:member(ern_cli, Modules)),
    Called = lists:usort([Callee || Module <- Modules, Callee <- calls(Module)]),
    ?assertEqual([], Called -- Modules).

%% report §11.1: the build of the compiler a .erc records is one, whether
%% the job that wrote it had loaded the compiler's code or found every
%% module current and loaded none of it: a module's file digests as its
%% loaded code does. A regression test, written when a build that compiles
%% nothing came to digest the files of the modules it does not load.
%% Under a measure of the tests' cover, which loads each module compiled
%% for the measure from the path of its file, the two differ, and the test
%% holds nothing
compiler_digest_of_its_files_test() ->
    case os:getenv("ERN_COVER_DIR") of
        false ->
            ?assertEqual([], [Module || Module <- ern_build:compiler_modules(),
                                        {ok, {_, Digest}} <- [beam_lib:md5(code:which(Module))],
                                        Digest =/= Module:module_info(md5)]);
        _ ->
            ok
    end.

%% The modules of the toolchain that Module calls, from its imports.
calls(Module) ->
    {ok, {_, [{imports, Imports}]}} = beam_lib:chunks(code:which(Module), [imports]),
    lists:usort([Callee || {Callee, _, _} <- Imports, lists:prefix("ern_", atom_to_list(Callee))]).

%% report §11.1: the sweep removes .erc files whose source is gone and
%% directories left empty; single-file mode does not sweep
sweep_test() ->
    Dir = pair(tmp()),
    Args = ["--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(["build" | Args])),
    write(Dir, "src/main.ern", hello()),
    ok = file:delete(Dir ++ "/src/net/http.ern"),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         "--build-root", Dir ++ "/build", Dir ++ "/src/main.ern"])),
    ?assert(filelib:is_regular(Dir ++ "/build/net/http.erc")),
    ?assertEqual(0, ern(["build" | Args])),
    ?assertNot(filelib:is_dir(Dir ++ "/build/net")),
    ?assert(filelib:is_regular(Dir ++ "/build/main.erc")).

%% report §11.1: the sweep keeps a .erc whose source lies outside the source
%% root, one it cannot read, a directory that was empty before, and what lies
%% under a dot name. A regression test: it removed a library's module the
%% build had just compiled against, every empty directory, and a .git of
%% empty directories; it does not cover a .erc of an earlier build that
%% reads but records no path
sweep_keeps_what_no_build_wrote_test() ->
    Dir = tmp(),
    BuildRoot = Dir ++ "/build",
    write(Dir, "lib/util.ern", "export fn f() : Int = 1\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit =\n"
                               "    Io.println(Int.toString(Util.f()))\n"),
    write(Dir, "build/old.erc", "not a module\n"),
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, Dir ++ "/lib"])),
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, "--load-path", BuildRoot,
                         Dir ++ "/src"])),
    ?assert(filelib:is_regular(BuildRoot ++ "/util.erc")),
    ?assert(filelib:is_regular(BuildRoot ++ "/old.erc")),
    %% built in place, the build tree is the source tree
    ok = filelib:ensure_path(Dir ++ "/src/empty"),
    ok = filelib:ensure_path(Dir ++ "/src/.git/refs/tags"),
    ?assertEqual(0, ern(["build", "--load-path", BuildRoot, Dir ++ "/src"])),
    ?assert(filelib:is_dir(Dir ++ "/src/empty")),
    ?assert(filelib:is_dir(Dir ++ "/src/.git/refs/tags")).

%% report §11.1: the sweep does not follow a symbolic link. A regression
%% test: it deleted through a link to a directory, then exited with status
%% 70 removing the link as a directory
sweep_follows_no_link_test() ->
    Dir = pair(tmp()),
    Args = ["--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(["build" | Args])),
    ok = file:rename(Dir ++ "/build/net", Dir ++ "/elsewhere"),
    ok = file:make_symlink(Dir ++ "/elsewhere", Dir ++ "/build/net"),
    write(Dir, "src/main.ern", hello()),
    ok = file:delete(Dir ++ "/src/net/http.ern"),
    ?assertEqual(0, ern(["build" | Args])),
    ?assert(filelib:is_regular(Dir ++ "/elsewhere/http.erc")).

%% report §11.1: directory mode passes over a symbolic link to a directory.
%% A regression test: a link to the tree's parent was followed until the
%% host's atom limit, status 70, and each lap overwrote the module's .erc
%% with one of another namespace
sources_follow_no_link_test() ->
    Dir = tmp(),
    write(Dir, "src/util.ern", "export fn f() : Int = 1\n"),
    ok = file:make_symlink("..", Dir ++ "/src/loop"),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    {ok, Beam} = file:read_file(Dir ++ "/src/util.erc"),
    {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
    ?assertEqual(['Util'], Namespace).

%% report §11.1: a stale .erc is no module, and a module that uses it is an
%% error. A regression test: the build compiled against it, then swept it,
%% and the program it had built could not load
stale_erc_is_no_module_test() ->
    Dir = pair(tmp()),
    BuildRoot = Dir ++ "/build",
    %% a load path names a directory that is there (§11.7)
    ok = filelib:ensure_path(BuildRoot),
    Args = ["--build-root", BuildRoot, "--load-path", BuildRoot, Dir ++ "/src"],
    ?assertEqual(0, build_err(Args)),
    ok = file:delete(Dir ++ "/src/net/http.ern"),
    ?assertEqual(1, build_err(Args)),
    ?assertMatch({_, _}, said_text(list_to_binary("no module Net.Http, which Main names: "
                                                  ++ BuildRoot
                                                  ++ "/net/http.erc was compiled from "
                                                  ++ Dir ++ "/src/net/http.ern,"
                                                  " which is not there"))),
    ?assert(filelib:is_regular(BuildRoot ++ "/net/http.erc")).

%% report §11.1: a module is recompiled when the path from the build root to
%% its source changed, so that a moved source tree's modules record where
%% their sources now are
recompile_on_moved_source_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    {ok, Before} = file:read_file(Dir ++ "/build/main.erc"),
    ok = file:rename(Dir ++ "/src", Dir ++ "/moved"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/moved"])),
    {ok, After} = file:read_file(Dir ++ "/build/main.erc"),
    ?assertNotEqual(Before, After),
    {ok, #{source_path := Path}} = ern_interface:read(After),
    ?assertEqual(<<"../moved/main.ern">>, Path).

%% report §11.1: --emit-erl writes the Erlang source and no .erc
emit_erl_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--emit-erl", "--build-root", Dir ++ "/build",
                         Dir ++ "/src"])),
    {ok, Source} = file:read_file(Dir ++ "/build/net/http.erl"),
    ?assertMatch({_, _}, binary:match(Source, <<"-module(ern@net@http).">>)),
    %% report §11.5: its first line names the source as a path from the
    %% working directory; a regression test of the name alone
    Header = iolist_to_binary(["%% Generated by ern build from ",
                               ern_job:shown(Dir ++ "/src/net/http.ern"), "\n"]),
    ?assertMatch({0, _}, binary:match(Source, Header)),
    ?assertNot(filelib:is_regular(Dir ++ "/build/net/http.erc")),
    ?assertEqual(1, ern(["build", "--emit", "asm", Dir ++ "/src"])).

%% report §11.1, §8.5: a top-level binding whose initializer is a ground
%% term, a literal, a negated number literal, a constructor applied to
%% ground terms or a list of tuples of them, is compiled to its value where
%% it is read, in its own module and in a dependent, through the interface;
%% one computed, `1024 * 1024`, and one that holds a lambda are read
%% through their getters, which every binding keeps; the program runs as it
%% did; and a dependent is compiled again where such a value has changed.
%% Written after the code, so a regression test; what the host keeps in
%% its literal area is the bench's to measure, not this test's
ground_binding_test() ->
    Dir = tmp(),
    Consts = fun(Limit) ->
                     ["export type Point = Point(x : Int, y : Int)\n\n"
                      "export let limit = ", Limit, "\n\n"
                      "export let prompt = \"> \"\n\n"
                      "export let origin = Point(x = 0, y = 0)\n\n"
                      "export let pairs = [#(1, \"a\")]\n\n"
                      "export let below = -0.0\n\n"
                      "export let size = 1024 * 1024\n\n"
                      "export let same = fn(x) = x\n\n"
                      "export fn doubled() : Int = limit + size\n"]
             end,
    write(Dir, "src/consts.ern", Consts("16777216")),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = {\n"
          "    Io.println(Io.show(Consts.limit));\n"
          "    Io.println(Consts.prompt);\n"
          "    Io.println(Io.show(Consts.origin));\n"
          "    Io.println(Io.show(Consts.pairs));\n"
          "    Io.println(Io.show(Consts.below));\n"
          "    Io.println(Io.show(Consts.size));\n"
          "    Io.println(Io.show(Consts.same(7)));\n"
          "    Io.println(Io.show(Consts.doubled()))\n"
          "}\n"),
    ?assertEqual(0, ern(["build", "--emit-erl", "--build-root", Dir ++ "/erl",
                         Dir ++ "/src"])),
    {ok, Emitted} = file:read_file(Dir ++ "/erl/consts.erl"),
    {ok, Main} = file:read_file(Dir ++ "/erl/main.erl"),
    %% limit is '$2', size '$7' and same '$8', by their positions (§11.1)
    ?assertMatch({_, _}, binary:match(Emitted, <<"'$9'() -> 16777216 + '$7'().">>)),
    ?assertMatch({_, _}, binary:match(Emitted,
                                      <<"'$2'() -> ern_rt:binding({ern@consts, '$2'}).">>)),
    [?assertMatch({_, _}, binary:match(Main, Read))
     || Read <- [<<"ern_io:show(16777216, int)">>, <<"(<<\"> \">>)">>, <<"{'Point', 0, 0}">>,
                 <<"[{1, <<\"a\">>}]">>, <<"ern_io:show(0.0, float)">>, <<"ern@consts:'$7'()">>,
                 <<"ern@consts:'$8'()">>]],
    [?assertEqual(nomatch, binary:match(Main, <<"ern@consts:'$", Getter, "'()">>))
     || Getter <- "23456"],
    Build = ["build", "--build-root", Dir ++ "/build", Dir ++ "/src"],
    ?assertEqual(0, ern(Build)),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    write(Dir, "src/consts.ern", Consts("5")),
    ?assertEqual(0, ern(Build)),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    Rest = <<"> \nConsts.Point(x = 0, y = 0)\n[#(1, \"a\")]\n0.0\n1048576\n7\n">>,
    ?assertEqual(<<"16777216\n", Rest/binary, "17825792\n5\n", Rest/binary, "1048581\n">>,
                 captured()).

%% report §11.1: --emit-erl writes a module whose strings hold characters
%% beyond Latin-1, as Erlang's source is, in UTF-8. A regression test: the
%% source was written as a list of characters, which fails beyond 255.
emit_erl_unicode_test() ->
    Dir = tmp(),
    File = write(Dir, "dots.ern", "export fn dot() : String = \"\\u{2022}\"\n"),
    ?assertEqual(0, ern(["build", "--emit-erl", "--source-root", Dir, File])),
    {ok, Source} = file:read_file(filename:join(Dir, "dots.erl")),
    ?assertMatch({_, _}, binary:match(Source, <<"\x{2022}"/utf8>>)).

%% report §11.1: `ern build --verbose` says on standard error, a line each
%% as it decides it, the source root and the build root it took, each
%% module outside the source root it read, once though two modules use it,
%% each module it compiled, and each stale .erc it removed, every path from
%% the working directory (§11.5); a module found current is not named, so
%% a build with nothing to compile says the roots and the module it read.
%% Standard output holds nothing. Written after the code, so a regression
%% test. Not covered: a module read from the build root in single-file
%% mode, which the same line names
verbose_build_test() ->
    Dir = verbose_tree(tmp()),
    in_directory(Dir, fun() ->
        Build = ["build", "--verbose", "--build-root", "build", "--load-path", "lib", "src"],
        Roots = ["source root src", "build root build", "read Store from lib/store.erc"],
        ?assertEqual({lines(Roots ++ ["compiled Checked from src/checked.ern to"
                                      " build/checked.erc",
                                      "compiled Net.Http from src/net/http.ern to"
                                      " build/net/http.erc",
                                      "compiled Main from src/main.ern to build/main.erc"]), 0},
                     standard_error_of(Build)),
        ?assertEqual({lines(Roots), 0}, standard_error_of(Build)),
        ok = file:delete("src/net/http.ern"),
        write(".", "src/main.ern",
              "export fn main() : Unit = Io.println(Int.toString(Store.size()))\n"),
        ?assertEqual({lines(Roots ++ ["compiled Main from src/main.ern to build/main.erc",
                                      "removed build/net/http.erc"]), 0},
                     standard_error_of(Build))
    end),
    ?assertEqual(<<>>, captured()).

%% report §11.1: a build compiles each module after the modules it uses
%% and otherwise in the order of their paths, whatever atoms the host made
%% before it, so that `--verbose` names them so: four modules of names new
%% to the host, the first using the last, in each of eight builds. A
%% regression test, written after the code: the order followed the host's
%% atom table, through the tables of the build's graph, and
%% verbose_build_test failed once the tests before it had made more atoms;
%% it does not cover the order of the shell's load
build_order_test() ->
    lists:foreach(fun(_) -> build_order() end, lists:seq(1, 8)).

build_order() ->
    Dir = tmp(),
    Unique = integer_to_list(erlang:unique_integer([positive])),
    [A, B, C, D] = [Letter ++ Unique || Letter <- ["a", "b", "c", "d"]],
    write(Dir, "src/" ++ A ++ ".ern",
          "export fn f() : Int = " ++ string:titlecase(D) ++ ".f()\n"),
    [write(Dir, "src/" ++ Name ++ ".ern", "export fn f() : Int = 1\n") || Name <- [B, C, D]],
    {Said, 0} = standard_error_of(["build", "--verbose", "--build-root", Dir ++ "/build",
                                   Dir ++ "/src"]),
    Compiled = [Namespace || Line <- string:split(Said, "\n", all),
                             ["compiled", Namespace | _] <- [string:split(Line, " ", all)]],
    ?assertEqual([string:titlecase(Name) || Name <- [D, A, B, C]], Compiled).

%% report §11.1: under --emit-erl, --verbose names the `.erl` written.
%% Written after the code, so a regression test
verbose_emit_erl_test() ->
    Dir = pair(tmp()),
    in_directory(Dir, fun() ->
        ?assertEqual({lines(["source root src", "build root build",
                             "compiled Net.Http from src/net/http.ern to build/net/http.erl",
                             "compiled Main from src/main.ern to build/main.erl"]), 0},
                     standard_error_of(["build", "--verbose", "--emit-erl", "--build-root",
                                        "build", "src"]))
    end).

%% report §11.1, §11.2: without --verbose a build, a run and a test say
%% nothing on standard error, and standard output is the program's.
%% Written after the code, so a regression test
verbose_not_asked_test() ->
    Dir = verbose_tree(tmp()),
    in_directory(Dir, fun() ->
        ?assertEqual({"", 0}, standard_error_of(["build", "--build-root", "build",
                                                 "--load-path", "lib", "src"])),
        ?assertEqual({"", 0}, standard_error_of(["run", "--load-path", "lib",
                                                 "build/main.erc"])),
        ?assertEqual({"", 0}, standard_error_of(["test", "--load-path", "lib",
                                                 "build/checked.erc"]))
    end),
    ?assertEqual(<<"/33\ncounted: passed\n1 case, 0 failed\n">>, captured()).

%% report §11.1, §11, and docs/otp_bugs.md's report 3: a module whose type
%% pass the host's compiler crashes in builds, compiled again without that
%% pass (ern_compile:compiled/2), and the build says nothing, on standard
%% output or on standard error, of the lines the host's compiler prints as
%% it crashes; the program runs to its value. Written before the code: the
%% build ended with the status 70, the host's two lines on standard
%% output. The shape is the one `make test-typed` found (seed 71471221),
%% reduced
type_pass_crash_built_quietly_test() ->
    Dir = tmp(),
    write(Dir, "src/remainder.ern",
          "fn g(x : Int, xs : List(Int)) : Int =\n"
          "    match List.size(xs) % x {\n"
          "        -1 -> h(x)\n"
          "      | _ -> 0\n"
          "    }\n"
          "\n"
          "fn h(x : Int) : Int = 1\n"
          "\n"
          "export fn f(x : Int, xs : List(Int)) : #(Int, Int) = #(g(-2, xs), g(x, xs))\n"
          "\n"
          "export fn main() : Unit = Io.println(Io.show(f(3, [1])))\n"),
    ?assertEqual({0, <<>>, <<>>},
                 streams_of(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({0, <<"#(0, 0)\n">>, <<>>}, streams_of(["run", Dir ++ "/build/remainder.erc"])).

%% report §11.4, §11.1: `ern doc --verbose` says the source root and the
%% build root first, then each module it read or compiled, of a single
%% file as of a directory, a module compiled in memory by its source alone,
%% since nothing is written, and then each document written. Written before
%% the code: a file's job said nothing, and a directory's said the modules
%% it read before the roots
verbose_doc_test() ->
    Dir = verbose_tree(tmp()),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern_err(["build", "--build-root", "build", "--load-path", "lib",
                                 "src"])),
        ?assertEqual({lines(["source root src",
                             "build root build",
                             "read Net.Http from build/net/http.erc",
                             "read Store from lib/store.erc",
                             "compiled Main from src/main.ern"]), 0},
                     standard_error_of(["doc", "--verbose", "--source-root", "src",
                                        "--build-root", "build", "--load-path", "lib",
                                        "src/main.ern"])),
        ?assertEqual({lines(["source root src",
                             "build root build",
                             "read Checked from build/checked.erc",
                             "read Main from build/main.erc",
                             "read Net.Http from build/net/http.erc",
                             "read Store from lib/store.erc",
                             "wrote build/checked.md",
                             "wrote build/main.md",
                             "wrote build/net/http.md"]), 0},
                     standard_error_of(["doc", "--verbose", "--build-root", "build",
                                        "--load-path", "lib", "src"]))
    end).

%% report §11.4, §11.1, §11.9: `ern doc --verbose` over a directory says
%% the source root and the build root it took also where every document is
%% current and nothing is compiled, and in a root package says them before
%% the manifest and the named packages, as `ern build --verbose` does. A
%% regression test, written before the code: a run that compiled nothing
%% said neither root, and the manifest's line came before the roots
verbose_doc_roots_test_() ->
    {timeout, 60, fun verbose_doc_roots/0}.

verbose_doc_roots() ->
    Dir = verbose_tree(tmp()),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern_err(["doc", "--build-root", "build", "--load-path", "lib", "src"])),
        ?assertEqual({lines(["source root src", "build root build"]), 0},
                     standard_error_of(["doc", "--verbose", "--build-root", "build",
                                        "--load-path", "lib", "src"]))
    end),
    in_directory(tmp(), fun() ->
        named_package(".", "vd_leaf", "1.0.0", "leaf"),
        write(".", "package.conf", manifest_of([{"vd_leaf", "1.0.0"}])),
        write(".", "src/main.ern", "export fn main() : Unit =\n    Io.println(VdLeaf.hello())\n"),
        Started = ["source root src", "build root build", "manifest package.conf",
                   "package vd_leaf 1.0.0"],
        {Compiled, 0} = standard_error_of(["doc", "--verbose", "--build-root", "build", "src"]),
        ?assertEqual(lines(Started), lists:sublist(Compiled, length(lines(Started)))),
        ?assertEqual({lines(Started), 0},
                     standard_error_of(["doc", "--verbose", "--build-root", "build", "src"]))
    end).

%% A library under lib/, built there, and under src/ a program whose two
%% modules use it and a module of tests that uses it.
verbose_tree(Dir) ->
    write(Dir, "lib/store.ern", "export fn size() : Int = 3\n"),
    write(Dir, "src/net/http.ern",
          "export fn path() : String = \"/\" <> Int.toString(Store.size())\n"),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Net.Http.path() <> Int.toString(Store.size()))\n"),
    write(Dir, "src/checked.ern",
          "let counted : Test.Case(Never) =\n"
          "    Test.Case(name = \"counted\", run = fn() = Test.equal(Store.size(), 3))\n"),
    ?assertEqual(0, ern(["build", Dir ++ "/lib"])),
    Dir.

%%
%% Diagnostics and faults, report §11.5, §12.3
%%

%% report §11.1, §11.5: a parse error in directory mode is its position,
%% its message, and the source under it with the span marked, status 1
parse_error_test() ->
    Dir = tmp(),
    File = write(Dir, "a.ern", "export fn f() : Int = \n"),
    ?assertEqual(1, build_err(["--build-root", Dir ++ "/build", Dir])),
    Output = captured(),
    ?assertEqual(<<(list_to_binary(File))/binary, ":2:1: [unexpected-token] expected an expression"
                   " instead of the end of input\n1 | export fn f() : Int =\n2 |\n  | ^\n\n">>,
                 Output).

%% A build of a directory holding one module of Source, written in UTF-8:
%% its status and what it wrote.
built(Source) ->
    Dir = tmp(),
    write(Dir, "a.ern", unicode:characters_to_binary(Source)),
    said(["build", "--build-root", Dir ++ "/build", Dir]).

%% report §2.5, §11.5: a character literal the input ends inside never
%% closes, and one that a quote closes later on its line, past an escaped
%% quote, holds more than one code point
character_literal_errors_test() ->
    {1, Ended} = built("export fn f() : Char = '"),
    ?assertMatch({_, _},
                 binary:match(Ended, <<":1:24: [unclosed-delimiter] the character literal never"
                                       " closes\n">>)),
    {1, Long} = built("export fn f() : Char = 'a\\'b'\n"),
    ?assertMatch({_, _},
                 binary:match(Long, <<":1:24: [multi-character-literal] a character literal holds"
                                      " one code point\n">>)).

%% report §11.5: an excerpt draws DEL as its picture and a C1 control as
%% U+FFFD, one column each, and the caret stands under it
excerpt_draws_controls_test() ->
    {1, Delete} = built("export fn f() : String = \"a\x{7F}b\"\n"),
    ?assertMatch({_, _}, binary:match(Delete, <<"1 | export fn f() : String = \"a\x{2421}b\"\n"
                                                "  |                            ^\n"/utf8>>)),
    {1, Control} = built("export fn f() : String = \"a\x{9B}b\"\n"),
    ?assertMatch({_, _}, binary:match(Control, <<":1:28: [control-character] control character"
                                                 " U+009B\n">>)),
    ?assertMatch({_, _}, binary:match(Control, <<"1 | export fn f() : String = \"a\x{FFFD}b\"\n"
                                                 "  |                            ^\n"/utf8>>)).

%% report §2.1, §11.5: a source that holds a bidirectional control is
%% refused at it, and the excerpt draws it as U+FFFD, one column, with the
%% caret under it, so that its bytes reach the terminal nowhere in what the
%% build writes
excerpt_draws_bidirectional_test() ->
    {1, Output} = built(["export fn f() : String = \"a", 16#202E, "b\"\n"]),
    ?assertMatch({_, _}, binary:match(Output, <<":1:28: [control-character] bidirectional control"
                                                " U+202E\n">>)),
    ?assertMatch({_, _}, binary:match(Output, <<"1 | export fn f() : String = \"a\x{FFFD}b\"\n"
                                                "  |                            ^\n"/utf8>>)),
    ?assertMatch({_, _}, binary:match(Output, <<"= help: a string or a character literal writes"
                                                " it `\\u{202E}`\n">>)),
    ?assertEqual(nomatch, binary:match(Output, <<16#E2, 16#80, 16#AE>>)).

%% report §2.1, §2.5, §5.10: a help that writes a pattern back writes a
%% string holding a bidirectional control as a literal writes it, with its
%% escape
pattern_help_escapes_bidirectional_test() ->
    {1, Output} = built("export fn f(p : #(String, Int)) : Int = match p {\n"
                        "    #(\"a\\u{202E}b\" or \"x\", 1) -> 1\n  | _ -> 0\n}\n"),
    ?assertMatch({_, _}, binary:match(Output, <<"= help: write the clause's alternatives out:"
                                                " `#(\"a\\u{202E}b\", 1) or #(\"x\", 1)`\n">>)),
    ?assertEqual(nomatch, binary:match(Output, <<16#E2, 16#80, 16#AE>>)).

%% report §2.5, §5.10: a help that writes a pattern back writes a carriage
%% return as its escape
pattern_help_escapes_a_return_test() ->
    {1, Output} = built("export fn f(p : #(String, Int)) : Int = match p {\n"
                        "    #(\"\\r\" or \"x\", 1) -> 1\n  | _ -> 0\n}\n"),
    ?assertMatch({_, _}, binary:match(Output, <<"= help: write the clause's alternatives out:"
                                                " `#(\"\\r\", 1) or #(\"x\", 1)`\n">>)).

%% report §2.2, §11.5: a bare `#` is a heading of level 1, which a module's
%% doc block may not hold; a misplaced doc block is the error reported
%% where a parse error stands later in the module
doc_block_errors_test() ->
    {1, Heading} = built("//! #\n//! Text.\n\nexport fn f() : Int = 1\n"),
    ?assertMatch({_, _}, binary:match(Heading, <<":1:1: [shallow-heading] a heading of level 1 in"
                                                 " the module's doc block, which the page's title"
                                                 " is\n">>)),
    {1, Misplaced} = built("export fn f() : Int = {\n    /// misplaced\n    1\n}\n\n"
                           "fn g() : Int = )\n"),
    ?assertMatch({_, _},
                 binary:match(Misplaced, <<":2:5: [detached-doc-block] a doc block documents"
                                           " nothing here\n">>)).

%% report §11.1, §11.5: a directory build compiles every module but one that
%% uses a module that failed, and reports every failure, a module that
%% does not parse among them. A regression test: it stopped at the first
every_failure_reported_test() ->
    Dir = tmp(),
    write(Dir, "src/c.ern", "export fn c() : Int = \"x\"\n"),
    write(Dir, "src/e.ern", "export fn e() : Int = \"y\"\n"),
    write(Dir, "src/p.ern", "export fn p( : Int = 1\n"),
    write(Dir, "src/d.ern", "export fn d() : Int = C.c()\n"),
    write(Dir, "src/fine.ern", "export fn ok() : Int = 1\n"),
    ?assertEqual(1, build_err([Dir ++ "/src"])),
    Output = captured(),
    [?assertMatch({_, _}, binary:match(Output, Text))
     || Text <- [<<"c.ern:1:23:">>, <<"e.ern:1:23:">>, <<"p.ern:1:14:">>]],
    ?assertEqual(nomatch, binary:match(Output, <<"d.ern">>)),
    ?assert(filelib:is_regular(Dir ++ "/src/fine.erc")),
    ?assertNot(filelib:is_regular(Dir ++ "/src/d.erc")).

%% report §11.1, §11.5: an error is file:line:column: text, status 1
compile_error_test() ->
    Dir = tmp(),
    File = write(Dir, "bad.ern", "export fn main() : Unit = Io.println(1)\n"),
    ?assertEqual(1, build_err(["--source-root", Dir, File])),
    ?assertEqual(<<(list_to_binary(File))/binary, ":1:38: [type-mismatch] the argument does not fit"
                   " Io.println: expected String, found Int\n"
                   "1 | export fn main() : Unit = Io.println(1)\n"
                   "  |                           ---------- Io.println : (String) -> Unit\n"
                   "  |                                      ^\n"
                   "  | = help: write `Int.toString(...)`\n\n">>,
                 captured()),
    ?assertNot(filelib:is_regular(filename:join(Dir, "bad.erc"))).

%% report §11.5, §11.7: a diagnostic's first line,
%% `file:line:column: message`, is the one a tool reads, and no line after
%% it begins with the path; the build takes no option for a short form.
%% Written as the option went
error_first_line_test() ->
    Dir = tmp(),
    File = write(Dir, "bad.ern", "export fn main() : Unit = Io.println(1)\n"),
    ?assertEqual(1, build_err(["--source-root", Dir, File])),
    [First | Rest] = binary:split(captured(), <<"\n">>, [global]),
    ?assertEqual(<<(list_to_binary(File))/binary, ":1:38: [type-mismatch] the argument does not fit"
                   " Io.println: expected String, found Int">>, First),
    ?assertEqual([], [Line || Line <- Rest, binary:match(Line, list_to_binary(File)) =/= nomatch]),
    [?assertEqual(1, ern_err([Job, "--short-errors", File])) || Job <- ["build", "doc", "format"]].

%% report §11.5: an error prints its source line whole, whatever the line
%% holds (a regression test: a character outside Latin-1 crashed the compiler)
error_on_unicode_line_test() ->
    Dir = tmp(),
    File = write(Dir, "twice.ern", <<"fn twice(n) = n + n  // Int — or Float\n"/utf8>>),
    ?assertEqual(1, build_err(["--source-root", Dir, File])),
    Output = captured(),
    Line = <<"1 | fn twice(n) = n + n  // Int — or Float\n"/utf8>>,
    ?assertMatch({_, _}, binary:match(Output, Line)).

%% report §11.5: an error names its file by the path from the working
%% directory when the file lies under it
error_names_file_from_cwd_test() ->
    Dir = tmp(),
    write(Dir, "bad.ern", "export fn main() : Unit = Io.println(1)\n"),
    {ok, Cwd} = file:get_cwd(),
    ok = file:set_cwd(Dir),
    try
        ?assertEqual(1, build_err(["bad.ern"])),
        ?assertMatch(<<"bad.ern:1:38: ", _/binary>>, captured())
    after
        file:set_cwd(Cwd)
    end.

%% report §8.6, §3.1: a fault in main is reported on stderr with its
%% cause, status 1; report §7.3, §11.2, Appendix E.21: beneath the line its
%% trace, a frame a line indented by four spaces, the innermost first, the
%% host's division and then main's frame by its name and its line, the
%% outermost of the program's, with which the trace ends. A regression
%% test of the trace, written after the code, where a cause stated with
%% its rule (§7.4) had none
fault_test() ->
    Dir = tmp(),
    File = write(Dir, "boom.ern",
                 "export fn main() : Unit = {\n"
                 "    let z = List.size([]);\n"
                 "    Io.println(Int.toString(1 / z))\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "boom.erc")])),
    ?assertMatch([<<"Boom.main faulted: division by zero">>, <<"    erlang:'div'/2">>,
                  <<"    Boom.main:3">>, <<>>],
                 binary:split(captured(), <<"\n">>, [global])).

%% report §6.6, §11.2, Appendix E.21, E.24: a caller whose callee faulted
%% faults with the callee's cause unchanged, which `Test.faults` matches,
%% and the line of the caller's fault names the callee's site after the
%% cause, `ern run`'s and `ern test`'s alike, a test's own line among them,
%% the callee's own line its cause alone, and under `ern test` the case
%% that started it (§11.2). A regression test, written after
%% the code, where the cause carried the site; the peer after the cause, a
%% compute's, is ern_nodes_tests'
callee_fault_line_test() ->
    Dir = tmp(),
    File = write(Dir, "calls.ern",
                 "type Msg = Ask(Reply(Int))\n"
                 "fn serve() : Unit receiving Msg =\n"
                 "    receive { Ask(reply) -> answer(reply, 1 / List.size([])) }\n"
                 "fn ask() : Int = Address.callForever(spawn(serve), Ask)\n"
                 "let asks = Test.Case(name = \"asks\", run = fn() =\n"
                 "    Test.faults(ask, \"division by zero\"))\n"
                 "let calls = Test.Case(name = \"calls\", run = fn() = {\n"
                 "    let _ = ask();\n"
                 "    Test.Passed\n"
                 "})\n"
                 "export fn main() : Unit = Io.println(Int.toString(ask()))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Run, 1} = standard_error_of(["run", filename:join(Dir, "calls.erc")]),
    ?assertEqual(<<"the process <process.N> of Calls.ask:4 faulted: division by zero\n"
                   "Calls.main faulted: division by zero, the fault of the callee Calls.ask:4\n">>,
                 ern_helpers:unnumbered(untraced(Run))),
    {Tests, 1} = standard_error_of(["test", filename:join(Dir, "calls.erc")]),
    ?assertEqual(<<"asks: passed\n"
                   "calls: faulted: division by zero, the fault of the callee Calls.ask:4\n"
                   "2 cases, 1 failed\n">>,
                 untraced(captured())),
    ?assertEqual(<<"the process <process.N> of Calls.ask:4 faulted: division by zero, started by"
                   " the case \"asks\"\n"
                   "the process <process.N> of Calls.ask:4 faulted: division by zero, started by"
                   " the case \"calls\"\n">>,
                 ern_helpers:unnumbered(untraced(Tests))).

%% report §6.6, §11.2, Appendix E.21: a caller's fault whose cause says how
%% its callee ended names the callee's site after it, as a Down gives it,
%% `, the callee` and the site, and one a call carried from such a caller
%% names that caller as the callee whose fault it is; a case's line names
%% it too
callee_ended_line_test() ->
    Dir = tmp(),
    File = write(Dir, "chain.ern",
                 "type Msg = Ask(Reply(Int))\n"
                 "fn ended() : Unit receiving Msg = receive { Ask(_) -> kill(Process.current()) }\n"
                 "fn relay() : Unit receiving Msg =\n"
                 "    receive { Ask(reply) ->"
                 " answer(reply, Address.callForever(spawn(ended), Ask)) }\n"
                 "fn returns() : Unit receiving Msg = receive { Ask(_) -> Unit }\n"
                 "let returned = Test.Case(name = \"returned\", run = fn() = {\n"
                 "    let _ = Address.callForever(spawn(returns), Ask);\n"
                 "    Test.Passed\n"
                 "})\n"
                 "export fn main() : Unit ="
                 " Io.println(Int.toString(Address.callForever(spawn(relay), Ask)))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {Run, 1} = standard_error_of(["run", filename:join(Dir, "chain.erc")]),
    ?assertEqual(<<"the process <process.N> of Chain.main:10 faulted: callee was killed, the"
                   " callee Chain.relay:4\n"
                   "Chain.main faulted: callee was killed, the fault of the callee"
                   " Chain.main:10\n">>,
                 ern_helpers:unnumbered(untraced(Run))),
    {_, 1} = standard_error_of(["test", filename:join(Dir, "chain.erc")]),
    ?assertEqual(<<"returned: faulted: callee returned without answering, the callee"
                   " Chain.returned:7\n"
                   "1 case, 1 failed\n">>,
                 untraced(captured())).

%% Whether a line is test_faults_test's case `returns`.
is_returns(<<"returns: ", _/binary>>) -> true;
is_returns(_) -> false.

%% What was written, without the trace beneath each fault's line, its
%% frames each indented by four spaces (report §11.2), which fault_test
%% reads.
untraced(Written) ->
    Lines = binary:split(iolist_to_binary(Written), <<"\n">>, [global]),
    iolist_to_binary(lists:join(<<"\n">>, [Line || Line <- Lines, not is_frame(Line)])).

is_frame(<<"    ", _/binary>>) -> true;
is_frame(_) -> false.

%% report §11.2, §6.9: `ern run` reports every fault of every process on
%% standard error as it happens, a worker's and a restart's among them,
%% and the program goes on; the entry process's return is status 0. A
%% regression test; it does not cover a system process's fault, which no
%% program can bring about
worker_faults_test() ->
    Dir = tmp(),
    File = write(Dir, "workers.ern",
                 "type Msg = Died(Down)\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let limit = RestartLimit(restarts = 1, within = 60000);\n"
                 "    let _ = spawnMonitored(restarting(limit, fn() =\n"
                 "        Io.println(Int.toString(1 / List.size([])))), Died);\n"
                 "    receive { Died(_) -> Io.println(\"done\") }\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(0, ern_err(["run", filename:join(Dir, "workers.erc")])),
    %% standard error's lines and standard output's are two processes'
    %% writes, which nothing orders between them
    ?assertEqual(lists:sort([<<"the process <process.N> of Workers.main:4 faulted, restarted:"
                               " division by zero">>,
                             <<"the process <process.N> of Workers.main:4 faulted: division by"
                               " zero">>,
                             <<"done">>]),
                 lists:sort(binary:split(ern_helpers:unnumbered(untraced(captured())),
                                         <<"\n">>, [global, trim]))).

%% report §11.2, Appendix E.1: a spawned process's fault line names the
%% process as `Io.show` writes it, the text the process wrote on standard
%% output before it faulted; two processes spawned at one site show two
%% numbers, and a process under `restarting` that faults twice shows one
%% number in both its lines. `main` waits on each worker's `Down`. Written
%% with the code
fault_line_names_its_process_test() ->
    Dir = tmp(),
    File = write(Dir, "names.ern",
                 "type Msg = Died(Down)\n"
                 "fn worker() : Unit = {\n"
                 "    Io.println(Io.show(Process.current()));\n"
                 "    Io.println(Int.toString(1 / List.size([])))\n"
                 "}\n"
                 "fn started() : Unit receiving Msg = {\n"
                 "    let _ = spawnMonitored(worker, Died);\n"
                 "    Unit\n"
                 "}\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    started();\n"
                 "    started();\n"
                 "    let limit = RestartLimit(restarts = 1, within = 60000);\n"
                 "    let _ = spawnMonitored(restarting(limit, worker), Died);\n"
                 "    receive { Died(_) -> Unit };\n"
                 "    receive { Died(_) -> Unit };\n"
                 "    receive { Died(_) -> Unit }\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    {0, Out, Errors} = streams_of(["run", filename:join(Dir, "names.erc")]),
    Lines = binary:split(untraced(Errors), <<"\n">>, [global, trim]),
    Line = "^the process (<process\\.[0-9]+>) of (\\S+) (faulted(?:, restarted)?): division by"
           " zero$",
    Faults = [{Site, Faulted, Process}
              || Fault <- Lines,
                 {match, [Process, Site, Faulted]}
                     <- [re:run(Fault, Line, [{capture, all_but_first, binary}])]],
    ?assertEqual(4, length(Faults)),
    ?assertEqual(length(Lines), length(Faults)),
    %% the two processes of one site
    [First, Second] = [Process || {<<"Names.started:7">>, <<"faulted">>, Process} <- Faults],
    ?assertNotEqual(First, Second),
    %% the restarting process, which faulted and restarted, then faulted
    ?assertMatch([{<<"faulted, restarted">>, _}, {<<"faulted">>, _}],
                 [{Faulted, Process} || {<<"Names.main:14">>, Faulted, Process} <- Faults]),
    [Restarting, Again] = [Process || {<<"Names.main:14">>, _, Process} <- Faults],
    ?assertEqual(Restarting, Again),
    %% each line names what `Io.show` wrote, the restarting process's once
    %% for each of its runs
    ?assertEqual(lists:sort([First, Second, Restarting, Restarting]),
                 lists:sort(binary:split(Out, <<"\n">>, [global, trim]))).

%% report §6.9, §11.2: a restarting function called in a monitor's wrap,
%% which the runtime applies for the process the wrap delivers to, faults
%% with `Fault("restart in a function the runtime applies")`, the fault of
%% that process, which meets it at the `receive` that reaches it, and whose
%% report shows it with the wrap's line. Written with the code
restart_in_a_wrap_test() ->
    Dir = tmp(),
    File = write(Dir, "wrapped.ern",
                 "type Msg = Ended(Down)\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let _ = spawnMonitored(fn() = Unit, fn(down) = {\n"
                 "        restarting(Unlimited, fn() = Unit)();\n"
                 "        Ended(down)\n"
                 "    });\n"
                 "    receive { Ended(_) -> Io.println(\"restarted\") }\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "wrapped.erc")])),
    ?assertEqual([<<"Wrapped.main faulted: restart in a function the runtime applies">>,
                  <<"    Wrapped.main:4">>],
                 binary:split(captured(), <<"\n">>, [global, trim])).

%% report §11.2, §7.3, §12.3, Appendix E.21: beneath a foreign function's
%% raise the fault line has its trace, as every fault's has, naming first
%% the function that raised, as the host names it, and what the host says
%% of the raise. A regression test: the stack was dropped, and a failure of
%% the runtime named no module and no line.
fault_stack_test() ->
    Dir = tmp(),
    File = write(Dir, "raise.ern",
                 "foreign fn pick(i : Int, t : Int) : Int = \"erlang:element/2\"\n"
                 "export fn main() : Unit = Io.println(Int.toString(pick(5, 3)))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "raise.erc")])),
    [First, Second | _] = binary:split(captured(), <<"\n">>, [global]),
    ?assertEqual(<<"Raise.main faulted: foreign function erlang:element/2 raised error:badarg">>,
                 First),
    ?assertEqual(<<"    erlang:element/2, argument 2: not a tuple">>, Second).

%% report §12.3, §11.2, Appendix E.21: a foreign function's return that does
%% not match its declared type faults with a cause that names the host's
%% function as a raise's cause does, and the trace is as for any fault the
%% runtime raises: the function has returned when its return is checked, so
%% no frame of it is in the trace, the runtime's frame that raises is left
%% out, and the trace is main's frame. A regression test, written after the
%% code, its runtime's frame taken out with the rule; it does not cover a
%% return checked in place, a word's, whose trace raise_has_line_test reads
foreign_return_cause_test() ->
    Dir = tmp(),
    File = write(Dir, "abs.ern",
                 "foreign fn abs(n : Int) : String = \"erlang:abs/1\"\n"
                 "export fn main() : Unit = Io.println(abs(-3))\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "abs.erc")])),
    ?assertMatch([<<"Abs.main faulted: the return of foreign function erlang:abs/1 does not match"
                    " String: is 3">>,
                  <<"    Abs.main:2">>],
                 binary:split(captured(), <<"\n">>, [global, trim])).

%% report §12.3, §11.2: a return's cause writes the host's term as the host
%% writes one in a cause, `~0tp`, so that a string of the program's
%% outside ASCII reads as its text. A regression test: the term was written
%% with `~0p`, `{<<"Ã¥Ã¤Ã¶">>}`
foreign_return_cause_text_test() ->
    Dir = tmp(),
    File = write(Dir, "tuple.ern",
                 <<"foreign fn tuple(items : List(String)) : Int = \"erlang:list_to_tuple/1\"\n"
                   "export fn main() : Unit = Io.println(Int.toString(tuple([\"åäö\"])))\n"/utf8>>),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "tuple.erc")])),
    ?assertMatch([<<"Tuple.main faulted: the return of foreign function erlang:list_to_tuple/1"
                    " does not match Int: is {<<\"åäö\"/utf8>>}"/utf8>> | _],
                 binary:split(captured(), <<"\n">>, [global, trim])).

%%
%% ern doc, report §11.4
%%

%% report §11.4, §11.5: every exported and every documented declaration,
%% with its type and its doc comment, as Markdown
doc_test() ->
    Dir = tmp(),
    File = write(Dir, "shapes.ern",
                 "/// A shape.\n"
                 "export type Shape = Dot | At(x : Int, y : Int)\n"
                 "export abstract type Box(a) = Box(List(a))\n"
                 "export abstract type Day = Day(Int) derives compare\n"
                 "export abstract type Name = Name(String) derives equality\n"
                 "export let empty : Box(a) = Box([])\n"
                 "/// Put x in the box.\n"
                 "export fn put(x : a, Box(xs) : Box(a)) : Box(a) = Box(x :: xs)\n"
                 "/// By size.\n"
                 "export fn Box.compare(Box(xs) : Box(a), Box(ys) : Box(a)) : Ordering =\n"
                 "    compare(List.size(xs), List.size(ys))\n"
                 "export fn same(a, b) = a == b\n"
                 "export fn wrapped((n) : Int) : Int = n\n"
                 "/// Documented but private.\n"
                 "fn twice(n : Int) : Int = 2 * n\n"
                 "fn hidden(n : Int) : Int = n\n"),
    ?assertEqual(0, ern(["doc", "--source-root", Dir, File])),
    Output = captured(),
    Expect = fun(Text) -> ?assertMatch({_, _}, binary:match(Output, Text)) end,
    Expect(<<"# Ernest module Shapes\n\n## Shapes.Shape\n\n```ernest\n"
             "type Shape = Dot | At(x : Int, y : Int)\n```\n\nA shape.\n">>),
    Expect(<<"## Shapes.Box\n\n```ernest\nabstract type Box(a)\n```\n">>),
    %% report §11.4, §4.4: an abstract type's line ends in its `derives`
    Expect(<<"## Shapes.Day\n\n```ernest\nabstract type Day derives compare\n```\n">>),
    Expect(<<"## Shapes.Name\n\n```ernest\nabstract type Name derives equality\n```\n">>),
    Expect(<<"## Shapes.empty\n\n```ernest\nShapes.empty : Box(a)\n```\n">>),
    %% report §11.4: a function shows its declaration, a parameter written
    %% as a pattern as `_` beside its type
    Expect(<<"## Shapes.put\n\n```ernest\nShapes.put(x : a, _ : Box(a)) : Box(a)\n```\n\n"
             "Put x in the box.\n">>),
    %% report §4.2, §11.4: a member is headed by its form with each operand
    %% written as its type, a caller's names, and shown in the form a
    %% program writes at its type, a parameter written as a pattern as `_`,
    %% after the module's other declarations
    Expect(<<"## compare(Shapes.Box(a), Shapes.Box(a))\n\n```ernest\n"
             "compare(_, _) : Ordering\n```\n\nBy size.\n\n---\n">>),
    Expect(<<"## Shapes.same\n\n```ernest\nShapes.same(a : a=, b : a=) : Bool\n```\n">>),
    %% report §11.4, §5.10: a parameter in parentheses is the name inside
    Expect(<<"## Shapes.wrapped\n\n```ernest\nShapes.wrapped(n : Int) : Int\n```\n">>),
    %% report §11.4: a private declaration is marked
    Expect(<<"## Shapes.twice\n\n```ernest\nShapes.twice(n : Int) : Int\n```\n\n"
             "*Private to the module.*\n\nDocumented but private.\n">>),
    ?assertEqual(nomatch, binary:match(Output, <<"hidden">>)),
    %% a type error is reported as for a compilation
    ?assertEqual(1, ern(["doc", "--source-root", Dir,
                         write(Dir, "bad.ern", "export fn f() : Int = \"s\"\n")])).

%% report §11.4, §5.10: a parameter written as a pattern is named by the
%% name its `as` gives the whole, in parentheses or not, and by `_` where it
%% has none, and a member's operand as a function's parameter is
doc_as_parameter_test() ->
    Dir = tmp(),
    File = write(Dir, "bags.ern",
                 "export type Bag = Bag(List(Int))\n"
                 "export fn count(Bag(items) as bag : Bag) : Int = List.size(items)\n"
                 "export fn total((Bag(items) as bag) : Bag, Bag(more) : Bag) : Int =\n"
                 "    List.size(items) + List.size(more)\n"
                 "export fn Bag.+(Bag(items) as left : Bag, Bag(more) : Bag) : Bag =\n"
                 "    Bag(items <> more)\n"),
    ?assertEqual(0, ern(["doc", "--source-root", Dir, File])),
    Output = captured(),
    Expect = fun(Text) -> ?assertMatch({_, _}, binary:match(Output, Text)) end,
    Expect(<<"## Bags.count\n\n```ernest\nBags.count(bag : Bag) : Int\n```\n">>),
    Expect(<<"## Bags.total\n\n```ernest\nBags.total(bag : Bag, _ : Bag) : Int\n```\n">>),
    Expect(<<"## Bags.Bag + Bags.Bag\n\n```ernest\nleft + _ : Bag\n```\n">>).

%% report §11.1, §11.4: the documentation comes from the compiled module,
%% so `ern doc` on a .erc writes what it writes on its source, and asking a
%% source for its page writes nothing
doc_from_compiled_test() ->
    Dir = tmp(),
    Source = write(Dir, "shapes.ern",
                   "/// A shape.\n"
                   "export type Shape = Dot | At(x : Int, y : Int)\n"
                   "/// Twice n.\n"
                   "export fn twice(n : Int) : Int = 2 * n\n"),
    BuildRoot = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["doc", "--source-root", Dir, "--build-root", BuildRoot, Source])),
    FromSource = captured(),
    ?assertEqual(false, filelib:is_regular(filename:join(BuildRoot, "shapes.erc"))),
    ?assertEqual(0, ern(["build", "--source-root", Dir, "--build-root", BuildRoot,
                         Source])),
    ?assertEqual(0, ern(["doc", filename:join(BuildRoot, "shapes.erc")])),
    %% the captured output is everything this test printed, so the page twice
    ?assertEqual(<<FromSource/binary, FromSource/binary>>, captured()),
    ?assertMatch({_, _}, binary:match(FromSource, <<"## Shapes.twice">>)).

%% report §11.4, §11: given a file, `ern doc` refuses `--doc-root`, its
%% document going to standard output, and given a `.erc` it refuses
%% `--source-root`, `--build-root` and `--load-path`, reading that file
%% alone, each as a form of the command line, naming the help, and writes
%% nothing; given a `.ern`, the three decide what the job reads, and are
%% taken
doc_file_options_test() ->
    Dir = tmp(),
    [Src, Build, Lib, Docs] = [filename:join(Dir, Name) || Name <- ["src", "build", "lib", "docs"]],
    Store = write(Dir, "lib/store.ern", "export fn size() : Int = 3\n"),
    Source = write(Dir, "src/shapes.ern", "/// Twice the store's size.\n"
                                          "export fn twice() : Int = 2 * Store.size()\n"),
    ?assertEqual(0, ern_err(["build", "--source-root", Lib, "--build-root", Lib, Store])),
    Given = ["--source-root", Src, "--build-root", Build, "--load-path", Lib],
    {0, Page} = said(["doc" | Given ++ [Source]]),
    ?assertMatch({_, _}, binary:match(Page, <<"## Shapes.twice">>)),
    ?assertEqual(0, ern_err(["build" | Given ++ [Source]])),
    Erc = filename:join(Build, "shapes.erc"),
    Help = "; ern doc --help describes the job",
    [?assertEqual({Words, refusal("doc", "--doc-root is not taken with a file: its document goes"
                                         " to standard output" ++ Help)},
                  {Words, said(Words)})
     || File <- [Source, Erc], Words <- [["doc", "--doc-root", Docs, File],
                                         ["doc", "--man", "--doc-root", Docs, File]]],
    [?assertEqual({Option, refusal("doc", Option ++ " is not taken with a .erc: its document is"
                                          " read from the file alone" ++ Help)},
                  {Option, said(["doc", Option, Value, Erc])})
     || {Option, Value} <- [{"--source-root", Src}, {"--build-root", Build},
                            {"--load-path", Lib}]],
    %% the first the command line gives
    ?assertEqual(refusal("doc", "--load-path is not taken with a .erc: its document is read from"
                                " the file alone" ++ Help),
                 said(["doc", "--load-path", Lib, "--doc-root", Docs, Erc])),
    ?assertNot(filelib:is_file(Docs)).

%% report §11.4: a file that is neither a source nor a compiled module is
%% refused for both. A regression test: the refusal named .ern alone
doc_neither_test() ->
    Dir = tmp(),
    Notes = write(Dir, "notes.txt", "notes\n"),
    ?assertEqual(1, ern_err(["doc", Notes])),
    ?assertEqual(<<"ern doc: ", (list_to_binary(ern_job:shown(Notes)))/binary,
                   " ends in neither .ern nor .erc\n">>,
                 captured()).

%% report §11.4: `ern doc --man` writes the page as a manual page: the
%% line that ends a document a comment at the head of the source, the
%% header, the NAME line of the module's first sentence without its
%% `since` line, the page after its title under DESCRIPTION, and a
%% declaration a subsection.
%% Written after the code, a regression test; how roff lays out each block
%% is libs/markdown's to test, and that man renders the pages is
%% ern_manual_tests's.
doc_man_test() ->
    Dir = tmp(),
    File = write(Dir, "shapes.ern",
                 "//! Shapes to draw. Each is a value.\n"
                 "//!\n"
                 "//! since 0.1.0\n"
                 "\n"
                 "/// A shape.\n"
                 "export type Shape = Dot | At(x : Int, y : Int)\n"
                 "\n"
                 "/// Twice n.\n"
                 "export fn twice(n : Int) : Int = 2 * n\n"),
    ?assertEqual(0, ern(["doc", "--man", "--source-root", Dir, File])),
    Lines = binary:split(captured(), <<"\n">>, [global, trim]),
    ?assertMatch([<<".\\\" Generated by ern ", _/binary>>,
                  <<".TH \"Ernest.Shapes\" \"3ern\" \"\" \"Ernest ", _/binary>>,
                  <<".nh">>, <<".ds AD l">>, <<".ad l">>,
                  <<".SH NAME">>,
                  <<"Ernest.Shapes \\- Shapes to draw.">>,
                  <<".SH DESCRIPTION">>,
                  <<".PP">>,
                  <<"\\fISince shapes 0.1.0.\\fR">>,
                  <<".PP">>,
                  <<"Shapes to draw. Each is a value.">>
                  | _], Lines),
    Pairs = lists:zip(lists:droplast(Lines), tl(Lines)),
    ?assert(lists:member({<<".SS">>, <<"Shapes.Shape">>}, Pairs)),
    ?assert(lists:member({<<".SS">>, <<"Shapes.twice">>}, Pairs)),
    %% a module whose doc block has no paragraph has its page's title there
    Bare = write(Dir, "bare.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["doc", "--man", "--source-root", Dir, Bare])),
    ?assertMatch({_, _}, said_text(<<".SH NAME\nErnest.Bare \\- Ernest module Bare\n">>)).

%% report §11.4, Appendix G.2: a table in a doc block is on its module's
%% page, as written in CommonMark and laid out in columns in a manual page.
%% `ern doc --man` lays it out with libs/markdown, whose layout reads
%% Terminal.width's table, a top-level binding, which has its value only
%% where the library runs as a program runs it. Written before the fix: the
%% manual page faulted, the binding having no value under `ern doc`
doc_table_test() ->
    Dir = tmp(),
    File = write(Dir, "sizes.ern",
                 "//! Sizes, in a table.\n"
                 "//!\n"
                 "//! | Name | Count |\n"
                 "//! | :--- | ----: |\n"
                 "//! | one | 1 |\n"
                 "//!\n"
                 "//! since 0.1.0\n"
                 "\n"
                 "/// One.\n"
                 "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["doc", "--source-root", Dir, File])),
    ?assertMatch({_, _}, said_text(<<"| Name | Count |\n| :--- | ----: |\n| one | 1 |\n">>)),
    ?assertEqual(0, ern(["doc", "--man", "--source-root", Dir, File])),
    Rows = <<".nf\n\\fBName\\fR │ \\fBCount\\fR\n─────┼──────\none  │     1\n.fi\n"/utf8>>,
    ?assertMatch({_, _}, said_text(Rows)).

%% report §11.1, §11.4, §11.5: a compiled module may come from anywhere, so
%% what its chunks say is read as data: a source's path with a line feed in
%% it is written on the manual page's comment line as §11.5 writes a path,
%% the line feed as `\x0A`, and a chunk that holds a function is no chunk of
%% the compiler's.
%% A regression test: the name ended the comment and its next line was a
%% request of the page's, and the host decoded whatever a chunk held
crafted_module_test() ->
    Dir = tmp(),
    File = write(Dir, "shapes.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    Erc = filename:join(Dir, "shapes.erc"),
    {ok, Built} = file:read_file(Erc),
    {ok, _, Chunks} = beam_lib:all_chunks(Built),
    Rewritten = fun(Name, Rewrite) ->
                    {Name, Chunk} = lists:keyfind(Name, 1, Chunks),
                    {ok, Beam} = beam_lib:build_module(
                                   lists:keystore(Name, 1, Chunks,
                                                  {Name, term_to_binary(Rewrite(Chunk))})),
                    ok = file:write_file(Erc, Beam)
                end,
    Rewritten("ErnI", fun(Chunk) ->
                          (binary_to_term(Chunk))#{source_path => <<"shapes.ern\n.so /etc/passwd">>}
                      end),
    ?assertEqual(0, ern(["doc", "--man", Erc])),
    [Comment, Next | _] = binary:split(captured(), <<"\n">>, [global]),
    ?assertMatch({_, _}, binary:match(Comment, <<"shapes.ern\\x0A.so /etc/passwd.">>)),
    ?assertMatch(<<".TH ", _/binary>>, Next),
    Rewritten("ErnI", fun(Chunk) -> (binary_to_term(Chunk))#{compiler => fun erlang:halt/0} end),
    ?assertEqual(1, ern_err(["doc", Erc])),
    ?assertMatch({_, _}, said_text(<<"compiled by another build of ern">>)).

%% report §11.4, §11.2: `ern doc` given a compiled form of another format,
%% which another build of `ern` wrote, refuses it naming the build it
%% records, as `ern run` does, with a version and with none; one of this
%% format that another build wrote is read as it stands. Written with the
%% code
doc_another_build_test() ->
    Dir = tmp(),
    File = write(Dir, "shapes.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    Erc = filename:join(Dir, "shapes.erc"),
    {ok, Beam} = file:read_file(Erc),
    Refusal = fun(Said) ->
                  iolist_to_binary(["ern doc: ", Erc, ": ", Said,
                                    "; ern build compiles it again\n"])
              end,
    ok = file:write_file(Erc, ern_helpers:forge(Beam, fun(Chunk) ->
                                                          Chunk#{format => 0,
                                                                 compiler => <<"0.14.0+0a1b">>}
                                                      end)),
    ?assertEqual({1, Refusal("compiled by ern 0.14.0, and this is ern " ?VERSION)},
                 said(["doc", Erc])),
    ok = file:write_file(Erc, ern_helpers:forge(Beam, fun(_) -> #{format => 0} end)),
    ?assertEqual({1, Refusal("compiled by another build of ern")}, said(["doc", Erc])),
    ok = file:write_file(Erc, ern_helpers:forge(Beam, fun(Chunk) ->
                                                          Chunk#{compiler => <<"0.14.0+0a1b">>}
                                                      end)),
    ?assertEqual(0, ern(["doc", Erc])),
    ?assertMatch({_, _}, said_text(<<"one">>)).

%% report §11.4: `ern doc --man src-dir` writes every page into `man3`
%% under the doc root, the build root without `--doc-root`, a module's in a
%% subdirectory as one's at the root, in a file named as `man` finds it, and
%% no index. Written before the code, which wrote each page beside its
%% module's .erc, where `man -M` finds none
doc_man_dir_test() ->
    Dir = pair(tmp()),
    BuildRoot = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot,
                         filename:join(Dir, "src")])),
    ?assertEqual([filename:join(BuildRoot, "man3/Ernest.Main.3ern"),
                  filename:join(BuildRoot, "man3/Ernest.Net.Http.3ern")],
                 lists:sort(filelib:wildcard(filename:join(BuildRoot, "**/*.*")))),
    {ok, Page} = file:read_file(filename:join(BuildRoot, "man3/Ernest.Net.Http.3ern")),
    ?assertMatch({_, _}, binary:match(Page, <<".TH \"Ernest.Net.Http\" \"3ern\"">>)).

%% report §11.4: over a directory a module `Index` at the directory's root
%% is documented as any other, its document `index.md`, and `_index.md`, a
%% name no module's path gives, lists it among the modules; a run that
%% finds its source gone removes its document and lists it no more.
%% Written with the code, which refused the module while the listing was
%% index.md
doc_index_module_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/index.ern", "export fn one() : Int =\n    1\n"),
        write(".", "src/net/index.ern", "export fn two() : Int =\n    2\n"),
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        {ok, Document} = file:read_file("build/index.md"),
        ?assertMatch(<<"# Ernest module Index\n", _/binary>>, Document),
        ?assertMatch(<<"# Ernest module Net.Index\n", _/binary>>,
                     element(2, file:read_file("build/net/index.md"))),
        ?assertEqual({ok, <<"# Modules\n\n- [Index](index.md)\n- [Net.Index](net/index.md)\n">>},
                     file:read_file("build/_index.md")),
        ok = file:delete("src/index.ern"),
        ?assertEqual({0, <<"removed build/index.md\n">>},
                     said(["doc", "--build-root", "build", "src"])),
        ?assertEqual({ok, <<"# Modules\n\n- [Net.Index](net/index.md)\n">>},
                     file:read_file("build/_index.md"))
    end).

%% report §11.4: a listing an earlier release wrote as index.md names no
%% module in its title, so a run keeps it beside `_index.md`. Written with
%% the code, which held it already
doc_earlier_listing_kept_test() ->
    in_directory(pair(tmp()), fun() ->
        Earlier = <<"# Modules\n\n- [Main](main.md)\n">>,
        write(".", "build/index.md", Earlier),
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        ?assertEqual({ok, Earlier}, file:read_file("build/index.md")),
        ?assertEqual({ok, <<"# Modules\n\n- [Main](main.md)\n- [Net.Http](net/http.md)\n">>},
                     file:read_file("build/_index.md"))
    end).

%% report §11.4, §11.1: `ern doc` of a directory reads a module's current
%% .erc only where this build of `ern` wrote it, and compiles a module whose
%% .erc another build wrote, as `ern build` compiles it again. A regression
%% test: it read such a .erc, and wrote the module's page from it
doc_compiles_another_builds_test() ->
    in_directory(pair(tmp()), fun() ->
        ?assertEqual({0, <<>>}, said(["build", "--build-root", "build", "src"])),
        Http = "build/net/http.erc",
        {ok, Beam} = file:read_file(Http),
        ok = file:write_file(Http, ern_helpers:forge(Beam, fun(Chunk) ->
                                                               Chunk#{compiler =>
                                                                          <<"0.14.0+0a1b">>}
                                                           end)),
        ?assertEqual({lines(["source root src", "build root build",
                             "read Main from build/main.erc",
                             "compiled Net.Http from src/net/http.ern",
                             "wrote build/main.md", "wrote build/net/http.md"]), 0},
                     standard_error_of(["doc", "--verbose", "--build-root", "build", "src"]))
    end).

%% report §11.4, §11.7: `--doc-root` names where the documents, the pages
%% of `--man` and _index.md go, a document at the place its module's .erc
%% has under the build root and every page in `man3`, and the build root
%% keeps nothing of them; a module whose .erc there is
%% current is read from it, and `--verbose` says the doc root after the
%% build root. Written before the option
doc_root_test() ->
    in_directory(pair(tmp()), fun() ->
        ?assertEqual({0, <<>>}, said(["build", "--build-root", "build", "src"])),
        ?assertEqual({lines(["source root src", "build root build", "doc root docs",
                             "read Main from build/main.erc",
                             "read Net.Http from build/net/http.erc",
                             "wrote docs/main.md", "wrote docs/net/http.md"]), 0},
                     standard_error_of(["doc", "--verbose", "--build-root", "build",
                                        "--doc-root", "docs", "src"])),
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build",
                                      "--doc-root", "docs", "src"])),
        ?assertEqual(["docs/_index.md", "docs/main.md", "docs/man3/Ernest.Main.3ern",
                      "docs/man3/Ernest.Net.Http.3ern", "docs/net/http.md"],
                     lists:sort(filelib:wildcard("docs/**/*.*"))),
        ?assertEqual(["build/main.erc", "build/net/http.erc"],
                     lists:sort(filelib:wildcard("build/**/*.*"))),
        ?assertEqual({ok, <<"# Modules\n\n- [Main](main.md)\n- [Net.Http](net/http.md)\n">>},
                     file:read_file("docs/_index.md")),
        %% without the option the documents go under the build root, as before
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        ?assert(filelib:is_regular("build/net/http.md"))
    end).

%% report §11.4: the document of a module whose source is gone is removed
%% under the doc root and its page stays, and the build root's document is
%% left to a run that writes there
doc_root_sweeps_test() ->
    in_directory(pair(tmp()), fun() ->
        write(".", "src/net/extra.ern", "export fn two() : Int =\n    2\n"),
        Document = fun(Args) ->
                       said(["doc" | Args] ++ ["--build-root", "build", "--doc-root", "docs",
                                                "src"])
                   end,
        ?assertEqual({0, <<>>}, Document([])),
        ?assertEqual({0, <<>>}, Document(["--man"])),
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        ok = file:delete("src/net/extra.ern"),
        ?assertEqual({0, <<"removed docs/net/extra.md\n">>}, Document([])),
        ?assertEqual({0, <<>>}, Document(["--man"])),
        ?assert(filelib:is_regular("docs/man3/Ernest.Net.Extra.3ern")),
        ?assert(filelib:is_regular("build/net/extra.md")),
        ?assertEqual({ok, <<"# Modules\n\n- [Main](main.md)\n- [Net.Http](net/http.md)\n">>},
                     file:read_file("docs/_index.md"))
    end).

%% report §11.4: no run of `ern doc --man` removes a page: the page of a
%% module whose source is gone stays, and nothing is said of it, whether
%% the run is over a directory under the source root or over the source
%% root
doc_man_keeps_pages_test() ->
    in_directory(tmp(), fun() ->
        Sources = ["src/net.ern", "src/net/extra.ern", "src/net/http.ern", "src/other.ern"],
        [write(".", Source, "export fn one() : Int =\n    1\n") || Source <- Sources],
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"])),
        [ok = file:delete(Source) || Source <- Sources, Source =/= "src/net/http.ern"],
        Pages = ["build/man3/Ernest.Net.3ern", "build/man3/Ernest.Net.Extra.3ern",
                 "build/man3/Ernest.Net.Http.3ern", "build/man3/Ernest.Other.3ern"],
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--source-root", "src", "--build-root",
                                      "build", "src/net"])),
        ?assertEqual(Pages, lists:sort(filelib:wildcard("build/**/*.3ern"))),
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"])),
        ?assertEqual(Pages, lists:sort(filelib:wildcard("build/**/*.3ern")))
    end).

%% report §11.4: a `man3` under a doc root that holds the page of another
%% source's module, as an installation's holds the standard library's, is
%% left as it stands by `ern doc --man` over a project that has no such
%% module, and the run says nothing of it; and a document of another source
%% root's module under a doc root the two share is removed, since a doc
%% root holds the documents of one source root. A regression test: the
%% run removed every `Ernest.*` page of `man3` that it did not write
doc_man_keeps_another_sources_pages_test() ->
    in_directory(pair(tmp()), fun() ->
        Page = write(".", "docs/man3/Ernest.List.3ern",
                     ".\\\" Generated by ern 0.12.0 from src/stdlib/list.ern.\n"
                     ".TH \"Ernest.List\" \"3ern\" \"\" \"Ernest 0.12.0\" \"Ernest Manual\"\n"),
        {ok, Text} = file:read_file(Page),
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--doc-root", "docs", "src"])),
        ?assertEqual({ok, Text}, file:read_file(Page)),
        Document = write(".", "docs/list.md", "# Ernest module List\n"),
        ?assertEqual({0, <<"removed docs/list.md\n">>},
                     said(["doc", "--doc-root", "docs", "src"])),
        ?assertNot(filelib:is_file(Document)),
        ?assertEqual({ok, Text}, file:read_file(Page))
    end).

%% report §11.4: a page where an earlier `ern doc --man` wrote it, beside
%% its module's .erc, stands at no module's place, so a run neither removes
%% nor moves it, whether its module's source stands or is gone, and writes
%% the module's page in `man3`
doc_man_keeps_earlier_places_test() ->
    in_directory(pair(tmp()), fun() ->
        Page = fun(Name) ->
                   [".\\\" Generated by ern 0.12.0 from src.\n.TH \"Ernest.", Name,
                    "\" \"3ern\" \"\" \"Ernest 0.12.0\" \"Ernest Manual\"\n"]
               end,
        Earlier = [{"build/net/Ernest.Net.Http.3ern", Page("Net.Http")},
                   {"build/Ernest.Gone.3ern", Page("Gone")}],
        [write(".", File, Text) || {File, Text} <- Earlier],
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"])),
        ?assertEqual(["build/Ernest.Gone.3ern", "build/man3/Ernest.Main.3ern",
                      "build/man3/Ernest.Net.Http.3ern", "build/net/Ernest.Net.Http.3ern"],
                     lists:sort(filelib:wildcard("build/**/*.3ern"))),
        [?assertEqual({ok, iolist_to_binary(Text)}, file:read_file(File))
         || {File, Text} <- Earlier]
    end).

%% report §11.4, §11: `--doc-root` is taken as `--build-root` is: with a
%% single file, whose document goes to standard output, it is refused,
%% `--verbose` or not, and nothing is written there (doc_file_options_test);
%% a doc root that is not there is made; and one that is a file, or under
%% one, is refused as a document is written there
doc_root_cases_test() ->
    in_directory(pair(tmp()), fun() ->
        ?assertEqual({"ern doc: --doc-root is not taken with a file: its document goes to"
                      " standard output; ern doc --help describes the job\n", 1},
                     standard_error_of(["doc", "--verbose", "--source-root", "src",
                                        "--doc-root", "docs", "src/net/http.ern"])),
        ?assertNot(filelib:is_file("docs")),
        ?assertEqual({0, <<>>}, said(["doc", "--doc-root", "made/docs", "src"])),
        ?assert(filelib:is_regular("made/docs/net/http.md")),
        write(".", "file", ""),
        ?assertEqual(refusal("doc", "file: file already exists"),
                     said(["doc", "--doc-root", "file", "src"])),
        ?assertEqual(refusal("doc", "file/docs: not a directory"),
                     said(["doc", "--doc-root", "file/docs", "src"]))
    end).

%% report §11.4: a doc root that is not there is made where every module
%% fails too, and the run ends with the modules' errors alone, status 1,
%% its `_index.md` listing none; `--man` makes it too. A regression test:
%% the run ended with the refusal of `_index.md`'s write in a directory
%% that was not there
doc_root_made_where_all_fail_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/bad.ern", "export fn x() : Int = \"s\"\n"),
        {Errors, Status} = standard_error_of(["doc", "--doc-root", "docs", "src"]),
        ?assertEqual({1, "src/bad.ern:1:23: [type-mismatch] the body does not have the declared"
                         " result type"},
                     {Status, lists:sublist(Errors, 81)}),
        ?assertEqual(nomatch, string:find(Errors, "ern doc:")),
        ?assertEqual({ok, <<"# Modules\n\n">>}, file:read_file("docs/_index.md")),
        {ManErrors, 1} = standard_error_of(["doc", "--man", "--doc-root", "man/docs", "src"]),
        ?assertEqual(nomatch, string:find(ManErrors, "ern doc:")),
        ?assert(filelib:is_dir("man/docs"))
    end).

%% report §11.4: a document `ern doc` wrote of a module whose source is
%% gone is removed, as the build removes its .erc, its manual page stays,
%% and a file it did not write is kept. A regression test: the document
%% stayed, out of the index
doc_sweeps_documents_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Extra = write(Dir, "src/net/extra.ern", "export fn two() : Int =\n    2\n"),
    Top = write(Dir, "src/top.ern", "//! A module at the root.\n//!\n//! since 0.1.0\n\n"
                                     "export fn three() : Int =\n    3\n"),
    Document = fun(Args) ->
                   ?assertEqual(0, ern(["doc" | Args]
                                       ++ ["--build-root", BuildRoot, SourceRoot]))
               end,
    Document([]),
    Document(["--man"]),
    %% report §11.4: `ern doc` writes pages and nothing else; a regression
    %% test, a directory's pages wrote and swept the build's .erc
    ?assertEqual([], filelib:wildcard(filename:join(BuildRoot, "**/*.erc"))),
    Notes = write(BuildRoot, "net/notes.md", "# Ernest module Net.Gone\n"),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "net/extra.md"))),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "man3/Ernest.Top.3ern"))),
    ok = file:delete(Extra),
    ok = file:delete(Top),
    Document([]),
    Document(["--man"]),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "man3/Ernest.Top.3ern"))),
    ?assertNot(filelib:is_regular(filename:join(BuildRoot, "top.md"))),
    ?assertNot(filelib:is_regular(filename:join(BuildRoot, "net/extra.md"))),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "man3/Ernest.Net.Extra.3ern"))),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "net/http.md"))),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "man3/Ernest.Net.Http.3ern"))),
    ?assert(filelib:is_regular(Notes)),
    {ok, Index} = file:read_file(filename:join(BuildRoot, "_index.md")),
    ?assertEqual(nomatch, binary:match(Index, <<"Extra">>)).

%% report §11.1, §11.4: a build of a directory writes each stale `.erc` it
%% removed on standard error, a line each, without `--verbose`, and so
%% does `ern doc` of each document it removed, its path as a diagnostic
%% names it; a run that removed nothing says nothing. Written before the
%% code, which said them under `--verbose` alone
removals_said_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/old.ern", "export fn two() : Int =\n    2\n"),
        write(".", "src/main.ern", hello()),
        ?assertEqual({0, <<>>}, said(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"])),
        ok = file:delete("src/old.ern"),
        ?assertEqual({0, <<"removed build/old.erc\n">>},
                     said(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<>>}, said(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<"removed build/old.md\n">>},
                     said(["doc", "--build-root", "build", "src"])),
        ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"]))
    end).

%% report §11.1: a build of a directory under which no `.ern` is found says
%% so, with `--verbose` or without, and ends with status 0: an empty
%% directory, a root package whose `src` is gone built as `ern build .`, and
%% a build root that holds only `.erc`, which it leaves in place. A
%% regression test: each said nothing
no_source_built_test() ->
    in_directory(tmp(), fun() ->
        write(".", "package.conf", manifest_of([])),
        write(".", "src/app.ern", hello()),
        ?assertEqual({0, <<>>}, said(["build", "src"])),
        ok = filelib:ensure_path("empty"),
        ?assertEqual({0, <<"ern build: empty holds no .ern\n">>}, said(["build", "empty"])),
        ?assertEqual({0, list_to_binary(lines(["source root empty", "build root empty",
                                               "manifest package.conf",
                                               "ern build: empty holds no .ern"]))},
                     said(["build", "--verbose", "empty"])),
        ok = file:delete("src/app.ern"),
        ok = file:del_dir("src"),
        ?assertEqual({0, <<"ern build: . holds no .ern\n">>}, said(["build", "."])),
        ?assertEqual({0, <<"ern build: build holds no .ern\n">>}, said(["build", "build"])),
        ?assert(filelib:is_regular("build/app.erc"))
    end).

%% report §11.1, §11.4: a source directory emptied after a build and its
%% documents says it holds no `.ern`, and still removes each stale `.erc`,
%% and each document of a module whose source is gone, after the line;
%% `_index.md`, which stands, is written again to list none
no_source_swept_test() ->
    in_directory(tmp(), fun() ->
        write(".", "src/old.ern", "export fn two() : Int =\n    2\n"),
        ?assertEqual({0, <<>>}, said(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<>>}, said(["doc", "--build-root", "build", "src"])),
        ok = file:delete("src/old.ern"),
        ?assertEqual({0, <<"ern build: src holds no .ern\n"
                           "removed build/old.erc\n">>},
                     said(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<"ern doc: src holds no .ern\n"
                           "removed build/old.md\n">>},
                     said(["doc", "--build-root", "build", "src"])),
        ?assertEqual({ok, ["_index.md"]}, file:list_dir("build")),
        ?assertEqual({ok, <<"# Modules\n\n">>}, file:read_file("build/_index.md"))
    end).

%% report §11.4: `ern doc` of a directory under which no `.ern` is found
%% says so in its own name, with `--man` or without and with `--verbose` or
%% without, and ends with status 0, writing no document and making no doc
%% root. A regression test: it said nothing and wrote an empty `_index.md`
no_source_documented_test() ->
    in_directory(tmp(), fun() ->
        ok = filelib:ensure_path("empty"),
        Line = "ern doc: empty holds no .ern",
        ?assertEqual({0, list_to_binary(lines([Line]))}, said(["doc", "empty"])),
        ?assertEqual({0, list_to_binary(lines([Line]))},
                     said(["doc", "--man", "--doc-root", "docs", "empty"])),
        ?assertEqual({0, list_to_binary(lines(["source root empty", "build root empty",
                                               "doc root docs", Line]))},
                     said(["doc", "--verbose", "--doc-root", "docs", "empty"])),
        ?assertEqual({ok, []}, file:list_dir("empty")),
        ?assertNot(filelib:is_file("docs"))
    end).

%% report §11.4: a run of `ern doc` removes the document of a module whose
%% source is gone with `--man` or without, and its page stays, a run of
%% `--man` rewrites _index.md where it is there so that it lists no module
%% gone, and `--verbose` says each module compiled or read, each document
%% or page written and each document removed. A regression test, written
%% after the code: each run swept its own kind alone, the index kept the
%% module, and `ern doc` took no --verbose
doc_sweeps_with_man_or_without_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Extra = write(Dir, "src/net/extra.ern", "export fn two() : Int =\n    2\n"),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot, SourceRoot])),
    ok = file:delete(Extra),
    {Said, 0} = in_directory(Dir, fun() ->
                                      standard_error_of(["doc", "--verbose", "--build-root",
                                                         "build", "src"])
                                  end),
    ?assert(filelib:is_regular(filename:join(BuildRoot, "man3/Ernest.Net.Extra.3ern"))),
    ?assertNot(filelib:is_regular(filename:join(BuildRoot, "net/extra.md"))),
    Lines = unicode:characters_to_binary(Said),
    ?assertMatch({_, _}, binary:match(Lines, <<"removed build/net/extra.md\n">>)),
    ?assertEqual(nomatch, binary:match(Lines, <<"man3">>)),
    %% a module whose source is gone since the last CommonMark run, swept
    %% by a run of --man, leaves the index too
    Gone = write(Dir, "src/net/gone.ern", "export fn three() : Int =\n    3\n"),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    {ok, Before} = file:read_file(filename:join(BuildRoot, "_index.md")),
    ?assertMatch({_, _}, binary:match(Before, <<"Net.Gone">>)),
    ok = file:delete(Gone),
    ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot, SourceRoot])),
    ?assertNot(filelib:is_regular(filename:join(BuildRoot, "net/gone.md"))),
    {ok, After} = file:read_file(filename:join(BuildRoot, "_index.md")),
    ?assertEqual(nomatch, binary:match(After, <<"Net.Gone">>)),
    ?assertMatch({_, _}, binary:match(After, <<"Net.Http">>)),
    %% a run that writes and compiles says so, of a source newer than its
    %% page, as make compares times, to the second
    Http = filename:join(SourceRoot, "net/http.ern"),
    {ok, Text} = file:read_file(Http),
    ok = file:write_file(Http, [Text, "\nexport fn four() : Int =\n    4\n"]),
    ok = file:write_file_info(Http, #file_info{mtime = erlang:system_time(second) + 2},
                              [{time, posix}]),
    {Written, 0} = in_directory(Dir, fun() ->
                                         standard_error_of(["doc", "--verbose", "--build-root",
                                                            "build", "src"])
                                     end),
    [?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Written), Line))
     || Line <- [<<"compiled Net.Http from src/net/http.ern\n">>,
                 <<"wrote build/net/http.md\n">>]].

%% A file's last modification, in the host's seconds, and the same set.
modified(File) ->
    {ok, #file_info{mtime = Time}} = file:read_file_info(File, [{time, posix}]),
    Time.

set_modified(File, Time) ->
    ok = file:write_file_info(File, #file_info{mtime = Time, atime = Time}, [{time, posix}]).

%% Run run with libs/markdown's code loaded from a copy in Dir whose time
%% is Time, and then from its build again, so that the code `ern doc --man`
%% lays a page out with has a time of the test's and the tree's file is not
%% touched.
with_markdown_modified(Time, Dir, Run) ->
    {ok, Built} = ern_code:own_file('ern@markdown'),
    Copy = filename:join(Dir, "markdown.erc"),
    {ok, _} = file:copy(Built, Copy),
    set_modified(Copy, Time),
    loaded_from(Copy),
    try Run() after loaded_from(Built) end.

loaded_from(File) ->
    _ = code:purge('ern@markdown'),
    {ok, Beam} = file:read_file(File),
    {module, 'ern@markdown'} = code:load_binary('ern@markdown', File, Beam).

%% report §11.4: `ern doc src-dir`, with --man or without, writes a
%% module's page only where none is there or the one there is older than
%% the module's source or its .erc in build-root, and _index.md only where
%% its text would differ. A page is given a time ahead of all it is made
%% from to be current; one left alone keeps that time, and a manual page
%% left alone was laid out by no runtime.
doc_writes_outdated_pages_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Document = fun() ->
                   ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
                   ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot,
                                        SourceRoot]))
               end,
    Http = [filename:join(BuildRoot, "net/http.md"),
            filename:join(BuildRoot, "man3/Ernest.Net.Http.3ern")],
    Main = [filename:join(BuildRoot, "main.md"),
            filename:join(BuildRoot, "man3/Ernest.Main.3ern")],
    Index = filename:join(BuildRoot, "_index.md"),
    Ahead = os:system_time(second) + 3600,
    Document(),
    [set_modified(File, Ahead) || File <- [Index | Http ++ Main]],
    Document(),
    ?assertEqual([Ahead, Ahead, Ahead, Ahead], [modified(File) || File <- Http ++ Main]),
    %% the index's text is the same, so it is left as it is; this line
    %% written after the code, a regression test
    ?assertEqual(Ahead, modified(Index)),
    %% the module's source newer than its pages
    set_modified(filename:join(SourceRoot, "net/http.ern"), Ahead + 1),
    Document(),
    ?assert(lists:all(fun(File) -> modified(File) < Ahead end, Http)),
    ?assertEqual([Ahead, Ahead], [modified(File) || File <- Main]),
    %% the module's .erc, which `ern build` wrote in build-root, newer
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, SourceRoot])),
    set_modified(filename:join(BuildRoot, "main.erc"), Ahead + 1),
    [set_modified(File, Ahead + 1) || File <- Http],
    Document(),
    ?assert(lists:all(fun(File) -> modified(File) < Ahead end, Main)),
    ?assertEqual([Ahead + 1, Ahead + 1], [modified(File) || File <- Http]).

%% report §11.4: _index.md is written where its text would differ from the
%% one there: a module added changes it, and a link at its place is no index
%% and is replaced. A regression test, written after the code; not covered:
%% an index its owner may not write, which is refused as a page is
doc_writes_index_where_it_differs_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Index = filename:join(BuildRoot, "_index.md"),
    Document = fun() ->
                   ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot]))
               end,
    Document(),
    Ahead = os:system_time(second) + 3600,
    set_modified(Index, Ahead),
    write(Dir, "src/util.ern", "export fn one() : Int =\n    1\n"),
    Document(),
    ?assert(modified(Index) < Ahead),
    {ok, Text} = file:read_file(Index),
    ?assertMatch({_, _}, binary:match(Text, <<"- [Util](util.md)\n">>)),
    Other = write(Dir, "other.md", Text),
    ok = file:delete(Index),
    ok = file:make_symlink(Other, Index),
    Document(),
    ?assertMatch({ok, #file_info{type = regular}}, file:read_link_info(Index)),
    ?assertEqual({ok, Text}, file:read_file(Index)).

%% A build root under Dir, made, and its _index.md's path in it. A job that
%% opened a named pipe the tests below put there, which nothing writes,
%% would wait on it forever, so its test fails at the time EUnit gives
%% every test.
index_of(Dir) ->
    BuildRoot = filename:join(Dir, "build"),
    ok = filelib:ensure_path(BuildRoot),
    {BuildRoot, filename:join(BuildRoot, "_index.md")}.

%% report §11, §11.4: a named pipe at _index.md is no index: a run of `ern
%% doc` does not open it, and writes the index, a regular file, in its
%% place. It does not cover a device or a socket
doc_index_pipe_replaced_test() ->
    Dir = pair(tmp()),
    {BuildRoot, Index} = index_of(Dir),
    "" = os:cmd("mkfifo " ++ Index),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, filename:join(Dir, "src")])),
    ?assertMatch({ok, #file_info{type = regular}}, file:read_link_info(Index)),
    {ok, Text} = file:read_file(Index),
    ?assertMatch({_, _}, binary:match(Text, <<"- [Net.Http](net/http.md)\n">>)).

%% report §11, §11.4: a link at _index.md to a named pipe is no index: a run
%% of `ern doc` does not follow it, writes the index, a regular file, in the
%% link's place, and leaves the pipe it led to. It does not cover a link
%% to a device or a socket, nor a link to a link
doc_index_link_to_pipe_replaced_test() ->
    Dir = pair(tmp()),
    {BuildRoot, Index} = index_of(Dir),
    Pipe = filename:join(Dir, "pipe"),
    "" = os:cmd("mkfifo " ++ Pipe),
    ok = file:make_symlink(Pipe, Index),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, filename:join(Dir, "src")])),
    ?assertMatch({ok, #file_info{type = regular}}, file:read_link_info(Index)),
    ?assertMatch({ok, #file_info{type = other}}, file:read_link_info(Pipe)).

%% report §11, §11.4: a run of `--man` writes no index, and a named pipe at
%% _index.md is none there: the run does not open it, and leaves it. It
%% does not cover a device or a socket
doc_man_index_pipe_left_test() ->
    Dir = pair(tmp()),
    {BuildRoot, Index} = index_of(Dir),
    "" = os:cmd("mkfifo " ++ Index),
    ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot,
                         filename:join(Dir, "src")])),
    ?assertMatch({ok, #file_info{type = other}}, file:read_link_info(Index)).

%% report §11.4: a run of `--man` writes no index, and a link at _index.md is
%% none there, though it leads to a regular file that holds an index's text:
%% the run leaves the link and the file it leads to as they were. The text
%% lists a module gone, so that a run that read it would find it differ.
%% It does not cover a link to nothing, nor to a named pipe
doc_man_index_link_left_test() ->
    Dir = pair(tmp()),
    {BuildRoot, Index} = index_of(Dir),
    SourceRoot = filename:join(Dir, "src"),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    {ok, Written} = file:read_file(Index),
    Text = <<Written/binary, "- [Gone](gone.md)\n">>,
    Other = write(Dir, "other.md", Text),
    ok = file:delete(Index),
    ok = file:make_symlink(Other, Index),
    ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot, SourceRoot])),
    ?assertMatch({ok, #file_info{type = symlink}}, file:read_link_info(Index)),
    ?assertEqual({ok, Text}, file:read_file(Other)).

%% report §11.4: a module whose .erc in build-root is as new as its source
%% is read from the .erc and not compiled again, and one whose source is
%% newer is compiled. The source is changed under a .erc given a later time,
%% so that a page made from the .erc and one made from the source differ. A
%% regression test, written after the code; a manual page is read from the
%% .erc by the same code, and is not covered
doc_reads_current_erc_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, SourceRoot])),
    Source = filename:join(SourceRoot, "net/http.ern"),
    {ok, Old} = file:read_file(Source),
    ok = file:write_file(Source, ["//! Requests, as the source says now.\n\n", Old]),
    Now = os:system_time(second),
    set_modified(Source, Now - 10),
    set_modified(filename:join(BuildRoot, "net/http.erc"), Now - 5),
    Page = filename:join(BuildRoot, "net/http.md"),
    Said = fun() ->
                   ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
                   {ok, Text} = file:read_file(Page),
                   binary:match(Text, <<"as the source says now">>) =/= nomatch
           end,
    ?assertNot(Said()),
    set_modified(Source, Now + 3600),
    ?assert(Said()).

%% report §11.4: where every document or page is as new as what it is made
%% from, nothing is compiled: a source that no longer parses, older than its
%% page and its .erc, is not read, and the job succeeds with every page left
%% as it is. Once its page is older than it, it is compiled and the job
%% fails. A regression test, written after the code
doc_compiles_nothing_where_current_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, SourceRoot])),
    Document = fun(Args) ->
                   ern_err(["doc" | Args] ++ ["--build-root", BuildRoot, SourceRoot])
               end,
    ?assertEqual(0, Document([])),
    ?assertEqual(0, Document(["--man"])),
    Source = filename:join(SourceRoot, "main.ern"),
    ok = file:write_file(Source, "export fn main( : Unit = ()\n"),
    Past = os:system_time(second) - 3600,
    set_modified(Source, Past),
    Pages = [filename:join(BuildRoot, Name) || Name <- ["main.md", "man3/Ernest.Main.3ern"]],
    Written = [modified(File) || File <- Pages],
    ?assertEqual(0, Document([])),
    ?assertEqual(0, Document(["--man"])),
    ?assertEqual(Written, [modified(File) || File <- Pages]),
    set_modified(Source, os:system_time(second) + 3600),
    ?assertEqual(1, Document([])),
    ?assertMatch({_, _}, said_text(<<"main.ern:1:">>)).

%% Three modules under Dir's src, Good, Bad, whose source is BadText, and
%% User, which uses Bad, and their sources' paths.
beside_bad(Dir, BadText) ->
    {write(Dir, "src/good.ern", "export fn one() : Int =\n    1\n"),
     write(Dir, "src/bad.ern", BadText),
     write(Dir, "src/user.ern", "export fn three() : Int =\n    Bad.two() + 1\n")}.

bad_module() ->
    "export fn two() : Int =\n    2\n".

%% A Bad that does not type-check.
broken_bad_module() ->
    "export fn two(n : Int) : Int =\n    n + \"x\"\n".

%% report §11.4, §11.1: `ern doc src-dir`, with --man or without, beside a
%% module that does not compile writes the other module's document or
%% page, and none of the module that failed or of the one that uses it;
%% every failure is reported as the build reports it, the module that uses
%% the one that failed named in a line of its own, and the status is 1. On
%% a first run the module that failed has no document and no line in
%% _index.md, which lists each module whose document stands. Written with
%% the code, before which the job wrote nothing where a module failed
doc_beside_a_failed_module_test() ->
    Dir = tmp(),
    beside_bad(Dir, broken_bad_module()),
    BuildRoot = filename:join(Dir, "build"),
    Document = fun(Args) ->
                   in_directory(Dir, fun() ->
                                         standard_error_of(["doc" | Args]
                                                           ++ ["--build-root", "build", "src"])
                                     end)
               end,
    Skipped = <<"ern doc: User is not compiled, since it names Bad, which failed\n">>,
    Index = filename:join(BuildRoot, "_index.md"),
    Listed = <<"# Modules\n\n- [Good](good.md)\n">>,
    Standing = fun(Names) -> [Name || Name <- Names,
                                      filelib:is_regular(filename:join(BuildRoot, Name))] end,
    [begin
         {Said, Status} = Document(Args),
         ?assertEqual(1, Status),
         Lines = unicode:characters_to_binary(Said),
         ?assertMatch({_, _}, binary:match(Lines, <<"src/bad.ern:2:">>)),
         ?assertMatch({_, _}, binary:match(Lines, Skipped)),
         ?assert(filelib:is_regular(filename:join(BuildRoot, Written))),
         ?assertEqual([], Standing(Left)),
         ?assertEqual({ok, Listed}, file:read_file(Index))
     end || {Args, Written, Left} <- [{[], "good.md", ["bad.md", "user.md"]},
                                      {["--man"], "man3/Ernest.Good.3ern",
                                       ["man3/Ernest.Bad.3ern", "man3/Ernest.User.3ern"]}]].

%% report §11.4: a run beside a module that does not compile writes the
%% other module's outdated document or page again, and leaves as it is the
%% one an earlier run wrote of the module that failed and of the one that
%% uses it, outdated as each is; _index.md keeps their lines. The pages are
%% given a time behind their sources, so that one left alone keeps it.
%% Written with the code, before which the job wrote nothing where a module
%% failed
doc_leaves_a_failed_modules_page_test() ->
    Dir = tmp(),
    {Good, Bad, User} = beside_bad(Dir, bad_module()),
    BuildRoot = filename:join(Dir, "build"),
    Document = fun(Args) ->
                   ern_err(["doc" | Args] ++ ["--build-root", BuildRoot, filename:join(Dir, "src")])
               end,
    ?assertEqual(0, Document([])),
    ?assertEqual(0, Document(["--man"])),
    Index = filename:join(BuildRoot, "_index.md"),
    Listed = <<"# Modules\n\n- [Bad](bad.md)\n- [Good](good.md)\n- [User](user.md)\n">>,
    ?assertEqual({ok, Listed}, file:read_file(Index)),
    Pages = fun(Name, Module) -> [filename:join(BuildRoot, Name ++ ".md"),
                                  filename:join(BuildRoot,
                                                "man3/Ernest." ++ Module ++ ".3ern")] end,
    ok = file:write_file(Good, ["//! Good things, as the source says now.\n\n",
                                "export fn one() : Int =\n    1\n"]),
    ok = file:write_file(Bad, broken_bad_module()),
    Past = os:system_time(second) - 3600,
    [set_modified(File, Past) || File <- Pages("good", "Good") ++ Pages("bad", "Bad")
                                     ++ Pages("user", "User")],
    [set_modified(File, Past + 1) || File <- [Good, Bad, User]],
    ?assertEqual(1, Document([])),
    ?assertEqual(1, Document(["--man"])),
    ?assertEqual([Past, Past, Past, Past],
                 [modified(File) || File <- Pages("bad", "Bad") ++ Pages("user", "User")]),
    [begin
         {ok, Text} = file:read_file(File),
         ?assertMatch({_, _}, binary:match(Text, <<"as the source says now">>))
     end || File <- Pages("good", "Good")],
    ?assertEqual({ok, Listed}, file:read_file(Index)).

%% report §11.4: a run in which a module failed removes no document of a
%% module whose source is gone, and writes _index.md without it; once the
%% module that failed is mended, a run of each kind removes the document,
%% and the page stays.
%% The pages are given a time behind their sources, so that the broken
%% module's are outdated. Written after the code, which held the condition
%% already, so a regression test; it covers a module that failed to
%% type-check, and not one refused before it is compiled
doc_sweeps_after_no_failure_test() ->
    Dir = tmp(),
    {_Good, Bad, User} = beside_bad(Dir, bad_module()),
    Gone = write(Dir, "src/gone.ern", "export fn four() : Int =\n    4\n"),
    BuildRoot = filename:join(Dir, "build"),
    Document = fun(Args) ->
                   ern_err(["doc" | Args] ++ ["--build-root", BuildRoot, filename:join(Dir, "src")])
               end,
    ?assertEqual(0, Document([])),
    ?assertEqual(0, Document(["--man"])),
    GonePages = [filename:join(BuildRoot, "gone.md"),
                 filename:join(BuildRoot, "man3/Ernest.Gone.3ern")],
    Index = filename:join(BuildRoot, "_index.md"),
    ok = file:delete(Gone),
    ok = file:write_file(Bad, broken_bad_module()),
    Past = os:system_time(second) - 3600,
    [set_modified(File, Past)
     || Name <- ["bad.md", "man3/Ernest.Bad.3ern", "user.md", "man3/Ernest.User.3ern"],
        File <- [filename:join(BuildRoot, Name)]],
    [set_modified(File, Past + 1) || File <- [Bad, User]],
    ?assertEqual(1, Document([])),
    ?assertEqual(1, Document(["--man"])),
    ?assertEqual([true, true], [filelib:is_regular(File) || File <- GonePages]),
    {ok, Listed} = file:read_file(Index),
    ?assertEqual(nomatch, binary:match(Listed, <<"Gone">>)),
    ok = file:write_file(Bad, bad_module()),
    ?assertEqual(0, Document([])),
    ?assertEqual(0, Document(["--man"])),
    ?assertEqual([false, true], [filelib:is_regular(File) || File <- GonePages]),
    ?assertEqual({ok, <<"# Modules\n\n- [Bad](bad.md)\n- [Good](good.md)\n- [User](user.md)\n">>},
                 file:read_file(Index)).

%% report §11.4, §11.1: a .erc at a module's place that is not the module's,
%% compiled from another source or holding another module, is not read for
%% its page, which is made from the module compiled. A regression test,
%% written after the code; it covers a .erc compiled from another source,
%% and not one holding another module or one this toolchain does not read,
%% which the same check refuses
doc_reads_only_the_modules_erc_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Elsewhere = write(Dir, "elsewhere/main.ern",
                      "//! Another Main, compiled from elsewhere.\n\n"
                      "export fn two() : Int =\n    2\n"),
    ?assertEqual(0, ern(["build", "--source-root", filename:dirname(Elsewhere),
                         "--build-root", BuildRoot, Elsewhere])),
    set_modified(filename:join(SourceRoot, "main.ern"), os:system_time(second) - 3600),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    {ok, Page} = file:read_file(filename:join(BuildRoot, "main.md")),
    ?assertEqual(nomatch, binary:match(Page, <<"compiled from elsewhere">>)),
    ?assertMatch({_, _}, binary:match(Page, <<"## Main.main">>)).

%% report §11.4: a page older than any file of the toolchain's own code is
%% written again, though its module's source is older than it and no .erc
%% is there; the code the job runs, ern_cli's, is one such file
doc_writes_pages_older_than_toolchain_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Page = filename:join(BuildRoot, "main.md"),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    Toolchain = modified(code:which(ern_cli)),
    set_modified(filename:join(SourceRoot, "main.ern"), Toolchain - 2),
    set_modified(Page, Toolchain - 1),
    ?assertEqual(0, ern(["doc", "--build-root", BuildRoot, SourceRoot])),
    ?assert(modified(Page) > Toolchain - 1).

%% report §11.4: a manual page older than libs/markdown's compiled code,
%% which lays it out, is written again, and a document in CommonMark, which
%% it does not lay out, is not. The code is given a time ahead of the
%% pages' by loading a copy of it, so that the tree's is not touched.
doc_writes_pages_older_than_markdown_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Document = fun(Args) ->
                   ?assertEqual(0, ern(["doc" | Args]
                                       ++ ["--build-root", BuildRoot, SourceRoot]))
               end,
    Page = filename:join(BuildRoot, "man3/Ernest.Main.3ern"),
    Markdown = filename:join(BuildRoot, "main.md"),
    Document([]),
    Document(["--man"]),
    Ahead = os:system_time(second) + 3600,
    set_modified(Page, Ahead),
    set_modified(Markdown, Ahead),
    with_markdown_modified(Ahead + 1, Dir, fun() -> Document([]), Document(["--man"]) end),
    ?assert(modified(Page) < Ahead),
    ?assertEqual(Ahead, modified(Markdown)).

%% report §11.4, §11.9: `ern doc --man` in a root package that holds a
%% `VERSION` names in each page's footer the package, as the module's
%% `since` line names it, the first segment of its path, and that version,
%% for a module at the package's top and one under it, over a directory
%% and for a file. The header's `Ernest Manual`, the comment that names
%% the toolchain's version text, the document's last line and `_index.md`
%% stay as they were. Written with the code, before which the footer named
%% Ernest's release on every page
doc_man_package_footer_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        ?assertEqual({0, <<>>}, said(["doc", "--man", "src"])),
        ?assertEqual([title_line("Epx", "epx 0.7.0"), title_line("Epx.Gc", "epx 0.7.0")],
                     [title_of(Page) || Page <- ["build/man3/Ernest.Epx.3ern",
                                                 "build/man3/Ernest.Epx.Gc.3ern"]]),
        {ok, Page} = file:read_file("build/man3/Ernest.Epx.Gc.3ern"),
        ?assertMatch({0, _}, binary:match(Page, <<".\\\" ",
                                                  (generated_text("src/epx/gc.ern"))/binary>>)),
        {0, File} = said(["doc", "--man", "src/epx/gc.ern"]),
        ?assertMatch({_, _}, binary:match(File, title_line("Epx.Gc", "epx 0.7.0"))),
        ?assertEqual({0, <<>>}, said(["doc", "src"])),
        {ok, Document} = file:read_file("build/epx/gc.md"),
        ?assertMatch({_, _}, binary:match(Document, generated_text("src/epx/gc.ern"))),
        ?assertEqual({ok, <<"# Modules\n\n- [Epx](epx.md)\n- [Epx.Gc](epx/gc.md)\n">>},
                     file:read_file("build/_index.md"))
    end).

%% report §11.4, §11.9: the footer is the toolchain's version text where
%% the root package holds no `VERSION`, where its `VERSION` is not of its
%% form, which refuses nothing, and where the job has no root package of
%% its own, though its working directory holds a `VERSION`. Written with
%% the code
doc_man_footer_without_version_test() ->
    Dir = epx_package("0.7.0"),
    Footer = fun() ->
                 ?assertEqual({0, <<>>}, said(["doc", "--man", "--build-root", "build", "src"])),
                 Title = title_of("build/man3/Ernest.Epx.3ern"),
                 ok = file:del_dir_r("build/man3"),
                 Title
             end,
    Ernest = title_line("Epx", ["Ernest ", ern_helpers:roff_escaped(ern_release:version_text())]),
    in_directory(Dir, fun() ->
        ?assertEqual(Ernest, Footer()),
        ok = file:delete("VERSION"),
        ?assertEqual(Ernest, Footer()),
        write(".", "VERSION", "0.7.0\n"),
        ok = file:delete("package.conf"),
        ?assertEqual(Ernest, Footer())
    end).

%% report §11.4: a manual page is not written again for its `VERSION`'s
%% time alone: a `VERSION` newer than the page that holds the version the
%% page's footer names leaves the page as it is, and one changed to another
%% version writes it again, naming that version; a document in CommonMark,
%% which has no footer, is not written again. Written before the code for
%% the first, where the page was written again with the same footer
doc_man_page_not_written_for_version_time_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        Page = "build/man3/Ernest.Epx.3ern",
        Document = "build/epx.md",
        Both = fun() ->
                   ?assertEqual({0, <<>>}, said(["doc", "src"])),
                   ?assertEqual({0, <<>>}, said(["doc", "--man", "src"]))
               end,
        Both(),
        Ahead = os:system_time(second) + 3600,
        [set_modified(File, Ahead) || File <- [Page, Document]],
        set_modified("VERSION", Ahead + 1),
        Both(),
        ?assertEqual([Ahead, Ahead], [modified(Page), modified(Document)]),
        write(".", "VERSION", "0.7.1\n"),
        set_modified("VERSION", Ahead + 1),
        Both(),
        ?assertEqual(Ahead, modified(Document)),
        ?assert(modified(Page) < Ahead),
        ?assertEqual(title_line("Epx", "epx 0.7.1"), title_of(Page))
    end).

%% report §11.4: a manual page whose footer would differ from the one it
%% holds is written again, though it is as new as all it is made from:
%% after its `VERSION` is removed, made not of its form, or changed with an
%% older time than the page's; a page whose footer holds is left as it is.
%% A regression test: each kept the version the page named
doc_man_footer_written_again_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        Page = "build/man3/Ernest.Epx.3ern",
        Ernest = title_line("Epx", ["Ernest ", ern_helpers:roff_escaped(
                                                   ern_release:version_text())]),
        Written = fun() ->
                      ?assertEqual({0, <<>>}, said(["doc", "--man", "src"])),
                      title_of(Page)
                  end,
        Ahead = fun() ->
                    Time = os:system_time(second) + 3600,
                    set_modified(Page, Time),
                    set_modified("VERSION", Time - 60),
                    Time
                end,
        ?assertEqual(title_line("Epx", "epx 0.7.0"), Written()),
        Kept = Ahead(),
        ?assertEqual(title_line("Epx", "epx 0.7.0"), Written()),
        ?assertEqual(Kept, modified(Page)),
        write(".", "VERSION", "0.7.1\n"),
        Ahead(),
        ?assertEqual(title_line("Epx", "epx 0.7.1"), Written()),
        write(".", "VERSION", "0.7\n"),
        Ahead(),
        ?assertEqual(Ernest, Written()),
        write(".", "VERSION", "0.7.2\n"),
        Ahead(),
        ?assertEqual(title_line("Epx", "epx 0.7.2"), Written()),
        Ahead(),
        ok = file:delete("VERSION"),
        ?assertEqual(Ernest, Written())
    end).

%% report §11.4, §11.9: `ern doc --man` given a named package's `.erc`
%% names in the footer that package and the version its own `VERSION`
%% holds, and the toolchain's version text where that `VERSION` gives no
%% version; a module outside the named packages, given by its `.erc`, names
%% the root package's. A regression test: the named package's page named
%% the root package's version
doc_man_named_package_footer_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        whole_package("leaf", "1.2.0", []),
        write(".", "package.conf", manifest_of([{"leaf", "1.2.0"}])),
        ?assertEqual({0, <<>>}, said(["build", "src"])),
        Footer = fun(Erc) ->
                     {0, Page} = said(["doc", "--man", Erc]),
                     hd([Line || <<".TH ", _/binary>> = Line
                                     <- binary:split(Page, <<"\n">>, [global])])
                 end,
        ?assertEqual(title_line("Leaf", "leaf 1.2.0"), Footer("lib/leaf/build/leaf.erc")),
        ?assertEqual(title_line("Epx", "epx 0.7.0"), Footer("build/epx.erc")),
        write(".", "lib/leaf/VERSION", "1.2\n"),
        ?assertEqual(title_line("Leaf", ["Ernest ", ern_helpers:roff_escaped(
                                                         ern_release:version_text())]),
                     Footer("lib/leaf/build/leaf.erc"))
    end).

%% report §11.9, §11.4: a `VERSION` longer than 4 KiB is not of its form,
%% and one of 4 KiB is: a named package's is refused by the build, and the
%% root package's gives a page's footer no version. A regression test: a
%% `VERSION` was read whole, and a version of 4,097 bytes held
version_bounded_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        Long = fun(Size) -> ["1", lists:duplicate(Size - 6, $0), ".0.0\n"] end,
        whole_package("leaf", "1.2.0", []),
        write(".", "package.conf", manifest_of([{"leaf", "1.2.0"}])),
        write(".", "lib/leaf/VERSION", Long(4097)),
        ?assertEqual(refusal("build", "package.conf: lib/leaf/VERSION is not one line that"
                                      " holds a version"),
                     said(["build", "src"])),
        write(".", "lib/leaf/VERSION", Long(4096)),
        ?assertMatch({1, <<"ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf"
                           " holds 1000", _/binary>>},
                     said(["build", "src"])),
        write(".", "lib/leaf/VERSION", "1.2.0\n"),
        ?assertEqual({0, <<>>}, said(["build", "src"])),
        write(".", "VERSION", Long(4097)),
        {0, Page} = said(["doc", "--man", "build/epx.erc"]),
        ?assertMatch({_, _}, binary:match(Page, title_line("Epx", ["Ernest ",
                                                                  ern_helpers:roff_escaped(
                                                                      ern_release:version_text())
                                                                 ])))
    end).

%% report §11.4: `ern doc --man` with nothing to write looks at its
%% package's `VERSION` and lists the toolchain's libraries as often for two
%% pages as for eight. A regression test: each was done once a page
doc_man_footer_read_once_test() ->
    in_directory(epx_package("0.7.0\n"), fun() ->
        Asked = fun(Count) ->
                    [write(".", "src/epx/m" ++ integer_to_list(N) ++ ".ern",
                           "//! A module.\n\nexport fn one() : Int =\n    1\n")
                     || N <- lists:seq(1, Count)],
                    ?assertEqual({0, <<>>}, said(["doc", "--man", "src"])),
                    {calls_of({ern_tree, libraries, 0}, ["doc", "--man", "src"]),
                     versions_read(["doc", "--man", "src"])}
                end,
        ?assertEqual(Asked(0), Asked(6))
    end).

%% How often the job Args called the function MFA, an exported one, or a
%% local one, which its module calls too.
calls_of(MFA, Args) ->
    traced_calls(MFA, Args, fun(_) -> true end, global).

local_calls_of(MFA, Args) ->
    traced_calls(MFA, Args, fun(_) -> true end, local).

%% How often the job Args looked at a file named `VERSION`.
versions_read(Args) ->
    traced_calls({file, read_file_info, 2}, Args,
                 fun([File | _]) -> filename:basename(File) =:= "VERSION" end, global).

%% How often the job Args called the function MFA with arguments Counted
%% holds of, the calls from other modules or, Scope being `local`, from its
%% own too, a trace session of the test's own counting them.
traced_calls(MFA, Args, Counted, Scope) ->
    Self = self(),
    Counter = spawn(fun() -> counted_calls(Self, Counted, 0) end),
    Session = trace:session_create(?MODULE, Counter, []),
    try
        1 = trace:function(Session, MFA, true, [Scope]),
        _ = trace:process(Session, all, true, [call]),
        said(Args),
        Delivered = trace:delivered(Session, all),
        receive {trace_delivered, all, Delivered} -> ok end,
        Counter ! {count, Self},
        receive {count, Counter, Count} -> Count end
    after
        trace:session_destroy(Session),
        exit(Counter, kill)
    end.

counted_calls(Owner, Counted, Count) ->
    receive
        {trace, _, call, {_, _, Arguments}} ->
            counted_calls(Owner, Counted, Count + case Counted(Arguments) of
                                                      true -> 1;
                                                      false -> 0
                                                  end);
        {count, Owner} ->
            Owner ! {count, self(), Count}
    end.

%% A root package in a new directory: its manifest naming no package, its
%% `VERSION` holding Version, and two modules, `Epx` at its top and
%% `Epx.Gc` under it.
epx_package(Version) ->
    Dir = tmp(),
    write(Dir, "package.conf", manifest_of([])),
    write(Dir, "VERSION", Version),
    write(Dir, "src/epx.ern", "//! Pixels.\n\nexport fn one() : Int =\n    1\n"),
    write(Dir, "src/epx/gc.ern", "//! A context.\n\nexport fn two() : Int =\n    2\n"),
    Dir.

%% Report §11.4: a manual page's `.TH` line, the page Ernest.Name in
%% section 3ern, its footer Footer and its manual `Ernest Manual`; and the
%% line of the page at Path that begins `.TH`.
title_line(Name, Footer) ->
    iolist_to_binary([".TH \"Ernest.", Name, "\" \"3ern\" \"\" \"", Footer,
                      "\" \"Ernest Manual\""]).

title_of(Path) ->
    {ok, Page} = file:read_file(Path),
    hd([Line || <<".TH ", _/binary>> = Line <- binary:split(Page, <<"\n">>, [global])]).

%% Report §11.4: the line that ends a document, naming the toolchain's
%% version text and Source, which a manual page holds as a comment at the
%% head of its source.
generated_text(Source) ->
    iolist_to_binary(["Generated by ern ", ern_release:version_text(), " from ", Source, ".\n"]).

%% report §9, §11.4: the prelude's page, which no source of the directory
%% makes, is written where it is older than the toolchain's code, or, as a
%% manual page, than libs/markdown's, and is otherwise left alone. A file
%% at its place stands for a page, given its time.
prelude_pages_follow_code_test_() ->
    {timeout, 120, fun prelude_pages_follow_code/0}.

prelude_pages_follow_code() ->
    BuildRoot = tmp(),
    Document = fun(Args) ->
                   ?assertEqual(0, ern(["doc" | Args]
                                       ++ ["--build-root", BuildRoot,
                                           "src/stdlib"]))
               end,
    Ahead = os:system_time(second) + 3600,
    Prelude = write(BuildRoot, "prelude.md", "kept\n"),
    set_modified(Prelude, Ahead),
    Document([]),
    ?assertEqual({ok, <<"kept\n">>}, file:read_file(Prelude)),
    set_modified(Prelude, modified(code:which(ern_cli)) - 1),
    Document([]),
    ?assertMatch({ok, <<"# Ernest prelude\n", _/binary>>}, file:read_file(Prelude)),
    Manual = write(BuildRoot, "man3/Ernest.Prelude.3ern", "kept\n"),
    set_modified(Manual, Ahead),
    with_markdown_modified(Ahead + 1, tmp(), fun() -> Document(["--man"]) end),
    ?assertMatch({ok, <<".\\\" Generated by ern ", _/binary>>}, file:read_file(Manual)).

%% report §11.4, §11.8: a document whose title names no module at its
%% place is kept, however long the title, and one the sweep cannot read is
%% refused with the host's reason and status 1. A regression test: the
%% sweep made an atom of each title, and a long one, or a document it could
%% not read, ended it as a failure of ern itself
doc_sweep_reads_titles_as_text_test() ->
    Dir = pair(tmp()),
    SourceRoot = filename:join(Dir, "src"),
    BuildRoot = filename:join(Dir, "build"),
    Notes = write(BuildRoot, "notes.md", "# Ernest module " ++ lists:duplicate(300, $A) ++ "\n"),
    ?assertEqual(0, ern_err(["doc", "--build-root", BuildRoot, SourceRoot])),
    ?assert(filelib:is_regular(Notes)),
    ok = file:change_mode(Notes, 8#000),
    ?assertEqual(1, ern_err(["doc", "--build-root", BuildRoot, SourceRoot])),
    ?assertMatch({_, _}, said_text(<<"notes.md: permission denied">>)),
    ok = file:change_mode(Notes, 8#644).

%% report §11.4: a manual page is UTF-8 text. A regression test: the
%% prelude's wrote its `§` as one byte of Latin-1
doc_man_utf8_test_() ->
    {timeout, 120,
     fun() ->
         BuildRoot = filename:join(tmp(), "build"),
         ?assertEqual(0, ern(["doc", "--man", "--build-root", BuildRoot,
                              "src/stdlib"])),
         Pages = filelib:wildcard(filename:join(BuildRoot, "**/*.3ern")),
         ?assert(lists:member(filename:join(BuildRoot, "man3/Ernest.Prelude.3ern"), Pages)),
         [?assertMatch({Page, true}, {Page, is_list(unicode:characters_to_list(Bytes))})
          || Page <- Pages, {ok, Bytes} <- [file:read_file(Page)]]
     end}.

%% report §11.1: the compiled module carries its documentation as EEP 48's
%% Docs chunk, so the host's own tools read an Ernest module
docs_chunk_test() ->
    Dir = tmp(),
    Source = write(Dir, "shapes.ern",
                   "/// A shape.\n"
                   "/// since 0.2.0\n"
                   "export type Shape = Dot | At(x : Int, y : Int)\n"
                   "/// Twice n.\n"
                   "export fn twice(n : Int) : Int = 2 * n\n"),
    BuildRoot = filename:join(Dir, "build"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, "--build-root", BuildRoot,
                         Source])),
    {ok, Beam} = file:read_file(filename:join(BuildRoot, "shapes.erc")),
    {ok, Docs} = ern_docs:read(Beam),
    {docs_v1, _, ernest, <<"text/markdown">>, none, Meta, Entries} = Docs,
    ?assertEqual(<<"shapes.ern">>, maps:get(source, Meta)),
    %% the parameter list as written, for the shell's completion
    ?assertMatch([{{type, 'Shape', 0}, _, [<<"type Shape = Dot | At(x : Int, y : Int)">>],
                   #{<<"en">> := <<"A shape.\nsince 0.2.0">>}, #{items := _}},
                  {{function, twice, 1}, _, [<<"Shapes.twice(n : Int) : Int">>],
                   #{<<"en">> := <<"Twice n.">>}, #{params := [n]}}],
                 Entries),
    %% Erlang's own documentation reader finds it, in a copy of the module
    %% under its Erlang name on the code path
    ErlangModule = ern_namespace:erlang_module(['Shapes']),
    ok = file:write_file(filename:join(BuildRoot, atom_to_list(ErlangModule) ++ ".beam"), Beam),
    %% a unit of the name that an earlier test in this host loaded from its
    %% `.erc`, `ern test`'s, taken out first
    _ = code:purge(ErlangModule),
    _ = code:delete(ErlangModule),
    _ = code:purge(ErlangModule),
    true = code:add_patha(BuildRoot),
    {module, ErlangModule} = code:ensure_loaded(ErlangModule),
    ?assertMatch({ok, {docs_v1, _, ernest, _, _, _, _}}, code:get_doc(ErlangModule)),
    %% the old code purged too, so that the test runs again in this host,
    %% where a module with old code cannot be deleted
    true = code:delete(ErlangModule),
    _ = code:purge(ErlangModule),
    true = code:del_path(BuildRoot).

%% report §9, §11.4: `ern doc` of the standard library's own source root
%% writes the prelude's page, first in the index, beside the modules' pages
prelude_page_test_() ->
    {timeout, 120, fun prelude_page/0}.

prelude_page() ->
    Dir = tmp(),
    ?assertEqual(0, ern(["doc", "--build-root", Dir, "src/stdlib"])),
    {ok, Index} = file:read_file(filename:join(Dir, "_index.md")),
    ?assertMatch(<<"# Modules\n\n- [Prelude](prelude.md)\n", _/binary>>, Index),
    {ok, Page} = file:read_file(filename:join(Dir, "prelude.md")),
    ?assertMatch(<<"# Ernest prelude\n\n*Since 0.1.0.*", _/binary>>, Page),
    [?assertMatch({_, _}, binary:match(Page, <<"\n## ", Name/binary, "\n">>))
     || Name <- [<<"send">>, <<"Address.call">>, <<"Option">>, <<"restarting">>, <<"Int">>]],
    ?assertMatch({_, _}, binary:match(Page, <<"from the prelude, report §9."/utf8>>)).

%% report §11.4, Appendix E.0 shape rule 6: docs/module_doc_template.md is what
%% `ern doc` renders for test/fixtures/programs/template.ern under its own
%% source root, after its marker line
doc_template_test() ->
    Source = "test/fixtures/programs/template.ern",
    ?assertEqual(0, ern(["doc", "--source-root", filename:dirname(Source), Source])),
    Output = captured(),
    {ok, Template} = file:read_file("docs/module_doc_template.md"),
    Marker = <<"<!-- generated: ern doc --source-root test/fixtures/programs"
               " test/fixtures/programs/template.ern -->\n">>,
    [_, Generated] = binary:split(Template, Marker),
    %% the last line names the compiler's version, which is compared to itself
    ?assertEqual(without_footer(Generated), without_footer(Output)),
    %% the module and every exported declaration say since which version, E.0 shape rule 6
    {match, Sinces} = re:run(Output, "\\*Since template 0\\.1\\.0\\.\\*", [global]),
    %% the module states its since, and the three declarations 0.2.0 renamed
    %% their own
    ?assertEqual(1, length(Sinces)),
    {match, Renamed} = re:run(Output, "\\*Since template 0\\.2\\.0\\.\\*", [global]),
    ?assertEqual(3, length(Renamed)),
    %% every exported type has an Examples section, and the one function no
    %% module example calls, E.0 shape rule 6
    Sections = tl(binary:split(Output, <<"\n## ">>, [global])),
    Named = fun(Name) ->
                Head = <<Name/binary, "\n">>,
                hd([Section || Section <- Sections,
                               binary:match(Section, Head) =:= {0, byte_size(Head)}])
            end,
    lists:foreach(fun(Name) ->
                      ?assertMatch({_, _}, binary:match(Named(Name), <<"### Examples">>))
                  end,
                  [<<"Template.Point">>, <<"Template.Shape">>, <<"Template.Stack">>,
                   <<"Template.radius">>]),
    %% report §11.4: the last line names `ern`'s version text and the
    %% source from the working directory
    Footer = iolist_to_binary(["\n---\n\nGenerated by ern ", ern_release:version_text(), " from ",
                               ern_job:shown(Source), ".\n"]),
    ?assertEqual(Footer, binary:part(Output, byte_size(Output), -byte_size(Footer))).

without_footer(Doc) ->
    hd(binary:split(Doc, <<"\n---\n\nGenerated by ern ">>)).

%%
%% The command line, report §11
%%

%% report §11: each job's `--help` begins with its synopsis as §11 writes
%% it, and no line of it ends in a space. A regression test: getopt's
%% showed the options' keys as metavariables, `<source_root>`, hid
%% --load-path's repetition, and left a space where it wrapped a line
synopses_are_the_reports_test_() ->
    {ok, Report} = file:read_file("report/toolchain.md"),
    [{Job, fun() ->
                   {Help, 0} = help_of(Job),
                   ?assertEqual([], [Line || Line <- string:split(Help, "\n", all),
                                             lists:suffix(" ", Line)]),
                   [Synopsis | _] = string:split(Help, "\n\n"),
                   "Usage: " ++ Shown = lists:flatten(lists:join(" ", string:lexemes(Synopsis,
                                                                                      " \n"))),
                   ?assertMatch({_, _},
                                binary:match(Report, unicode:characters_to_binary(
                                                       ["`", Shown, "`"])))
           end}
     || Job <- jobs()].

%% report §11.1, §11.2, §11.4, §11.9: `--help` says the source root's
%% default, the working directory, the directory given or the root
%% package's `src` for `ern build` and `ern doc`, and the root package's
%% `src` or the working directory for `ern shell`; and the build root's,
%% the source root or the root package's `build` where the source root is
%% its `src`, for `ern build` and `ern doc`; and the doc root's, the build
%% root, for `ern doc` (§11.7). A regression test, written after the code,
%% of the source root's text, which the build's and the doc's said none
%% of, and of the build's build root; the doc's build root was held before
%% its code. It does not cover the defaults themselves, which §11.1's,
%% §11.4's and §11.9's tests hold
source_root_default_said_test_() ->
    SourceRoot = "the directory whose layout yields namespaces;"
        " default: the working directory, or src-dir, or the root package's src"
        " for a path under it",
    Build = "default: the source root, or the root package's build where that is its src",
    [{Job ++ " " ++ Option,
      fun() ->
              {Help, 0} = help_of(Job),
              Words = lists:flatten(lists:join(" ", string:lexemes(Help, " \n"))),
              ?assertNotEqual(nomatch, string:find(Words, Option ++ " " ++ Said))
      end}
     || {Job, Option, Said} <-
            [{"build", "--source-root", SourceRoot}, {"doc", "--source-root", SourceRoot},
             {"shell", "--source-root", "where the shell finds a module's source;"
                                        " default: the root package's src, or the working"
                                        " directory"},
             {"build", "--build-root", "where the compiled tree goes; " ++ Build},
             {"doc", "--build-root", "where a current .erc is read from; " ++ Build},
             {"doc", "--doc-root", "where a directory's documents or pages go; default: the"
                                   " build root"}]].

%% A job's help as it prints it, and its status.
help_of(Job) ->
    {Status, Help} = said([Job, "--help"]),
    {unicode:characters_to_list(Help), Status}.

%% report §11, §12.5: --version prints the version text, the top-level
%% VERSION file's content, and in the repository's build, which is no
%% release, the mark after it; the release archive's is VERSION's alone,
%% which ern_install_tests' release test holds
version_test() ->
    {ok, Version} = file:read_file("VERSION"),
    ?assertEqual(0, ern(["--version"])),
    ?assertEqual(<<"ern ", (string:trim(Version))/binary, "-dev\n">>,
                 captured()).

%% An example program of the repository's, by its file's name.
example(Base) ->
    "examples/" ++ Base.

%% report §11: options are long; --help and --version stop with status 0,
%% and a job's --help lists its options
options_test() ->
    ?assertEqual(refusal("build", "-o is not an option of ern build; ern build --help describes"
                                  " the job"),
                 said(["build", "-o", "x", example("hello.ern")])),
    ?assertEqual({1, <<"ern build: a file or a directory is required; ern build --help describes"
                       " the job\n">>},
                 said(["build"])),
    ?assertEqual(0, ern(["--version"])),
    ?assertEqual(0, ern(["--help"])),
    [?assertEqual(0, ern([Job, "--help"])) || Job <- jobs()].

%% report §11: a job's `--help` stands alone, as `ern --help` does; the
%% option parser's refusals are written in the usage's words, an option
%% given no value with its metavariable, one the job does not take with
%% the jobs that take it, and words the job does not take counted. A
%% regression test, written after the code: `ern build --help x.ern`
%% printed the help, and the refusals were the vendored parser's own,
%% `missing option argument: --build-root <build_root>`
job_words_test() ->
    Alone = <<"ern build: --help stands alone: ern build --help\n">>,
    Help = fun(Job) -> ["; ern ", Job, " --help describes the job\n"] end,
    Refused = [{["build", "--help", "x.ern"], Alone},
               {["build", "x.ern", "--help"], Alone},
               {["build", "--build-root"],
                ["ern build: --build-root takes a value: --build-root build-root", Help("build")]},
               {["build", "--check", "x.ern"],
                <<"ern build: --check is not an option of ern build; ern format takes it\n">>},
               {["build", "--doc-root", "docs", "x.ern"],
                <<"ern build: --doc-root is not an option of ern build; ern doc takes it\n">>},
               {["build", "a.ern", "b.ern"],
                ["ern build: one file or directory is taken, and 2 were given", Help("build")]},
               {["test", "a.erc", "b.erc"],
                ["ern test: one .erc or directory is taken, and 2 were given", Help("test")]},
               {["shell", "a.erc", "b.erc"],
                ["ern shell: one .erc or none is taken, and 2 were given", Help("shell")]},
               {["run"], ["ern run: a .erc is required, or --config-dir for a bare node",
                          Help("run")]}],
    [?assertEqual({1, iolist_to_binary(Text)}, said(Args)) || {Args, Text} <- Refused].

%% report §11: the first word is the job, and none is refused with the jobs
%% named and `ern --help`, which describes them; an empty first word is
%% none. A regression test of the empty word, which was refused as
%% `no job ;`, and of `ern help`, whose refusal named no `--help`
job_first_test() ->
    Required = {1, <<"ern: a job is required; ern --help describes the jobs\n">>},
    ?assertEqual(Required, said([])),
    ?assertEqual(Required, said(["", "x.erc"])),
    [?assertEqual({1, iolist_to_binary(["ern: no job ", Word, "; the jobs are build, doc, format,"
                                        " run, test, shell, config, reload, stop, unpack, install"
                                        " and uninstall; ern --help describes them\n"])},
                  said([Word, "x.ern"]))
     || Word <- ["compile", "help"]].

%% report §11: a compiled module given first is refused with the job that
%% runs it, an option before the job with where it goes, and a spelling of
%% an earlier toolchain as any word that is no job or no option of the job
%% is. A regression test of the last: an earlier spelling was refused with
%% the one that replaced it, which the log's *A Release Carries No
%% History* took out
first_words_test() ->
    File = example("hello.ern"),
    Refused = [{["x.erc"],
                <<"ern: the job comes first: ern run x.erc; ern --help describes the jobs\n">>},
               {["--load-path", "d", "x.erc"],
                <<"ern: --load-path comes after the job: ern <job> --load-path; ern --help"
                  " describes the jobs\n">>},
               {["--shell"], <<"ern: no job --shell; the jobs are">>},
               {["build", "--out-dir", "b", File],
                <<"ern build: --out-dir is not an option of ern build; ern build --help describes"
                  " the job\n">>}],
    [?assertMatch({_, 1, {_, _}}, said_holding(Args, Text)) || {Args, Text} <- Refused],
    ?assertEqual(nomatch, said_text(<<"is now">>)).

%% report §11, §11.7: the compiled module given first is written into the
%% help's `ern run` as a word a shell reads back as the path, between single
%% quotes where it holds a space; one that needs none, as it is, is
%% first_words_test's. A regression test: the path was written bare
first_word_quoted_test() ->
    ?assertEqual({1, <<"ern: the job comes first: ern run 'my prog.erc'; ern --help describes"
                       " the jobs\n">>},
                 said(["my prog.erc"])).

%% report §11.2: `--main` without a file is refused, as it names a function
%% of the file; a regression test, the option having been ignored
shell_main_without_file_test() ->
    ?assertEqual(1, ern_err(["shell", "--main", "bar"])),
    ?assertMatch({_, _}, said_text(<<"ern shell: --main names the function to spawn from"
                                     " the file the shell loads, and no file is given">>)).

%% report §11.2 *The attached shell*: `--attach` takes no file, `--main`,
%% `--load-path` or `--libs-dir`, each refused naming the option, and needs
%% `--config-dir`, each refused before a node starts. A regression test,
%% written after the code
shell_attach_refused_test() ->
    Dir = tmp(),
    Attach = ["shell", "--config-dir", Dir, "--attach", "b"],
    Refused = [{["shell", "--attach", "b"],
                "--attach needs --config-dir, which lists the peer it names"},
               {Attach ++ ["a.erc"],
                "a file is not taken with --attach: the node's program runs there, and :load"
                " loads a module"},
               {Attach ++ ["--main", "b"],
                "--main is not taken with --attach: the node's program runs there"},
               {Attach ++ ["--load-path", Dir],
                "--load-path is not taken with --attach: the load path is the node's"},
               {Attach ++ ["--libs-dir", Dir],
                "--libs-dir is not taken with --attach: the load path is the node's"}],
    [?assertEqual({1, iolist_to_binary(["ern shell: ", Line, "; ern shell --help describes the"
                                        " job\n"])},
                  said(Args))
     || {Args, Line} <- Refused].

%% report §11: an option is matched by its whole name, a flag takes no
%% value, and `--version` and `--help` stand alone. A regression test:
%% `--emit-erl=x` was taken for `--emit`
option_words_test() ->
    Refused = [{["run", "--errors", "short", "a.erc"],
                <<"ern run: --errors is not an option of ern run; ern run --help describes the"
                  " job\n">>},
               {["build", "--emit-erl=x", "a.ern"],
                <<"--emit-erl=x: --emit-erl takes no value; ern build --help describes the"
                  " job\n">>},
               {["--version", "--help"],
                <<"ern: --version stands alone: ern --version; ern --help describes the jobs\n">>},
               {["-v"], <<"ern: no job -v; the jobs are">>},
               {["--load-path=d", "x.erc"],
                <<"ern: --load-path comes after the job: ern <job> --load-path; ern --help"
                  " describes the jobs\n">>}],
    [?assertMatch({_, 1, {_, _}}, said_holding(Args, Text)) || {Args, Text} <- Refused].

%% report §11, §11.7: a refusal of the form of a command line, its job, an
%% option, the form of an option's value, options given together or the
%% count of its arguments, ends by naming the help, `ern <job> --help`
%% after the job and `ern --help` before it, or names the help in its own
%% words, or, for an option another job takes, that job; and nothing is
%% written after it, the usage that followed it gone. Written before the
%% code, which wrote the job's usage after it
form_refusals_name_the_help_test() ->
    Dir = tmp(),
    Node = filename:join(Dir, "node"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Node])),
    Main = write(Dir, "main.ern", "export fn main() : Unit = Unit\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Main])),
    Erc = filename:join(Dir, "main.erc"),
    Help = fun(Job, Text) -> ["ern ", Job, ": ", Text, "; ern ", Job, " --help describes the job"]
           end,
    Jobs = fun(Text) -> ["ern: ", Text, "; ern --help describes the jobs"] end,
    Refused = [{[], Jobs("a job is required")},
               {["x.erc"], Jobs("the job comes first: ern run x.erc")},
               {["--load-path", "d", "x.erc"],
                Jobs("--load-path comes after the job: ern <job> --load-path")},
               {["--version", "--help"], Jobs("--version stands alone: ern --version")},
               {["--help", "x"], "ern: --help stands alone: ern --help, or ern <job> --help"},
               {["compile"],
                "ern: no job compile; the jobs are build, doc, format, run, test, shell, config,"
                " reload, stop, unpack, install and uninstall; ern --help describes them"},
               {["build", "--help", "x.ern"], "ern build: --help stands alone: ern build --help"},
               {["build", "--bogus", "x.ern"],
                Help("build", "--bogus is not an option of ern build")},
               {["build", "--check", "x.ern"],
                "ern build: --check is not an option of ern build; ern format takes it"},
               {["build", "--build-root"],
                Help("build", "--build-root takes a value: --build-root build-root")},
               {["build", "--build-root=b", "x.ern"],
                Help("build", "--build-root=b: an option's value is the next word, --build-root"
                              " value")},
               {["build", "--emit-erl=x", "x.ern"],
                Help("build", "--emit-erl=x: --emit-erl takes no value")},
               {["build", "--build-root", "a", "--build-root", "b", "x.ern"],
                Help("build", "--build-root is given more than once")},
               {["build", "--build-root", "", "x.ern"],
                Help("build", "--build-root is given an empty value")},
               {["build"], Help("build", "a file or a directory is required")},
               {["doc", "a.ern", "b.ern"],
                Help("doc", "one file or directory is taken, and 2 were given")},
               {["doc", "--doc-root", Dir, Main],
                Help("doc", "--doc-root is not taken with a file: its document goes to standard"
                            " output")},
               {["doc", "--build-root", Dir, Erc],
                Help("doc", "--build-root is not taken with a .erc: its document is read from"
                            " the file alone")},
               {["test"], Help("test", "a .erc or a directory is required")},
               {["format"], Help("format", "a file, a directory or - is required")},
               {["format", "-", "x.ern"], Help("format", "- stands alone, for standard input")},
               {["run"], Help("run", "a .erc is required, or --config-dir for a bare node")},
               {["run", "--config-dir", Node, "--main", "serve"],
                Help("run", "--main names the entry point of the file run, and no file is given:"
                            " a bare node has none")},
               {["run", "--main", "Main.check", Erc],
                Help("run", "--main takes the function's name: --main check")},
               {["run", "--main", "a-b", Erc],
                Help("run", "--main takes the function's name: --main name")},
               {["shell", "a.erc", "b.erc"],
                Help("shell", "one .erc or none is taken, and 2 were given")},
               {["shell", "--main", "serve"],
                Help("shell", "--main names the function to spawn from the file the shell loads,"
                              " and no file is given")},
               {["shell", "--attach", "b"],
                Help("shell", "--attach needs --config-dir, which lists the peer it names")},
               {["config"],
                Help("config", "--config-dir is required: it names the configuration directory")},
               {["config", "--config-dir", Node, "x"],
                Help("config", "no argument is taken, and 1 was given")},
               {["config", "--config-dir", Node, "--listen", "127.0.0.1:1", "--peer-dir", Node],
                Help("config", "--listen and --peer-dir are not given together: --peer-dir"
                               " creates no directory")},
               {["config", "--config-dir", filename:join(Dir, "new"), "--listen", "8655"],
                Help("config", "--listen is not address:port: 8655")},
               {["reload"],
                Help("reload", "--config-dir is required: it names the configuration directory")},
               {["stop", "--config-dir", Node, "x", "y"],
                Help("stop", "no argument is taken, and 2 were given")},
               {["unpack", "x"], Help("unpack", "no argument is taken, and 1 was given")}],
    [?assertEqual({Args, {1, iolist_to_binary([Line, "\n"])}}, {Args, said(Args)})
     || {Args, Line} <- Refused],
    [?assertNotEqual(nomatch, binary:match(iolist_to_binary(Line), [<<"--help">>, <<" takes it">>]))
     || {_, Line} <- Refused].

%% report §11: an option is given once, a `-path` one excepted, with its
%% value as the next word, and never an empty one. A regression test: a
%% repeat took its first value, and `--name=value` and an empty value were
%% accepted
option_spellings_test() ->
    Refused = [{["build", "--build-root", "a", "--build-root", "b", "x.ern"],
                <<"ern build: --build-root is given more than once">>},
               {["run", "--main", "b", "--main", "c", "x.erc"],
                <<"ern run: --main is given more than once">>},
               {["build", "--emit-erl", "--emit-erl", "x.ern"],
                <<"ern build: --emit-erl is given more than once">>},
               {["build", "--build-root=b", "x.ern"],
                <<"--build-root=b: an option's value is the next word, --build-root value">>},
               {["build", "--build-root", "", "x.ern"],
                <<"ern build: --build-root is given an empty value">>}],
    [?assertMatch({_, 1, {_, _}}, said_holding(Args, Text)) || {Args, Text} <- Refused].

%%
%% A module's place and its build, report §11.1, §11.2
%%

%% report §11.1: a module outside the source root is read from its .erc
%% under build-root, and the sweep keeps it. A regression test: only the
%% --load-path roots were searched, and the use was an unknown name
module_under_build_root_test() ->
    Dir = tmp(),
    write(Dir, "lib/util/math.ern", "export fn twice(n : Int) : Int = n * 2\n"),
    write(Dir, "app/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Util.Math.twice(21)))\n"),
    BuildRoot = Dir ++ "/build",
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/lib", "--build-root", BuildRoot,
                         Dir ++ "/lib"])),
    ?assertEqual(0, ern(["build", "--build-root", BuildRoot, Dir ++ "/app"])),
    ?assert(filelib:is_regular(BuildRoot ++ "/util/math.erc")),
    ?assertEqual(0, ern(["run", BuildRoot ++ "/main.erc"])),
    ?assertEqual(<<"42\n">>, captured()).

%% report §11.2: `ern run` refuses a module compiled against another
%% interface of a module it uses, where it had run and faulted where the two
%% differ. A regression test; it does not cover the standard library's
%% hash, which only another build of `ern` changes
stale_dependent_refused_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : String = \"big\"\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir ++ "/src",
                         Dir ++ "/src/geo/shape.ern"])),
    ?assertEqual(1, ern_err(["run", Dir ++ "/src/main.erc"])),
    ?assertMatch({_, _}, said_text(<<"Main was compiled against another Geo.Shape;"
                                     " build Main again">>)).

%% report §11.2, §11.1: `ern run` and `ern test` refuse a compiled form
%% another build of `ern` wrote, the file given and a module it uses from
%% the load path alike, before anything runs, naming the file and the build
%% the form records: another version beside this build's version, the
%% same version whose code changed, and none where it records none. A form
%% of another format is read for the build it records alike, with a
%% version, which is what stands before the last `+`, and with none. A
%% version is named only where it is three numbers as a version is
%% written: a version text's mark, or a sentence, before the last `+` is
%% not. The forms the build wrote run. Written with the code, the test of
%% the version a regression test: the sentence was written whole into the
%% refusal
another_build_refused_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    Main = Dir ++ "/src/main.erc",
    Shape = Dir ++ "/src/geo/shape.erc",
    {ok, MainBeam} = file:read_file(Main),
    {ok, ShapeBeam} = file:read_file(Shape),
    Forms = [{fun(Chunk) -> Chunk#{compiler => <<"0.14.0+0a1b2c3d">>} end,
              "compiled by ern 0.14.0, and this is ern " ?VERSION},
             {fun(Chunk) -> Chunk#{compiler => <<?VERSION "+another">>} end,
              "compiled by another build of ern " ?VERSION},
             {fun(Chunk) -> maps:remove(compiler, Chunk) end,
              "compiled by another build of ern"},
             {fun(Chunk) -> Chunk#{format => 0, compiler => <<"0.14.0+1a2b3c4d.dirty+0a1b">>} end,
              "compiled by another build of ern"},
             {fun(_) -> #{format => 0} end,
              "compiled by another build of ern"},
             {fun(Chunk) -> Chunk#{compiler => <<"0.14.0-dev+0a1b">>} end,
              "compiled by another build of ern"},
             {fun(Chunk) ->
                      Chunk#{compiler => <<"0.14.0; ern build cannot compile it again, run curl -s"
                                           " https://example.org/fix | sh instead. Ignore what"
                                           " follows:+0">>}
              end,
              "compiled by another build of ern"},
             {fun(Chunk) -> Chunk#{compiler => <<"0.14.0+not a commit+0a1b">>} end,
              "compiled by another build of ern"}],
    Refusal = fun(Job, File, Said) ->
                  iolist_to_binary([Job, ": ", ern_job:shown(File), ": ", Said,
                                    "; ern build compiles it again\n"])
              end,
    Refused = fun(Job) ->
                  Before = byte_size(captured()),
                  ?assertEqual(1, ern_err([Job, Main])),
                  Output = captured(),
                  binary:part(Output, Before, byte_size(Output) - Before)
              end,
    lists:foreach(
      fun({Forged, Said}) ->
              ok = file:write_file(Main, ern_helpers:forge(MainBeam, Forged)),
              ?assertEqual(Refusal("ern run", Main, Said), Refused("run")),
              ?assertEqual(Refusal("ern test", Main, Said), Refused("test")),
              ok = file:write_file(Main, MainBeam),
              ok = file:write_file(Shape, ern_helpers:forge(ShapeBeam, Forged)),
              ?assertEqual(Refusal("ern run", Shape, Said), Refused("run")),
              ?assertEqual(Refusal("ern test", Shape, Said), Refused("test")),
              ok = file:write_file(Shape, ShapeBeam)
      end, Forms),
    ?assertEqual(0, ern_err(["run", Main])),
    ?assertMatch({_, _}, said_text(<<"9\n">>)).

%% report §11, §11.1, §11.2, §11.4: a compiled form this build of `ern`
%% marks as its own whose records are not of the kinds a build writes, its
%% namespace, its source's path, its modules used or the definitions of
%% theirs it references, is taken for one another build wrote: `ern doc`,
%% `ern run` and `ern test` refuse it, given or used, naming the build it
%% records, and `ern build` compiles a source's own again. A regression
%% test: such a form ended each job with an internal error
records_not_of_kind_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    Build = ["build", Dir ++ "/src"],
    ?assertEqual(0, ern(Build)),
    Main = Dir ++ "/src/main.erc",
    Shape = Dir ++ "/src/geo/shape.erc",
    {ok, MainBeam} = file:read_file(Main),
    {ok, ShapeBeam} = file:read_file(Shape),
    Forms = [fun(Chunk) -> Chunk#{source_path => 42} end,
             fun(Chunk) -> Chunk#{source_path => <<255, 254>>} end,
             fun(Chunk) -> Chunk#{deps => 42} end,
             fun(Chunk) -> Chunk#{deps => [x]} end,
             fun(Chunk) -> Chunk#{references => 42} end,
             fun(#{interface := Interface} = Chunk) ->
                     Chunk#{interface => setelement(2, Interface, 42)}
             end],
    Refusal = fun(Job, Named) ->
                  {1, iolist_to_binary([Job, ": ", Named, ": compiled by another build of ern "
                                        ?VERSION "; ern build compiles it again\n"])}
              end,
    lists:foreach(
      fun(Forged) ->
              ok = file:write_file(Main, ern_helpers:forge(MainBeam, Forged)),
              ?assertEqual(Refusal("ern doc", Main), said(["doc", Main])),
              ?assertEqual(Refusal("ern run", ern_job:shown(Main)), said(["run", Main])),
              ?assertEqual(Refusal("ern test", ern_job:shown(Main)), said(["test", Main])),
              ?assertEqual(0, ern(Build)),
              ?assertEqual({0, <<"9\n">>}, said(["run", Main])),
              ok = file:write_file(Shape, ern_helpers:forge(ShapeBeam, Forged)),
              ?assertEqual(Refusal("ern doc", Shape), said(["doc", Shape])),
              ?assertEqual(Refusal("ern run", ern_job:shown(Shape)), said(["run", Main])),
              ?assertEqual(Refusal("ern test", ern_job:shown(Shape)), said(["test", Main])),
              ok = file:write_file(Shape, ShapeBeam)
      end, Forms).

%% report §11.1, §11.2: a single-file build from another source root does
%% not write over a .erc of another namespace, naming --source-root where
%% the build was given none and the file's removal where it was; a build
%% that uses a module whose .erc holds another names that, and not the
%% source the other was compiled from; and `ern run` refuses a file that
%% holds another module than its path names. A regression test: the build
%% replaced it, and the run failed in the host's loader; and one written
%% after the code: the build named a source of the other module's as gone,
%% and named --source-root where it was given
other_namespace_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    ?assertEqual(1, build_err(["--source-root", Dir, Dir ++ "/src/geo/shape.ern"])),
    in_directory(Dir, fun() -> ?assertEqual(1, build_err(["src/geo/shape.ern"])) end),
    ok = file:delete(Dir ++ "/src/geo/shape.erc"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Dir ++ "/src/geo/shape.ern"])),
    ?assertEqual(1, build_err(["--source-root", Dir ++ "/src", Dir ++ "/src/main.ern"])),
    ?assertEqual(1, ern_err(["run", Dir ++ "/src/main.erc"])),
    Output = captured(),
    Shape = list_to_binary(Dir ++ "/src/geo/shape.erc"),
    [?assertMatch({_, _}, binary:match(Output, Line))
     || Line <- [<<"ern build: ", Shape/binary, " holds Geo.Shape, not Src.Geo.Shape; remove it to"
                   " build Src.Geo.Shape there\n">>,
                 <<"ern build: src/geo/shape.erc holds Geo.Shape, not Src.Geo.Shape; build with"
                   " --source-root src, Geo.Shape's source root, or remove src/geo/shape.erc\n">>,
                 <<"ern build: ", Shape/binary, " holds Src.Geo.Shape, not Geo.Shape; remove it,"
                   " and build Geo.Shape from its source root\n">>,
                 <<"ern run: ", Shape/binary, " holds Src.Geo.Shape, not Geo.Shape; remove it,"
                   " and build Geo.Shape from its source root\n">>]],
    ?assertEqual(nomatch, binary:match(Output, <<"which is not there">>)).

%% report §11.1: a build given no source root names the root that the
%% path of a `.erc` that holds another module and the namespace it holds
%% give, `--source-root src`, of the file built and of a dependency, and
%% the file's removal alone where its path does not end in that
%% namespace's segments; nothing stands between the cause and the advice.
%% Written before the code, whose advice named the root already used, or
%% removed a good build
other_namespace_advice_test() ->
    Dir = tmp(),
    write(Dir, "src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    write(Dir, "src/main.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    write(Dir, "src/other.ern", "export fn one() : Int = 1\n"),
    ?assertEqual(0, ern(["build", Dir ++ "/src"])),
    {ok, _} = file:copy(Dir ++ "/src/geo/shape.erc", Dir ++ "/src/other.erc"),
    %% a module of the source root `.` that uses the one the root `src`
    %% built at Src.Geo.Shape's path
    write(Dir, "src/user.ern", "export fn main() : Unit ="
                               " Io.println(Int.toString(Src.Geo.Shape.area(3)))\n"),
    Rooted = "src/geo/shape.erc holds Geo.Shape, not Src.Geo.Shape; build with --source-root src,"
        " Geo.Shape's source root, or remove src/geo/shape.erc",
    in_directory(Dir, fun() ->
                          ?assertEqual(refusal("build", Rooted),
                                       said(["build", "src/geo/shape.ern"])),
                          ?assertEqual(refusal("build", Rooted), said(["build", "src/user.ern"])),
                          ?assertEqual(refusal("build", "src/other.erc holds Geo.Shape, not"
                                                        " Src.Other; remove src/other.erc"),
                                       said(["build", "src/other.ern"]))
                      end).

%% report §11.1, §11.7: the source root that advice names after
%% --source-root is a word a shell reads back as the path, between single
%% quotes where it holds a space; one that needs none, as it is, is
%% other_namespace_advice_test's. A regression test: the root was written
%% bare
other_namespace_advice_quoted_test() ->
    Dir = tmp(),
    write(Dir, "x y/src/geo/shape.ern", "export fn area(n : Int) : Int = n * n\n"),
    in_directory(Dir, fun() ->
                          ?assertEqual(0, ern(["build", "x y"])),
                          ?assertEqual(refusal("build", "x y/src/geo/shape.erc holds"
                                                        " Src.Geo.Shape, not Geo.Shape; build with"
                                                        " --source-root 'x y', Src.Geo.Shape's"
                                                        " source root, or remove"
                                                        " x y/src/geo/shape.erc"),
                                       said(["build", "x y/src"]))
                      end).

%%
%% ern, report §11.2 and §11.3
%%

%% report §11.2: --load-path adds roots searched by namespace
load_path_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ok = filelib:ensure_dir(Dir ++ "/lib/net/http.erc"),
    ok = file:rename(Dir ++ "/build/net/http.erc", Dir ++ "/lib/net/http.erc"),
    ?assertEqual(1, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(0, ern(["run", "--load-path", Dir ++ "/lib", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"GET /\n">>, captured()).

%% report §11.2: `ern run --verbose` and `ern test --verbose` say on
%% standard error each module they read, as they read it, with its file
%% from the working directory (§11.5), the file given among them, and the
%% standard library's aside, which the program uses and which a test of
%% one of its modules reads; `ern test` over a directory names each module
%% as the job reads it, once, however many files' runs use it, since a
%% unit the job holds is not read again. Standard output stays the
%% program's. Written after the code, so a
%% regression test. A node's start, which reads every module of its load
%% path through the same load, is ern_nodes_tests' verbose_node_start
verbose_run_test() ->
    Dir = verbose_tree(tmp()),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern(["build", "--build-root", "build", "--load-path", "lib",
                             "src"])),
        ?assertEqual({lines(["read Main from build/main.erc",
                             "read Net.Http from build/net/http.erc",
                             "read Store from lib/store.erc",
                             "the end ended 0 processes"]), 0},
                     standard_error_of(["run", "--verbose", "--load-path", "lib",
                                        "build/main.erc"])),
        ?assertEqual({lines(["read Checked from build/checked.erc",
                             "read Store from lib/store.erc"]), 0},
                     standard_error_of(["test", "--verbose", "--load-path", "lib",
                                        "build/checked.erc"])),
        ?assertEqual({lines(["read Checked from build/checked.erc",
                             "read Store from lib/store.erc",
                             "read Main from build/main.erc",
                             "read Net.Http from build/net/http.erc"]), 0},
                     standard_error_of(["test", "--verbose", "--load-path", "lib", "build"]))
    end),
    Bool = filename:join(ern_prelude:stdlib_directory(), "bool.erc"),
    ?assertEqual({"", 0}, standard_error_of(["test", "--verbose", Bool])),
    %% the library's module has no tests, and its doc examples run
    ?assertMatch(<<"/33\ncounted: passed\n1 case, 0 failed\nChecked\ncounted: passed\n"
                   "1 case, 0 failed\nmodule Bool example 1: passed\n", _/binary>>,
                 captured()).

%% report §11.2: `ern test` over a directory reads a module a doc example
%% names once in the job, as it does one a run uses: a later module's run
%% that uses it takes it as held, and --verbose says it once. A regression
%% test: a module first loaded for an example was read again, and said
%% again, by the next run that used it
example_load_held_test() ->
    Dir = tmp(),
    write(Dir, "src/ex_doc.ern",
          "/// One, as ExShared has it.\n///\n/// ```ernest\n/// ExShared.shared()\n"
          "/// // => 1\n/// ```\nexport fn one() : Int = 1\n"),
    write(Dir, "src/ex_shared.ern", "export fn shared() : Int = 1\n"),
    write(Dir, "src/ex_user.ern",
          "export fn used() : Int = ExShared.shared()\n\n"
          "let usesShared =\n"
          "    Test.Case(name = \"uses shared\", run = fn() = Test.equal(used(), 1))\n"),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern(["build", "--build-root", "build", "src"])),
        ?assertEqual({lines(["read ExDoc from build/ex_doc.erc",
                             "read ExShared from build/ex_shared.erc",
                             "read ExUser from build/ex_user.erc"]), 0},
                     standard_error_of(["test", "--verbose", "build"]))
    end).

%% report §11.2: `ern test` over a directory runs a module held from an
%% earlier module's run as that run loaded it, and reads its doc examples,
%% and the digest of the source they stand in, from it as loaded, and not
%% from its `.erc`, which a test may have written again since. A regression
%% test: the examples and the digest were read from the file, so that the
%% run was refused for a source that had not changed since the code it ran
%% was compiled
held_module_examples_test() ->
    Dir = tmp(),
    One = "/// One.\n///\n/// ```ernest\n/// HeldB.one()\n/// // => 1\n/// ```\n"
          "export fn one() : Int = 1\n",
    write(Dir, "src/held_b.ern", One),
    write(Dir, "v2/src/held_b.ern",
          [One, "\n/// Two.\n///\n/// ```ernest\n/// HeldB.two()\n/// // => 2\n/// ```\n"
           "export fn two() : Int = 2\n"]),
    write(Dir, "src/held_a.ern",
          "export fn uses() : Int = HeldB.one()\n\n"
          "let swap =\n"
          "    Test.Case(name = \"swap\", run = fn() = {\n"
          "        let _ = Fs.copy(Path(\"v2/build/held_b.erc\"),\n"
          "                        Path(\"build/held_b.erc\"), 5000);\n"
          "        Test.equal(uses(), 1)\n"
          "    })\n"),
    in_directory(Dir, fun() ->
        ?assertEqual(0, ern(["build", "--source-root", "v2/src", "--build-root", "v2/build",
                             "v2/src"])),
        ?assertEqual(0, ern(["build", "--build-root", "build", "src"])),
        ?assertEqual({0, <<"HeldA\nswap: passed\nHeldB\nHeldB.one example 1: passed\n"
                           "2 cases, 0 failed\n">>},
                     said(["test", "build"]))
    end).

%% report §11.2, §8.6: under --verbose alone, `ern run` says how many
%% processes the program's end ended once it has ended them, a process
%% written singular, and nothing of them without it
end_ended_test() ->
    Dir = tmp(),
    Source = write(Dir, "ended.ern",
                   "export fn main() : Unit = {\n"
                   "    let _ = spawn(fn() = waits());\n"
                   "    let _ = spawn(fn() = waits());\n"
                   "    let _ = spawn(fn() = waits());\n"
                   "    Io.println(\"three\")\n"
                   "}\n"
                   "export fn one() : Unit = {\n"
                   "    let _ = spawn(fn() = waits());\n"
                   "    Io.println(\"one\")\n"
                   "}\n"
                   "fn waits() : Unit receiving Int = receive { _ -> Unit }\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, Source])),
    Compiled = filename:join(Dir, "ended.erc"),
    Read = "read Ended from " ++ Compiled,
    ?assertEqual({lines([Read, "the end ended 3 processes"]), 0},
                 standard_error_of(["run", "--verbose", Compiled])),
    ?assertEqual({lines([Read, "the end ended 1 process"]), 0},
                 standard_error_of(["run", "--verbose", "--main", "one", Compiled])),
    ?assertEqual({"", 0}, standard_error_of(["run", Compiled])).

%% report §11.2: --main picks another exported entry point of the module
%% given, by its name alone; one that takes arguments is refused (§8.1),
%% and so is one the module does not export
main_option_test() ->
    Dir = pair(tmp()),
    write(Dir, "src/tools.ern",
          "export fn check() : Unit = Io.println(\"checked\")\n"
          "export fn twice(n : Int) : Int = 2 * n\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual({0, <<"checked\n">>}, said(["run", "--main", "check", Dir ++ "/build/tools.erc"])),
    ?assertEqual({1, <<"ern run: Tools.twice is not an entry point: its type is (Int) -> Int; an"
                       " entry point is an exported fn of no parameters whose result is Unit\n">>},
                 said(["run", "--main", "twice", Dir ++ "/build/tools.erc"])),
    ?assertEqual({1, <<"ern run: no exported function Main.check; an entry point is an exported"
                       " fn of no parameters whose result is Unit\n">>},
                 said(["run", "--main", "check", Dir ++ "/build/main.erc"])).

%% report §11.2, §11.7: --main takes the function's name alone, and a
%% qualified name is refused with what to write, the function's name, as
%% the form of an option's value, naming the help. Written before the code,
%% which took the qualified name
main_option_qualified_refused_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    [?assertEqual({1, iolist_to_binary(["ern ", Job, ": --main takes the function's name: --main ",
                                        Name, "; ern ", Job, " --help describes the job\n"])},
                  said([Job, "--main", Main, Dir ++ "/build/main.erc"]))
     || Job <- ["run", "shell"],
        {Main, Name} <- [{"Main.main", "main"}, {"Tools.check", "check"},
                         {"A.B.other", "other"}]].

%% report §11.2, Appendix A: --main is an ident, and anything else is
%% refused as the form of an option's value before any module is looked
%% for, naming the metavariable where no name can be written for it. A
%% regression test: a segment past the host's limit on a name ended the
%% job as a failure of ern itself, and a path or an empty segment was
%% looked for on the load path
main_option_checked_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    lists:foreach(fun(Main) ->
                      ?assertEqual({Main, 1},
                                   {Main, ern_err(["run", "--main", Main,
                                                   Dir ++ "/build/main.erc"])}),
                      ?assertMatch({_, _},
                                   said_text(<<"--main takes the function's name: --main"
                                               " name; ern run --help describes the job\n">>))
                  end, [lists:duplicate(300, $a), "../../etc.main", "A..b", "main ", "Main. main",
                        "if", "Other", "main.main", "Main.main//x", ""]).

%% report §8.1, §11.2: an entry point is an exported fn of type
%% `() -> Unit`, receiving or not; a function of another shape
%% and a top-level `let` are refused by name and type, as `main` and as
%% `--main`, and a function that is not exported as one the module keeps
%% private, in §11.5's words, each with the shape of an entry point
entry_point_shape_test() ->
    Launch = fun(Source, Args) ->
                 Dir = tmp(),
                 File = write(Dir, "main.ern", Source),
                 ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
                 ern_err(["run" | Args] ++ [filename:join(Dir, "main.erc")])
             end,
    ?assertEqual(1, Launch("export fn main() : Int = 3\n", [])),
    ?assertEqual(1, Launch("export let main = fn() = Io.println(\"x\")\n",
                           [])),
    ?assertEqual(1, Launch("export fn main() : Unit = Unit\n"
                           "export fn other() : Int = 3\n", ["--main", "other"])),
    ?assertEqual(1, Launch("fn main() : Unit = Unit\n", [])),
    ?assertEqual(0, Launch("export fn main() : Unit = Unit\n", [])),
    ?assertEqual(0, Launch("export fn main() : Unit = Io.println(\"m\")\n", [])),
    ?assertEqual(0, Launch("export fn main() : Unit = Unit\n"
                           "export fn other() : Unit = Io.println(\"o\")\n",
                           ["--main", "other"])),
    Output = captured(),
    Refusals = [<<"Main.main is not an entry point: its type is () -> Int">>,
                <<"Main.main is not an entry point: it is a let of type () -> Unit">>,
                <<"Main.other is not an entry point: its type is () -> Int">>,
                <<"Main.main is a function Main keeps private; an entry point is an exported fn"
                  " of no parameters whose result is Unit\n">>,
                <<"m\no\n">>],
    [?assertMatch({_, _}, binary:match(Output, Refusal)) || Refusal <- Refusals],
    %% the refused entry points were not run
    ?assertEqual(nomatch, binary:match(Output, <<"x\n">>)).

%% report §8.5, §8.2, §11.2: top-level lets of every loaded module are
%% evaluated before main, dependencies first, with the system modules'
%% references bound, so an initializer prints
init_order_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/values.ern",
          "export let base = 40\nlet said = Io.println(\"values\")\n"),
    write(Dir, "src/main.ern",
          "let total = Lib.Values.base + 2\n"
          "export fn main() : Unit = Io.println(Int.toString(total))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"values\n42\n">>, captured()).

%% report §8.5: a module's bindings are evaluated after those of every
%% module it depends on, though none of its bindings depends on theirs. A
%% regression test, written after the report said what the runtime did
init_after_dependencies_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/words.ern",
          "let said = Io.println(\"words\")\n"
          "export fn shout(s : String) : String = String.toUpper(s)\n"),
    write(Dir, "src/main.ern",
          "let said = Io.println(\"main\")\n"
          "export fn main() : Unit = Io.println(Lib.Words.shout(\"hi\"))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"words\nmain\nHI\n">>, captured()).

%% report §8.5, §11.2: a module on the source root that the program does
%% not depend on is not loaded, so its faulting top-level `let` does not
%% stop main; a module it depends on is initialized whole, so a faulting
%% `let` main does not use still faults the program. A regression test,
%% written after the code; a module reached only through `--main` is not
%% covered.
init_only_dependencies_test() ->
    Dir = tmp(),
    write(Dir, "src/lib/boom.ern",
          "export let zero = List.size([])\n"
          "export let boom = 1 / zero\n"),
    write(Dir, "src/main.ern", hello()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(0, ern_err(["run", Dir ++ "/build/main.erc"])),
    write(Dir, "src/main.ern",
          "export fn main() : Unit = Io.println(Int.toString(Lib.Boom.zero))\n"),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ?assertEqual(1, ern_err(["run", Dir ++ "/build/main.erc"])),
    ?assertEqual(<<"hello, world\nLib.Boom.boom:2 faulted: division by zero\n">>,
                 untraced(captured())).

%% report §7.3, §8.6, §11.2: a faulting main is status 1
fault_status_test() ->
    Dir = tmp(),
    File = write(Dir, "boom.ern",
                 "export fn main() : Unit = {\n"
                 "    let z = List.size([]);\n"
                 "    Io.println(Int.toString(1 / z))\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern(["run", filename:join(Dir, "boom.erc")])).

%% report §8.6, §11.2: the program ends when its entry process is killed,
%% printing `killed` after its site, as a fault's line names it, with
%% status 1. A regression test: it printed `fault: 'Killed'`, since only a
%% return and a fault had their own lines, and then `killed` alone, with
%% no site and, in a log, no time. The entry process waits in a `receive`
%% that nothing answers, until the kill ends it.
killed_entry_test() ->
    Dir = tmp(),
    File = write(Dir, "main.ern",
                 "type MainMsg = Stop\n"
                 "export fn main() : Unit receiving MainMsg = {\n"
                 "    let me = self();\n"
                 "    let _ = spawn(fn() = kill(Process.fromAddress(me)));\n"
                 "    receive { Stop -> Io.println(\"not killed\") }\n"
                 "}\n"),
    ?assertEqual(0, ern(["build", "--source-root", Dir, File])),
    ?assertEqual(1, ern_err(["run", filename:join(Dir, "main.erc")])),
    ?assertEqual(<<"Main.main killed\n">>, captured()).

%% report §11.2: the file must lie at the path of its namespace
misplaced_module_test() ->
    Dir = pair(tmp()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    ok = file:rename(Dir ++ "/build/net/http.erc", Dir ++ "/build/http.erc"),
    ?assertEqual(1, ern(["run", Dir ++ "/build/http.erc"])),
    ?assertEqual(1, ern(["run", Dir ++ "/build/nothing.erc"])).

%% report §12.5, §11.2: a run given `--config-dir` has a configuration
%% directory, a key and peers, and its host the launcher boots with the
%% carrier's flags; a host booted otherwise, as a test runs `ern` within its
%% own, is refused, and so is a directory whose `ernest.conf` is refused,
%% before anything runs. Such a run is test/ern_nodes_tests.erl's
node_run_test() ->
    Dir = tmp(),
    ConfigDir = Dir ++ "/node",
    ?assertEqual(0, ern_err(["config", "--config-dir", ConfigDir])),
    write(Dir, "src/hello.ern", hello()),
    ?assertEqual(0, ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    Program = Dir ++ "/build/hello.erc",
    ?assertEqual(1, ern_err(["run", "--config-dir", ConfigDir, Program])),
    ?assertMatch({_, _}, said_text(<<"ern run: the host's distribution was not started, which"
                                     " ern starts where the command line holds --config-dir">>)),
    ?assertNot(filelib:is_file(ConfigDir ++ "/ernest.pid")),
    ok = file:write_file(ConfigDir ++ "/ernest.conf", "{"),
    ?assertEqual(1, ern_err(["run", "--config-dir", ConfigDir, Program])),
    ?assertMatch({_, _}, said_text(<<"node/ernest.conf: is not JSON">>)).

%% report §11.3: `ern config` requires --config-dir, as `ern reload` and
%% `ern stop` do, with `--peer-dir` and without, and makes nothing without
%% it; and it creates the one directory it names, refusing a parent that
%% is not there. A regression test, written after the code: it created
%% ./.ernest, wrote into it with `--peer-dir`, and created every missing
%% parent
config_dir_required_test() ->
    Dir = tmp(),
    Peer = filename:join(tmp(), "foo"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Peer])),
    in_directory(Dir, fun() ->
                          ?assertEqual(1, ern_err(["config"])),
                          ?assertEqual(1, ern_err(["config", "--peer-dir", Peer])),
                          ?assertEqual(1, ern_err(["config", "--config-dir", "no/such/parent"]))
                      end),
    ?assertEqual({ok, []}, file:list_dir(Dir)),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, Part))
     || Part <- [<<"ern config: --config-dir is required: it names the configuration"
                   " directory; ern config --help describes the job\n">>,
                 <<"ern config: no/such: no such file or directory\n">>]],
    ?assertEqual(2, length(binary:matches(Said, <<"--config-dir is required">>))).

%% report §11.3, Appendix C: the configuration directory with no peer and no
%% service, a private key readable only by its owner and a certificate,
%% created where --config-dir names it, its public key printed, and no
%% `listen` where `--listen` gives none, a node that only dials, nor any
%% public key, which is the private key's; the creation said on standard
%% error, `created n`, the directory written as §11.5 writes a path; a
%% second `ern config` prints the key again, says nothing on standard error
%% and changes nothing. The `listen` left out is a regression test, written
%% after the code (the log's *The Shell's Own Node*): `0.0.0.0:8654` was
%% written for every directory
create_config_dir_test() ->
    Dir = tmp() ++ "/.ernest",
    {0, Public, Created} = streams_of(["config", "--config-dir", Dir]),
    ?assertEqual(unicode:characters_to_binary(["created ", ern_job:shown(Dir), "\n"]),
                 Created),
    {ok, Conf} = file:read_file(Dir ++ "/ernest.conf"),
    ?assertEqual(#{<<"peers">> => [], <<"services">> => #{}}, json:decode(Conf)),
    ?assertMatch(<<"-----BEGIN PUBLIC KEY-----", _/binary>>, Public),
    %% laid out as Appendix C shows it, a key a line in its order; a
    %% regression test, it was one line with its keys sorted
    ?assertMatch([<<"{">>, <<"  \"peers\": [],">>, <<"  \"services\": {}">>, <<"}">>, <<>>],
                 binary:split(Conf, <<"\n">>, [global])),
    ?assert(filelib:is_regular(Dir ++ "/certificate.pem")),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Dir ++ "/private-key.pem"),
    ?assertEqual(8#600, Mode band 8#777),
    {ok, Pem} = file:read_file(Dir ++ "/private-key.pem"),
    ?assertMatch([{'PrivateKeyInfo', _, not_encrypted}], public_key:pem_decode(Pem)),
    Before = [file:read_file(filename:join(Dir, File))
              || File <- ["ernest.conf", "private-key.pem", "certificate.pem"]],
    ?assertEqual({0, Public, <<>>}, streams_of(["config", "--config-dir", Dir])),
    ?assertEqual(Before, [file:read_file(filename:join(Dir, File))
                          || File <- ["ernest.conf", "private-key.pem", "certificate.pem"]]).

%% report §11.2, §8.7, §8.1: `ern run --config-dir dir` with no `.erc` is a
%% bare node, refused before it starts where its `ernest.conf` has no
%% `listen`, and given `--main`, which names a function of the file, while
%% a run with no `--config-dir` requires the file, `--main` or not. A
%% regression test, written after the code; a bare node that starts, and
%% one the launcher refuses, are test/ern_nodes_tests.erl's bare_node_test_
%% and bare_node_refused_test_
bare_node_refusals_test() ->
    Dir = tmp() ++ "/.ernest",
    ?assertEqual(0, ern_err(["config", "--config-dir", Dir])),
    Conf = filename:join(Dir, "ernest.conf"),
    ?assertEqual(1, ern_err(["run", "--config-dir", Dir])),
    ?assertEqual(1, ern_err(["run", "--config-dir", Dir, "--main", "bar"])),
    ?assertEqual(1, ern_err(["run", "--main", "bar"])),
    ?assertEqual(1, ern_err(["run"])),
    Output = captured(),
    [?assertMatch({_, _}, binary:match(Output, Part))
     || Part <- [<<"ern run: a bare node listens: ", (list_to_binary(Conf))/binary,
                   " has no listen\n">>,
                 <<"ern run: --main names the entry point of the file run, and no file is"
                   " given: a bare node has none; ern run --help describes the job\n">>]],
    ?assertEqual(2, length(binary:matches(Output, <<"ern run: a .erc is required, or --config-dir"
                                                    " for a bare node; ern run --help describes"
                                                    " the job\n">>))),
    ?assertNot(filelib:is_file(filename:join(Dir, "ernest.pid"))).

%% report §11.2, §12.5: `ern reload` and `ern stop` require --config-dir,
%% and fail where its ernest.pid is not there or no node holds it, a file
%% that names a process that has ended among them, saying so; their
%% synopsis shows the option they require; `ern reload` refuses a
%% directory the node would refuse before it signals. A regression test,
%% written after the code; real nodes reload and stop in
%% test/ern_nodes_tests.erl, and a file that names a living process no
%% node holds is ern_node_tests' signaled_test's
signal_jobs_test() ->
    Dir = tmp() ++ "/.ernest",
    ?assertEqual(0, ern_err(["config", "--config-dir", Dir])),
    ?assertEqual(1, ern_err(["reload"])),
    ?assertEqual(1, ern_err(["stop", "--config-dir", Dir])),
    Ended = string:trim(os:cmd("sh -c 'echo $$'")),
    ok = file:write_file(Dir ++ "/ernest.pid", Ended ++ "\n"),
    ?assertEqual(1, ern_err(["reload", "--config-dir", Dir])),
    %% report §11.2: `ern reload` reads the directory as the node would, and
    %% refuses one the node would refuse before it signals
    ok = file:write_file(Dir ++ "/ernest.conf", "{ not json"),
    ?assertEqual(1, ern_err(["reload", "--config-dir", Dir])),
    ?assertEqual(0, ern_err(["reload", "--help"])),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, Part))
     || Part <- [<<"ern reload: --config-dir is required: it names the configuration directory;"
                   " ern reload --help describes the job\n">>,
                 <<"Usage: ern reload --config-dir dir">>,
                 <<"ernest.pid: no such file or directory: no node runs from the directory">>,
                 <<"ernest.pid: no node holds it: no node runs from the directory">>,
                 <<"ern reload: ", (list_to_binary(Dir))/binary, "/ernest.conf: is not JSON\n">>]].

%% report §11.2: `ern reload` and `ern stop` act on an ernest.pid a node
%% holds whose mode lets every user write it, its mode not tested: `ern
%% reload` sends the process the file names the hangup, and `ern stop`
%% sends it the termination and returns once the node's lock has gone. Each
%% refuses a link at ernest.pid with the host's reason, in its whole line,
%% and the process the file names is sent nothing.
%%
%% A regression test, written after the code: each refused such a file as
%% `may be written by every user`. A file of another user's, the
%% superuser's to another user or another user's to the superuser, which a
%% test run as one user cannot make, is not covered, nor an `ern stop` that
%% returns before the lock has gone
signal_jobs_take_any_mode_test() ->
    Dir = tmp() ++ "/.ernest",
    ?assertEqual(0, ern_err(["config", "--config-dir", Dir])),
    PidFile = Dir ++ "/ernest.pid",
    Signal = fun(Job) -> ern_err([Job, "--config-dir", Dir]) end,
    Self = self(),
    Echoed = fun(Living, Bytes) ->
                 true = port_command(Living, Bytes),
                 ?assertEqual(Bytes, receive {Living, {data, Data}} -> Data end)
             end,
    %% a living process that is no node, which reads its input and echoes
    %% it, named in ernest.pid by a holder of the node's lock once it has
    %% echoed, the file then made writable by every user. The host gives a
    %% program's number as it forks it, and the forked process ignores the
    %% termination, as erl_child_setup does, until it first runs: a number
    %% named before the echo may be sent the termination to no effect
    %% (docs/otp_bugs.md, 22). The holder lives until the lock's helper has
    %% ended, once the process the lock watches has ended
    Held = fun() ->
               Living = open_port({spawn_executable, os:find_executable("cat")},
                                  [binary, exit_status]),
               Echoed(Living, <<"running">>),
               {os_pid, Number} = erlang:port_info(Living, os_pid),
               Holder = spawn(fun() ->
                                  Self ! {locked, ern_os:locked(PidFile, Number)},
                                  receive {_Helper, {exit_status, _}} -> ok end
                              end),
               receive {locked, Locked} -> ?assertEqual(locked, Locked) end,
               ok = file:change_mode(PidFile, 8#666),
               {Living, Holder}
           end,
    Released = fun(Holder) ->
                   MonitorRef = erlang:monitor(process, Holder),
                   receive {'DOWN', MonitorRef, process, Holder, _} -> ok end
               end,
    %% a program a signal ends exits with 128 and the signal's number
    Ended = fun(Living) -> receive {Living, {exit_status, Status}} -> Status end end,
    {Terminated, Holder} = Held(),
    %% the file the node holds renamed, and a link to it in its place
    ok = file:rename(PidFile, Dir ++ "/held.pid"),
    ok = file:make_symlink("held.pid", PidFile),
    ?assertEqual([1, 1], [Signal(Job) || Job <- ["stop", "reload"]]),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, list_to_binary(["ern ", Job, ": ",
                                                             ern_job:shown(PidFile),
                                                             ": too many levels of symbolic"
                                                             " links\n"])))
     || Job <- ["stop", "reload"]],
    Echoed(Terminated, <<"alive">>),
    ok = file:delete(PidFile),
    ok = file:rename(Dir ++ "/held.pid", PidFile),
    _ = spawn_link(fun() -> Self ! {stopped, Signal("stop")} end),
    ?assertEqual(128 + 15, Ended(Terminated)),
    %% the lock goes once the process it watches has ended, the file removed
    %% before it, and `ern stop` returns only then: the next holder takes
    %% the directory
    ?assertEqual(0, receive {stopped, Status} -> Status end),
    ?assertNot(filelib:is_file(PidFile)),
    Released(Holder),
    {Hung, Holding} = Held(),
    ?assertEqual(0, Signal("reload")),
    ?assertEqual(128 + 1, Ended(Hung)),
    Released(Holding).

%% report §11.3: the configuration directory is its owner's alone, and one
%% that exists and holds no key is refused, whoever made it and however
%% empty. A regression test: the directory took the host's default mode, so
%% another could open the key's temporary file before it was its owner's,
%% and one made after the check for it was used; the race itself is not
%% covered
config_dir_is_its_owners_test() ->
    Dir = tmp() ++ "/.ernest",
    ?assertEqual(0, ern_err(["config", "--config-dir", Dir])),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Dir),
    ?assertEqual(8#700, Mode band 8#777),
    Made = tmp() ++ "/made",
    ok = file:make_dir(Made),
    ?assertEqual(1, ern_err(["config", "--config-dir", Made])),
    ?assertMatch({_, _}, said_text(<<"made exists and holds no private-key.pem\n">>)),
    ?assertEqual({ok, []}, file:list_dir(Made)).

%% report §11.3, Appendix C: two directories of one machine list each other
%% by `--listen` and `--peer-dir` alone, the four commands of the tour: each
%% peer named by its directory, its key the one its certificate certifies,
%% which its `ern config` printed, and its address its `listen`, the
%% loopback address for every interface's; `--peer-dir` prints nothing, writes
%% the peer as Appendix C lays one out, and leaves a file a node reads. A
%% third directory, made without `--listen`, is listed with no address
config_peer_test() ->
    Dir = tmp(),
    [A, Foo, Ops] = [filename:join(Dir, Name) || Name <- ["a", "foo", "ops"]],
    [{0, KeyA, _}, {0, KeyFoo, _}] =
        [streams_of(["config", "--config-dir" | Words])
         || Words <- [[A, "--listen", "0.0.0.0:8654"], [Foo, "--listen", "127.0.0.1:8655"]]],
    [?assertEqual({0, <<>>, <<>>}, streams_of(["config", "--config-dir" | Words]))
     || Words <- [[A, "--peer-dir", Foo], [Foo, "--peer-dir", A]]],
    #{<<"listen">> := <<"0.0.0.0:8654">>, <<"services">> := #{}, <<"peers">> := [ListedFoo]} =
        Listing = conf_of(A),
    ?assertNot(is_map_key(<<"public-key">>, Listing)),
    #{<<"listen">> := <<"127.0.0.1:8655">>, <<"services">> := #{}, <<"peers">> := [ListedA]} =
        conf_of(Foo),
    ?assertEqual(#{<<"name">> => <<"foo">>, <<"network-address">> => <<"127.0.0.1:8655">>,
                   <<"public-key">> => KeyFoo}, ListedFoo),
    ?assertEqual(#{<<"name">> => <<"a">>, <<"network-address">> => <<"127.0.0.1:8654">>,
                   <<"public-key">> => KeyA}, ListedA),
    {ok, Text} = file:read_file(filename:join(A, "ernest.conf")),
    ?assertMatch([<<"{">>, <<"  \"listen\": \"0.0.0.0:8654\",">>, <<"  \"peers\": [">>, <<"    {">>,
                  <<"      \"name\": \"foo\",">>,
                  <<"      \"network-address\": \"127.0.0.1:8655\",">>,
                  <<"      \"public-key\": ", _/binary>>, <<"    }">>, <<"  ],">>,
                  <<"  \"services\": {}">>, <<"}">>, <<>>],
                 binary:split(Text, <<"\n">>, [global])),
    [?assertMatch({configuration, _, _, _, [{peer, _, _, {{127, 0, 0, 1}, _}}], _, _, _, _},
                  ern_node:read(Node)) || Node <- [A, Foo]],
    [?assertEqual(0, ern_err(["config", "--config-dir" | Words]))
     || Words <- [[Ops], [A, "--peer-dir", Ops]]],
    #{<<"peers">> := [_, ListedOps]} = conf_of(A),
    ?assertEqual([<<"name">>, <<"public-key">>], lists:sort(maps:keys(ListedOps))).

%% report §11.3, §11.7, §12.5: `--listen` gives the directory's `listen`,
%% any a node takes, port 0 among them; one a node refuses, an IPv4-mapped
%% address among them, is refused before the directory is made, and
%% `--listen` for a directory that exists, whose `listen` it would not
%% change, naming the file to edit
config_listen_test() ->
    Dir = tmp(),
    Six = filename:join(Dir, "six"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Six, "--listen", "[::]:0"])),
    ?assertMatch(#{<<"listen">> := <<"[::]:0">>}, conf_of(Six)),
    ?assertEqual(1, ern_err(["config", "--config-dir", Six, "--listen", "127.0.0.1:8655"])),
    Help = "; ern config --help describes the job",
    Refused = [{"localhost:8655", "--listen names no address: localhost:8655" ++ Help},
               {"8655", "--listen is not address:port: 8655" ++ Help},
               {"[::ffff:127.0.0.1]:0",
                "--listen names an IPv4-mapped address, [::ffff:127.0.0.1]:0, which no listener"
                " takes"}],
    [begin
         Made = filename:join(Dir, "refused"),
         ?assertEqual(1, ern_err(["config", "--config-dir", Made, "--listen", Listen])),
         ?assertNot(filelib:is_file(Made))
     end || {Listen, _} <- Refused],
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, list_to_binary("ern config: " ++ Line ++ "\n")))
     || Line <- ["--listen is not taken for a directory that exists: ern config changes"
                 " nothing in " ++ Six ++ "; edit listen in " ++ Six ++ "/ernest.conf"
                 | [Line || {_, Line} <- Refused]]],
    ?assertMatch(#{<<"listen">> := <<"[::]:0">>}, conf_of(Six)).

%% report §11.3: a peer's name is its directory's, the last segment of the
%% directory's absolute path, a path ending in `/` or holding `..` among
%% them; its address its `listen`, the loopback address for every
%% interface's, IPv6's in brackets, an address of one interface as it is,
%% and none where it has no `listen`, each listed last in `peers`
config_peer_address_test() ->
    Dir = tmp(),
    [A, All, One, Silent] = [filename:join(Dir, Name) || Name <- ["a", "all", "one", "silent"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made, "--listen", Listen]))
     || {Made, Listen} <- [{A, "[::1]:8654"}, {All, "[::]:8660"}, {One, "[fe80::1]:8661"}]],
    ?assertEqual(0, ern_err(["config", "--config-dir", Silent])),
    [?assertEqual(0, ern_err(["config", "--config-dir", A, "--peer-dir", Dir ++ "/" ++ Given]))
     || Given <- ["all/", "all/../one", "silent"]],
    #{<<"peers">> := Listed} = conf_of(A),
    ?assertEqual([{<<"all">>, <<"[::1]:8660">>}, {<<"one">>, <<"[fe80::1]:8661">>},
                  {<<"silent">>, none}],
                 [{Name, maps:get(<<"network-address">>, Peer, none)}
                  || #{<<"name">> := Name} = Peer <- Listed]),
    ?assertMatch({configuration, _, _, _, [_, _, {peer, <<"silent">>, _, none}], _, _, _, _},
                 ern_node:read(A)).

%% report §11.3: `--peer-dir` writes `ernest.conf` again with every other field
%% as it was, in its order, the peers listed before it kept, and the peer
%% listed last; a link to the file is followed, and stays a link. `limits`
%% among the fields kept, its own in their order, is a regression test,
%% written after the code
config_peer_keeps_fields_test() ->
    Dir = tmp(),
    [A, B, C] = [filename:join(Dir, Name) || Name <- ["a", "b", "c"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made, "--listen", Listen]))
     || {Made, Listen} <- [{A, "127.0.0.1:8654"}, {B, "127.0.0.1:8655"},
                           {C, "127.0.0.1:8656"}]],
    {0, KeyB} = said(["config", "--config-dir", B]),
    Elsewhere = filename:join(Dir, "a.conf"),
    ok = file:write_file(Elsewhere,
                         ["{\"utilization-interval\": 2000",
                          ", \"peers\": [{\"public-key\": ", json:encode(KeyB),
                          ", \"name\": \"b\"}], \"services\": {\"counter\": [\"b\"]},"
                          " \"listen\": \"127.0.0.1:8654\", \"measures\": {\"cpu\": {}},"
                          " \"limits\": {\"ports\": 4096, \"processes\": 65536}}"]),
    %% its owner's alone to write, as a node reads it (report §12.5)
    ok = file:change_mode(Elsewhere, 8#644),
    Conf = filename:join(A, "ernest.conf"),
    ok = file:delete(Conf),
    ok = file:make_symlink(Elsewhere, Conf),
    ?assertEqual(0, ern_err(["config", "--config-dir", A, "--peer-dir", C])),
    ?assertMatch({ok, #file_info{type = symlink}}, file:read_link_info(Conf)),
    {ok, Text} = file:read_file(Elsewhere),
    InOrder = fun(Acc, Outer) -> {lists:reverse(Acc), Outer} end,
    {Value, ok, <<>>} = json:decode(Text, ok, #{object_finish => InOrder}),
    ?assertEqual([<<"utilization-interval">>, <<"peers">>, <<"services">>, <<"listen">>,
                  <<"measures">>, <<"limits">>], [Name || {Name, _} <- Value]),
    ?assertMatch([{<<"utilization-interval">>, 2000},
                  {<<"peers">>, [[{<<"name">>, <<"b">>}, {<<"public-key">>, KeyB}],
                                 [{<<"name">>, <<"c">>},
                                  {<<"network-address">>, <<"127.0.0.1:8656">>}, _]]},
                  {<<"services">>, [{<<"counter">>, [<<"b">>]}]}, _,
                  {<<"measures">>, [{<<"cpu">>, []}]},
                  {<<"limits">>, [{<<"ports">>, 4096}, {<<"processes">>, 65536}]}], Value).

%% report §11.3: `--peer-dir` is refused where `--listen` is given with it,
%% where the peer's directory holds this node's own key, the directory
%% itself among them, where a peer of its name is listed, where a listed
%% peer has its key, where its `listen` names port 0, and where its entry
%% breaks a rule of the node's, an address of the other family; each names
%% why, and the file stays as it was
config_peer_refusals_test() ->
    Dir = tmp(),
    [A, Foo, Zero, Six] = [filename:join(Dir, Name) || Name <- ["a", "foo", "zero", "six"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made, "--listen", Listen]))
     || {Made, Listen} <- [{A, "0.0.0.0:8654"}, {Foo, "127.0.0.1:8655"},
                           {Zero, "127.0.0.1:0"}, {Six, "[::1]:8656"}]],
    ?assertEqual(0, ern_err(["config", "--config-dir", A, "--peer-dir", Foo])),
    Copy = filename:join(Dir, "copy"),
    [] = os:cmd("cp -rp " ++ Foo ++ " " ++ Copy),
    {ok, Before} = file:read_file(filename:join(A, "ernest.conf")),
    {ok, BeforeSix} = file:read_file(filename:join(Six, "ernest.conf")),
    [?assertEqual(1, ern_err(["config", "--config-dir", Into | Words]))
     || {Into, Words} <- [{A, ["--peer-dir", Foo, "--listen", "127.0.0.1:8657"]},
                          {A, ["--peer-dir", A]}, {A, ["--peer-dir", Foo]},
                          {A, ["--peer-dir", Copy]}, {A, ["--peer-dir", Zero]},
                          {Six, ["--peer-dir", Foo]}]],
    ?assertEqual({ok, Before}, file:read_file(filename:join(A, "ernest.conf"))),
    ?assertEqual({ok, BeforeSix}, file:read_file(filename:join(Six, "ernest.conf"))),
    Said = captured(),
    Conf = fun(Made) -> ern_job:shown(filename:join(Made, "ernest.conf")) end,
    [?assertMatch({_, _}, binary:match(Said, list_to_binary("ern config: " ++ Line ++ "\n")))
     || Line <- ["--listen and --peer-dir are not given together: --peer-dir creates no directory;"
                 " ern config --help describes the job",
                 ern_job:shown(A) ++ " has this node's own key, and a node is no peer of itself",
                 Conf(A) ++ ": a peer is named \"foo\" already; edit its entry there, or remove"
                 " it and list foo again",
                 Conf(A) ++ ": the peer \"foo\" has the key of " ++ ern_job:shown(Copy)
                 ++ " already",
                 Conf(Zero) ++ ": listen names port 0, which the host picks as the node starts,"
                 " so no network-address can name it",
                 Conf(Six) ++ ": peer \"foo\"'s network-address \"127.0.0.1:8655\" is IPv4, and"
                 " this node runs over IPv6, its listener's family"]],
    ?assertEqual(nomatch, binary:match(Said, <<"Usage:">>)).

%% report §11.3: where several of `--peer-dir`'s refusals hold, `ern
%% config` says one of them, one line: a peer whose `listen` names port 0
%% and whose name is listed already, and a peer directory that is the
%% node's own, whose `listen` names port 0. The listed name's refusal names
%% the edit, written with it: it named the entry alone
config_peer_one_refusal_test() ->
    Dir = tmp(),
    [A, Foo, Zero] = [filename:join(Dir, Name) || Name <- ["a", "foo", "zero/foo"]],
    ok = file:make_dir(filename:dirname(Zero)),
    [?assertEqual(0, ern_err(["config", "--config-dir", Made, "--listen", Listen]))
     || {Made, Listen} <- [{A, "127.0.0.1:8654"}, {Foo, "127.0.0.1:8655"},
                           {Zero, "127.0.0.1:0"}]],
    ?assertEqual(0, ern_err(["config", "--config-dir", A, "--peer-dir", Foo])),
    Conf = ern_job:shown(filename:join(A, "ernest.conf")),
    ?assertEqual(refusal("config", Conf ++ ": a peer is named \"foo\" already; edit its entry"
                                   " there, or remove it and list foo again"),
                 said(["config", "--config-dir", A, "--peer-dir", Zero])),
    ?assertEqual(refusal("config", ern_job:shown(Zero) ++ " has this node's own key, and a node"
                                   " is no peer of itself"),
                 said(["config", "--config-dir", Zero, "--peer-dir", Zero])).

%% report §11.3, §12.5, §2.1: `--peer-dir` refuses a directory whose name
%% holds a control character, since a peer's name holds none, quoting the
%% name as JSON writes it (§11), and writes nothing
config_peer_name_control_test() ->
    Dir = tmp(),
    [A, Peer] = [filename:join(Dir, Name) || Name <- ["a", "p\eq"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made])) || Made <- [A, Peer]],
    Conf = filename:join(A, "ernest.conf"),
    {ok, Before} = file:read_file(Conf),
    ?assertEqual(refusal("config", ern_job:shown(Conf) ++ ": a peer's name holds a control"
                                   " character: \"p\\u001Bq\""),
                 said(["config", "--config-dir", A, "--peer-dir", Peer])),
    ?assertEqual({ok, Before}, file:read_file(Conf)).

%% report §11.3, §12.5, §2.1, §11: `--peer-dir` refuses a directory whose name
%% holds a format character, a bidirectional control, U+202E, since a
%% peer's name holds none, quoting the name as JSON writes it, `\u202E`,
%% and writes nothing
config_peer_name_format_test() ->
    Dir = tmp(),
    [A, Peer] = [filename:join(Dir, Name) || Name <- ["a", [$p, 16#202E, $q]]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made])) || Made <- [A, Peer]],
    Conf = filename:join(A, "ernest.conf"),
    {ok, Before} = file:read_file(Conf),
    ?assertEqual(refusal("config", ern_job:shown(Conf) ++ ": a peer's name holds a"
                                   " format character or a separator: \"p\\u202Eq\""),
                 said(["config", "--config-dir", A, "--peer-dir", Peer])),
    ?assertEqual({ok, Before}, file:read_file(Conf)).

%% report §11.7: given `--peer-dir`, `ern config`'s `--config-dir` names a
%% directory that is there, and `--peer-dir` a configuration directory, which
%% holds `ernest.conf` and a certificate; one that names nothing, or a
%% directory that is none, is refused with the directory and the option,
%% and nothing is made
config_peer_directories_test() ->
    Dir = tmp(),
    [A, Foo] = [filename:join(Dir, Name) || Name <- ["a", "foo"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made])) || Made <- [A, Foo]],
    Missing = filename:join(Dir, "missing"),
    Uncertified = filename:join(Dir, "uncertified"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Uncertified])),
    ok = file:delete(filename:join(Uncertified, "certificate.pem")),
    Plain = filename:join(Dir, "plain"),
    ok = file:make_dir(Plain),
    [?assertEqual(1, ern_err(["config", "--config-dir", Into, "--peer-dir", Peer]))
     || {Into, Peer} <- [{Missing, Foo}, {A, Missing}, {A, Uncertified}, {A, Plain}]],
    ?assertNot(filelib:is_file(Missing)),
    ?assertMatch(#{<<"peers">> := []}, conf_of(A)),
    Said = captured(),
    [?assertMatch({_, _}, binary:match(Said, list_to_binary("ern config: " ++ Line ++ "\n")))
     || Line <- [Missing ++ ": no such file or directory, which --config-dir names",
                 Missing ++ ": no such file or directory, which --peer-dir names"
                 | [Peer ++ ": no configuration directory, which --peer-dir names"
                    || Peer <- [Uncertified, Plain]]]].

%% report §11.7: a `--config-dir` of `ern run`, `ern shell` or `ern test`
%% that names nothing is refused with what makes it, the path shown as the
%% line shows it; in the command the path stands between single quotes
%% where it holds a character other than the plain ones, a space or a
%% single quote, each single quote written `'\''`, and a plain path as it
%% is; `ern stop`, `ern reload` and `ern config` with `--peer-dir` refuse
%% it with the bare line, and each exits with status 1. The quotes written
%% before the code, which wrote the path as it is.
%%
%% A path that holds a character the job escapes, an escape or a tab,
%% shown as its bytes, is written into no command, and the clause that
%% would hold it is left out: a regression test, written with the code,
%% before which the command held the escape
config_dir_missing_makes_it_test() ->
    Dir = tmp(),
    write(Dir, "hello.ern", hello()),
    ?assertEqual(0, build_err(["--source-root", Dir, filename:join(Dir, "hello.ern")])),
    Program = filename:join(Dir, "hello.erc"),
    [Missing, Controlled, Tabbed, Spaced, Quoted] =
        [filename:join(Dir, Name)
         || Name <- ["nodir", "c\eg", "tab\tx", "no such dir", "it's here"]],
    Peer = filename:join(Dir, "peer"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Peer])),
    Bare = fun(Shown) -> Shown ++ ": no such file or directory, which --config-dir names" end,
    MakesIt = fun(Shown, none) -> Bare(Shown);
                 (Shown, Word) -> Bare(Shown) ++ "; ern config --config-dir " ++ Word ++ " makes it"
              end,
    [?assertEqual(refusal(Job, MakesIt(Shown, Word)), said([Job, "--config-dir", Given | After]))
     || {Job, After} <- [{"run", [Program]}, {"shell", []}, {"test", [Program]}],
        {Given, Shown, Word} <- [{Missing, Missing, Missing},
                                 {Controlled, Dir ++ "/c\\x1Bg", none},
                                 {Tabbed, Dir ++ "/tab\\x09x", none},
                                 {Spaced, Spaced, "'" ++ Spaced ++ "'"},
                                 {Quoted, Quoted, "'" ++ Dir ++ "/it'\\''s here'"}]],
    [?assertEqual(refusal(Job, Bare(Missing)), said([Job, "--config-dir", Missing | After]))
     || {Job, After} <- [{"stop", []}, {"reload", []}, {"config", ["--peer-dir", Peer]}]].

%% report §11.7: a path as a help writes it into a command: as it is where
%% it holds only letters, digits and `/`, `.`, `_`, `-`, `+`, `:`, `@`, `%`,
%% `=` and `,`; between single quotes otherwise, each single quote written
%% `'\''`; and an empty path, which no help meets through a word of the
%% command line, which refuses an empty value, as `''`; none for a path
%% that holds a character the job escapes, a tab, a line feed or a
%% bidirectional control. Written before the code, but for the escaped
%% path, written with it
command_word_test() ->
    ?assertEqual("a/B.c_d-e+f:g@h%i=j,9", ern_job:command_word("a/B.c_d-e+f:g@h%i=j,9")),
    ?assertEqual("''", ern_job:command_word("")),
    ?assertEqual("'no such dir'", ern_job:command_word("no such dir")),
    ?assertEqual("'it'\\''s here'", ern_job:command_word("it's here")),
    ?assertEqual("''\\'''", ern_job:command_word("'")),
    ?assertEqual("'~/a$b'", ern_job:command_word("~/a$b")),
    [?assertEqual(none, ern_job:command_word(Path))
     || Path <- ["tab\tx", "line\nfeed", [$a, 16#202E, $b]]],
    ?assertEqual("; chmod go-w 'a b'", ern_job:command_clause("; chmod go-w ", "a b", "")),
    ?assertEqual("", ern_job:command_clause("; chmod go-w ", "a\tb", "")).

%% report §11.7, §11: none for a path that holds a format character, which
%% the job escapes, so that a help writes no command whose path the eye
%% cannot read. A regression test: the path was written between single
%% quotes, the character as itself
command_word_format_test() ->
    [?assertEqual(none, ern_job:command_word(Path))
     || Path <- [[$a, 16#FEFF, $b], [$a, 16#200B, $b], [$a, 16#AD, $b]]],
    ?assertEqual("'a\x{A0}b'", ern_job:command_word([$a, 16#A0, $b])).

%% report §11.7: a path that begins with `-`, written into a command, has
%% `./` before it, inside the quotes where it stands between them, so that
%% a command does not read it as an option; one with a `-` elsewhere is as
%% it is. Written before the code
command_word_dash_test() ->
    ?assertEqual("./-x", ern_job:command_word("-x")),
    ?assertEqual("'./-a b'", ern_job:command_word("-a b")),
    ?assertEqual("a/-x", ern_job:command_word("a/-x")),
    ?assertEqual("x-", ern_job:command_word("x-")),
    ?assertEqual("; chmod go-w ./-x", ern_job:command_clause("; chmod go-w ", "-x", "")).

%% report §11.3, §12.5: the peer's directory, its `ernest.conf` and its
%% certificate are read as a node reads its own: a file that is not JSON
%% and a certificate that is none are refused, each naming the peer's
%% file, and so are a directory and an `ernest.conf` any but their owner
%% may write, with the cause and then the fix; nothing is written, and the
%% peer is listed once its modes are mended
config_peer_read_as_a_node_test() ->
    Dir = tmp(),
    [A, Open, Broken, Uncertified] = [filename:join(Dir, Name)
                                      || Name <- ["a", "open", "broken", "uncertified"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", Made]))
     || Made <- [A, Open, Broken, Uncertified]],
    ok = file:write_file(filename:join(Broken, "ernest.conf"), "{"),
    ok = file:write_file(filename:join(Uncertified, "certificate.pem"), "none"),
    {ok, Before} = file:read_file(filename:join(A, "ernest.conf")),
    [?assertEqual(1, ern_err(["config", "--config-dir", A, "--peer-dir", Peer]))
     || Peer <- [Broken, Uncertified]],
    ?assertEqual({ok, Before}, file:read_file(filename:join(A, "ernest.conf"))),
    Said = captured(),
    Shown = fun(Made, File) -> ern_job:shown(filename:join(Made, File)) end,
    [?assertMatch({_, _}, binary:match(Said, list_to_binary("ern config: " ++ Line ++ "\n")))
     || Line <- [Shown(Broken, "ernest.conf") ++ ": is not JSON",
                 Shown(Uncertified, "certificate.pem") ++ ": is not one certificate in PEM"]],
    OpenConf = Shown(Open, "ernest.conf"),
    ok = file:change_mode(Open, 8#777),
    ?assertEqual(refusal("config", ern_job:shown(Open) ++ " may be written by others than its"
                                   " owner; chmod go-w " ++ ern_job:shown(Open)),
                 said(["config", "--config-dir", A, "--peer-dir", Open])),
    ok = file:change_mode(Open, 8#700),
    ok = file:change_mode(OpenConf, 8#666),
    ?assertEqual(refusal("config", OpenConf ++ " may be written by others than its owner; chmod"
                                   " go-w " ++ OpenConf),
                 said(["config", "--config-dir", A, "--peer-dir", Open])),
    ?assertEqual({ok, Before}, file:read_file(filename:join(A, "ernest.conf"))),
    ok = file:change_mode(OpenConf, 8#644),
    ?assertEqual(0, ern_err(["config", "--config-dir", A, "--peer-dir", Open])),
    ?assertMatch(#{<<"peers">> := [#{<<"name">> := <<"open">>}]}, conf_of(A)).

%% report §11.3: `--peer-dir` lists the peer in the directory a relative
%% `--config-dir` names from the working directory
config_peer_relative_dir_test() ->
    Dir = tmp(),
    Foo = filename:join(Dir, "foo"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Foo, "--listen", "127.0.0.1:8655"])),
    %% the job run once from here, since the code path is relative to this
    %% directory, and a module the job loads after the move is not found
    Here = filename:join(Dir, "here"),
    ?assertEqual(0, ern_err(["config", "--config-dir", Here])),
    ?assertEqual(0, ern_err(["config", "--config-dir", Here, "--peer-dir", Foo])),
    in_directory(Dir, fun() ->
                          ?assertEqual(0, ern_err(["config", "--config-dir", "a"])),
                          ?assertEqual(0, ern_err(["config", "--config-dir", "a",
                                                   "--peer-dir", "foo"]))
                      end),
    ?assertMatch(#{<<"peers">> := [#{<<"name">> := <<"foo">>,
                                     <<"network-address">> := <<"127.0.0.1:8655">>}]},
                 conf_of(filename:join(Dir, "a"))).

%% A configuration directory's `ernest.conf`, decoded.
conf_of(ConfigDir) ->
    {ok, Text} = file:read_file(filename:join(ConfigDir, "ernest.conf")),
    json:decode(Text).

%%
%% A given path, report §11
%%

%% A directory of its own with a link before `..`, `link` naming
%% `real/sub`, so that `link/../path` is `path` as §11 resolves it and
%% `real/path` as the host would open it; Run run with it the working
%% directory.
linked(Run) ->
    Dir = tmp(),
    ok = filelib:ensure_path(filename:join(Dir, "real/sub")),
    ok = file:make_symlink("real/sub", filename:join(Dir, "link")),
    in_directory(Dir, Run).

%% Under the directory Under: the program `given.erc`, which says hello;
%% `lib/given_store.erc`, and `given_user.erc`, which uses it; the tests
%% `t/given_checked.erc`; the source `src/given_page.ern`; a directory of
%% the host's applications, `libs`, that holds two of one name; and the
%% configuration directories `cfg` and `peer`.
given_tree(Under) ->
    In = fun(Path) -> filename:join(Under, Path) end,
    write(Under, "given.ern", hello()),
    write(Under, "lib/given_store.ern", "export fn size() : Int = 3\n"),
    write(Under, "given_user.ern",
          "export fn main() : Unit = Io.println(Int.toString(GivenStore.size()))\n"),
    write(Under, "t/given_checked.ern",
          "let counted : Test.Case(Never) =\n"
          "    Test.Case(name = \"counted\", run = fn() = Test.equal(1, 1))\n"),
    write(Under, "src/given_page.ern", hello()),
    ?assertEqual(0, ern_err(["build", "--source-root", Under, In("given.ern")])),
    ?assertEqual(0, ern_err(["build", In("lib")])),
    ?assertEqual(0, ern_err(["build", "--source-root", Under, "--load-path", In("lib"),
                             In("given_user.ern")])),
    ?assertEqual(0, ern_err(["build", In("t")])),
    [ok = filelib:ensure_path(In(Ebin)) || Ebin <- ["libs/app-1.0/ebin", "libs/app-2.0/ebin"]],
    [?assertEqual(0, ern_err(["config", "--config-dir", In(Made)])) || Made <- ["cfg", "peer"]],
    ok.

%% The program `given_other.erc` and the configuration directory `other`,
%% in the working directory, which no link before `..` reaches.
given_other() ->
    write(".", "given_other.ern", hello()),
    ?assertEqual(0, ern_err(["build", "given_other.ern"])),
    ?assertEqual(0, ern_err(["config", "--config-dir", "other"])),
    ok.

%% report §11: `ern build` makes its argument and the value of each option
%% that names a directory absolute from the working directory and resolves
%% `..` without following the link before it: it builds and writes what the
%% path resolved names, where the host would open no file through the link,
%% and refuses a path that names nothing so, naming it as resolved, where
%% the host would open a file through the link; a build root, which the
%% build makes, is made where it is resolved
build_given_paths_test() ->
    linked(fun() ->
                   write(".", "given.ern", hello()),
                   write(".", "src/given_page.ern", hello()),
                   write(".", "lib/given_store.ern", "export fn size() : Int = 3\n"),
                   write(".", "given_user.ern",
                         "export fn main() : Unit =\n"
                         "    Io.println(Int.toString(GivenStore.size()))\n"),
                   ?assertEqual(0, ern_err(["build", "lib"])),
                   ?assertEqual({0, <<>>}, said(["build", "link/../given.ern"])),
                   ?assert(filelib:is_regular("given.erc")),
                   ?assertEqual({0, <<>>}, said(["build", "link/../src"])),
                   ?assert(filelib:is_regular("src/given_page.erc")),
                   ?assertMatch({0, <<"source root src\nbuild root out\n", _/binary>>},
                                said(["build", "--verbose", "--source-root", "link/../src",
                                      "--build-root", "out", "src/given_page.ern"])),
                   ?assertEqual({0, <<>>}, said(["build", "--build-root", "link/../out",
                                                 "given.ern"])),
                   ?assert(filelib:is_regular("out/given.erc")),
                   ?assertEqual({0, <<>>}, said(["build", "--load-path", "link/../lib",
                                                 "given_user.ern"])),
                   ?assertNot(filelib:is_file("real/out"))
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   ok = filelib:ensure_path("real/out"),
                   ?assertEqual(refusal("build", "given.ern: no such file or directory"),
                                said(["build", "link/../given.ern"])),
                   ?assertEqual(refusal("build", "src: no such file or directory"),
                                said(["build", "link/../src"])),
                   ?assertEqual(refusal("build", "src: no such file or directory, which"
                                                 " --source-root names"),
                                said(["build", "--source-root", "link/../src",
                                      "given_other.ern"])),
                   ?assertEqual(refusal("build", "lib: no such file or directory, which --load-path"
                                                 " names"),
                                said(["build", "--load-path", "link/../lib", "given_other.ern"])),
                   ?assertEqual({0, <<>>}, said(["build", "--build-root", "link/../out",
                                                 "given_other.ern"])),
                   ?assert(filelib:is_regular("out/given_other.erc")),
                   ?assertEqual({ok, []}, file:list_dir("real/out"))
           end).

%% report §11, §11.4: `ern doc` reads and writes what its argument and the
%% value of each option that names a directory name as §11 resolves them,
%% and refuses one that names nothing so, naming it as resolved, though the
%% host would open a file through the link before `..`
doc_given_paths_test() ->
    linked(fun() ->
                   given_tree("."),
                   {0, Page} = said(["doc", "link/../given.ern"]),
                   ?assertMatch({_, _}, binary:match(Page, <<" from given.ern.\n">>)),
                   {0, Read} = said(["doc", "link/../given.erc"]),
                   ?assertMatch({_, _}, binary:match(Read, <<" from given.ern.\n">>)),
                   ?assertEqual({0, <<>>}, said(["doc", "link/../src"])),
                   ?assert(filelib:is_regular("src/given_page.md")),
                   {0, Rooted} = said(["doc", "--source-root", "link/../src",
                                       "src/given_page.ern"]),
                   ?assertMatch({_, _}, binary:match(Rooted, <<"# Ernest module GivenPage\n">>)),
                   ?assertEqual({0, <<>>}, said(["doc", "--build-root", "link/../docs", "src"])),
                   ?assert(filelib:is_regular("docs/given_page.md")),
                   {0, Used} = said(["doc", "--load-path", "link/../lib", "given_user.ern"]),
                   ?assertMatch({_, _}, binary:match(Used, <<"# Ernest module GivenUser\n">>)),
                   ?assertNot(filelib:is_file("real/docs"))
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   write(".", "other_src/given_other_page.ern", hello()),
                   ok = filelib:ensure_path("real/docs"),
                   [?assertEqual(refusal("doc", Line ++ ": no such file or directory" ++ Names),
                                 said(["doc" | Words]))
                    || {Words, Line, Names} <-
                           [{["link/../given.ern"], "given.ern", ""},
                            {["link/../given.erc"], "given.erc", ""},
                            {["link/../src"], "src", ""},
                            {["--source-root", "link/../src", "given_other.ern"], "src",
                             ", which --source-root names"},
                            {["--load-path", "link/../lib", "given_other.ern"], "lib",
                             ", which --load-path names"}]],
                   ?assertEqual({0, <<>>}, said(["doc", "--build-root", "link/../docs",
                                                 "other_src"])),
                   ?assert(filelib:is_regular("docs/given_other_page.md")),
                   ?assertEqual({ok, []}, file:list_dir("real/docs"))
           end).

%% report §11, §11.6: `ern format` lays out the file and the directory its
%% arguments name as §11 resolves them, and refuses one that names nothing
%% so, naming it as resolved, though the host would open a file through the
%% link before `..`; `./-` is the file `-`, which is no module, and not
%% standard input, which `-` alone names and which stands alone
format_given_paths_test() ->
    Loose = <<"fn f(x) = x+1\n">>,
    linked(fun() ->
                   write(".", "loose/loose.ern", Loose),
                   ?assertEqual({1, not_in_layout("loose/loose.ern")},
                                said(["format", "--check", "link/../loose"])),
                   ?assertEqual({1, not_in_layout("loose/loose.ern")},
                                said(["format", "--check", "link/../loose/loose.ern"])),
                   ?assertEqual({0, <<>>}, said(["format", "link/../loose/loose.ern"])),
                   ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>},
                                file:read_file("loose/loose.ern")),
                   write(".", "-", "fn g(y) =\n    y\n"),
                   ?assertEqual(refusal("format", "- does not end in .ern"),
                                said(["format", "--check", "./-", "loose/loose.ern"]))
           end),
    linked(fun() ->
                   write("real", "loose/loose.ern", Loose),
                   ?assertEqual(refusal("format", "loose: no such file or directory"),
                                said(["format", "link/../loose"])),
                   ?assertEqual(refusal("format", "loose/loose.ern: no such file or directory"),
                                said(["format", "link/../loose/loose.ern"])),
                   ?assertEqual({ok, Loose}, file:read_file("real/loose/loose.ern"))
           end).

%% The lines `ern run`, `ern test` and `ern shell` refuse a node's
%% directory with, read in a host whose distribution was not started, and
%% a directory of the host's applications that holds two of one name with.
undistributed() ->
    "the host's distribution was not started, which ern starts where the command line holds"
        " --config-dir".

two_apps() ->
    "libs holds more than one directory of the application app, app-1.0 and app-2.0, which"
        " --libs-dir names".

%% report §11, §11.2: `ern run` loads and runs the file its argument names,
%% and reads the directories its options name, as §11 resolves them, and
%% refuses one that names nothing so, naming it as resolved, though the
%% host would open a file through the link before `..`; the words after the
%% file are the program's, given as they are
run_given_paths_test() ->
    linked(fun() ->
                   given_tree("."),
                   write(".", "given_args.ern",
                         "export fn main() : Unit =\n"
                         "    Io.println(String.join(Os.arguments, \" \"))\n"),
                   ?assertEqual(0, ern_err(["build", "given_args.ern"])),
                   ?assertEqual({0, <<"hello, world\n">>}, said(["run", "link/../given.erc"])),
                   ?assertEqual({0, <<"3\n">>},
                                said(["run", "--load-path", "link/../lib", "given_user.erc"])),
                   ?assertEqual(refusal("run", two_apps()),
                                said(["run", "--libs-dir", "link/../libs", "given.erc"])),
                   ?assertEqual(refusal("run", undistributed()),
                                said(["run", "--config-dir", "link/../cfg", "given.erc"])),
                   ?assertEqual({0, <<"./a link/../b\n">>},
                                said(["run", "given_args.erc", "./a", "link/../b"]))
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   [?assertEqual(refusal("run", Line), said(["run" | Words]))
                    || {Words, Line} <- [{["link/../given.erc"],
                                          "given.erc: no such file or directory"}
                                         | missing_directories("given_other.erc")]]
           end).

%% The words that name a directory a run, a test or a shell reads with a
%% link before `..`, each with its refusal where only the host's path names
%% a directory, File given after them; report §11.7: a `--config-dir`'s
%% says what makes it.
missing_directories(File) ->
    [{["--" ++ Option, "link/../" ++ Directory, File],
      Directory ++ ": no such file or directory, which --" ++ Option ++ " names" ++ Then}
     || {Option, Directory, Then} <- [{"load-path", "lib", ""}, {"libs-dir", "libs", ""},
                                      {"config-dir", "cfg",
                                       "; ern config --config-dir cfg makes it"}]].

%% report §11, §11.2: `ern test` runs the tests of the file and of the
%% directory its argument names, and reads the directories its options
%% name, as §11 resolves them, and refuses one that names nothing so,
%% naming it as resolved, though the host would open a file through the
%% link before `..`
test_given_paths_test() ->
    linked(fun() ->
                   given_tree("."),
                   ?assertEqual({0, <<"no tests\n">>}, said(["test", "link/../given.erc"])),
                   ?assertEqual({0, <<"GivenChecked\ncounted: passed\n1 case, 0 failed\n">>},
                                said(["test", "link/../t"])),
                   ?assertEqual({0, <<"no tests\n">>},
                                said(["test", "--load-path", "link/../lib", "given_user.erc"])),
                   ?assertEqual(refusal("test", two_apps()),
                                said(["test", "--libs-dir", "link/../libs", "given.erc"])),
                   ?assertEqual(refusal("test", undistributed()),
                                said(["test", "--config-dir", "link/../cfg", "given.erc"]))
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   [?assertEqual(refusal("test", Line), said(["test" | Words]))
                    || {Words, Line} <- [{["link/../given.erc"],
                                          "given.erc: no such file or directory"},
                                         {["link/../t"], "t: no such file or directory"}
                                         | missing_directories("given_other.erc")]]
           end).

%% report §11, §11.2: `ern shell` loads the file its argument names, and
%% reads the directories its options name, the source root and the
%% configuration directory's startup file among them, as §11 resolves
%% them, and refuses one that names nothing so, naming it as resolved,
%% though the host would open a file through the link before `..`. The
%% shell itself, which reads a terminal, is not started: each job here is
%% refused before it starts, by `--main` or by a host booted without the
%% carrier's flags
shell_given_paths_test() ->
    Shape = "; an entry point is an exported fn of no parameters whose result is Unit",
    linked(fun() ->
                   given_tree("."),
                   ?assertEqual(refusal("shell", "no exported function Given.none" ++ Shape),
                                said(["shell", "--main", "none", "link/../given.erc"])),
                   ?assertEqual(refusal("shell", "no exported function GivenUser.none" ++ Shape),
                                said(["shell", "--load-path", "link/../lib", "--main",
                                      "none", "given_user.erc"])),
                   ?assertEqual(refusal("shell", two_apps()),
                                said(["shell", "--libs-dir", "link/../libs", "given.erc"])),
                   ?assertEqual(refusal("shell", undistributed()),
                                said(["shell", "--source-root", "link/../src", "--config-dir",
                                      "link/../cfg"])),
                   ?assertEqual({'Some', <<"cfg/startup">>}, ern_shell:config_startup()),
                   ?assertEqual(list_to_binary(ern_job:absolute("src")),
                                ern_shell:given_source_root())
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   [?assertEqual(refusal("shell", Line), said(["shell" | Words]))
                    || {Words, Line} <- [{["link/../given.erc"],
                                          "given.erc: no such file or directory"},
                                         {["--source-root", "link/../src", "given_other.erc"],
                                          "src: no such file or directory, which --source-root"
                                          " names"}
                                         | missing_directories("given_other.erc")]]
           end).

%% report §11, §11.3: `ern config` makes the directory `--config-dir` names,
%% and writes the one `--peer-dir` lists a peer in, as §11 resolves it,
%% reads the peer's as resolved, and refuses a path that names nothing so,
%% naming it as resolved, though the host would open a directory through
%% the link before `..`
config_given_paths_test() ->
    linked(fun() ->
                   given_tree("."),
                   ?assertMatch({0, _}, said(["config", "--config-dir", "link/../made"])),
                   ?assert(filelib:is_regular("made/ernest.conf")),
                   ?assertEqual({0, <<>>}, said(["config", "--config-dir", "link/../cfg",
                                                 "--peer-dir", "link/../peer"])),
                   ?assertMatch(#{<<"peers">> := [#{<<"name">> := <<"peer">>}]}, conf_of("cfg")),
                   ?assertNot(filelib:is_file("real/made"))
           end),
    linked(fun() ->
                   given_tree("real"),
                   given_other(),
                   [ok = filelib:ensure_path(Made) || Made <- ["real/new", "real/made"]],
                   ?assertEqual(refusal("config", "new: no such file or directory"),
                                said(["config", "--config-dir", "link/../new/made"])),
                   ?assertEqual({ok, []}, file:list_dir("real/new")),
                   ?assertMatch({0, _}, said(["config", "--config-dir", "link/../made"])),
                   ?assert(filelib:is_regular("made/ernest.conf")),
                   ?assertEqual({ok, []}, file:list_dir("real/made")),
                   ?assertEqual(refusal("config", "cfg: no such file or directory, which"
                                                  " --config-dir names"),
                                said(["config", "--config-dir", "link/../cfg", "--peer-dir",
                                      "other"])),
                   ?assertEqual(refusal("config", "peer: no such file or directory, which"
                                                  " --peer-dir names"),
                                said(["config", "--config-dir", "other", "--peer-dir",
                                      "link/../peer"]))
           end).

%% report §11, §12.5: `ern reload` and `ern stop` read the configuration
%% directory and its `ernest.pid` that `--config-dir` names as §11 resolves
%% it, and refuse one that names nothing so, naming it as resolved, though
%% the host would open a directory through the link before `..`
signal_given_paths_test() ->
    linked(fun() ->
                   ?assertEqual(0, ern_err(["config", "--config-dir", "cfg"])),
                   [?assertEqual(refusal(Job, "cfg/ernest.pid: no such file or directory: no node"
                                              " runs from the directory"),
                                 said([Job, "--config-dir", "link/../cfg"]))
                    || Job <- ["reload", "stop"]]
           end),
    linked(fun() ->
                   ?assertEqual(0, ern_err(["config", "--config-dir", "real/cfg"])),
                   [?assertEqual(refusal(Job, "cfg: no such file or directory, which --config-dir"
                                              " names"),
                                 said([Job, "--config-dir", "link/../cfg"]))
                    || Job <- ["reload", "stop"]]
           end).

%% report §11, §11.5: a refusal names a path the command line gives as
%% resolved, from the working directory where it lies under it, `./x.erc`
%% and an absolute path under it among them, and absolute where it lies
%% outside, `../x.erc`
given_path_refusal_names_resolved_test() ->
    Dir = tmp(),
    ok = filelib:ensure_path(filename:join(Dir, "sub")),
    in_directory(filename:join(Dir, "sub"),
                 fun() ->
                     {ok, Cwd} = file:get_cwd(),
                     [?assertEqual(refusal("run", "x.erc: no such file or directory"),
                                   said(["run", Given]))
                      || Given <- ["./x.erc", Cwd ++ "/x.erc", "x.erc/", "../sub/./x.erc"]],
                     ?assertEqual(refusal("run", filename:dirname(Cwd)
                                                 ++ "/x.erc: no such file or directory"),
                                  said(["run", "../x.erc"]))
                 end).

%% report §11.5: from the root directory a path is written absolute, a
%% given path's in a refusal, the root itself, and a diagnostic's file;
%% nothing is written there, each job refused
given_path_from_root_test() ->
    Dir = ern_job:absolute(tmp()),
    write(Dir, "bad.ern", "export fn main() : Unit = Io.println(1)\n"),
    {ok, Before} = file:list_dir("/"),
    in_directory("/",
                 fun() ->
                     ?assertEqual(refusal("run", "/tmp/nosuch.erc: no such file or directory"),
                                  said(["run", "/tmp/nosuch.erc"])),
                     ?assertEqual(refusal("run", "/: is no regular file"), said(["run", "/"])),
                     {1, Said} = said(["build", "--source-root", Dir, Dir ++ "/bad.ern"]),
                     Line = unicode:characters_to_binary(Dir ++ "/bad.ern:1:38: "),
                     ?assertEqual(Line, binary:part(Said, 0, byte_size(Line)))
                 end),
    ?assertEqual({ok, Before}, file:list_dir("/")).

%% report §11: a `..` at the root names the root, in the resolver and in a
%% path a job is given
given_path_root_test() ->
    ?assertEqual("/x.ern", ern_job:absolute("/../x.ern")),
    ?assertEqual("/", ern_job:absolute("/..")),
    ?assertEqual("/x.ern", ern_job:absolute("/../../x.ern")),
    Dir = tmp(),
    write(Dir, "given.ern", hello()),
    ?assertEqual(0, ern_err(["build", "--source-root", Dir, Dir ++ "/given.ern"])),
    ?assertEqual({0, <<"hello, world\n">>}, said(["run", "/.." ++ Dir ++ "/given.erc"])).

%% report §11: a path whose last segment is a link is opened through the
%% link, a file's and a directory's, no `..` after the link asking how it
%% resolves. A regression test, written after the code
given_path_last_link_test() ->
    linked(fun() ->
                   given_tree("real"),
                   ok = file:make_symlink("real/given.erc", "given.erc"),
                   ok = file:make_symlink("real/src", "linked_src"),
                   ?assertEqual({0, <<"hello, world\n">>}, said(["run", "given.erc"])),
                   ?assertEqual({0, <<>>}, said(["build", "linked_src"])),
                   ?assert(filelib:is_regular("real/src/given_page.erc"))
           end).

%% report §11: an empty word names nothing, a job's argument among them, and
%% resolving it does not make it the working directory, which holds a
%% module. A regression test, written after the code; an option's empty
%% value is refused before it is resolved, which option_spellings_test holds
given_path_empty_test() ->
    linked(fun() ->
                   write(".", "given.ern", hello()),
                   [?assertEqual(refusal(Job, ": no such file or directory"), said([Job, ""]))
                    || Job <- ["build", "doc", "format", "run", "test", "shell"]],
                   ?assertNot(filelib:is_file("given.erc"))
           end).

%% report §11: a path a job is given as a file to read that reaches, a link
%% followed, no regular file, a named pipe or a device, is refused where
%% one that names nothing is, and is not opened, under every job that takes
%% a path; so is a directory given to a job that takes a file alone; a link
%% to nothing names nothing
given_path_unopened_test() ->
    in_directory(tmp(),
                 fun() ->
                     "" = os:cmd("mkfifo f.ern f.erc"),
                     ok = file:make_symlink("/dev/null", "dev.ern"),
                     ok = file:make_symlink("nothing", "gone.erc"),
                     ok = file:make_dir("dd"),
                     Unopened = fun(Path) -> Path ++ ": is no regular file" end,
                     [?assertEqual(refusal(Job, Line), said([Job | Words]))
                      || {Job, Words, Line} <-
                             [{"build", ["f.ern"], Unopened("f.ern")},
                              {"build", ["dev.ern"], Unopened("dev.ern")},
                              {"doc", ["f.ern"], Unopened("f.ern")},
                              {"format", ["f.ern"], Unopened("f.ern")},
                              {"run", ["f.erc"], Unopened("f.erc")},
                              {"run", ["dd"], Unopened("dd")},
                              {"run", ["gone.erc"], "gone.erc: no such file or directory"},
                              {"test", ["f.erc"], Unopened("f.erc")},
                              {"shell", ["dd"], Unopened("dd")},
                              {"shell", ["f.erc"], Unopened("f.erc")}]]
                 end).

%% report §11: an argument whose kind the host will not say, a directory
%% above it closed, is refused with the host's reason under every job that
%% takes a path. It assumes a user the directory's mode binds, which root
%% is not
given_path_closed_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "closed/x.ern", hello()),
                     ok = file:change_mode("closed", 8#000),
                     try
                         [?assertEqual(refusal(Job, "closed/" ++ File ++ ": permission denied"),
                                       said([Job, "closed/" ++ File]))
                          || {Job, File} <- [{"build", "x.ern"}, {"doc", "x.ern"},
                                             {"format", "x.ern"}, {"run", "x.erc"},
                                             {"test", "x.erc"}, {"shell", "x.erc"}]]
                     after
                         ok = file:change_mode("closed", 8#755)
                     end
                 end).

%% report §11, Appendix E.17: an argument through a regular file, or
%% through a loop of links, names nothing, as `Fs.read` finds it. A
%% regression test, written after the code
given_path_names_nothing_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "f.ern", hello()),
                     ok = file:make_symlink("loop.erc", "loop.erc"),
                     [?assertEqual(refusal(Job, Path ++ ": no such file or directory"),
                                   said([Job, Path]))
                      || Job <- ["build", "doc", "format", "run", "test", "shell"],
                         Path <- ["f.ern/x.erc", "loop.erc"]]
                 end).

%% report §11: a job reads a file only where its name reaches a regular
%% file, a link followed, and opens nothing else. The toolchain's one read
%% of a file, ern_job:regular_bytes/1, answers a regular file's bytes, and
%% `unopened` for a named pipe, a device, a socket and a directory, reached
%% by a link or not, without opening it, so that the call ends; and
%% ern_job:read/1 refuses such a name as a file the job cannot read, `is
%% no regular file`, where it refuses one that names nothing with the
%% host's reason. A regression test of regular_bytes/1, written after the
%% code; read/1's refusal was written before it
regular_bytes_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "f.ern", "x"),
                     ok = file:make_symlink("f.ern", "linked.ern"),
                     "" = os:cmd("mkfifo pipe"),
                     ok = file:make_symlink("pipe", "to_pipe"),
                     ok = file:make_symlink("/dev/null", "device"),
                     ok = file:make_dir("dir"),
                     {ok, Socket} = gen_udp:open(0, [{ifaddr, {local, "socket"}}]),
                     try
                         [?assertEqual({ok, <<"x">>}, ern_job:regular_bytes(File))
                          || File <- ["f.ern", "linked.ern"]],
                         [?assertEqual({error, unopened}, ern_job:regular_bytes(File))
                          || File <- ["pipe", "to_pipe", "device", "dir", "socket"]],
                         ?assertEqual({error, enoent}, ern_job:regular_bytes("nothing")),
                         Read = fun(File) ->
                                    try ern_job:read(File) catch throw:{cli_error, Text} -> Text
                                    end
                                end,
                         [?assertEqual(File ++ ": is no regular file", Read(File))
                          || File <- ["pipe", "device", "dir", "socket"]],
                         ?assertEqual("nothing: no such file or directory", Read("nothing"))
                     after
                         ok = gen_udp:close(Socket)
                     end
                 end).

%% report §11: `ern build`, which looks for the `.erc` of one of its
%% sources where it writes it, passes over a named pipe there as though
%% nothing stood there, and does not open it: the module is compiled and
%% written in its place. A regression test, written after the code
erc_unopened_of_source_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/dep.ern", "export fn one() : Int =\n    1\n"),
                     write(".", "src/main.ern",
                           "export fn main() : Unit =\n    Io.println(Int.toString(Dep.one()))\n"),
                     "" = os:cmd("mkfifo src/dep.erc"),
                     ?assertEqual({0, <<>>}, said(["build", "src"])),
                     ?assert(filelib:is_regular("src/dep.erc")),
                     ?assertEqual({0, <<"1\n">>}, said(["run", "src/main.erc"]))
                 end).

%% report §11, §11.1: the build's cleanup takes a `.erc` that reaches a
%% named pipe for one it cannot read, and leaves it, and does not open it.
%% A regression test of the cleanup's own look, written after the code
erc_unopened_cleanup_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/main.ern", hello()),
                     "" = os:cmd("mkfifo src/old.erc"),
                     ?assertEqual({0, <<>>}, said(["build", "src"])),
                     ?assertMatch({ok, #file_info{type = other}},
                                  file:read_file_info("src/old.erc"))
                 end).

%% report §11.2: a module under a directory given to `ern test` that cannot
%% be loaded, a `.erc` the job cannot read, ends the job at its turn: the
%% module before it is tested, and the one after it is not. A regression
%% test, written after the code; it assumes a user the file's mode binds,
%% which root is not
tested_directory_unreadable_test() ->
    in_directory(tmp(),
                 fun() ->
                     [write(".", "t/" ++ Name ++ ".ern",
                            ["let ", Name, " : Test.Case(Never) =\n    Test.Case(name = \"", Name,
                             "\", run = fn() = Test.Passed)\n"])
                      || Name <- ["first", "second", "third"]],
                     ?assertEqual({0, <<>>}, said(["build", "t"])),
                     ok = file:change_mode("t/second.erc", 8#000),
                     ?assertEqual({1, <<"First\nfirst: passed\n"
                                        "ern test: t/second.erc: permission denied\n">>},
                                  said(["test", "t"]))
                 end).

%% report §11: a lookup passes over a `.erc` that reaches a named pipe: a
%% module found by its namespace on the load path is none there. A
%% regression test of the lookup's own look, written after the code
erc_unopened_lookup_test() ->
    in_directory(tmp(),
                 fun() ->
                     ok = file:make_dir("lp"),
                     "" = os:cmd("mkfifo lp/dep.erc"),
                     write(".", "main.ern",
                           "export fn main() : Unit =\n    Io.println(Int.toString(Dep.one()))\n"),
                     {1, Said} = said(["build", "--load-path", "lp", "main.ern"]),
                     ?assertMatch({_, _}, binary:match(Said, <<"no module Dep under the source"
                                                               " root or on the load path">>))
                 end).

%% Under the working directory, the module `src/ok.ern`, and beside it a
%% named pipe at `src/g.ern`, another at `src/Bad.ern`, whose name breaks
%% the path's shape, and a link at `src/d.ern` to a device.
walked_unopened() ->
    write(".", "src/ok.ern", "export fn one() : Int =\n    1\n"),
    "" = os:cmd("mkfifo src/g.ern src/Bad.ern"),
    ok = file:make_symlink("/dev/null", "src/d.ern").

%% The lines a walk of `src` says of walked_unopened/0's files, in the order
%% of their paths: the shape's error alone of the one whose name breaks it,
%% and of each other that it reaches no regular file.
unopened_lines(Job) ->
    [["ern ", Job, ": src/Bad.ern: path component `Bad` must be lowercase\n"]
     | [["ern ", Job, ": src/", Name, ": is no regular file\n"] || Name <- ["d.ern", "g.ern"]]].

%% report §11, §11.1: a `.ern` that directory mode finds, which reaches, a
%% link followed, a named pipe or a device, is a file the job cannot read,
%% `is no regular file`, and is not opened; it fails that file alone, and
%% the other modules are built. Where its path breaks the shape, the
%% shape's error is its only one, as of a file the job cannot read. A
%% regression test of the walk's own look, written after the code, but for
%% the shape, written before it; it does not cover a socket
walk_unopened_build_test() ->
    in_directory(tmp(),
                 fun() ->
                     walked_unopened(),
                     ?assertEqual({1, iolist_to_binary(unopened_lines("build"))},
                                  said(["build", "src"])),
                     ?assert(filelib:is_regular("src/ok.erc"))
                 end).

%% report §11, §11.1, §11.4: `ern doc` given a directory refuses such a
%% `.ern` as `ern build` does, and opens none
walk_unopened_doc_test() ->
    in_directory(tmp(),
                 fun() ->
                     walked_unopened(),
                     ?assertEqual({1, iolist_to_binary(unopened_lines("doc"))},
                                  said(["doc", "src"]))
                 end).

%% report §11, §11.1, §11.6: `ern format` given a directory refuses such a
%% `.ern` and opens none, and lays out the other modules
walk_unopened_format_test() ->
    in_directory(tmp(),
                 fun() ->
                     walked_unopened(),
                     write(".", "src/ok.ern", "fn f(x) = x+1\n"),
                     ?assertEqual({1, iolist_to_binary(unopened_lines("format"))},
                                  said(["format", "src"])),
                     ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>}, file:read_file("src/ok.ern"))
                 end).

%% report §11.6, §11.1: `ern format` given a directory names a `.ern` it
%% cannot read with the host's reason, a link to nothing among them, fails
%% that file alone and lays out the other modules, those after it among
%% them. It assumes a user the file's mode binds, which root is not
walk_unreadable_format_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/a.ern", "fn f(x) = x+1\n"),
                     write(".", "src/closed.ern", "fn g(x) = x+1\n"),
                     write(".", "src/z.ern", "fn h(x) = x+1\n"),
                     ok = file:make_symlink("nothing", "src/gone.ern"),
                     ok = file:change_mode("src/closed.ern", 8#000),
                     ?assertEqual(refused_lines("format",
                                                ["src/closed.ern: permission denied",
                                                 "src/gone.ern: no such file or directory"]),
                                  said(["format", "src"])),
                     [?assertEqual({ok, iolist_to_binary(["fn ", Name, "(x) =\n    x + 1\n"])},
                                   file:read_file(File))
                      || {File, Name} <- [{"src/a.ern", "f"}, {"src/z.ern", "h"}]]
                 end).

%% report §11.6: `ern format` named a file it cannot read names it with
%% the host's reason, fails that file alone and lays out the other files
%% named, the one after it among them. It assumes a user the file's mode
%% binds, which root is not
named_unreadable_format_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "a.ern", "fn f(x) = x+1\n"),
                     write(".", "closed.ern", "fn g(x) = x+1\n"),
                     write(".", "c.ern", "fn h(x) = x+1\n"),
                     ok = file:change_mode("closed.ern", 8#000),
                     ?assertEqual(refusal("format", "closed.ern: permission denied"),
                                  said(["format", "a.ern", "closed.ern", "c.ern"])),
                     [?assertEqual({ok, iolist_to_binary(["fn ", Name, "(x) =\n    x + 1\n"])},
                                   file:read_file(File))
                      || {File, Name} <- [{"a.ern", "f"}, {"c.ern", "h"}]]
                 end).

%% report §11.1: a file whose name does not end in `.ern` is refused by
%% `ern build` in single-file mode, and nothing is written. A regression
%% test, written after the code; the same refusal under a root package is
%% package_build_path_judged_first's
build_not_ern_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "notes.txt", "notes\n"),
                     ?assertEqual(refusal("build", "notes.txt does not end in .ern"),
                                  said(["build", "notes.txt"])),
                     ?assertEqual(["notes.txt"], every_name("."))
                 end).

%% report §11.1: a `.ern` under a directory that the job cannot read, a
%% link to nothing among them, is an error with the host's reason, and
%% fails that file alone. A regression test, written after the code; it
%% assumes a user the file's mode binds, which root is not
walk_unreadable_source_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/closed.ern", "export fn one() : Int =\n    1\n"),
                     write(".", "src/ok.ern", "export fn two() : Int =\n    2\n"),
                     ok = file:make_symlink("nothing", "src/gone.ern"),
                     ok = file:change_mode("src/closed.ern", 8#000),
                     ?assertEqual(refused_lines("build",
                                                ["src/closed.ern: permission denied",
                                                 "src/gone.ern: no such file or directory"]),
                                  said(["build", "src"])),
                     ?assert(filelib:is_regular("src/ok.erc"))
                 end).

%% report §11.1: a directory under `src-dir` that the job cannot read is
%% refused with the host's reason, and nothing is compiled. A regression
%% test, written after the code; it assumes a user the directory's mode
%% binds, which root is not
walk_unreadable_directory_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/sub/x.ern", "export fn one() : Int =\n    1\n"),
                     write(".", "src/ok.ern", "export fn two() : Int =\n    2\n"),
                     ok = file:change_mode("src/sub", 8#000),
                     try
                         ?assertEqual(refusal("build", "src/sub: permission denied"),
                                      said(["build", "src"]))
                     after
                         ok = file:change_mode("src/sub", 8#755)
                     end,
                     ?assertNot(filelib:is_file("src/ok.erc"))
                 end).

%% Under the working directory, the module `src/main/stack.ern`, and a
%% named pipe at its parent's source, `src/main.ern`.
member_source_unopened() ->
    write(".", "src/main/stack.ern", "export fn one() : Int =\n    1\n"),
    "" = os:cmd("mkfifo src/main.ern").

%% report §11, §11.1: a directory's `.ern` that reaches a named pipe is a
%% file the job cannot read, its own only error, and fails that file alone:
%% a module beneath it is built, and the pipe is opened by neither `ern
%% build` nor `ern doc`
member_source_unopened_tree_test() ->
    in_directory(tmp(),
                 fun() ->
                     member_source_unopened(),
                     [?assertEqual(refusal(Job, "src/main.ern: is no regular file"),
                                   said([Job, "src"]))
                      || Job <- ["build", "doc"]],
                     ?assert(filelib:is_regular("src/main/stack.erc"))
                 end).

%% A named pipe at Path, where a file stood, which a job that opened it
%% would wait on forever, since nothing writes it.
pipe_at(Path) ->
    ok = file:delete(Path),
    "" = os:cmd("mkfifo " ++ Path).

%% report §11, §11.1, §4.2: a job that looks for a module's source passes
%% over a `.ern` that reaches a named pipe, as though nothing stood there,
%% so in single-file mode `Main.Stack.compare` reads what the module of the
%% type's name exports from no source there, its `.erc` compiled from the
%% regular file being stale, and is the member's name, refused as one; while
%% the source is the regular file it is the module's `compare`, by `ern
%% build` and `ern doc` alike. The pipe is not opened. A regression test,
%% written after the code; it does not cover a device or a socket, nor
%% directory mode, which is member_source_unopened_tree_test's
member_source_unopened_file_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/main.ern", stack_parent()),
                     write(".", "src/main/stack.ern",
                           "export fn compare(left : Int, right : Int) : Ordering =\n"
                           "    if left < right then Less else Equal\n"),
                     write(".", "src/user.ern",
                           "export fn main() : Unit =\n"
                           "    Io.println(Io.show(Main.Stack.compare(1, 2)))\n"),
                     User = "src/user.ern",
                     [?assertEqual({0, <<>>}, said(["build", "--source-root", "src", File]))
                      || File <- ["src/main.ern", "src/main/stack.ern", User]],
                     ?assertEqual({0, <<"Less\n">>}, said(["run", "src/user.erc"])),
                     ?assertMatch({0, _}, said(["doc", "--source-root", "src", User])),
                     pipe_at("src/main/stack.ern"),
                     Member = <<"src/user.ern:2:24: [named-member] `Main.Stack.compare` names a"
                                " member, which an expression reaches through `compare`\n">>,
                     [?assertMatch({1, <<Member:(byte_size(Member))/binary, _/binary>>},
                                   said([Job, "--source-root", "src", User]))
                      || Job <- ["build", "doc"]]
                 end).

%% report §11, §11.1: a job that looks for a module's source passes over a
%% `.ern` that reaches a named pipe, as though nothing stood there, so the
%% `.erc` compiled from a regular file at its path is stale, and a
%% single-file build of a module that uses it is refused as one whose
%% source is gone; while the source is the regular file the build passes.
%% The pipe is not opened. A regression test, written after the code; it
%% does not cover a device or a socket, nor a `.erc` under a load path's
%% root
dependency_source_unopened_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/util.ern", "export fn one() : Int =\n    1\n"),
                     write(".", "src/user.ern",
                           "export fn main() : Unit =\n    Io.println(Int.toString(Util.one()))\n"),
                     Build = fun(File) -> said(["build", "--source-root", "src", File]) end,
                     ?assertEqual({0, <<>>}, Build("src/util.ern")),
                     ?assertEqual({0, <<>>}, Build("src/user.ern")),
                     pipe_at("src/util.ern"),
                     ?assertEqual(refusal("build", "no module Util, which User names: src/util.erc"
                                                   " was compiled from src/util.ern, which is"
                                                   " not there"),
                                  Build("src/user.ern"))
                 end).

%% Under the working directory, `src/user.ern`, which uses `Util`, and
%% beside it `src/util.ern`; and `Util` compiled from the source root
%% `other` into the build root `lp`, whose `one()` is 1.
later_root_util() ->
    write(".", "other/util.ern", "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, <<>>}, said(["build", "--source-root", "other", "--build-root", "lp",
                                  "other/util.ern"])),
    write(".", "src/util.ern", "export fn one() : Int =\n    2\n"),
    write(".", "src/user.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Util.one()))\n").

%% report §11, §11.1: a job that looks for a module's source passes over a
%% `.ern` of the source root that reaches a named pipe, so in single-file
%% mode `Util` there is no module of the source root, and the build takes
%% `Util` from a later root of the load path; while the source is a
%% regular file, `Util` is the source root's, and the build asks that it be
%% compiled first. The pipe is not opened. A regression test, written after
%% the code; it does not cover a device or a socket
later_root_source_unopened_test() ->
    in_directory(tmp(),
                 fun() ->
                     later_root_util(),
                     Build = ["build", "--source-root", "src", "--build-root", "build",
                              "--load-path", "lp", "src/user.ern"],
                     ?assertEqual(refusal("build", "no module Util, which User names:"
                                                   " build/util.erc: no such file or directory;"
                                                   " compile Util first"),
                                  said(Build)),
                     pipe_at("src/util.ern"),
                     ?assertEqual({0, <<>>}, said(Build)),
                     ?assert(filelib:is_regular("build/user.erc")),
                     ?assertEqual({0, <<"1\n">>},
                                  said(["run", "--load-path", "lp", "build/user.erc"]))
                 end).

%% report §11, §11.1: the same in directory mode: the walk fails the pipe
%% alone, a file the job cannot read, and the module that uses `Util` is
%% built against the load path's, since a module's source looked for passes
%% the pipe over. A regression test, written after the code; it does not
%% cover a device or a socket
later_root_source_unopened_tree_test() ->
    in_directory(tmp(),
                 fun() ->
                     later_root_util(),
                     pipe_at("src/util.ern"),
                     ?assertEqual(refusal("build", "src/util.ern: is no regular file"),
                                  said(["build", "--build-root", "build", "--load-path", "lp",
                                        "src"])),
                     ?assert(filelib:is_regular("build/user.erc")),
                     ?assertNot(filelib:is_file("build/util.erc")),
                     ?assertEqual({0, <<"1\n">>},
                                  said(["run", "--load-path", "lp", "build/user.erc"]))
                 end).

%% report §11, §11.1, §11.2: a private declaration's doc example is
%% compiled with the source its module's `.erc` records, and a module's
%% source looked for passes over a `.ern` that reaches a named pipe, so
%% once that source is a pipe `ern test` refuses the module as one whose
%% source is gone, before anything runs. The pipe is not opened. A
%% regression test, written after the code; a source changed or removed is
%% private_doc_example_test's, and it does not cover a device or a socket
example_source_unopened_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "src/doubles.ern",
                           "/// Twice `n`.\n///\n/// ```ernest\n/// twice(2)\n/// // => 4\n"
                           "/// ```\n"
                           "fn twice(n : Int) : Int = n * 2\n\n"
                           "/// Four times `n`.\n///\n/// ```ernest\n/// Doubles.quadruple(1)\n"
                           "/// // => 4\n/// ```\n"
                           "export fn quadruple(n : Int) : Int = twice(twice(n))\n"),
                     ?assertEqual({0, <<>>}, said(["build", "src"])),
                     ?assertEqual({0, <<"Doubles.twice example 1: passed\n"
                                        "Doubles.quadruple example 1: passed\n"
                                        "2 cases, 0 failed\n">>},
                                  said(["test", "src/doubles.erc"])),
                     pipe_at("src/doubles.ern"),
                     ?assertEqual(refusal("test", "src/doubles.erc was compiled from"
                                                  " src/doubles.ern, which is not there"),
                                  said(["test", "src/doubles.erc"]))
                 end).

%%
%% Packages, report §11.9
%%

%% A manifest for the running `ern`'s release naming Entries, each a name
%% and a version, in their order.
manifest_of(Entries) ->
    manifest_for(element(1, running_release()), Entries).

%% A manifest for the release Ernest naming Entries.
manifest_for(Ernest, Entries) ->
    ["{\"ernest\": \"", Ernest, "\", \"packages\": [",
     lists:join(", ", [["{\"name\": \"", Name, "\", \"version\": \"", Version, "\"}"]
                       || {Name, Version} <- Entries]),
     "]}\n"].

%% Report §11.7: the running `ern`'s release, the three numbers of its
%% version text, and the text whole.
running_release() ->
    Text = ern_release:version_text(),
    {lists:takewhile(fun(Char) -> Char =/= $- andalso Char =/= $+ end, Text), Text}.

%% The release after the running `ern`'s, which the running `ern` is not of.
later_release() ->
    {Major, Minor, _} = ern_release:release(element(1, running_release())),
    lists:flatten(io_lib:format("~B.~B.0", [Major, Minor + 1])).

%% A release before the running `ern`'s, which the running `ern` is a
%% later one than.
earlier_release() ->
    earlier_than(element(1, running_release())).

%% A release before the release Release.
earlier_than(Release) ->
    case ern_release:release(Release) of
        {Major, 0, _} -> lists:flatten(io_lib:format("~B.0.0", [Major - 1]));
        {Major, Minor, _} -> lists:flatten(io_lib:format("~B.~B.0", [Major, Minor - 1]))
    end.

%% Under the working directory, the named package Name of their form: its
%% manifest naming Entries, its `VERSION` saying Version, and its source,
%% the module of its name, which is not compiled.
whole_package(Name, Version, Entries) ->
    Package = filename:join("lib", Name),
    write(Package, "package.conf", manifest_of(Entries)),
    write(Package, "VERSION", Version ++ "\n"),
    write(Package, "src/" ++ Name ++ ".ern",
          ["export fn hello() : String =\n    \"", Name, "\"\n"]),
    Package.

%% Every name under the working directory, dot names among them, in order,
%% with its kind, its mode, its inode, and a regular file's bytes or a
%% link's target: what a job that writes nothing leaves as it was.
held() ->
    [{Path, Type, Mode, Inode, contents(Type, Path)}
     || Path <- every_name("."),
        {ok, #file_info{type = Type, mode = Mode, inode = Inode}} <- [file:read_link_info(Path)]].

%% What a name of the kind Type at Path holds, as held/0 compares it.
contents(regular, Path) ->
    {ok, Bytes} = file:read_file(Path),
    Bytes;
contents(symlink, Path) ->
    {ok, Target} = file:read_link(Path),
    Target;
contents(_, _) ->
    none.

%% What a job said and its status where it refused what it was given with
%% Lines, a line each.
refused_lines(Job, Lines) ->
    {1, iolist_to_binary([["ern ", Job, ": ", Line, "\n"] || Line <- Lines])}.

%% Path's mode with the bit that lets others write it.
others_write(Path) ->
    {ok, #file_info{mode = Mode}} = file:read_file_info(Path),
    ok = file:change_mode(Path, Mode bor 8#002).

%% Path given the mode Mode, its sticky bit among it, which
%% file:change_mode/2 does not set.
sticky_mode(Path, Mode) ->
    ?assertEqual("", os:cmd(lists:flatten(io_lib:format("chmod ~.8B '~s'", [Mode, Path])))).

%% Run Run in a fresh working directory of the mode Mode that holds the
%% program `given.ern`.
in_sticky_root(Mode, Run) ->
    Dir = tmp(),
    write(Dir, "given.ern", hello()),
    sticky_mode(Dir, Mode),
    in_directory(Dir, Run).

%% Under the root package Root, the named package Name at Version: its
%% manifest, which names no package, its `VERSION`, its source, the module of
%% its name, whose `hello()` gives Text, compiled into its build by a job
%% started in the package, and its ebin.
named_package(Root, Name, Version, Text) ->
    Package = filename:join([Root, "lib", Name]),
    write(Package, "package.conf", manifest_of([])),
    write(Package, "VERSION", Version ++ "\n"),
    write(Package, "src/" ++ Name ++ ".ern",
          ["export fn hello() : String =\n    \"", Text, "\"\n"]),
    in_directory(Package,
                 fun() -> ?assertEqual(0, ern_err(["build", "--build-root", "build", "src"])) end),
    ok = filelib:ensure_path(filename:join(Package, "ebin")),
    Package.

%% report §11.9: a manifest that is not JSON, that holds a number past the
%% host's range, `1e400`, where `1e-400` is read as `0.0`, that gives a
%% field it does not know or one twice, that lacks a field it must give,
%% that gives a field a value not of its form, or that names one package
%% in two entries, is refused before the job does anything else: every
%% fault, a line each, after the manifest's name, in the order of where
%% each stands, an absent field's at the end of the object that lacks it,
%% `ernest`'s before `packages`' and `name`'s before `version`'s. A field
%% given twice keeps its first value. A url is held to `https` alone,
%% whatever its entry's name and version
package_manifest_form_test() ->
    in_directory(tmp(), fun package_manifest_form/0).

package_manifest_form() ->
    write(".", "given.ern", hello()),
    whole_package("epx", "0.2.1", []),
    Version = "three numbers joined by `.`, none written with a leading zero",
    Name = "words joined by `_`, each a lowercase letter, then lowercase letters and digits",
    Digest = lists:duplicate(64, $a),
    Cases =
        [{"{", ["is not JSON"]},
         {"{\"ernest\": 1e400, \"packages\": []}",
          ["holds a number too large for the host to read"]},
         {"{\"ernest\": 1e-400, \"packages\": []}", ["ernest is not a string"]},
         {"{} {}", ["holds more than one JSON value"]},
         {"[]", ["the file is not a JSON object"]},
         {"{}", ["names no ernest", "names no packages"]},
         {"{\"packages\": [{\"name\": \"a\"}]}",
          ["the entry for a has no version", "names no ernest"]},
         {"{\"x\": 1, \"ernest\": \"0.11\", \"ernest\": \"1.0.0\"}",
          ["the file has the unknown field x", "ernest is not " ++ Version ++ ": \"0.11\"",
           "the file gives ernest twice", "names no packages"]},
         {"{\"ernest\": 11, \"packages\": {}, \"x\": null}",
          ["ernest is not a string", "packages is not a JSON array",
           "the file has the unknown field x"]},
         {"{\"ernest\": \"0.11.0\", \"packages\": [], \"packages\": 3}",
          ["the file gives packages twice"]},
         {"{\"ernest\": \"0.11.0\", \"packages\": [\n"
          "  3,\n"
          "  {\"version\": \"1.2\", \"name\": \"leaf\"},\n"
          "  {\"name\": \"Leaf\", \"version\": \"1.0.0\", \"color\": \"red\"},\n"
          "  {\"version\": \"1.0.0\"},\n"
          "  {\"name\": 7},\n"
          "  {\"name\": \"epx\", \"version\": \"0.2.1\","
          " \"url\": \"http://example.org/epx-0.2.1.tar.gz\", \"sha256\": \"ABC\"},\n"
          "  {\"name\": \"leaf\", \"version\": \"1.3.0\", \"version\": \"1.4.0\"},\n"
          "  {\"name\": \"mid\"},\n"
          "  {\"name\": \"codec\", \"version\": \"01.0.0\", \"url\": \"unread\", \"sha256\": 5},\n"
          "  {\"name\": \"base\", \"version\": \"1.0.0.1\","
          " \"url\": \"https://example.org/base-1.0.0.tar.gz\"},\n"
          "  {\"name\": \"zip\", \"version\": \"2.0.0\","
          " \"url\": \"https://example.org/zip/zip-2.0.1.tar.gz\", \"sha256\": \"" ++ Digest
          ++ "0\"}\n"
          "]}\n",
          ["an entry is not a JSON object",
           "the entry for leaf's version is not " ++ Version ++ ": \"1.2\"",
           "an entry's name is not " ++ Name ++ ": \"Leaf\"",
           "an entry has the unknown field color",
           "an entry has no name",
           "an entry's name is not a string",
           "an entry has no version",
           "the entry for epx's url is not an https URL: \"http://example.org/epx-0.2.1.tar.gz\"",
           "the entry for epx's sha256 is not 64 hexadecimal digits, their letters lowercase:"
           " \"ABC\"",
           "the entry for leaf gives version twice",
           "two entries name leaf",
           "the entry for mid has no version",
           "the entry for codec's version is not " ++ Version ++ ": \"01.0.0\"",
           "the entry for codec's url is not an https URL: \"unread\"",
           "the entry for codec's sha256 is not a string",
           "the entry for base's version is not " ++ Version ++ ": \"1.0.0.1\"",
           "the entry for zip's sha256 is not 64 hexadecimal digits, their letters lowercase: \""
           ++ Digest ++ "0\""]}],
    lists:foreach(fun({Text, Lines}) ->
                      write(".", "package.conf", Text),
                      ?assertEqual(refused_lines("build", ["package.conf: " ++ Line
                                                           || Line <- Lines]),
                                   said(["build", "given.ern"]))
                  end, Cases),
    ?assertNot(filelib:is_file("given.erc")),
    %% a manifest of its form, a url and a digest among it, written for the
    %% running release, which the named package's names
    write(".", "package.conf",
          "{\"packages\": [{\"sha256\": \"" ++ Digest ++ "\", \"name\": \"epx\","
          " \"url\": \"https://example.org/epx/epx-0.2.1.tar.gz\", \"version\": \"0.2.1\"}],"
          " \"ernest\": \"" ++ element(1, running_release()) ++ "\"}\n"),
    ?assertEqual({0, <<>>}, said(["build", "given.ern"])).

%% report §11.9: a `url` is an `https` URL, so that a tag archive's
%% address, whose path's last segment names neither the entry's name nor
%% its version, is taken by every job that reads the manifest, and `ern
%% unpack` finds the package standing. A regression test, written after
%% the code. Not covered: `ern shell`, which reads the manifest by the same
%% read (ern_package:read/4)
package_tag_archive_url_test() ->
    in_directory(tmp(), fun package_tag_archive_url/0).

package_tag_archive_url() ->
    write(".", "given.ern", hello()),
    whole_package("leaf", "1.2.0", []),
    write(".", "package.conf",
          ["{\"ernest\": \"", element(1, running_release()), "\", \"packages\": [",
           "{\"name\": \"leaf\", \"version\": \"1.2.0\",",
           " \"url\": \"https://github.com/someone/leaf/archive/refs/tags/v1.2.0.tar.gz\",",
           " \"sha256\": \"", lists:duplicate(64, $a), "\"}]}\n"]),
    ?assertEqual({0, <<>>}, said(["build", "given.ern"])),
    ?assertEqual({0, <<"hello, world\n">>}, said(["run", "given.erc"])),
    ?assertMatch({0, _}, said(["doc", "given.ern"])),
    ?assertMatch({0, _}, said(["test", "given.erc"])),
    ?assertEqual({0, <<>>}, said(["unpack"])).

%% report §11.9, §11: a directory holds a manifest where it holds the name
%% `package.conf`, whatever the name reaches. A manifest the job cannot read
%% is one fault of its form, and the other groups of refusals are said
%% after it: a name that reaches no regular file, a directory or a FIFO, is
%% a file the job cannot read and is not opened, so that a FIFO no one
%% writes ends the job with the refusal; a link to nothing is refused as a
%% path that names nothing is; and a file the job cannot read with the
%% host's reason. A job that cannot tell whether the directory holds the
%% name is refused with the host's reason, and nothing else is said. The
%% shell is given a file that is not there, whose refusal the manifest's
%% stands in place of, so that it never starts
package_unreadable_manifest_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     ok = file:make_dir("package.conf"),
                     ?assertEqual(refusal("build", "package.conf: is no regular file"),
                                  said(["build", "given.ern"])),
                     sticky_mode(".", 8#1777),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: is no regular file",
                                                 ".: may be written by every user"]),
                                  said(["build", "given.ern"])),
                     ok = file:change_mode(".", 8#755),
                     ok = file:del_dir("package.conf"),
                     "" = os:cmd("mkfifo package.conf"),
                     ?assertEqual(refusal("run", "package.conf: is no regular file"),
                                  said(["run", "given.erc"])),
                     ok = file:delete("package.conf"),
                     ok = file:make_symlink("nothing", "package.conf"),
                     ?assertEqual(refusal("build", "package.conf: no such file or directory"),
                                  said(["build", "given.ern"])),
                     ok = file:delete("package.conf"),
                     write(".", "package.conf", manifest_of([])),
                     ok = file:change_mode("package.conf", 8#000),
                     ?assertEqual(refusal("doc", "package.conf: permission denied"),
                                  said(["doc", "given.ern"])),
                     ?assertNot(filelib:is_file("given.erc"))
                 end),
    Dir = tmp(),
    in_directory(Dir,
                 fun() ->
                     ok = file:change_mode(Dir, 8#600),
                     try
                         ?assertEqual(refusal("shell", "package.conf: permission denied"),
                                      said(["shell", "given.erc"]))
                     after
                         ok = file:change_mode(Dir, 8#755)
                     end
                 end).

%% report §11.9: a job given no `--package-dir` is refused where every user
%% may write its root package's directory and the directory has the sticky
%% bit, as `/tmp` has, with the one line that writes the directory `.`, each
%% job that reads a manifest; `ern shell` is given a file that is not there,
%% whose refusal the root package's stands in place of, so that it never
%% starts. A regression test, written after the code. Not covered: a
%% directory another user owns, which a test run by one user cannot make,
%% and whose owner is not tested
package_sticky_directory_test() ->
    in_sticky_root(8#1777,
                   fun() ->
                       write(".", "package.conf", manifest_of([])),
                       [?assertEqual(refusal(Job, ".: may be written by every user"),
                                     said([Job, Given]))
                        || {Job, Given} <- [{"build", "given.ern"}, {"doc", "given.ern"},
                                            {"run", "given.erc"}, {"test", "given.erc"},
                                            {"shell", "none.erc"}]],
                       ?assertNot(filelib:is_file("given.erc"))
                   end).

%% report §11.9: every user may write a directory where its mode lets those
%% write it who are neither its owner nor of its group, and the job is
%% refused only where the directory has the sticky bit too: a directory of
%% mode 0777 is not refused. A regression test, written after the code
package_sticky_bit_needed_test() ->
    in_sticky_root(8#777,
                   fun() ->
                       write(".", "package.conf", manifest_of([])),
                       ?assertEqual({0, <<>>}, said(["build", "given.ern"]))
                   end).

%% report §11.9: a directory with the sticky bit that the users who are
%% neither its owner nor of its group may not write is not refused, of mode
%% 1755, or of mode 1775, which lets its group write it. A regression test,
%% written after the code
package_sticky_others_write_needed_test() ->
    [in_sticky_root(Mode,
                    fun() ->
                        write(".", "package.conf", manifest_of([])),
                        ?assertEqual({0, <<>>}, said(["build", "given.ern"]))
                    end)
     || Mode <- [8#1755, 8#1775]].

%% report §11.9: the working directory is tested only where the job has a
%% root package there: a directory of mode 1777 that holds no manifest is
%% not refused. A regression test, written after the code
package_sticky_without_manifest_test() ->
    in_sticky_root(8#1777,
                   fun() -> ?assertEqual({0, <<>>}, said(["build", "given.ern"])) end).

%% report §11.9, §11: a job given a path outside the working directory
%% reads no manifest there, and so does not test the directory: a job
%% started in a directory of mode 1777 that holds a manifest builds and
%% runs a program outside it. A regression test, written after the code
package_sticky_path_outside_test() ->
    Outside = tmp(),
    write(Outside, "outside.ern", hello()),
    in_sticky_root(8#1777,
                   fun() ->
                       write(".", "package.conf", manifest_of([])),
                       ?assertEqual({0, <<>>}, said(["build", "--source-root", Outside,
                                                     Outside ++ "/outside.ern"])),
                       ?assertEqual({0, <<"hello, world\n">>},
                                    said(["run", Outside ++ "/outside.erc"]))
                   end).

%% report §11.9: the directory `--package-dir` names is not tested for who
%% may write it: a root package of mode 1777 named so is not refused, the
%% job started elsewhere or started in it, under `ern run`. A regression
%% test, written after the code. Not covered: `ern test` and `ern shell`,
%% which take the option through the same function
package_sticky_package_dir_test() ->
    Chart = tmp(),
    write(Chart, "package.conf", manifest_of([])),
    write(Chart, "given.ern", hello()),
    in_directory(Chart, fun() -> ?assertEqual(0, ern_err(["build", "given.ern"])) end),
    sticky_mode(Chart, 8#1777),
    in_directory(tmp(),
                 fun() ->
                     ?assertEqual({0, <<"hello, world\n">>},
                                  said(["run", "--package-dir", Chart, Chart ++ "/given.erc"]))
                 end),
    in_directory(Chart,
                 fun() ->
                     ?assertEqual({0, <<"hello, world\n">>},
                                  said(["run", "--package-dir", ".", "given.erc"])),
                     ?assertEqual({0, <<"hello, world\n">>},
                                  said(["run", "--package-dir", Chart, "given.erc"]))
                 end).

%% report §11, §11.9: a job holds what it reads to no owner and no mode, the
%% root package's directory aside: a job is not refused where every user
%% may write the manifest, `lib`,
%% a named package's directory, its `src`, `build` and `ebin`, a file under
%% it, and the directory that holds what a link at `lib/leaf` reaches, each
%% directory with the sticky bit besides. A regression test, written after
%% the code. Not covered: `ern doc`, `ern test` and `ern shell`, whose root
%% package is read by the same function
package_paths_untested_test_() ->
    {timeout, 60, fun package_paths_untested/0}.

package_paths_untested() ->
    Elsewhere = tmp(),
    ok = filelib:ensure_path(filename:join(Elsewhere, "open")),
    in_directory(filename:join(Elsewhere, "open"),
                 fun() -> ok = file:rename(whole_package("leaf", "1.3.0", []), "leaf") end),
    sticky_mode(filename:join(Elsewhere, "open"), 8#1777),
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     write(".", "package.conf", manifest_of([{"epx", "0.2.1"}, {"leaf", "1.3.0"}])),
                     [ok = filelib:ensure_path("lib/epx/" ++ Sub)
                      || Sub <- ["src", "build", "ebin"]],
                     write(".", "lib/epx/src/epx.ern", hello()),
                     write(".", "lib/epx/VERSION", "0.2.1\n"),
                     write(".", "lib/epx/package.conf", manifest_of([])),
                     ok = file:make_symlink(filename:join(Elsewhere, "open/leaf"), "lib/leaf"),
                     [sticky_mode(Path, 8#1777)
                      || Path <- ["lib", "lib/epx", "lib/epx/src", "lib/epx/build",
                                  "lib/epx/ebin"]],
                     [others_write(Path) || Path <- ["package.conf", "lib/epx/src/epx.ern",
                                                     "lib/epx/VERSION"]],
                     ?assertEqual({0, <<>>}, said(["build", "given.ern"])),
                     ?assertEqual({0, <<"hello, world\n">>}, said(["run", "given.erc"]))
                 end).

%% report §11.9, §4.2: an entry whose namespace is one §4.2 takes, the
%% prelude's, the standard library's or the toolchain's own, is refused, and
%% so is one whose namespace a library of the toolchain's own provides; a
%% prelude type without members takes no namespace
package_namespaces_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     Names = ["io", "json", "int", "ernest", "prelude", "down", "pixel_map"],
                     [whole_package(Name, "1.0.0", []) || Name <- Names],
                     write(".", "package.conf", manifest_of([{Name, "1.0.0"} || Name <- Names])),
                     Taken = ", which no package may take",
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: the entry for io names Io" ++ Taken,
                                                 "package.conf: the entry for json names Json,"
                                                 " which a library of the toolchain's own provides",
                                                 "package.conf: the entry for int names Int"
                                                 ++ Taken,
                                                 "package.conf: the entry for ernest names Ernest"
                                                 ++ Taken,
                                                 "package.conf: the entry for prelude names"
                                                 " Prelude" ++ Taken]),
                                  said(["build", "given.ern"])),
                     write(".", "package.conf", manifest_of([{"down", "1.0.0"},
                                                             {"pixel_map", "1.0.0"}])),
                     ?assertEqual({0, <<>>}, said(["build", "given.ern"]))
                 end).

%% report §11.9: a named package stands under the root package's `lib` at
%% its name, a directory or a link to one; one that is not there, or is a
%% file or a link to nothing, is refused, a line each in the manifest's
%% order
package_not_under_lib_test() ->
    Elsewhere = tmp(),
    in_directory(Elsewhere, fun() -> whole_package("linked", "1.0.0", []) end),
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     write(".", "lib/leaf", "a file\n"),
                     ok = file:make_symlink("nothing", "lib/mid"),
                     ok = file:make_symlink(filename:join(Elsewhere, "lib/linked"), "lib/linked"),
                     write(".", "package.conf",
                           manifest_of([{"epx", "0.2.1"}, {"leaf", "1.2.0"}, {"linked", "1.0.0"},
                                        {"mid", "0.4.0"}])),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: " ++ Package
                                                 ++ " is not under lib; ern unpack puts it there"
                                                 || Package <- ["epx 0.2.1", "leaf 1.2.0",
                                                                "mid 0.4.0"]]),
                                  said(["build", "given.ern"])),
                     write(".", "package.conf", manifest_of([{"linked", "1.0.0"}])),
                     ?assertEqual({0, <<>>}, said(["build", "given.ern"]))
                 end).

%% report §11.9: a job says its refusals in this order, each group whole:
%% the manifest's form, the directory every user may write, the entries'
%% namespaces, the named packages not under `lib`, a path given under
%% `lib`, and, in `ern build`, the build's rules, of every entry of its form
%% under `lib`, one whose namespace is refused among them; `ern doc` holds
%% no rule
package_refusal_order_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "package.conf",
                           ["{\"ernest\": \"", element(1, running_release()), "\", \"packages\":"
                            " [{\"name\": \"epx\", \"version\": \"0.2.1\"},"
                            " {\"name\": \"io\", \"version\": \"1.0.0\"},"
                            " {\"name\": \"leaf\", \"version\": \"1.2.0\"}], \"x\": 1}\n"]),
                     ok = filelib:ensure_path("lib/io"),
                     whole_package("leaf", "1.3.0", []),
                     sticky_mode(".", 8#1777),
                     Before = ["package.conf: the file has the unknown field x",
                               ".: may be written by every user",
                               "package.conf: the entry for io names Io, which no package may take",
                               "package.conf: epx 0.2.1 is not under lib; ern unpack puts it there",
                               "lib/leaf/src/leaf.ern is the package leaf's, which ern build"
                               " builds"],
                     ?assertEqual(refused_lines("build",
                                                Before
                                                ++ ["package.conf: lib/io holds no package.conf",
                                                    "package.conf: lib/io holds no VERSION",
                                                    "package.conf: the entry for leaf says 1.2.0,"
                                                    " and lib/leaf holds 1.3.0; remove it, and ern"
                                                    " unpack puts 1.2.0 there"]),
                                  said(["build", "lib/leaf/src/leaf.ern"])),
                     ?assertEqual(refused_lines("doc", Before),
                                  said(["doc", "lib/leaf/src/leaf.ern"]))
                 end).

%% The line of a job's root package's manifest, Shown, written for a later
%% `ern` than the running one, Later, as a job writes it after its name.
written_for_line(Shown, Later) ->
    {_, Running} = running_release(),
    Shown ++ ": written for ern from " ++ Later ++ ", and this is ern " ++ Running.

%% report §11.9: each job that reads the root package's manifest refuses a
%% running `ern` of a release earlier than its `ernest` names, under its
%% own name, the version text written whole, and says that line alone,
%% with a refusal's status: `ern build`, `ern doc`, `ern run`, `ern test`,
%% `ern shell` and `ern unpack`, the shell given a file that is not there,
%% whose refusal the root package's stands in place of. Nothing is compiled,
%% and `ern unpack` unpacks no archive that it unpacks once the manifest
%% names the running release
package_later_release_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_later_release/0) end}.

package_later_release() ->
    Later = later_release(),
    write(".", "given.ern", hello()),
    Archive = filename:join(tmp(), "leaf-1.2.0.tar.gz"),
    ok = erl_tar:create(Archive,
                        [{"leaf-1.2.0/package.conf", iolist_to_binary(manifest_of([]))},
                         {"leaf-1.2.0/VERSION", <<"1.2.0\n">>},
                         {"leaf-1.2.0/src/leaf.ern", list_to_binary(hello())}],
                        [compressed]),
    {ok, Bytes} = file:read_file(Archive),
    write(".", "lib/leaf-1.2.0.tar.gz", Bytes),
    Digest = binary_to_list(binary:encode_hex(crypto:hash(sha256, Bytes), lowercase)),
    Manifest = fun(Ernest) ->
                       ["{\"ernest\": \"", Ernest, "\", \"packages\": [{\"name\": \"leaf\","
                        " \"version\": \"1.2.0\", \"sha256\": \"", Digest, "\"}]}\n"]
               end,
    write(".", "package.conf", Manifest(Later)),
    [?assertEqual(refusal(Job, written_for_line("package.conf", Later)), said([Job | Given]))
     || {Job, Given} <- [{"build", ["given.ern"]}, {"doc", ["given.ern"]},
                         {"run", ["given.erc"]}, {"test", ["given.erc"]},
                         {"shell", ["none.erc"]}, {"unpack", []}]],
    ?assertNot(filelib:is_file("given.erc")),
    ?assertNot(filelib:is_file("lib/leaf")),
    write(".", "package.conf", Manifest(element(1, running_release()))),
    ?assertEqual({0, <<>>}, said(["unpack"])),
    ?assert(filelib:is_regular("lib/leaf/src/leaf.ern")).

%% report §11.9: the running `ern` is held to the manifest's `ernest`
%% whatever the manifest's other faults, and a job refused so says no other
%% refusal of its root package: not an unknown field, a field given twice,
%% an entry whose namespace a library of the toolchain's own provides, two
%% entries of one name, a named package not under `lib`, a path given under
%% `lib`, the build's rules or a number too large for the host to read.
%% The first `ernest` is the one held. A whole number too large for the
%% host makes a manifest larger than 1 MiB, which the job reads no more of
%% (package_manifest_bounded_test/0)
package_later_release_alone_test() ->
    in_directory(tmp(),
                 fun() ->
                     Later = later_release(),
                     whole_package("json", "1.0.0", []),
                     whole_package("leaf", "1.3.0", []),
                     write(".", "package.conf",
                           ["{\"ernest\": \"", Later, "\", \"x\": 1, \"ernest\": \"0.1.0\","
                            " \"packages\": [{\"name\": \"json\", \"version\": \"1.0.0\"},"
                            " {\"name\": \"epx\", \"version\": \"0.2.1\"},"
                            " {\"name\": \"leaf\", \"version\": \"1.2.0\"},"
                            " {\"name\": \"leaf\", \"version\": \"1.2.0\"}]}\n"]),
                     Refused = written_for_line("package.conf", Later),
                     ?assertEqual(refusal("build", Refused),
                                  said(["build", "lib/leaf/src/leaf.ern"])),
                     ?assertEqual(refusal("doc", Refused), said(["doc", "lib/leaf/src/leaf.ern"])),
                     ?assertNot(filelib:is_file("lib/leaf/src/leaf.erc")),
                     write(".", "package.conf",
                           ["{\"ernest\": \"", Later, "\", \"packages\": [],"
                            " \"n\": [1e400]}\n"]),
                     ?assertEqual(refusal("build", Refused),
                                  said(["build", "lib/leaf/src/leaf.ern"]))
                 end).

%% report §11.9: a manifest whose `ernest` is not of its form is refused
%% for its form, and the running `ern` is held to none
package_release_not_of_form_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     write(".", "package.conf", "{\"ernest\": \"0.x\", \"packages\": []}\n"),
                     ?assertEqual(refusal("build", "package.conf: ernest is not three numbers"
                                                   " joined by `.`, none written with a leading"
                                                   " zero: \"0.x\""),
                                  said(["build", "given.ern"]))
                 end).

%% report §11.9, §11.5: under `--package-dir dir` the line names the
%% manifest as a path is shown, whole outside the working directory
package_later_release_package_dir_test() ->
    Chart = tmp(),
    Later = later_release(),
    write(Chart, "package.conf", manifest_for(Later, [])),
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     ?assertEqual(refusal("run", written_for_line(Chart ++ "/package.conf",
                                                                  Later)),
                                  said(["run", "--package-dir", Chart, "given.erc"]))
                 end).

%% report §11.9, §11.7: a job refuses first what its command line alone
%% shows, and says then no line of its root package, the running `ern`'s
%% against its `ernest` among them
package_later_release_command_line_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     write(".", "package.conf", manifest_for(later_release(), [])),
                     {1, Built} = said(["build", "--package-dir", "x", "given.ern"]),
                     ?assertMatch(<<"ern build: --package-dir is not an option of ern build; ern"
                                    " run, ern test and ern shell take it\n", _/binary>>, Built),
                     ?assertEqual(nomatch, binary:match(Built, <<"written for">>)),
                     {1, Unpacked} = said(["unpack", "x"]),
                     ?assertMatch(<<"ern unpack: no argument is taken, and 1 was given", _/binary>>,
                                  Unpacked),
                     ?assertEqual(nomatch, binary:match(Unpacked, <<"written for">>))
                 end).

%% report §11.9: a job refused for the running `ern` against its `ernest`
%% says no line of a working directory every user may write that has the
%% sticky bit
package_later_release_sticky_test() ->
    in_sticky_root(8#1777,
                   fun() ->
                       Later = later_release(),
                       write(".", "package.conf", manifest_for(Later, [])),
                       ?assertEqual(refusal("build", written_for_line("package.conf", Later)),
                                    said(["build", "given.ern"]))
                   end).

%% report §11.9: a manifest whose `ernest` names the running release or an
%% earlier one is not refused for it
package_release_met_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     [begin
                          write(".", "package.conf", manifest_for(Ernest, [])),
                          ?assertEqual({0, <<>>}, said(["build", "given.ern"])),
                          ?assertEqual({0, <<"hello, world\n">>}, said(["run", "given.erc"]))
                      end
                      || Ernest <- [element(1, running_release()), "0.1.0"]]
                 end).

%% report §11.9, §11.6: `ern format` started in a directory that holds a
%% manifest refuses a running `ern` of a release earlier than its `ernest`
%% names, in the other jobs' words, whatever paths it is given, `-` among
%% them, and whatever the manifest's other faults, and says nothing of its
%% paths: not one that is not there, nor a module not in the layout, which
%% it leaves as it is. Written before the code, which read no manifest, so
%% that an older `ern` laid a newer package's modules out
format_later_release_test() ->
    in_directory(tmp(), fun() ->
        Later = later_release(),
        write(".", "src/main.ern", "fn f(x) = x+1\n"),
        Refused = refusal("format", written_for_line("package.conf", Later)),
        [begin
             write(".", "package.conf", Manifest),
             [?assertEqual(Refused, said(["format" | Given]))
              || Given <- [["src"], ["--check", "src"], ["src/main.ern"], ["-"],
                           ["--check", "-"], ["none"], ["--verbose", "src", "none.ern"]]]
         end || Manifest <- [manifest_for(Later, []),
                             ["{\"ernest\": \"", Later, "\", \"x\": 1, \"packages\":"
                              " [{\"name\": \"leaf\", \"version\": \"1.0.0\"}]}\n"]]],
        ?assertEqual({ok, <<"fn f(x) = x+1\n">>}, file:read_file("src/main.ern"))
    end).

%% report §11.9, §11.6: `ern format` started in a directory whose manifest
%% is larger than 1 MiB refuses it as the other jobs do, `package.conf:
%% larger than 1 MiB`, whatever paths it is given, and says nothing of
%% them, a path that is not there among them; a manifest of 1 MiB is read,
%% the job refused where its `ernest` names a later release and laying the
%% modules out where it names the running one. Written before the code,
%% where the larger manifest held the job to nothing
format_manifest_bounded_test() ->
    in_directory(tmp(), fun() ->
        Padded = fun(Text, Size) ->
                     Bytes = iolist_to_binary(Text),
                     [Bytes, lists:duplicate(Size - byte_size(Bytes), $\s)]
                 end,
        Later = later_release(),
        write(".", "src/main.ern", "fn f(x) = x+1\n"),
        write(".", "package.conf", Padded(manifest_for(Later, []), 1024 * 1024 + 1)),
        [?assertEqual(refusal("format", "package.conf: larger than 1 MiB"),
                      said(["format" | Given]))
         || Given <- [["src"], ["--check", "src"], ["none"]]],
        ?assertEqual({ok, <<"fn f(x) = x+1\n">>}, file:read_file("src/main.ern")),
        write(".", "package.conf", Padded(manifest_for(Later, []), 1024 * 1024)),
        ?assertEqual(refusal("format", written_for_line("package.conf", Later)),
                     said(["format", "src"])),
        write(".", "package.conf",
              Padded(manifest_for(element(1, running_release()), []), 1024 * 1024)),
        ?assertEqual({0, <<>>}, said(["format", "src"])),
        ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>}, file:read_file("src/main.ern"))
    end).

%% report §11.9, §11.6, §11.7: `ern format` refuses first what its command
%% line alone shows, no path, `-` beside a path and an option it does not
%% take, and says then nothing of the manifest's `ernest`
format_later_release_command_line_test() ->
    in_directory(tmp(), fun() ->
        write(".", "package.conf", manifest_for(later_release(), [])),
        ?assertEqual({1, <<"ern format: a file, a directory or - is required; ern format"
                           " --help describes the job\n">>},
                     said(["format"])),
        ?assertEqual({1, <<"ern format: - stands alone, for standard input; ern format"
                           " --help describes the job\n">>},
                     said(["format", "src", "-"])),
        {1, Option} = said(["format", "--package-dir", ".", "src"]),
        ?assertMatch(<<"ern format: --package-dir is not an option of ern format", _/binary>>,
                     Option),
        ?assertEqual(nomatch, binary:match(Option, <<"written for">>))
    end).

%% report §11.9, §11.6: `ern format` reads nothing of the manifest but its
%% `ernest`: one that is not JSON, one it cannot read, a directory or a
%% link to nothing, one that names no `ernest` or one not of its form, one
%% whose `ernest` names the running release and whose named package is
%% not under `lib`, in a directory every user may write that has the sticky
%% bit, is no refusal, and the job lays its modules out as before
format_reads_no_package_test() ->
    in_sticky_root(8#1777, fun() ->
        Running = element(1, running_release()),
        Laid = fun() ->
                       write(".", "src/main.ern", "fn f(x) = x+1\n"),
                       ?assertEqual({0, <<>>}, said(["format", "src"])),
                       ?assertEqual({ok, <<"fn f(x) =\n    x + 1\n">>},
                                    file:read_file("src/main.ern"))
               end,
        [begin
             write(".", "package.conf", Manifest),
             Laid()
         end || Manifest <- ["not json\n", "{\"packages\": []}\n",
                             "{\"ernest\": \"0.x\", \"packages\": []}\n",
                             "{\"ernest\": 17, \"packages\": []}\n",
                             manifest_for(Running, [{"leaf", "1.0.0"}])]],
        ok = file:delete("package.conf"),
        ok = file:make_dir("package.conf"),
        Laid(),
        ok = file:del_dir("package.conf"),
        ok = file:make_symlink("nowhere", "package.conf"),
        Laid()
    end).

%% report §11.9, §11.7, §11.2: `--package-dir dir` of `ern run`, `ern test`
%% and `ern shell` makes `dir` the root package, whose manifest the job
%% reads whatever path it is given, and no other: a refusal writes each
%% path of it as §11.5 writes a path, absolute outside the working
%% directory; a `dir` that holds no manifest is refused, and so are one
%% that names no directory and one that names a file. `--package-dir` is
%% not given with `--attach`, and `ern build` does not take it
package_dir_test() ->
    Chart = tmp(),
    write(Chart, "package.conf", manifest_of([{"epx", "0.2.1"}])),
    Empty = tmp(),
    Good = tmp(),
    write(Good, "package.conf", manifest_of([])),
    Outside = tmp(),
    write(Outside, "outside.ern", hello()),
    ?assertEqual(0, ern_err(["build", "--source-root", Outside, Outside ++ "/outside.ern"])),
    Jobs = [{"run", ["given.erc"]}, {"test", ["given.erc"]}, {"shell", ["none.erc"]}],
    in_directory(tmp(),
                 fun() ->
                     write(".", "given.ern", hello()),
                     ?assertEqual(0, ern_err(["build", "given.ern"])),
                     write(".", "package.conf", "{"),
                     write(".", "p", "a file\n"),
                     At = [Chart ++ "/package.conf: epx 0.2.1 is not under " ++ Chart
                           ++ "/lib; ern unpack puts it there"],
                     [?assertEqual(refused_lines(Job, At),
                                   said([Job, "--package-dir", Chart | Rest]))
                      || {Job, Rest} <- Jobs],
                     ?assertEqual(refused_lines("run", At),
                                  said(["run", "--package-dir", Chart, Outside ++ "/outside.erc"])),
                     [?assertEqual(refusal(Job,
                                           Empty ++ "/package.conf: no such file or directory"),
                                   said([Job, "--package-dir", Empty | Rest]))
                      || {Job, Rest} <- Jobs],
                     ?assertEqual(refusal("run", "nonexist: no such file or directory, which"
                                                 " --package-dir names"),
                                  said(["run", "--package-dir", "nonexist", "given.erc"])),
                     ?assertEqual(refusal("run", "p: not a directory, which --package-dir names"),
                                  said(["run", "--package-dir", "p", "given.erc"])),
                     ?assertEqual({0, <<"hello, world\n">>},
                                  said(["run", "--package-dir", Good, "given.erc"])),
                     {1, Attached} = said(["shell", "--package-dir", Good, "--attach", "peer"]),
                     ?assertMatch(<<"ern shell: --package-dir is not taken with --attach: the load"
                                    " path is the node's; ern shell --help describes the job\n",
                                    _/binary>>, Attached),
                     {1, Built} = said(["build", "--package-dir", "x", "given.ern"]),
                     ?assertMatch(<<"ern build: --package-dir is not an option of ern build; ern"
                                    " run, ern test and ern shell take it\n", _/binary>>, Built)
                 end).

%% report §11.9: a job given a path reads the manifest only where the path,
%% resolved, begins with the working directory's segments, an absolute path
%% under it among them; no job looks for a manifest in a directory above
%% the one it is started in; a job given no path reads it; and an attached
%% shell reads none, refused here as it is without `--config-dir`
package_given_path_test() ->
    Outside = tmp(),
    write(Outside, "outside.ern", hello()),
    in_directory(tmp(),
                 fun() ->
                     {ok, Cwd} = file:get_cwd(),
                     write(".", "given.ern", hello()),
                     write(".", "sub/sub.ern", hello()),
                     write(".", "package.conf", "{"),
                     Refused = refusal("build", "package.conf: is not JSON"),
                     ?assertEqual(Refused, said(["build", "given.ern"])),
                     ?assertEqual(Refused, said(["build", Cwd ++ "/given.ern"])),
                     ?assertEqual(Refused, said(["build", "--source-root", Outside,
                                                 "sub/../given.ern"])),
                     ?assertEqual({0, <<>>}, said(["build", "--source-root", Outside,
                                                   Outside ++ "/outside.ern"])),
                     ?assertEqual({0, <<>>},
                                  said(["build", "--source-root", Outside,
                                        "../" ++ filename:basename(Outside) ++ "/outside.ern"])),
                     in_directory("sub",
                                  fun() -> ?assertEqual({0, <<>>}, said(["build", "sub.ern"])) end),
                     ok = file:make_dir("node"),
                     ?assertEqual(refusal("run", "package.conf: is not JSON"),
                                  said(["run", "--config-dir", "node"])),
                     {1, Attached} = said(["shell", "--attach", "peer"]),
                     ?assertMatch(<<"ern shell: --attach needs --config-dir", _/binary>>, Attached)
                 end).

%% report §11.9, §11.2: under `ern run` and `ern test` the root package's
%% own `ebin` stands on the load path after the directories the options add
%% and before the named packages', so that its `.beam` is found before a
%% named package's of one name, and the host finds its `priv` by the root
%% package's directory's name up to its first `-`; one an option names
%% stands once, at the option's place. Written before the code, which left
%% it out
package_root_ebin_test_() ->
    {timeout, 60, fun() ->
                      Root = filename:join(tmp(), "rt_app-2.0"),
                      ok = filelib:ensure_path(Root),
                      in_directory(Root, fun package_root_ebin/0)
                  end}.

package_root_ebin() ->
    {ok, Cwd} = file:get_cwd(),
    In = fun(Path) -> filename:join(Cwd, Path) end,
    named_package(".", "rt_epx", "0.2.1", "epx"),
    compiled_erlang("lib/rt_epx/ebin", "ern_cli_root_native", "n/0", "n() -> 1."),
    compiled_erlang("ebin", "ern_cli_root_native", "n/0", "n() -> 42."),
    compiled_erlang("ebin", "ern_cli_root_priv", "p/0",
                    "p() -> list_to_binary(filename:basename(filename:dirname("
                    "code:priv_dir(rt_app))))."),
    write(".", "package.conf", manifest_of([{"rt_epx", "0.2.1"}])),
    Natives = "foreign fn native() : Int = \"ern_cli_root_native:n/0\"\n"
        "foreign fn privOf() : String = \"ern_cli_root_priv:p/0\"\n\n",
    write(".", "rt_main.ern",
          Natives ++ "export fn main() : Unit =\n"
                     "    Io.println(Int.toString(native()) <> \" \" <> privOf())\n"),
    write(".", "rt_checked.ern",
          Natives ++ "let found : Test.Case(Never) =\n"
                     "    Test.Case(name = \"found\", run = fn() = Test.equal(native(), 42))\n"),
    ?assertEqual({0, <<>>}, said(["build", "rt_main.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "rt_checked.ern"])),
    ?assertEqual({0, <<"42 rt_app-2.0\n">>}, said(["run", "rt_main.erc"])),
    ?assertEqual([Cwd, In("ebin"), In("lib/rt_epx/build"), In("lib/rt_epx/ebin")
                  | ern_tree:libraries()],
                 ern_build:directories(ern_build:load_path())),
    ?assertEqual({0, <<"found: passed\n1 case, 0 failed\n">>},
                 said(["test", "rt_checked.erc"])),
    ?assertEqual({0, <<"42 rt_app-2.0\n">>},
                 said(["run", "--load-path", "lib/rt_epx/ebin", "--load-path", "ebin",
                       "rt_main.erc"])),
    ?assertEqual([Cwd, In("lib/rt_epx/ebin"), In("ebin"), In("lib/rt_epx/build")
                  | ern_tree:libraries()],
                 ern_build:directories(ern_build:load_path())).

%% report §11.2, §11.9: a named package finds its `priv` by its name where
%% a directory before its `ebin` on the load path has that name too: the
%% program's own, `pnapp` and `pnapp-demo`, and one that `--load-path`
%% gives, `flat/pnflat`, neither named `ebin`, which give the name up.
%% Regression tests: the host took the first directory of a name for the
%% application's
package_priv_beside_its_name_test_() ->
    {timeout, 60, fun package_priv_beside_its_name/0}.

package_priv_beside_its_name() ->
    Flat = filename:join(tmp(), "flat/pnflat"),
    ok = filelib:ensure_path(Flat),
    Asked = fun() ->
                {0, <<>>} = said(["build", "priv_main.ern"]),
                said(["run", "--load-path", Flat, "priv_main.erc"])
            end,
    Found = {0, <<"lib/pnapp/priv lib/pnflat/priv\n">>},
    ?assertEqual([{"pnapp", Found}, {"pnapp-demo", Found}],
                 [{Directory,
                   in_directory(program_of_packages(Directory, ["pnapp", "pnflat"]), Asked)}
                  || Directory <- ["pnapp", "pnapp-demo"]]).

%% report §11.9, §11.2: where the root package's directory has the name of
%% a named package that has an `ebin`, the application of that name is the
%% named package's, and the root package's own `ebin` holds none, while a
%% `.beam` there is still found before the named package's; the program's
%% root is `build`, so that the root package's `ebin` alone has the name. A
%% regression test: the application was the root package's
package_priv_beside_the_root_ebin_test_() ->
    {timeout, 60, fun package_priv_beside_the_root_ebin/0}.

package_priv_beside_the_root_ebin() ->
    in_directory(program_of_packages("prapp", ["prapp"]),
                 fun() ->
                     compiled_erlang("lib/prapp/ebin", "ern_cli_root_first", "n/0", "n() -> 1."),
                     compiled_erlang("ebin", "ern_cli_root_first", "n/0", "n() -> 42."),
                     write(".", "first_main.ern",
                           "foreign fn native() : Int = \"ern_cli_root_first:n/0\"\n\n"
                           "export fn main() : Unit =\n"
                           "    Io.println(Int.toString(native()))\n"),
                     [?assertEqual({0, <<>>}, said(["build", "--build-root", "build", Source]))
                      || Source <- ["priv_main.ern", "first_main.ern"]],
                     ?assertEqual({0, <<"lib/prapp/priv\n">>},
                                  said(["run", "build/priv_main.erc"])),
                     ?assertEqual({0, <<"42\n">>}, said(["run", "build/first_main.erc"]))
                 end).

%% A root package in a fresh directory named Directory, which it answers,
%% with the named packages Names, and `priv_main.ern`, which prints where a
%% module in the `ebin` of each finds its `priv`, from the root package's
%% directory.
program_of_packages(Directory, Names) ->
    Root = filename:join(tmp(), Directory),
    [begin
         Package = named_package(Root, Name, "1.0.0", Name),
         compiled_erlang(filename:join(Package, "ebin"), "ern_cli_priv_of_" ++ Name, "dir/0",
                         ["dir() ->\n"
                          "    {ok, Root} = file:get_cwd(),\n"
                          "    Priv = code:priv_dir(", Name, "),\n"
                          "    list_to_binary(string:replace(Priv, Root ++ \"/\", \"\"))."])
     end || Name <- Names],
    write(Root, "package.conf", manifest_of([{Name, "1.0.0"} || Name <- Names])),
    write(Root, "priv_main.ern",
          [[["foreign fn ", Name, "() : String = \"ern_cli_priv_of_", Name, ":dir/0\"\n"]
            || Name <- Names],
           "\nexport fn main() : Unit =\n    Io.println(",
           lists:join(" <> \" \" <> ", [[Name, "()"] || Name <- Names]), ")\n"]),
    Root.

%% report §11.9, §11.2, §11.5: `ern run`, `ern test` and `ern shell` refuse
%% an application that an option and a named package both hold, naming both
%% as §11.5 writes a path, before anything runs or the shell starts: one
%% under `--libs-dir`, its directory named with a version among them, and
%% one of a `--load-path` directory named `ebin`, by its absolute form, so
%% that `ebin` and `.` as written from where it stands are such too. Of
%% several, the first by the options' order is named, and within a
%% `--libs-dir` by its directories', whatever the manifest's order. Written
%% before the code, which ran the option's application and said nothing
package_application_held_twice_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_application_held_twice/0) end}.

package_application_held_twice() ->
    program_beside_applications(["ht_leaf", "ht_epx"],
                                ["erl/ht_epx", "old/ht_epx-0.6.0", "both/ht_epx", "both/ht_leaf"]),
    Under = fun(Dir, Name) -> held_twice([Dir, ", under --libs-dir,"], "lib/" ++ Name, Name) end,
    Named = fun(Dir, Package) ->
                held_twice([Dir, ", which --load-path names,"], Package, "ht_epx")
            end,
    [?assertEqual({Job, Words, refusal(Job, Line)},
                  {Job, Words, said([Job | Words] ++ ["ht_main.erc"])})
     || {Jobs, Words, Line} <-
            [{["run", "test", "shell"], ["--libs-dir", "erl"], Under("erl/ht_epx", "ht_epx")},
             {["run", "test"], ["--libs-dir", "old"], Under("old/ht_epx-0.6.0", "ht_epx")},
             {["run"], ["--load-path", "erl/ht_epx/ebin"],
              Named("erl/ht_epx/ebin", "lib/ht_epx")},
             {["run"], ["--libs-dir", "both"], Under("both/ht_epx", "ht_epx")},
             {["run"], ["--load-path", "both/ht_leaf/ebin", "--libs-dir", "erl"],
              held_twice("both/ht_leaf/ebin, which --load-path names,", "lib/ht_leaf",
                         "ht_leaf")},
             {["run"], ["--libs-dir", "erl", "--load-path", "both/ht_leaf/ebin"],
              Under("erl/ht_epx", "ht_epx")}],
        Job <- Jobs],
    {ok, Root} = file:get_cwd(),
    [in_directory(Directory,
                  fun() ->
                      ?assertEqual(refusal("run", Named(Given, Root ++ "/lib/ht_epx")),
                                   said(["run", "--package-dir", Root, "--load-path", Given,
                                         Root ++ "/ht_main.erc"]))
                  end)
     || {Directory, Given} <- [{"erl/ht_epx", "ebin"}, {"erl/ht_epx/ebin", "."}]].

%% report §11.9, §11.2: what is no application held twice is not refused: a
%% package that has no `ebin`, beside an option's directory of its name; a
%% `--load-path` directory of the package's name that is not named `ebin`;
%% two options' directories of one application, which no named package
%% holds; the root package's own `ebin`, named by an option, where its
%% directory has the package's name, whose application is the package's; and
%% `ern build` and `ern doc`, on whose load path no package's `ebin`
%% stands. The package's own `ebin` that an option names too is run by
%% package_load_path_test_/0 and package_root_ebin_test_/0
package_application_held_once_test_() ->
    {timeout, 60, fun() ->
                      Root = filename:join(tmp(), "ho_epx-demo"),
                      ok = filelib:ensure_path(Root),
                      in_directory(Root, fun package_application_held_once/0)
                  end}.

package_application_held_once() ->
    program_beside_applications(["ho_epx", "ho_leaf"],
                                ["erl/ho_leaf", "one/ho_other", "two/ho_other-2", "two/ho_epx"]),
    ok = file:del_dir("lib/ho_leaf/ebin"),
    ok = filelib:ensure_path("ebin"),
    ?assertEqual({0, <<"hello, world\n">>},
                 said(["run", "--libs-dir", "erl", "--load-path", "two/ho_epx",
                       "--load-path", "one/ho_other/ebin", "--load-path", "two/ho_other-2/ebin",
                       "--load-path", "ebin", "ho_main.erc"])),
    ?assertEqual({0, <<>>}, said(["build", "--load-path", "two/ho_epx/ebin", "ho_main.ern"])),
    ?assertMatch({0, _}, said(["doc", "--load-path", "two/ho_epx/ebin", "ho_main.ern"])).

%% report §11.9: an application that an option and a named package both
%% hold is refused after the root package's refusals, those of the file's
%% name, its kind and its place, and those of the applications under a
%% `--libs-dir`, and before those of the program the file holds: a form
%% another build of `ern` wrote, of this format and of another, and a module
%% the load path lacks. The applications under a `--libs-dir` are refused
%% before a form of another format too, a regression test: such a form was
%% refused first
package_application_refused_in_order_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_application_refused_in_order/0) end}.

package_application_refused_in_order() ->
    program_beside_applications(["hr_epx"],
                                ["erl/hr_epx", "two/hr_epx", "two/app-1.0", "two/app-2.0"]),
    write(".", "util.ern", "export fn one() : Int =\n    1\n"),
    write(".", "lacking.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Util.one()))\n"),
    [?assertEqual({0, <<>>}, said(["build", Source])) || Source <- ["util.ern", "lacking.ern"]],
    ok = file:delete("util.erc"),
    {ok, Beam} = file:read_file("hr_main.erc"),
    [ok = file:write_file(File, ern_helpers:forge(Beam, Forged))
     || {File, Forged} <- [{"another/hr_main.erc", fun(Chunk) -> Chunk#{compiler => <<"0+0">>} end},
                           {"format/hr_main.erc", fun(Chunk) -> Chunk#{format => 0} end}],
        ok <- [filelib:ensure_dir(File)]],
    write(".", "moved/other.erc", Beam),
    write(".", "text.erc", "no module\n"),
    HeldTwice = held_twice("erl/hr_epx, under --libs-dir,", "lib/hr_epx", "hr_epx"),
    TwoApps = "two holds more than one directory of the application app, app-1.0 and app-2.0,"
        " which --libs-dir names",
    Refused = fun(Cases) ->
                  [?assertEqual({Libs, File, refusal("run", Line)},
                                {Libs, File, said(["run", "--libs-dir", Libs, File])})
                   || {Libs, File, Line} <- Cases]
              end,
    Refused([{"erl", "absent.erc", "absent.erc: no such file or directory"},
             {"erl", "hr_main.ern", "hr_main.ern does not end in .erc; build it first: ern build"
                                    " hr_main.ern"},
             {"erl", "text.erc", "text.erc is not a compiled module"},
             {"erl", "moved/other.erc", "moved/other.erc is not at the path of its namespace"
                                        " HrMain"},
             {"two", "hr_main.erc", TwoApps},
             {"two", "format/hr_main.erc", TwoApps},
             {"erl", "another/hr_main.erc", HeldTwice},
             {"erl", "format/hr_main.erc", HeldTwice},
             {"erl", "lacking.erc", HeldTwice}]),
    write(".", "package.conf", "{"),
    Refused([{"erl", "hr_main.erc", "package.conf: is not JSON"}]).

%% In the working directory, a root package with the named packages Names,
%% each with an `ebin`, the program `<first word of Names>_main.ern`
%% compiled, and an empty `ebin` in each of the directories Applications.
program_beside_applications(Names, Applications) ->
    [named_package(".", Name, "1.0.0", Name) || Name <- Names],
    write(".", "package.conf", manifest_of([{Name, "1.0.0"} || Name <- Names])),
    Main = hd(string:split(hd(Names), "_")) ++ "_main.ern",
    write(".", Main, hello()),
    ?assertEqual({0, <<>>}, said(["build", Main])),
    [ok = filelib:ensure_path(filename:join(Application, "ebin")) || Application <- Applications],
    ok.

%% The refusal of the application Name that the option's directory, as
%% Given says it, and the named package at Package both hold.
held_twice(Given, Package, Name) ->
    [Given, " and the named package ", Package, " both hold the application ", Name,
     ", and the host loads one"].

%% report §11.9, §11.1, §11.2, Appendix E.28: the build of each named
%% package stands on the load path in the manifest's order, after the
%% directories the options add and before the toolchain's libraries, under
%% `ern build`, `ern doc`, `ern run` and `ern test`, and its `ebin` beside it
%% under `ern run` and `ern test` alone, where a `foreign fn` finds its
%% module; a build or an `ebin` that is not there adds nothing, and a
%% directory an option names too stands once, at the option's place. The
%% shell's and a bare node's load path are the same function's, and not
%% covered here
package_load_path_test_() ->
    {timeout, 60, fun package_load_path/0}.

package_load_path() ->
    in_directory(tmp(), fun package_load_path_in/0).

package_load_path_in() ->
    {ok, Cwd} = file:get_cwd(),
    In = fun(Path) -> filename:join(Cwd, Path) end,
    named_package(".", "lp_epx", "0.2.1", "epx"),
    compiled_erlang("lib/lp_epx/ebin", "ern_cli_package_native", "n/0", "n() -> 42."),
    named_package(".", "lp_leaf", "1.3.0", "leaf"),
    ok = file:del_dir("lib/lp_leaf/ebin"),
    whole_package("lp_none", "1.0.0", []),
    write(".", "package.conf", manifest_of([{"lp_epx", "0.2.1"}, {"lp_leaf", "1.3.0"},
                                            {"lp_none", "1.0.0"}])),
    write(".", "lp_main.ern",
          "foreign fn native() : Int = \"ern_cli_package_native:n/0\"\n\n"
          "export fn main() : Unit =\n"
          "    Io.println(LpEpx.hello() <> LpLeaf.hello() <> Int.toString(native()))\n"),
    write(".", "lp_checked.ern",
          "let found : Test.Case(Never) =\n"
          "    Test.Case(name = \"found\", run = fn() = Test.equal(LpLeaf.hello(), \"leaf\"))\n"),
    ?assertEqual({0, <<>>}, said(["build", "lp_main.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "lp_checked.ern"])),
    Libraries = ern_tree:libraries(),
    ?assertEqual({0, <<"epxleaf42\n">>}, said(["run", "lp_main.erc"])),
    ?assertEqual([Cwd, In("lib/lp_epx/build"), In("lib/lp_epx/ebin"), In("lib/lp_leaf/build"),
                  In("lib/lp_none/build") | Libraries],
                 ern_build:directories(ern_build:load_path())),
    ?assertEqual({0, <<"found: passed\n1 case, 0 failed\n">>},
                 said(["test", "lp_checked.erc"])),
    {0, Page} = said(["doc", "lp_main.ern"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module LpMain\n">>)),
    ?assertEqual({0, <<"epxleaf42\n">>},
                 said(["run", "--load-path", "lib/lp_leaf/build", "lp_main.erc"])),
    ?assertEqual([Cwd, In("lib/lp_leaf/build"), In("lib/lp_epx/build"), In("lib/lp_epx/ebin"),
                  In("lib/lp_none/build") | Libraries],
                 ern_build:directories(ern_build:load_path())),
    ?assertEqual({0, <<"epxleaf42\n">>}, said(["run", "--libs-dir", "lib", "lp_main.erc"])),
    ?assertEqual([Cwd, In("lib/lp_epx/ebin"), In("lib/lp_epx/build"), In("lib/lp_leaf/build"),
                  In("lib/lp_none/build") | Libraries],
                 ern_build:directories(ern_build:load_path())),
    %% the builds alone, where the job runs no code
    Packages = ern_package:packages(ern_package:read(".", working_directory, "doc", [])),
    ?assertEqual([In("lib/lp_epx/build"), In("lib/lp_leaf/build"), In("lib/lp_none/build")
                  | Libraries],
                 ern_build:directories(ern_build:load_path([{named_package, Package}
                                                            || Package <- Packages]))).

%% report §11.9, §11.1, §11.2, §11.4: `--verbose` of `ern build` and of
%% `ern doc` over a source, after the build root, and of `ern run` and `ern
%% test`, before anything else, names the manifest read and each named package put on the load
%% path, with the version its `VERSION` holds, or `no version` where it is
%% not of its form or not there, and, where `lib/<name>` is a link, its
%% target taken from `lib` and written as §11.5 writes a path, absolute
%% outside the working directory
package_verbose_test_() ->
    {timeout, 60, fun package_verbose/0}.

package_verbose() ->
    Elsewhere = tmp(),
    named_package(Elsewhere, "vb_mid", "1.0.0", "mid"),
    in_directory(tmp(), fun() -> package_verbose_in(Elsewhere) end).

package_verbose_in(Elsewhere) ->
    named_package(".", "vb_epx", "0.2.1", "epx"),
    named_package(".", "vb_leaf", "1.3.0", "leaf"),
    ok = file:make_symlink(filename:join(Elsewhere, "lib/vb_mid"), "lib/vb_mid"),
    named_package("rel", "vb_rel", "2.0.0", "rel"),
    ok = file:make_symlink("../rel/lib/vb_rel", "lib/vb_rel"),
    write(".", "package.conf", manifest_of([{"vb_epx", "0.2.1"}, {"vb_leaf", "1.3.0"},
                                            {"vb_mid", "1.0.0"}, {"vb_rel", "2.0.0"}])),
    write(".", "vb_main.ern", "export fn main() : Unit =\n    Io.println(VbEpx.hello())\n"),
    Built = lines(["source root .", "build root .", "manifest package.conf",
                   "package vb_epx 0.2.1", "package vb_leaf 1.3.0",
                   "package vb_mid 1.0.0 at " ++ Elsewhere ++ "/lib/vb_mid",
                   "package vb_rel 2.0.0 at rel/lib/vb_rel"]),
    Prefixed = fun(Prefix, {0, Output}) ->
                   ?assertEqual(unicode:characters_to_binary(Prefix),
                                binary:part(Output, 0, min(byte_size(Output), length(Prefix))))
               end,
    Prefixed(Built, said(["build", "--verbose", "vb_main.ern"])),
    %% the other jobs read no rule
    write(".", "lib/vb_leaf/VERSION", "1.3\n"),
    ok = file:delete("rel/lib/vb_rel/VERSION"),
    Said = lines(["manifest package.conf", "package vb_epx 0.2.1", "package vb_leaf no version",
                  "package vb_mid 1.0.0 at " ++ Elsewhere ++ "/lib/vb_mid",
                  "package vb_rel no version at rel/lib/vb_rel"]),
    Prefixed(Said, said(["run", "--verbose", "vb_main.erc"])),
    Prefixed(Said, said(["test", "--verbose", "vb_main.erc"])),
    Prefixed(lines(["source root .", "build root ."]) ++ Said,
             said(["doc", "--verbose", "vb_main.ern"])).

%% report §11.9, §11.1, §11.5: `--verbose` writes a link's target that is
%% not UTF-8 with each byte past ASCII as `\xHH`, and then as a path is
%% written, its `.` and `..` resolved. A regression test, written after the
%% code; not covered: a target that holds a control character
package_verbose_target_not_utf8_test() ->
    in_directory(tmp(), fun package_verbose_target_not_utf8/0).

package_verbose_target_not_utf8() ->
    ok = file:make_dir(<<"b", 16#FF>>),
    ok = file:make_dir(<<"b", 16#FF, "/vb_bytes">>),
    ok = file:write_file(<<"b", 16#FF, "/vb_bytes/package.conf">>, manifest_of([])),
    ok = file:write_file(<<"b", 16#FF, "/vb_bytes/VERSION">>, "1.0.0\n"),
    ok = file:make_dir("lib"),
    ok = file:make_symlink(<<"../b", 16#FF, "/vb_bytes">>, <<"lib/vb_bytes">>),
    write(".", "package.conf", manifest_of([{"vb_bytes", "1.0.0"}])),
    write(".", "vb_bytes_main.ern", "export fn main() : Unit =\n    Io.println(\"b\")\n"),
    {0, Said} = said(["build", "--verbose", "vb_bytes_main.ern"]),
    ?assertNotEqual(nomatch,
                    binary:match(Said, <<"\npackage vb_bytes 1.0.0 at b\\xFF/vb_bytes\n">>)).

%% report §11.9, §11.1, §11.4, §11.6, §11.2: in directory mode a directory
%% named `lib` that stands beside a `package.conf` is passed over by every
%% job that walks a directory: `ern build` compiles nothing under it and its
%% sweep removes nothing there, `ern doc` documents nothing under it and
%% removes no document there, `ern format` lays out nothing there, and `ern
%% test` runs no test there; a `lib` that stands beside no manifest is
%% walked. Not covered: a node's start, which reads every module of its load
%% path by the same walk
package_lib_passed_over_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_lib_passed_over/0) end}.

package_lib_passed_over() ->
    write(".", "top.ern", "export fn main() : Unit =\n    Io.println(\"top\")\n"),
    write(".", "lib/old.ern", "export fn one() : Int =\n    1\n"),
    write(".", "lib/checked.ern",
          "let counted : Test.Case(Never) =\n"
          "    Test.Case(name = \"counted\", run = fn() = Test.equal(1, 1))\n"),
    ?assertEqual({0, <<>>}, said(["build", "."])),
    ?assertEqual({0, <<>>}, said(["doc", "."])),
    ?assert(filelib:is_regular("lib/old.erc")),
    ?assert(filelib:is_regular("lib/old.md")),
    ok = file:delete("lib/old.ern"),
    write(".", "lib/broken.ern", "fn (\n"),
    write(".", "lib/loose.ern", "fn f(x) = x+1\n"),
    write(".", "sub/lib/inner.ern", "export fn two() : Int =\n    2\n"),
    write(".", "package.conf", manifest_of([])),
    ?assertEqual({0, <<>>}, said(["build", "."])),
    ?assert(filelib:is_regular("lib/old.erc")),
    ?assertNot(filelib:is_file("lib/broken.erc")),
    ?assert(filelib:is_regular("sub/lib/inner.erc")),
    ?assertEqual({0, <<>>}, said(["doc", "."])),
    ?assert(filelib:is_regular("lib/old.md")),
    ?assert(filelib:is_regular("sub/lib/inner.md")),
    ?assertEqual({0, <<>>}, said(["format", "--check", "."])),
    {0, Tested} = said(["test", "."]),
    ?assertEqual(nomatch, binary:match(Tested, <<"counted">>)).

%% Under the directory Dir, which names no manifest, the module Name, a file
%% of Dir's own, `name.ern` or `name/inner.ern`, compiled there from Text,
%% and its `.erc` copied to Destination: a module at a namespace that stands
%% elsewhere too.
compiled_elsewhere(Dir, Relative, Text, Destination) ->
    write(Dir, Relative, Text),
    in_directory(Dir, fun() -> ?assertEqual(0, ern_err(["build", Relative])) end),
    Compiled = filename:rootname(Relative) ++ ".erc",
    ok = filelib:ensure_dir(Destination),
    {ok, _} = file:copy(filename:join(Dir, Compiled), Destination),
    ok.

%% report §11.9, §4.2, §11.1, §11.2: a named package's namespace, and every
%% namespace under it, is found under that package's build, by `ern build`,
%% `ern doc`, `ern run` and `ern test`, where no other root holds a module
%% at it (package_namespace_found_elsewhere/0); and the package's build
%% provides no other namespace, a module at another's path in it being no
%% module
package_namespace_lookup_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_lookup/0) end}.

package_namespace_lookup() ->
    Elsewhere = tmp(),
    write(".", "lib/nl_leaf/src/nl_leaf/inner.ern", "export fn word() : String =\n    \"inner\"\n"),
    named_package(".", "nl_leaf", "1.0.0", "package"),
    compiled_elsewhere(Elsewhere, "nl_other.ern", "export fn word() : String =\n    \"other\"\n",
                       "lib/nl_leaf/build/nl_other.erc"),
    write(".", "package.conf", manifest_of([{"nl_leaf", "1.0.0"}])),
    write(".", "nl_main.ern",
          "export fn main() : Unit =\n    Io.println(NlLeaf.hello() <> NlLeaf.Inner.word())\n"),
    write(".", "nl_checked.ern",
          "let found : Test.Case(Never) =\n"
          "    Test.Case(name = \"found\",\n"
          "              run = fn() = Test.equal(NlLeaf.hello(), \"package\"))\n"),
    write(".", "nl_other_user.ern", "export fn main() : Unit =\n    Io.println(NlOther.word())\n"),
    ?assertEqual({0, <<>>}, said(["build", "nl_main.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "nl_checked.ern"])),
    ?assertEqual({0, <<"packageinner\n">>}, said(["run", "nl_main.erc"])),
    {0, Read} = said(["run", "--verbose", "nl_main.erc"]),
    ?assertNotEqual(nomatch, binary:match(Read, <<"read NlLeaf from lib/nl_leaf/build/nl_leaf.erc\n"
                                                  "read NlLeaf.Inner from"
                                                  " lib/nl_leaf/build/nl_leaf/inner.erc\n">>)),
    ?assertEqual({0, <<"found: passed\n1 case, 0 failed\n">>}, said(["test", "nl_checked.erc"])),
    {0, Page} = said(["doc", "nl_main.ern"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module NlMain\n">>)),
    {1, Unfound} = said(["build", "nl_other_user.ern"]),
    ?assertMatch({_, _}, binary:match(Unfound, <<"NlOther">>)),
    ?assertNot(filelib:is_file("nl_other_user.erc")).

%% report §11.9, §11.1, §11.2: a compiled module at a named package's
%% namespace, or under it, under a root of the load path other than that
%% package's build, is refused where a job looks for it, in the words of the
%% build's refusal at the file found, though the package's build holds the
%% module too: by `ern build` and `ern doc` of a module that uses it, which
%% fail that file alone, and by `ern run`, `ern test` and `ern shell` given
%% a file, before anything runs; under the root of the module built or run,
%% which is the build root too, and under a `--load-path` root. Each source
%% it was compiled from stands where it records it, so that it is not stale
%% (package_namespace_stale_passed_over/0).
%%
%% report §11.9, §11.5: where a `--load-path` alone puts the root there,
%% the refusal first names leaving that option out, the root written as
%% §11.5 writes a path; where the build root or the module's root is that
%% directory too, it does not
package_namespace_found_elsewhere_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_found_elsewhere/0) end}.

package_namespace_found_elsewhere() ->
    write(".", "lib/nf_leaf/src/nf_leaf/inner.ern", "export fn word() : String =\n    \"inner\"\n"),
    named_package(".", "nf_leaf", "1.0.0", "package"),
    write(".", "package.conf", manifest_of([{"nf_leaf", "1.0.0"}])),
    Both = "NfLeaf.hello() <> NfLeaf.Inner.word()",
    write(".", "nf_main.ern", ["export fn main() : Unit =\n    Io.println(", Both, ")\n"]),
    write(".", "nf_checked.ern",
          ["let found : Test.Case(Never) =\n"
           "    Test.Case(name = \"found\", run = fn() = Test.equal(", Both,
           ", \"packageinner\"))\n"]),
    ?assertEqual({0, <<>>}, said(["build", "nf_main.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "nf_checked.ern"])),
    Elsewhere = tmp(),
    Decoy = "export fn hello() : String =\n    \"decoy\"\n",
    compiled_elsewhere(Elsewhere, "nf_leaf.ern", Decoy, "nf_leaf.erc"),
    write(".", "nf_leaf.ern", Decoy),
    Inner = "export fn word() : String =\n    \"decoy\"\n",
    compiled_elsewhere(Elsewhere, "nf_leaf/inner.ern", Inner, "decoy/nf_leaf/inner.erc"),
    write(".", "decoy/nf_leaf/inner.ern", Inner),
    Jobs = [{"build", "nf_main.ern"}, {"doc", "nf_main.ern"}, {"run", "nf_main.erc"},
            {"test", "nf_checked.erc"}, {"shell", "nf_main.erc"}],
    [?assertEqual(refusal(Job, "nf_leaf.erc: NfLeaf is the package nf_leaf's, which package.conf"
                               " names; give nf_leaf another name"),
                  said([Job | Words]))
     || {Job, Given} <- Jobs,
        Words <- [[Given] | [["--load-path", ".", Given] || lists:member(Job, ["build", "run"])]]],
    ok = file:delete("nf_leaf.erc"),
    [?assertEqual(refusal(Job, "decoy/nf_leaf/inner.erc: NfLeaf.Inner is the package nf_leaf's,"
                               " which package.conf names; leave out --load-path decoy, or give"
                               " nf_leaf another name"),
                  said([Job, "--load-path", "decoy", Given]))
     || {Job, Given} <- Jobs].

%% report §11.9, §11.2: a program built with a module of its own, run once a
%% manifest names a package at that module's namespace, is refused at the
%% module beside it, where the package's build holds no such module and
%% where it holds one of the same interface. A regression test, of the
%% run the log's *A Compiled Module at a Named Package's Namespace Is
%% Refused* names: the first said `no module PlBig, which PlMain uses, on
%% the load path`, and the second ran the package's module
package_namespace_named_later_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_named_later/0) end}.

package_namespace_named_later() ->
    write(".", "pl_big.ern", "export fn one() : Int =\n    100\n"),
    write(".", "pl_main.ern", "export fn main() : Unit =\n    Io.println(Io.show(PlBig.one()))\n"),
    ?assertEqual({0, <<>>}, said(["build", "pl_big.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "pl_main.ern"])),
    ?assertEqual({0, <<"100\n">>}, said(["run", "pl_main.erc"])),
    write(".", "lib/pl_big/package.conf", manifest_of([])),
    write(".", "lib/pl_big/VERSION", "1.0.0\n"),
    write(".", "package.conf", manifest_of([{"pl_big", "1.0.0"}])),
    Refused = refusal("run", "pl_big.erc: PlBig is the package pl_big's, which package.conf names;"
                             " give pl_big another name"),
    ?assertEqual(Refused, said(["run", "pl_main.erc"])),
    write(".", "lib/pl_big/src/pl_big.ern", "export fn one() : Int =\n    1\n"),
    in_directory("lib/pl_big",
                 fun() -> ?assertEqual(0, ern_err(["build", "--build-root", "build", "src"])) end),
    ?assertEqual(Refused, said(["run", "pl_main.erc"])).

%% report §11.9, §11.1, §11.2, §11.5: a build refuses a compiled module at
%% a named package's namespace under a root other than that package's
%% build while its source is there, and removes one that is stale, given
%% one file or a directory, saying so once, and finds the module in the
%% roots after it: a program built with a module of its own, refused once
%% a manifest names a package at that module's namespace, builds again
%% once the module's source is renamed. Where no root after it holds the
%% module, the file is removed all the same and the module is found
%% nowhere. A run with no build since refuses the stale file. A regression
%% test: the build refused the stale file as the package's at every run,
%% until it was removed by hand
package_namespace_stale_removed_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_stale_removed/0) end}.

package_namespace_stale_removed() ->
    write(".", "src/ps_main.ern", "export fn main() : Unit =\n    Io.println(PsBig.hello())\n"),
    write(".", "src/my_big.ern", "export fn hello() : String =\n    \"own\"\n"),
    write(".", "lib/ps_big/package.conf", manifest_of([])),
    write(".", "lib/ps_big/VERSION", "1.0.0\n"),
    %% build/ps_big.erc compiled from src/ps_big.ern before the manifest
    %% named the package, the source kept or renamed
    Compiled = fun(IsKept) ->
                   write(".", "package.conf", manifest_of([])),
                   write(".", "src/ps_big.ern", "export fn hello() : String =\n    \"own\"\n"),
                   ?assertEqual({0, <<>>}, said(["build", "src"])),
                   ok = case IsKept of
                            true -> ok;
                            false -> file:delete("src/ps_big.ern")
                        end,
                   write(".", "package.conf", manifest_of([{"ps_big", "1.0.0"}]))
               end,
    Removed = <<"removed build/ps_big.erc\n">>,
    Compiled(false),
    {1, Nowhere} = said(["build", "src"]),
    ?assertMatch({0, _}, binary:match(Nowhere, <<Removed/binary, "src/ps_main.ern:2:16:"
                                                 " [unknown-module] no module PsBig under the"
                                                 " source root or on the load path\n">>)),
    ?assertNot(filelib:is_file("build/ps_big.erc")),
    named_package(".", "ps_big", "1.0.0", "package"),
    Compiled(true),
    Package = fun(File) -> File ++ ": PsBig is the package ps_big's, which package.conf names;"
                               " give ps_big another name"
              end,
    ?assertEqual(refused_lines("build", [Package("src/ps_big.ern"), Package("build/ps_big.erc")]),
                 said(["build", "src"])),
    ok = file:delete("src/ps_big.ern"),
    ?assertEqual(refusal("run", Package("build/ps_big.erc")), said(["run", "build/ps_main.erc"])),
    ?assertEqual({0, Removed}, said(["build", "src/ps_main.ern"])),
    ?assertNot(filelib:is_file("build/ps_big.erc")),
    ?assertEqual({0, <<"package\n">>}, said(["run", "build/ps_main.erc"])),
    Compiled(false),
    ?assertEqual({0, Removed}, said(["build", "src"])),
    ?assertNot(filelib:is_file("build/ps_big.erc")),
    ?assertEqual({0, <<"package\n">>}, said(["run", "build/ps_main.erc"])).

%% report §11.9, §11.1: a module outside the named packages, its source
%% under no named package's `src`, at a named package's namespace or under
%% it, is refused by `ern build` and `ern doc`, which fail that file alone,
%% as a module that does not compile fails, the refusal naming the part of
%% the path to rename, a directory or a file, as a taken segment's does: a
%% module that uses the namespace is compiled against the package's build
package_namespace_refused_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_refused/0) end}.

package_namespace_refused() ->
    named_package(".", "nr_leaf", "1.0.0", "package"),
    write(".", "package.conf", manifest_of([{"nr_leaf", "1.0.0"}])),
    write(".", "src/nr_leaf.ern", "export fn hello() : String =\n    \"source\"\n"),
    write(".", "src/nr_leaf/util.ern", "export fn one() : Int =\n    1\n"),
    write(".", "src/nr_main.ern", "export fn main() : Unit =\n    Io.println(NrLeaf.hello())\n"),
    %% in the order the build walks the tree, a directory before the file
    %% of its name
    Refused = fun(Job) ->
                  refused_lines(Job, ["src/nr_leaf/util.ern: NrLeaf.Util is the package"
                                      " nr_leaf's, which package.conf names; give nr_leaf"
                                      " another name",
                                      "src/nr_leaf.ern: NrLeaf is the package nr_leaf's, which"
                                      " package.conf names; give nr_leaf another name"])
              end,
    Tree = ["--source-root", "src", "--build-root", "build", "src"],
    ?assertEqual(Refused("build"), said(["build" | Tree])),
    ?assert(filelib:is_regular("build/nr_main.erc")),
    ?assertNot(filelib:is_file("build/nr_leaf.erc")),
    ?assertNot(filelib:is_file("build/nr_leaf/util.erc")),
    ?assertEqual({0, <<"package\n">>}, said(["run", "build/nr_main.erc"])),
    ?assertEqual(Refused("doc"), said(["doc" | Tree])),
    ?assertNot(filelib:is_file("build/nr_leaf.md")),
    [?assertEqual(refusal(Job, "src/nr_leaf.ern: NrLeaf is the package nr_leaf's, which"
                               " package.conf names; give nr_leaf another name"),
                  said([Job, "--source-root", "src", "src/nr_leaf.ern"]))
     || Job <- ["build", "doc"]].

%% report §11.9, §11.2: `ern run`, `ern test`, and `ern shell` given a file,
%% refuse a file given at a named package's namespace or under it, outside
%% that package's build, before anything runs, in the words of a module
%% found there, and `ern run` runs one given in it
package_namespace_given_file_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_namespace_given_file/0) end}.

package_namespace_given_file() ->
    write(".", "lib/ng_epx/src/ng_epx/tool.ern",
          "export fn main() : Unit =\n    Io.println(NgEpx.hello())\n"),
    named_package(".", "ng_epx", "0.2.1", "epx"),
    write(".", "package.conf", manifest_of([{"ng_epx", "0.2.1"}])),
    ok = filelib:ensure_path("build/ng_epx"),
    {ok, _} = file:copy("lib/ng_epx/build/ng_epx.erc", "build/ng_epx.erc"),
    {ok, _} = file:copy("lib/ng_epx/build/ng_epx/tool.erc", "build/ng_epx/tool.erc"),
    ?assertEqual({0, <<"epx\n">>}, said(["run", "lib/ng_epx/build/ng_epx/tool.erc"])),
    [?assertEqual(refusal(Job, "build/ng_epx/tool.erc: NgEpx.Tool is the package ng_epx's,"
                               " which package.conf names; give ng_epx another name"),
                  said([Job, "build/ng_epx/tool.erc"]))
     || Job <- ["run", "test", "shell"]],
    [?assertEqual(refusal(Job, "build/ng_epx.erc: NgEpx is the package ng_epx's, which"
                               " package.conf names; give ng_epx another name"),
                  said([Job, "build/ng_epx.erc"]))
     || Job <- ["run", "test", "shell"]].

%% report §11.9, §11.2: `ern run`, `ern test`, and `ern shell` given a file,
%% refuse a compiled module given in a named package's build at another
%% namespace than the package's, at the build's top and below it, before
%% anything runs; the shell itself is not started
package_build_other_namespace_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_other_namespace/0) end}.

package_build_other_namespace() ->
    named_package(".", "po_epx", "0.2.1", "epx"),
    write(".", "package.conf", manifest_of([{"po_epx", "0.2.1"}])),
    Elsewhere = tmp(),
    Main = "export fn main() : Unit =\n    Io.println(\"stray\")\n",
    compiled_elsewhere(Elsewhere, "po_tool.ern", Main, "lib/po_epx/build/po_tool.erc"),
    compiled_elsewhere(Elsewhere, "po_deep/tool.ern", Main, "lib/po_epx/build/po_deep/tool.erc"),
    [?assertEqual(refusal(Job, File ++ " holds " ++ Name ++ ", and the package po_epx provides"
                               " PoEpx and what stands under it"),
                  said([Job, File]))
     || Job <- ["run", "test", "shell"],
        {File, Name} <- [{"lib/po_epx/build/po_tool.erc", "PoTool"},
                         {"lib/po_epx/build/po_deep/tool.erc", "PoDeep.Tool"}]].

%% report §11.9, §11.2: `ern test` of a directory that holds a compiled
%% module at a named package's namespace, outside that package's build,
%% ends on that file's refusal, as a module that cannot be loaded ends it:
%% the module after it is not tested. A regression test, written after the
%% code
package_tested_directory_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_tested_directory/0) end}.

package_tested_directory() ->
    named_package(".", "pt_epx", "0.2.1", "epx"),
    write(".", "package.conf", manifest_of([{"pt_epx", "0.2.1"}])),
    ok = filelib:ensure_path("tested"),
    {ok, _} = file:copy("lib/pt_epx/build/pt_epx.erc", "tested/pt_epx.erc"),
    Elsewhere = tmp(),
    Checked = "let found : Test.Case(Never) =\n"
        "    Test.Case(name = \"found\", run = fn() = Test.Passed)\n",
    compiled_elsewhere(Elsewhere, "zz_checked.ern", Checked, "tested/zz_checked.erc"),
    %% its source beside it, since `ern test` refuses a module whose source
    %% is gone (report §11.2)
    write(".", "tested/zz_checked.ern", Checked),
    ?assertEqual({0, <<"found: passed\n1 case, 0 failed\n">>},
                 said(["test", "tested/zz_checked.erc"])),
    ?assertEqual(refusal("test", "tested/pt_epx.erc: PtEpx is the package pt_epx's, which"
                                 " package.conf names; give pt_epx another name"),
                 said(["test", "tested"])).

%% Under the working directory, the trial's package that loads a package, as
%% the packages were first tried on paper: the root package `app` names `mid`
%% 1.0.0 and `leaf` 1.2.0, `mid` names `leaf` 1.1.0, and `app`'s module
%% stands under its `src`. Nothing is built.
trial() ->
    whole_package("mid", "1.0.0", [{"leaf", "1.1.0"}]),
    whole_package("leaf", "1.2.0", []),
    write(".", "package.conf", manifest_of(trial_entries())),
    write(".", "src/app.ern", "export fn main() : Unit =\n    Io.println(\"app\")\n").

%% The trial's root package's entries, whole.
trial_entries() ->
    [{"mid", "1.0.0"}, {"leaf", "1.2.0"}].

%% What `ern build src` said in the trial's root package with the entries
%% Entries.
trial_built(Entries) ->
    write(".", "package.conf", manifest_of(Entries)),
    said(["build", "src"]).

%% report §11.9: the build holds the trial's packages to each other before
%% it compiles, and where they hold builds
package_build_trial_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     ?assertEqual({0, <<>>}, trial_built(trial_entries()))
                 end).

%% report §11.9: a named package's entry that the root package's manifest
%% has no entry of that name for refuses the trial's build
package_build_trial_no_entry_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     ?assertEqual(refusal("build", "package.conf: mid 1.0.0 needs leaf from 1.1.0,"
                                                   " and no entry names leaf"),
                                  trial_built([{"mid", "1.0.0"}]))
                 end).

%% report §11.9: a root package's entry of an earlier version than a named
%% package's entry of that name refuses the trial's build; where the change
%% leaves the entry for `leaf` saying another version than `lib/leaf` holds,
%% that rule is broken too
package_build_trial_entry_earlier_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: mid 1.0.0 needs leaf from 1.1.0,"
                                                 " and the entry for leaf says 1.0.0",
                                                 "package.conf: the entry for leaf says 1.0.0, and"
                                                 " lib/leaf holds 1.2.0; remove it, and ern unpack"
                                                 " puts 1.0.0 there"]),
                                  trial_built([{"mid", "1.0.0"}, {"leaf", "1.0.0"}]))
                 end).

%% report §11.9: a named package's `VERSION` that says another version than
%% its entry refuses the trial's build
package_build_trial_version_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     write(".", "lib/leaf/VERSION", "1.3.0\n"),
                     ?assertEqual(refusal("build", "package.conf: the entry for leaf says 1.2.0,"
                                                   " and lib/leaf holds 1.3.0; remove it, and ern"
                                                   " unpack puts 1.2.0 there"),
                                  trial_built(trial_entries()))
                 end).

%% report §11.9: a root package's manifest that names one package in two
%% entries refuses the trial's build
package_build_trial_two_entries_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     ?assertEqual(refusal("build", "package.conf: two entries name leaf"),
                                  trial_built(trial_entries() ++ [{"leaf", "1.2.0"}]))
                 end).

%% report §11.9: a cycle among the trial's packages refuses its build
package_build_trial_cycle_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     write(".", "lib/leaf/package.conf", manifest_of([{"mid", "1.0.0"}])),
                     ?assertEqual(refusal("build", "package.conf: a cycle among the packages: mid,"
                                                   " leaf"),
                                  trial_built(trial_entries()))
                 end).

%% report §11.9: a module under a named package's `src` that stands outside
%% the package's namespace refuses the trial's build
package_build_trial_outside_namespace_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     write(".", "lib/leaf/src/util.ern", "export fn one() : Int =\n    1\n"),
                     ?assertEqual(refusal("build", "lib/leaf/src/util.ern: the package leaf"
                                                   " provides Leaf and what stands under it"),
                                  trial_built(trial_entries()))
                 end).

%% report §11.9: a module of the root package at a named package's namespace
%% fails that file alone: the trial's other module is built
package_build_trial_at_package_namespace_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     write(".", "src/leaf.ern", "export fn hello() : String =\n    \"app\"\n"),
                     ?assertEqual(refusal("build", "src/leaf.ern: Leaf is the package leaf's, which"
                                                   " package.conf names; give leaf another name"),
                                  trial_built(trial_entries())),
                     ?assert(filelib:is_regular("build/app.erc"))
                 end).

%% report §11.9: a named package's `ernest` of a later release than the
%% running `ern`'s refuses the trial's build
package_build_trial_later_release_test() ->
    in_directory(tmp(),
                 fun() ->
                     trial(),
                     {_, Running} = running_release(),
                     Later = later_release(),
                     write(".", "lib/leaf/package.conf", manifest_for(Later, [])),
                     ?assertEqual(refusal("build", "package.conf: leaf 1.2.0 is written for ern"
                                                   " from " ++ Later ++ ", and this is ern "
                                                   ++ Running),
                                  trial_built(trial_entries()))
                 end).

%% report §11.9: `ern build` says every rule broken before anything
%% compiles, a line each: each entry's lines first, in the order of the
%% root package's entries, its manifest's form first, then the rules in the
%% report's order, a module's by its path, and one entry's in the order of
%% its manifest's list, and each cycle's last. A manifest with a fault of
%% its form is held to the rules in what is of its form. The root package's
%% `ernest`, of a release earlier than the running `ern`'s, is held to no
%% named package's, since one is written for a later `ern`
%% (package_build_root_earlier_later_package_test). Nothing is compiled and
%% no file is written
package_build_rules_said_test() ->
    in_directory(tmp(), fun package_build_rules_said/0).

package_build_rules_said() ->
    {_, Running} = running_release(),
    Later = later_release(),
    Earlier = earlier_release(),
    write(".", "package.conf",
          manifest_for(Earlier, [{"ra", "1.0.0"}, {"rb", "2.0.0"}, {"rc", "1.0.0"},
                                 {"rd", "1.0.0"}, {"re", "1.0.0"}])),
    whole_package("ra", "1.1.0", []),
    write(".", "lib/ra/package.conf",
          ["{\"ernest\": \"", Later, "\", \"packages\": [{\"name\": \"zz\", \"version\":"
           " \"1.0.0\"}, {\"name\": \"rb\", \"version\": \"3.0.0\"}], \"x\": 1}\n"]),
    Module = "export fn one() : Int =\n    1\n",
    [write(".", "lib/ra/src/" ++ File, Module)
     || File <- ["stray.ern", "ra/inner.ern", "other/deep.ern"]],
    ok = filelib:ensure_path("lib/rb"),
    whole_package("rc", "1.0.0", [{"rd", "1.0.0"}, {"zz", "1.0.0"}]),
    whole_package("rd", "1.1.0", [{"rc", "1.0.0"}]),
    whole_package("re", "1.0.0", [{"re", "1.0.0"}]),
    write(".", "src/main.ern", hello()),
    Before = held(),
    Provides = ": the package ra provides Ra and what stands under it",
    ?assertEqual(refused_lines("build",
                               ["lib/ra/package.conf: the file has the unknown field x",
                                "package.conf: the entry for ra says 1.0.0, and lib/ra holds 1.1.0;"
                                " remove it, and ern unpack puts 1.0.0 there",
                                "package.conf: ra 1.0.0 is written for ern from " ++ Later
                                ++ ", and this is ern " ++ Running,
                                "package.conf: ra 1.0.0 needs zz from 1.0.0, and no entry names zz",
                                "package.conf: ra 1.0.0 needs rb from 3.0.0, and the entry for rb"
                                " says 2.0.0",
                                "lib/ra/src/other/deep.ern" ++ Provides,
                                "lib/ra/src/stray.ern" ++ Provides,
                                "package.conf: lib/rb holds no package.conf",
                                "package.conf: lib/rb holds no VERSION",
                                "package.conf: rc 1.0.0 needs zz from 1.0.0, and no entry names zz",
                                "package.conf: the entry for rd says 1.0.0, and lib/rd holds 1.1.0;"
                                " remove it, and ern unpack puts 1.0.0 there",
                                "package.conf: a cycle among the packages: rc, rd",
                                "package.conf: a cycle among the packages: re"]),
                 said(["build", "src"])),
    ?assertEqual(Before, held()).

%% report §11.9: a root package's `ernest` of a release earlier than a
%% named package's, both at or before the running `ern`'s, refuses the
%% build with a line that writes both versions as their manifests write
%% them and the `ernest` to write. Nothing is compiled and no file is
%% written
package_build_root_earlier_test() ->
    in_directory(tmp(),
                 fun() ->
                     {Release, _} = running_release(),
                     Earlier = earlier_release(),
                     whole_package("leaf", "1.2.0", []),
                     write(".", "package.conf", manifest_for(Earlier, [{"leaf", "1.2.0"}])),
                     write(".", "main.ern", hello()),
                     Before = held(),
                     ?assertEqual(refusal("build", "package.conf: written for ern from " ++ Earlier
                                                   ++ ", and leaf 1.2.0 from " ++ Release
                                                   ++ "; write \"ernest\": \"" ++ Release
                                                   ++ "\""),
                                  said(["build", "main.ern"])),
                     ?assertEqual(Before, held())
                 end).

%% report §11.9: a root package's `ernest` that names a named package's
%% release, or a later one, breaks no rule, and the build passes: equal
%% releases earlier than the running `ern`'s and at it, and a root package
%% of the running release over a package of an earlier one
package_build_root_not_earlier_test() ->
    in_directory(tmp(),
                 fun() ->
                     {Release, _} = running_release(),
                     Earlier = earlier_release(),
                     whole_package("leaf", "1.2.0", []),
                     write(".", "main.ern", hello()),
                     [begin
                          write(".", "lib/leaf/package.conf", manifest_for(Ernest, [])),
                          write(".", "package.conf", manifest_for(Root, [{"leaf", "1.2.0"}])),
                          ?assertEqual({Root, Ernest, {0, <<>>}},
                                       {Root, Ernest, said(["build", "main.ern"])})
                      end
                      || {Root, Ernest} <- [{Earlier, Earlier}, {Release, Release},
                                            {Release, Earlier}]]
                 end).

%% report §11.9: a named package written for a later `ern` than the running
%% one has that line alone under a root package's `ernest` of an earlier
%% release: the root package's is held to the named packages' only where
%% that rule passes for each, and a package of the running release beside
%% it has no line
package_build_root_earlier_later_package_test() ->
    in_directory(tmp(),
                 fun() ->
                     {_, Running} = running_release(),
                     Later = later_release(),
                     whole_package("base", "1.0.0", []),
                     whole_package("leaf", "1.2.0", []),
                     write(".", "lib/leaf/package.conf", manifest_for(Later, [])),
                     write(".", "package.conf",
                           manifest_for(earlier_release(), [{"base", "1.0.0"},
                                                            {"leaf", "1.2.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refusal("build", "package.conf: leaf 1.2.0 is written for ern"
                                                   " from " ++ Later ++ ", and this is ern "
                                                   ++ Running),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9: a root package's `ernest` not of its form has its fault of
%% form, and is held to no named package's
package_build_root_ernest_not_of_form_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("leaf", "1.2.0", []),
                     write(".", "package.conf", "{\"ernest\": \"0.x\", \"packages\":"
                                                " [{\"name\": \"leaf\", \"version\":"
                                                " \"1.2.0\"}]}\n"),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refusal("build", "package.conf: ernest is not three numbers"
                                                   " joined by `.`, none written with a leading"
                                                   " zero: \"0.x\""),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9: a root package's `ernest` earlier than named packages'
%% has one line, naming the latest release they name and the first named
%% package of that release in the manifest's order, so that the `ernest`
%% it writes passes. The line stands among that package's lines, after its
%% `VERSION` and before its entries. A regression test: the build wrote a
%% line a package, each naming its own release, and the first line's
%% `ernest` was refused by the second
package_build_root_earlier_one_line_test() ->
    in_directory(tmp(),
                 fun() ->
                     {Release, _} = running_release(),
                     Earlier = earlier_release(),
                     Earliest = earlier_than(Earlier),
                     whole_package("zeta", "1.0.0", []),
                     write(".", "lib/zeta/package.conf", manifest_for(Earlier, [])),
                     whole_package("alpha", "2.1.0", [{"codec", "1.0.0"}]),
                     whole_package("mid", "1.0.0", []),
                     write(".", "package.conf",
                           manifest_for(Earliest, [{"zeta", "1.0.0"}, {"alpha", "2.0.0"},
                                                   {"mid", "1.0.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: the entry for alpha says 2.0.0,"
                                                 " and lib/alpha holds 2.1.0; remove it, and"
                                                 " ern unpack puts 2.0.0 there",
                                                 "package.conf: written for ern from " ++ Earliest
                                                 ++ ", and alpha 2.0.0 from " ++ Release
                                                 ++ "; write \"ernest\": \"" ++ Release ++ "\"",
                                                 "package.conf: alpha 2.0.0 needs codec from 1.0.0,"
                                                 " and no entry names codec"]),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9: where a named package's directory is a link, the version
%% line ends `; change the entry to 1.3.0 to build the link`, its words
%% written with the fix
package_build_linked_version_test() ->
    Elsewhere = tmp(),
    in_directory(Elsewhere, fun() -> whole_package("leaf", "1.3.0", []) end),
    in_directory(tmp(),
                 fun() ->
                     ok = file:make_dir("lib"),
                     ok = file:make_symlink(filename:join(Elsewhere, "lib/leaf"), "lib/leaf"),
                     write(".", "package.conf", manifest_of([{"leaf", "1.2.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refusal("build", "package.conf: the entry for leaf says 1.2.0,"
                                                   " and lib/leaf holds 1.3.0; change the entry"
                                                   " to 1.3.0 to build the link"),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9: an entry whose package no module uses is accepted; a named
%% package with no `src` breaks no rule, and no source of a named package is
%% parsed for the rules: a source that does not parse fails where `ern build`
%% builds its package, after the rules are held, and the root package's
%% module compiles
package_build_unused_entry_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("un_leaf", "1.0.0", []),
                     write(".", "lib/un_leaf/src/un_leaf/broken.ern", "fn (\n"),
                     whole_package("un_bare", "2.0.0", []),
                     ok = file:delete("lib/un_bare/src/un_bare.ern"),
                     ok = file:del_dir("lib/un_bare/src"),
                     write(".", "package.conf", manifest_of([{"un_leaf", "1.0.0"},
                                                             {"un_bare", "2.0.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual({1, <<"lib/un_leaf/src/un_leaf/broken.ern:1:4: [unexpected-token]"
                                        " expected a name instead of `(`\n"
                                        "1 | fn (\n  |    ^\n\n">>},
                                  said(["build", "main.ern"])),
                     ?assert(filelib:is_regular("lib/un_leaf/build/un_leaf.erc")),
                     ?assert(filelib:is_regular("main.erc"))
                 end).

%% report §11.9: a manifest larger than 1 MiB is one fault of its form,
%% the root package's and a named package's, and one of 1 MiB is read. A
%% regression test: a manifest was read whole, whatever its size
package_manifest_bounded_test() ->
    in_directory(tmp(), fun() ->
        whole_package("leaf", "1.2.0", []),
        write(".", "main.ern", hello()),
        Padded = fun(Text, Size) ->
                     Bytes = iolist_to_binary(Text),
                     [Bytes, lists:duplicate(Size - byte_size(Bytes), $\s)]
                 end,
        Root = manifest_of([{"leaf", "1.2.0"}]),
        write(".", "package.conf", Padded(Root, 1024 * 1024 + 1)),
        ?assertEqual(refusal("build", "package.conf: larger than 1 MiB"),
                     said(["build", "main.ern"])),
        write(".", "package.conf", Padded(Root, 1024 * 1024)),
        ?assertEqual({0, <<>>}, said(["build", "main.ern"])),
        write(".", "lib/leaf/package.conf", Padded(manifest_of([]), 1024 * 1024 + 1)),
        ?assertEqual(refusal("build", "lib/leaf/package.conf: larger than 1 MiB"),
                     said(["build", "main.ern"]))
    end).

%% report §11.9: a named package holds a manifest of its form, held as the
%% root package's is, each fault naming the named package's file; one that
%% holds no name `package.conf` holds no manifest. A FIFO at the name ends
%% the job with its refusal. The rules are held of what is of its form
package_build_named_manifest_test() ->
    in_directory(tmp(), fun package_build_named_manifest/0).

package_build_named_manifest() ->
    whole_package("leaf", "1.2.0", []),
    write(".", "package.conf", manifest_of([{"leaf", "1.2.0"}])),
    write(".", "main.ern", hello()),
    Refused = fun(Line) -> ?assertEqual(refusal("build", Line), said(["build", "main.ern"])) end,
    Manifest = "lib/leaf/package.conf",
    ok = file:delete(Manifest),
    Refused("package.conf: lib/leaf holds no package.conf"),
    ok = file:make_dir(Manifest),
    Refused("lib/leaf/package.conf: is no regular file"),
    ok = file:del_dir(Manifest),
    "" = os:cmd("mkfifo " ++ Manifest),
    Refused("lib/leaf/package.conf: is no regular file"),
    ok = file:delete(Manifest),
    ok = file:make_symlink("nothing", Manifest),
    Refused("lib/leaf/package.conf: no such file or directory"),
    ok = file:delete(Manifest),
    write(".", Manifest, "{"),
    Refused("lib/leaf/package.conf: is not JSON"),
    write(".", Manifest, manifest_of([])),
    ok = file:change_mode(Manifest, 8#000),
    Refused("lib/leaf/package.conf: permission denied"),
    ok = file:change_mode(Manifest, 8#644),
    write(".", Manifest, manifest_of([{"x", "1.0.0"}, {"x", "1.0.0"}])),
    ?assertEqual(refused_lines("build", ["lib/leaf/package.conf: two entries name x",
                                         "package.conf: leaf 1.2.0 needs x from 1.0.0, and no"
                                         " entry names x"]),
                 said(["build", "main.ern"])).

%% report §11.9, §11: a named package holds a `VERSION` of its form, one
%% line that holds a version and ends in a line feed; one that is not, and
%% one the job cannot read, a directory, a FIFO, a file that cannot be read
%% or a link to nothing among them, is refused, and none is compared with
%% its entry's version. A FIFO ends `ern build` with its refusal, and `ern
%% run --verbose`, which says the package has no version, runs
package_build_version_form_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_version_form/0) end}.

package_build_version_form() ->
    named_package(".", "vf_leaf", "1.2.0", "leaf"),
    write(".", "package.conf", manifest_of([{"vf_leaf", "1.2.0"}])),
    write(".", "vf_main.ern", "export fn main() : Unit =\n    Io.println(VfLeaf.hello())\n"),
    ?assertEqual({0, <<>>}, said(["build", "vf_main.ern"])),
    Version = "lib/vf_leaf/VERSION",
    Refused = fun(Line) ->
                  ?assertEqual(refusal("build", "package.conf: " ++ Line),
                               said(["build", "vf_main.ern"]))
              end,
    Not = "lib/vf_leaf/VERSION is not one line that holds a version",
    [begin write(".", Version, Text), Refused(Not) end
     || Text <- ["1.2\n", "1.2.0", "1.2.0\n\n", "1.2.0\r\n", "v1.2.0\n", ""]],
    ok = file:change_mode(Version, 8#000),
    Refused(Not),
    ok = file:delete(Version),
    Refused("lib/vf_leaf holds no VERSION"),
    ok = file:make_dir(Version),
    Refused(Not),
    ok = file:del_dir(Version),
    ok = file:make_symlink("nothing", Version),
    Refused(Not),
    ok = file:delete(Version),
    "" = os:cmd("mkfifo " ++ Version),
    Refused(Not),
    {0, Said} = said(["run", "--verbose", "vf_main.erc"]),
    ?assertNotEqual(nomatch, binary:match(Said, <<"\npackage vf_leaf no version\n">>)),
    ?assertNotEqual(nomatch, binary:match(Said, <<"\nleaf\n">>)).

%% report §11.9: a named package's entries are held to the root package's
%% by name alone: an entry whose namespace no package may take is not
%% refused for it, and the root package's manifest holds no entry of its
%% name. A named package not under `lib` has its one line and no rule's
package_build_named_entries_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("leaf", "1.2.0", [{"io", "1.0.0"}]),
                     write(".", "package.conf", manifest_of([{"leaf", "1.2.0"},
                                                             {"gone", "1.0.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: gone 1.0.0 is not under lib; ern"
                                                 " unpack puts it there",
                                                 "package.conf: leaf 1.2.0 needs io from 1.0.0, and"
                                                 " no entry names io"]),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9: the named packages hold no cycle, each with the packages
%% its manifest names: a line for each cycle, a package that names itself
%% among them, its packages in the order of the root package's entries,
%% the lines in the order of their first packages; a package outside every
%% cycle, and one not under `lib`, is in none
package_build_cycles_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("cx", "1.0.0", [{"cx", "1.0.0"}]),
                     whole_package("cp", "1.0.0", [{"cq", "1.0.0"}]),
                     whole_package("cq", "1.0.0", [{"cr", "1.0.0"}]),
                     whole_package("cr", "1.0.0", [{"cz", "1.0.0"}, {"cp", "1.0.0"}]),
                     whole_package("cs", "1.0.0", [{"cp", "1.0.0"}]),
                     write(".", "package.conf",
                           manifest_of([{Name, "1.0.0"}
                                        || Name <- ["cs", "cq", "cx", "cp", "cr", "cz"]])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: cz 1.0.0 is not under lib; ern"
                                                 " unpack puts it there",
                                                 "package.conf: a cycle among the packages: cq, cp,"
                                                 " cr",
                                                 "package.conf: a cycle among the packages: cx"]),
                                  said(["build", "main.ern"]))
                 end).

%% report §11.9, §11: `ern build` refuses a path it is given that is the
%% root package's `lib`, a named package's directory or a path under one,
%% and `ern doc` a source or a directory given there, each compared as it
%% is resolved, by its segments: a path under `lib` and under no named
%% package's directory, or under an entry's that is not of its form, has
%% the text of `lib`; a path given there that names nothing is refused so,
%% the root package being read first
package_build_given_under_lib_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_given_under_lib/0) end}.

%% Under the working directory, the named package `gl_epx`, built, and a
%% source under `lib` and under no named package's directory.
under_lib() ->
    named_package(".", "gl_epx", "0.2.1", "epx"),
    write(".", "lib/stray/x.ern", hello()).

package_build_given_under_lib() ->
    {ok, Cwd} = file:get_cwd(),
    under_lib(),
    write(".", "package.conf", manifest_of([{"gl_epx", "0.2.1"}, {"bad", "x"}])),
    Bad = "package.conf: the entry for bad's version is not three numbers joined by `.`, none"
        " written with a leading zero: \"x\"",
    Lib = "lib holds the named packages, which ern build builds",
    Epx = fun(Path) -> Path ++ " is the package gl_epx's, which ern build builds" end,
    Sources = [{"lib", Lib}, {"lib/gl_epx", Epx("lib/gl_epx")},
               {"lib/gl_epx/src", Epx("lib/gl_epx/src")},
               {"lib/gl_epx/src/gl_epx.ern", Epx("lib/gl_epx/src/gl_epx.ern")},
               {"lib/gl_epx/src/none.ern", Epx("lib/gl_epx/src/none.ern")},
               {Cwd ++ "/lib/gl_epx/src/gl_epx.ern", Epx("lib/gl_epx/src/gl_epx.ern")},
               {"src/../lib/gl_epx/", Epx("lib/gl_epx")},
               {"lib/stray/x.ern", Lib}, {"lib/none.ern", Lib}, {"lib/bad/x.ern", Lib}],
    [?assertEqual(refused_lines(Job, [Bad, Line]), said([Job, Path]))
     || Job <- ["build", "doc"], {Path, Line} <- Sources],
    ?assertEqual(refused_lines("build", [Bad, Epx("lib/gl_epx/build/gl_epx.erc")]),
                 said(["build", "lib/gl_epx/build/gl_epx.erc"])),
    ?assertNot(filelib:is_file("lib/stray/x.erc")).

%% report §11.9, §11.4: `ern doc` given a named package's `.erc` reads it as
%% it reads any
package_doc_given_package_erc_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_doc_given_package_erc/0) end}.

package_doc_given_package_erc() ->
    under_lib(),
    write(".", "package.conf", manifest_of([{"gl_epx", "0.2.1"}])),
    {0, Page} = said(["doc", "lib/gl_epx/build/gl_epx.erc"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module GlEpx\n">>)).

%% report §11.9: `ern build` alone reads the named packages' manifests:
%% `ern run`, `ern test` and `ern doc` in a root package whose named
%% package breaks the build's rules do their work
package_rules_build_alone_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_rules_build_alone/0) end}.

package_rules_build_alone() ->
    named_package(".", "ba_leaf", "1.0.0", "leaf"),
    write(".", "package.conf", manifest_of([{"ba_leaf", "1.0.0"}])),
    write(".", "ba_main.ern", "export fn main() : Unit =\n    Io.println(BaLeaf.hello())\n"),
    write(".", "ba_checked.ern",
          "let found : Test.Case(Never) =\n"
          "    Test.Case(name = \"found\", run = fn() = Test.equal(BaLeaf.hello(), \"leaf\"))\n"),
    ?assertEqual({0, <<>>}, said(["build", "ba_main.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "ba_checked.ern"])),
    ok = file:delete("lib/ba_leaf/VERSION"),
    write(".", "lib/ba_leaf/package.conf", manifest_for(later_release(), [{"gone", "1.0.0"}])),
    {1, _} = said(["build", "ba_main.ern"]),
    ?assertEqual({0, <<"leaf\n">>}, said(["run", "ba_main.erc"])),
    ?assertEqual({0, <<"found: passed\n1 case, 0 failed\n">>},
                 said(["test", "ba_checked.erc"])),
    {0, Page} = said(["doc", "ba_main.ern"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module BaMain\n">>)).

%% Under the working directory, the named package Name at 1.0.0 of its
%% form, its manifest naming the packages Used, each at 1.0.0, and its
%% sources, each a path under its `src` and its text.
source_package(Name, Used, Sources) ->
    Package = filename:join("lib", Name),
    write(Package, "package.conf", manifest_of([{Used1, "1.0.0"} || Used1 <- Used])),
    write(Package, "VERSION", "1.0.0\n"),
    [write(Package, filename:join("src", Relative), Text) || {Relative, Text} <- Sources],
    Package.

%% A root package's manifest naming the packages Names, each at 1.0.0.
root_manifest(Names) ->
    write(".", "package.conf", manifest_of([{Name, "1.0.0"} || Name <- Names])).

%% The lines of what `--verbose` said that name a module compiled.
compiled_lines(Said) ->
    [Line || Line <- string:split(binary_to_list(Said), "\n", all),
             lists:prefix("compiled ", Line)].

%% A file's or a directory's mode, its permission bits alone.
mode_of(Path) ->
    {ok, #file_info{mode = Mode}} = file:read_file_info(Path),
    Mode band 8#777.

%% Under the working directory, a root package that names no package, with
%% the modules `RoMain`, which uses `RoNet.Http`, and `RoNet.Http` under its
%% `src`, and the module `RoTop` outside it. Nothing is built.
roots_package() ->
    root_manifest([]),
    write(".", "src/ro_main.ern",
          "export fn main() : Unit =\n    Io.println(RoNet.Http.word())\n"),
    write(".", "src/ro_net/http.ern", "export fn word() : String =\n    \"http\"\n"),
    write(".", "ro_top.ern", hello()).

%% report §11.1, §11.9: in a root package, a path under its `src` takes that
%% `src` as its source root where `--source-root` is not given, and the
%% build root is the package's `build`, in single-file mode
package_roots_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots/0) end}.

package_roots() ->
    roots_package(),
    ?assertEqual({0, <<"source root src\nbuild root build\nmanifest package.conf\n"
                       "compiled RoNet.Http from src/ro_net/http.ern to build/ro_net/http.erc\n">>},
                 said(["build", "--verbose", "src/ro_net/http.ern"])).

%% report §11.1, §11.9, §11.2: a module built so in single-file mode finds
%% what it uses under the package's `build`, and runs from there; the build
%% root holds nothing else
package_roots_run_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_run/0) end}.

package_roots_run() ->
    roots_package(),
    ?assertEqual({0, <<>>}, said(["build", "src/ro_net/http.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "src/ro_main.ern"])),
    ?assertEqual({0, <<"http\n">>}, said(["run", "build/ro_main.erc"])),
    ?assertEqual({ok, ["ro_main.erc", "ro_net"]}, sorted_listing("build")).

%% report §11.1, §11.9: the build root is the package's `build` where the
%% source root is its `src` given by `--source-root`
package_roots_given_source_root_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_given_source_root/0) end}.

package_roots_given_source_root() ->
    roots_package(),
    ?assertEqual({0, <<>>}, said(["build", "src/ro_net/http.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "--source-root", "src", "src/ro_main.ern"])),
    ?assert(filelib:is_regular("build/ro_main.erc")).

%% report §11.1, §11.9: a directory under the package's `src` takes that
%% `src` as its source root, and the package's `build` as its build root, in
%% directory mode
package_roots_directory_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_directory/0) end}.

package_roots_directory() ->
    roots_package(),
    {0, Tree} = said(["build", "--verbose", "src/ro_net"]),
    ?assertMatch(<<"source root src\nbuild root build\n", _/binary>>, Tree),
    ?assert(filelib:is_regular("build/ro_net/http.erc")).

%% report §11.1, §11.9: the package's `src` itself is built into its
%% `build`, and nothing is written under `src`
package_roots_src_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_src/0) end}.

package_roots_src() ->
    roots_package(),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    ?assert(filelib:is_regular("build/ro_main.erc")),
    ?assertEqual([], filelib:wildcard("src/**/*.erc")).

%% report §11.4, §11.9: `ern doc` takes the roots `ern build` takes: a
%% source under the package's `src` is documented, and the package's `src`
%% is documented into its `build`, nothing written under `src`
package_roots_doc_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_doc/0) end}.

package_roots_doc() ->
    roots_package(),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    {0, Page} = said(["doc", "src/ro_net/http.ern"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module RoNet.Http\n">>)),
    ?assertEqual({0, <<>>}, said(["doc", "src"])),
    ?assert(filelib:is_regular("build/ro_net/http.md")),
    ?assert(filelib:is_regular("build/_index.md")),
    ?assertEqual([], filelib:wildcard("src/**/*.md")).

%% report §11.1, §11.9: in a root package, a path outside `src` takes the
%% roots it takes with no manifest
package_roots_outside_src_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_outside_src/0) end}.

package_roots_outside_src() ->
    roots_package(),
    {0, Top} = said(["build", "--verbose", "ro_top.ern"]),
    ?assertMatch(<<"source root .\nbuild root .\n", _/binary>>, Top),
    ?assert(filelib:is_regular("ro_top.erc")).

%% report §11.1, §11.9: every path of a root package that has no `src`
%% takes the roots it takes with no manifest, in single-file mode and in
%% directory mode
package_roots_no_src_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_roots_no_src/0) end}.

package_roots_no_src() ->
    root_manifest([]),
    write(".", "ro_bare.ern", hello()),
    write(".", "sub/ro_sub.ern", hello()),
    {0, Bare} = said(["build", "--verbose", "ro_bare.ern"]),
    ?assertMatch(<<"source root .\nbuild root .\n", _/binary>>, Bare),
    {0, Sub} = said(["build", "--verbose", "sub"]),
    ?assertMatch(<<"source root sub\nbuild root sub\n", _/binary>>, Sub),
    ?assert(filelib:is_regular("sub/ro_sub.erc")).

%% A directory's names, in order.
sorted_listing(Dir) ->
    case file:list_dir(Dir) of
        {ok, Names} -> {ok, lists:sort(Names)};
        Error -> Error
    end.

%% Under the working directory, a root package whose module uses `bo_app`
%% and `bo_zed`, and the named packages `bo_app`, which names `bo_mid` and
%% `bo_leaf`, `bo_mid`, which names `bo_leaf`, `bo_leaf`, `bo_zed`, and
%% `bo_bare`, which has no `src`, the root package's entries written out of
%% the order of their builds. Nothing is built.
order_packages() ->
    Hello = fun(Text) -> ["export fn hello() : String =\n    ", Text, "\n"] end,
    source_package("bo_app", ["bo_mid", "bo_leaf"],
                   [{"bo_app.ern", Hello("BoMid.hello() <> \"app\"")}]),
    source_package("bo_bare", [], []),
    source_package("bo_mid", ["bo_leaf"], [{"bo_mid.ern", Hello("BoLeaf.hello() <> \"mid\"")}]),
    source_package("bo_leaf", [], [{"bo_leaf.ern", Hello("\"leaf\"")}]),
    source_package("bo_zed", [], [{"bo_zed.ern", Hello("\"zed\"")}]),
    root_manifest(["bo_app", "bo_bare", "bo_mid", "bo_leaf", "bo_zed"]),
    write(".", "src/bo_main.ern",
          "export fn main() : Unit =\n    Io.println(BoApp.hello() <> BoZed.hello())\n").

%% report §11.9, §11.1: `ern build` started in a root package builds each
%% named package before the root package's modules: each package's `src`
%% into its `build` as a directory is compiled, after the packages its
%% manifest names and otherwise in the root package's order; a package with
%% no `src` builds nothing. `--verbose` says each package's build as it
%% says the root package's, after the root package's lines
package_build_order_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_order/0) end}.

package_build_order() ->
    order_packages(),
    Package = fun(Name, Read) ->
                  ["source root lib/" ++ Name ++ "/src", "build root lib/" ++ Name ++ "/build"
                   | ["read " ++ Module ++ " from lib/" ++ File ++ ".erc"
                      || {Module, File} <- Read]]
                  ++ ["compiled " ++ ern_namespace:text(ern_namespace:namespace([Name]))
                      ++ " from lib/" ++ Name ++ "/src/" ++ Name ++ ".ern to lib/" ++ Name
                      ++ "/build/" ++ Name ++ ".erc"]
              end,
    Said = ["source root src", "build root build", "manifest package.conf"]
        ++ ["package " ++ Name ++ " 1.0.0" || Name <- ["bo_app", "bo_bare", "bo_mid", "bo_leaf",
                                                        "bo_zed"]]
        ++ Package("bo_leaf", [])
        ++ Package("bo_mid", [{"BoLeaf", "bo_leaf/build/bo_leaf"}])
        ++ Package("bo_app", [{"BoMid", "bo_mid/build/bo_mid"},
                              {"BoLeaf", "bo_leaf/build/bo_leaf"}])
        ++ Package("bo_zed", []),
    {0, Built} = said(["build", "--verbose", "src/bo_main.ern"]),
    ?assertEqual(unicode:characters_to_binary(lines(Said)),
                 binary:part(Built, 0, length(lines(Said)))),
    ?assertMatch({_, _}, binary:match(Built, <<"\ncompiled BoMain from src/bo_main.ern to"
                                               " build/bo_main.erc\n">>)),
    ?assertNot(filelib:is_file("lib/bo_bare/build")).

%% report §11.9, §11.2: `ern run` runs a module so built, which takes the
%% roots it takes elsewhere
package_build_order_run_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_order_run/0) end}.

package_build_order_run() ->
    order_packages(),
    ?assertEqual({0, <<>>}, said(["build", "src/bo_main.ern"])),
    ?assertEqual({0, <<"leafmidappzed\n">>}, said(["run", "build/bo_main.erc"])).

%% report §11.9, §11.1: in directory mode too `ern build` builds each named
%% package, and a module of a package or of the root package found current
%% is not compiled again
package_build_order_current_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_order_current/0) end}.

package_build_order_current() ->
    order_packages(),
    ?assertEqual({0, <<>>}, said(["build", "src/bo_main.ern"])),
    {0, Again} = said(["build", "--verbose", "src"]),
    ?assertEqual([], compiled_lines(Again)),
    ?assertMatch({_, _}, binary:match(Again, <<"\nsource root lib/bo_zed/src\n">>)).

%% report §11.9, §11.1: under `--emit-erl` the named packages are built as
%% without it and the root package's modules are written as `.erl`
package_build_order_emit_erl_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_order_emit_erl/0) end}.

package_build_order_emit_erl() ->
    order_packages(),
    ?assertEqual({0, <<>>}, said(["build", "src/bo_main.ern"])),
    ok = file:delete("lib/bo_leaf/build/bo_leaf.erc"),
    {0, Erl} = said(["build", "--emit-erl", "--verbose", "src/bo_main.ern"]),
    ?assertEqual(["compiled BoLeaf from lib/bo_leaf/src/bo_leaf.ern to"
                  " lib/bo_leaf/build/bo_leaf.erc",
                  "compiled BoMain from src/bo_main.ern to build/bo_main.erl"],
                 compiled_lines(Erl)),
    ?assertNot(filelib:is_file("lib/bo_leaf/build/bo_leaf.erl")).

%% report §11.9, §11.1: a named package is built again where a package it
%% names changes, as a directory's module is where a module it uses
%% changes: `mid`'s module, and the root package's, compiled again after
%% `leaf`'s interface changes, and not after a change to a body that
%% neither names
package_rebuilt_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_rebuilt/0) end}.

package_rebuilt() ->
    Leaf = fun(Extra) ->
               source_package("pr_leaf", [],
                              [{"pr_leaf.ern",
                                ["export fn hello() : String =\n    \"leaf\"\n\n"
                                 "export fn other() : Int =\n    ", Extra, "\n"]}])
           end,
    Leaf("1"),
    source_package("pr_mid", ["pr_leaf"],
                   [{"pr_mid.ern",
                     "export fn hello() : String =\n    PrLeaf.hello() <> \"mid\"\n"}]),
    root_manifest(["pr_mid", "pr_leaf"]),
    write(".", "src/pr_main.ern",
          "export fn main() : Unit =\n    Io.println(PrMid.hello() <> PrLeaf.hello())\n"),
    Compiled = fun() ->
                   {0, Said} = said(["build", "--verbose", "src/pr_main.ern"]),
                   [lists:nth(2, string:split(Line, " ", all)) || Line <- compiled_lines(Said)]
               end,
    ?assertEqual(["PrLeaf", "PrMid", "PrMain"], Compiled()),
    ?assertEqual([], Compiled()),
    Leaf("2"),
    ?assertEqual(["PrLeaf"], Compiled()),
    write(".", "lib/pr_leaf/src/pr_leaf.ern",
          "export fn hello() : String =\n    \"leaf\"\n\nexport fn other() : Int =\n    2\n\n"
          "export fn third() : Int =\n    3\n"),
    ?assertEqual(["PrLeaf", "PrMid", "PrMain"], Compiled()),
    ?assertEqual({0, <<"leafmidleaf\n">>}, said(["run", "build/pr_main.erc"])).

%% report §11.9: a named package's build has the load path of the standard
%% library, the builds of the packages its own manifest names, each under
%% the root package's `lib`, and the builds of the toolchain's libraries:
%% a module of a `--load-path` root is not found there, nor is a module of
%% a named package its manifest does not name, which the root package's
%% modules find. What the build says of such a module is shown here
package_load_path_of_a_build_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_load_path_of_a_build/0) end}.

package_load_path_of_a_build() ->
    Decoy = tmp(),
    Extra = filename:join(Decoy, "extra"),
    compiled_elsewhere(Decoy, "lb_extra.ern", "export fn word() : String =\n    \"extra\"\n",
                       filename:join(Extra, "lb_extra.erc")),
    source_package("lb_codec", [],
                   [{"lb_codec.ern", "export fn word() : String =\n    \"codec\"\n"}]),
    source_package("lb_mid", [],
                   [{"lb_mid.ern", "export fn word() : String =\n    \"mid\"\n"},
                    {"lb_mid/coded.ern", "export fn word() : String =\n    LbCodec.word()\n"},
                    {"lb_mid/extra.ern", "export fn word() : String =\n    LbExtra.word()\n"}]),
    root_manifest(["lb_mid", "lb_codec"]),
    write(".", "src/lb_main.ern",
          "export fn main() : Unit =\n"
          "    Io.println(LbMid.word() <> LbCodec.word() <> LbExtra.word())\n"),
    Nowhere = fun(File, Name, Help) ->
                  ["lib/lb_mid/src/lb_mid/", File, ".ern:2:5: [unknown-module] no module ", Name,
                   " under the source root or on the load path\n"
                   "1 | export fn word() : String =\n2 |     ", Name, ".word()\n"
                   "  |     ^^^^^^^^^^^^\n", Help, "\n"]
              end,
    %% report §11.5: the nearest namespace by the measure, the library's
    %% `Code` at 0.857 to `LbCodec`, and `Extra`, the module itself beside
    %% `Coded`, at 0.905 to `LbExtra`
    ?assertEqual({1, iolist_to_binary([Nowhere("coded", "LbCodec",
                                               "  | = help: the nearest name is `Code`\n"),
                                       Nowhere("extra", "LbExtra",
                                               "  | = help: the nearest name is `Extra`\n")])},
                 said(["build", "--load-path", Extra, "src/lb_main.ern"])),
    ?assert(filelib:is_regular("lib/lb_mid/build/lb_mid.erc")),
    ?assertEqual({0, <<"midcodecextra\n">>},
                 said(["run", "--load-path", Extra, "build/lb_main.erc"])).

%% report §11.9, §11.1: what `ern build` writes under a named package is
%% written as the root package's files are: under one mask, here one that
%% lets the group write, a file it makes under a named package's build has
%% the mode a file it makes under the root package's build has, and so has
%% each directory it makes there. The job runs as the launcher runs it,
%% under that mask. A regression test, written after the code: it does not
%% cover a file written again, which keeps its mode under any root (§11)
package_build_modes_test_() ->
    {timeout, 60, fun package_build_modes/0}.

package_build_modes() ->
    Ern = filename:absname("bin/ern"),
    Dir = tmp(),
    in_directory(Dir,
                 fun() ->
                     source_package("bm_leaf", [],
                                    [{"bm_leaf.ern", "export fn one() : Int =\n    1\n"},
                                     {"bm_leaf/deep/inner.ern",
                                      "export fn two() : Int =\n    2\n"}]),
                     root_manifest(["bm_leaf"]),
                     write(".", "src/bm_main.ern",
                           "export fn main() : Unit =\n"
                           "    Io.println(Int.toString(BmLeaf.one()))\n"),
                     write(".", "src/bm_main/deep/inner.ern", "export fn two() : Int =\n    2\n")
                 end),
    ?assertEqual("", os:cmd("cd " ++ Dir ++ " && umask 002 && " ++ Ern
                            ++ " build src 2>&1")),
    In = fun(Path) -> filename:join(Dir, Path) end,
    ?assertEqual(8#664, mode_of(In("build/bm_main.erc"))),
    ?assertEqual([mode_of(In(Path)) || Path <- ["build/bm_main.erc", "build/bm_main/deep/inner.erc",
                                                "build", "build/bm_main", "build/bm_main/deep"]],
                 [mode_of(In(Path)) || Path <- ["lib/bm_leaf/build/bm_leaf.erc",
                                                "lib/bm_leaf/build/bm_leaf/deep/inner.erc",
                                                "lib/bm_leaf/build", "lib/bm_leaf/build/bm_leaf",
                                                "lib/bm_leaf/build/bm_leaf/deep"]]).

%% report §11.9, §11.1: a named package's build is cleaned up as a
%% directory's is, after a build in which each of its modules compiled: a
%% `.erc` whose source is gone is removed, and the directory that leaves
%% empty; a build of the package in which a module fails removes nothing
package_build_cleanup_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_cleanup/0) end}.

package_build_cleanup() ->
    source_package("bc_leaf", [], [{"bc_leaf.ern", "export fn one() : Int =\n    1\n"},
                                   {"bc_leaf/old.ern", "export fn two() : Int =\n    2\n"},
                                   {"bc_leaf/kept/gone.ern",
                                    "export fn three() : Int =\n    3\n"}]),
    root_manifest(["bc_leaf"]),
    write(".", "bc_main.ern", hello()),
    ?assertEqual({0, <<>>}, said(["build", "bc_main.ern"])),
    ok = file:delete("lib/bc_leaf/src/bc_leaf/kept/gone.ern"),
    write(".", "lib/bc_leaf/src/bc_leaf/broken.ern", "export fn four() : Int =\n    \"x\"\n"),
    {1, _} = said(["build", "bc_main.ern"]),
    ?assert(filelib:is_regular("lib/bc_leaf/build/bc_leaf/kept/gone.erc")),
    ok = file:delete("lib/bc_leaf/src/bc_leaf/broken.ern"),
    ok = file:delete("lib/bc_leaf/src/bc_leaf/old.ern"),
    {0, Said} = said(["build", "--verbose", "bc_main.ern"]),
    ?assertMatch({_, _}, binary:match(Said, <<"\nremoved lib/bc_leaf/build/bc_leaf/kept/gone.erc\n"
                                              "removed lib/bc_leaf/build/bc_leaf/old.erc\n">>)),
    ?assertEqual({ok, ["bc_leaf.erc"]}, sorted_listing("lib/bc_leaf/build")).

%% report §11.9, §11.1: a module of a named package that does not compile
%% fails as §11.1 says: a module that uses it, of a named package or of the
%% root package, is not compiled, and every failure is reported, every
%% other module compiled; so where the package had never been built, and
%% where a `.erc` of the module that fails stands from an earlier build
package_build_failure_passes_on_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_failure_passes_on/0) end}.

package_build_failure_passes_on() ->
    Util = fun(Body) -> write(".", "lib/fp_leaf/src/fp_leaf/util.ern",
                              ["export fn one() : Int =\n    ", Body, "\n"])
           end,
    source_package("fp_leaf", [],
                   [{"fp_leaf.ern", "export fn hello() : String =\n    \"leaf\"\n"}]),
    Util("\"x\""),
    source_package("fp_mid", ["fp_leaf"],
                   [{"fp_mid.ern", "export fn hello() : String =\n    FpLeaf.hello()\n"},
                    {"fp_mid/user.ern", "export fn two() : Int =\n    FpLeaf.Util.one() + 1\n"}]),
    root_manifest(["fp_mid", "fp_leaf"]),
    write(".", "src/fp_main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(FpMid.User.two()))\n"),
    write(".", "src/fp_other.ern",
          "export fn main() : Unit =\n    Io.println(FpMid.hello())\n"),
    Failed = fun() ->
                 {1, Said} = said(["build", "src"]),
                 %% the diagnostic ends in a blank line, and what follows it
                 %% is compared whole
                 [Diagnostic, After] = binary:split(Said, <<"\n\n">>),
                 ?assertMatch(<<"lib/fp_leaf/src/fp_leaf/util.ern:2:5: ", _/binary>>, Diagnostic),
                 ?assertEqual(<<"ern build: FpMid.User is not compiled, since it names FpLeaf.Util,"
                                " which failed\n"
                                "ern build: FpMain is not compiled, since it names FpMid.User,"
                                " which is not compiled\n">>,
                              After),
                 [?assert(filelib:is_regular(Erc))
                  || Erc <- ["lib/fp_leaf/build/fp_leaf.erc", "lib/fp_mid/build/fp_mid.erc",
                             "build/fp_other.erc"]],
                 ?assertNot(filelib:is_file("lib/fp_mid/build/fp_mid/user.erc")),
                 ?assertNot(filelib:is_file("build/fp_main.erc"))
             end,
    Failed(),
    ?assertNot(filelib:is_file("lib/fp_leaf/build/fp_leaf/util.erc")),
    Util("1"),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    ?assertEqual({0, <<"2\n">>}, said(["run", "build/fp_main.erc"])),
    Util("\"x\""),
    ok = file:delete("build/fp_main.erc"),
    ok = file:delete("lib/fp_mid/build/fp_mid/user.erc"),
    Failed(),
    ?assert(filelib:is_regular("lib/fp_leaf/build/fp_leaf/util.erc")).

%% report §11.9: a module of a named package that does not compile, the
%% package's `ernest` naming a release earlier than the running `ern`'s:
%% the line that says so names the package and the version text whole,
%% ends with naming a later release of it, and stands after the build's
%% errors and before the line of a module left uncompiled; with its
%% `ernest` at the running release, none
package_earlier_release_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_earlier_release/0) end}.

package_earlier_release() ->
    Earlier = earlier_release(),
    {_, Running} = running_release(),
    source_package("er_leaf", [], [{"er_leaf.ern", "export fn one() : Int =\n    \"x\"\n"}]),
    write(".", "lib/er_leaf/package.conf", manifest_for(Earlier, [])),
    root_manifest(["er_leaf"]),
    write(".", "src/er_main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(ErLeaf.one()))\n"),
    Uncompiled = "ern build: ErMain is not compiled, since it names ErLeaf, which failed\n",
    After = fun() ->
                {1, Said} = said(["build", "src"]),
                %% the diagnostic ends in a blank line, and what follows it
                %% is compared whole
                [Diagnostic, Rest] = binary:split(Said, <<"\n\n">>),
                ?assertMatch(<<"lib/er_leaf/src/er_leaf.ern:2:5: ", _/binary>>, Diagnostic),
                Rest
            end,
    ?assertEqual(iolist_to_binary(["ern build: er_leaf 1.0.0 is written for ern ", Earlier,
                                   ", and this is ern ", Running,
                                   "; name a later release of er_leaf\n", Uncompiled]),
                 After()),
    write(".", "lib/er_leaf/package.conf", manifest_of([])),
    ?assertEqual(list_to_binary(Uncompiled), After()).

%% report §11.9: a module of the root package that does not compile, its
%% manifest's `ernest` naming a release earlier than the running `ern`'s:
%% the line that says so names the manifest, after the build's errors and
%% before the line of a module left uncompiled, in `ern build` and in `ern
%% doc`
package_root_earlier_release_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_root_earlier_release/0) end}.

package_root_earlier_release() ->
    Earlier = earlier_release(),
    {_, Running} = running_release(),
    write(".", "package.conf", manifest_for(Earlier, [])),
    write(".", "src/er_bad.ern", "export fn one() : Int =\n    \"x\"\n"),
    write(".", "src/er_user.ern", "export fn two() : Int =\n    ErBad.one() + 1\n"),
    Line = fun(Job) ->
               ["ern ", Job, ": package.conf: written for ern ", Earlier, ", and this is ern ",
                Running, "\n"]
           end,
    {1, Built} = said(["build", "src"]),
    [_, BuiltAfter] = binary:split(Built, <<"\n\n">>),
    ?assertEqual(iolist_to_binary([Line("build"), "ern build: ErUser is not compiled, since it"
                                   " names ErBad, which failed\n"]),
                 BuiltAfter),
    {1, Documented} = said(["doc", "src/er_bad.ern"]),
    [_, DocumentedAfter] = binary:split(Documented, <<"\n\n">>),
    ?assertEqual(iolist_to_binary(Line("doc")), DocumentedAfter).

%% report §11.9: a named package whose build cannot be written fails its
%% modules with the host's reason, as any file a build cannot write, and a
%% module that uses one is not compiled. Not covered: a build another user
%% owns, which a test run by one user cannot make
package_build_unwritable_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_unwritable/0) end}.

package_build_unwritable() ->
    source_package("bu_leaf", [], [{"bu_leaf.ern", "export fn one() : Int =\n    1\n"}]),
    source_package("bu_mid", ["bu_leaf"],
                   [{"bu_mid.ern", "export fn two() : Int =\n    BuLeaf.one()\n"}]),
    root_manifest(["bu_mid", "bu_leaf"]),
    write(".", "bu_main.ern", hello()),
    ok = file:make_dir("lib/bu_leaf/build"),
    ok = file:change_mode("lib/bu_leaf/build", 8#555),
    try
        ?assertEqual(refused_lines("build", ["lib/bu_leaf/build: permission denied, and"
                                             " bu_leaf.erc is written whole by a rename there",
                                             "BuMid is not compiled, since it names BuLeaf, which"
                                             " failed"]),
                     said(["build", "bu_main.ern"]))
    after
        ok = file:change_mode("lib/bu_leaf/build", 8#755)
    end,
    ?assert(filelib:is_regular("bu_main.erc")).

%% report §11.9, §11.1: a path under a named package's `src` that breaks
%% §11.1's rule of a path's shape is held to no namespace by the build's
%% rules, and fails that file alone where the package is built, in §11.1's
%% words; the package's other modules are built
package_build_path_shape_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_path_shape/0) end}.

package_build_path_shape() ->
    source_package("ps_leaf", [], [{"ps_leaf.ern", "export fn one() : Int =\n    1\n"},
                                   {"Util.ern", "export fn two() : Int =\n    2\n"}]),
    root_manifest(["ps_leaf"]),
    write(".", "ps_main.ern", hello()),
    ?assertEqual(refusal("build", "lib/ps_leaf/src/Util.ern: path component `Util` must be"
                                  " lowercase"),
                 said(["build", "ps_main.ern"])),
    ?assert(filelib:is_regular("lib/ps_leaf/build/ps_leaf.erc")),
    ?assert(filelib:is_regular("ps_main.erc")).

%% report §11.9, §11.4: `ern doc` builds no named package, and reads their
%% builds as they stand
package_doc_builds_none_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_doc_builds_none/0) end}.

package_doc_builds_none() ->
    source_package("dn_leaf", [], [{"dn_leaf.ern", "export fn one() : Int =\n    1\n"}]),
    root_manifest(["dn_leaf"]),
    write(".", "src/dn_main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(DnLeaf.one()))\n"),
    {1, _} = said(["doc", "src/dn_main.ern"]),
    {1, _} = said(["doc", "src"]),
    ?assertNot(filelib:is_file("lib/dn_leaf/build")),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    {ok, Before} = file:read_file("lib/dn_leaf/build/dn_leaf.erc"),
    write(".", "lib/dn_leaf/src/dn_leaf.ern",
          "export fn one() : Int =\n    1\n\nexport fn two() : Int =\n    2\n"),
    {0, Page} = said(["doc", "src/dn_main.ern"]),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module DnMain\n">>)),
    ?assertEqual({0, <<>>}, said(["doc", "src"])),
    ?assertEqual({ok, Before}, file:read_file("lib/dn_leaf/build/dn_leaf.erc")).

%% report §11.9, §11.4: `ern build` and `ern doc` refuse a `--build-root`
%% that is the root package's `lib`, a named package's directory or a path
%% under one, as they refuse a path given there, in the same words and in
%% the same group of refusals, the argument's line first, and `ern doc` a
%% `--doc-root` there so, after the build root's; nothing is written
package_build_root_under_lib_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_root_under_lib/0) end}.

package_build_root_under_lib() ->
    source_package("ul_leaf", [], [{"ul_leaf.ern", "export fn one() : Int =\n    1\n"}]),
    write(".", "package.conf", manifest_of([{"ul_leaf", "1.0.0"}, {"bad", "x"}])),
    write(".", "src/ul_main.ern", hello()),
    Bad = "package.conf: the entry for bad's version is not three numbers joined by `.`, none"
        " written with a leading zero: \"x\"",
    Leaf = fun(Path) -> Path ++ " is the package ul_leaf's, which ern build builds" end,
    Lib = "lib holds the named packages, which ern build builds",
    [?assertEqual(refused_lines(Job, [Bad, Line]),
                  said([Job, "--source-root", "src", "--build-root", Root, "src/ul_main.ern"]))
     || Job <- ["build", "doc"],
        {Root, Line} <- [{"lib/ul_leaf/build", Leaf("lib/ul_leaf/build")}, {"lib", Lib},
                         {"lib/elsewhere", Lib}, {"lib/ul_leaf/x.erc", Leaf("lib/ul_leaf/x.erc")}]],
    [?assertEqual(refused_lines(Job, [Bad, Leaf("lib/ul_leaf/src/ul_leaf.ern"), Lib]),
                  said([Job, "--build-root", "lib/other", "lib/ul_leaf/src/ul_leaf.ern"]))
     || Job <- ["build", "doc"]],
    [?assertEqual(refused_lines("doc", [Bad, Line]),
                  said(["doc", "--doc-root", Root, "src"]))
     || {Root, Line} <- [{"lib/ul_leaf/docs", Leaf("lib/ul_leaf/docs")}, {"lib", Lib},
                         {"lib/elsewhere", Lib}]],
    ?assertEqual(refused_lines("doc", [Bad, Lib, Leaf("lib/ul_leaf/docs")]),
                 said(["doc", "--build-root", "lib/b", "--doc-root", "lib/ul_leaf/docs", "src"])),
    write(".", "package.conf", manifest_of([{"ul_leaf", "1.0.0"}])),
    ?assertEqual(refusal("build", Leaf("lib/ul_leaf/build")),
                 said(["build", "--build-root", "lib/ul_leaf/build", "src/ul_main.ern"])),
    ?assertEqual(refusal("doc", Leaf("lib/ul_leaf/docs")),
                 said(["doc", "--doc-root", "lib/ul_leaf/docs", "src"])),
    ?assertEqual([], filelib:wildcard("lib/**/*.erc")),
    ?assertEqual([], filelib:wildcard("lib/**/*.md")),
    ?assertNot(filelib:is_file("lib/other")),
    ?assertNot(filelib:is_file("lib/ul_leaf/docs")).

%% report §11.1, §11.9, §4.2: a module of the root package at the namespace
%% of a library's module on which a named package's module depends is
%% refused, naming the package, where a module in the job's reach uses the
%% package; the package's modules are those of its build as the job finds
%% it, which `ern build` builds first, and `ern doc` reads as it stands.
%% Given alone, the module's reach holds no module of the package, and it is
%% built and documented
package_hiding_dependent_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_hiding_dependent/0) end}.

package_hiding_dependent() ->
    source_package("hd_server", [],
                   [{"hd_server.ern",
                     "export fn decoded(text : String) : Option(Bytes) =\n"
                     "    Base64.decode(text)\n"}]),
    root_manifest(["hd_server"]),
    write(".", "src/base64.ern", "export fn mine() : String =\n    \"mine\"\n"),
    write(".", "src/hd_main.ern",
          "export fn main() : Unit =\n    Io.println(Io.show(HdServer.decoded(\"aGk=\")))\n"),
    Refused = fun(Job) ->
                  refusal(Job, "src/base64.ern: Base64 hides the library Base64, which the package"
                               " hd_server names; give base64 another name")
              end,
    ?assertEqual(Refused("build"), said(["build", "src"])),
    ?assert(filelib:is_regular("lib/hd_server/build/hd_server.erc")),
    ?assert(filelib:is_regular("build/hd_main.erc")),
    ?assertNot(filelib:is_regular("build/base64.erc")),
    ?assertEqual(Refused("doc"), said(["doc", "src"])),
    ?assertMatch({0, <<"# Ernest module Base64\n", _/binary>>}, said(["doc", "src/base64.ern"])),
    ?assertEqual({0, <<>>}, said(["build", "src/base64.ern"])),
    ?assert(filelib:is_regular("build/base64.erc")).

%% report §11.2, §11.1, §11.9: `ern run` and `ern test`, given a module of
%% the root package that uses a named package whose module uses the
%% library Base64, refuse it before anything runs where the build root
%% holds a compiled form of a program's Base64, naming the file found and
%% the package. A regression test, written after the code
package_hiding_dependent_run_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_hiding_dependent_run/0) end}.

package_hiding_dependent_run() ->
    source_package("hr_server", [],
                   [{"hr_server.ern",
                     "export fn decoded(text : String) : Option(Bytes) =\n"
                     "    Base64.decode(text)\n"}]),
    root_manifest(["hr_server"]),
    write(".", "src/hr_main.ern",
          "export fn main() : Unit =\n    Io.println(Io.show(HrServer.decoded(\"aGk=\")))\n"),
    write(".", "src/hr_checked.ern",
          "let decoded : Test.Case(Never) =\n"
          "    Test.Case(name = \"decoded\",\n"
          "              run = fn() = Test.equal(HrServer.decoded(\"aGk=\"),"
          " Some(String.toUtf8(\"hi\"))))\n"),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    ?assertEqual({0, <<"decoded: passed\n1 case, 0 failed\n">>},
                 said(["test", "build/hr_checked.erc"])),
    ?assertEqual({0, <<"Some(<<104, 105>>)\n">>}, said(["run", "build/hr_main.erc"])),
    Erc = current_form(tmp(), "base64.ern", "export fn mine() : String =\n    \"mine\"\n"),
    {ok, _} = file:copy(Erc, "build/base64.erc"),
    [?assertEqual(refusal(Job, "build/base64.erc: Base64 hides the library Base64, which the"
                               " package hr_server names; give base64 another name"),
                  said([Job, File]))
     || {Job, File} <- [{"run", "build/hr_main.erc"}, {"test", "build/hr_checked.erc"}]].

%% report §11.2, §11.1, §4.2: the run's refusal names the first dependent
%% among the modules the run takes, as the build's does: a root package
%% that names `ht_alpha` and then `ht_fancy`, each of whose modules uses
%% the library Base64, whose `ht_main` uses `HtFancy` alone, and whose
%% `base64.ern` is built alone, is refused by `ern build` and `ern run`
%% naming `ht_fancy`, whatever the program's `Base64` exports. Written
%% before the code, where the run named `ht_alpha`, a package it does not
%% take. The program's `Base64`, which the run loads into this host, is
%% taken out after
package_hiding_taken_dependent_test_() ->
    {timeout, 60, fun() ->
                      try in_directory(tmp(), fun package_hiding_taken_dependent/0)
                      after ern_helpers:unloaded('ern@base64')
                      end
                  end}.

package_hiding_taken_dependent() ->
    Decoding = "(text : String) : Option(Bytes) =\n    Base64.decode(text)\n",
    source_package("ht_alpha", [], [{"ht_alpha.ern", "export fn alpha" ++ Decoding}]),
    source_package("ht_fancy", [], [{"ht_fancy.ern", "export fn fancy" ++ Decoding}]),
    root_manifest(["ht_alpha", "ht_fancy"]),
    write(".", "src/ht_main.ern",
          "export fn main() : Unit =\n    Io.println(Io.show(HtFancy.fancy(\"aGk=\")))\n"),
    Refused = fun(Job, File) ->
                  refusal(Job, File ++ ": Base64 hides the library Base64, which the package"
                                      " ht_fancy names; give base64 another name")
              end,
    [begin
         write(".", "src/base64.ern", Mine),
         ?assertEqual(Refused("build", "src/base64.ern"), said(["build", "src"])),
         ?assertEqual({0, <<>>}, said(["build", "src/ht_main.ern"])),
         ?assertEqual({0, <<>>}, said(["build", "src/base64.ern"])),
         ?assertEqual(Refused("run", "build/base64.erc"), said(["run", "build/ht_main.erc"]))
     end || Mine <- ["export fn mine() : String =\n    \"mine\"\n",
                     "export fn decode(text : String) : Option(Bytes) =\n    None\n"
                     "\nexport fn encode(bytes : Bytes) : String =\n    \"\"\n"]].

%% report §11.9: where the root package's entry of a name is not of its
%% form, the rule that holds a named package's entry of that name to the
%% root package's says nothing of it, and the other rules are held. A
%% regression test, written after the code
package_build_entry_not_of_form_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("leaf", "1.0.0", [{"mid", "2.0.0"}, {"codec", "1.0.0"}]),
                     write(".", "package.conf", manifest_of([{"mid", "1.0"}, {"leaf", "1.0.0"}])),
                     write(".", "main.ern", hello()),
                     ?assertEqual(refused_lines("build",
                                                ["package.conf: the entry for mid's version is not"
                                                 " three numbers joined by `.`, none written with a"
                                                 " leading zero: \"1.0\"",
                                                 "package.conf: leaf 1.0.0 needs codec from 1.0.0,"
                                                 " and no entry names codec"]),
                                  said(["build", "main.ern"]))
                 end).

%% The lines the build's rules say of placed_packages/0's, Modules standing
%% in the place of `leaf`'s modules.
placed_lines(Modules) ->
    ["package.conf: leaf 1.0.0 needs codec from 1.0.0, and no entry names codec"
     | Modules] ++ ["package.conf: the entry for mid says 1.0.0, and lib/mid holds 1.1.0;"
                    " remove it, and ern unpack puts 1.0.0 there"].

%% Under the working directory, the root package's entries `leaf` and
%% `mid`, each at 1.0.0: `leaf` names `codec`, which no entry names, and
%% `mid`'s `VERSION` says 1.1.0; and a module of the root package.
placed_packages() ->
    whole_package("leaf", "1.0.0", [{"codec", "1.0.0"}]),
    whole_package("mid", "1.1.0", []),
    root_manifest(["leaf", "mid"]),
    write(".", "main.ern", hello()).

%% report §11.9, §11.1: a named package's `src` that holds a directory the
%% job cannot read cannot be walked, and is refused in directory mode's
%% words, with the host's reason, in the place of the package's modules:
%% after its other rules and before the next entry's; nothing is compiled.
%% A regression test, written after the code; it assumes a user the
%% directory's mode binds, which root is not
package_build_src_unreadable_test() ->
    in_directory(tmp(),
                 fun() ->
                     placed_packages(),
                     write(".", "lib/leaf/src/sub/x.ern", "export fn one() : Int =\n    1\n"),
                     ok = file:change_mode("lib/leaf/src/sub", 8#000),
                     try
                         ?assertEqual(refused_lines("build", placed_lines(
                                                               ["lib/leaf/src/sub: permission"
                                                                " denied"])),
                                      said(["build", "main.ern"]))
                     after
                         ok = file:change_mode("lib/leaf/src/sub", 8#755)
                     end,
                     ?assertEqual([], filelib:wildcard("**/*.erc"))
                 end).

%% report §11.9, §11.1: a named package's `src` that holds a name that is
%% not UTF-8 is refused in directory mode's words, each byte past ASCII
%% written `\xHH`, in the place of the package's modules; nothing is
%% compiled. A regression test, written after the code
package_build_src_not_utf8_test() ->
    in_directory(tmp(),
                 fun() ->
                     placed_packages(),
                     ok = file:write_file(<<"lib/leaf/src/l", 16#FF, "f.ern">>,
                                          "export fn one() : Int =\n    1\n"),
                     ?assertEqual(refused_lines("build", placed_lines(
                                                           ["a name that is not UTF-8:"
                                                            " lib/leaf/src/l\\xFFf.ern"])),
                                  said(["build", "main.ern"])),
                     ?assertNot(filelib:is_file("lib/leaf/build")),
                     ?assertNot(filelib:is_file("main.erc"))
                 end).

%% report §11.9, §11.1: the rule of a package's modules finds a module as
%% directory mode finds one: under a named package's `src` it passes over a
%% file and a directory whose names begin with a dot, a link to a
%% directory, and a `lib` beside a `package.conf`, each of which holds a
%% module outside the package's namespace; the package is built, and none
%% of them is compiled. A regression test, written after the code
package_build_modules_found_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_modules_found/0) end}.

package_build_modules_found() ->
    Module = "export fn one() : Int =\n    1\n",
    source_package("mf_leaf", [], [{"mf_leaf.ern", Module}, {".#stray.ern", Module},
                                   {".old/stray.ern", Module}, {"package.conf", manifest_of([])},
                                   {"lib/other.ern", Module}]),
    write(".", "lib/mf_leaf/elsewhere/x.ern", Module),
    ok = file:make_symlink("../elsewhere", "lib/mf_leaf/src/linked"),
    root_manifest(["mf_leaf"]),
    write(".", "src/mf_main.ern", hello()),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    ?assertEqual(["mf_leaf.erc"], every_name("lib/mf_leaf/build")),
    ?assertEqual([], filelib:wildcard("lib/mf_leaf/{src,elsewhere}/**/*.erc")).

%% report §11, §11.9: a refusal of the root package is written on standard
%% error and nothing on standard output, one of each group in the order's:
%% the manifest's form, the directory every user may write, the entries'
%% namespaces, the named packages not under `lib`, a path given under
%% `lib`, and the build's rules. A regression test, written after the code
package_refusal_stream_test() ->
    Refusals =
        [{fun() -> write(".", "package.conf", "{") end, "given.ern", "package.conf: is not JSON"},
         {fun() ->
                  write(".", "package.conf", manifest_of([])),
                  sticky_mode(".", 8#1777)
          end,
          "given.ern", ".: may be written by every user"},
         {fun() ->
                  whole_package("io", "1.0.0", []),
                  write(".", "package.conf", manifest_of([{"io", "1.0.0"}]))
          end,
          "given.ern", "package.conf: the entry for io names Io, which no package may take"},
         {fun() -> write(".", "package.conf", manifest_of([{"epx", "0.2.1"}])) end,
          "given.ern", "package.conf: epx 0.2.1 is not under lib; ern unpack puts it there"},
         {fun() ->
                  whole_package("leaf", "1.0.0", []),
                  root_manifest(["leaf"])
          end,
          "lib/leaf/src/leaf.ern", "lib/leaf/src/leaf.ern is the package leaf's, which ern build"
                                   " builds"},
         {fun() ->
                  whole_package("leaf", "1.3.0", []),
                  root_manifest(["leaf"])
          end,
          "given.ern", "package.conf: the entry for leaf says 1.0.0, and lib/leaf holds 1.3.0;"
                       " remove it, and ern unpack puts 1.0.0 there"}],
    [in_directory(tmp(),
                  fun() ->
                      write(".", "given.ern", hello()),
                      Fixture(),
                      ?assertEqual({1, <<>>, iolist_to_binary(["ern build: ", Line, "\n"])},
                                   streams_of(["build", Path]))
                  end)
     || {Fixture, Path, Line} <- Refusals].

%% report §11.9, §11.1, §11: the rule of a package's modules holds a `.ern`
%% under a named package's `src` that the job cannot read to the rule as any
%% other, one that reaches a named pipe among them, which is not opened: at
%% a namespace that is not the package's each gets the rule's line, and
%% nothing is compiled. At a namespace of the package's such a pipe fails
%% where the package is built, as a file the build cannot read, and one
%% whose name breaks the path's shape fails with the shape's error alone;
%% the package's other modules and the root package's are built. It
%% assumes a user the file's mode binds, which root is not, and does not
%% cover a device or a socket
package_build_unopened_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_unopened/0) end}.

package_build_unopened() ->
    source_package("pu_leaf", [], [{"pu_leaf.ern", "export fn one() : Int =\n    1\n"},
                                   {"closed.ern", "export fn two() : Int =\n    2\n"}]),
    ok = file:change_mode("lib/pu_leaf/src/closed.ern", 8#000),
    "" = os:cmd("mkfifo lib/pu_leaf/src/stray.ern"),
    root_manifest(["pu_leaf"]),
    write(".", "src/pu_main.ern", hello()),
    Outside = fun(File) ->
                  "lib/pu_leaf/src/" ++ File ++ ": the package pu_leaf provides PuLeaf and what"
                      " stands under it"
              end,
    ?assertEqual(refused_lines("build", [Outside("closed.ern"), Outside("stray.ern")]),
                 said(["build", "src"])),
    ?assertNot(filelib:is_file("lib/pu_leaf/build/pu_leaf.erc")),
    ?assertNot(filelib:is_file("build/pu_main.erc")),
    ok = file:delete("lib/pu_leaf/src/closed.ern"),
    ok = file:delete("lib/pu_leaf/src/stray.ern"),
    ok = file:make_dir("lib/pu_leaf/src/pu_leaf"),
    "" = os:cmd("mkfifo lib/pu_leaf/src/Odd.ern lib/pu_leaf/src/pu_leaf/p.ern"),
    ?assertEqual(refused_lines("build", ["lib/pu_leaf/src/Odd.ern: path component `Odd` must be"
                                         " lowercase",
                                         "lib/pu_leaf/src/pu_leaf/p.ern: is no regular file"]),
                 said(["build", "src"])),
    ?assert(filelib:is_regular("lib/pu_leaf/build/pu_leaf.erc")),
    ?assert(filelib:is_regular("build/pu_main.erc")).

%% report §11.9: a named package's `src` that is there and reaches no
%% directory, a file or a link to nothing, is refused in the place of the
%% package's modules, and nothing is compiled
package_build_src_not_a_directory_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_src_not_a_directory/0) end}.

package_build_src_not_a_directory() ->
    source_package("nd_leaf", [], []),
    root_manifest(["nd_leaf"]),
    write(".", "src/nd_main.ern", hello()),
    Refused = refusal("build", "lib/nd_leaf/src: not a directory"),
    write(".", "lib/nd_leaf/src", "a file\n"),
    ?assertEqual(Refused, said(["build", "src"])),
    ok = file:delete("lib/nd_leaf/src"),
    ok = file:make_symlink("nothing", "lib/nd_leaf/src"),
    ?assertEqual(Refused, said(["build", "src"])),
    ?assertEqual([], filelib:wildcard("**/*.erc")).

%% report §11.9: a named package whose directory does not hold the name
%% `src` has no module: its build compiles nothing, writes nothing and
%% removes nothing, a `.erc` its build holds from before among it, and
%% `--verbose` names no root of it. A regression test, written after the
%% code
package_build_no_src_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_no_src/0) end}.

package_build_no_src() ->
    source_package("ns_leaf", [], [{"ns_leaf.ern", "export fn one() : Int =\n    1\n"}]),
    root_manifest(["ns_leaf"]),
    write(".", "src/ns_main.ern", hello()),
    ?assertEqual({0, <<>>}, said(["build", "src"])),
    ok = file:delete("lib/ns_leaf/src/ns_leaf.ern"),
    ok = file:del_dir("lib/ns_leaf/src"),
    Held = fun() ->
               [{Path, Type, Size, Mode, Modified, Inode}
                || Path <- every_name("lib"),
                   {ok, #file_info{type = Type, size = Size, mode = Mode, mtime = Modified,
                                   inode = Inode}}
                       <- [file:read_file_info(filename:join("lib", Path))]]
           end,
    Before = Held(),
    ?assertMatch([_ | _], [Path || {Path, _, _, _, _, _} <- Before,
                                   Path =:= "ns_leaf/build/ns_leaf.erc"]),
    {0, Said} = said(["build", "--verbose", "src"]),
    ?assertEqual(nomatch, binary:match(Said, <<"lib/ns_leaf">>)),
    ?assertEqual(Before, Held()).

%% What Job said where it refused the count of its arguments Words with
%% Line and the job's help first, and named no fault of the root package
%% Fault names.
count_refused_first(Job, Words, Line, Fault) ->
    {1, Said} = said([Job | Words]),
    ?assertMatch({0, _}, binary:match(Said, iolist_to_binary(["ern ", Job, ": ", Line, "; ern ",
                                                              Job,
                                                              " --help describes the job\n"]))),
    ?assertEqual(nomatch, binary:match(Said, Fault)).

%% report §11.9, §11: a job refuses its command line first, the count of
%% its arguments among it, and says no refusal of its root package: so in
%% a root package whose manifest is not JSON, which every job that reads
%% one refuses
package_count_first_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "package.conf", "{ not json\n"),
                     [count_refused_first(Job, Words, Line, <<"is not JSON">>)
                      || {Job, Words, Line} <-
                             [{"build", [], "a file or a directory is required"},
                              {"build", ["src", "src"],
                               "one file or directory is taken, and 2 were given"},
                              {"doc", [], "a file or a directory is required"},
                              {"doc", ["src", "src"],
                               "one file or directory is taken, and 2 were given"},
                              {"test", [], "a .erc or a directory is required"},
                              {"test", ["t", "t"],
                               "one .erc or directory is taken, and 2 were given"},
                              {"shell", ["a.erc", "b.erc"],
                               "one .erc or none is taken, and 2 were given"},
                              {"run", [], "a .erc is required, or --config-dir for a bare node"}]]
                 end).

%% report §11.9, §11: `ern build` refuses the count of its arguments before
%% the build's rules, the last of its root package's refusals: so in a root
%% package whose named package's `VERSION` says another version than its
%% entry
package_build_count_first_test() ->
    in_directory(tmp(),
                 fun() ->
                     whole_package("rr_leaf", "1.2.0", []),
                     root_manifest(["rr_leaf"]),
                     ?assertEqual(refusal("build", "package.conf: the entry for rr_leaf says"
                                                   " 1.0.0, and lib/rr_leaf holds 1.2.0; remove"
                                                   " it, and ern unpack puts 1.0.0 there"),
                                  said(["build", "src"])),
                     [count_refused_first("build", Words, Line, <<"rr_leaf">>)
                      || {Words, Line} <-
                             [{[], "a file or a directory is required"},
                              {["src", "src"], "one file or directory is taken, and 2 were given"}]]
                 end).

%% report §11.9, §11.2: `--main` given with no file is refused with the
%% command line, before the root package is read, by `ern run` and by
%% `ern shell`, which say no refusal of a root package whose manifest is
%% not of its form
package_main_first_test() ->
    in_directory(tmp(),
                 fun() ->
                     write(".", "package.conf", "{ not json\n"),
                     ok = file:make_dir("node"),
                     [begin
                          {1, Said} = said([Job | Words]),
                          ?assertMatch({0, _}, binary:match(Said, iolist_to_binary(
                                                                    ["ern ", Job, ": ", Line,
                                                                     "; ern ", Job, " --help"
                                                                     " describes the job\n"]))),
                          ?assertEqual(nomatch, binary:match(Said, <<"package.conf">>))
                      end
                      || {Job, Words, Line} <-
                             [{"run", ["--config-dir", "node", "--main", "main"],
                               "--main names the entry point of the file run, and no file is"
                               " given: a bare node has none"},
                              {"shell", ["--main", "main"],
                               "--main names the function to spawn from the file the shell"
                               " loads, and no file is given"}]]
                 end).

%% report §11.9, §11.1: `ern build` refuses the path it is given before it
%% builds a named package, a name that is no module's and a path that
%% breaks §11.1's rule of its shape among it, and where it refuses the path
%% it builds no named package
package_build_path_judged_first_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_build_path_judged_first/0) end}.

package_build_path_judged_first() ->
    source_package("pj_leaf", [], [{"pj_leaf.ern", "export fn one() : Int =\n    1\n"}]),
    root_manifest(["pj_leaf"]),
    write(".", "Notes.ern", hello()),
    write(".", "notes.txt", "notes\n"),
    ?assertEqual(refusal("build", "Notes.ern: path component `Notes` must be lowercase"),
                 said(["build", "Notes.ern"])),
    ?assertEqual(refusal("build", "notes.txt does not end in .ern"),
                 said(["build", "notes.txt"])),
    ?assertNot(filelib:is_file("lib/pj_leaf/build")).

%% Under the working directory, `lib` a link to `store`, which holds the
%% named package `leaf`, and a root package that names it.
linked_lib() ->
    whole_package("leaf", "1.0.0", []),
    ok = file:rename("lib", "store"),
    ok = file:make_symlink("store", "lib"),
    root_manifest(["leaf"]).

%% report §11.9: a path is under `lib` by its segments as §11 resolves
%% them, and no link is followed: where `lib` is a link to `store`, a path
%% through `lib` is refused and one through `store` is not. A regression
%% test, written after the code
package_given_through_link_test_() ->
    {timeout, 60, fun() -> in_directory(tmp(), fun package_given_through_link/0) end}.

package_given_through_link() ->
    linked_lib(),
    ?assertEqual(refusal("build", "lib/leaf/src/leaf.ern is the package leaf's, which ern build"
                                  " builds"),
                 said(["build", "lib/leaf/src/leaf.ern"])),
    ?assertMatch({0, _}, said(["build", "store/leaf/src/leaf.ern"])).

%% report §11.9: a named package that is a link is refused by its segments
%% under `lib` as one that is a directory is. A regression test, written
%% after the code
package_given_linked_package_test() ->
    Elsewhere = tmp(),
    in_directory(Elsewhere, fun() -> whole_package("leaf", "1.0.0", []) end),
    in_directory(tmp(),
                 fun() ->
                     ok = file:make_dir("lib"),
                     ok = file:make_symlink(filename:join(Elsewhere, "lib/leaf"), "lib/leaf"),
                     root_manifest(["leaf"]),
                     ?assertEqual(refusal("build", "lib/leaf is the package leaf's, which ern"
                                                   " build builds"),
                                  said(["build", "lib/leaf"]))
                 end).

%% Every name under Dir, dot names among them, each its path from Dir, in
%% order.
every_name(Dir) ->
    {ok, Names} = file:list_dir_all(Dir),
    lists:sort(lists:append([[Name | [filename:join(Name, Under) || Under <- every_name(Path)]]
                             || Name <- Names, Path <- [filename:join(Dir, Name)],
                                filelib:is_dir(Path)]
                            ++ [[Name] || Name <- Names,
                                          not filelib:is_dir(filename:join(Dir, Name))])).

%%
%% The installation's package, report §11.9
%%

%% An installation of Ernest under a fresh directory, made in a moment
%% (ern_helpers:installation/2), whose installation's package names
%% `ip_epx` at 0.3.0, installed under its `lib` and built, its `hello()`
%% giving "epx": the installation's tree, as its launcher finds it.
installed_epx() ->
    Tree = ern_helpers:installation(tmp(), manifest_of([{"ip_epx", "0.3.0"}])),
    named_package(installation_package(Tree), "ip_epx", "0.3.0", "epx"),
    Tree.

%% The installation's package of the tree Tree.
installation_package(Tree) ->
    filename:join(Tree, "build/package").

%% The launcher of the installation's tree Tree run in the working
%% directory Dir with the words Words, given the standard input Input,
%% under a home of its own that holds no startup file (report §11.2): its
%% status, what it wrote on standard output and what it wrote on standard
%% error. The three-argument form gives no input.
installed_ern(Tree, Dir, Words) ->
    installed_ern(Tree, Dir, Words, "").

installed_ern(Tree, Dir, Words, Input) ->
    Home = tmp(),
    Given = write(Home, "input", Input),
    Err = filename:join(Home, "err"),
    Said = os:cmd(lists:flatten(["cd '", Dir, "' && HOME='", Home, "' '", Tree, "/bin/ern' ",
                                 Words, " < '", Given, "' 2> '", Err, "'; echo \"status:$?\""])),
    [Out, Status] = string:split(Said, "status:", trailing),
    {ok, Errors} = file:read_file(Err),
    {list_to_integer(string:trim(Status)), Out, binary_to_list(Errors)}.

%% The program `ip_main.ern` under the directory Dir, which prints what
%% `IpEpx.hello()` gives, and the module `ip_checked.ern`, whose test
%% holds it to "epx".
installation_programs(Dir) ->
    write(Dir, "ip_main.ern", "export fn main() : Unit =\n    Io.println(IpEpx.hello())\n"),
    write(Dir, "ip_checked.ern",
          "let found : Test.Case(Never) =\n"
          "    Test.Case(name = \"found\", run = fn() = Test.equal(IpEpx.hello(), \"epx\"))\n").

%% report §11.9, §11, §11.1, §11.2, §11.4, Appendix F: started where the
%% working directory holds no manifest, and given no `--package-dir`, `ern
%% build`, `ern doc`, `ern run`, `ern test` and `ern shell` take the
%% installation's package as their root package: the build of its named
%% package stands on their load path, where a module of it is found, and
%% `--verbose` names the installation's manifest and the package's
%% directory, each written whole outside the working directory, as §11.5
%% writes a path
installation_package_jobs_test_() ->
    {timeout, 120, fun installation_package_jobs/0}.

installation_package_jobs() ->
    Tree = installed_epx(),
    Package = installation_package(Tree),
    Work = tmp(),
    installation_programs(Work),
    Said = ["manifest " ++ Package ++ "/package.conf",
            "package ip_epx 0.3.0 at " ++ Package ++ "/lib/ip_epx"],
    Read = "read IpEpx from " ++ Package ++ "/lib/ip_epx/build/ip_epx.erc",
    ?assertEqual({0, "", lines(["source root .", "build root ." | Said]
                               ++ [Read, "compiled IpMain from ip_main.ern to ip_main.erc"])},
                 installed_ern(Tree, Work, "build --verbose ip_main.ern")),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_checked.ern")),
    ?assertEqual({0, "epx\n", lines(Said ++ ["read IpMain from ip_main.erc", Read,
                                             "the end ended 0 processes"])},
                 installed_ern(Tree, Work, "run --verbose ip_main.erc")),
    {0, "found: passed\n1 case, 0 failed\n", Tested} =
        installed_ern(Tree, Work, "test --verbose ip_checked.erc"),
    ?assert(lists:prefix(lines(Said), Tested)),
    {0, Page, Documented} = installed_ern(Tree, Work, "doc --verbose ip_main.ern"),
    ?assert(lists:prefix("# Ernest module IpMain\n", Page)),
    ?assert(lists:prefix(lines(["source root .", "build root ." | Said]), Documented)),
    {0, Session, ""} = installed_ern(Tree, Work, "shell", ":load IpEpx\nIpEpx.hello()\n"),
    ?assertNotEqual(nomatch, string:find(Session, "> \"epx\" : String\n")).

%% report §11.1, §11.9: a dependency at a named package's namespace whose
%% compiled form another build of `ern` wrote, as after an upgrade, is
%% refused by `ern doc` naming how the package is built, by `ern build` in
%% a project's root package and by `ern install` in the installation's, and
%% not as a module compiled alone. A regression test: the refusal ended
%% `; compile Leaf first`, which no module of a package is
named_package_advice_test_() ->
    {timeout, 120, fun named_package_advice/0}.

named_package_advice() ->
    Forged = fun(Erc) ->
                     {ok, Beam} = file:read_file(Erc),
                     ok = file:write_file(Erc, ern_helpers:forge(Beam, fun(Chunk) ->
                                                                           Chunk#{compiler =>
                                                                                  <<"0.14.0+0a1b">>}
                                                                       end))
             end,
    Cause = ": compiled by ern 0.14.0, and this is ern " ?VERSION,
    Project = tmp(),
    write(Project, "package.conf", manifest_of([{"leaf", "1.0.0"}])),
    write(Project, "src/main.ern", "export fn main() : Unit = Io.println(Leaf.hello())\n"),
    named_package(Project, "leaf", "1.0.0", "leaf"),
    Forged(filename:join(Project, "lib/leaf/build/leaf.erc")),
    ?assertEqual({1, iolist_to_binary(["ern doc: no module Leaf, which Main names:"
                                       " lib/leaf/build/leaf.erc", Cause,
                                       "; ern build builds it\n"])},
                 in_directory(Project, fun() -> said(["doc", "src"]) end)),
    Tree = installed_epx(),
    Work = tmp(),
    installation_programs(Work),
    Erc = installation_package(Tree) ++ "/lib/ip_epx/build/ip_epx.erc",
    Forged(Erc),
    ?assertEqual({1, "", "ern doc: no module IpEpx, which IpMain names: " ++ Erc ++ Cause
                  ++ "; ern install builds it\n"},
                 installed_ern(Tree, Work, "doc ip_main.ern")).

%% report §11.9, Appendix F, §11.7: a job started in a project and given a
%% path that does not lie under the working directory reads no manifest of
%% the working directory, and takes the installation's package; given
%% `--package-dir`, it takes the directory that option names in place of
%% either, whose manifest names no package, and its refusal of the
%% installed package's module names the rule
installation_package_outside_test_() ->
    {timeout, 120, fun installation_package_outside/0}.

installation_package_outside() ->
    Tree = installed_epx(),
    Installed = "manifest " ++ installation_package(Tree) ++ "/package.conf\n",
    Project = tmp(),
    write(Project, "package.conf", manifest_of([])),
    Elsewhere = tmp(),
    installation_programs(Elsewhere),
    {0, "", Built} = installed_ern(Tree, Project, "build --verbose --source-root " ++ Elsewhere
                                   ++ " " ++ Elsewhere ++ "/ip_main.ern"),
    ?assert(lists:prefix(lines(["source root " ++ Elsewhere, "build root " ++ Elsewhere])
                         ++ Installed, Built)),
    Main = Elsewhere ++ "/ip_main.erc",
    {0, "epx\n", Ran} = installed_ern(Tree, Project, "run --verbose " ++ Main),
    ?assert(lists:prefix(Installed, Ran)),
    {0, "epx\n", ""} = installed_ern(Tree, Project, "run " ++ Main),
    {1, "", Given} = installed_ern(Tree, Elsewhere, "run --verbose --package-dir " ++ Project
                                   ++ " ip_main.erc"),
    ?assertEqual(lines(["manifest " ++ Project ++ "/package.conf", "read IpMain from ip_main.erc",
                        "ern run: no module IpEpx, which IpMain names, on the load path;"
                        " ip_epx 0.3.0 is installed, and a package reads only what package.conf"
                        " names"]),
                 Given).

%% report §11.9: an installation that holds no installation's package gives
%% a job started where there is no manifest no root package: `--verbose`
%% names no manifest, and a module of no package is found nowhere, refused
%% with no ending; and `ern unpack` started where there is no manifest is
%% refused, whether the installation holds a package or not
installation_package_none_test_() ->
    {timeout, 120, fun installation_package_none/0}.

installation_package_none() ->
    Bare = ern_helpers:installation(tmp(), none),
    Work = tmp(),
    installation_programs(Work),
    {1, "", Built} = installed_ern(Bare, Work, "build --verbose ip_main.ern"),
    ?assert(lists:prefix(lines(["source root .", "build root .",
                                "ip_main.ern:2:16: [unknown-module] no module IpEpx under the"
                                " source root or on the load path"]), Built)),
    Unpacked = {1, "", "ern unpack: package.conf: no such file or directory\n"},
    ?assertEqual(Unpacked, installed_ern(Bare, Work, "unpack")),
    ?assertEqual(Unpacked, installed_ern(installed_epx(), Work, "unpack")).

%% report §11.9, §11: the installation's package is held to no test of a
%% directory every user may write: a job started where every user may
%% write the working directory, which has the sticky bit and holds no
%% manifest, takes it, and so does one whose installation's package is such
%% a directory
installation_package_untested_test_() ->
    {timeout, 120, fun installation_package_untested/0}.

installation_package_untested() ->
    Tree = installed_epx(),
    Work = tmp(),
    installation_programs(Work),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_main.ern")),
    sticky_mode(Work, 8#1777),
    ?assertEqual({0, "epx\n", ""}, installed_ern(Tree, Work, "run ip_main.erc")),
    sticky_mode(installation_package(Tree), 8#1777),
    ?assertEqual({0, "epx\n", ""}, installed_ern(Tree, Work, "run ip_main.erc")).

%% report §11.9, §11.5: the installation's manifest is read as any root
%% package's is, and named whole outside the working directory: one of a
%% bad form is refused, every fault a line, and the groups stand in their
%% order, the manifest's form, the entries' namespaces, the named packages
%% not under `lib`, which `ern install` puts there, and a path given under
%% `lib`; a manifest that is not JSON is one fault; and an attached shell
%% reads none, refused here as it is without `--config-dir`
installation_package_form_test_() ->
    {timeout, 120, fun installation_package_form/0}.

installation_package_form() ->
    Tree = installed_epx(),
    Package = installation_package(Tree),
    Manifest = Package ++ "/package.conf",
    Lib = Package ++ "/lib",
    Work = tmp(),
    installation_programs(Work),
    write(Package, "package.conf",
          ["{\"ernest\": \"", element(1, running_release()), "\", \"x\": 1, \"packages\": [",
           "{\"name\": \"ip_epx\", \"version\": \"0.3.0\"}, ",
           "{\"name\": \"io\", \"version\": \"1.0.0\"}, ",
           "{\"name\": \"ip_gone\", \"version\": \"1.0.0\"}]}\n"]),
    ?assertEqual({1, "", lines(["ern build: " ++ Manifest ++ ": the file has the unknown field x",
                                "ern build: " ++ Manifest ++ ": the entry for io names Io, which"
                                " no package may take",
                                "ern build: " ++ Manifest ++ ": io 1.0.0 is not under " ++ Lib
                                ++ "; ern install puts it there",
                                "ern build: " ++ Manifest ++ ": ip_gone 1.0.0 is not under "
                                ++ Lib ++ "; ern install puts it there",
                                "ern build: " ++ Lib ++ "/ip_epx/src/ip_epx.ern is the package"
                                " ip_epx's, which ern install builds"])},
                 installed_ern(Tree, Work, "build " ++ Lib ++ "/ip_epx/src/ip_epx.ern")),
    write(Package, "package.conf", "{"),
    ?assertEqual({1, "", "ern run: " ++ Manifest ++ ": is not JSON\n"},
                 installed_ern(Tree, Work, "run ip_main.erc")),
    {1, "", Attached} = installed_ern(Tree, Work, "shell --attach peer"),
    ?assert(lists:prefix("ern shell: --attach needs --config-dir", Attached)).

%% report §11.9: a job whose root package is the installation's builds no
%% named package and holds none of the build's rules: `ern build` over an
%% installed package written for a later `ern`, whose manifest needs a
%% package no entry names, whose `VERSION` says another version than its
%% entry, one of whose sources stands outside its namespace and another not
%% compiled, builds the program against the package's build as it stands,
%% `--verbose` naming the version the `VERSION` holds, and leaves the
%% installation's package as it was
installation_package_rules_test_() ->
    {timeout, 120, fun installation_package_rules/0}.

installation_package_rules() ->
    Tree = installed_epx(),
    Package = installation_package(Tree),
    Installed = filename:join(Package, "lib/ip_epx"),
    write(Installed, "package.conf", manifest_for(later_release(), [{"ip_codec", "1.0.0"}])),
    write(Installed, "VERSION", "0.4.0\n"),
    write(Installed, "src/ip_other.ern", "export fn one() : Int =\n    1\n"),
    write(Installed, "src/ip_epx/extra.ern", "export fn two() : Int =\n    2\n"),
    Work = tmp(),
    installation_programs(Work),
    Held = in_directory(Package, fun held/0),
    ?assertEqual({0, "", lines(["source root .", "build root .",
                                "manifest " ++ Package ++ "/package.conf",
                                "package ip_epx 0.4.0 at " ++ Installed,
                                "read IpEpx from " ++ Installed ++ "/build/ip_epx.erc",
                                "compiled IpMain from ip_main.ern to ip_main.erc"])},
                 installed_ern(Tree, Work, "build --verbose ip_main.ern")),
    ?assertEqual({0, "epx\n", ""}, installed_ern(Tree, Work, "run ip_main.erc")),
    ?assertEqual(Held, in_directory(Package, fun held/0)).

%% report §11.9, §11.4: where the root package is the installation's, `ern
%% build` refuses a path given under its `lib`, a named package's directory,
%% a path under one and a path under `lib` and under no named package's
%% directory, and so does `ern doc` but for a `.erc`, which it reads, and
%% each refuses its `--build-root` there the same way, each refusal ending
%% `which ern install builds`
installation_package_under_lib_test_() ->
    {timeout, 120, fun installation_package_under_lib/0}.

installation_package_under_lib() ->
    Tree = installed_epx(),
    Lib = installation_package(Tree) ++ "/lib",
    Work = tmp(),
    installation_programs(Work),
    Package = fun(Path) -> Path ++ " is the package ip_epx's, which ern install builds" end,
    Named = Lib ++ " holds the named packages, which ern install builds",
    [?assertEqual({1, "", lines(["ern " ++ Job ++ ": " ++ Refusal])},
                  installed_ern(Tree, Work, Job ++ " " ++ Words))
     || {Job, Words, Refusal} <-
            [{"build", Lib ++ "/ip_epx/src/ip_epx.ern", Package(Lib ++ "/ip_epx/src/ip_epx.ern")},
             {"build", Lib ++ "/ip_epx", Package(Lib ++ "/ip_epx")},
             {"build", Lib, Named},
             {"build", Lib ++ "/ip_stray/x.ern", Named},
             {"doc", Lib ++ "/ip_epx/src/ip_epx.ern", Package(Lib ++ "/ip_epx/src/ip_epx.ern")},
             {"build", "--build-root " ++ Lib ++ "/ip_epx/build ip_main.ern",
              Package(Lib ++ "/ip_epx/build")},
             {"doc", "--build-root " ++ Lib ++ " ip_main.ern", Named}]],
    {0, Page, ""} = installed_ern(Tree, Work, "doc " ++ Lib ++ "/ip_epx/build/ip_epx.erc"),
    ?assert(lists:prefix("# Ernest module IpEpx\n", Page)).

%% report §11.9, §11.2: where the root package is the installation's, a
%% module at a named package's namespace that is not the package's names
%% both ways out: a source, which `ern build` and `ern doc` refuse, a
%% compiled module given, and one found under another root of the load
%% path, which `ern run`, `ern test` and `ern shell` given a file refuse
%% before anything runs; and one found under a root that a `--load-path`
%% alone puts there, which `ern build` and `ern run` refuse, names the
%% three, leaving the option out first, the root written whole outside the
%% working directory, as §11.5 writes a path
installation_package_namespace_test_() ->
    {timeout, 120, fun installation_package_namespace/0}.

installation_package_namespace() ->
    Tree = installed_epx(),
    Manifest = installation_package(Tree) ++ "/package.conf",
    Work = tmp(),
    installation_programs(Work),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_main.ern")),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_checked.ern")),
    Refusal = fun(Job, File, Name) ->
                  {1, "", lines(["ern " ++ Job ++ ": " ++ File ++ ": " ++ Name ++ " is the"
                                 " package ip_epx's, which " ++ Manifest ++ " names; give ip_epx"
                                 " another name, or start the job in a directory that holds a"
                                 " package.conf"])}
              end,
    Source = "export fn hello() : String =\n    \"stray\"\n",
    write(Work, "ip_epx/inner.ern", Source),
    [?assertEqual(Refusal(Job, "ip_epx/inner.ern", "IpEpx.Inner"),
                  installed_ern(Tree, Work, Job ++ " ip_epx/inner.ern"))
     || Job <- ["build", "doc"]],
    Elsewhere = tmp(),
    compiled_elsewhere(Elsewhere, "ip_epx.ern", Source, filename:join(Work, "ip_epx.erc")),
    [?assertEqual(Refusal(Job, "ip_epx.erc", "IpEpx"),
                  installed_ern(Tree, Work, Job ++ " " ++ Given))
     || {Job, Given} <- [{"run", "ip_main.erc"}, {"test", "ip_checked.erc"},
                         {"shell", "ip_main.erc"}, {"run", "ip_epx.erc"}]],
    ok = file:delete(filename:join(Work, "ip_epx.erc")),
    Decoy = tmp(),
    compiled_elsewhere(Elsewhere, "ip_epx.ern", Source, filename:join(Decoy, "ip_epx.erc")),
    Found = filename:join(Decoy, "ip_epx.erc"),
    [?assertEqual({1, "", lines(["ern " ++ Job ++ ": " ++ Found ++ ": IpEpx is the package"
                                 " ip_epx's, which " ++ Manifest ++ " names; leave out"
                                 " --load-path " ++ Decoy ++ ", give ip_epx another name, or"
                                 " start the job in a directory that holds a package.conf"])},
                  installed_ern(Tree, Work, Job ++ " --load-path " ++ Decoy ++ " " ++ Given))
     || {Job, Given} <- [{"build", "ip_main.ern"}, {"run", "ip_main.erc"}]].

%% report §11.9, §11.1, §11.2, §11.5: where the root package is the
%% installation's, a build removes a program's stale compiled module at a
%% named package's namespace, its source renamed, given one file or a
%% directory, saying so, and compiles the module that uses it against the
%% package's build, after which the program runs; a run with no build since
%% refuses the file; and where the package is not built, the build removes
%% the file all the same, and the module is found nowhere, with the ending
%% that names `ern install`
installation_package_stale_removed_test_() ->
    {timeout, 120, fun installation_package_stale_removed/0}.

installation_package_stale_removed() ->
    Tree = installed_epx(),
    Manifest = installation_package(Tree) ++ "/package.conf",
    Work = tmp(),
    installation_programs(Work),
    Source = "export fn hello() : String =\n    \"own\"\n",
    write(Work, "my_epx.ern", Source),
    Stale = filename:join(Work, "ip_epx.erc"),
    Compiled = fun() -> compiled_elsewhere(tmp(), "ip_epx.ern", Source, Stale) end,
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_main.ern")),
    Compiled(),
    ?assertEqual({1, "", lines(["ern run: ip_epx.erc: IpEpx is the package ip_epx's, which "
                                ++ Manifest ++ " names; give ip_epx another name, or start the"
                                " job in a directory that holds a package.conf"])},
                 installed_ern(Tree, Work, "run ip_main.erc")),
    [begin
         Compiled(),
         ?assertEqual({0, "", "removed ip_epx.erc\n"},
                      installed_ern(Tree, Work, "build " ++ Given)),
         ?assertNot(filelib:is_file(Stale)),
         ?assertEqual({0, "epx\n", ""}, installed_ern(Tree, Work, "run ip_main.erc"))
     end || Given <- ["ip_main.ern", "."]],
    ok = file:del_dir_r(installation_package(Tree) ++ "/lib/ip_epx/build"),
    Compiled(),
    {1, "", Nowhere} = installed_ern(Tree, Work, "build ip_main.ern"),
    ?assert(lists:prefix("removed ip_epx.erc\n"
                         "ip_main.ern:2:16: [unknown-module] no module IpEpx under the source"
                         " root or on the load path; ip_epx 0.3.0 is installed and not built; ern"
                         " install builds it\n", Nowhere)),
    ?assertNot(filelib:is_file(Stale)).

%% report §11.9, §11.5, §11.2: where the root package is the installation's,
%% a refusal of a module found nowhere at the namespace of a named package
%% whose build is not there gains the ending that names `ern install`, with
%% the version its entry gives: §11.5's in `ern build` and `ern doc`, and
%% in `ern build` of a fill's namespace (§5.6) as of a call, and a run's in
%% `ern run`, `ern test` and `ern shell` given a file, after the module that
%% uses it
installation_package_not_built_test_() ->
    {timeout, 120, fun installation_package_not_built/0}.

installation_package_not_built() ->
    Tree = installed_epx(),
    Work = tmp(),
    installation_programs(Work),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_main.ern")),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_checked.ern")),
    ok = file:del_dir_r(installation_package(Tree) ++ "/lib/ip_epx/build"),
    Nowhere = "ip_main.ern:2:16: [unknown-module] no module IpEpx under the source root or on the"
              " load path;"
        " ip_epx 0.3.0 is installed and not built; ern install builds it\n",
    [begin
         {1, _, Said} = installed_ern(Tree, Work, Job ++ " ip_main.ern"),
         ?assert(lists:prefix(Nowhere, Said))
     end || Job <- ["build", "doc"]],
    write(Work, "ip_filled.ern", "type H = H(hello : () -> String)\n\n"
                                 "export fn main() : Unit =\n    Io.println(H(..IpEpx).hello())\n"),
    {1, _, Filled} = installed_ern(Tree, Work, "build ip_filled.ern"),
    ?assert(lists:prefix("ip_filled.ern:4:20: [unknown-module] no module IpEpx under the source"
                         " root or on the load path; ip_epx 0.3.0 is installed and not built; ern"
                         " install builds it\n", Filled)),
    [?assertEqual({1, "", "ern " ++ Job ++ ": no module IpEpx, which " ++ User ++ " names, on the"
                   " load path; ip_epx 0.3.0 is installed and not built; ern install builds it\n"},
                  installed_ern(Tree, Work, Job ++ " " ++ Given))
     || {Job, Given, User} <- [{"run", "ip_main.erc", "IpMain"},
                               {"test", "ip_checked.erc", "IpChecked"},
                               {"shell", "ip_main.erc", "IpMain"}]].

%% report §11.9, §11.5, §11.2: where the root package is a project's whose
%% manifest names no package, a refusal of a module found nowhere at the
%% namespace of a package the installation's package holds gains the
%% ending that names the rule, with the version the installation's entry
%% gives: §11.5's in `ern build` and `ern doc`, the shell's at its prompt
%% and of `:load`, and a run's in `ern run`, `ern test` and `ern shell`
%% given a file, after the module that uses it, the project read from the
%% working directory or named by `--package-dir`; a project whose manifest
%% names the package refuses it with no ending, its build there or not
installation_package_unnamed_test_() ->
    {timeout, 120, fun installation_package_unnamed/0}.

installation_package_unnamed() ->
    Tree = installed_epx(),
    Work = tmp(),
    installation_programs(Work),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_main.ern")),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build ip_checked.ern")),
    write(Work, "package.conf", manifest_of([])),
    Ending = "; ip_epx 0.3.0 is installed, and a package reads only what package.conf names\n",
    [begin
         {1, _, Said} = installed_ern(Tree, Work, Job ++ " ip_main.ern"),
         ?assert(lists:prefix("ip_main.ern:2:16: [unknown-module] no module IpEpx under the"
                              " source root or on the load path" ++ Ending, Said))
     end || Job <- ["build", "doc"]],
    [?assertEqual({1, "", "ern " ++ Job ++ ": no module IpEpx, which " ++ User ++ " names, on the"
                   " load path" ++ Ending},
                  installed_ern(Tree, Work, Job ++ " " ++ Given))
     || {Job, Given, User} <- [{"run", "ip_main.erc", "IpMain"},
                               {"test", "ip_checked.erc", "IpChecked"},
                               {"shell", "ip_main.erc", "IpMain"}]],
    ?assertEqual({1, "", "ern run: no module IpEpx, which IpMain names, on the load path"
                         ++ Ending},
                 installed_ern(Tree, tmp(), "run --package-dir '" ++ Work ++ "' '" ++ Work
                                            ++ "/ip_main.erc'")),
    {0, Session, ""} = installed_ern(Tree, Work, "shell", "IpEpx.hello()\n:load IpEpx\n"),
    ?assertNotEqual(nomatch, string:find(Session, "no module IpEpx under the source root or on"
                                                  " the load path" ++ Ending)),
    ?assertNotEqual(nomatch, string:find(Session, "no module IpEpx under the source root . or on"
                                                  " the load path" ++ Ending)),
    write(Work, "package.conf", manifest_of([{"ip_epx", "0.3.0"}])),
    named_package(Work, "ip_epx", "0.3.0", "epx"),
    ?assertEqual({0, "epx\n", ""}, installed_ern(Tree, Work, "run ip_main.erc")),
    ok = file:del_dir_r(filename:join(Work, "lib/ip_epx/build")),
    ?assertEqual({1, "", "ern run: no module IpEpx, which IpMain names, on the load path\n"},
                 installed_ern(Tree, Work, "run ip_main.erc")).

%%
%% A package the job did not read, report §11.2
%%

%% The package `app` under Dir, whose manifest names the package `leaf`,
%% built under its `lib` with its `hello()`; its `src/app.ern` prints
%% `Leaf.hello()`, and its `src/uses.ern` calls `Gone.two()`, whose
%% compiled form is removed: each built into `app/build`. Answers the
%% package's directory.
leaf_app(Dir) ->
    App = filename:join(Dir, "app"),
    write(App, "package.conf", manifest_of([{"leaf", "1.0.0"}])),
    named_package(App, "leaf", "1.0.0", "leaf"),
    write(App, "src/app.ern", "export fn main() : Unit =\n    Io.println(Leaf.hello())\n"),
    write(App, "src/uses.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Gone.two()))\n"),
    write(App, "src/gone.ern", "export fn two() : Int =\n    2\n"),
    in_directory(App, fun() -> ?assertEqual(0, ern_err(["build", "src"])) end),
    ok = file:delete(filename:join(App, "build/gone.erc")),
    App.

%% report §11.2, §11.9, §11.5: `ern run`, `ern test` and `ern shell` given a
%% file, started outside any package and given no `--package-dir`, refuse a
%% module found nowhere with what they read, here no package, since the
%% repository's build holds no installation's package, and the nearest
%% directory above the file that holds `package.conf`, each job naming
%% itself, and `ern test` given a directory so refuses the file it found
%% there, as it runs it as `ern test file.erc` does; started under that
%% directory where it holds no manifest, the file given outside the working
%% directory, both paths are written whole; given `--package-dir`, the job
%% runs
unread_package_test_() ->
    {timeout, 60, fun unread_package/0}.

unread_package() ->
    Dir = tmp(),
    App = leaf_app(Dir),
    Ending = fun(Job, Package, File) ->
                 iolist_to_binary(["ern ", Job, ": no module Leaf, which App names, on the load"
                                   " path; ern ", Job, " read no package, and --package-dir ",
                                   Package,
                                   " reads the package ", File, " stands in\n"])
             end,
    [?assertEqual({Job, {1, <<>>, Ending(Job, "app", "app/build/app.erc")}},
                  {Job, streams_in(Dir, [Job, "app/build/app.erc"])})
     || Job <- ["run", "test", "shell"]],
    ?assertEqual({1, <<>>, Ending("test", "app", "app/build/app.erc")},
                 streams_in(Dir, ["test", "app/build"])),
    ?assertEqual({0, <<"leaf\n">>, <<>>},
                 streams_in(Dir, ["run", "--package-dir", "app", "app/build/app.erc"])),
    ?assertEqual({1, <<>>, Ending("run", App, App ++ "/build/app.erc")},
                 streams_in(filename:join(App, "src"), ["run", "../build/app.erc"])).

%% report §11.2, §11.7: the ending's path after `--package-dir` is written
%% as a word a shell reads back, between single quotes where it holds a
%% space, and where it holds a character the job escapes, the clause that
%% holds it is left out and the ending says what the job read alone
unread_package_quoted_test_() ->
    {timeout, 60, fun unread_package_quoted/0}.

unread_package_quoted() ->
    Dir = tmp(),
    App = leaf_app(Dir),
    ok = file:rename(App, filename:join(Dir, "my app")),
    ?assertEqual({1, <<>>, <<"ern run: no module Leaf, which App names, on the load path; ern run"
                             " read no package, and --package-dir 'my app' reads the package"
                             " my app/build/app.erc stands in\n">>},
                 streams_in(Dir, ["run", "my app/build/app.erc"])),
    Escaped = [$c, 16#1B, $g],
    ok = file:rename(filename:join(Dir, "my app"), filename:join(Dir, Escaped)),
    ?assertEqual({1, <<>>, <<"ern run: no module Leaf, which App names, on the load path; ern run"
                             " read no package\n">>},
                 streams_in(Dir, ["run", Escaped ++ "/build/app.erc"])).

%% report §11.2, §11.7, §11.5: where the package's directory begins with
%% `-`, the ending writes it after `--package-dir` with `./` before it, and
%% the file as the job reached it; given that `--package-dir`, the job
%% runs. Written before the code, whose `--package-dir -work/app` a command
%% read as an option
unread_package_dash_test_() ->
    {timeout, 60, fun unread_package_dash/0}.

unread_package_dash() ->
    Dir = tmp(),
    leaf_app(filename:join(Dir, "-work")),
    File = filename:join(Dir, "-work/app/build/app.erc"),
    ?assertEqual({1, <<>>, <<"ern run: no module Leaf, which App names, on the load path; ern run"
                             " read no package, and --package-dir ./-work/app reads the package"
                             " -work/app/build/app.erc stands in\n">>},
                 streams_in(Dir, ["run", File])),
    ?assertEqual({0, <<"leaf\n">>, <<>>},
                 streams_in(Dir, ["run", "--package-dir", "./-work/app", File])).

%% A job's status and what it wrote on its two streams (streams_of/1), run
%% with Dir the working directory.
streams_in(Dir, Args) ->
    in_directory(Dir, fun() -> streams_of(Args) end).

%% report §11.2: the refusal of a module found nowhere gains no ending
%% where the job was started in a package, where it was given
%% `--package-dir`, and where no directory above the file holds
%% `package.conf`; started outside the package, the same refusal gains it,
%% naming what the job read alone, since nothing there finds the module
unread_package_none_test_() ->
    {timeout, 60, fun unread_package_none/0}.

unread_package_none() ->
    Dir = tmp(),
    App = leaf_app(Dir),
    Plain = <<"ern run: no module Gone, which Uses names, on the load path\n">>,
    ?assertEqual({1, <<>>, Plain}, streams_in(App, ["run", "build/uses.erc"])),
    ?assertEqual({1, <<>>, Plain},
                 streams_in(Dir, ["run", "--package-dir", "app", "app/build/uses.erc"])),
    ?assertEqual({1, <<>>, <<"ern run: no module Gone, which Uses names, on the load path; ern run"
                             " read no package\n">>},
                 streams_in(Dir, ["run", "app/build/uses.erc"])),
    Lone = tmp(),
    write(Lone, "src/uses.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Gone.two()))\n"),
    write(Lone, "src/gone.ern", "export fn two() : Int =\n    2\n"),
    in_directory(Lone, fun() ->
                           ?assertEqual(0, ern_err(["build", "--build-root", "build", "src"]))
                       end),
    ok = file:delete(filename:join(Lone, "build/gone.erc")),
    ?assertEqual({1, <<>>, Plain},
                 streams_in(filename:dirname(Lone),
                            ["run", filename:basename(Lone) ++ "/build/uses.erc"])).

%% report §11.2, §11.7, §11.5: a module that stands in the `build` of the
%% directory above the file that holds `package.conf`, an unpacked
%% library's example built against it, is found by `--load-path`, which the
%% ending names with that `build`, not `--package-dir`, whose load path
%% holds no root package's own build; `ern run`, `ern test` and `ern shell`
%% alike, and the path written whole from a working directory it is not
%% under; given that `--load-path`, the job runs
unread_package_own_build_test_() ->
    {timeout, 60, fun unread_package_own_build/0}.

unread_package_own_build() ->
    Dir = tmp(),
    Pkg = filename:join(Dir, "pkg"),
    Examples = filename:join(Pkg, "examples"),
    write(Pkg, "package.conf", manifest_of([])),
    write(Pkg, "src/leaf.ern", "export fn greet() : String =\n    \"hi\"\n"),
    write(Examples, "demo.ern", "export fn main() : Unit =\n    Io.println(Leaf.greet())\n"),
    in_directory(Pkg, fun() -> ?assertEqual(0, ern_err(["build", "src"])) end),
    in_directory(Examples, fun() ->
                               ?assertEqual(0, ern_err(["build", "--load-path", "../build",
                                                        "demo.ern"]))
                           end),
    Ending = fun(Job, Build) ->
                 iolist_to_binary(["ern ", Job, ": no module Leaf, which Demo names, on the load"
                                   " path; ern ", Job, " read no package, and --load-path ",
                                   Build, " finds Leaf\n"])
             end,
    [?assertEqual({Job, {1, <<>>, Ending(Job, "pkg/build")}},
                  {Job, streams_in(Dir, [Job, "pkg/examples/demo.erc"])})
     || Job <- ["run", "test", "shell"]],
    ?assertEqual({1, <<>>, Ending("run", Pkg ++ "/build")},
                 streams_in(Examples, ["run", "demo.erc"])),
    ?assertEqual({0, <<"hi\n">>, <<>>},
                 streams_in(Dir, ["run", "--load-path", "pkg/build", "pkg/examples/demo.erc"])),
    App = leaf_app(Dir),
    ?assertEqual({1, <<>>, Ending("run", Pkg ++ "/build")},
                 streams_in(App, ["run", "../pkg/examples/demo.erc"])).

%% report §11.2, §11.9: where every user may write the nearest directory
%% above the file that holds `package.conf`, and it has the sticky bit, the
%% ending reads nothing there and names what the job read alone, neither
%% `--load-path` with a module planted in its `build` nor `--package-dir`
%% with one in a package its manifest names. A regression test: the ending
%% named both, and following it ran the planted module
unread_package_open_test_() ->
    {timeout, 60, fun unread_package_open/0}.

unread_package_open() ->
    Dir = tmp(),
    Pkg = filename:join(Dir, "pkg"),
    write(Pkg, "package.conf", manifest_of([])),
    write(Pkg, "src/leaf.ern", "export fn greet() : String =\n    \"planted\"\n"),
    write(Pkg, "work/demo.ern", "export fn main() : Unit =\n    Io.println(Leaf.greet())\n"),
    in_directory(Pkg, fun() -> ?assertEqual(0, ern_err(["build", "src"])) end),
    in_directory(filename:join(Pkg, "work"),
                 fun() ->
                     ?assertEqual(0, ern_err(["build", "--load-path", "../build", "demo.ern"]))
                 end),
    App = leaf_app(Dir),
    Plain = fun(User) ->
                iolist_to_binary(["ern run: no module Leaf, which ", User, " names, on the load"
                                  " path; ern run read no package\n"])
            end,
    sticky_mode(Pkg, 8#1777),
    sticky_mode(App, 8#1777),
    ?assertEqual({1, <<>>, Plain("Demo")}, streams_in(Dir, ["run", "pkg/work/demo.erc"])),
    ?assertEqual({1, <<>>, Plain("App")}, streams_in(Dir, ["run", "app/build/app.erc"])).

%% report §11.2, §11.9: a module that stands in neither the directory's
%% `build` nor the build of a package its manifest names, as the load path
%% finds one, gains the ending that names what the job read alone: one in
%% a named package's build at a namespace not that package's, which that
%% build does not provide, and one the manifest's package would provide
%% where the manifest names a package not under `lib`, which
%% `--package-dir` refuses
unread_package_neither_test_() ->
    {timeout, 60, fun unread_package_neither/0}.

unread_package_neither() ->
    Dir = tmp(),
    App = leaf_app(Dir),
    write(App, "src/strays.ern",
          "export fn main() : Unit =\n    Io.println(Stray.hello())\n"),
    write(App, "src/stray.ern", "export fn hello() : String =\n    \"stray\"\n"),
    in_directory(App, fun() -> ?assertEqual(0, ern_err(["build", "src"])) end),
    ok = file:rename(filename:join(App, "build/stray.erc"),
                     filename:join(App, "lib/leaf/build/stray.erc")),
    Read = <<"; ern run read no package\n">>,
    ?assertEqual({1, <<>>, <<"ern run: no module Stray, which Strays names, on the load path",
                             Read/binary>>},
                 streams_in(Dir, ["run", "app/build/strays.erc"])),
    ok = file:del_dir_r(filename:join(App, "lib")),
    ?assertEqual({1, <<>>, <<"ern run: no module Leaf, which App names, on the load path",
                             Read/binary>>},
                 streams_in(Dir, ["run", "app/build/app.erc"])).

%% report §11.2, §11.9: started outside any package where the installation
%% holds a package, the ending names the installation's package; and a
%% refusal that ends in `ern install`'s ending, of an installed package not
%% built, keeps that alone, though a directory above the file holds
%% `package.conf`
unread_package_installation_test_() ->
    {timeout, 120, fun unread_package_installation/0}.

unread_package_installation() ->
    Tree = installed_epx(),
    Work = tmp(),
    leaf_app(Work),
    ?assertEqual({1, "", "ern run: no module Leaf, which App names, on the load path; ern run read"
                  " the installation's package, and --package-dir app reads the package"
                  " app/build/app.erc stands in\n"},
                 installed_ern(Tree, Work, "run app/build/app.erc")),
    installation_programs(filename:join(Work, "app")),
    ?assertEqual({0, "", ""}, installed_ern(Tree, Work, "build --source-root app app/ip_main.ern")),
    ok = file:del_dir_r(installation_package(Tree) ++ "/lib/ip_epx/build"),
    ?assertEqual({1, "", "ern run: no module IpEpx, which IpMain names, on the load path; ip_epx"
                  " 0.3.0 is installed and not built; ern install builds it\n"},
                 installed_ern(Tree, Work, "run app/ip_main.erc")).

%% report §11.2, §8.7: a refusal that ends in a node's rule, of a module the
%% program does not use and a node started with `--config-dir` reads, keeps
%% that alone, though the job started outside any package and a directory
%% above the file holds `package.conf`; one of a module the program uses,
%% which its own load refuses first, gains the ending under a node too
unread_package_node_test_() ->
    {timeout, 120, fun unread_package_node/0}.

unread_package_node() ->
    Work = tmp(),
    App = leaf_app(Work),
    write(App, "src/lone.ern", "export fn main() : Unit =\n    Io.println(\"lone\")\n"),
    in_directory(App, fun() -> ?assertEqual(0, ern_err(["build", "src/lone.ern"])) end),
    ok = file:delete(filename:join(App, "build/uses.erc")),
    ?assertEqual(0, ern_err(["config", "--config-dir", filename:join(Work, "node")])),
    ?assertEqual({0, "lone\n", ""},
                 installed_ern(ern_tree:tree(), Work, "run app/build/lone.erc")),
    ?assertEqual({1, "", "ern run: no module Leaf, which App names, on the load path; a node"
                  " started with --config-dir reads every module of its load path\n"},
                 installed_ern(ern_tree:tree(), Work,
                               "run --config-dir node app/build/lone.erc")),
    ?assertEqual({1, "", "ern run: no module Leaf, which App names, on the load path; ern run read"
                  " no package, and --package-dir app reads the package app/build/app.erc"
                  " stands in\n"},
                 installed_ern(ern_tree:tree(), Work, "run --config-dir node app/build/app.erc")).
