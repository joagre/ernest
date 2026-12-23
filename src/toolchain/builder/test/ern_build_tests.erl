%% Report §11.1, §11.4: the builder's build of a module alone, through the
%% job a user runs. The jobs themselves are ern_cli_tests'.
-module(ern_build_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.4, §11.1, §9.6: `ern doc` of each module of the standard
%% library and of each library, given its file, writes its page: the module
%% is compiled alone against the library's build, and its code calls what
%% its forms name in a module its source names nowhere, a member supplied
%% at a prelude type among it, `Int.compare` for `List.sortBy`'s
%% requirement in process.ern. A regression test: `ern doc
%% src/stdlib/process.ern` stopped with an internal error, the link
%% placing no `Int.compare` in a unit
every_module_documented_alone_test_() ->
    {timeout, 300, fun every_module_documented_alone/0}.

every_module_documented_alone() ->
    Tree = ern_tree:tree(),
    Stdlib = modules(filename:join([Tree, "src", "stdlib", "*.ern"])),
    Libraries = modules(filename:join([Tree, "src", "libs", "*", "*.ern"])),
    ?assertNotEqual([], Stdlib),
    ?assertNotEqual([], Libraries),
    Documented = [ran(["doc", File]) || File <- Stdlib]
        ++ [ran(["doc", "--source-root", filename:dirname(File), File])
            || File <- Libraries],
    ?assertEqual([], [Failed || {_, Status, _} = Failed <- Documented, Status =/= 0]).

%% report §11.1: the modules the pattern Wildcard finds, passing over a
%% file whose name begins with a dot, as directory mode does, an editor's
%% lock file `.#path.ern` among them.
modules(Wildcard) ->
    [File || File <- filelib:wildcard(Wildcard), hd(filename:basename(File)) =/= $.].

%% A job's words, its status and what it wrote on standard error, the code
%% path as it was before the job.
ran(Words) ->
    Path = code:get_path(),
    Device = ern_helpers:device(),
    try ern_cli:ern(Words, Device) of
        Status -> {lists:last(Words), Status, ern_helpers:device_bytes(Device)}
    after
        [code:del_path(Added) || Added <- code:get_path() -- Path]
    end.

%% report §11.1: a module depends on each module that declares a type the
%% interface of a module it depends on names, and the refusal of one whose
%% .erc is missing names the module that names it, by its source or, here,
%% by its interface: `Top` names `A` alone, whose interface names `B`. A
%% regression test: the refusal named `Top`
missing_interface_dependency_names_its_namer_test() ->
    ern_helpers:tmp("ern_build_", fun(Dir) ->
        ern_helpers:write(Dir, "b.ern", "export type T = T(Int)\n"),
        ern_helpers:write(Dir, "a.ern", "export fn f() : B.T = B.T(1)\n"),
        Top = ern_helpers:write(Dir, "top.ern", ["export fn main() : Unit =",
                                                 " { let x = A.f(); Io.println(\"ok\") }\n"]),
        ?assertMatch({_, 0, <<>>}, ran(["build", Dir])),
        ok = file:delete(filename:join(Dir, "b.erc")),
        {_, Status, Said} = ran(["build", "--source-root", Dir, Top]),
        ?assertEqual(1, Status),
        ?assertMatch(<<"ern build: no module B, which A names: ", _/binary>>, Said),
        ?assertMatch({_, _}, binary:match(Said, <<"b.erc: no such file or directory;"
                                                  " compile B first\n">>))
    end).

%% report §11.1: a directory's build holds one module's parse at a time,
%% and not the tree's: it parses every module to find what it uses, keeps
%% none of its declarations, and parses a module again at its turn. Each
%% module is a private table of 500 numbers behind one small export, so
%% that its parse is many times its interface, and the fresh build of
%% sixteen holds at its most under four parses of such a module more than
%% the build of one, where holding every parse would hold fifteen more.
%%
%% The measure is in parses, and not a share of the build of one, which
%% holds the module's check and emit beside its parse: each is sampled at
%% the collections the builder's heap happens to need, which fall elsewhere
%% on a module's turn from one run to the next, as the host's file
%% server's replies land, so that the most held swings by over a parse
%% between runs of the same build. A regression test, seen to fail without
%% the mend: the build held every module's parse until it ended, about
%% twenty parses more; and, measured as a share, it failed two runs in
%% eight with the mend, on a swing.
build_holds_one_parse_test_() ->
    {timeout, 60, fun() ->
                      Held = fun(Dir) ->
                                     %% the first build of the host loads
                                     %% what every build after it shares
                                     _ = held(filename:join(Dir, "first"), 1),
                                     {held(filename:join(Dir, "one"), 1),
                                      held(filename:join(Dir, "sixteen"), 16)}
                             end,
                      {One, Sixteen} = ern_helpers:tmp("ern_build_", Held),
                      {ok, Parse} = ern_parser:parse_string(iolist_to_binary(table_module())),
                      Words = erts_debug:flat_size(Parse),
                      ?assertEqual([], [{One, Sixteen, Words} || Sixteen - One >= 4 * Words])
                  end}.

%% The source of a module of the build above: a private table of 500
%% numbers and the one function it exports.
table_module() ->
    Table = lists:join(",\n    ", [lists:join(", ", [integer_to_list(Row * 20 + Column)
                                                     || Column <- lists:seq(1, 20)])
                                   || Row <- lists:seq(0, 24)]),
    ["fn table() : List(Int) =\n    [", Table, "]\n\n",
     "export fn total() : Int =\n"
     "    List.foldLeft(table(), 0, fn(sum, n) = sum + n)\n"].

%% The most words a fresh build of Count such modules under Tree holds at
%% a collection, its stack among them, built in a process whose every
%% collection is a full one (`fullsweep_after` 0), so that each counts all
%% it holds, which the host's trace of its collections reads.
held(Tree, Count) ->
    [ern_helpers:write(Tree, "src/m" ++ integer_to_list(Index) ++ ".ern", table_module())
     || Index <- lists:seq(1, Count)],
    Self = self(),
    Builder = spawn_opt(fun() ->
                                receive build -> ok end,
                                Status = ern_build:compile("ern build",
                                                           [{build_root,
                                                             filename:join(Tree, "build")}],
                                                           filename:join(Tree, "src"),
                                                           ern_helpers:device()),
                                Self ! {built, self(), Status}
                        end, [{fullsweep_after, 0}]),
    1 = erlang:trace(Builder, true, [garbage_collection]),
    Builder ! build,
    most_held(Builder, 0).

%% The most words the builder held after a collection, its stack among
%% them, once its build has answered, every module compiled; a wait in a
%% test's code, the host's to the deadlock detector.
most_held(Builder, Most) ->
    receive
        {trace, Builder, gc_major_end, Info} ->
            {heap_size, Heap} = lists:keyfind(heap_size, 1, Info),
            {stack_size, Stack} = lists:keyfind(stack_size, 1, Info),
            most_held(Builder, max(Most, Heap + Stack));
        {trace, Builder, _, _} ->
            most_held(Builder, Most);
        {built, Builder, Status} ->
            ?assertEqual(0, Status),
            Most
    end.

%% report §11.1: the modules a module's source names are found in time
%% that grows with the source and not with its square: a function whose
%% body is a chain of `+` of its parameter, of 2,000 operands and of
%% 8,000, names no module, and at four times the operands the words the
%% host allocates finding so are under eight times as many. A regression
%% test: each node's references were joined by copying those of the nodes
%% before it, so the work grew about N times.
references_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      One = naming_allocated(2000),
                      Four = naming_allocated(8000),
                      ?assert(Four < 8 * One)
                  end}.

%% The words allocated finding the modules a function names whose body is
%% a chain of `+` of its parameter, of Count operands after the first.
naming_allocated(Count) ->
    {ok, Declarations} = ern_parser:parse_string(["fn f(x : Int) : Int =\n    x",
                                                  lists:duplicate(Count, "\n        + x"),
                                                  "\n"]),
    Named = ern_build:compiled_dependencies(ern_build:load_path_of([])),
    ern_helpers:allocated(fun() -> ?assertEqual([], Named(['M'], Declarations)) end).

%% report §11.5: a file's diagnostics are written in time that grows with
%% their count and the file's size, and not with the two multiplied: a
%% module of 1,000 functions each refused and one of 4,000, whose build at
%% four times the errors counts under eight times the reductions. A
%% regression test: each diagnostic decoded and split the whole source, so
%% the work grew about sixteen times.
diagnostics_without_a_square_test_() ->
    {timeout, 120, fun() ->
                           One = refused_reductions(1000),
                           ?assert(refused_reductions(4000) < 8 * One)
                   end}.

%% The reductions of a build of a module of Count functions, each refused,
%% its diagnostics written to a device that keeps them.
refused_reductions(Count) ->
    ern_helpers:tmp("ern_build_", fun(Dir) ->
        File = ern_helpers:write(Dir, "many.ern",
                                 [[["fn f", integer_to_list(Index), "() : Int =\n",
                                    "    \"text\"\n\n"] || Index <- lists:seq(1, Count)],
                                  "export fn main() : Unit = Unit\n"]),
        Device = ern_helpers:device(),
        {reductions, Before} = erlang:process_info(self(), reductions),
        Status = ern_build:compile("ern build", [{source_root, Dir}], File, Device),
        {reductions, After} = erlang:process_info(self(), reductions),
        Written = ern_helpers:device_bytes(Device),
        ?assertEqual({1, Count}, {Status, length(binary:matches(Written, <<"[type-mismatch]">>))}),
        After - Before
    end).
