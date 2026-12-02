%% Report §11.9: the host half of `ern install` and `ern uninstall`, the
%% foreign functions of `Ernest.Install` (src/shell/ernest/install.ern), the
%% two jobs' Ernest, which does the rest over `Fs` and `ern unpack`'s rules
%% (src/shell/ernest/unpack/rules.ern). It answers only what must be the
%% toolchain's Erlang: the job's command line, which the command read
%% (ern_cli); whether the tree is an installation, and where its package
%% stands; whether the job may write a directory; the installation's
%% manifest read by the toolchain's one reader and written whole in `ern
%% config`'s layout; a package's name found at the top of its `src` as
%% directory mode finds a module, and the namespace it takes; and the build
%% of the installation's packages, `ern_build`'s, held to the build's rules
%% in the two jobs' words (ern_package:read/4), its errors and `--verbose`'s
%% lines written where `ern build` writes them.
-module(ern_installation).

-export([given/3, command/0, is_verbose/0, is_installation/0, package/0, may_write/1,
         installed/0, needs/1, top_namespace/1, taken/1, archive_named/1, manifest_written/1,
         built/1]).

-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").

%% Report §11.9: the job's command, `{install, Path}` with the path it was
%% given, resolved (§11), or `none`, or `{uninstall, Name}`; whether it was
%% given `--verbose`; and the device the build writes its errors and its
%% lines on, `ern build`'s. Set once a job, as every persistent term is set
%% at a launch (docs/design/runtime.md).
-spec given({install, file:filename() | none} | {uninstall, string()}, boolean(),
            io:device()) -> ok.
given(Command, IsVerbose, ErrorDevice) ->
    persistent_term:put({?MODULE, given}, {Command, IsVerbose, ErrorDevice}).

given() ->
    persistent_term:get({?MODULE, given}).

%% Report §11.9: the command as `Ernest.Install.Command`, a path named as a
%% job names one, from the working directory where it lies under it, as
%% §11.5 writes a path.
-spec command() -> {'Install', ern_rt:optional(binary())} | {'Uninstall', binary()}.
command() ->
    case given() of
        {{install, none}, _, _} -> {'Install', 'None'};
        {{install, Path}, _, _} -> {'Install', {'Some', text(ern_build:shown(Path))}};
        {{uninstall, Name}, _, _} -> {'Uninstall', text(Name)}
    end.

%% Report §11.9: whether the job says what its build writes under
%% `--verbose`, and the package it installed or uninstalled.
-spec is_verbose() -> boolean().
is_verbose() ->
    element(2, given()).

%% Report §11.9: whether the tree is an installation's, and not the
%% repository's own build, which holds no package (ern_tree).
-spec is_installation() -> boolean().
is_installation() ->
    ern_tree:is_installation().

%% Report §11.9: the installation's package, `build/package` under the
%% tree, as a job names a path.
-spec package() -> {'Path', binary()}.
package() ->
    {'Path', text(ern_build:shown(ern_tree:build("package")))}.

%% Report §11.9: whether the job may write the directory at Path, as the
%% host's access test answers, or the host's reason where it may not.
-spec may_write({'Path', binary()}) -> {'Right', 'Unit'} | {'Left', binary()}.
may_write({'Path', Path}) ->
    case file:read_file_info(Path) of
        {ok, #file_info{access = Access}} when Access =:= write; Access =:= read_write ->
            {'Right', 'Unit'};
        {ok, _} ->
            {'Left', text(file:format_error(eacces))};
        {error, Error} ->
            {'Left', text(file:format_error(Error))}
    end.

%% Report §11.9: the installation's manifest, which is there, read by the
%% toolchain's reader: its entries of their form, in its order, or every
%% fault of its form, a line each, naming the file.
-spec installed() -> {'Right', [term()]} | {'Left', [binary()]}.
installed() ->
    case ern_package:entries_read(filename:join(ern_tree:build("package"), "package.conf")) of
        {ok, Entries} ->
            {'Right', [{'Entry', text(Name), text(Version), ern_rt:optional(Url),
                        ern_rt:optional(Sha256)}
                       || #package_entry{name = Name, version = Version, url = Url,
                                         sha256 = Sha256} <- Entries]};
        {faults, Lines} ->
            {'Left', [text(Line) || Line <- Lines]}
    end.

%% Report §11.9: the packages the manifest of the package at Package names,
%% which it needs, in its manifest's order.
-spec needs({'Path', binary()}) -> [binary()].
needs({'Path', Package}) ->
    [text(Name) || Name <- ern_package:named_in(unicode:characters_to_list(Package))].

%% Report §11.9, §11.1: a package's name, the one namespace at the top of
%% its `src`, Src, a module `src/epx.ern` or a directory `src/epx` that
%% holds one, each found as directory mode finds a module and held to the
%% rule of a path's shape; else the refusals, a module whose path breaks
%% that rule refused in the build's words, each found in the walk's order,
%% and then a `src` that holds no module or more than one namespace at its
%% top. A walk that cannot be made is refused as directory mode refuses it.
-spec top_namespace({'Path', binary()}) -> {'Right', binary()} | {'Left', [binary()]}.
top_namespace({'Path', Given}) ->
    Src = unicode:characters_to_list(Given),
    try [placed_at_top(ern_build:found_path(Found), Src) || Found <- ern_build:sources(Src)] of
        Placed ->
            Tops = lists:foldl(fun({top, Top}, Acc) ->
                                       case lists:member(Top, Acc) of
                                           true -> Acc;
                                           false -> Acc ++ [Top]
                                       end;
                                  (_, Acc) -> Acc
                               end, [], Placed),
            Shown = ern_build:shown(Src),
            case {[Refusal || {refused, Refusal} <- Placed], Tops} of
                {[], [Name]} ->
                    {'Right', text(Name)};
                {[], []} ->
                    {'Left', [text(Shown ++ " holds no module")]};
                {[], Several} ->
                    Namespaces = [ern_namespace:text(ern_namespace:namespace([Top]))
                                  || Top <- Several],
                    {'Left', [text([Shown, " holds ", listed(Namespaces), " at its top, and a"
                                    " package provides one namespace and what stands under it"])]};
                {Refusals, _} ->
                    {'Left', [text(Refusal) || Refusal <- Refusals]}
            end
    catch
        throw:{cli_error, Refusal} -> {'Left', [text(Refusal)]}
    end.

%% A module found under Src, by its path, as the first component of that
%% path, the namespace it stands at the top of, or its refusal where a
%% component breaks §11.1's rule of a path's shape.
placed_at_top(Path, Src) ->
    [Top | _] = Components = filename:split(filename:rootname(ern_build:relative(Path, Src))),
    try
        lists:foreach(fun(Component) -> ern_build:shape(ern_build:shown(Path), Component) end,
                      Components),
        {top, Top}
    catch
        throw:{cli_error, Refusal} -> {refused, Refusal}
    end.

%% Words in a sentence, the last after `and`.
listed([Word]) -> Word;
listed(Words) -> lists:join(", ", lists:droplast(Words)) ++ " and " ++ lists:last(Words).

%% Report §11.9: where the package Name takes a namespace §4.2 takes or a
%% library of the toolchain's own provides, the refusal of an entry that
%% names it, in the two jobs' words, `the package json names Json, which a
%% library of the toolchain's own provides`.
-spec taken(binary()) -> ern_rt:optional(binary()).
taken(Name) ->
    case ern_package:taken_by(unicode:characters_to_list(Name)) of
        none -> 'None';
        {Segment, Whose} -> {'Some', text(["the package ", Name, " names ", Segment, Whose])}
    end.

%% Report §11.9: the name and the version a path's last segment gives,
%% where it is named as a package's archive is, `epx-0.3.0.tar.gz`: a name
%% of a package, `-`, a version and `.tar.gz`. A name holds no `-`.
-spec archive_named(binary()) -> ern_rt:optional({binary(), binary()}).
archive_named(Path) ->
    Name = filename:basename(Path),
    Stem = binary:part(Name, 0, max(0, byte_size(Name) - byte_size(<<".tar.gz">>))),
    case {binary:longest_common_suffix([Name, <<".tar.gz">>]) =:= 7,
          binary:split(Stem, <<"-">>)} of
        {true, [Package, Version]} ->
            case ern_package:is_name(Package) andalso ern_package:is_version(Version) of
                true -> {'Some', {Package, Version}};
                false -> 'None'
            end;
        _ ->
            'None'
    end.

%% Report §11.9, §11.3: the installation's manifest written whole, in `ern
%% config`'s layout, its `ernest` the release of the running `ern`, the
%% three numbers of its version text, which a manifest holds, and its
%% `packages` Entries, each its name, its version, and its `url` and its
%% `sha256` where it has them. Every user may read it and its owner alone
%% write it, whatever the host's mask, and a link there is replaced. A file
%% that cannot be written is refused with its path and the host's reason.
-spec manifest_written([{'Entry', binary(), binary(), ern_rt:optional(binary()),
                         ern_rt:optional(binary())}]) ->
          {'Right', 'Unit'} | {'Left', binary()}.
manifest_written(Entries) ->
    Packages = [{object, [{<<"name">>, Name}, {<<"version">>, Version}]
                         ++ [{<<"url">>, Url} || {'Some', Url} <- [Given]]
                         ++ [{<<"sha256">>, Sha256} || {'Some', Sha256} <- [Digest]]}
                || {'Entry', Name, Version, Given, Digest} <- Entries],
    Json = ern_conf:written({object, [{<<"ernest">>, text(ern_package:running_release())},
                                      {<<"packages">>, Packages}]}),
    Manifest = filename:join(ern_tree:build("package"), "package.conf"),
    try ern_build:write_output(Manifest, Json, 8#644) of
        ok -> {'Right', 'Unit'}
    catch
        throw:{cli_error, Refusal} -> {'Left', text(Refusal)}
    end.

%% Report §11.9, §11.1: the installation's packages built, the
%% installation's package as the root package, as `ern build` builds a
%% project's named packages: its manifest read and held to the build's
%% rules, in the two jobs' words, then each package compiled after those it
%% needs, a package no longer current compiled again. The build's errors and
%% `--verbose`'s lines, the root package's and each package's, go where `ern
%% build` writes them, and nowhere where the build is Silent. What it
%% writes every user may read, whatever the host's mask (opened/1). The
%% outcome: passed; refused, every refusal a line, before anything
%% compiles; or failed, with the packages a module of whose did not
%% compile, in the order they were built, and the packages each package's
%% manifest names.
-spec built(boolean()) ->
          'Passed' | {'Refused', [binary()]} | {'Failed', [binary()], [{binary(), [binary()]}]}.
built(Silent) ->
    {{Job, _}, IsVerbose, Given} = given(),
    {ok, Null} = file:open("/dev/null", [write]),
    ErrorDevice = case Silent of
                      true -> Null;
                      false -> Given
                  end,
    Say = ern_build:verbose([verbose || IsVerbose, not Silent], ErrorDevice),
    try
        Package = ern_package:read(ern_tree:build("package"), installation, atom_to_list(Job),
                                   []),
        Named = ern_package:packages(Package),
        ern_build:package_said([{package_said, Line} || Line <- ern_package:said(Package)], Say),
        Options = [{named_package, Each} || Each <- Named]
            ++ [{package_order, ern_package:built_order(Package)}],
        try ern_build:packages_built("ern " ++ atom_to_list(Job), Options, ErrorDevice, Say) of
            {0, _, _} ->
                'Passed';
            {1, _, Broken} ->
                {'Failed', [text(Name) || Name <- Broken],
                 [{text(Name), [text(Used) || Used <- Uses]}
                  || #named_package{name = Name, uses = Uses} <- Named]}
        after
            lists:foreach(fun(#named_package{build = Build}) -> opened(Build) end, Named)
        end
    catch
        throw:{cli_errors, Lines} -> {'Refused', [text(Line) || Line <- Lines]};
        throw:{cli_error, Line} -> {'Refused', [text(Line)]}
    after
        file:close(Null)
    end.

%% Report §11.9: what the build wrote under a package's build, Path, each
%% directory and file one every user may read and its owner alone write,
%% and a file its owner may run one every user may run, whatever the host's
%% mask, which made it; no link is followed.
opened(Path) ->
    case file:read_link_info(Path, [raw]) of
        {ok, #file_info{type = directory}} ->
            _ = file:change_mode(Path, 8#755),
            case file:list_dir_all(Path) of
                {ok, Names} -> [opened(filename:join(Path, Name)) || Name <- Names], ok;
                {error, _} -> ok
            end;
        {ok, #file_info{type = regular, mode = Mode}} when Mode band 8#100 =/= 0 ->
            _ = file:change_mode(Path, 8#755),
            ok;
        {ok, #file_info{type = regular}} ->
            _ = file:change_mode(Path, 8#644),
            ok;
        _ ->
            ok
    end.

text(Chars) ->
    unicode:characters_to_binary(Chars).
