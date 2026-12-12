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
    Stdlib = filelib:wildcard(filename:join([Tree, "src", "stdlib", "*.ern"])),
    Libraries = filelib:wildcard(filename:join([Tree, "src", "libs", "*", "*.ern"])),
    ?assertNotEqual([], Stdlib),
    ?assertNotEqual([], Libraries),
    Documented = [documented(["doc", File]) || File <- Stdlib]
        ++ [documented(["doc", "--source-root", filename:dirname(File), File])
            || File <- Libraries],
    ?assertEqual([], [Failed || {_, Status, _} = Failed <- Documented, Status =/= 0]).

%% A job's words, its status and what it wrote on standard error, the code
%% path as it was before the job.
documented(Words) ->
    Path = code:get_path(),
    Device = ern_helpers:device(),
    try ern_cli:ern(Words, Device) of
        Status -> {lists:last(Words), Status, ern_helpers:device_bytes(Device)}
    after
        [code:del_path(Added) || Added <- code:get_path() -- Path]
    end.
