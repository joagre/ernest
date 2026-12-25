%% Report §11.9: a job's root package read, the directory whose manifest,
%% `package.conf`, the job reads: the running `ern` held to the release
%% the manifest's `ernest` names, a refusal said alone; then the manifest
%% held to its form, the directory every user may write, each entry's
%% namespace, each named package under the root package's `lib`, a path
%% given under `lib`, and, in `ern build`, the named packages' manifests
%% and `VERSION`s held to the root package's by the build's rules, every
%% fault said, a line each, in the order §11.9 gives them, before the job
%% does anything else. It gives the job its named packages, as its load
%% path holds them, and what `--verbose` says of them.
%%
%% The installation's package is read as any root package is, but that no
%% job builds its named packages but `ern install` and `ern uninstall`,
%% which hold the build's rules in their own words, and none holds the
%% running `ern` to its `ernest` or the test of a directory every user may
%% write, and its refusals name `ern install` where a project's name `ern
%% unpack` or `ern build`. Those two jobs read the installation's manifest
%% by this module's reader too, and a package's name and version and the
%% namespace it takes by its tests (entries_read/1, named_in/1, is_name/1,
%% ern_build:is_version/1, taken_by/1).
%%
%% `ern format` reads no root package, and holds the running `ern` to the
%% `ernest` of its working directory's manifest alone (release_held/1).
%%
%% Whether a directory holds a manifest, the look, is the job's
%% (ern_cli:root_package/3), so that a job started where there is none
%% loads nothing of this module.
-module(ern_package).

-export([read/4, release_held/1, is_sticky_open/1, written_earlier/1, packages/1, entries/1,
         entries_read/1, installed_versions/0, named_in/1, built_order/1, said/1, version_held/1,
         version_of/1, version_limit/0, is_name/1, taken_by/1, segments_taken/0,
         running_release/0]).

-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").

-define(FIELDS, [<<"ernest">>, <<"packages">>]).
%% Report §11.9: the most a job reads of a manifest and of a `VERSION`,
%% each far past any of its form.
-define(MANIFEST_LIMIT, 1024 * 1024).
-define(VERSION_LIMIT, 4096).
%% The fault of a manifest past its limit, which `ern format` says too.
-define(LARGER, "larger than 1 MiB").
-define(ENTRY_FIELDS, [<<"name">>, <<"version">>, <<"url">>, <<"sha256">>]).

%% Report §11.9: the root package as the job read it: its manifest and its
%% `lib`, as the job reached them, whether it is the installation's
%% package, its named packages, each the name and the version of an entry
%% of its form, in the manifest's order, each as the job's load path holds
%% it, its entries with their `url` and their `sha256`, and, in `ern build`,
%% their names in the order it builds them; and, where its manifest's
%% `ernest` names a release earlier than the running `ern`'s and it is not
%% the installation's package, the line the job says where a module of it
%% does not compile.
-record(package, {manifest :: file:filename(),
                  lib :: file:filename(),
                  installation = false :: boolean(),
                  named :: [{string(), string()}],
                  packages :: [#named_package{}],
                  entries = [] :: [entry()],
                  order = [] :: [string()],
                  written_earlier = none :: string() | none}).

%% Report §11.9: an entry of its form (ern_build.hrl).
-type entry() :: #package_entry{}.

%% Report §11.9: a manifest as it was read: its faults of form, in the
%% order of where each stands; its `ernest` where that is of its form, and
%% none otherwise; its entries of their form, each a name and a version,
%% the first of each name, and the same entries with their `url` and their
%% `sha256`; and every name an entry gives that is of its form, the entry's
%% or not.
-record(form, {faults = [] :: [string()],
               ernest = none :: string() | none,
               named = [] :: [{string(), string()}],
               entries = [] :: [entry()],
               names = [] :: [string()]}).

%% Report §11.9: a named package placed under `lib`, as `ern build` reads
%% it: its entry's name and version, its directory under `lib`, and its
%% manifest as read, the lines of its faults of form, each naming its file,
%% and the #form{}.
-record(placed_package, {name :: string(),
                         version :: string(),
                         directory :: file:filename(),
                         form_lines :: [string()],
                         form :: #form{}}).

-opaque package() :: #package{}.
-export_type([package/0, entry/0]).

%% Report §11.9: the root package Dir, which holds a manifest, Place being
%% where it is, the `working_directory` the job was started in, the
%% `package_dir` its `--package-dir` names or the `installation`'s package,
%% read by the job Job, `"build"`, `"doc"`, `"run"`, `"test"`, `"shell"` or
%% `"unpack"`, given the paths Given, as resolved (§11), each an `{argument,
%% Path}`, the `{build_root, Path}` its `--build-root` names or the
%% `{doc_root, Path}` its `--doc-root` names; or by `"install"` or
%% `"uninstall"`, given no path but, where the job entered a package,
%% `{entered, {Name, Stays}}`, its name and what stays where it is refused.
%% The job's load path takes each named package's build, and its `ebin` too
%% where the job runs code.
%%
%% Every job refuses a running `ern` of a release earlier than the one the
%% manifest's `ernest` names, where it is of its form, whatever the
%% manifest's other faults, and a job refused so says that line alone,
%% before any other test is made (held_to_release/3). `ern unpack` refuses
%% no named package that is not under `lib`, which it puts there. `ern
%% build` and `ern doc` refuse a path given under `lib`, and `ern build`
%% alone holds the build's rules, where the root package is not the
%% installation's; where it is, `"install"` and `"uninstall"` hold them, in
%% their own words (rules/3). A job that cannot read the manifest has one
%% fault of its form, and the other groups are said all the same. Every
%% fault is thrown, a line each, as `{cli_errors, Lines}`, which the job
%% writes after its name, each holding no control character
%% (ern_job:control_free/1).
-spec read(file:filename(), working_directory | package_dir | installation, string(),
           [{argument | build_root | doc_root, file:filename()}
            | {entered, {string(), string()}}]) -> package().
read(Dir, Place, Job, Given) ->
    Manifest = filename:join(Dir, "package.conf"),
    Lib = filename:join(Dir, "lib"),
    #form{faults = Form, named = Named, entries = Entries, ernest = Ernest} = RootForm
        = manifest(Manifest),
    Shown = ern_job:shown(Manifest),
    Installed = Place =:= installation,
    held_to_release(Installed, Shown, Ernest),
    Packages = [{Name, Version, filename:join(Lib, Name)} || {Name, Version} <- Named],
    Open = [ern_job:shown(Dir) ++ ": may be written by every user"
            || Place =:= working_directory, is_sticky_open(Dir)],
    Taken = case Named of
                [] -> [];
                _ -> taken(Named, Shown)
            end,
    {Placed, Unplaced} = lists:partition(fun({_, _, Package}) -> filelib:is_dir(Package) end,
                                         Packages),
    Absent = [lists:flatten([Shown, ": ", Name, " ", Version, " is not under ",
                             ern_job:shown(Lib), "; ", placer(Installed), " puts it there"])
              || Job =/= "unpack", {Name, Version, _} <- Unplaced],
    Under = [Line || Job =:= "build" orelse Job =:= "doc", GivenPath <- Given,
                     Line <- given_under_lib(Job, GivenPath, Lib, Named, builder(Installed))],
    %% report §11.9: `ern build` alone reads the named packages' manifests,
    %% each under `lib`, which its rules hold and its builds follow, and
    %% none of the installation's package's, which `ern install` and `ern
    %% uninstall` alone build
    Builds = case Installed of
                 false -> Job =:= "build";
                 true -> is_installing(Job)
             end,
    Words = rule_words(Shown, Installed, Given),
    Manifests = [#placed_package{name = Name, version = Version, directory = Package,
                                 form_lines = FormLines, form = PackageForm}
                 || Builds, {Name, Version, Package} <- Placed,
                    {FormLines, PackageForm} <- [named_manifest(Words, Package)]],
    Rules = case Builds of
                true -> rules(Words, RootForm, Manifests);
                false -> []
            end,
    case [Shown ++ ": " ++ Fault || Fault <- Form] ++ Open ++ Taken ++ Absent ++ Under ++ Rules of
        [] -> #package{manifest = Manifest, lib = Lib, installation = Installed, named = Named,
                       packages = named_packages(Manifest, Packages, Builds, Job, Manifests,
                                                 Installed),
                       entries = Entries, order = in_built_order(Manifests),
                       written_earlier = root_written_earlier(Installed, Shown, Ernest)};
        Lines -> throw({cli_errors, [ern_job:control_free(Line) || Line <- Lines]})
    end.

%% Report §11.9: the job that puts a named package under `lib`, `ern
%% install` in the installation's package and `ern unpack` in any other,
%% and the job that builds it, `ern install` there and `ern build` in any
%% other, as a refusal names them.
placer(true) -> "ern install";
placer(false) -> "ern unpack".

builder(true) -> "ern install";
builder(false) -> "ern build".

%% Report §11.9: the running `ern` held to the release Ernest the root
%% package's manifest, Shown, names in its `ernest`, where it is of its
%% form, the refusal thrown alone; the installation's package is held to no
%% such test.
held_to_release(true, _Shown, _Ernest) ->
    ok;
held_to_release(false, Shown, Ernest) ->
    case written_for(Shown ++ ": written for ern from ", Ernest, running()) of
        [] -> ok;
        Lines -> throw({cli_errors, [ern_job:control_free(Line) || Line <- Lines]})
    end.

%% Report §11.9: `ern format`'s test, started in the directory Dir, which
%% holds the name `package.conf`: the running `ern` held to the release the
%% manifest's `ernest` names, where it is of its form, the refusal thrown
%% as a root package's (held_to_release/3), and nothing else of the
%% manifest refused but its size: one larger than 1 MiB, of which no more
%% is read, is refused in the same way. A manifest the job cannot read, one
%% that is not JSON, and one whose `ernest` is not there or not of its form
%% hold it to none.
-spec release_held(file:filename()) -> ok.
release_held(Dir) ->
    Manifest = filename:join(Dir, "package.conf"),
    Shown = ern_job:shown(Manifest),
    case text(Manifest) of
        {ok, Text} ->
            #form{ernest = Ernest} = form(Text),
            held_to_release(false, Shown, Ernest);
        {fault, ?LARGER} ->
            throw({cli_errors, [ern_job:control_free(Shown ++ ": " ++ ?LARGER)]});
        {fault, _} ->
            ok
    end.

%% Report §11.9: the line a job says where a module of the root package,
%% its manifest Shown, does not compile and the manifest's `ernest`,
%% Ernest, names a release earlier than the running `ern`'s, which names
%% the manifest and ends with no remedy; none for the installation's
%% package, whose `ernest` `ern install` writes.
root_written_earlier(true, _Shown, _Ernest) ->
    none;
root_written_earlier(false, Shown, Ernest) ->
    earlier_line(Shown ++ ": written for ern ", Ernest, "", running()).

%% Report §11.9: the jobs that build the installation's packages.
is_installing(Job) ->
    Job =:= "install" orelse Job =:= "uninstall".

%% Report §11.9: how the build's rules are said: `ern build`'s after the
%% root package's manifest, `{manifest, Shown}`, and those of `ern install`
%% and `ern uninstall`, the only jobs that build the installation's
%% packages, `{installed, Entered}`, which name no manifest and speak of
%% what is installed, Entered being the package the job entered and what
%% stays where it is refused, or none; and each line's beginning, the
%% manifest and a colon or nothing.
rule_words(_Shown, true, Given) -> {installed, proplists:get_value(entered, Given, none)};
rule_words(Shown, false, _Given) -> {manifest, Shown}.

said_by({manifest, Shown}) -> Shown ++ ": ";
said_by({installed, _}) -> "".

%% Report §11.9: a manifest's faults of form, read where it is a file the
%% job can read, its fault otherwise.
manifest(Manifest) ->
    case text(Manifest) of
        {ok, Text} -> form(Text);
        {fault, Fault} -> #form{faults = [Fault]}
    end.

%% Report §11.9, §11: the manifest's text, or the one fault of its form
%% that keeps it from being read: a manifest larger than 1 MiB, of which no
%% more is read; a link to nothing, which names nothing; and any other file
%% the job cannot read, a name that reaches no regular file among them
%% (ern_job:regular_bytes/2), refused with its reason.
text(Manifest) ->
    case ern_job:regular_bytes(Manifest, ?MANIFEST_LIMIT) of
        {ok, Text} -> {ok, Text};
        larger -> {fault, ?LARGER};
        {error, enoent} -> {fault, file:format_error(enoent)};
        {error, Error} -> {fault, ern_job:reason(Error)}
    end.

%% Report §11.9: whether every user may write the directory Dir, and it has
%% the sticky bit: its mode lets those write it who are neither its owner
%% nor of its group, and its owner is not tested. One stat, made only where
%% Dir holds the name `package.conf`: the working directory where the job
%% has a root package there, and, report §11.2, the directory whose
%% manifest the ending of a module found nowhere would read
%% (ern_cli:finder/4). A directory whose mode the host will not give
%% refuses the job with the host's reason, as one whose manifest's name
%% cannot be looked for does: only a directory changed since that look
%% gives it.
-spec is_sticky_open(file:filename()) -> boolean().
is_sticky_open(Dir) ->
    case file:read_file_info(Dir) of
        {ok, #file_info{mode = Mode}} -> Mode band 8#1002 =:= 8#1002;
        {error, Error} -> ern_job:refused(Dir, Error)
    end.

%% Report §11.9, §11.1, §11.2: each named package, in the manifest's
%% order, with its entry's version, its build and its `src`, absolute, and
%% the directories it puts on the job's load path: its build, and its
%% `ebin` where the job runs code, `ern run`, `ern test` and `ern shell`,
%% each that is there; and where the job Builds them, `ern build` outside
%% the installation's package, its build whether it is there or not, and
%% the named packages its own manifest names, as Manifests read it, and
%% the line said where a module of it does not compile and its manifest
%% names an earlier release, which names the package and ends with its
%% remedy (earlier_remedy/2). Each says whether its manifest is the
%% installation's package's, Installed.
named_packages(Manifest, Packages, Builds, Job, Manifests, Installed) ->
    Directories = case lists:member(Job, ["run", "test", "shell"]) of
                      true -> ["build", "ebin"];
                      false -> ["build"]
                  end,
    [#named_package{name = Name,
                    version = Version,
                    build = ern_job:absolute(filename:join(Package, "build")),
                    src = ern_job:absolute(filename:join(Package, "src")),
                    roots = [Root || Directory <- Directories,
                                     Root <- [ern_job:absolute(filename:join(Package,
                                                                             Directory))],
                                     Builds orelse filelib:is_dir(Root)],
                    manifest = ern_job:absolute(Manifest),
                    installation = Installed,
                    uses = [Used || #placed_package{form = #form{named = Uses}}
                                        <- [Placed], {Used, _} <- Uses,
                                    lists:keymember(Used, 1, Packages)],
                    written_earlier = case Placed of
                                          #placed_package{form = #form{ernest = Ernest}} ->
                                              earlier_line(lists:flatten([Name, " ", Version,
                                                                          " is written for ern "]),
                                                           Ernest,
                                                           earlier_remedy(Installed, Name),
                                                           running());
                                          false ->
                                              none
                                      end}
     || {Name, Version, Package} <- Packages,
        Placed <- [lists:keyfind(Name, #placed_package.name, Manifests)]].

%% Report §11.9: the line a job says where a module of the root package
%% does not compile and its manifest's `ernest` names a release earlier
%% than the running `ern`'s, which the job's options carry as
%% `{written_earlier, Line}`; none where it names none such, and for the
%% installation's package.
-spec written_earlier(package()) -> string() | none.
written_earlier(#package{written_earlier = Line}) ->
    Line.

%% The named packages, which the job's options carry as `{named_package,
%% Package}` to its load path, after the options' directories and before
%% the toolchain's libraries (ern_build:load_path/1).
-spec packages(package()) -> [#named_package{}].
packages(#package{packages = Packages}) ->
    Packages.

%% Report §11.9: the root package's entries of their form, in the
%% manifest's order, the first of each name, each with its `url` and its
%% `sha256` where it has them, which `ern unpack` reads.
-spec entries(package()) -> [entry()].
entries(#package{entries = Entries}) ->
    Entries.

%% Report §11.9: the entries of the manifest Manifest, a file that is
%% there, of their form, the first of each name, in its order, as entries/1
%% gives a root package's; or every fault of its form, a line each, after
%% the file, each holding no control character. `ern install` and `ern
%% uninstall` read the installation's manifest so before they write it.
-spec entries_read(file:filename()) -> {ok, [entry()]} | {faults, [string()]}.
entries_read(Manifest) ->
    case manifest(Manifest) of
        #form{faults = [], entries = Entries} ->
            {ok, Entries};
        #form{faults = Faults} ->
            {faults, [ern_job:control_free(ern_job:shown(Manifest) ++ ": " ++ Fault)
                      || Fault <- Faults]}
    end.

%% Report §11.9: the version at which the installation's package holds
%% each package, by its name, as its manifest's entries give them; none
%% where its manifest is not there or is not of its form, since a refusal
%% of a module found nowhere, which alone asks, says nothing more for it
%% (ern_build:installed_ending/2). One read of the manifest gives them all.
-spec installed_versions() -> #{string() => string()}.
installed_versions() ->
    case entries_read(filename:join(ern_tree:build("package"), "package.conf")) of
        {ok, Entries} ->
            maps:from_list([{Name, Version}
                            || #package_entry{name = Name, version = Version} <- Entries]);
        {faults, _} ->
            #{}
    end.

%% Report §11.9: the names the entries of the package Package's manifest
%% give, each entry of its form, in its order, none where it holds no name
%% `package.conf`: the packages it needs, which `ern uninstall` holds an
%% installed package to.
-spec named_in(file:filename()) -> [string()].
named_in(Package) ->
    Manifest = filename:join(Package, "package.conf"),
    case file:read_link_info(Manifest, [raw]) of
        {error, enoent} ->
            [];
        _ ->
            #form{named = Named} = manifest(Manifest),
            [Name || {Name, _} <- Named]
    end.

%% Report §11.9: the names of the named packages in the order `ern build`
%% builds them, which its options carry as `{package_order, Names}`
%% (ern_build:compile/4); none for any other job.
-spec built_order(package()) -> [string()].
built_order(#package{order = Order}) ->
    Order.

%% Report §11.9: the named packages under `lib`, Manifests, each after the
%% packages its manifest names and otherwise in the root package's order,
%% as a directory's modules are ordered (§11.1); the rules have refused a
%% cycle among them.
in_built_order(Manifests) ->
    Order = [Name || #placed_package{name = Name} <- Manifests],
    Uses = maps:from_list([{Name, [Used || Used <- Order, lists:keymember(Used, 1, Named)]}
                           || #placed_package{name = Name, form = #form{named = Named}}
                                  <- Manifests]),
    {Built, _} = lists:foldl(fun(Name, Acc) -> ordered(Name, Uses, Acc) end, {[], #{}}, Order),
    lists:reverse(Built).

ordered(Name, _Uses, {_, Seen} = Acc) when is_map_key(Name, Seen) ->
    Acc;
ordered(Name, Uses, {Built, Seen}) ->
    {Built1, Seen1} = lists:foldl(fun(Used, Acc) -> ordered(Used, Uses, Acc) end,
                                  {Built, Seen#{Name => true}}, maps:get(Name, Uses)),
    {[Name | Built1], Seen1}.

%% Report §11.1, §11.2, §11.4: the lines `--verbose` says of the root
%% package: the manifest, and each named package with the version its
%% `VERSION` holds, read for this line, which `ern build` says once its
%% rules have held the `VERSION` to its entry, and, where its
%% directory under `lib` is a link, the link's target, taken from `lib` with
%% no further link followed, and else, where the root package is the
%% installation's, its directory, each written as a path is. The job's
%% options carry them as `{package_said, Line}`.
-spec said(package()) -> [string()].
said(#package{manifest = Manifest, lib = Lib, installation = Installed, named = Named}) ->
    ["manifest " ++ ern_job:shown(Manifest)
     | [lists:flatten(["package ", Name, " ", version_said(Package),
                       placed_at(Lib, Package, Installed)])
        || {Name, _} <- Named, Package <- [filename:join(Lib, Name)]]].

placed_at(Lib, Package, Installed) ->
    case {linked_from(Lib, Package), Installed} of
        {[], true} -> [" at ", ern_job:shown(Package)];
        {Linked, _} -> Linked
    end.

version_said(Package) ->
    case version_held(Package) of
        {version, Version} -> Version;
        _ -> "no version"
    end.

%% Report §11.9: a package's version, its `VERSION`'s one line, which holds
%% a version and ends in a line feed; `absent` where the package holds no
%% name `VERSION`, and `not_of_form` for any other, which gives it no
%% version. A file the job cannot read, a name that reaches no regular file
%% among them (report §11), is one of no form, and so is one longer than
%% 4 KiB, of which no more is read. `ern unpack` and `ern install` ask it of
%% what stands under `lib` and of a package's directory
%% (ern_unpack:held_version/1).
-spec version_held(file:filename()) -> absent | not_of_form | {version, string()}.
version_held(Package) ->
    File = filename:join(Package, "VERSION"),
    case file:read_link_info(File, [raw]) of
        {error, enoent} ->
            absent;
        _ ->
            case ern_job:regular_bytes(File, ?VERSION_LIMIT) of
                {ok, Text} -> version_of(Text);
                _ -> not_of_form
            end
    end.

%% Report §11.9: the version a `VERSION`'s bytes, Text, hold, one line that
%% holds a version and ends in a line feed, and `not_of_form` for any
%% other, one longer than 4 KiB among them; the one test, which `ern
%% unpack` asks of an archive's `VERSION` too (ern_unpack:version_of/1).
-spec version_of(binary()) -> not_of_form | {version, string()}.
version_of(Text) when byte_size(Text) > ?VERSION_LIMIT ->
    not_of_form;
version_of(Text) ->
    version_line(binary:split(Text, <<"\n">>)).

%% Report §11.9: the most a job reads of a `VERSION`, 4 KiB, which `ern
%% unpack` holds an archive's to before it extracts it.
-spec version_limit() -> pos_integer().
version_limit() ->
    ?VERSION_LIMIT.

version_line([Version, <<>>]) ->
    case ern_build:is_version(Version) of
        true -> {version, binary_to_list(Version)};
        false -> not_of_form
    end;
version_line(_) ->
    not_of_form.

%% Report §11.1, §11.5: where a named package's directory is a link, its
%% target taken from `lib`, written as a path is; a target that is not
%% UTF-8 has each byte past ASCII written `\xHH`, segment by segment, and is
%% then written as a path is, its `.` and `..` resolved.
linked_from(Lib, Package) ->
    case file:read_link_all(Package) of
        {ok, Target} when is_list(Target) ->
            [" at ", ern_job:shown(filename:join(Lib, Target))];
        {ok, Target} ->
            Segments = [ern_job:bytes_text(Segment) || Segment <- filename:split(Target)],
            [" at ", ern_job:shown(filename:join([Lib | Segments]))];
        {error, _} ->
            []
    end.

%%
%% The manifest's form
%%

%% Report §11.9: the manifest read from its text, a #form{}. One that holds
%% a number too large for the host has that one fault, and its `ernest`
%% all the same, which the release test reads.
form(Text) ->
    case ern_conf:decoded(Text) of
        {ok, Decoded} ->
            case ern_conf:pairs("the file", Decoded, ?FIELDS) of
                not_object ->
                    #form{faults = ["the file is not a JSON object"]};
                Said ->
                    Judged = [field(Item) || Item <- Said],
                    Given = [Name || {field, Name, _} <- Said],
                    Absent = [Fault || {Field, Fault} <- [{<<"ernest">>, "names no ernest"},
                                                          {<<"packages">>, "names no packages"}],
                                       not lists:member(Field, Given)],
                    #form{faults = lists:append([Faults || #form{faults = Faults} <- Judged])
                              ++ Absent,
                          ernest = version_given(<<"ernest">>, Said),
                          named = lists:append([Named || #form{named = Named} <- Judged]),
                          entries = lists:append([Listed || #form{entries = Listed} <- Judged]),
                          names = lists:append([Names || #form{names = Names} <- Judged])}
            end;
        {fault, Fault, none} ->
            #form{faults = [Fault]};
        {fault, Fault, Decoded} ->
            Ernest = case ern_conf:pairs("the file", Decoded, ?FIELDS) of
                         not_object -> none;
                         Said -> version_given(<<"ernest">>, Said)
                     end,
            #form{faults = [Fault], ernest = Ernest}
    end.

field({fault, Fault}) -> #form{faults = [Fault]};
field({field, <<"ernest">>, Value}) -> #form{faults = version_faults("ernest", Value)};
field({field, <<"packages">>, Entries}) when is_list(Entries) -> entries_judged(Entries);
field({field, <<"packages">>, _}) -> #form{faults = ["packages is not a JSON array"]}.

%% Report §11.9: each entry's faults, the entries of their form, and the
%% names the entries give; an entry that names a package an earlier entry
%% names has that fault too, after its own.
entries_judged(Items) ->
    {Judged, Names} = lists:mapfoldl(fun entry/2, [], Items),
    #form{faults = lists:append([Faults || {Faults, _} <- Judged]),
          named = [{Name, Version} || {_, Entry} <- Judged,
                                      #package_entry{name = Name, version = Version} <- Entry],
          entries = lists:append([Entry || {_, Entry} <- Judged]),
          names = Names}.

%% One entry judged, Earlier holding the names the entries before it give;
%% an entry is named by its name where that is of its form, and is `an
%% entry` otherwise.
entry(Item, Earlier) ->
    Name = name_of(Item),
    What = case Name of
               none -> "an entry";
               _ -> "the entry for " ++ Name
           end,
    case ern_conf:pairs(What, Item, ?ENTRY_FIELDS) of
        not_object ->
            {{["an entry is not a JSON object"], []}, Earlier};
        Said ->
            Version = version_given(<<"version">>, Said),
            Given = [Field || {field, Field, _} <- Said],
            Faults = lists:append([entry_faults(What, Pair) || Pair <- Said])
                ++ [What ++ " has no name" || not lists:member(<<"name">>, Given)]
                ++ [What ++ " has no version" || not lists:member(<<"version">>, Given)]
                ++ ["two entries name " ++ Name || Name =/= none, lists:member(Name, Earlier)],
            Entry = [#package_entry{name = Name, version = Version,
                                    url = string_given(<<"url">>, Said),
                                    sha256 = string_given(<<"sha256">>, Said)} || Faults =:= []],
            {{Faults, Entry}, [Name || Name =/= none] ++ Earlier}
    end.

%% The name an entry's first `name` gives, where it is of its form.
name_of({object, Pairs}) ->
    case lists:keyfind(<<"name">>, 1, Pairs) of
        {_, Name} when is_binary(Name) ->
            case is_name(Name) of
                true -> binary_to_list(Name);
                false -> none
            end;
        _ ->
            none
    end;
name_of(_) ->
    none.

%% The version the first Field of an object gives, an entry's `version` or
%% a manifest's `ernest`, where it is of its form.
version_given(Field, Said) ->
    case lists:keyfind(Field, 2, Said) of
        {field, _, Version} when is_binary(Version) ->
            case ern_build:is_version(Version) of
                true -> binary_to_list(Version);
                false -> none
            end;
        _ ->
            none
    end.

%% The string the first Field of an entry gives, its `url` or its `sha256`,
%% or none where it gives none; called where the entry is of its form.
string_given(Field, Said) ->
    case lists:keyfind(Field, 2, Said) of
        {field, _, Value} -> Value;
        false -> none
    end.

%% Report §11.9: a field of an entry held to its form.
entry_faults(_What, {fault, Fault}) ->
    [Fault];
entry_faults(What, {field, <<"name">>, Value}) ->
    case is_binary(Value) of
        false -> [What ++ "'s name is not a string"];
        true ->
            [What ++ "'s name is not words joined by `_`, each a lowercase letter, then"
             " lowercase letters and digits: " ++ ern_conf:quoted(Value) || not is_name(Value)]
    end;
entry_faults(What, {field, <<"version">>, Value}) ->
    version_faults(What ++ "'s version", Value);
entry_faults(What, {field, <<"url">>, Value}) ->
    case is_binary(Value) of
        false -> [What ++ "'s url is not a string"];
        true -> [What ++ "'s url is not an https URL: " ++ ern_conf:quoted(Value)
                 || not is_url(Value)]
    end;
entry_faults(What, {field, <<"sha256">>, Value}) ->
    case is_binary(Value) of
        false -> [What ++ "'s sha256 is not a string"];
        true ->
            [What ++ "'s sha256 is not 64 hexadecimal digits, their letters lowercase: "
             ++ ern_conf:quoted(Value) || not is_digest(Value)]
    end.

version_faults(What, Value) when is_binary(Value) ->
    [What ++ " is not three numbers joined by `.`, none written with a leading zero: "
     ++ ern_conf:quoted(Value) || not ern_build:is_version(Value)];
version_faults(What, _Value) ->
    [What ++ " is not a string"].

%% Report §11.9, §11.1: a name is written as a file's name is.
-spec is_name(binary()) -> boolean().
is_name(Name) ->
    ern_namespace:is_component(unicode:characters_to_list(Name)).

%% Report §11.9: an https URL, its scheme read as RFC 3986 reads one, with
%% no regard to case.
is_url(Text) ->
    case uri_string:parse(Text) of
        #{scheme := Scheme, host := Host} when Host =/= <<>> ->
            string:lowercase(Scheme) =:= <<"https">>;
        _ ->
            false
    end.

%% Report §11.9: 64 hexadecimal digits, their letters lowercase.
is_digest(Text) ->
    byte_size(Text) =:= 64
        andalso lists:all(fun(Digit) -> (Digit >= $0 andalso Digit =< $9)
                                            orelse (Digit >= $a andalso Digit =< $f)
                          end, binary_to_list(Text)).

%%
%% The namespaces
%%

%% Report §11.9, §4.2: each entry whose namespace §4.2 takes, or a library
%% of the toolchain's own provides, refused in the manifest's order.
taken(Named, Shown) ->
    [lists:flatten([Shown, ": the entry for ", Name, " names ", Segment, Whose])
     || {Name, _} <- Named, {Segment, Whose} <- [taken_by(Name)]].

%% Report §11.9, §4.2: the namespace the package Name takes, with whose it
%% is, where §4.2 takes it or a library of the toolchain's own provides it,
%% and none otherwise, which `ern install` asks of a package's name too.
-spec taken_by(string()) -> {string(), string()} | none.
taken_by(Name) ->
    {Taken, Libraries} = namespaces_taken(),
    {ok, Segment} = ern_namespace:segment(Name),
    case {lists:member(Segment, Taken), lists:member(Segment, Libraries)} of
        {true, _} -> {Segment, ", which no package may take"};
        {false, true} -> {Segment, ", which a library of the toolchain's own provides"};
        {false, false} -> none
    end.

%% Report §11.9, §4.2: every namespace no package's name may take, those
%% §4.2 takes and those the toolchain's libraries provide, which a job that
%% asks of many names takes once (ern_page:pages/7).
-spec segments_taken() -> [string()].
segments_taken() ->
    {Taken, Libraries} = namespaces_taken(),
    Taken ++ Libraries.

namespaces_taken() ->
    {[atom_to_list(Namespace) || Namespace <- ern_build:taken_namespaces()],
     [ern_build:library_name(Library) || Library <- ern_tree:libraries()]}.

%%
%% A path given under `lib`
%%

%% Report §11.9, §11: the refusal of Path, a path the job was given, an
%% argument, its `--build-root` or its `--doc-root`, as resolved, where it
%% is the root package's `lib`, a named package's directory or a path under
%% one, compared by its segments: `ern build` refuses every such path, and
%% `ern doc` every one but a compiled module given as its argument, which
%% it reads (§11.4). A path under `lib` and under no named package's
%% directory has the text of `lib`. Builder is the job that builds the
%% named packages, which the refusal names.
given_under_lib(Job, {How, Path}, Lib, Named, Builder) ->
    case ern_job:relative(Path, Lib) of
        outside ->
            [];
        Relative ->
            IsRead = Job =:= "doc" andalso How =:= argument
                andalso filename:extension(Path) =:= ".erc" andalso not filelib:is_dir(Path),
            [First | _] = filename:split(Relative),
            case {IsRead, lists:keymember(First, 1, Named)} of
                {true, _} ->
                    [];
                {false, true} ->
                    [lists:flatten([ern_job:shown(Path), " is the package ", First,
                                    "'s, which ", Builder, " builds"])];
                {false, false} ->
                    [ern_job:shown(Lib) ++ " holds the named packages, which " ++ Builder
                     ++ " builds"]
            end
    end.

%%
%% The build's rules
%%

%% Report §11.9: the build's rules broken, a line each: the lines of each
%% named package under `lib`, Manifests, each with its manifest as read, in
%% the order of the root package's entries, then each cycle's, in the Words
%% rule_words/3 gives. The root package's manifest is read as RootForm,
%% whose `ernest` the job held the running `ern` to before, where the root
%% package is not the installation's (held_to_release/3), and which the
%% rules hold to the named packages' in `ern build`'s words alone, in one
%% line among the lines of the package it names (root_release_rule/4).
rules(Words, RootForm, Manifests) ->
    Running = running(),
    Root = root_release_rule(Words, RootForm#form.ernest, Manifests, Running),
    lists:append([package_rules(Words, RootForm, PlacedPackage, Running, Root)
                  || PlacedPackage <- Manifests])
        ++ cycles(said_by(Words), Manifests).

%% Report §11.7: the running `ern`'s release, the three numbers of its
%% version text, and the text whole.
running() ->
    Text = ern_release:version_text(),
    {ern_release:release(running_release()), Text}.

%% Report §11.7, §11.9: the three numbers of the running `ern`'s version
%% text, its release, which `ern install` writes as the installation's
%% `ernest`, a version of the manifest's form.
-spec running_release() -> string().
running_release() ->
    lists:takewhile(fun(Char) -> Char =/= $- andalso Char =/= $+ end, ern_release:version_text()).

%% Report §11.9: the line of a manifest whose `ernest` names a later release
%% than the running `ern`'s, after Said; none where it names none of its form.
written_for(_Said, none, _Running) ->
    [];
written_for(Said, Ernest, {Release, Text}) ->
    [lists:flatten([Said, Ernest, ", and this is ern ", Text])
     || ern_release:release(Ernest) > Release].

%% Report §11.9: the line of a manifest whose `ernest`, Ernest, names an
%% earlier release than the running `ern`'s, after Said and before Remedy,
%% which a job says where a module of its package does not compile; none
%% where it names the running release, a later one or none of its form.
earlier_line(_Said, none, _Remedy, _Running) ->
    none;
earlier_line(Said, Ernest, Remedy, {Release, Text}) ->
    case ern_release:release(Ernest) < Release of
        true -> ern_job:control_free(lists:flatten([Said, Ernest, ", and this is ern ", Text,
                                                    Remedy]));
        false -> none
    end.

%% Report §11.9: what the program can do of a named package Name written
%% for an earlier release, the ending of its line: an installed package's,
%% one of the installation's package, Installed, is installed again in a
%% later release, and any other's is named so in its root package's
%% manifest.
earlier_remedy(true, Name) -> "; install a later release of " ++ Name;
earlier_remedy(false, Name) -> "; name a later release of " ++ Name.

%% Report §11.9: a named package's lines: its manifest's form first, then
%% the rules in the report's order, its `VERSION`, its `ernest` held to the
%% running `ern`'s release, the line of the root package's `ernest`, Root,
%% where it names this package, its entries in its manifest's order, and
%% its modules, each by its path.
package_rules(Words, RootForm, #placed_package{name = Name, version = Version, directory = Package,
                                               form_lines = FormLines, form = Form},
              Running, Root) ->
    Said = lists:flatten([said_by(Words), Name, " ", Version]),
    Later = written_for(Said ++ " is written for ern from ", Form#form.ernest, Running),
    FormLines
        ++ version_rule(Words, Name, Version, Package)
        ++ [Line ++ removed_by(Words, Name) || Line <- Later]
        ++ [Line || {Named, Line} <- [Root], Named =:= Name]
        ++ [lists:flatten([Said, " needs ", Needed, " from ", Least, ", and ", Unmet])
            || {Needed, Least} <- Form#form.named, Unmet <- unmet(Words, Needed, Least, RootForm)]
        ++ modules_outside(Name, Package).

%% Report §11.9: the one line of a root package whose `ernest`, RootErnest,
%% names an earlier release than the latest a named package's of Manifests
%% names, with the name of the first package of that release in the
%% manifest's order, which it names; none where the root package's `ernest`
%% is not of its form, and where a named package's names a release later
%% than the running `ern`'s, whose line the `ernest` this line would write
%% would only meet again. Each release is written as its manifest writes
%% it. `ern build` alone holds the rule: the installation's package, which
%% `ern install` and `ern uninstall` hold the rules of in their own words,
%% is held to none.
root_release_rule({manifest, Shown}, RootErnest, Manifests, {Running, _})
  when RootErnest =/= none ->
    Written = [{ern_release:release(Ernest), Ernest, Name, Version}
               || #placed_package{name = Name, version = Version, form = #form{ernest = Ernest}}
                      <- Manifests,
                  Ernest =/= none],
    Root = ern_release:release(RootErnest),
    case lists:any(fun({Release, _, _, _}) -> Release > Running end, Written) of
        true -> none;
        false -> latest_named(Shown, RootErnest, [Later || {Release, _, _, _} = Later <- Written,
                                                           Release > Root])
    end;
root_release_rule(_Words, _RootErnest, _Manifests, _Running) ->
    none.

latest_named(_Shown, _RootErnest, []) ->
    none;
latest_named(Shown, RootErnest, Later) ->
    {_, Ernest, Name, Version} = lists:keyfind(lists:max([Release || {Release, _, _, _} <- Later]),
                                               1, Later),
    {Name, lists:flatten([Shown, ": written for ern from ", RootErnest, ", and ", Name, " ",
                          Version, " from ", Ernest, "; write \"ernest\": \"", Ernest, "\""])}.

%% Report §11.9: the way out a line of a later release ends with in the
%% two jobs' words, the command that removes the installed package Name,
%% but for the package the job entered, whose change the refusal puts back;
%% none in `ern build`'s.
removed_by({installed, {Name, _Stays}}, Name) -> "";
removed_by({installed, _}, Name) -> "; ern uninstall " ++ Name;
removed_by({manifest, _}, _Name) -> "".

%% Report §11.9: a named package's manifest read as the root package's is,
%% each fault of its form naming its file, and the manifest as read; a
%% package that holds no name `package.conf` holds no manifest.
named_manifest(Words, Package) ->
    Manifest = filename:join(Package, "package.conf"),
    case file:read_link_info(Manifest, [raw]) of
        {error, enoent} ->
            {[said_by(Words) ++ ern_job:shown(Package) ++ " holds no package.conf"], #form{}};
        _ ->
            #form{faults = Faults} = Form = manifest(Manifest),
            {[ern_job:shown(Manifest) ++ ": " ++ Fault || Fault <- Faults], Form}
    end.

%% Report §11.9: a named package's `VERSION` of its form, which says its
%% entry's version. Where the package's directory under `lib` holds another
%% version, the line asks for a directory to be removed and put there by
%% the job a refusal of a package not under `lib` names; for a link, which
%% the job did not put there, it names the version the entry says to build
%% the link, the one the link holds, in every job's words alike.
version_rule(Words, Name, Version, Package) ->
    Said = said_by(Words),
    case version_held(Package) of
        absent ->
            [Said ++ ern_job:shown(Package) ++ " holds no VERSION"];
        not_of_form ->
            [Said ++ ern_job:shown(filename:join(Package, "VERSION"))
             ++ " is not one line that holds a version"];
        {version, Version} ->
            [];
        {version, Held} ->
            WayOut = case file:read_link_info(Package, [raw]) of
                         {ok, #file_info{type = symlink}} ->
                             ["change the entry to ", Held, " to build the link"];
                         _ ->
                             ["remove it, and ", placer(element(1, Words) =:= installed),
                              " puts ", Version, " there"]
                     end,
            [lists:flatten([Said, "the entry for ", Name, " says ", Version, ", and ",
                            ern_job:shown(Package), " holds ", Held, "; ", WayOut])]
    end.

%% Report §11.9: what the root package's manifest, RootForm, lacks of an
%% entry of a named package's that names Needed from the version Least: an
%% entry of that name whose version is Least or a later one, said of the
%% manifest's entries, or, in the installation's package, of what is
%% installed, with the way out, or, where the entry too early is the package
%% the job entered, which it takes out again, of what stays. An entry of the
%% name whose version is not of its form lacks nothing here, since its own
%% fault is said.
unmet(Words, Needed, Least, #form{named = Named, names = Names}) ->
    case lists:keyfind(Needed, 1, Named) of
        {_, Given} ->
            [unmet_text(Words, Needed, {early, Given})
             || ern_release:release(Given) < ern_release:release(Least)];
        false ->
            [unmet_text(Words, Needed, none) || not lists:member(Needed, Names)]
    end.

unmet_text({manifest, _}, Needed, {early, Given}) ->
    "the entry for " ++ Needed ++ " says " ++ Given;
unmet_text({manifest, _}, Needed, none) ->
    "no entry names " ++ Needed;
unmet_text({installed, {Needed, Stays}}, Needed, {early, _Given}) ->
    Stays;
unmet_text({installed, _}, Needed, {early, Given}) ->
    Needed ++ " " ++ Given ++ " is installed; ern install puts a later one there";
unmet_text({installed, _}, Needed, none) ->
    "no " ++ Needed ++ " is installed; ern install puts it there".

%% Report §11.9, §11.1: each module under a named package's `src` that does
%% not stand at the namespace of the package's name or under it, by its
%% path, found as directory mode finds the modules under a directory; its
%% namespace is its path's, and no source is parsed: a `.ern` the job
%% cannot read, one whose name reaches no regular file among them (§11), is
%% held to the rule as any other. A file whose path is not of a module's
%% shape stands at no namespace, and the package's build refuses it
%% (§11.1). A walk that cannot be made is said as its refusal, which names
%% its path as §11.5 writes one. A package that holds no name `src` has no
%% module, and a `src` that reaches no directory is refused in their place.
modules_outside(Name, Package) ->
    Src = ern_job:shown(filename:join(Package, "src")),
    {ok, Provided} = ern_namespace:segment(Name),
    case {file:read_link_info(Src, [raw]), file:read_file_info(Src)} of
        {{error, enoent}, _} ->
            [];
        {_, {ok, #file_info{type = directory}}} ->
            try ern_job:sources(Src) of
                Sources ->
                    [lists:flatten([ern_job:shown(Source), ": the package ", Name, " provides ",
                                    Provided, " and what stands under it"])
                     || Found <- Sources, Source <- [ern_job:found_path(Found)],
                        not is_provided(Source, Src, Name)]
            catch
                throw:{cli_error, Refusal} -> [Refusal]
            end;
        {{ok, _}, _} ->
            [Src ++ ": not a directory"];
        {{error, Error}, _} ->
            [Src ++ ": " ++ file:format_error(Error)]
    end.

is_provided(Source, Src, Name) ->
    [First | _] = Components = filename:split(filename:rootname(ern_job:relative(Source, Src))),
    First =:= Name orelse not lists:all(fun ern_namespace:is_component/1, Components).

%% Report §11.9: a line for each cycle among the named packages Manifests,
%% each with the packages its manifest names among them, a package that
%% names itself among the cycles, its packages in the order of the root
%% package's entries, the lines in the order of their first packages, each
%% after Said.
cycles(Said, Manifests) ->
    Order = [Name || #placed_package{name = Name} <- Manifests],
    Graph = digraph:new(),
    try
        [digraph:add_vertex(Graph, Name) || Name <- Order],
        [digraph:add_edge(Graph, Name, Needed)
         || #placed_package{name = Name, form = #form{named = Named}} <- Manifests,
            {Needed, _} <- Named, lists:member(Needed, Order)],
        Cycles = [[Name || Name <- Order, lists:member(Name, Component)]
                  || Component <- digraph_utils:cyclic_strong_components(Graph)],
        [lists:flatten([Said, "a cycle among the packages: ", lists:join(", ", Cycle)])
         || Name <- Order, [First | _] = Cycle <- Cycles, First =:= Name]
    after
        digraph:delete(Graph)
    end.
