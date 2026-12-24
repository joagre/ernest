%% `ern unpack` (report §11.9): the job run whole, `Ernest.Unpack` over its
%% host half `src/shell/ern_unpack.erl`, in a root package of the test's
%% own, over archives the tests write themselves, header by header, so that
%% a hostile one needs no tool.
-module(ern_unpack_tests).

%% An archive of members given header by header, which the tests of `ern
%% install` write too (ern_installation_tests).
-export([archive/1]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%%
%% What is unpacked
%%

%% report §11.9, Appendix E.17: an archive unpacked as `lib/leaf`: its
%% files, a directory a member stands in that is no member, an empty
%% directory, a file its owner may run, which whoever may read it may run,
%% and one it may not, a set-ID bit that reaches no file, each made with the
%% bits the mask leaves, a name given twice of which the last stands, a
%% leading `./` and an empty and a `.` segment, which name nothing, and a pax
%% global header, passed over as `git archive` writes one. The job says
%% nothing, leaves `lib/.unpack` and nothing beside `lib/leaf`, and a second
%% run does nothing and says nothing.
unpacks_test() ->
    in_root(fun() ->
        Archive = archive([global_header(),
                           {<<"./leaf-1.2.0/">>, $5, 8#755, <<>>},
                           {<<"leaf-1.2.0/package.conf">>, $0, 8#644, manifest_text([])},
                           {<<"./leaf-1.2.0//VERSION">>, $0, 8#644, <<"1.2.0\n">>},
                           {<<"leaf-1.2.0/a/./b">>, $0, 8#644, <<"b">>},
                           {<<"leaf-1.2.0/empty/">>, $5, 8#700, <<>>},
                           {<<"leaf-1.2.0/run.sh">>, $0, 8#744, <<"#!/bin/sh\n">>},
                           {<<"leaf-1.2.0/setid">>, $0, 8#6755, <<"s">>},
                           {<<"leaf-1.2.0/contiguous">>, $7, 8#644, <<"c">>},
                           {<<"leaf-1.2.0/twice">>, $0, 8#755, <<"one">>},
                           {<<"leaf-1.2.0/twice">>, $0, 8#644, <<"two">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        Mask = ern_os:umask(),
        Plain = 8#666 band bnot Mask,
        Runnable = Plain bor ((Plain band 8#444) bsr 2),
        Directory = 8#777 band bnot Mask,
        ?assertEqual([{"lib/leaf", directory, Directory, none},
                      {"lib/leaf/VERSION", regular, Plain, <<"1.2.0\n">>},
                      {"lib/leaf/a", directory, Directory, none},
                      {"lib/leaf/a/b", regular, Plain, <<"b">>},
                      {"lib/leaf/contiguous", regular, Plain, <<"c">>},
                      {"lib/leaf/empty", directory, Directory, none},
                      {"lib/leaf/package.conf", regular, Plain, manifest_text([])},
                      {"lib/leaf/run.sh", regular, Runnable, <<"#!/bin/sh\n">>},
                      {"lib/leaf/setid", regular, Runnable, <<"s">>},
                      {"lib/leaf/twice", regular, Plain, <<"two">>}],
                     tree("lib/leaf")),
        ?assertEqual([".unpack", "leaf", "leaf-1.2.0.tar.gz"], names("lib")),
        Before = held("lib"),
        ?assertEqual({0, <<>>}, unpack()),
        ?assertEqual(Before, held("lib"))
    end).

%% report §11.9, Appendix E.17: of a member's mode the job reads whether its
%% owner may run it, and nothing else of it reaches the disk, though the
%% host gives each file it extracts its member's mode: members of mode
%% 4755, 0777 and 0000 are made with the bits the mask leaves a file, the
%% right to run added to the first two where they may be read, and nothing
%% stands beside `lib/leaf` once the job ends. Written with the code, which
%% sets each mode where no other user may reach the file
member_modes_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0",
                                  [{<<"leaf-1.2.0/setuid">>, $0, 8#4755, <<"s">>},
                                   {<<"leaf-1.2.0/open">>, $0, 8#777, <<"o">>},
                                   {<<"leaf-1.2.0/shut">>, $0, 8#0, <<"n">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        Plain = 8#666 band bnot ern_os:umask(),
        Runnable = Plain bor ((Plain band 8#444) bsr 2),
        ?assertEqual([{"lib/leaf/open", Runnable, <<"o">>},
                      {"lib/leaf/setuid", Runnable, <<"s">>},
                      {"lib/leaf/shut", Plain, <<"n">>}],
                     [{Path, Mode, Bytes}
                      || {Path, regular, Mode, Bytes} <- tree("lib/leaf"),
                         lists:member(filename:basename(Path), ["open", "setuid", "shut"])]),
        ?assertEqual([".unpack", "leaf", "leaf-1.2.0.tar.gz"], names("lib"))
    end).

%% report §11.9: the job reads the archive a piece at a time and writes each
%% file as it reads it: an archive whose file of 200 MB is some 200 KB of
%% zeros compressed is unpacked whole while the host's allocators of
%% binaries and of process heaps grow by less than 32 MB, where a file of
%% 1 MB grows them by some 7 MB. A regression test, written after the code,
%% which held the archive inflated and each file whole, and grew by 1.2 GB
big_file_test_() ->
    {timeout, 60, fun big_file/0}.

big_file() ->
    in_root(fun() ->
        Size = 200 bsl 20,
        Archive = zeros_archive("big", "1.0.0", Size),
        put_archive("big", "1.0.0", Archive),
        manifest([{"big", "1.0.0", none, digest(Archive)}]),
        try
            {Base, _} = allocated(),
            ?assertEqual({0, <<>>}, unpack()),
            {_, Most} = allocated(),
            ?assertEqual(Size, filelib:file_size("lib/big/zeros")),
            ?assert(Most - Base < 32 bsl 20)
        after
            file:delete("lib/big/zeros")
        end
    end).

%% report §11.9: the job holds no file whole in memory but the `VERSION`,
%% of which it reads at most 4 KiB, and one longer is not of its form: an
%% archive whose `VERSION` is 200 MB of zeros, some 200 KB compressed, is
%% refused as one whose `VERSION` is not of its form while the host's
%% allocators grow by less than 32 MB, and so is one where such a member
%% comes before a `VERSION` of its form of the same name, which the host
%% extracts as one. A `VERSION` of 4 KiB is read. A regression test,
%% written after the code, which held the `VERSION` whole and grew by
%% 400 MB
version_bound_test_() ->
    {timeout, 60, fun version_bound/0}.

version_bound() ->
    in_root(fun() ->
        Size = 200 bsl 20,
        Conf = fun(Dir) -> {<<Dir/binary, "/package.conf">>, $0, 8#644, manifest_text([])} end,
        Archives = [{"long", streamed_archive([Conf(<<"long-1.0.0">>),
                                               {<<"long-1.0.0/VERSION">>, {zeros, Size}}])},
                    {"twice", streamed_archive([Conf(<<"twice-1.0.0">>),
                                                {<<"twice-1.0.0/VERSION">>, {zeros, Size}},
                                                {<<"twice-1.0.0/VERSION">>, $0, 8#644,
                                                 <<"1.0.0\n">>}])}],
        [put_archive(Name, "1.0.0", Archive) || {Name, Archive} <- Archives],
        manifest([{Name, "1.0.0", none, digest(Archive)} || {Name, Archive} <- Archives]),
        {Base, _} = allocated(),
        ?assertEqual({1, lines(["lib/long-1.0.0.tar.gz: long-1.0.0/VERSION is not one line that"
                                " holds a version",
                                "lib/twice-1.0.0.tar.gz: twice-1.0.0/VERSION is not one line"
                                " that holds a version"])},
                     unpack()),
        {_, Most} = allocated(),
        ?assert(Most - Base < 32 bsl 20),
        Long = fun(Count) -> <<"1", (zeros_text(Count - 6))/binary, ".0.0\n">> end,
        Edge = fun(Count) ->
                   Archive = archive([Conf(<<"edge-1.0.0">>),
                                      {<<"edge-1.0.0/VERSION">>, $0, 8#644, Long(Count)}]),
                   put_archive("edge", "1.0.0", Archive),
                   manifest([{"edge", "1.0.0", none, digest(Archive)}]),
                   unpack()
               end,
        ?assertEqual({1, lines(["lib/edge-1.0.0.tar.gz: edge-1.0.0/VERSION is not one line that"
                                " holds a version"])},
                     Edge(4097)),
        ?assertMatch({1, <<"ern unpack: lib/edge-1.0.0.tar.gz: holds edge 1000", _/binary>>},
                     Edge(4096))
    end).

zeros_text(Count) ->
    binary:copy(<<"0">>, Count).

%% The bytes the host's allocators of binaries and of process heaps hold,
%% and the most they held since this was last asked, each summed over their
%% instances, as ern_os_tests:binaries_held/0 sums the first's.
allocated() ->
    Sizes = [Size || Allocator <- [binary_alloc, eheap_alloc],
                     {instance, _, Info} <- erlang:system_info({allocator, Allocator}),
                     {Kind, Carriers} <- Info, Kind =:= mbcs orelse Kind =:= sbcs,
                     {blocks, Blocks} <- [lists:keyfind(blocks, 1, Carriers)],
                     {_, Block} <- Blocks,
                     {size, _, _, _} = Size <- [lists:keyfind(size, 1, Block)]],
    {lists:sum([Now || {size, Now, _, _} <- Sizes]),
     lists:sum([Most || {size, _, Most, _} <- Sizes])}.

%% report §11.9: under `--verbose` the job says on standard error, in the
%% manifest's order, each named package it unpacked, by its archive, and
%% each that stood at its entry's version; a second run says each stands.
%% Written before the code, which took no `--verbose`
verbose_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        whole("epx", "0.2.1"),
        manifest([{"epx", "0.2.1", none, none}, {"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<"lib/epx stands at 0.2.1\n"
                           "unpacked lib/leaf-1.2.0.tar.gz as lib/leaf\n">>},
                     said(["unpack", "--verbose"])),
        ?assertEqual({0, <<"lib/epx stands at 0.2.1\nlib/leaf stands at 1.2.0\n">>},
                     said(["unpack", "--verbose"]))
    end).

%% report §11.9, §11.2: a package's `ebin` and its `priv`, unpacked by `ern
%% unpack`, stand where a run finds them: its `ebin` on the load path, as an
%% application's, and its `priv` beside it, which the host's `code:priv_dir`
%% finds by the package's name, through a module of the package's that a
%% program over it calls
priv_test() ->
    in_root(fun() ->
        Archive = archive([{<<"leaf-1.2.0/package.conf">>, $0, 8#644, manifest_text([])},
                           {<<"leaf-1.2.0/VERSION">>, $0, 8#644, <<"1.2.0\n">>},
                           {<<"leaf-1.2.0/ebin/ern_leaf_priv.beam">>, $0, 8#644, priv_beam()},
                           {<<"leaf-1.2.0/priv/greeting.txt">>, $0, 8#644, <<"from priv">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        write("given.ern", <<"foreign fn greeting() : String =\n"
                             "    \"ern_leaf_priv:greeting/0\"\n\n"
                             "export fn main() : Unit = Io.println(greeting())\n">>),
        ?assertEqual({0, <<>>}, printed(["build", "given.ern"])),
        ?assertEqual({0, <<"from priv\n">>}, printed(["run", "given.erc"]))
    end).

%% A job's status, and what it wrote on standard output and standard error,
%% both EUnit's group leader, which keeps what it is given, asked of it
%% before and after (ern_helpers:captured_output/0).
printed(Args) ->
    Before = ern_helpers:captured_output(),
    Status = ern_cli:ern(Args, group_leader()),
    After = ern_helpers:captured_output(),
    {Status, binary:part(After, byte_size(Before), byte_size(After) - byte_size(Before))}.

%% The module of the package's own: the text of its `priv`'s file, which
%% the host finds by the application's name, the package's.
priv_beam() ->
    Forms = [{attribute, 1, module, ern_leaf_priv},
             {attribute, 1, export, [{greeting, 0}]},
             {function, 1, greeting, 0,
              [{clause, 1, [], [],
                [{match, 1, {tuple, 1, [{atom, 1, ok}, {var, 1, 'Text'}]},
                  {call, 1, {remote, 1, {atom, 1, file}, {atom, 1, read_file}},
                   [{call, 1, {remote, 1, {atom, 1, filename}, {atom, 1, join}},
                     [{call, 1, {remote, 1, {atom, 1, code}, {atom, 1, priv_dir}},
                       [{atom, 1, leaf}]},
                      {string, 1, "greeting.txt"}]}]}},
                 {var, 1, 'Text'}]}]}],
    {ok, ern_leaf_priv, Beam} = compile:forms(Forms, []),
    Beam.

%% report §11.9, §12.3, §11: a package's `ebin` and `priv` stand as they
%% were built, and no job checks that the host can load them: a NIF in
%% `priv` that is no shared object, as one built for another machine, is
%% unpacked and built over in silence, and the program's call into it
%% faults with the cause §12.3 gives a module whose `on_load` function
%% failed. The host's warning of that failure is written on standard error
%% with its reason, once, as the run loads the unit that calls the module,
%% before or after the fault's line, so it is held by its count; the
%% warning of the call repeats it and is dropped. The run goes through
%% bin/ern, its standard error the user's, each line's time and each
%% report's left out
foreign_nif_test() ->
    in_root(fun() ->
        Archive = archive([{<<"leaf-1.2.0/package.conf">>, $0, 8#644, manifest_text([])},
                           {<<"leaf-1.2.0/VERSION">>, $0, 8#644, <<"1.2.0\n">>},
                           {<<"leaf-1.2.0/ebin/ern_leaf_nif.beam">>, $0, 8#644, nif_beam()},
                           {<<"leaf-1.2.0/priv/ern_leaf_nif.so">>, $0, 8#644, <<"no ELF">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        write("given.ern", <<"foreign fn f() : Int =\n"
                             "    \"ern_leaf_nif:f/0\"\n\n"
                             "export fn main() : Unit = Io.println(Int.toString(f()))\n">>),
        ?assertEqual({0, <<>>}, printed(["build", "given.ern"])),
        {ok, Root} = file:get_cwd(),
        Written = os:cmd(filename:join(ern_tree:tree(), "bin/ern")
                         ++ " run given.erc 2>&1 >/dev/null; echo $?"),
        Unstamped = re:replace(Written, "^\\d{4}-\\d\\d-\\d\\dT[0-9:.]{12}Z", "Z",
                               [multiline, global, {return, binary}]),
        Said = re:replace(Unstamped, "^(Z =WARNING REPORT====) .* ===$", "\\1",
                          [multiline, global, {return, binary}]),
        Report = iolist_to_binary(["Z =WARNING REPORT====\n"
                                   "The on_load function for module ern_leaf_nif returned:\n"
                                   "{error,{load_failed,\"Failed to load NIF library: '", Root,
                                   "/lib/leaf/priv/ern_leaf_nif.so: file too short'\"}}\n"]),
        ?assertEqual({1, <<"Z Given.main faulted: foreign function ern_leaf_nif:f/0:"
                           " ern_leaf_nif's on_load function failed\n"
                           "    ern_leaf_nif:f/0\n    Given.f:1\n    Given.main:4\n"
                           "1\n">>},
                     {length(binary:matches(Said, Report)),
                      binary:replace(Said, Report, <<>>, [global])})
    end).

%% The module of the package's own NIF: its `on_load` function loads
%% `ern_leaf_nif.so` from the package's `priv`, and its `f/0` stands until
%% the NIF replaces it.
nif_beam() ->
    Forms = [{attribute, 1, module, ern_leaf_nif},
             {attribute, 1, export, [{f, 0}]},
             {attribute, 1, on_load, {load, 0}},
             {function, 1, load, 0,
              [{clause, 1, [], [],
                [{call, 1, {remote, 1, {atom, 1, erlang}, {atom, 1, load_nif}},
                  [{call, 1, {remote, 1, {atom, 1, filename}, {atom, 1, join}},
                    [{call, 1, {remote, 1, {atom, 1, code}, {atom, 1, priv_dir}},
                      [{atom, 1, leaf}]},
                     {string, 1, "ern_leaf_nif"}]},
                   {integer, 1, 0}]}]}]},
             {function, 1, f, 0,
              [{clause, 1, [], [],
                [{call, 1, {remote, 1, {atom, 1, erlang}, {atom, 1, nif_error}},
                  [{atom, 1, not_loaded}]}]}]}],
    {ok, ern_leaf_nif, Beam} = compile:forms(Forms, []),
    Beam.

%% report §11.9: a file or a directory whose own name begins with a dot is
%% unpacked as any other, a file of `src` and of `ebin`, and a directory of
%% `priv` with a file in it, where the copy of `ern install dir` passes each
%% over (ern_installation_tests:dot_names/0); the package's module builds,
%% and a program over it finds it
dot_names_test() ->
    in_root(fun() ->
        Source = <<"export fn one() : Int =\n    1\n">>,
        Archive = package_archive("leaf", "1.2.0",
                                  [{<<"leaf-1.2.0/src/leaf.ern">>, $0, 8#644, Source},
                                   {<<"leaf-1.2.0/src/.hidden">>, $0, 8#644, <<"hidden">>},
                                   {<<"leaf-1.2.0/ebin/.gitignore">>, $0, 8#644, <<"*.beam\n">>},
                                   {<<"leaf-1.2.0/priv/.well-known/">>, $5, 8#755, <<>>},
                                   {<<"leaf-1.2.0/priv/.well-known/x">>, $0, 8#644, <<"x">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        ?assertEqual([{"lib/leaf", directory, none},
                      {"lib/leaf/VERSION", regular, <<"1.2.0\n">>},
                      {"lib/leaf/ebin", directory, none},
                      {"lib/leaf/ebin/.gitignore", regular, <<"*.beam\n">>},
                      {"lib/leaf/package.conf", regular, manifest_text([])},
                      {"lib/leaf/priv", directory, none},
                      {"lib/leaf/priv/.well-known", directory, none},
                      {"lib/leaf/priv/.well-known/x", regular, <<"x">>},
                      {"lib/leaf/src", directory, none},
                      {"lib/leaf/src/.hidden", regular, <<"hidden">>},
                      {"lib/leaf/src/leaf.ern", regular, Source}],
                     [{Path, Type, Bytes} || {Path, Type, _Mode, Bytes} <- tree("lib/leaf")]),
        write("given.ern", <<"export fn main() : Unit =\n"
                             "    Io.println(Int.toString(Leaf.one()))\n">>),
        ?assertEqual({0, <<>>}, printed(["build", "given.ern"])),
        ?assertEqual({0, <<"1\n">>}, printed(["run", "given.erc"]))
    end).

%% report §11.9: a member under the archive's directory's `build` is not
%% unpacked, the directory itself, a compiled module and a `.beam` among
%% them, named with a `.` or an empty segment too, and the job says
%% nothing of them; a `build` under `src` and a name that begins as `build`
%% does are unpacked. The first build compiles the package from its `src`,
%% and a program over it runs the source's code. Written before the code,
%% which unpacked each and so ran the archive's `build` in place of `src`
build_test() ->
    in_root(fun() ->
        Source = <<"export fn one() : Int =\n    1\n">>,
        Archive = package_archive("leaf", "1.2.0",
                                  [{<<"leaf-1.2.0/src/leaf.ern">>, $0, 8#644, Source},
                                   {<<"leaf-1.2.0/src/build/note">>, $0, 8#644, <<"n">>},
                                   {<<"leaf-1.2.0/builder">>, $0, 8#644, <<"b">>},
                                   {<<"leaf-1.2.0/build/">>, $5, 8#755, <<>>},
                                   {<<"leaf-1.2.0/build/leaf.erc">>, $0, 8#644, <<"shipped">>},
                                   {<<"leaf-1.2.0/./build/util.beam">>, $0, 8#644, <<"beam">>},
                                   {<<"/leaf-1.2.0//build/sub/x">>, $0, 8#644, <<"x">>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        ?assertEqual({0, <<>>}, unpack()),
        ?assertEqual([{"lib/leaf", directory, none},
                      {"lib/leaf/VERSION", regular, <<"1.2.0\n">>},
                      {"lib/leaf/builder", regular, <<"b">>},
                      {"lib/leaf/package.conf", regular, manifest_text([])},
                      {"lib/leaf/src", directory, none},
                      {"lib/leaf/src/build", directory, none},
                      {"lib/leaf/src/build/note", regular, <<"n">>},
                      {"lib/leaf/src/leaf.ern", regular, Source}],
                     [{Path, Type, Bytes} || {Path, Type, _Mode, Bytes} <- tree("lib/leaf")]),
        write("given.ern", <<"export fn main() : Unit =\n"
                             "    Io.println(Int.toString(Leaf.one()))\n">>),
        ?assertEqual({0, <<>>}, printed(["build", "given.ern"])),
        ?assertEqual({0, <<"1\n">>}, printed(["run", "given.erc"])),
        ?assertEqual(["leaf.erc"], names("lib/leaf/build"))
    end).

%% report §11.9: an empty segment names nothing wherever it stands in a
%% name, before a leading `/` too: an archive whose directory's and regular
%% file's names begin so is unpacked as one whose names do not, a directory
%% so named standing before a regular file or after the last
leading_slash_test() ->
    Package = [{<<"leaf-1.2.0/package.conf">>, $0, 8#644, manifest_text([])},
               {<<"/leaf-1.2.0/VERSION">>, $0, 8#644, <<"1.2.0\n">>}],
    Empty = {<<"/leaf-1.2.0/empty/">>, $5, 8#755, <<>>},
    lists:foreach(
      fun(Members) ->
          in_root(fun() ->
              Archive = archive(Members),
              put_archive("leaf", "1.2.0", Archive),
              manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
              ?assertEqual({0, <<>>}, unpack()),
              ?assertEqual([{"lib/leaf", directory, none},
                            {"lib/leaf/VERSION", regular, <<"1.2.0\n">>},
                            {"lib/leaf/empty", directory, none},
                            {"lib/leaf/package.conf", regular, manifest_text([])}],
                           [{Path, Type, Bytes} || {Path, Type, _Mode, Bytes} <- tree("lib/leaf")])
          end)
      end,
      [[Empty | Package], Package ++ [Empty]]).

%%
%% The refusals
%%

%% report §11.9, §11: started where there is no manifest the job is
%% refused, and given an argument it is refused as taking none, naming its
%% help, before it reads its root package
no_manifest_test() ->
    in_root(fun() ->
        ?assertEqual({1, <<"ern unpack: package.conf: no such file or directory\n">>}, unpack()),
        write("package.conf", <<"{">>),
        ?assertEqual({1, <<"ern unpack: no argument is taken, and 1 was given; ern unpack --help"
                           " describes the job\n">>},
                     said(["unpack", "x"]))
    end).

%% report §11.9: an entry with no `sha256`, its archive's SHA-256 given where
%% the archive is there, and an archive that is not there, said with where to
%% put it and, where the entry has a `url`, what to download; a line each, in
%% the manifest's order, and a refusal of one stops no other
no_digest_and_no_archive_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        put_archive("whole", "1.0.0", package_archive("whole", "1.0.0", [])),
        Url = "https://example.org/epx/epx-0.2.1.tar.gz",
        manifest([{"leaf", "1.2.0", none, none},
                  {"bare", "0.1.0", none, none},
                  {"epx", "0.2.1", Url, digest(<<"x">>)},
                  {"mid", "0.4.0", none, digest(<<"x">>)},
                  {"whole", "1.0.0", none,
                   digest(package_archive("whole", "1.0.0", []))}]),
        ?assertEqual({1, lines(["package.conf: the entry for leaf has no sha256;"
                                " lib/leaf-1.2.0.tar.gz has " ++ digest(Archive),
                                "package.conf: the entry for bare has no sha256",
                                "package.conf: bare 0.1.0 is not under lib; put"
                                " bare-0.1.0.tar.gz in lib",
                                "package.conf: epx 0.2.1 is not under lib; download " ++ Url
                                ++ " to lib/epx-0.2.1.tar.gz",
                                "package.conf: mid 0.4.0 is not under lib; put"
                                " mid-0.4.0.tar.gz in lib"])},
                     unpack()),
        ?assertEqual(["VERSION", "package.conf"], names("lib/whole")),
        ?assertNot(filelib:is_file("lib/leaf"))
    end).

%% report §11.9: an archive whose SHA-256 is not the entry's, written whole
%% where the report cuts it short, and read no further, the host's reason for
%% one it cannot read, a truncated one's and one that holds a name that is
%% not UTF-8, in a header or in a pax record, which the host gives the words
%% of a header's; and one that reaches no regular file
digest_and_unreadable_test() ->
    in_root(fun() ->
        Good = package_archive("leaf", "1.2.0", []),
        Wrong = digest(<<"another">>),
        put_archive("leaf", "1.2.0", Good),
        Truncated = binary:part(package_archive("cut", "1.0.0", []), 0, 40),
        put_archive("cut", "1.0.0", Truncated),
        Header = archive([{<<"named-1.0.0/", 255>>, $0, 8#644, <<"x">>}]),
        put_archive("named", "1.0.0", Header),
        Pax = archive([pax_name(<<"paxed-1.0.0/", 255>>),
                       {<<"paxed-1.0.0/x">>, $0, 8#644, <<"x">>}]),
        put_archive("paxed", "1.0.0", Pax),
        ok = file:make_dir("lib/dir-1.0.0.tar.gz"),
        manifest([{"leaf", "1.2.0", none, Wrong},
                  {"cut", "1.0.0", none, digest(Truncated)},
                  {"named", "1.0.0", none, digest(Header)},
                  {"paxed", "1.0.0", none, digest(Pax)},
                  {"dir", "1.0.0", none, Wrong}]),
        ?assertEqual({1, lines(["lib/leaf-1.2.0.tar.gz: its sha256 is " ++ digest(Good)
                                ++ ", and the entry for leaf says " ++ Wrong,
                                "lib/cut-1.0.0.tar.gz: Unexpected end of file",
                                "lib/named-1.0.0.tar.gz: Unrecognized tar header format:"
                                " invalid_string",
                                "lib/paxed-1.0.0.tar.gz: Unrecognized tar header format:"
                                " invalid_string",
                                "lib/dir-1.0.0.tar.gz: is no regular file"])},
                     unpack()),
        ?assertEqual([".unpack", "cut-1.0.0.tar.gz", "dir-1.0.0.tar.gz", "leaf-1.2.0.tar.gz",
                      "named-1.0.0.tar.gz", "paxed-1.0.0.tar.gz"],
                     names("lib"))
    end).

%% report §11.9, §11: a member of each kind refused, a symbolic link, a hard
%% link, a named pipe and the two devices, a name outside the archive's
%% directory, one with a `..` and one that names nothing, `./`, which the
%% host gives as `.`, each a line in the archive's order, a control
%% character in a name written `\xHH`; nothing of the archive is unpacked
members_test() ->
    in_root(fun() ->
        Kinds = [{<<"leaf-1.2.0/", Name/binary>>, Type, 8#644, <<>>}
                 || {Name, Type} <- [{<<"symlink">>, $2}, {<<"hard">>, $1}, {<<"fifo">>, $6},
                                     {<<"char">>, $3}, {<<"block">>, $4}]],
        Archive = archive([{<<"leaf-1.2.0/package.conf">>, $0, 8#644, manifest_text([])},
                           {<<"leaf-1.2.0/VERSION">>, $0, 8#644, <<"1.2.0\n">>}
                           | Kinds]
                          ++ [{<<"other-1.0/x">>, $0, 8#644, <<>>},
                              {<<"leaf-1.2.0/a/../b">>, $0, 8#644, <<>>},
                              {<<"./">>, $5, 8#755, <<>>},
                              {<<"leaf-1.2.0/e\esc">>, $6, 8#644, <<>>}]),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        Neither = " is neither a directory nor a regular file",
        ?assertEqual({1, lines([["lib/leaf-1.2.0.tar.gz: leaf-1.2.0/", Name, Neither]
                                || Name <- ["symlink", "hard", "fifo", "char", "block"]]
                               ++ ["lib/leaf-1.2.0.tar.gz: other-1.0/x stands outside leaf-1.2.0",
                                   "lib/leaf-1.2.0.tar.gz: leaf-1.2.0/a/../b is no member's name",
                                   "lib/leaf-1.2.0.tar.gz: . is no member's name",
                                   "lib/leaf-1.2.0.tar.gz: leaf-1.2.0/e\\x1Bsc" ++ Neither])},
                     unpack()),
        ?assertEqual([".unpack", "leaf-1.2.0.tar.gz"], names("lib"))
    end).

%% report §11.9: an archive that holds no manifest, one that holds no
%% `VERSION`, one whose `VERSION` is not of its form, and one whose `VERSION`
%% says another version; a directory named `VERSION` is none
package_test() ->
    in_root(fun() ->
        Conf = fun(Dir) -> {<<Dir/binary, "/package.conf">>, $0, 8#644, manifest_text([])} end,
        Version = fun(Dir, Text) -> {<<Dir/binary, "/VERSION">>, $0, 8#644, Text} end,
        Archives = [{"noconf", archive([Version(<<"noconf-1.0.0">>, <<"1.0.0\n">>)])},
                    {"nover", archive([Conf(<<"nover-1.0.0">>),
                                       {<<"nover-1.0.0/VERSION/">>, $5, 8#755, <<>>}])},
                    {"form", archive([Conf(<<"form-1.0.0">>),
                                      Version(<<"form-1.0.0">>, <<"1.0.0">>)])},
                    {"other", archive([Conf(<<"other-1.0.0">>),
                                       Version(<<"other-1.0.0">>, <<"1.3.0\n">>)])}],
        [put_archive(Name, "1.0.0", Archive) || {Name, Archive} <- Archives],
        manifest([{Name, "1.0.0", none, digest(Archive)} || {Name, Archive} <- Archives]),
        ?assertEqual({1, lines(["lib/noconf-1.0.0.tar.gz: holds no package.conf",
                                "lib/nover-1.0.0.tar.gz: holds no VERSION",
                                "lib/form-1.0.0.tar.gz: form-1.0.0/VERSION is not one line that"
                                " holds a version",
                                "lib/other-1.0.0.tar.gz: holds other 1.3.0, and the entry for"
                                " other says 1.0.0"])},
                     unpack())
    end).

%% report §11.9: what stands at an entry's name under `lib` and is not its
%% package at its version, a directory of another version, of no version
%% and of a `VERSION` not of its form, and a file, refused and left as it
%% is, its archive staying where it is, and `lib/.unpack` as it was; the
%% archive of a package refused so is judged all the same, its refusals
%% said after what stands, here a digest that is not its entry's; a
%% package at its entry's version, one linked by hand among them, is held
%% to nothing, its archive not read
standing_test() ->
    in_root(fun() ->
        Wrong = digest(<<"another">>),
        whole("other", "0.2.0"),
        ok = filelib:ensure_path("lib/none"),
        whole("form", "1.0.0"),
        write("lib/form/VERSION", <<"one\n">>),
        write("lib/file", <<"a file\n">>),
        write("lib/.unpack", <<>>),
        whole("held", "1.0.0"),
        Elsewhere = filename:absname("elsewhere"),
        ok = filelib:ensure_path(Elsewhere),
        write("elsewhere/VERSION", <<"1.0.0\n">>),
        ok = file:make_symlink(Elsewhere, "lib/linked"),
        [put_archive(Name, Version, package_archive(Name, Version, []))
         || {Name, Version} <- [{"other", "0.2.1"}, {"none", "1.0.0"}, {"form", "1.0.0"},
                                {"file", "1.0.0"}]],
        manifest([{"other", "0.2.1", none, digest(package_archive("other", "0.2.1", []))},
                  {"none", "1.0.0", none, Wrong},
                  {"form", "1.0.0", none, digest(package_archive("form", "1.0.0", []))},
                  {"file", "1.0.0", none, digest(package_archive("file", "1.0.0", []))},
                  {"held", "1.0.0", none, none},
                  {"linked", "1.0.0", none, none}]),
        Before = held("lib"),
        Remove = "; remove it, and ern unpack puts ",
        Digest = digest(package_archive("none", "1.0.0", [])),
        ?assertEqual({1, lines(["package.conf: the entry for other says 0.2.1, and lib/other holds"
                                " 0.2.0" ++ Remove ++ "0.2.1 there",
                                "package.conf: the entry for none says 1.0.0, and lib/none holds"
                                " no VERSION" ++ Remove ++ "1.0.0 there",
                                "lib/none-1.0.0.tar.gz: its sha256 is " ++ Digest
                                ++ ", and the entry for none says " ++ Wrong,
                                "package.conf: the entry for form says 1.0.0, and lib/form/VERSION"
                                " is not one line that holds a version" ++ Remove ++ "1.0.0 there",
                                "package.conf: the entry for file says 1.0.0, and lib/file is no"
                                " directory" ++ Remove ++ "1.0.0 there"])},
                     unpack()),
        ?assertEqual(Before, held("lib"))
    end).

%% report §11.9: the three `.beam` refusals: a name another named package's
%% `ebin` holds, that of its archive where it does not stand at its entry's
%% version, both archives refused, and that under `lib` where it does; a
%% name of the host's own module, and one named as a unit is. A package
%% under `lib` is held to none of them
beams_test() ->
    in_root(fun() ->
        Beam = fun(Dir, Name) -> {<<Dir/binary, "/ebin/", Name/binary>>, $0, 8#644, <<>>} end,
        Leaf = package_archive("leaf", "1.2.0", [Beam(<<"leaf-1.2.0">>, <<"util.beam">>),
                                                 Beam(<<"leaf-1.2.0">>, <<"lists.beam">>),
                                                 Beam(<<"leaf-1.2.0">>, <<"ern@leaf.beam">>),
                                                 Beam(<<"leaf-1.2.0">>, <<"own.beam">>)]),
        Mid = package_archive("mid", "0.4.0", [Beam(<<"mid-0.4.0">>, <<"util.beam">>)]),
        whole("under", "1.0.0"),
        write("lib/under/ebin/own.beam", <<>>),
        write("lib/under/ebin/lists.beam", <<>>),
        put_archive("leaf", "1.2.0", Leaf),
        put_archive("mid", "0.4.0", Mid),
        manifest([{"leaf", "1.2.0", none, digest(Leaf)},
                  {"mid", "0.4.0", none, digest(Mid)},
                  {"under", "1.0.0", none, none}]),
        ?assertEqual({1, lines(["lib/leaf-1.2.0.tar.gz: lists.beam is the host's own module,"
                                " which is found first",
                                "lib/leaf-1.2.0.tar.gz: ern@leaf.beam is named as a unit is",
                                "lib/leaf-1.2.0.tar.gz: util.beam is mid's too, and the host"
                                " loads one",
                                "lib/leaf-1.2.0.tar.gz: lists.beam is under's too, and the host"
                                " loads one",
                                "lib/leaf-1.2.0.tar.gz: own.beam is under's too, and the host"
                                " loads one",
                                "lib/mid-0.4.0.tar.gz: util.beam is leaf's too, and the host"
                                " loads one"])},
                     unpack()),
        ?assertEqual([".unpack", "leaf-1.2.0.tar.gz", "mid-0.4.0.tar.gz", "under"], names("lib"))
    end).

%%
%% What a run leaves
%%

%% report §11.9: a link at the entry's name is removed and not followed once
%% the archive has passed every check, and said, before the refusals of an
%% entry before it, and left by a refused archive; what an earlier run left
%% beside the name is removed, a link among it removed and not followed and
%% not said, and nothing beside another name; nothing of a refused archive
%% is unpacked, and its refusal stops no other package
leaves_test() ->
    in_root(fun() ->
        ok = filelib:ensure_path("target/kept"),
        Target = filename:absname("target"),
        ok = file:make_symlink(Target, "lib/leaf"),
        ok = file:make_symlink(Target, "lib/mid"),
        write("lib/.leaf-1.2.0/half/written", <<"x">>),
        ok = file:make_symlink(Target, "lib/.leaf-0.9.0"),
        write("lib/.leafy-1.0.0", <<"another's">>),
        Leaf = package_archive("leaf", "1.2.0", []),
        Mid = package_archive("mid", "0.4.0", [{<<"mid-0.4.0/fifo">>, $6, 8#644, <<>>}]),
        put_archive("leaf", "1.2.0", Leaf),
        put_archive("mid", "0.4.0", Mid),
        manifest([{"mid", "0.4.0", none, digest(Mid)}, {"leaf", "1.2.0", none, digest(Leaf)}]),
        ?assertEqual({1, iolist_to_binary(["removed the link lib/leaf\n",
                                           lines(["lib/mid-0.4.0.tar.gz: mid-0.4.0/fifo is"
                                                  " neither a directory nor a regular file"])])},
                     unpack()),
        ?assertMatch({ok, #file_info{type = directory}}, file:read_link_info("lib/leaf")),
        ?assertEqual(["VERSION", "package.conf"], names("lib/leaf")),
        ?assertEqual({ok, Target}, file:read_link("lib/mid")),
        ?assertEqual(["kept"], names("target")),
        ?assertEqual([".leafy-1.0.0", ".unpack", "leaf", "leaf-1.2.0.tar.gz", "mid",
                      "mid-0.4.0.tar.gz"],
                     names("lib"))
    end).

%% report §11.9: a link at the entry's name to a checkout of another version
%% is replaced, the checkout left as it was, and the job says so on standard
%% error, without `--verbose` the line alone, and with it before the
%% package's own line
removed_link_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        Checkout = linked_checkout("leaf", "1.1.0"),
        ?assertEqual({0, <<"removed the link lib/leaf\n">>}, unpack()),
        ?assertMatch({ok, #file_info{type = directory}}, file:read_link_info("lib/leaf")),
        ?assertEqual(["VERSION", "package.conf"], names("lib/leaf")),
        ?assertEqual({ok, <<"1.1.0\n">>}, file:read_file("checkout/VERSION")),
        ok = file:del_dir_r("lib/leaf"),
        ok = file:make_symlink(Checkout, "lib/leaf"),
        ?assertEqual({0, <<"removed the link lib/leaf\n"
                           "unpacked lib/leaf-1.2.0.tar.gz as lib/leaf\n">>},
                     said(["unpack", "--verbose"])),
        ?assertMatch({ok, #file_info{type = directory}}, file:read_link_info("lib/leaf"))
    end).

%% report §11.9: a link at the entry's name whose package stands at the
%% entry's version stays, and the job says no link removed, with `--verbose`
%% or without
standing_link_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        Checkout = linked_checkout("leaf", "1.2.0"),
        ?assertEqual({0, <<>>}, unpack()),
        ?assertEqual({0, <<"lib/leaf stands at 1.2.0\n">>}, said(["unpack", "--verbose"])),
        ?assertEqual({ok, Checkout}, file:read_link("lib/leaf"))
    end).

%% report §11.9: a refused archive, here one whose SHA-256 is not the
%% entry's, leaves the link at the entry's name, and the job says its
%% refusal alone, with `--verbose` or without
refused_link_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        Wrong = digest(<<"another">>),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, Wrong}]),
        Checkout = linked_checkout("leaf", "1.1.0"),
        Refused = {1, lines(["lib/leaf-1.2.0.tar.gz: its sha256 is " ++ digest(Archive)
                             ++ ", and the entry for leaf says " ++ Wrong])},
        ?assertEqual(Refused, unpack()),
        ?assertEqual(Refused, said(["unpack", "--verbose"])),
        ?assertEqual({ok, Checkout}, file:read_link("lib/leaf")),
        ?assertEqual(["VERSION", "package.conf"], names("checkout"))
    end).

%% report §11.9: the job says its lines first, in the manifest's order, and
%% then its refusals; an entry refused for a directory of another version,
%% first in the manifest, stops neither the package after it, unpacked over
%% a link, nor the one that stands
order_test() ->
    in_root(fun() ->
        whole("other", "0.2.0"),
        Other = package_archive("other", "0.2.1", []),
        put_archive("other", "0.2.1", Other),
        Leaf = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Leaf),
        linked_checkout("leaf", "1.1.0"),
        whole("epx", "0.2.1"),
        manifest([{"other", "0.2.1", none, digest(Other)},
                  {"leaf", "1.2.0", none, digest(Leaf)},
                  {"epx", "0.2.1", none, none}]),
        ?assertEqual({1, iolist_to_binary(["removed the link lib/leaf\n"
                                           "unpacked lib/leaf-1.2.0.tar.gz as lib/leaf\n"
                                           "lib/epx stands at 0.2.1\n",
                                           lines(["package.conf: the entry for other says 0.2.1,"
                                                  " and lib/other holds 0.2.0; remove it, and ern"
                                                  " unpack puts 0.2.1 there"])])},
                     said(["unpack", "--verbose"])),
        ?assertEqual(["VERSION", "package.conf"], names("lib/leaf")),
        ?assertEqual({ok, <<"0.2.0\n">>}, file:read_file("lib/other/VERSION"))
    end).

%% report §11.9: where the manifest names a package and the root package
%% holds no `lib`, the job makes `lib` first and takes its lock there, and
%% each entry it must unpack is refused as in an empty `lib`, with where to
%% download its archive. Written before the code, which made no `lib`, so
%% that the download had nowhere to go
no_lib_test() ->
    in_root(fun() ->
        ok = file:del_dir("lib"),
        Url = "https://example.org/http/http-0.2.0.tar.gz",
        manifest([{"http", "0.2.0", Url, digest(<<"x">>)}]),
        ?assertEqual({1, lines(["package.conf: http 0.2.0 is not under lib; download " ++ Url
                                ++ " to lib/http-0.2.0.tar.gz"])},
                     unpack()),
        ?assertEqual([".unpack"], names("lib"))
    end).

%% report §11.9: a root package with no `lib` whose manifest names no
%% package has nothing to unpack, makes no `lib` and says nothing
no_lib_no_package_test() ->
    in_root(fun() ->
        ok = file:del_dir("lib"),
        manifest([]),
        ?assertEqual({0, <<>>}, unpack()),
        ?assertEqual({error, enoent}, file:read_link_info("lib"))
    end).

%% report §11.9: a `lib` that is a link to a directory is refused before the
%% job locks or writes anything, and nothing is written where it leads,
%% whatever the manifest names. A regression test: the job followed the
%% link, so that a cloned project whose `lib` led to `../..` had its
%% archive unpacked two directories above it
lib_link_test() ->
    in_root(fun() ->
        Archive = package_archive("bin", "0.1.0", [{<<"bin-0.1.0/ls">>, $0, 8#755, <<"ls">>}]),
        write("home/bin-0.1.0.tar.gz", Archive),
        ok = filelib:ensure_path("home/src/proj"),
        ok = file:set_cwd("home/src/proj"),
        ok = file:make_symlink("../..", "lib"),
        Refused = {1, lines(["lib is a link, which ern unpack does not follow"])},
        manifest([{"bin", "0.1.0", "https://example.org/bin-0.1.0.tar.gz", digest(Archive)}]),
        ?assertEqual(Refused, said(["unpack", "--verbose"])),
        manifest([]),
        ?assertEqual(Refused, unpack()),
        ?assertEqual(["bin-0.1.0.tar.gz", "src"], names("../..")),
        ?assertEqual(["lib", "package.conf"], names("."))
    end).

%% report §11.9: a `lib` that is a link that leads nowhere is a link, and is
%% refused, nothing made where it leads; one that is a file is no directory,
%% and is refused and left as it is
lib_no_directory_test() ->
    in_root(fun() ->
        ok = file:del_dir("lib"),
        manifest([{"http", "0.2.0", none, digest(<<"x">>)}]),
        ok = file:make_symlink("nowhere", "lib"),
        ?assertEqual({1, lines(["lib is a link, which ern unpack does not follow"])}, unpack()),
        ?assertEqual({error, enoent}, file:read_link_info("nowhere")),
        ok = file:delete("lib"),
        write("lib", <<"x">>),
        ?assertEqual({1, lines(["lib is no directory; remove it, and ern unpack makes lib"])},
                     unpack()),
        ?assertEqual({ok, <<"x">>}, file:read_file("lib"))
    end).

%% report §11.9: where the root package's directory may not be written,
%% `lib` is not made, and the job is refused with the host's reason
lib_unmade_test() ->
    in_root(fun() ->
        ok = file:del_dir("lib"),
        manifest([{"http", "0.2.0", none, digest(<<"x">>)}]),
        {ok, Root} = file:get_cwd(),
        ok = file:change_mode(Root, 8#555),
        try
            ?assertEqual({1, lines(["lib: permission denied"])}, unpack())
        after
            ok = file:change_mode(Root, 8#755)
        end,
        ?assertEqual({error, enoent}, file:read_link_info("lib"))
    end).

%%
%% The lock
%%

%% report §11.9: a run started while another holds `lib/.unpack` ends once
%% the other lets it go, and unpacks. The wait is shown by order, and no
%% wait is timed: before the holder lets go, the run's answer is looked for
%% once without waiting, a weak check, since the run may not yet have asked
%% for the lock. A `lib/.unpack` that reaches no regular file is not
%% opened, and is refused
lock_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        Self = self(),
        Holder = spawn(fun() ->
                           Self ! {held, ern_os:job_locked("lib/.unpack")},
                           receive stop -> ok end
                       end),
        ?assertEqual(locked, receive {held, Held} -> Held end),
        spawn(fun() -> Self ! {run, unpack()} end),
        Early = receive {run, Answer} -> {early, Answer} after 0 -> waiting end,
        Holder ! stop,
        ?assertEqual({waiting, {0, <<>>}}, {Early, receive {run, Said} -> Said end}),
        ?assertEqual(["VERSION", "package.conf"], names("lib/leaf")),
        ok = file:delete("lib/.unpack"),
        ok = file:make_dir("lib/.unpack"),
        ?assertEqual({1, <<"ern unpack: lib/.unpack: is no regular file\n">>}, unpack())
    end).

%% report §11.9: a link at `lib/.unpack` is refused with the host's reason,
%% as one at `ernest.pid` is, whether it leads to a regular file or to
%% nothing, and nothing is made where it leads
lock_link_test() ->
    in_root(fun() ->
        Archive = package_archive("leaf", "1.2.0", []),
        put_archive("leaf", "1.2.0", Archive),
        manifest([{"leaf", "1.2.0", none, digest(Archive)}]),
        Refused = {1, <<"ern unpack: lib/.unpack: too many levels of symbolic links\n">>},
        write("held", <<>>),
        ok = file:make_symlink("../held", "lib/.unpack"),
        ?assertEqual(Refused, unpack()),
        ok = file:delete("lib/.unpack"),
        ok = file:make_symlink("../nowhere", "lib/.unpack"),
        ?assertEqual(Refused, unpack()),
        ?assertEqual({error, enoent}, file:read_link_info("nowhere")),
        ?assertEqual(["leaf-1.2.0.tar.gz"], [Name || Name <- names("lib"), Name =/= ".unpack"])
    end).

%%
%% The archives
%%

%% A tar archive compressed by gzip of Members, each its name, its type
%% flag, its mode and its bytes, in order, each written as a ustar header
%% and its blocks.
-spec archive([{binary(), char(), non_neg_integer(), binary()}]) -> binary().
archive(Members) ->
    Tar = << <<(member(Name, Type, Mode, Bytes))/binary>>
             || {Name, Type, Mode, Bytes} <- Members >>,
    zlib:gzip(<<Tar/binary, 0:(1024 * 8)>>).

member(Name, Type, Mode, Bytes) ->
    <<(header(Name, Type, Mode, byte_size(Bytes)))/binary, Bytes/binary,
      (zeros((512 - byte_size(Bytes) rem 512) rem 512))/binary>>.

%% The ustar header of a member of Size bytes.
header(Name, Type, Mode, Size) ->
    Blank = <<Name/binary, (zeros(100 - byte_size(Name)))/binary, (octal(Mode, 8))/binary,
              (octal(0, 8))/binary, (octal(0, 8))/binary, (octal(Size, 12))/binary,
              (octal(0, 12))/binary, "        ", Type, (zeros(100))/binary, "ustar", 0, "00",
              (zeros(32))/binary, (zeros(32))/binary, (octal(0, 8))/binary, (octal(0, 8))/binary,
              (zeros(155 + 12))/binary>>,
    <<Before:148/binary, _:8/binary, After/binary>> = Blank,
    Sum = list_to_binary(io_lib:format("~6.8.0B", [lists:sum(binary_to_list(Blank))])),
    <<Before/binary, Sum/binary, 0, " ", After/binary>>.

octal(Value, Width) ->
    <<(list_to_binary(io_lib:format("~*.8.0B", [Width - 1, Value])))/binary, 0>>.

zeros(Count) ->
    binary:copy(<<0>>, Count).

%% A pax global header, as `git archive` writes one.
global_header() ->
    {<<"pax_global_header">>, $g, 8#666, pax_record(<<"comment">>, <<"0123abcd">>)}.

%% A pax extended header that names the member after it Name.
pax_name(Name) ->
    {<<"PaxHeader/x">>, $x, 8#644, pax_record(<<"path">>, Name)}.

%% A pax record, its length counting its own digits.
pax_record(Key, Value) ->
    Body = <<" ", Key/binary, "=", Value/binary, "\n">>,
    Length = byte_size(Body) + byte_size(integer_to_binary(byte_size(Body) + 2)),
    <<(integer_to_binary(Length))/binary, Body/binary>>.

%% The archive of the package Name at Version, its manifest naming none and
%% its `VERSION`, with Members after them.
package_archive(Name, Version, Members) ->
    Dir = list_to_binary([Name, "-", Version]),
    archive([{<<Dir/binary, "/package.conf">>, $0, 8#644, manifest_text([])},
             {<<Dir/binary, "/VERSION">>, $0, 8#644, list_to_binary([Version, "\n"])}
             | Members]).

%% The archive of the package Name at Version, its manifest and its
%% `VERSION` followed by a file `zeros` of Size zero bytes, a multiple of a
%% MB, compressed a MB at a time, so that the test holds no more of the
%% file than that.
zeros_archive(Name, Version, Size) ->
    Dir = list_to_binary([Name, "-", Version]),
    streamed_archive([{<<Dir/binary, "/package.conf">>, $0, 8#644, manifest_text([])},
                      {<<Dir/binary, "/VERSION">>, $0, 8#644, list_to_binary([Version, "\n"])},
                      {<<Dir/binary, "/zeros">>, {zeros, Size}}]).

%% The archive of Members compressed a MB at a time, each a member as
%% archive/1 takes one or a regular file of Size zero bytes, `{Name, {zeros,
%% Size}}`, Size a multiple of a MB, so that the test holds no more of such a
%% file than that.
streamed_archive(Members) ->
    Stream = zlib:open(),
    try
        ok = zlib:deflateInit(Stream, default, deflated, 31, 8, default),
        Body = [deflated(Stream, Member) || Member <- Members],
        Tail = zlib:deflate(Stream, zeros(1024), finish),
        ok = zlib:deflateEnd(Stream),
        iolist_to_binary([Body, Tail])
    after
        zlib:close(Stream)
    end.

deflated(Stream, {Name, {zeros, Size}}) ->
    Megabyte = zeros(1 bsl 20),
    [zlib:deflate(Stream, header(Name, $0, 8#644, Size))
     | [zlib:deflate(Stream, Megabyte) || _ <- lists:seq(1, Size bsr 20)]];
deflated(Stream, {Name, Type, Mode, Bytes}) ->
    zlib:deflate(Stream, member(Name, Type, Mode, Bytes)).

put_archive(Name, Version, Bytes) ->
    write(["lib/", Name, "-", Version, ".tar.gz"], Bytes).

%% Report §11.9: an archive's SHA-256 as a manifest writes one.
digest(Bytes) ->
    binary_to_list(binary:encode_hex(crypto:hash(sha256, Bytes), lowercase)).

%%
%% The root package
%%

%% Run Run in a root package of its own, the working directory, which holds
%% an empty `lib`.
in_root(Run) ->
    Dir = ern_helpers:tmp("ern_unpack_"),
    ok = filelib:ensure_path(filename:join(Dir, "lib")),
    {ok, Cwd} = file:get_cwd(),
    ok = file:set_cwd(Dir),
    try Run() after file:set_cwd(Cwd) end.

%% The root package's manifest, naming Entries, each a name, a version, and
%% a `url` and a `sha256` or none.
manifest(Entries) ->
    write("package.conf", manifest_text(Entries)).

manifest_text(Entries) ->
    {Release, _} = lists:splitwith(fun(Char) -> Char =/= $- andalso Char =/= $+ end,
                                   ern_release:version_text()),
    iolist_to_binary(["{\"ernest\": \"", Release, "\", \"packages\": [",
                      lists:join(", ", [["{\"name\": \"", Name, "\", \"version\": \"", Version,
                                         "\"", given("url", Url), given("sha256", Sha256), "}"]
                                        || {Name, Version, Url, Sha256} <- Entries]),
                      "]}\n"]).

given(_Field, none) -> [];
given(Field, Value) -> [", \"", Field, "\": \"", Value, "\""].

%% Under `lib`, the package Name at Version as one stands there.
whole(Name, Version) ->
    write(["lib/", Name, "/package.conf"], manifest_text([])),
    write(["lib/", Name, "/VERSION"], [Version, "\n"]).

%% A checkout of the package Name at Version, `checkout` in the working
%% directory, linked at Name under `lib` by its absolute path, which is
%% given.
linked_checkout(Name, Version) ->
    write("checkout/package.conf", manifest_text([])),
    write("checkout/VERSION", [Version, "\n"]),
    Checkout = filename:absname("checkout"),
    ok = file:make_symlink(Checkout, ["lib/", Name]),
    Checkout.

write(Path, Bytes) ->
    ok = filelib:ensure_dir(Path),
    ok = file:write_file(Path, Bytes).

%%
%% What a run says and leaves
%%

%% The job run in the working directory: its status, and what it wrote on
%% standard error.
unpack() ->
    said(["unpack"]).

said(Args) ->
    Device = ern_helpers:device(),
    Status = ern_cli:ern(Args, Device),
    {Status, ern_helpers:device_bytes(Device)}.

%% Refusals as the job writes them, each after its name.
lines(Lines) ->
    iolist_to_binary([["ern unpack: ", Line, "\n"] || Line <- Lines]).

%% The names in Dir, sorted.
names(Dir) ->
    {ok, Names} = file:list_dir(Dir),
    lists:sort(Names).

%% Every name at and under Path, sorted, each with its kind, its permission
%% bits and a regular file's bytes, no link followed.
tree(Path) ->
    {ok, #file_info{type = Type, mode = Mode}} = file:read_link_info(Path),
    Below = case Type of
                directory -> lists:append([tree(filename:join(Path, Name)) || Name <- names(Path)]);
                _ -> []
            end,
    Bytes = case Type of
                regular -> {ok, Read} = file:read_file(Path), Read;
                _ -> none
            end,
    [{Path, Type, Mode band 8#7777, Bytes} | Below].

%% Every name at and under Path with its kind, its mode, its inode, and a
%% regular file's bytes or a link's target: what a run that writes nothing
%% leaves as it was.
held(Path) ->
    {ok, #file_info{type = Type, mode = Mode, inode = Inode}} = file:read_link_info(Path),
    Below = case Type of
                directory -> lists:append([held(filename:join(Path, Name)) || Name <- names(Path)]);
                _ -> []
            end,
    Contents = case Type of
                   regular -> file:read_file(Path);
                   symlink -> file:read_link(Path);
                   _ -> none
               end,
    [{Path, Type, Mode, Inode, Contents} | Below].
