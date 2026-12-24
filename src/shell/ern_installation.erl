%% Report §11.9: the host half of `ern install` and `ern uninstall`, the
%% foreign functions of `Ernest.Install` (src/shell/ernest/install.ern), the
%% two jobs' Ernest, which does the rest over `Fs` and `ern unpack`'s rules
%% (src/shell/ernest/unpack/rules.ern). It answers what must be the
%% toolchain's Erlang: the job's command line; whether the tree is an
%% installation, and where its package and its manual pages stand;
%% whether the job may write a directory; the installation's manifest read
%% by the toolchain's one reader and written whole in `ern config`'s
%% layout; a package's name found at the top of its `src` as directory mode
%% finds a module, and the namespace it takes; the build of the
%% installation's packages, `ern_build`'s, held to the build's rules in the
%% two jobs' words (ern_package:read/4), its errors and `--verbose`'s lines
%% written where `ern build` writes them; and which manual pages are
%% current, each laid out and written by `ern doc --man`'s rules
%% (ern_page).
-module(ern_installation).

-export([given/3, command/0, is_verbose/0, package/0, may_write/1, read_manifest/0, needs/1,
         top_namespace/1, taken/1, manifest_written/1, built/2, manual_directory/0,
         manual_pages/2, page_written/2, namespace_of/1]).

-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").
-include_lib("builder/include/ern_page.hrl").

%% Report §11.9: an entry of the installation's manifest as
%% `Ernest.Unpack.Rules.Entry`, its name, its version, its `url` and its
%% `sha256`.
-type entry() :: {'Entry', binary(), binary(), ern_rt:option(binary()),
                  ern_rt:option(binary())}.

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
-spec command() -> {'Install', ern_rt:option(binary())} | {'Uninstall', binary()}.
command() ->
    case given() of
        {{install, none}, _, _} -> {'Install', 'None'};
        {{install, Path}, _, _} -> {'Install', {'Some', text(ern_job:shown(Path))}};
        {{uninstall, Name}, _, _} -> {'Uninstall', text(Name)}
    end.

%% Report §11.9: whether the job says what its build writes under
%% `--verbose`, and the package it installed or uninstalled.
-spec is_verbose() -> boolean().
is_verbose() ->
    element(2, given()).

%% Report §11.9: the installation's package, `build/package` under the
%% tree, as a job names a path, where the tree is an installation's; none
%% where it is the repository's own build, which holds no package
%% (ern_tree).
-spec package() -> ern_rt:option({'Path', binary()}).
package() ->
    case ern_tree:is_installation() of
        true -> {'Some', {'Path', text(ern_job:shown(ern_tree:build("package")))}};
        false -> 'None'
    end.

%% Report §11.9: whether the job may write the directory at Path, as the
%% host's test of access answers, which gives no reason. Where it says the
%% directory may not be written, the host is asked why by a change of the
%% directory's mode to the one it has, which touches its times alone where
%% it succeeds, the host giving it the second it is made in (given_mode/3):
%% `read-only file system` where the host answers that the file system is
%% mounted read-only, as `Ernest.Install.ReadOnly`, the reason the host's
%% alone, and `permission denied` for any other answer, as `Denied`. The
%% host's reason, as `Denied`, where the directory's information cannot be
%% read.
-spec may_write({'Path', binary()}) ->
          {'Right', 'Unit'} | {'Left', {'Denied' | 'ReadOnly', binary()}}.
may_write({'Path', Path}) ->
    case file:read_file_info(Path) of
        {ok, #file_info{access = Access}} when Access =:= write; Access =:= read_write ->
            {'Right', 'Unit'};
        {ok, #file_info{mode = Mode}} ->
            case file:change_mode(Path, Mode band 8#7777) of
                {error, erofs} -> {'Left', {'ReadOnly', text(file:format_error(erofs))}};
                _ -> {'Left', {'Denied', text(file:format_error(eacces))}}
            end;
        {error, Error} ->
            {'Left', {'Denied', text(file:format_error(Error))}}
    end.

%% Report §11.9: the installation's manifest, which is there, read by the
%% toolchain's reader: its entries of their form, in its order, or every
%% fault of its form, a line each, naming the file.
-spec read_manifest() -> {'Right', [entry()]} | {'Left', [binary()]}.
read_manifest() ->
    case ern_package:entries_read(filename:join(ern_tree:build("package"), "package.conf")) of
        {ok, Entries} ->
            {'Right', [{'Entry', text(Name), text(Version), ern_rt:option(Url),
                        ern_rt:option(Sha256)}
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

%% Report §11.9, §11.1: a package's name, the namespace at the top of Src,
%% its `src`, which directory mode's walk finds; else the refusals in the
%% walk's order, a module's path the build refuses first and then a `src`
%% with no namespace or several at its top. A walk that cannot be made is
%% refused as directory mode refuses it.
-spec top_namespace({'Path', binary()}) -> {'Right', binary()} | {'Left', [binary()]}.
top_namespace({'Path', Given}) ->
    Src = unicode:characters_to_list(Given),
    try [placed_at_top(ern_job:found_path(Found), Src) || Found <- ern_job:sources(Src)] of
        Placed ->
            Tops = lists:uniq([Top || {top, Top} <- Placed]),
            Shown = ern_job:shown(Src),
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
    [Top | _] = Components = filename:split(filename:rootname(ern_job:relative(Path, Src))),
    try
        lists:foreach(fun(Component) -> ern_build:shape(ern_job:shown(Path), Component) end,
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
-spec taken(binary()) -> ern_rt:option(binary()).
taken(Name) ->
    case ern_package:taken_by(unicode:characters_to_list(Name)) of
        none -> 'None';
        {Segment, Whose} -> {'Some', text(["the package ", Name, " names ", Segment, Whose])}
    end.

%% Report §11.9, §11.3: the installation's manifest written whole, in `ern
%% config`'s layout, its `ernest` the release of the running `ern`, the
%% three numbers of its version text, which a manifest holds, and its
%% `packages` Entries, each its name, its version, and its `url` and its
%% `sha256` where it has them. Every user may read it and its owner alone
%% write it, whatever the host's mask, and a link there is replaced. A file
%% that cannot be written is refused with its path and the host's reason.
-spec manifest_written([entry()]) -> {'Right', 'Unit'} | {'Left', binary()}.
manifest_written(Entries) ->
    Packages = [{object, [{<<"name">>, Name}, {<<"version">>, Version}]
                         ++ [{<<"url">>, Url} || {'Some', Url} <- [Given]]
                         ++ [{<<"sha256">>, Sha256} || {'Some', Sha256} <- [Digest]]}
                || {'Entry', Name, Version, Given, Digest} <- Entries],
    Json = ern_conf:written({object, [{<<"ernest">>, text(ern_package:running_release())},
                                      {<<"packages">>, Packages}]}),
    Manifest = filename:join(ern_tree:build("package"), "package.conf"),
    try ern_job:write_output(Manifest, Json, 8#644) of
        ok -> {'Right', 'Unit'}
    catch
        throw:{cli_error, Refusal} -> {'Left', text(Refusal)}
    end.

%% Report §11.9, §11.1: the installation's packages built, its package as
%% the root package, as `ern build` builds a project's named packages: its
%% manifest read and held to the build's rules, in the two jobs' words,
%% then each package compiled after those it needs, a package no longer
%% current compiled again. The build's errors and `--verbose`'s lines, the
%% root package's and each package's, go where `ern build` writes them, and
%% nowhere where the build is silent. What it writes every user may read,
%% whatever the host's mask (opened/1).
%%
%% Entered is the package the job entered, its name and what stays where it
%% is refused, which the refusal of it as too early says
%% (ern_package:read/4), and none where the job entered none.
%%
%% The outcome: passed; refused, every refusal a line, before anything
%% compiles; or failed, with the packages a module of whose did not
%% compile, in the order they were built, every package in the build's
%% order (ern_package:built_order/1) with the packages its manifest names,
%% and the namespaces of the modules that did not compile or were left
%% uncompiled, whose pages are not written (§11.4).
-spec built(ern_rt:option({binary(), binary()}), boolean()) ->
          'Passed' | {'Refused', [binary()]}
          | {'Failed', [binary()], [{binary(), [binary()]}], [binary()]}.
built(Entered, IsSilent) ->
    {{Job, _}, IsVerbose, JobDevice} = given(),
    Given = [{entered, {unicode:characters_to_list(Name), unicode:characters_to_list(Stays)}}
             || {'Some', {Name, Stays}} <- [Entered]],
    case IsSilent of
        true ->
            {ok, Null} = file:open("/dev/null", [write]),
            try
                built(atom_to_list(Job), Given, IsVerbose, Null)
            after
                file:close(Null)
            end;
        false ->
            built(atom_to_list(Job), Given, IsVerbose, JobDevice)
    end.

%% The installation's packages built by the job Job, given Given, as
%% ern_package:read/4 takes it, its errors and `--verbose`'s lines written
%% on ErrorDevice.
built(Job, Given, IsVerbose, ErrorDevice) ->
    Say = ern_build:verbose([verbose || IsVerbose], ErrorDevice),
    try
        Package = ern_package:read(ern_tree:build("package"), installation, Job, Given),
        Named = ern_package:packages(Package),
        ern_build:package_said([{package_said, Line} || Line <- ern_package:said(Package)], Say),
        Options = [{named_package, Each} || Each <- Named]
            ++ [{package_order, ern_package:built_order(Package)}],
        try ern_build:packages_built("ern " ++ Job, Options, ErrorDevice, Say) of
            {0, _, _} ->
                'Passed';
            {1, Built, Broken} ->
                {'Failed', [text(Name) || Name <- Broken],
                 [{text(Name), [text(Used) || Used <- Uses]}
                  || Name <- ern_package:built_order(Package),
                     #named_package{uses = Uses} <- [lists:keyfind(Name, #named_package.name,
                                                                   Named)]],
                 [text(ern_namespace:text(Namespace))
                  || #named_package{failed = Failed} <- maps:values(Built),
                     Namespace <- Failed]}
        after
            lists:foreach(fun(#named_package{build = Build}) -> opened(Build) end, Named)
        end
    catch
        throw:{cli_errors, Lines} -> {'Refused', [text(Line) || Line <- Lines]};
        throw:{cli_error, Line} -> {'Refused', [text(Line)]}
    end.

%% Report §11.9: what the build wrote under a package's build, Path, each
%% directory and file one every user may read and its owner alone write,
%% and a file its owner may run one every user may run, whatever the host's
%% mask, which made it; no link is followed.
opened(Path) ->
    case file:read_link_info(Path, [raw]) of
        {ok, #file_info{type = directory, mode = Mode}} ->
            given_mode(Path, Mode, 8#755),
            case file:list_dir_all(Path) of
                {ok, Names} -> lists:foreach(fun(Name) -> opened(filename:join(Path, Name)) end,
                                             Names);
                {error, _} -> ok
            end;
        {ok, #file_info{type = regular, mode = Mode}} when Mode band 8#100 =/= 0 ->
            given_mode(Path, Mode, 8#755);
        {ok, #file_info{type = regular, mode = Mode}} ->
            given_mode(Path, Mode, 8#644);
        _ ->
            ok
    end.

%% Report §11.9, §11.1, §11.4: Path given the mode Wanted where its mode,
%% Mode, is another, and left as it is where it is that one. The host's
%% change of a mode, file:change_mode/2, gives the file the second it is
%% made in as its time too, and a package no change reaches is current:
%% its build keeps its times, and so its pages stay as new as what they
%% are made from.
given_mode(_, Mode, Wanted) when Mode band 8#7777 =:= Wanted ->
    ok;
given_mode(Path, _, Wanted) ->
    _ = file:change_mode(Path, Wanted),
    ok.

%% Report §11.9: the directory the installation's manual pages stand in,
%% `share/man/man3` beneath the prefix, where `man` finds Ernest's own, as
%% a job names a path (ern_job:shown/1).
-spec manual_directory() -> {'Path', binary()}.
manual_directory() ->
    {'Path', text(ern_job:shown(filename:join(manual_root(), "man3")))}.

%% The prefix's `share/man`, the prefix being two directories above the
%% toolchain's tree, `lib/ernest` (docs/design/install.md).
manual_root() ->
    Prefix = filename:dirname(filename:dirname(ern_tree:tree())),
    filename:join([Prefix, "share", "man"]).

%% Report §11.9, §11.4: the manual page of each module of the installed
%% packages but those of the packages Broken and the modules Uncompiled, by
%% their namespaces, in `share/man/man3` as `ern doc --man` names a
%% directory's, each laid out from the package's build where it is not
%% current, the comment at the head of its source naming the module's
%% source from the package's directory, `src/epx.ern`, and its footer the
%% package and the version installed, `epx 0.7.0`, which the package's
%% `VERSION` holds, and none where it is current. In the manifest's
%% order, each package's modules in the order of their namespaces. A
%% package whose directory holds no `src` has no module, as its build
%% reads it (ern_build:packages_built/4), and so no page.
-spec manual_pages([binary()], [binary()]) ->
          [{'Page', {'Path', binary()}, ern_rt:option(binary())}].
manual_pages(Broken, Uncompiled) ->
    {{Job, _}, _, _} = given(),
    Package = ern_package:read(ern_tree:build("package"), installation, atom_to_list(Job), []),
    Code = ern_page:code_modified(man),
    lists:append([package_pages(Named, Uncompiled, Code)
                  || #named_package{name = Name, src = Src} = Named
                         <- ern_package:packages(Package),
                     not lists:member(text(Name), Broken), filelib:is_dir(Src)]).

package_pages(#named_package{version = Version, src = Src, build = Build}, Uncompiled, Code) ->
    {Found, _} = ern_build:modules_of(ern_job:sources(Src), Src, tree,
                                      ern_build:load_path([])),
    Modules = lists:sort([Module || #build_module{namespace = Namespace} = Module <- Found,
                                    not lists:member(text(ern_namespace:text(Namespace)),
                                                     Uncompiled)]),
    Pages = ern_page:pages(man, Modules, false, Build, manual_root(),
                           fun(#build_module{relative = Relative}) ->
                               filename:join("src", Relative)
                           end,
                           {filename:join(filename:dirname(Src), "VERSION"), Version}),
    Outdated = ern_page:outdated(Pages, Code),
    Compiled = ern_page:read_compiled([Module || #build_module{namespace = Namespace} = Module
                                                     <- Modules,
                                                 lists:keymember(Namespace, #page.namespace,
                                                                 Outdated)],
                                      Build, fun(_) -> ok end),
    LaidOut = maps:from_list([{File, text(Make(Compiled))}
                              || #page{file = File, make = Make, namespace = Namespace}
                                     <- Outdated,
                                 is_map_key(Namespace, Compiled)]),
    [{'Page', {'Path', text(ern_job:shown(File))}, ern_rt:option(maps:get(File, LaidOut, none))}
     || #page{file = File} <- Pages].

%% Report §11.9, §11.4: a page written whole at Page, every user may read
%% it and its owner alone write it, whatever the host's mask, and a link or
%% anything else there that is no regular file replaced, as `ern doc`
%% writes one (ern_job:write_output/3). A page that cannot be written is
%% refused with its path and the host's reason.
-spec page_written({'Path', binary()}, binary()) -> {'Right', 'Unit'} | {'Left', binary()}.
page_written({'Path', Page}, Text) ->
    try ern_job:write_output(unicode:characters_to_list(Page), Text, 8#644) of
        ok -> {'Right', 'Unit'}
    catch
        throw:{cli_error, Refusal} -> {'Left', text(Refusal)}
    end.

%% Report §11.9, §4.2: the namespace a package's name gives, `PixelMap` of
%% `pixel_map`, by which its modules' pages are named.
-spec namespace_of(binary()) -> binary().
namespace_of(Name) ->
    {ok, Segment} = ern_namespace:segment(unicode:characters_to_list(Name)),
    text(Segment).

text(Chars) ->
    unicode:characters_to_binary(Chars).
