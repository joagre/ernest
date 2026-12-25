%% The build of report §11.1, which `ern build` runs and every other job
%% reaches for a module's source or its interface: finding the modules
%% under a source root and giving each its namespace by the path shape,
%% ordering them by their dependencies, compiling each to its `.erc` when
%% it has changed, and removing what an earlier build, or `ern doc`, wrote
%% that no source now makes. What §11 says of every job, a refusal, a
%% path, a file read or written whole and a shell's source access, is
%% ern_job's. It shapes a `.erc`, so it is in the compiler's hash
%% (compiler_modules/0); ern_cli and the other jobs' modules shape none
%% and are not, so a change to them recompiles nothing.
-module(ern_build).

-export([compile/4, compile_in_memory/5, no_source_said/3, started_said/4, packages_built/4,
         held_another/4, verbose/2, saying/1, package_said/2, modules_of/4,
         hiding/6, hidden_library/3, library_modules/1, taken_from/2, form_hiding/5,
         taken_hiding/5,
         outside_package/3, form_out_of_place/3, found_out_of_place/4, installed_ending/2,
         library_name/1, compiled_in_order/3, module_of/2, module_of/3,
         shape/2, parse_all/3, source_module/4, order/1,
         module_cycle/1, resolved_module/3, namespace_test/3, compiled_dependencies/1,
         source_root/3, build_root/2, doc_root/2, is_stdlib_root/1, taken_namespaces/0, checked/4,
         checked/5, refused_once/1, unknown_hinted/5, compare_hinted/2, equality_hinted/2,
         lowercase_hinted/4, beginnings/3, ending_in/3,
         module_taken/3, at_root/3,
         dependency_interfaces/6, changed_since/3, changed_cause/2, gone_since/2, load_path/1,
         load_path_of/1, set_load_path/1, load_path/0, with_root/2,
         directories/1, gives_up_application/1, looked_in/3, compiled_on/1, is_compiled_against/4,
         compiler_modules/0, compiler_build/0, another_build/2, is_version/1, interface_chunk/1,
         sweep_documents/5, compile_source/6]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").

-type load_path() :: #load_path{}.
%% The job that reads a dependency's .erc: a build, by whether it was given
%% its source root, or the shell (dependency_interface/6).
-type reader() :: {build, boolean()} | shell.
%% What a shell's load has read of its sources, the names a qualified name
%% reaches in each by its file, and a source read for those names before
%% its turn, with its bytes (source_module/4).
-type declared() :: #{file:filename() => reached(),
                      {read, file:filename()} => binary()}.
%% The names a qualified name reaches in a module (names_in/4): its values,
%% its types' members and the names it declares a type, an alias or a
%% constructor, any where they cannot be read.
-type reached() :: {[atom()], [{atom(), atom()}], [atom()] | any}.
%% What a build is given (given/2).
-type given() :: {directory, file:filename(), [ern_job:found()]} | {file, file:filename()}.
-export_type([load_path/0, given/0]).

%% Report §11.1: the modules a path names compiled, each failure reported
%% as the job named Job reports it; 0 where every module compiled, else 1.
%% Report §11.9: in a root package each named package is built first, as a
%% directory is, and under `--emit-erl` as without it.
-spec compile(string(), [term()], file:filename(), io:device()) -> 0 | 1.
compile(Job, Options, Path, ErrorDevice) ->
    Emit = case lists:member(emit_erl, Options) of
               true -> erl;
               false -> erc
           end,
    Kind = ern_job:path_kind(Path),
    Kind =:= regular orelse Kind =:= directory orelse ern_job:given_refused(Path, Kind),
    IsDirectory = Kind =:= directory,
    %% report §11.1: --verbose says each decision as it is made
    Say = verbose(Options, ErrorDevice),
    {SourceRoot, BuildRoot, _} = Roots = roots_of(Options, Path, IsDirectory),
    said_roots(SourceRoot, BuildRoot, Say),
    %% report §11.9: `ern build` refuses the file it is given, a name that
    %% is no module's or a path that breaks the rule of its shape, before it
    %% builds a named package, and then builds none
    IsDirectory orelse module_of(ern_job:absolute(Path), SourceRoot, file),
    %% report §11.1, §11.9: `ern build` says the root package after the
    %% build root, as `ern doc` does (started_said/4); then each named
    %% package's build, and the root package's modules are compiled against
    %% them as built
    package_said(Options, Say),
    {PackagesStatus, Built, _} = packages_built(Job, Options, ErrorDevice, Say),
    Given = given(Path, IsDirectory),
    %% report §11.1: a directory under which the walk finds no source is
    %% said, with the flag or without, before the cleanup's lines
    case Given of
        {directory, _, []} -> no_source_said(Job, Path, ErrorDevice);
        _ -> ok
    end,
    %% report §11.9: the line said where a module of the root package does
    %% not compile and its manifest names an earlier release
    {Status, _, _, _} = built_tree(Job, Given, Roots, load_path(with_built(Options, Built)),
                                   Emit, proplists:get_value(written_earlier, Options, none),
                                   ErrorDevice, Say),
    max(PackagesStatus, Status).

%% Report §11.4: the same, writing nothing and removing nothing, for `ern
%% doc` to read its pages from, of what it is given, a directory it has
%% walked or a file (given/2), which it has found to be such: every module
%% is compiled but those Reading answers, each the compiled module `ern doc`
%% read from its .erc, which is not compiled again, and the compiled
%% modules, those read among them, are answered with the status. Reading is
%% given the --verbose Say once the roots and the root package are said, so
%% that each module read is said after them (§11.1).
-spec compile_in_memory(string(), [term()], given(), io:device(),
                        fun((fun((iodata()) -> ok)) -> #{[atom()] => binary()})) ->
          {0 | 1, #{[atom()] => binary()}}.
compile_in_memory(Job, Options, Given, ErrorDevice, Reading) ->
    Say = verbose(Options, ErrorDevice),
    {Path, IsDirectory} = case Given of
                              {directory, Dir, _} -> {Dir, true};
                              {file, File} -> {File, false}
                          end,
    {SourceRoot, BuildRoot, _} = Roots = roots_of(Options, Path, IsDirectory),
    started_said(Options, SourceRoot, BuildRoot, Say),
    {Status, Compiled, _, _} = built_tree(Job, Given, Roots, load_path(Options),
                                          {memory, Reading(Say)},
                                          proplists:get_value(written_earlier, Options, none),
                                          ErrorDevice, Say),
    {Status, Compiled}.

%% Report §11.1: the source root and the build root of a build of Path, a
%% directory or a file, and whether an option gave the source root.
roots_of(Options, Path, IsDirectory) ->
    SourceRoot = source_root(Options, Path, case IsDirectory of
                                                true -> Path;
                                                false -> "."
                                            end),
    {SourceRoot, build_root(Options, SourceRoot), proplists:is_defined(source_root, Options)}.

%% Report §11.1: what a build is given, a directory with the sources its
%% walk finds under it (ern_job:sources/1), or a file.
-spec given(file:filename(), boolean()) -> given().
given(Dir, true) -> {directory, Dir, ern_job:sources(Dir)};
given(File, false) -> {file, File}.

%% Report §11.1, §11.4, §11.6: the line of the job named Job whose
%% directory, Dir, holds no source under it, which the job says with the
%% flag or without.
-spec no_source_said(string(), file:filename(), io:device()) -> ok.
no_source_said(Job, Dir, ErrorDevice) ->
    Say = saying(ErrorDevice),
    Say([Job, ": ", ern_job:shown(Dir), " holds no .ern"]).

%% Report §11.1: --verbose's lines of the source root and the build root a
%% build took.
said_roots(SourceRoot, BuildRoot, Say) ->
    Say(["source root ", ern_job:shown(SourceRoot)]),
    Say(["build root ", ern_job:shown(BuildRoot)]).

%% Report §11.4, §11.1, §11.9: --verbose's first lines of `ern doc` over a
%% source, the roots it took, the doc root after them where `--doc-root`
%% names one, and then the root package, in `ern build`'s order, which a
%% directory's job says also where it compiles nothing.
-spec started_said([term()], file:filename(), file:filename(), fun((iodata()) -> ok)) -> ok.
started_said(Options, SourceRoot, BuildRoot, Say) ->
    said_roots(SourceRoot, BuildRoot, Say),
    [Say(["doc root ", ern_job:shown(ern_job:absolute(DocRoot))])
     || {doc_root, DocRoot} <- Options],
    package_said(Options, Say).

%% Report §11.9: each named package built as a directory is (§11.1), its
%% `src` into its build, its cleanup with it, after the packages its
%% manifest names and otherwise in the root package's order, which the
%% job's options carry, `{package_order, Names}`. Its load path is the
%% standard library, the builds of the packages its own manifest names, as
%% built here, and the builds of the toolchain's libraries; no option's
%% directory and no other named package. A package with no `src` builds
%% nothing.
%%
%% The status, 1 where a package's module failed; each package as built,
%% by its name, with the namespaces of its modules that failed or were
%% left uncompiled, which a module that uses one is not compiled for, and
%% apart those left uncompiled, which its line names so (§11.1); and, in
%% build order, the packages one of whose modules failed itself, which
%% `ern install` and `ern uninstall` name in their last lines.
-spec packages_built(string(), [term()], io:device(), fun((iodata()) -> ok)) ->
          {0 | 1, #{string() => #named_package{}}, [string()]}.
packages_built(Job, Options, ErrorDevice, Say) ->
    Named = [Package || {named_package, Package} <- Options],
    {Status, Built, Broken} =
        lists:foldl(fun(Name, {StatusAcc, BuiltAcc, BrokenAcc}) ->
                            #named_package{src = Src, build = Build, uses = Uses,
                                           written_earlier = Earlier} = Package =
                                lists:keyfind(Name, #named_package.name, Named),
                            case filelib:is_dir(Src) of
                                false ->
                                    {StatusAcc, BuiltAcc#{Name => Package}, BrokenAcc};
                                true ->
                                    LoadPath = load_path([{named_package, maps:get(Used, BuiltAcc)}
                                                          || Used <- Uses]),
                                    said_roots(Src, Build, Say),
                                    {PackageStatus, _, Failures, IsBroken} =
                                        built_tree(Job, given(Src, true), {Src, Build, true},
                                                   LoadPath, erc, Earlier, ErrorDevice, Say),
                                    Failed = [Namespace || {Namespace, _} <- Failures],
                                    Left = [Namespace || {Namespace, uncompiled} <- Failures],
                                    {max(StatusAcc, PackageStatus),
                                     BuiltAcc#{Name => Package#named_package{
                                                         failed = Failed,
                                                         left_uncompiled = Left}},
                                     [Name || IsBroken] ++ BrokenAcc}
                            end
                    end, {0, #{}, []}, [Name || {package_order, Names} <- Options, Name <- Names]),
    {Status, Built, lists:reverse(Broken)}.

%% Options with each named package as packages_built/4 built it, and one it
%% did not build, the installation's package's, as it stands (§11.9).
with_built(Options, Built) ->
    [case Option of
         {named_package, #named_package{name = Name} = Package} ->
             {named_package, maps:get(Name, Built, Package)};
         _ ->
             Option
     end || Option <- Options].

%% Report §11.1: one build, the modules Given names, a file or a directory
%% with its sources (given/2), from the source root into the build root,
%% Roots, which say whether the source root was given, over the load path
%% LoadPath, each failure reported as the job named Job reports it, and a
%% directory's cleanup made where every module compiled. The status, the
%% modules compiled in memory, the namespaces of the modules that failed or
%% were left uncompiled, each with which (failure_kind/1), and whether a
%% module failed that was not only left uncompiled.
%%
%% Report §11.9: where one did, and the package's manifest names an earlier
%% release than the running `ern`'s, the line Earlier says so after the
%% errors and before the lines of the modules left uncompiled; Earlier is
%% none where it names none such.
built_tree(Job, Given, {SourceRoot, BuildRoot, IsRootGiven}, LoadPath, Emit, Earlier, ErrorDevice,
           Say) ->
    {Path, Files, Mode} = case Given of
                              {directory, Dir, Sources} -> {Dir, Sources, tree};
                              {file, File} -> {File, [File], file}
                          end,
    IsErc = Emit =:= erc,
    %% report §11.1: the roots a dependency is found under, the build root
    %% and then each root of the load path, and report §11.9: a named
    %% package's namespace under its build alone
    DependencyRoots = with_root(BuildRoot, LoadPath),
    %% report §11.1: a path that is no module's fails that file alone, and
    %% the rest are built; so does a module whose .erc holds another's
    {Found, Misnamed} = modules_of(Files, SourceRoot, Mode, DependencyRoots),
    {Modules, Held} = case IsErc of
                          true -> kept_or_held(Found, BuildRoot, IsRootGiven);
                          false -> {Found, []}
                      end,
    SetAside = set_aside_installed_stdlib(SourceRoot),
    %% report §11.9: a build, which writes its modules, removes a stale
    %% compiled module it meets at a named package's namespace outside that
    %% package's build, saying so with the flag or without (§11.1); `ern
    %% doc`, which removes none, passes over it (built_found/3)
    Removed = case Emit of
                  {memory, _} -> none;
                  _ -> saying(ErrorDevice)
              end,
    try
        %% report §11.1: a module outside the source root is found under
        %% build-root, then under each --load-path root
        {Parsed, Refused, ParseFailed} =
            refused_hiding(Modules, parsed_without_stale(Modules, SourceRoot, DependencyRoots,
                                                         Removed),
                           SourceRoot, DependencyRoots),
        Unparsed = Misnamed ++ Refused ++ Held ++ ParseFailed,
        %% report §11.1: the library's own modules depend on each other as
        %% ordinary modules do, and record no hash of it
        StdlibHash = case is_stdlib_root(SourceRoot) of
                         true -> none;
                         false -> ern_prelude:stdlib_hash()
                     end,
        %% report §11.1, §4.1: a cycle through the load path's modules is
        %% refused as one among the sources is; a module of the sources
        %% that failed before it was parsed is none of the load path's
        BuildNamespaces = [Namespace || #build_module{namespace = Namespace} <- Modules]
            ++ [Namespace || {Namespace, _, _} <- Misnamed, is_list(Namespace)],
        Outside = fun(Namespace) ->
                      case lists:member(Namespace, BuildNamespaces) of
                          true ->
                              [];
                          false ->
                              _ = stale_removed(Namespace, DependencyRoots, SourceRoot, Removed),
                              recorded_uses(Namespace, DependencyRoots, SourceRoot, Say)
                      end
                  end,
        {Failed, Compiled} = built(order(Parsed, Outside), Unparsed,
                                   {SourceRoot, DependencyRoots, Emit, StdlibHash,
                                    {build, IsRootGiven}}, Say),
        Failures = [{Namespace, failure_kind(Failure)}
                    || {Namespace, Failure, _} <- Failed, is_list(Namespace)],
        case [{Failure, Diagnostics} || {_, Failure, Diagnostics} <- Failed] of
            [] ->
                Mode =:= tree andalso IsErc
                    andalso sweep(ern_job:absolute(Path), SourceRoot, BuildRoot,
                                  saying(ErrorDevice)),
                {0, Compiled, Failures, false};
            Reported ->
                {Own, Skipped} = lists:partition(fun({Failure, _}) ->
                                                         failure_kind(Failure) =:= failed
                                                 end, Reported),
                [report_failure(Job, Failure, Diagnostics, ErrorDevice)
                 || {Failure, Diagnostics} <- Own],
                [io:format(ErrorDevice, "~s: ~ts~n", [Job, Earlier])
                 || Own =/= [], Earlier =/= none],
                [report_failure(Job, Failure, Diagnostics, ErrorDevice)
                 || {Failure, Diagnostics} <- Skipped],
                {1, Compiled, Failures, Own =/= []}
        end
    after
        put_back(SetAside)
    end.

%% Report §11.9, §11.1, §4.2: every module parsed, as parse_all/3 parses
%% them, a build's once it has removed each stale compiled module at a
%% named package's namespace outside that package's build that one of them
%% uses (stale_removed/4), which its parse found; parsed again where one
%% was removed, so that each name resolves where the file is not, to the
%% package's build or to no module. Removed is none for a job that removes
%% none.
parsed_without_stale(Modules, SourceRoot, DependencyRoots, Removed) ->
    {Parsed, _} = Result = parse_all(Modules, SourceRoot, DependencyRoots),
    Own = [Namespace || #build_module{namespace = Namespace} <- Modules],
    Used = lists:usort([Dependency || #build_module{dependencies = Dependencies} <- Parsed,
                                      Dependency <- Dependencies]) -- Own,
    case lists:member(true, [stale_removed(Dependency, DependencyRoots, SourceRoot, Removed)
                             || Dependency <- Used]) of
        true -> parse_all(Modules, SourceRoot, DependencyRoots);
        false -> Result
    end.

%% Report §11.9, §11.1: each stale compiled module of Namespace a build
%% meets outside its named package's build, before the module is found
%% (stale_found/3), removed and said by Removed, as the cleanup removes
%% and says one (sweep/4); whether one was. A removal the host refuses
%% refuses the build with its reason (ern_job:delete/1).
stale_removed(_Namespace, _LoadPath, _SourceRoot, none) ->
    false;
stale_removed(_Namespace, #load_path{named = []}, _SourceRoot, _Removed) ->
    false;
stale_removed(Namespace, LoadPath, SourceRoot, Removed) ->
    {Stale, _} = stale_found(Namespace, LoadPath, SourceRoot),
    lists:foreach(fun({_, File}) ->
                      ok = ern_job:delete(File),
                      Removed(["removed ", ern_job:shown(File)])
                  end, Stale),
    Stale =/= [].

%% Report §11.1: whether a module's failure, as built/4 answers it, is its
%% own, `failed`, or that it was left `uncompiled` since a module it uses
%% did not compile.
failure_kind({skipped, _, _, _}) -> uncompiled;
failure_kind(_) -> failed.

%% Report §11.1: a .erc that holds another namespace than the build names
%% is not written over, as a build of a file under another source root
%% would write it: the file is another module's, and its module fails, by
%% its namespace, so that a module that uses it is not compiled either.
%% Where the build was given no source root, the refusal names the option
%% that names one, or the file's removal; where it was, the file is to be
%% removed (held_another/4). The modules the build compiles, and those it
%% refuses so.
kept_or_held(Modules, BuildRoot, IsRootGiven) ->
    lists:foldr(fun(#build_module{namespace = Namespace, relative = Relative} = Module,
                    {Kept, Held}) ->
                        Erc = filename:join(BuildRoot, filename:rootname(Relative)) ++ ".erc",
                        case read_erc(Erc) of
                            {ok, #{interface := #interface{namespace = Other}}}
                              when Other =/= Namespace ->
                                Advice = case IsRootGiven of
                                             false -> source_root;
                                             true -> kept
                                         end,
                                Refusal = held_another(Erc, Other, Namespace, Advice),
                                {Kept, [{Namespace, {refused, Refusal}, []} | Held]};
                            _ ->
                                {[Module | Kept], Held}
                        end
                end, {[], []}, Modules).

%% Report §11.1, §11.2: a file found by a module's namespace that holds
%% another module, Held, refused: it is no module of that name, the cause,
%% and the job's advice after a semicolon, one of four. Held is written in
%% the job's own escape (§11, ern_job:control_free/1), since a .erc may
%% come from anywhere.
%%
%% `rebuild`, the refusal a run's reading and the shell's load give, where
%% the module goes once the file is gone.
%%
%% `source_root`, a build's given no source root, its own module's and a
%% dependency's, by the source root the file's path and Held give, the
%% root a word of the command (§11.7, ern_job:command_word/1), or the
%% removal alone where the path does not end in Held's segments or the
%% root holds a character the job escapes.
%%
%% `kept`, a build's given its source root, which writes over no other
%% module's file.
%%
%% `config_dir`, the start of a node given `--config-dir`, whose load path
%% holds the file, by a build root under the program's root where the path
%% ends in Held's segments, or the removal alone where it does not.
-spec held_another(file:filename(), [atom()], [atom()],
                   rebuild | source_root | kept | config_dir) -> string().
held_another(File, Held, Namespace, Advice) ->
    Name = ern_namespace:text(Namespace),
    lists:flatten([ern_job:shown(File), " holds ", ern_job:control_free(ern_namespace:text(Held)),
                   ", not ", Name, "; ", advice(Advice, File, Held, Name)]).

advice(rebuild, _File, _Held, Name) ->
    ["remove it, and build ", Name, " from its source root"];
advice(source_root, File, Held, _Name) ->
    case is_held_path(File, Held)
        andalso ern_job:command_word(
                  ern_job:shown(ern_job:root_of(ern_job:absolute(File), Held))) of
        Root when is_list(Root) ->
            ["build with --source-root ", Root, ", ",
             ern_job:control_free(ern_namespace:text(Held)), "'s source root, or remove ",
             ern_job:shown(File)];
        _ ->
            ["remove ", ern_job:shown(File)]
    end;
advice(kept, _File, _Held, Name) ->
    ["remove it to build ", Name, " there"];
advice(config_dir, File, Held, _Name) ->
    case is_held_path(File, Held) of
        true -> "remove it, or keep a build root outside the program's root";
        false -> "remove it"
    end.

%% Whether the path of File ends in the segments of the module it holds,
%% Held, as a build root under the program's root would write it.
is_held_path(File, Held) ->
    Absolute = ern_job:absolute(File),
    ern_job:relative(Absolute, ern_job:root_of(Absolute, Held))
        =:= ern_namespace:module_path(Held) ++ ".erc".

%% Report §11.1, §11.2: what --verbose writes with, a line on the job's
%% ErrorDevice for each decision as the job makes it, where Options hold
%% the flag, and nothing where they do not. A path it names is written as
%% ern_job:control_free/1 writes it (§11).
-spec verbose([term()], io:device()) -> fun((iodata()) -> ok).
verbose(Options, ErrorDevice) ->
    case lists:member(verbose, Options) of
        true -> saying(ErrorDevice);
        false -> fun(_) -> ok end
    end.

%% Report §11.1, §11.4: what a job says with the flag or without, a file it
%% removed, as verbose/2 writes a line.
-spec saying(io:device()) -> fun((iodata()) -> ok).
saying(ErrorDevice) ->
    fun(Line) -> io:format(ErrorDevice, "~ts~n", [ern_job:control_free(Line)]) end.

%% Report §11.1, §11.2, §11.4, §11.9: what --verbose says of the root
%% package the job read, its manifest and each named package, which Options
%% carry where the flag asks for it (ern_package:said/1).
-spec package_said([term()], fun((iodata()) -> ok)) -> ok.
package_said(Options, Say) ->
    lists:foreach(Say, [Line || {package_said, Line} <- Options]).

%% The modules the files are, and a failure for each file whose path is
%% none's, keyed by the file, since it has no namespace. Report §11,
%% §11.1: a file the walk found that reaches no regular file fails so too,
%% as a file the build cannot read, with the refusal its path alone earns
%% (module_of/3) and otherwise `is no regular file`, and is not opened. It
%% is keyed by its file and joins no module, since a module's source looked
%% for passes it over, so a module that uses its namespace finds it
%% elsewhere.
%%
%% A module at a taken namespace fails too, by its namespace (report §4.2),
%% and so, report §11.9, does one outside the named packages at a named
%% package's namespace that the package's build does not hold
%% (outside_package/3): each fails alone, and a module that uses it is
%% named as one left uncompiled. One at a namespace the package's build
%% holds fails by its file, since a module that uses the namespace takes it
%% from that build alone and is compiled against it, where no compiled
%% module elsewhere is refused in its place (found_out_of_place/4). A
%% module that hides a library's module is refused once the job's reach is
%% known (refused_hiding/4).
-spec modules_of([ern_job:found()], file:filename(), tree | file, load_path()) ->
          {[#build_module{}],
           [{{file, file:filename()} | [atom()], {refused, string()}, []}]}.
modules_of(Files, SourceRoot, Mode, LoadPath) ->
    lists:foldr(fun({unopened, Source}, {Modules, Misnamed}) ->
                        Refusal = try module_of(ern_job:absolute(Source), SourceRoot, Mode) of
                                      #build_module{} -> ern_job:refusal(Source, unopened)
                                  catch
                                      throw:{cli_error, PathRefusal} -> PathRefusal
                                  end,
                        {Modules, [{{file, Source}, {refused, Refusal}, []} | Misnamed]};
                   (Source, {Modules, Misnamed}) ->
                        try placed_module(ern_job:absolute(Source), SourceRoot, Mode) of
                            {taken, #build_module{namespace = Namespace}, Refusal} ->
                                {Modules, [{Namespace, {refused, Refusal}, []} | Misnamed]};
                            {ok, #build_module{namespace = Namespace, file = File} = Module} ->
                                case outside_package(File, Namespace, LoadPath) of
                                    none ->
                                        {[Module | Modules], Misnamed};
                                    Refusal ->
                                        Key = case is_package_held(Namespace, LoadPath) of
                                                  false -> Namespace;
                                                  true -> {file, Source}
                                              end,
                                        {Modules, [{Key, {refused, Refusal}, []} | Misnamed]}
                                end
                        catch
                            throw:{cli_error, Refusal} ->
                                {Modules, [{{file, Source}, {refused, Refusal}, []} | Misnamed]}
                        end
                end, {[], []}, Files).

%% Report §4.2, §11.1: the refusal of the module of Namespace that File
%% holds, a source or a compiled form, which hides a library's module of
%% that namespace, where its source, Source, lies outside that library's
%% source root and a module the job takes depends on the library's module:
%% a library's, a named package's, or one of the compiled modules the job
%% takes from another root of the load path, which Taking gives; none where
%% it is no library module's namespace, is that library's own module, or
%% nothing depends on the module.
%%
%% A dependent under File's own root was built with File, against it and
%% not the library's, and is passed over. Libraries are the builds of the
%% toolchain's libraries in the load path's order, found once by the job
%% (ern_tree:libraries/0), and the named packages are LoadPath's, whose
%% builds stand before them. A library's files are read only where
%% Namespace is a library module's, and its modules, the packages' and
%% Taking's only where the module hides it.
-spec hiding(file:filename(), [atom()], file:filename() | none, [file:filename()],
             load_path(), fun(() -> [#taken_form{}])) -> none | string().
hiding(File, Namespace, Source, Libraries, LoadPath, Taking) ->
    case hidden_library(Namespace, Source, Libraries) of
        none -> none;
        Library -> hides(File, Namespace, Library,
                         dependents(Libraries, LoadPath, Taking(), form_root(File, Namespace)))
    end.

%% Report §4.2, §11.1: the build of the library whose module of Namespace
%% the module whose source is Source hides, where that source, or none,
%% lies outside the library's source root; none where Namespace is no
%% library module's or the module is the library's own.
-spec hidden_library([atom()], file:filename() | none, [file:filename()]) ->
          none | file:filename().
hidden_library(Namespace, Source, Libraries) ->
    case first_holding(ern_namespace:module_path(Namespace) ++ ".erc", Libraries) of
        none ->
            none;
        {Library, _} ->
            case Source =/= none
                andalso ern_job:relative(Source, library_root(Library)) =/= outside of
                true -> none;
                false -> Library
            end
    end.

%% Report §4.2, Appendix G: the namespace of each module of the libraries
%% whose builds are Libraries, beside the build that holds it, the first
%% where two do, so that a job that asks of every module it takes whether
%% it stands at a library module's namespace lists the builds once
%% (ern_cli).
-spec library_modules([file:filename()]) -> #{[atom()] => file:filename()}.
library_modules(Libraries) ->
    maps:from_list(lists:reverse(
                     [{ern_namespace:namespace(
                         filename:split(filename:rootname(ern_job:relative(Erc, Library)))),
                       Library}
                      || Library <- Libraries, Erc <- ern_job:compiled_under(Library)])).

%% Report §4.2, §11.1: the modules parsed, Parsed, and those that failed,
%% Failed, with each module of the build's that hides a library's module
%% refused where a compiled module the job takes depends on the hidden
%% module, naming the first such in the load path's order, by its build
%% where a library's or a named package's holds it (taken_dependents/4);
%% its refusal is its only error, and it fails by its namespace, so that a
%% module that uses it is named as one left uncompiled. The compiled
%% modules the job takes are those the modules it is given, Modules,
%% depend on (reach/3), found only where a module of the build hides one.
%% The modules parsed, those refused so, and the rest that failed.
refused_hiding(Modules, {Parsed, Failed}, SourceRoot, DependencyRoots) ->
    Libraries = ern_tree:libraries(),
    case [{Namespace, File, Library}
          || #build_module{namespace = Namespace, file = File} <- Modules,
             Library <- [hidden_library(Namespace, File, Libraries)], Library =/= none] of
        [] ->
            {Parsed, [], Failed};
        Hiding ->
            Dependents = taken_dependents(Libraries, DependencyRoots,
                                          reach(Parsed, SourceRoot, DependencyRoots), none),
            Refused = [{Namespace, {refused, Refusal}, []}
                       || {Namespace, File, Library} <- Hiding,
                          Refusal <- [hides_taken(File, Namespace, Library, Dependents)],
                          Refusal =/= none],
            IsRefused = fun(Namespace) -> lists:keymember(Namespace, 1, Refused) end,
            {[Module || #build_module{namespace = Namespace} = Module <- Parsed,
                        not IsRefused(Namespace)],
             Refused,
             [Failure || {Namespace, _, _} = Failure <- Failed, not IsRefused(Namespace)]}
    end.

%% Report §4.2: the job's reach past the build's own modules, Parsed: each
%% compiled module they depend on, directly or through another, found on
%% the load path as a build finds a dependency (compiled_found/3).
reach(Parsed, SourceRoot, DependencyRoots) ->
    Own = maps:from_list([{Namespace, Dependencies}
                          || #build_module{namespace = Namespace,
                                           dependencies = Dependencies} <- Parsed]),
    taken_forms(lists:append(maps:values(Own)), Own, {SourceRoot, DependencyRoots}, #{}).

%% Report §11.2, §4.2: the compiled modules a run takes for the modules of
%% Namespaces, those and each they depend on, directly or through another,
%% found on the load path LoadPath as a run finds them, with no source
%% root; read again where a run refuses a module compiled against another
%% interface of one that may hide a library's (ern_cli).
-spec taken_from([[atom()]], load_path()) -> [#taken_form{}].
taken_from(Namespaces, LoadPath) ->
    taken_forms(Namespaces, #{}, {none, LoadPath}, #{}).

%% The compiled modules found for Namespaces and each they depend on, each
%% once, with the modules its compiled form records that it depends on; a
%% module of Own, the build's own, or one met before, Seen, is passed
%% over, and one found nowhere is none.
taken_forms([], _Own, _Roots, Seen) ->
    [#taken_form{namespace = Namespace, file = Erc, uses = Uses}
     || Namespace := {Erc, Uses} <- Seen, Erc =/= none];
taken_forms([Namespace | Rest], Own, Roots, Seen)
  when is_map_key(Namespace, Own); is_map_key(Namespace, Seen) ->
    taken_forms(Rest, Own, Roots, Seen);
taken_forms([Namespace | Rest], Own, {SourceRoot, LoadPath} = Roots, Seen) ->
    case compiled_found(Namespace, LoadPath, SourceRoot) of
        {_, Erc} ->
            Uses = case read_erc(Erc) of
                       {ok, #{deps := DependencyHashes}} ->
                           [Dependency || {Dependency, _} <- DependencyHashes];
                       _ ->
                           []
                   end,
            taken_forms(Uses ++ Rest, Own, Roots, Seen#{Namespace => {Erc, Uses}});
        none ->
            taken_forms(Rest, Own, Roots, Seen#{Namespace => {none, []}})
    end.

build_root({library, Root}) -> Root;
build_root({package, #named_package{build = Build}}) -> Build.

%% Report §11.1, Appendix E.28: the refusal of a compiled form, File, that
%% hides a library's module, as hiding/6 gives a module's, by its interface
%% chunk, Chunk: a library's and a named package's build counted whole
%% beside the compiled modules Taking gives (dependents/4).
-spec form_hiding(file:filename(), ern_interface:chunk(), [file:filename()], load_path(),
                  fun(() -> [#taken_form{}])) -> none | string().
form_hiding(File, #{interface := #interface{namespace = Namespace}} = Chunk, Libraries,
            LoadPath, Taking) ->
    hiding(File, Namespace, form_source(File, Chunk, Namespace), Libraries, LoadPath, Taking).

%% Report §11.2, §11.1, §4.2: the refusal of a run, a test or a node's start
%% that takes the compiled form File, of Chunk, which hides a library's
%% module, where one of the compiled modules the job takes, which Taking
%% gives, depends on the library's module: File named as §11.1 names a
%% module that hides the library's, whatever its interface, with the first
%% such dependent in the load path's order (taken_dependents/4), a
%% library's or a named package's counted only where the job takes it, and
%% one under File's own root passed over (hiding/6); none otherwise. What
%% the job takes is asked only where File hides one.
-spec taken_hiding(file:filename(), ern_interface:chunk(), [file:filename()], load_path(),
                   fun(() -> [#taken_form{}])) -> none | string().
taken_hiding(File, #{interface := #interface{namespace = Namespace}} = Chunk, Libraries,
             LoadPath, Taking) ->
    case hidden_library(Namespace, form_source(File, Chunk, Namespace), Libraries) of
        none ->
            none;
        Library ->
            hides_taken(File, Namespace, Library,
                        taken_dependents(Libraries, LoadPath, Taking(),
                                         form_root(File, Namespace)))
    end.

%% The source a compiled form, File, records in its interface chunk, Chunk,
%% from the root its namespace descends from; none recorded is outside
%% every library's (hidden_library/3).
form_source(File, Chunk, Namespace) ->
    case Chunk of
        #{source_path := Recorded} ->
            ern_job:absolute(filename:join(ern_job:root_of(ern_job:absolute(File), Namespace),
                                           unicode:characters_to_list(Recorded)));
        #{} ->
            none
    end.

%% Report §11.1, §11.2: the dependents of a library's module in the load
%% path's order (in_order/2): the builds whose modules may depend on it,
%% each named package's, `{package, Package}`, and each library's,
%% `{library, Root}`, and each module of Taken, the compiled modules the
%% job takes, that stands under another root, `{module, Namespace, Uses}`,
%% Uses the modules it depends on (standing/3); none under Beside, the
%% root of the module that hides the library's (hiding/6).
dependents(Libraries, LoadPath, Taken, Beside) ->
    BuildRoots = build_roots(Libraries, LoadPath),
    in_order([{Root, [], Build} || {Root, Build} <- BuildRoots, Root =/= Beside]
             ++ [{Root, Namespace, Module}
                 || Form <- Taken,
                    {Root, {module, Namespace, _} = Module} <- [standing(Form, BuildRoots,
                                                                         LoadPath)],
                    Root =/= Beside],
             LoadPath).

%% Report §11.1, §11.2: the modules of Taken, the compiled modules a build
%% or a run takes, each by the dependent it stands for (standing/3), with
%% the modules it depends on, in the load path's order (in_order/2); a
%% module of the job's own is left out, and so is one under Beside, the
%% root of a compiled form that hides the library's (taken_hiding/5), or
%% none for a build, whose own modules are under its own roots.
taken_dependents(Libraries, LoadPath, Taken, Beside) ->
    BuildRoots = build_roots(Libraries, LoadPath),
    in_order([{Root, dependent_key(Dependent), {Dependent, Uses}}
              || #taken_form{uses = Uses} = Form <- Taken,
                 {Root, Dependent} <- [standing(Form, BuildRoots, LoadPath)],
                 Root =/= Beside],
             LoadPath).

%% The root a module's file, File, stands under, absolute, as standing/3
%% computes a dependent's.
form_root(File, Namespace) ->
    ern_job:root_of(ern_job:absolute(File), Namespace).

dependent_key({module, Namespace, _}) -> Namespace;
dependent_key(_) -> [].

%% The builds of each named package of LoadPath and of each library of
%% Libraries, each beside its root, absolute.
build_roots(Libraries, #load_path{named = Named}) ->
    [{ern_job:absolute(build_root(Build)), Build}
     || Build <- [{package, Package} || Package <- Named]
                     ++ [{library, Root} || Root <- Libraries]].

%% Report §11.1: the dependent the compiled module Taken stands for, beside
%% the root it stands under, the directory its namespace descends from: a
%% build of BuildRoots that is that root, a library's or a named package's,
%% or the module itself, `{module, Namespace, Uses}`, under any other root
%% that is none of the job's own (with_root/2); none under one of those,
%% whose modules are the program's.
standing(#taken_form{namespace = Namespace, file = File, uses = Uses}, BuildRoots,
         #load_path{own = Own}) ->
    Root = ern_job:root_of(ern_job:absolute(File), Namespace),
    case lists:keyfind(Root, 1, BuildRoots) of
        {Root, Build} ->
            {Root, Build};
        false ->
            case lists:member(Root, Own) of
                true -> none;
                false -> {Root, {module, Namespace, Uses}}
            end
    end.

%% Report §11.1, §11.2: the items of Entries, each beside the root that
%% holds it and its key under that root, in the load path's order: by the
%% place of the root, its first where it stands twice, and under one root
%% by the key, a module's namespace; an item whose root the load path does
%% not hold stands after the rest, and items of one place and key stand in
%% the order given.
in_order(Entries, #load_path{roots = Roots}) ->
    Places = maps:from_list(lists:reverse([{ern_job:absolute(Root), Place}
                                           || {Place, Root} <- lists:enumerate(Roots)])),
    Last = length(Roots) + 1,
    [Item || {_, Item} <- lists:keysort(1, [{{maps:get(Root, Places, Last), Key}, Item}
                                            || {Root, Key, Item} <- Entries])].

%% Report §11.9: the refusal of a module outside the named packages, its
%% source File under no named package's `src`, at a named package's
%% namespace or under it, `src/leaf.ern: Leaf is the package leaf's, which
%% package.conf names; give leaf another name` (packages_namespace/3); none
%% for any other. A path is compared as it is resolved (§11), so a source
%% reached through a link under `lib` lies in the package's `src` by the
%% link's path alone.
-spec outside_package(file:filename(), [atom()], load_path()) -> none | string().
outside_package(_File, _Namespace, #load_path{named = []}) ->
    none;
outside_package(File, Namespace, #load_path{named = Named}) ->
    case package_at(ern_namespace:module_path(Namespace), Named) of
        none ->
            none;
        Package ->
            IsPackages = lists:any(fun(#named_package{src = Src}) ->
                                       ern_job:relative(File, Src) =/= outside
                                   end, Named),
            case IsPackages of
                true -> none;
                false -> packages_namespace(File, Namespace, Package)
            end
    end.

%% Report §11.9, §11.2, Appendix E.28: the refusal of a compiled form given
%% a run, a test or a load out of its place, File, which holds the module
%% of Namespace: at a named package's namespace or under it, outside that
%% package's build, in the words of a module found there,
%% `build/epx.erc: Epx is the package epx's, which package.conf names; give
%% epx another name` (packages_namespace/3), or in a named package's build
%% at any other namespace, `lib/epx/build/tool.erc holds Tool, and the
%% package epx provides Epx and what stands under it`; none for any other.
-spec form_out_of_place(file:filename(), [atom()], load_path()) -> none | string().
form_out_of_place(_File, _Namespace, #load_path{named = []}) ->
    none;
form_out_of_place(File, Namespace, #load_path{named = Named}) ->
    Absolute = ern_job:absolute(File),
    case package_at(ern_namespace:module_path(Namespace), Named) of
        #named_package{build = Build} = Package ->
            case ern_job:relative(Absolute, Build) of
                outside -> packages_namespace(File, Namespace, Package);
                _ -> none
            end;
        none ->
            case [Package || #named_package{build = Build} = Package <- Named,
                             ern_job:relative(Absolute, Build) =/= outside] of
                [#named_package{name = Name} | _] ->
                    {ok, Provided} = ern_namespace:segment(Name),
                    lists:flatten([ern_job:shown(File), " holds ", ern_namespace:text(Namespace),
                                   ", and the package ", Name, " provides ", Provided,
                                   " and what stands under it"]);
                [] ->
                    none
            end
    end.

%% Report §11.9, §8.7, Appendix E.28: the refusal of the compiled module
%% File, found by its namespace, Namespace, under the root Root of the load
%% path LoadPath (looked_in/3), where Namespace is a named package's or
%% under it and Root is not that package's build, in the words of the
%% build's refusal at the file found (packages_namespace/4), whether or not
%% the package's build holds the module too; none for any other. Where a
%% `--load-path` alone puts Root on the load path, the refusal first names
%% leaving that option out, which takes the root away; where anything else
%% puts it there too, leaving the option out would not, and it is not named.
-spec found_out_of_place(file:filename(), file:filename(), [atom()], load_path()) ->
          none | string().
found_out_of_place(_Root, _File, _Namespace, #load_path{named = []}) ->
    none;
found_out_of_place(Root, File, Namespace, #load_path{named = Named, given_alone = Alone}) ->
    case package_at(ern_namespace:module_path(Namespace), Named) of
        none -> none;
        #named_package{build = Root} -> none;
        Package -> packages_namespace(File, Namespace, Package, [Root || lists:member(Root, Alone)])
    end.

%% Report §11.9: the refusal of the module of Namespace at File, a source
%% or a compiled module, which stands at the named package Package's
%% namespace or under it and is not the package's, `src/leaf.ern: Leaf is
%% the package leaf's, which package.conf names; give leaf another name`,
%% the part of the path to rename named as §11.1 names a taken segment's
%% (placed_module/3): the first under its root, which is the package's
%% name, a file's or a directory's. Where the root package is the
%% installation's, the refusal names the other way out too, a root package
%% of the job's own.
packages_namespace(File, Namespace, Package) ->
    packages_namespace(File, Namespace, Package, []).

%% The same, where Given holds the root of the load path the module was
%% found under where a `--load-path` alone puts it there, whose leaving out
%% the refusal names first, the root written as §11.5 writes a path: `;
%% leave out --load-path /home/ada/src/leaf/build, or give leaf another
%% name`.
packages_namespace(File, Namespace, #named_package{name = Name, installation = Installed} =
                                        Package, Given) ->
    WaysOut = [["leave out --load-path ", ern_job:shown(Root)] || Root <- Given]
        ++ [["give ", Name, " another name"]]
        ++ ["start the job in a directory that holds a package.conf" || Installed],
    lists:flatten([ern_job:shown(File), ": ", ern_namespace:text(Namespace), " is ",
                   packages_own(Package), "; ", ways_out(WaysOut)]).

%% Report §11.9: the ways out of a refusal in their order, the last after
%% `or`, `A, or B` and `A, B, or C`.
ways_out([Last]) -> Last;
ways_out([First, Last]) -> [First, ", or ", Last];
ways_out([First | Rest]) -> [First, ", ", ways_out(Rest)].

%% Report §11.9: whose a refused module's namespace is, `the package epx's,
%% which package.conf names`.
packages_own(#named_package{name = Name, manifest = Manifest}) ->
    ["the package ", Name, "'s, which ", ern_job:shown(Manifest), " names"].

%% Report §11.9: the named package whose namespace the module at the path
%% Path stands at or under, its first segment the package's name, `epx` and
%% `epx/window` for `epx`; none.
package_at(Path, Named) ->
    [First | _] = string:split(Path, "/"),
    case lists:keyfind(First, #named_package.name, Named) of
        false -> none;
        Package -> Package
    end.

%% Report §11.9: the ending of a refusal of a module found nowhere, §11.5's,
%% the shell's or a run's (§11.2), at the path Path, `epx` or `epx/window`,
%% that says what the installation's package holds at its namespace: where
%% it stands at the namespace of a named package of the installation's
%% package whose build is not there, `; epx 0.3.0 is installed and not
%% built; ern install builds it`; where the root package is a project's and
%% it stands at the namespace of no package the project's manifest names,
%% that of a package the installation's package holds (unnamed_installed/2);
%% none, the empty text, for any other, a package the project names among
%% them, built or not. The version is the one its entry gives.
-spec installed_ending(file:filename(), load_path()) -> string().
installed_ending(Path, #load_path{named = Named, versions_installed = VersionsInstalled}) ->
    case package_at(Path, Named) of
        #named_package{installation = true, name = Name, version = Version, build = Build} ->
            case filelib:is_dir(Build) of
                true -> "";
                false -> lists:flatten(["; ", Name, " ", Version, " is installed and not built;"
                                        " ern install builds it"])
            end;
        none when VersionsInstalled =/= none ->
            unnamed_installed(Path, VersionsInstalled);
        _ ->
            ""
    end.

%% Report §11.9: the ending of a refusal of a module found nowhere at the
%% path Path under a project's root package, where Path stands at the
%% namespace of a package the installation's package holds, `; matrix 0.4.0
%% is installed, and a package reads only what package.conf names`, the
%% version the one VersionsInstalled gives for the package's name and the
%% manifest's name written as the rule writes it, whatever the project's
%% manifest is reached by; none otherwise. The function is the job's
%% (ern_cli:packaged/5), since the reader of a manifest shapes no `.erc`
%% and stands outside the compiler's hash (compiler_modules/0), and it
%% reads the installation's manifest for the refusal alone.
unnamed_installed(Path, VersionsInstalled) ->
    [First | _] = string:split(Path, "/"),
    case maps:find(First, VersionsInstalled()) of
        error -> "";
        {ok, Version} -> lists:flatten(["; ", First, " ", Version, " is installed, and a"
                                        " package reads only what package.conf names"])
    end.

%% Report §11.9: LoadPath, its function of the versions the installation
%% holds answering the ones it read once, so that all of a module's
%% refusals take one read of the installation's manifest (checked/5).
installed_read(#load_path{versions_installed = none} = LoadPath) ->
    LoadPath;
installed_read(#load_path{versions_installed = VersionsInstalled} = LoadPath) ->
    Versions = VersionsInstalled(),
    LoadPath#load_path{versions_installed = fun() -> Versions end}.

%% Report §11.9: whether the build of the named package at whose namespace
%% Namespace stands holds its module.
is_package_held(Namespace, #load_path{named = Named}) ->
    Path = ern_namespace:module_path(Namespace),
    #named_package{build = Build} = package_at(Path, Named),
    filelib:is_regular(filename:join(Build, Path ++ ".erc")).

%% Report §11.1: the refusal of File's module of Namespace, which hides the
%% module of the library whose build is Library, naming the first of
%% Dependents, in the load path's order, that depends on the hidden module,
%% Library's own among them, by its library or its named package, and by
%% itself where it has neither, and the file's name to change, as a taken
%% segment's refusal names the part of the path to rename
%% (placed_module/3); none where none does. A dependent is a named
%% package's build, `{package, Package}`, a library's, `{library, Root}`,
%% or a compiled module the job takes from another root,
%% `{module, Namespace, Uses}` (dependents/4).
hides(File, Namespace, Library, Dependents) ->
    hides_by(File, Namespace, Library,
             lists:search(fun(Dependent) -> is_dependent(Dependent, Namespace) end, Dependents)).

%% The same, where Dependents holds the dependent each compiled module the
%% job takes stands for, with what that module depends on
%% (taken_dependents/4).
hides_taken(File, Namespace, Library, Dependents) ->
    hides_by(File, Namespace, Library,
             case lists:search(fun({_, Uses}) -> lists:member(Namespace, Uses) end,
                               Dependents) of
                 {value, {Dependent, _}} -> {value, Dependent};
                 false -> false
             end).

hides_by(File, Namespace, Library, {value, Dependent}) ->
    lists:flatten([ern_job:shown(File), ": ", ern_namespace:text(Namespace), " hides the library ",
                   library_name(Library), ", which ", dependent_text(Dependent), " names; give ",
                   filename:rootname(filename:basename(File)), " another name"]);
hides_by(_File, _Namespace, _Library, false) ->
    none.

%% Whether a module of a dependent's build depends on the module of
%% Namespace, as its compiled form records what it was compiled against; a
%% form this build of `ern` cannot read records nothing. Report §11.9: a
%% named package's modules are those of its build as the job finds it, at
%% the package's namespaces alone, which `ern build` builds first; a build
%% that is not there holds none.
is_dependent({package, #named_package{build = Build} = Package}, Namespace) ->
    filelib:is_dir(Build)
        andalso lists:any(fun({_, Erc}) -> is_compiled_using(Erc, Namespace) end,
                          compiled_on(#load_path{roots = [Build], named = [Package]}));
is_dependent({library, Root}, Namespace) ->
    lists:any(fun(Erc) -> is_compiled_using(Erc, Namespace) end, ern_job:compiled_under(Root));
is_dependent({module, _, Uses}, Namespace) ->
    lists:member(Namespace, Uses).

is_compiled_using(Erc, Namespace) ->
    case read_erc(Erc) of
        {ok, #{deps := DependencyHashes}} -> lists:keymember(Namespace, 1, DependencyHashes);
        _ -> false
    end.

dependent_text({package, #named_package{name = Name}}) ->
    ["the package ", Name];
dependent_text({library, Root}) ->
    ["the library ", library_name(Root)];
dependent_text({module, Namespace, _}) ->
    ["the module ", ern_namespace:text(Namespace)].

%% Report Appendix G: a library by its namespace, its directory's name read
%% as a module's file name is (§4.2): `Markdown` of `build/libs/markdown`.
-spec library_name(file:filename()) -> string().
library_name(Library) ->
    ern_namespace:text(ern_namespace:namespace([filename:basename(Library)])).

%% Report §11.1, §11.5: a module's failure, its errors or the refusal of
%% something it needs, as a refusal of the job is said.
report_failure(Job, {refused, Refusal}, [], ErrorDevice) ->
    io:format(ErrorDevice, "~s: ~ts~n", [Job, Refusal]);
%% report §11.1: a module left uncompiled is named, with the module it uses
%% that failed, or that was itself left uncompiled
report_failure(Job, {skipped, Namespace, Dependency, Kind}, [], ErrorDevice) ->
    Which = case Kind of
                failed -> "which failed";
                uncompiled -> "which is not compiled"
            end,
    io:format(ErrorDevice, "~s: ~ts is not compiled, since it names ~ts, ~s~n",
              [Job, ern_namespace:text(Namespace), ern_namespace:text(Dependency), Which]);
report_failure(_Job, File, Diagnostics, ErrorDevice) ->
    report_errors(File, Diagnostics, ErrorDevice).

%% Report §11.1: the parsed modules Order compiled in memory in that order,
%% each after the modules it depends on, against the `.erc`s under
%% BuildRoot for any other: the modules that failed, as built/4 answers
%% them, and the compiled modules by namespace. A module's code is the
%% same whatever order its build checks the modules in, which a test of the
%% standard library's own build holds.
-spec compiled_in_order([#build_module{}], file:filename(), file:filename()) ->
          {[term()], #{[atom()] => binary()}}.
compiled_in_order(Order, SourceRoot, BuildRoot) ->
    StdlibHash = case is_stdlib_root(SourceRoot) of
                     true -> none;
                     false -> ern_prelude:stdlib_hash()
                 end,
    SetAside = set_aside_installed_stdlib(SourceRoot),
    try
        %% a build in memory writes nothing, and so says nothing
        built(Order, [], {SourceRoot, load_path_of([BuildRoot]), {memory, #{}}, StdlibHash,
                          {build, true}},
              fun(_) -> ok end)
    after
        put_back(SetAside)
    end.

%% Report §11.1, §11.5: every module built, in order, but one that uses a
%% module that failed, whose errors would follow from that one's. A module
%% is checked in order, and emitted once every module of the build its
%% forms reference is checked, by the positions their interfaces give: a
%% module of the standard library's own build that names another by a
%% prelude name or an operator alone, `<>` on paths naming `Path.<>`, does
%% not depend on it (§11.1), and its code calls it all the same.
%%
%% The modules that failed, each with its file and its errors, with
%% `{refused, Refusal}` where something it needs was refused, or with
%% `{skipped, Namespace, Dependency, Kind}` where a module it uses, or a
%% module its forms reference, did not compile, Kind saying whether that
%% one failed or was itself left uncompiled (failure_kind/1); Unparsed
%% begins them. Beside them, the modules compiled in memory, by namespace.
%% Say says each module written (report §11.1, --verbose).
built(Order, Unparsed, {SourceRoot, DependencyRoots, Emit, StdlibHash, Reader}, Say) ->
    Namespaces = [Namespace || #build_module{namespace = Namespace} <- Order],
    %% report §11.1: what every module of the build is compiled against
    %% beside its dependencies, the standard library and the build of
    %% `ern`, as its .erc records them, found once for the build
    Against = #{stdlib => StdlibHash, compiler => compiler_build()},
    BuildModule = fun(Module, Interfaces) ->
                      build(Module, Interfaces, SourceRoot, DependencyRoots, Emit, Against,
                            Namespaces, Reader, Say)
                  end,
    %% report §11.9: a module of a named package that the job's build of
    %% the package failed, or left uncompiled, fails a module that uses it
    Elsewhere = [{Namespace, case lists:member(Namespace, Left) of
                                 true -> uncompiled;
                                 false -> failed
                             end}
                 || #named_package{failed = Failed, left_uncompiled = Left}
                        <- DependencyRoots#load_path.named,
                    Namespace <- Failed],
    {_, Failed, Compiled, Waiting} =
        lists:foldl(fun(Module, Acc) -> build_step(Module, Acc, BuildModule, Elsewhere) end,
                    {#{}, Unparsed, #{}, []}, Order),
    Skipped = [{Namespace, {skipped, Namespace, Waited, dependency_kind(Waited, Failed, [])}, []}
               || {Namespace, Waits, _} <- Waiting,
                  Waited <- [hd([Wait || Wait <- Waits, lists:keymember(Wait, 1, Failed)]
                                ++ Waits)]],
    {Failed ++ Skipped, Compiled}.

build_step(#build_module{namespace = Namespace, dependencies = Dependencies} = Module,
           {Interfaces, Failed, Compiled, Waiting}, BuildModule, Elsewhere) ->
    case [Dependency || Dependency <- Dependencies,
                        lists:keymember(Dependency, 1, Failed)
                            orelse lists:keymember(Dependency, 1, Elsewhere)] of
        [] ->
            try BuildModule(Module, Interfaces) of
                {Interfaces1, none} ->
                    emitted_ready({Interfaces1, Failed, Compiled, Waiting});
                {Interfaces1, Emitting} ->
                    emitted_ready({Interfaces1, Failed, Compiled, Waiting ++ [Emitting]})
            catch
                throw:{errors, _, _} = Thrown ->
                    {Interfaces, Failed ++ [failure(Namespace, Thrown)], Compiled, Waiting};
                throw:{cli_error, _} = Thrown ->
                    {Interfaces, Failed ++ [failure(Namespace, Thrown)], Compiled, Waiting}
            end;
        [Dependency | _] ->
            Skipped = {skipped, Namespace, Dependency,
                       dependency_kind(Dependency, Failed, Elsewhere)},
            {Interfaces, Failed ++ [{Namespace, Skipped, []}], Compiled, Waiting}
    end.

%% Report §11.1: whether a module that a module left uncompiled uses failed
%% or was itself left uncompiled, in this build, Failed, or in a named
%% package's, Elsewhere; one met in neither waits to be emitted, as the
%% module that names it does, and is left uncompiled with it (built/4).
dependency_kind(Dependency, Failed, Elsewhere) ->
    case {lists:keyfind(Dependency, 1, Failed), lists:keyfind(Dependency, 1, Elsewhere)} of
        {{_, Failure, _}, _} -> failure_kind(Failure);
        {false, {_, Kind}} -> Kind;
        {false, false} -> uncompiled
    end.

%% Each module checked that waits to be emitted, emitted where every module
%% of the build its forms reference is checked, with their interfaces.
emitted_ready({Interfaces, Failed, Compiled, Waiting}) ->
    {Ready, Waits} = lists:partition(fun({_, Referenced, _}) ->
                                         lists:all(fun(Wait) -> is_map_key(Wait, Interfaces) end,
                                                   Referenced)
                                     end, Waiting),
    lists:foldl(fun({Namespace, _, Emitting}, {InterfacesAcc, FailedAcc, CompiledAcc, WaitsAcc}) ->
                    try Emitting(InterfacesAcc) of
                        none -> {InterfacesAcc, FailedAcc, CompiledAcc, WaitsAcc};
                        Beam -> {InterfacesAcc, FailedAcc, CompiledAcc#{Namespace => Beam},
                                 WaitsAcc}
                    catch
                        throw:{cli_error, _} = Thrown ->
                            {InterfacesAcc, FailedAcc ++ [failure(Namespace, Thrown)],
                             CompiledAcc, WaitsAcc}
                    end
                end, {Interfaces, Failed, Compiled, Waits}, Ready).

%% A module's failure as built/4 answers it: its errors; and, report
%% §11.1, a dependency that is stale or not built, or a compiled file that
%% holds another module, which fails this module alone.
failure(Namespace, {errors, File, Diagnostics}) ->
    {Namespace, File, Diagnostics};
failure(Namespace, {cli_error, Refusal}) ->
    {Namespace, {refused, Refusal}, []}.

%% Report §11.5: each error as ern_diagnostic renders it, its first line
%% the one a tool reads; status 1. The file is named from the working
%% directory when it lies under it, and its source lined once for all its
%% errors.
-spec report_errors(file:filename(), [ern_diagnostic:diagnostic()], io:device()) -> 1.
report_errors(File, Diagnostics, ErrorDevice) ->
    Source = ern_diagnostic:lined(case ern_job:regular_bytes(File) of
                                      {ok, Bytes} -> Bytes;
                                      _ -> <<>>
                                  end),
    Shown = ern_job:path_text(File),
    lists:foreach(fun(Diagnostic) ->
                      io:format(ErrorDevice, "~ts~n",
                                [ern_diagnostic:format(Shown, Source, Diagnostic)])
                  end, Diagnostics),
    1.

%% A source file as a module: its namespace from its path under the root,
%% with the path shape rule of §11.1, a file of a tree.
-spec module_of(file:filename(), file:filename()) -> #build_module{}.
module_of(File, SourceRoot) ->
    module_of(File, SourceRoot, tree).

%% The same, of a tree's file or of a file built alone, whose source root
%% only it takes, so that a directory breaking the path shape is refused
%% with the root that leaves it out (report §11.1).
-spec module_of(file:filename(), file:filename(), file | tree) -> #build_module{}.
module_of(File, SourceRoot, Mode) ->
    case placed_module(File, SourceRoot, Mode) of
        {ok, Module} -> Module;
        {taken, _Module, Refusal} -> ern_job:fail(Refusal)
    end.

%% The same, a module at a taken namespace answered with its refusal, so
%% that a build files it by its namespace (modules_of/4).
placed_module(File, SourceRoot, Mode) ->
    %% report §11.5: a refusal names the file from the working directory
    Shown = ern_job:shown(File),
    Relative = ern_job:relative(File, SourceRoot),
    Relative =/= outside
        orelse ern_job:fail(Shown ++ " is not under the source root " ++ ern_job:shown(SourceRoot)
                            ++ "; --source-root names another"),
    own_root_only(Shown, File, SourceRoot),
    filename:extension(Relative) =:= ".ern" orelse ern_job:fail(Shown ++ " does not end in .ern"),
    Components = filename:split(filename:rootname(Relative)),
    shaped(Shown, Components, SourceRoot, Mode),
    Namespace = ern_namespace:namespace(Components),
    %% report §11.1: the host holds the module's Erlang name
    ErlangModule = ern_namespace:erlang_module_text(Namespace),
    length(ErlangModule) =< ern_namespace:host_name_limit()
        orelse ern_job:fail(Shown ++ ": " ++ ern_namespace:host_name_text(
                                                "the module's Erlang name, `ern@` and its path,",
                                                ErlangModule)),
    Module = #build_module{namespace = Namespace, file = File, relative = Relative},
    %% report §4.2, §11.1: no segment of a module namespace, at any depth,
    %% is a taken namespace, the prelude's, the standard library's or the
    %% toolchain's, but in the toolchain's own source root that provides
    %% it, and the shell's root provides `Ernest` alone; the refusal names
    %% the first such segment, whose it is, the prelude's where two take it,
    %% and the component of the path to rename as it is written
    case provided(Namespace, SourceRoot) of
        provided ->
            {ok, Module};
        {taken, Whose, Segment, Under} ->
            Component = lists:nth(length(Namespace) - length(Under), Components),
            {taken, Module, lists:flatten([Shown, ": ", atom_to_list(Segment), " is ", Whose,
                                           " namespace, and no segment of a module's; give ",
                                           Component, " another name"])};
        not_ernest ->
            ern_job:fail(Shown ++ " is in the shell's source root, which provides Ernest alone")
    end.

%% Report §4.2: a file of the toolchain's own source roots, the standard
%% library's and the shell's, is compiled with that root only; the refusal
%% names whose root holds it.
own_root_only(Shown, File, SourceRoot) ->
    case [Whose || {Root, Whose} <- own_roots(), ern_job:absolute(SourceRoot) =/= Root,
                   ern_job:relative(File, Root) =/= outside] of
        [] -> ok;
        [Whose | _] ->
            ern_job:fail(Shown ++ " is in " ++ Whose ++ " source root; omit --source-root")
    end.

%% Report §11.1: every component of the path keeps the shape. A file built
%% alone has its own name checked first, and then the deepest directory
%% that breaks the shape is refused with the source root that leaves it
%% out of the namespace, a word of the command (§11.7, ern_job:command_clause/3).
shaped(Shown, Components, _, tree) ->
    lists:foreach(fun(Component) -> shape(Shown, Component) end, Components);
shaped(Shown, Components, SourceRoot, file) ->
    {Directories, [Name]} = lists:split(length(Components) - 1, Components),
    shape(Shown, Name),
    Broken = [Index || {Index, Directory} <- lists:enumerate(Directories),
                       not ern_namespace:is_component(Directory)],
    case lists:reverse(Broken) of
        [] ->
            ok;
        [Deepest | _] ->
            Root = ern_job:shown(filename:join([SourceRoot | lists:sublist(Directories, Deepest)])),
            shape(Shown, lists:nth(Deepest, Directories),
                  ern_job:command_clause("; --source-root ", Root,
                                         " leaves it out of the namespace"))
    end.

%% Report §11.1: each component of a file's path is words joined by single
%% `_`, a word a lowercase letter, then lowercase letters and digits
%% (ern_namespace). The refusal names the file.
-spec shape(file:filename(), string()) -> ok.
shape(File, Component) ->
    shape(File, Component, "").

shape(File, Component, Advice) ->
    case ern_namespace:is_component(Component) of
        true -> ok;
        false ->
            Named = File ++ ": path component `" ++ Component ++ "`",
            case lists:any(fun(Char) -> Char >= $A andalso Char =< $Z end, Component) of
                true -> ern_job:fail(Named ++ " must be lowercase" ++ Advice);
                false ->
                    ern_job:fail(Named ++ " must be words joined by `_`, each a lowercase letter,"
                                 " then lowercase letters and digits; a module of several words"
                                 " is `word_count.ern`" ++ Advice)
            end
    end.

%% Every module parsed, and each that does not parse with its errors, as a
%% build reports them (report §11.5). Every source is parsed before any
%% module's dependencies are found, so that a qualified name `M.T.f` reads
%% the names it reaches in a module of the build from what its parse gave,
%% and parses a source no more for each module that names it (names_in/4,
%% report §4.2). The shell's load parses each source as it finds it, and
%% reads the names a module reaches in a source it has not parsed yet from
%% the file, which it keeps for that source's turn (source_module/4, report
%% §11.2).
%%
%% Report §11.1: a module keeps none of its declarations, so that the
%% build holds one module's parse at a time and not the tree's: of its
%% parse it keeps the names others reach in it, what finding its own
%% dependencies reads, until they are found, and the namespace each
%% qualifier resolved to, which its turn reads where it is current; its
%% turn parses it again where it is not (build/9).
-spec parse_all([#build_module{}], file:filename(), load_path()) ->
          {[#build_module{}], [{[atom()], file:filename() | {refused, string()},
                                [ern_diagnostic:diagnostic()]}]}.
parse_all(Modules, SourceRoot, DependencyRoots) ->
    Skip = skipped(SourceRoot),
    Read = [read_module(Module, SourceRoot, DependencyRoots, Skip) || Module <- Modules],
    Declared = maps:from_list([{File, Names} || {#build_module{file = File}, Names, _} <- Read,
                                                Names =/= none]),
    {Parsed, Failed} =
        lists:foldl(fun({_, _, Outcome}, {ParsedAcc, FailedAcc}) ->
                            case found_dependencies(Outcome, SourceRoot,
                                                    {DependencyRoots, Declared}) of
                                {{ok, Found}, _} -> {[Found | ParsedAcc], FailedAcc};
                                {{failed, Failure}, _} -> {ParsedAcc, [Failure | FailedAcc]}
                            end
                    end, {[], []}, Read),
    {lists:reverse(Parsed), lists:reverse(Failed)}.

%% Report §11.2: a source of the shell's load, Module, read once and
%% parsed, resolved and its parse let go as parse_all/3 does each of a
%% build's, with its dependencies found from the names a qualified name
%% reaches in a source read before it, which Declared holds by file, and
%% in any other as it stands (names_in/4); or its failure, as parse_all/3
%% gives it. Beside it Declared with the names reached in it. The module
%% carries the bytes it was read as, whose digest the load compares with a
%% compiled form's and which it compiles (compile_source/6).
%%
%% A source read for the names a qualified name reaches in it before the
%% load took it, `M.T.compare` read in M.T before M.T, is kept in Declared
%% with its bytes, under `{read, File}`, until its turn, which takes them
%% and reads it no more, so that a load reads each source once.
-spec source_module(#build_module{}, file:filename(), load_path(), declared()) ->
          {{ok, #build_module{}}
           | {failed, {[atom()], file:filename() | {refused, string()},
                       [ern_diagnostic:diagnostic()]}},
           declared()}.
source_module(#build_module{file = File} = Module, SourceRoot, LoadPath, Declared) ->
    {{Source, Bytes}, Unread} = case maps:take({read, File}, Declared) of
                                    {Read, Rest} -> {{ern_parser:parse_string(Read), Read}, Rest};
                                    error -> {source_parsed(Module), Declared}
                                end,
    {_, Names, Outcome} = parse_resolved(Module#build_module{source = Bytes}, Source, SourceRoot,
                                         LoadPath, skipped(SourceRoot)),
    Declared1 = case Names of
                    none -> Unread;
                    _ -> Unread#{File => Names}
                end,
    found_dependencies(Outcome, SourceRoot, {LoadPath, Declared1}).

%% A module read, Outcome, with its dependencies found (with_dependencies/4),
%% or its failure: its read's, or report §11.1, a namespace that clashes;
%% beside it the Declared of Roots with the sources read to find them.
found_dependencies({failed, Failure}, _SourceRoot, {_, Declared}) ->
    {{failed, Failure}, Declared};
found_dependencies({ok, #build_module{namespace = Namespace} = Resolved, Naming}, SourceRoot,
                   {_, Declared} = Roots) ->
    try with_dependencies(Resolved, Naming, SourceRoot, Roots) of
        {Found, Declared1} -> {{ok, Found}, Declared1}
    catch
        throw:{errors, _, _} = Thrown -> {{failed, failure(Namespace, Thrown)}, Declared};
        throw:{cli_error, _} = Thrown -> {{failed, failure(Namespace, Thrown)}, Declared}
    end.

%% A module's source parsed and resolved, and its parse let go: the names a
%% qualified name reaches in it, none where it does not parse; and the
%% module with the namespace each qualifier resolved to and what finding
%% its dependencies reads of its declarations (naming/2), or its failure,
%% its parse's errors or, report §11.1, a namespace that clashes, which
%% fails this module alone.
read_module(Module, SourceRoot, DependencyRoots, Skip) ->
    {Source, _} = source_parsed(Module),
    parse_resolved(Module, Source, SourceRoot, DependencyRoots, Skip).

%% The same, of the parse Source.
parse_resolved(#build_module{namespace = Namespace} = Module, Source, SourceRoot,
               DependencyRoots, Skip) ->
    Names = case Source of
                {ok, Parsed} -> reached_names(Parsed);
                _ -> none
            end,
    Outcome = try resolved_source(Module, Source, SourceRoot, DependencyRoots) of
                  #build_module{declarations = Declarations, resolved = Resolved} ->
                      {ok, Module#build_module{resolved = Resolved}, naming(Declarations, Skip)}
              catch
                  throw:{errors, _, _} = Thrown -> {failed, failure(Namespace, Thrown)};
                  throw:{cli_error, _} = Thrown -> {failed, failure(Namespace, Thrown)}
              end,
    {Module, Names, Outcome}.

%% The parsed modules in an order where each follows those it uses, and
%% otherwise keeps its place among them, the order of their paths; a cycle
%% is an error naming the modules in it (§11.1). What a module of the load
%% path records that it uses is not read here: the shell, which orders
%% what a load compiles so, refuses a cycle through the load path as it
%% places the modules (ern_shell).
-spec order([#build_module{}]) -> [#build_module{}].
order(Parsed) ->
    order(Parsed, fun(_) -> [] end).

%% The same, the graph holding beside the parsed modules every module they
%% use outside them, directly or through another, with the modules Outside
%% answers that it uses, so that a cycle through those is found too.
order(Parsed, Outside) ->
    %% the graph is tables of this process's, deleted whether or not the
    %% order is found
    Graph = digraph:new(),
    Order = try
                lists:foreach(fun(#build_module{namespace = Namespace}) ->
                                  digraph:add_vertex(Graph, Namespace)
                              end, Parsed),
                lists:foreach(fun(#build_module{namespace = Namespace,
                                                dependencies = Dependencies}) ->
                                  uses(Graph, Namespace, Dependencies)
                              end, Parsed),
                Seen = maps:from_keys([Namespace || #build_module{namespace = Namespace} <- Parsed],
                                      true),
                outside_uses(Graph, [Dependency
                                     || #build_module{dependencies = Dependencies} <- Parsed,
                                        Dependency <- Dependencies], Outside, Seen),
                acyclic(Graph),
                ordered(Graph, [Namespace || #build_module{namespace = Namespace} <- Parsed])
            after
                digraph:delete(Graph)
            end,
    ByNamespace = maps:from_list([{Namespace, Module}
                                  || #build_module{namespace = Namespace} = Module <- Parsed]),
    [maps:get(Namespace, ByNamespace) || Namespace <- Order, is_map_key(Namespace, ByNamespace)].

%% The edges from each module Namespace uses to it.
uses(Graph, Namespace, Dependencies) ->
    lists:foreach(fun(Dependency) ->
                      digraph:add_vertex(Graph, Dependency),
                      digraph:add_edge(Graph, Dependency, Namespace)
                  end, Dependencies).

%% Each module outside the parsed ones with what it uses, as Outside
%% answers it, and each of those in turn, once; Seen holds the parsed
%% modules and those done.
outside_uses(_Graph, [], _Outside, _Seen) ->
    ok;
outside_uses(Graph, [Namespace | Rest], Outside, Seen) when is_map_key(Namespace, Seen) ->
    outside_uses(Graph, Rest, Outside, Seen);
outside_uses(Graph, [Namespace | Rest], Outside, Seen) ->
    Dependencies = Outside(Namespace),
    uses(Graph, Namespace, Dependencies),
    outside_uses(Graph, Dependencies ++ Rest, Outside, Seen#{Namespace => true}).

%% Report §11.1, §4.1: a cycle among the graph's modules refused, naming
%% the modules in it.
acyclic(Graph) ->
    case digraph_utils:is_acyclic(Graph) of
        false ->
            [Cycle | _] = digraph_utils:cyclic_strong_components(Graph),
            ern_job:fail(module_cycle(Cycle));
        true ->
            ok
    end.

%% Each module of the acyclic Graph after the modules it uses, taken in
%% the order of Namespaces, and those a module uses in the order of their
%% namespaces, so that the order is the build's alone: the host's tables
%% behind the graph give their vertices in an order that follows its atom
%% table, which every job before the build has added to.
ordered(Graph, Namespaces) ->
    {Order, _} = lists:foldl(fun(Namespace, Acc) -> visited(Graph, Namespace, Acc) end,
                             {[], #{}}, Namespaces),
    lists:reverse(Order).

visited(_Graph, Namespace, {_, Seen} = Acc) when is_map_key(Namespace, Seen) ->
    Acc;
visited(Graph, Namespace, {Order, Seen}) ->
    {Order1, Seen1} = lists:foldl(fun(Used, Acc) -> visited(Graph, Used, Acc) end,
                                  {Order, Seen#{Namespace => true}},
                                  lists:sort(digraph:in_neighbours(Graph, Namespace))),
    {[Namespace | Order1], Seen1}.

%% Report §11.1: a cycle among modules as the build, the runner and the
%% shell report it, its modules in order.
-spec module_cycle([[atom()]]) -> string().
module_cycle(Cycle) ->
    Names = [ern_namespace:text(Namespace) || Namespace <- lists:sort(Cycle)],
    lists:flatten(["module cycle: ", lists:join(", ", Names)]).

%% One module parsed alone, with its declarations, the names a qualified
%% name reaches in each module its qualified names name read as it stands
%% (names_in/4).
parse_module(Module, SourceRoot, DependencyRoots) ->
    {Source, _} = source_parsed(Module),
    #build_module{declarations = Declarations} = Resolved =
        resolved_source(Module, Source, SourceRoot, DependencyRoots),
    {Found, _} = with_dependencies(Resolved, naming(Declarations, skipped(SourceRoot)),
                                   SourceRoot, {DependencyRoots, #{}}),
    Found.

%% A module's source parsed, as ern_parser answers, with the bytes it was
%% parsed from; or the refusal of a source that cannot be read, which fails
%% the module as resolved_source/4 throws it, with none.
source_parsed(#build_module{file = File}) ->
    try ern_job:source_bytes(File) of
        Bytes -> {ern_parser:parse_string(Bytes), Bytes}
    catch
        throw:{cli_error, _} = Refused -> {Refused, none}
    end.

%% Report §4.2: a module with its parse, Source, resolved from the module's
%% place (resolved_module/3), before its dependencies are found by the
%% names; a parse that failed, or a source that could not be read, thrown
%% as the build fails the module.
resolved_source(#build_module{namespace = Namespace, file = File} = Module, Source, SourceRoot,
                DependencyRoots) ->
    case Source of
        {ok, Parsed} ->
            resolved_module(Module, Parsed,
                            namespace_test(hd(Namespace), SourceRoot, DependencyRoots));
        {error, Diagnostic} -> throw({errors, File, [Diagnostic]});
        {cli_error, _} = Refused -> throw(Refused)
    end.

%% A module with its dependencies, found from Naming, what its
%% declarations name (naming/2), the names a qualified name reaches in a
%% module its qualified names name read from Declared, which holds them by
%% file for the build's parsed modules, where the build parses it
%% (names_in/4); and Declared with each source read for them.
with_dependencies(#build_module{namespace = Namespace} = Module, Naming, SourceRoot,
                  {DependencyRoots, Declared}) ->
    Reached = fun(Named, Read) -> names_in(Named, SourceRoot, DependencyRoots, Read) end,
    IsModule = fun(Relative) -> is_module(Relative, SourceRoot, DependencyRoots) end,
    IsNamespace = fun(Target) ->
                      (namespace_test(hd(Target), SourceRoot, DependencyRoots))(Target)
                  end,
    {Dependencies, Declared1} = named_modules(Namespace, Naming, {IsModule, IsNamespace},
                                              {Reached, Declared}),
    {Module#build_module{dependencies = Dependencies}, Declared1}.

%% Report §4.2, §11.1: Module with Parsed, its declarations, each `use`'s
%% target and each qualified name resolved from its namespace where
%% IsNamespace says which namespaces hold a module, with what the `.erc`
%% records of them, the shortest form of its own namespace under its
%% `use`s and the error of each name written longer than its shortest
%% form, which checked/2 reports.
-spec resolved_module(#build_module{}, [tuple()], ern_resolve:is_namespace()) ->
          #build_module{}.
resolved_module(#build_module{namespace = Namespace} = Module, Parsed, IsNamespace) ->
    {Declarations, Resolved, TooLong} = ern_resolve:resolved(Parsed, Namespace, IsNamespace),
    Shortest = ern_resolve:shortest(Namespace, Namespace, ern_resolve:uses(Declarations),
                                    IsNamespace),
    Module#build_module{declarations = Declarations, resolved = Resolved, too_long = TooLong,
                        shortest = Shortest}.

%% Report §4.2: the function that answers whether a namespace below the
%% root holds a module: a source at its path under the source root, or a
%% compiled module at its path under a root of the load path, LoadPath, or
%% one in its directory there, at any depth, each looked for where §11.9
%% says (looked_in/3); a doc example's module has no source root, `none`
%% (§11.2). A taken namespace stands at the root alone, so none at depth
%% holds one; and only the roots that hold the directory of the namespace's
%% first segment are looked in, none where a module at the root stands
%% among no directories of its name. They are found once for First, the
%% writer's, whose tree the lookup outward asks of, and for another first
%% segment, a `use`'s target's, at each ask.
%%
%% A caller that names no writer passes each namespace's own first
%% segment, which puts off every look until a namespace is asked of.
-spec namespace_test(atom(), file:filename() | none, load_path()) ->
          ern_resolve:is_namespace().
namespace_test(First, GivenRoot, LoadPath) ->
    WriterRoots = top_roots(First, GivenRoot, LoadPath),
    Taken = ['Ernest' | given_namespaces()],
    fun([Top | _] = Namespace) ->
        Roots = case Top of
                    First -> WriterRoots;
                    _ -> top_roots(Top, GivenRoot, LoadPath)
                end,
        Path = ern_namespace:module_path(Namespace),
        not lists:member(lists:last(Namespace), Taken)
            andalso lists:any(fun({Root, Kind}) -> holds_module(filename:join(Root, Path), Kind)
                              end, Roots)
    end.

%% The roots that hold the directory of the first segment First, each with
%% the kind of module it holds.
top_roots(First, GivenRoot, LoadPath) ->
    Top = ern_namespace:module_path([First]),
    {SourceRoot, DependencyRoots} = looked_in(Top, GivenRoot, LoadPath),
    [{SourceRoot, source} || SourceRoot =/= none,
                             ern_job:is_source_directory(filename:join(SourceRoot, Top))]
        ++ [{Root, compiled} || Root <- DependencyRoots, filelib:is_dir(filename:join(Root, Top))].

%% Whether a module's file stands at Path, or in the directory at Path at
%% any depth: a source, read through a shell's access where one is given
%% (ern_job:read_through/2), or a compiled module. A name that begins with a dot
%% and a link to a directory are passed over, as a build passes them over
%% (report §11.1).
holds_module(Path, source) ->
    ern_job:is_source(Path ++ ".ern") orelse holds_in(Path, source);
holds_module(Path, compiled) ->
    filelib:is_regular(Path ++ ".erc") orelse holds_in(Path, compiled).

holds_in(Dir, Kind) ->
    lists:any(fun({Name, file}) -> filename:extension(Name) =:= extension(Kind);
                 ({Name, directory}) -> holds_in(filename:join(Dir, Name), Kind)
              end, [Entry || {Name, _} = Entry <- ern_job:entries(Dir, Kind),
                             not ern_job:is_dot_name(Name)]).

extension(source) -> ".ern";
extension(compiled) -> ".erc".

%% Report §4.2, §11.2: the names a qualified name reaches in the module
%% Namespace, the names of its values, exported or kept private, its
%% exported types' members, each `{Type, Name}`, and the names it declares
%% a type, an alias or a constructor, exported or kept private, `any` where
%% its source does not parse or no form of it reads: as the build's parse gave
%% them where it is a module of the build, from its source under the source root
%% where it is there, and else from its compiled form on the load path,
%% LoadPath, found as a dependency is; none where no root holds it. Report
%% §11.9: a named package's module has no source here, and is read from its
%% build.
%%
%% Beside them Declared with the source read for them, under `{read, File}`,
%% and the names it gives, so that neither a later ask nor the source's
%% turn in a shell's load reads it again (source_module/4). A source that is
%% absent, reaches no regular file, which is not opened (report §11), or
%% does not parse gives its compiled form's names.
names_in(Namespace, SourceRoot, LoadPath, Declared) ->
    Path = ern_namespace:module_path(Namespace),
    case looked_in(Path, SourceRoot, LoadPath) of
        {none, _} ->
            {interface_names_in(Namespace, LoadPath, SourceRoot), Declared};
        _ ->
            File = ern_job:absolute(filename:join(SourceRoot, Path ++ ".ern")),
            Unparsed = fun() ->
                           {Values, Members, _} =
                               interface_names_in(Namespace, LoadPath, SourceRoot),
                           {Values, Members, any}
                       end,
            case Declared of
                #{File := Names} ->
                    {Names, Declared};
                #{{read, File} := _} ->
                    {Unparsed(), Declared};
                _ ->
                    case ern_job:source_read(File) of
                        {ok, Bytes} ->
                            Read = Declared#{{read, File} => Bytes},
                            case ern_parser:parse_string(Bytes) of
                                {ok, Declarations} ->
                                    Names = reached_names(Declarations),
                                    {Names, Read#{File => Names}};
                                {error, _} ->
                                    {Unparsed(), Read}
                            end;
                        {error, _} ->
                            {Unparsed(), Declared}
                    end
            end
    end.

%% Report §3.5, §4.2: what a module's declarations export: each value, a
%% `fn`, a `foreign fn` or a top-level `let`, declared `export`, and each
%% member of an exported type declared `export`, a derived `compare` among
%% them.
exported_names(Declarations) ->
    Types = [{Name, Derives} || Declaration <- Declarations,
                                {true, Name, Derives} <- [type_declared(Declaration)]],
    Values = [Name || #fn_declaration{export = true, member_of = undefined, name = Name}
                          <- Declarations]
        ++ [Name || #foreign_fn_declaration{export = true, member_of = undefined, name = Name}
                        <- Declarations]
        ++ [Name || #let_declaration{export = true, name = Name} <- Declarations],
    Members = [{Type, compare} || {Type, {compare, _}} <- Types]
        ++ [{MemberOf, Name} || {MemberOf, Name} <- exported_members(Declarations),
                                lists:keymember(MemberOf, 1, Types)],
    {Values, Members}.

%% Report §4.2, §11.5: what a module's declarations give a qualified name
%% to reach: each value, exported or kept private, a private one being
%% refused as private in another module, each member exported_names/1
%% gives, and each type, alias and constructor, exported or kept private.
reached_names(Declarations) ->
    {_, Members} = exported_names(Declarations),
    Values = [Name || #fn_declaration{member_of = undefined, name = Name} <- Declarations]
        ++ [Name || #foreign_fn_declaration{member_of = undefined, name = Name}
                        <- Declarations]
        ++ [Name || #let_declaration{name = Name} <- Declarations],
    Types = [Name || Declaration <- Declarations, {_, Name, _} <- [type_declared(Declaration)],
                     Name =/= none]
        ++ [Name || #alias_declaration{name = Name} <- Declarations]
        ++ [Name || Declaration <- Declarations,
                    #type_declaration{constructors = Constructors}
                        <- [type_declaration(Declaration)],
                    #constructor{name = Name} <- Constructors],
    {Values, Members, Types}.

%% The declaration of a type with constructors, an abstract one's among
%% them; none of any other.
type_declaration(#type_declaration{} = Declaration) -> Declaration;
type_declaration(#abstract_declaration{declaration = Declaration}) -> Declaration;
type_declaration(_) -> none.

%% A type declaration's export, its name and its `derives`; a declaration
%% of no type is no type exported.
type_declared(#type_declaration{export = Export, name = Name, derives = Derives}) ->
    {Export, Name, Derives};
type_declared(#abstract_declaration{export = Export,
                                    declaration = #type_declaration{name = Name,
                                                                    derives = Derives}}) ->
    {Export, Name, Derives};
type_declared(#foreign_type_declaration{export = Export, name = Name}) ->
    {Export, Name, undefined};
type_declared(_) ->
    {false, none, undefined}.

%% The members a module's declarations declare `export`, `T.name` as
%% {T, name}.
exported_members(Declarations) ->
    [{MemberOf, Name}
     || #fn_declaration{export = true, member_of = MemberOf, name = Name} <- Declarations,
        MemberOf =/= undefined]
        ++ [{MemberOf, Name}
            || #foreign_fn_declaration{export = true, member_of = MemberOf, name = Name}
                   <- Declarations,
               MemberOf =/= undefined].

%% Every member a module's declarations declare, `T.name` as {T, name}, a
%% derived `compare` among them.
members(Declarations) ->
    [{MemberOf, Name} || #fn_declaration{member_of = MemberOf, name = Name} <- Declarations,
                         MemberOf =/= undefined]
        ++ [{MemberOf, Name}
            || #foreign_fn_declaration{member_of = MemberOf, name = Name} <- Declarations,
               MemberOf =/= undefined]
        ++ [{Name, compare} || Declaration <- Declarations,
                               {_, Name, {compare, _}} <- [type_declared(Declaration)]].

%% The same, from the interface of the module's compiled form, each member
%% by its qualified name (Appendix H), the private values its
%% `private_values`, and its types, aliases and constructors with the
%% private ones its `private_names` holds; none, and `any` declared, where
%% no root holds it, it does not read, or it is stale. Where SourceRoot is
%% none, as for a doc example, the compiled form is taken as it stands, as
%% a run takes it (report §11.2).
-spec interface_names_in([atom()], load_path(), file:filename() | none) -> reached().
interface_names_in(Namespace, DependencyRoots, SourceRoot) ->
    case compiled_found(Namespace, DependencyRoots, SourceRoot) of
        {Dir, Erc} ->
            case read_erc(Erc) of
                {ok, #{interface := #interface{types = Types, values = Values,
                                               private_values = Private} = Interface} = Chunk} ->
                    case SourceRoot =:= none orelse gone(Chunk, Dir, SourceRoot) =:= false of
                        true ->
                            {Exported, Members} =
                                interface_names(Namespace, maps:keys(Values), Types),
                            {PrivateNames, _} =
                                interface_names(Namespace, maps:keys(Private), #{}),
                            {Exported ++ PrivateNames, Members,
                             interface_declared(Namespace, Interface)};
                        false ->
                            {[], [], any}
                    end;
                {error, _} ->
                    {[], [], any}
            end;
        none ->
            {[], [], any}
    end.

%% The names of the types, aliases and constructors an interface of the
%% module Namespace holds, exported or kept private.
interface_declared(Namespace, #interface{types = Types, private_types = PrivateTypes,
                                         aliases = Aliases, private_names = PrivateNames}) ->
    Infos = maps:values(Types) ++ maps:values(PrivateTypes),
    Named = maps:keys(Types) ++ maps:keys(PrivateTypes) ++ maps:keys(Aliases)
        ++ [QualifiedName || {_, QualifiedName} <- maps:keys(PrivateNames)]
        ++ [QualifiedName || #type_info{constructors = Constructors} <- Infos,
                             #constructor_info{qualified_name = QualifiedName} <- Constructors],
    lists:usort([lists:last(QualifiedName) || QualifiedName <- Named,
                                              lists:droplast(QualifiedName) =:= Namespace]).

interface_names(Namespace, QualifiedNames, Types) ->
    Values = [lists:last(QualifiedName)
              || QualifiedName <- QualifiedNames, lists:droplast(QualifiedName) =:= Namespace,
                 ern_canonical:member_of(QualifiedName) =:= none],
    Members = [{lists:last(TypeQualifiedName), Member}
               || QualifiedName <- QualifiedNames,
                  {TypeQualifiedName, Member} <- [ern_canonical:member_of(QualifiedName)],
                  lists:droplast(TypeQualifiedName) =:= Namespace,
                  is_map_key(TypeQualifiedName, Types)],
    {Values, Members}.

%% The first segments under which a source of SourceRoot names no module
%% it depends on: the prelude's and the standard library's namespaces. In
%% the standard library's root its own namespaces are dependencies, and in
%% the shell's root `Ernest`'s; report §4.2: elsewhere a source names
%% nothing under `Ernest`, which the checker says, and no dependency is
%% looked for there.
skipped(SourceRoot) ->
    case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot)} of
        {true, _} -> ['Ernest'];
        {false, true} -> given_namespaces();
        {false, false} -> ['Ernest' | given_namespaces()]
    end.

%% Whether a module stands at the path Relative where it is looked for: its
%% source under the source root, or its compiled form under a root of the
%% load path.
is_module(Relative, GivenRoot, LoadPath) ->
    {SourceRoot, Roots} = looked_in(Relative, GivenRoot, LoadPath),
    SourceRoot =/= none andalso ern_job:is_source(filename:join(SourceRoot, Relative ++ ".ern"))
        orelse is_compiled(Relative, Roots)
        orelse is_failed(Relative, LoadPath).

%% Report §11.9: whether the module at the path Relative is a named
%% package's that the job's build of the package failed or left
%% uncompiled, a module of the package all the same, which a module that
%% uses it is not compiled for (built/4).
is_failed(_Relative, #load_path{named = []}) ->
    false;
is_failed(Relative, #load_path{named = Named}) ->
    case package_at(Relative, Named) of
        none ->
            false;
        #named_package{failed = Failed} ->
            lists:any(fun(Namespace) -> ern_namespace:module_path(Namespace) =:= Relative end,
                      Failed)
    end.

%% Report §11.2: the function that answers the modules a doc example's
%% declarations name, as with_dependencies/4 finds a module's where there is no
%% source: a module is its compiled form under a root of LoadPath, and the
%% names it gives are read from its interface; the prelude's and the
%% standard library's namespaces aside, which every check is given, and
%% which are read once for every example it answers (ern_examples), and
%% `Ernest`, under which an example names nothing (report §4.2).
-spec compiled_dependencies(load_path()) -> fun(([atom()], [tuple()]) -> [[atom()]]).
compiled_dependencies(LoadPath) ->
    Skip = ['Ernest' | given_namespaces()],
    IsModule = fun(Relative) -> is_module(Relative, none, LoadPath) end,
    Reached = fun(Named, Read) -> {interface_names_in(Named, LoadPath, none), Read} end,
    IsNamespace = fun(Target) -> (namespace_test(hd(Target), none, LoadPath))(Target) end,
    fun(Namespace, Declarations) ->
        {Dependencies, _} = named_modules(Namespace, naming(Declarations, Skip),
                                          {IsModule, IsNamespace}, {Reached, none}),
        Dependencies
    end.

%% What finding a module's dependencies reads of its declarations: every
%% member they declare (members/1), each qualified reference, its
%% namespace and its last name, and each namespace a `use`'s target
%% resolved to, whose first segment Skip does not hold.
naming(Declarations, Skip) ->
    {members(Declarations),
     lists:usort([{Path, Name} || {Path, Name} <- references(Declarations),
                                  Path =/= [], not lists:member(hd(Path), Skip)]),
     lists:usort([Target || #use{namespace = Target} <- Declarations,
                            not lists:member(hd(Target), Skip)])}.

%% The modules a source refers to, the module Namespace whose declarations
%% name Naming (naming/2): each the longest prefix of a qualified name
%% whose path IsModule answers is a module's, a source under the source
%% root, or a compiled module under the build root or a --load-path root,
%% each looked for where §11.9 says (looked_in/3), and each module a `use`
%% names (use_dependency/3), which IsNamespace tells from a directory's
%% namespace; a module naming itself qualified (report §4.2) depends on
%% nothing by it.
%%
%% Report §11.1, §4.2: a prefix shorter than the name's namespace, the
%% module M of `M.T.f`, and the module before a `use`'s last segment, are
%% named where Reached says the module declares the segment after it, T, a
%% type, an alias or a constructor, or its names cannot be read; a name of
%% neither names nothing, and no module, so a misspelt one is refused as
%% the unknown name it is.
%%
%% Report §4.2, §4.5: `M.T.f`, where the module M.T stands and f is a name
%% a member may have that an expression writes, `compare` or `negate`, is
%% M.T's f where Reached says M.T declares one, exported or private; else,
%% where T is a type of the module's own with that member, `T.f` or `M.T.f`
%% in M, it is the member's name and names no module; else, where M exports
%% a type T with that member, it is that member's name and names M. A
%% member's name stands in no expression, and the checker refuses it as the
%% member's.
%%
%% Reached answers a module's names with Read, what it has read, which it
%% is given and gives again (names_in/4); beside the modules, Read as the
%% last ask gave it.
named_modules(Namespace, {Members, References, Targets}, {IsModule, IsNamespace},
              {Reached, Read}) ->
    OwnMembers = [{Path, Name} || {Type, Name} <- Members, Path <- [[Type], Namespace ++ [Type]]],
    Found = maps:from_list([{Path, Module}
                            || Path <- lists:usort([Path || {Path, _} <- References]),
                               {true, Module} <- [module_prefix(Path, IsModule)]]),
    Shared = [{Path, Name} || {Path, Name} <- References, Name =:= compare orelse Name =:= negate,
                              maps:get(Path, Found, none) =:= Path],
    Used = [{Target, use_dependency(Target, IsModule, IsNamespace)} || Target <- Targets],
    Declaring = [{Module, lists:nth(length(Module) + 1, Path)}
                 || Path := Module <- Found, Module =/= Path, Module =/= Namespace]
        ++ [{Module, Segment} || {_, {declaring, Module, Segment}} <- Used],
    Asked = lists:usort([Module || {Path, _} <- Shared, Module <- [Path | parent(Path)]]
                        ++ [Module || {Module, _} <- Declaring]),
    {Reaching, Read1} = lists:mapfoldl(fun(Module, Acc) ->
                                           {Names, Acc1} = Reached(Module, Acc),
                                           {{Module, Names}, Acc1}
                                       end, Read, Asked),
    Names = maps:from_list(Reaching),
    Declares = fun(Module, Segment) ->
                       case maps:get(Module, Names) of
                           {_, _, any} -> true;
                           {_, _, Declared} -> lists:member(Segment, Declared)
                       end
               end,
    {lists:usort([case lists:member({Path, Name}, Shared) of
                      true -> named_module(Path, Name, Names, OwnMembers);
                      false -> Module
                  end || {Path, Name} <- References, #{Path := Module} <- [Found],
                         Module =:= Path orelse Module =:= Namespace
                             orelse Declares(Module, lists:nth(length(Module) + 1, Path))]
                 ++ [case Dependency of
                         {declaring, Module, Segment} ->
                             case Declares(Module, Segment) of
                                 true -> Module;
                                 false -> none
                             end;
                         _ ->
                             Dependency
                     end || {_, Dependency} <- Used])
     -- [none, Namespace],
     Read1}.

%% Report §11.1, §4.2: the module a `use` names, whether or not a name is
%% written under it: its target, Target, where a module stands at its path;
%% none where only modules under its directory stand, since a directory's
%% namespace is no module; and otherwise, where a module stands before its
%% last segment, that module and the segment, `{declaring, Module,
%% Segment}`, which names the module where it declares the segment a type,
%% an alias or a constructor, which no `use` names, and whose interface
%% tells the checker so (named_modules/4).
use_dependency(Target, IsModule, IsNamespace) ->
    Declaring = lists:droplast(Target),
    case IsModule(ern_namespace:module_path(Target)) of
        true ->
            Target;
        false ->
            case Declaring =/= [] andalso not IsNamespace(Target)
                 andalso IsModule(ern_namespace:module_path(Declaring)) of
                true -> {declaring, Declaring, lists:last(Target)};
                false -> none
            end
    end.

%% The module `M.T.f` names where the module M.T stands (named_modules/4),
%% none where it is a member of the module's own type.
named_module(Path, Name, Names, OwnMembers) ->
    {Values, _, _} = maps:get(Path, Names),
    {_, ParentMembers, _} = maps:get(lists:droplast(Path), Names, {[], [], []}),
    case {lists:member(Name, Values), lists:member({Path, Name}, OwnMembers),
          parent(Path) =/= [] andalso lists:member({lists:last(Path), Name}, ParentMembers)} of
        {true, _, _} -> Path;
        {false, true, _} -> none;
        {false, false, true} -> lists:droplast(Path);
        {false, false, false} -> Path
    end.

parent([_]) -> [];
parent(Path) -> [lists:droplast(Path)].

%% Each qualified reference of a source, its namespace and its last name; only a
%% value's lowercase name can name a type's member. A node's go before Acc,
%% those of the nodes after it, so that a long chain's are gathered once.
references(Node) ->
    references(Node, []).

references(#e_var{namespace = Namespace, name = Name}, Acc) -> [{Namespace, Name} | Acc];
references(#e_constructor{namespace = Namespace, name = Name, base = Base, args = Args}, Acc) ->
    [{Namespace, Name} | base_references(Base, references(Args, Acc))];
references(#p_constructor{namespace = Namespace, name = Name, args = Args}, Acc) ->
    [{Namespace, Name} | references(Args, Acc)];
references(#t_named{namespace = Namespace, name = Name, args = Args}, Acc) ->
    [{Namespace, Name} | references(Args, Acc)];
references(Node, Acc) when is_tuple(Node) -> references(tuple_to_list(Node), Acc);
references(Nodes, Acc) when is_list(Nodes) -> lists:foldr(fun references/2, Acc, Nodes);
references(_, Acc) -> Acc.

%% Report §5.6, §11.1: the name after `..` names a namespace where it is a
%% qualified name of type names alone, `..Net.Http`, whose path is the whole
%% name; any other base is an expression.
base_references(#e_constructor{namespace = Namespace, name = Name, args = none,
                               base = undefined}, Acc) ->
    [{Namespace ++ [Name], Name} | Acc];
base_references(Base, Acc) ->
    references(Base, Acc).

%% Report §11.1: the longest prefix of a qualified name that is a module,
%% as IsModule answers for the prefix's path, `a/b/c` for A.B.C.
module_prefix([], _IsModule) ->
    false;
module_prefix(Path, IsModule) ->
    case IsModule(ern_namespace:module_path(Path)) of
        true -> {true, Path};
        false -> module_prefix(lists:droplast(Path), IsModule)
    end.

%% Whether a root of Roots holds the compiled module at the path Relative.
is_compiled(Relative, Roots) ->
    lists:any(fun(Dir) -> filelib:is_regular(filename:join(Dir, Relative ++ ".erc")) end, Roots).

%% Report §11.1, §11.9: the source root is --source-root; without it, the
%% standard library's or the shell's root for a path under it, the root
%% package's `src` for a path under that, which the job's options carry as
%% `{root_package, Dir}`, else Default.
-spec source_root([term()], file:filename(), file:filename()) -> file:filename().
source_root(Options, Path, Default) ->
    case proplists:get_value(source_root, Options) of
        undefined ->
            case [Root || {Root, _} <- own_roots(), ern_job:relative(Path, Root) =/= outside]
                 ++ [Src || {Src, _} <- package_roots(Options),
                            ern_job:relative(Path, Src) =/= outside] of
                [Root | _] -> Root;
                [] -> ern_job:absolute(Default)
            end;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.1, §11.9: the build directory is --build-root; without it, the
%% source root, and for the toolchain's own roots their builds beside it,
%% `build/stdlib` for the standard library's and `build/shell` for the
%% shell's, where the Makefile builds them, and the root package's `build`
%% where the source root is its `src`.
-spec build_root([term()], file:filename()) -> file:filename().
build_root(Options, SourceRoot) ->
    case proplists:get_value(build_root, Options) of
        undefined ->
            Packaged = [Build || {Src, Build} <- package_roots(Options),
                                 Src =:= ern_job:absolute(SourceRoot)],
            case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot), Packaged} of
                {true, _, _} -> ern_tree:build("stdlib");
                {false, true, _} -> ern_tree:build("shell");
                {false, false, [Build]} -> Build;
                {false, false, []} -> SourceRoot
            end;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.4: the root `ern doc` writes its documents or its pages under,
%% --doc-root, and BuildRoot without it.
-spec doc_root([term()], file:filename()) -> file:filename().
doc_root(Options, BuildRoot) ->
    case proplists:get_value(doc_root, Options) of
        undefined -> BuildRoot;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.9: the root package's `src` and `build`, absolute, where the
%% job read a root package; none otherwise.
package_roots(Options) ->
    [{filename:join(Dir, "src"), filename:join(Dir, "build")} || {root_package, Dir} <- Options].

%% Report §11.1: the standard library's own root takes its namespaces from
%% this build's .erc files, so its installed copy, which the checker reads
%% as the library and which a build of ern in another chunk format may have
%% written, is set aside while the library builds, and put back when the
%% build ends (put_back/1); the directory set aside, or kept where another
%% root builds.
set_aside_installed_stdlib(SourceRoot) ->
    case is_stdlib_root(SourceRoot) of
        true -> {set_aside, ern_prelude:set_stdlib_directory(none)};
        false -> kept
    end.

put_back({set_aside, Directory}) -> ern_prelude:set_stdlib_directory(Directory);
put_back(kept) -> kept.

-spec is_stdlib_root(file:filename()) -> boolean().
is_stdlib_root(SourceRoot) ->
    ern_job:absolute(SourceRoot) =:= stdlib_root().

is_shell_root(SourceRoot) ->
    ern_job:absolute(SourceRoot) =:= shell_root().

%% Report §4.2: the standard library's source root, `src/stdlib/` in the
%% toolchain's tree.
stdlib_root() ->
    filename:join([ern_tree:tree(), "src", "stdlib"]).

%% Report §4.2: the shell's source root, `src/shell/` in the toolchain's
%% tree, whose files provide `Ernest.Shell` and what stands under it.
shell_root() ->
    filename:join([ern_tree:tree(), "src", "shell"]).

%% Report §4.2, §11.1, Appendix G: a library's source root, `src/libs/<name>/`
%% in the toolchain's tree, by its build, `build/libs/<name>`.
library_root(Library) ->
    filename:join([ern_tree:tree(), "src", "libs", filename:basename(Library)]).

%% Report §4.2: the toolchain's own source roots, each with whose it is as
%% a refusal names it.
own_roots() ->
    [{stdlib_root(), "the standard library's"}, {shell_root(), "the shell's"}].

%% Report §4.2: whether a module's source root provides its namespace: the
%% standard library's provides the prelude's and its own, every one but
%% the toolchain's, `Ernest`; the shell's provides `Ernest` and what stands
%% under it alone; and any other root every namespace no segment of which
%% is taken. A taken segment is named with whose it is, the prelude's where
%% two take it, and with the segments under it.
provided([First | Under], SourceRoot) ->
    case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot), First} of
        {true, _, 'Ernest'} -> {taken, "the toolchain's", First, Under};
        {true, _, _} -> provided;
        {false, true, 'Ernest'} -> provided;
        {false, true, _} -> not_ernest;
        {false, false, _} -> taken_segment([First | Under])
    end.

taken_segment([]) ->
    provided;
taken_segment([Segment | Under]) ->
    case taken_by(Segment) of
        {taken, Whose} -> {taken, Whose, Segment, Under};
        provided -> taken_segment(Under)
    end.

taken_by(First) ->
    case {lists:member(First, prelude_namespaces()), lists:member(First, stdlib_namespaces()),
          First =:= 'Ernest'} of
        {true, _, _} -> {taken, "the prelude's"};
        {false, true, _} -> {taken, "the standard library's"};
        {false, false, true} -> {taken, "the toolchain's"};
        {false, false, false} -> provided
    end.

%% Report §4.2, §11.9: every taken namespace, the prelude's, the standard
%% library's and the toolchain's own, which no package's name may make.
-spec taken_namespaces() -> [atom()].
taken_namespaces() ->
    lists:usort(['Ernest' | given_namespaces()]).

%% Report §4.2: the prelude's and the standard library's namespaces, which a
%% module may not take and every check is given, so that no dependency is
%% looked for under them. `Ernest`, the toolchain's, is taken too and given
%% to no check: the shell's modules are found under it as any module is,
%% and a program looks for none there (dependencies/4).
given_namespaces() ->
    lists:usort(prelude_namespaces() ++ stdlib_namespaces()).

%% The prelude's own: `Prelude`, the name of the prelude itself, and each
%% of its types that has members; a prelude type without members takes no
%% namespace (report §4.2).
prelude_namespaces() ->
    lists:usort(['Prelude' | ern_prelude:member_types()]).

%% The standard library's modules at the top of the hierarchy.
stdlib_namespaces() ->
    lists:usort([hd(Interface#interface.namespace)
                 || Interface <- ern_prelude:stdlib_interfaces()]).

%% Type-check one module against its dependencies' interfaces, unless its
%% .erc is current (§11.1). Returns the interfaces with this module's added,
%% as its compiled form will hold it, its definitions' hashes and its
%% functions' positions among it; and none, or the module to emit, its
%% namespace, the modules of the build, of Namespaces, its forms reference,
%% and the emit, given the interfaces once those are checked, which answers
%% the compiled module where it is kept in memory and none where it is
%% written; the emit links through those and through the interface of each
%% module outside the build its forms name and its check was not given
%% (named_outside/4), read as a dependency's is. Against is what the build
%% is compiled against beside the module's dependencies, built/4's, Reader
%% the job that reads a dependency's .erc (dependency_interface/6), and Say
%% says the file written.
%%
%% report §11.4: a module `ern doc` read from its .erc is not compiled
%% again, and its interface is the one its .erc holds
build(#build_module{namespace = Namespace}, Interfaces, _SourceRoot, _DependencyRoots,
      {memory, Read}, _Against, _Namespaces, _Reader, _Say) when is_map_key(Namespace, Read) ->
    Beam = maps:get(Namespace, Read),
    {ok, #{interface := Interface}} = ern_interface:read(Beam),
    {Interfaces#{Namespace => Interface}, {Namespace, [], fun(_) -> Beam end}};
build(#build_module{namespace = Namespace, file = File, relative = Relative,
                    dependencies = Dependencies, resolved = Resolved} = Module,
      Interfaces, SourceRoot, #load_path{roots = [BuildRoot | _]} = DependencyRoots, Emit, Against,
      Namespaces, Reader, Say) ->
    DependencyInterfaces = dependency_interfaces(Namespace, Dependencies, Interfaces,
                                                 DependencyRoots, SourceRoot, Reader),
    DependencyHashes = lists:sort([{Dependency, ern_interface:hash(DependencyInterface)}
                                   || {Dependency, DependencyInterface} <- DependencyInterfaces]),
    Source = ern_job:source_bytes(File),
    SourceHash = crypto:hash(sha256, Source),
    SourcePath = path_from(BuildRoot, File),
    OutputBase = filename:join(BuildRoot, filename:rootname(Relative)),
    Erc = OutputBase ++ ".erc",
    UsedInterfaces = [DependencyInterface || {_, DependencyInterface} <- DependencyInterfaces],
    IsErc = Emit =:= erc,
    case IsErc andalso current(Namespace, Erc, {SourceHash, SourcePath, Resolved},
                               DependencyHashes, Against, UsedInterfaces) of
        {true, Interface} ->
            {Interfaces#{Namespace => Interface}, none};
        false ->
            %% report §11.1: the module parsed again at its turn, from the
            %% bytes its hash is of, and resolved anew
            #build_module{resolved = Resolved1} = Parsed =
                resolved_source(Module, ern_parser:parse_string(Source), SourceRoot,
                                DependencyRoots),
            case checked(Parsed, UsedInterfaces, SourceRoot, DependencyRoots) of
                {ok, Typed, Interface, Env} ->
                    Standard = is_stdlib_root(SourceRoot),
                    Canonical = ern_canonical:module(Namespace, Typed, Env, Standard),
                    Build = Against#{source_hash => SourceHash, source_path => SourcePath,
                                     deps => DependencyHashes, resolved => Resolved1,
                                     standard => Standard,
                                     source => list_to_binary(filename:basename(Relative)),
                                     canonical => Canonical},
                    Named = named_references(Canonical),
                    Referenced = referenced(Named, Namespace, Namespaces),
                    Outside = [UsedInterface
                               || Used <- named_outside(Named, Namespace, Namespaces, Env),
                                  {_, UsedInterface} <- [dependency_interface(Namespace, Used,
                                                                              Interfaces,
                                                                              DependencyRoots,
                                                                              SourceRoot,
                                                                              Reader)]],
                    Emitting = fun(Checked) ->
                                   Fresh = [maps:get(Used, Checked) || Used <- Referenced],
                                   Env1 = ern_typecheck:with_interfaces(Outside ++ Fresh, Env),
                                   emitted(Emit, Module, {Typed, Interface, Env1}, Build,
                                           OutputBase, Say)
                               end,
                    Written = ern_interface:written(ern_compile:interface(Namespace, Interface,
                                                                          Canonical, Env, Build)),
                    {Interfaces#{Namespace => Written}, {Namespace, Referenced, Emitting}};
                {error, Diagnostics} ->
                    throw({errors, File, Diagnostics})
            end
    end.

%% Report §4.2, §11.5: a parsed module checked against the interfaces
%% Interfaces, its names resolved as its parse resolved them, and each name
%% written longer than its shortest form an error beside the checker's,
%% which checks it as resolved all the same. A name unknown where a nearer
%% namespace or a `use` hid one, under SourceRoot or a root of LoadPath,
%% is helped so (ern_resolve:out_of_reach/6), a refusal that needs another
%% module's type to have an order or equality with the help that names its
%% source (compare_hinted/2, equality_hinted/2), and then as any job helps
%% an unknown name (unknown_hinted/5, lowercase_hinted/4), a module found
%% nowhere with none near refused once (refused_once/1). The namespaces
%% looked for as the parse's resolution looked for them say the shortest
%% form of a name a diagnostic writes, and whether a `use`'s target that no
%% given interface holds names a namespace, asked only then.
-spec checked(#build_module{}, [#interface{}], file:filename() | none, load_path()) ->
          {ok, [tuple()], #interface{}, ern_typecheck:env()}
          | {error, [ern_diagnostic:diagnostic()]}.
checked(Module, Interfaces, SourceRoot, LoadPath) ->
    checked(Module, Interfaces, ern_typecheck:held_prelude_env(), SourceRoot, LoadPath).

%% Report §11.2: a parsed module checked as checked/4 checks it against
%% the interfaces Interfaces, added to Env, the prelude's environment or one
%% seeded from it (ern_typecheck:check_resolved/7), as `ern test` checks a
%% module's doc examples.
-spec checked(#build_module{}, [#interface{}], ern_typecheck:env(), file:filename() | none,
              load_path()) ->
          {ok, [tuple()], #interface{}, ern_typecheck:env()}
          | {error, [ern_diagnostic:diagnostic()]}.
checked(#build_module{namespace = Namespace, declarations = Declarations, shortest = Shortest,
                      too_long = TooLong, resolved = Resolved}, Interfaces, Env, SourceRoot,
        LoadPath) ->
    IsNamespace = fun(Candidate) ->
                      (namespace_test(hd(Namespace), SourceRoot, LoadPath))(Candidate)
                  end,
    case ern_typecheck:check_resolved(Namespace, Declarations, Interfaces, Env, Shortest, TooLong,
                                      IsNamespace) of
        {error, Diagnostics} ->
            AtRoot = fun(Segment) -> at_root(Segment, SourceRoot, LoadPath) end,
            Took = fun(Root) -> module_taken(Root, SourceRoot, LoadPath) end,
            %% report §11.5, §11.9: the modules the job reaches, which the
            %% helps of a first segment found nowhere read, and the
            %% versions the installation holds, which its ending reads,
            %% taken once for all the module's refusals, and only where
            %% one may read them
            IsAsked = fun(Diagnostic) -> is_listing_asked(Diagnostic, AtRoot) end,
            {Listed, Asked} = case lists:any(IsAsked, Diagnostics) of
                                  true -> {listed(SourceRoot, LoadPath), installed_read(LoadPath)};
                                  false -> {unlisted, LoadPath}
                              end,
            Listing = fun() -> listing(Listed, SourceRoot, LoadPath) end,
            Beginnings = fun() -> beginnings_of(Namespace, Listing()) end,
            EndingIn = fun(Segment) ->
                               [ern_resolve:use_form(Module, Namespace, IsNamespace)
                                || Module <- ending_of(Segment, Listing())]
                       end,
            Hinted = fun(Diagnostic) ->
                         OutOfReach = ern_resolve:out_of_reach(Diagnostic, Namespace, Resolved,
                                                               IsNamespace, AtRoot, module),
                         Helped = equality_hinted(compare_hinted(OutOfReach, Took), Took),
                         lowercase_hinted(unknown_hinted(Helped, Took, AtRoot,
                                                         {Beginnings, EndingIn}, Asked),
                                          Namespace, Took, Beginnings)
                     end,
            {error, refused_once(lists:map(Hinted, Diagnostics))};
        Checked ->
            Checked
    end.

%% Report §11.5: the diagnostics of a module, or of an input at the prompt,
%% in source order, without each refusal of a first segment found nowhere,
%% with none near, that an earlier one already refused (found_nowhere/4),
%% a type's use, a name's and a fill's namespace of one segment alike.
-spec refused_once([ern_diagnostic:diagnostic()]) -> [ern_diagnostic:diagnostic()].
refused_once(Diagnostics) ->
    Kept = fun(#diagnostic{found_nowhere = undefined} = Diagnostic, {Acc, Refused}) ->
                   {[Diagnostic | Acc], Refused};
              (#diagnostic{found_nowhere = First} = Diagnostic, {Acc, Refused}) ->
                   case lists:member(First, Refused) of
                       true -> {Acc, Refused};
                       false -> {[Diagnostic | Acc], [First | Refused]}
                   end
           end,
    {Reversed, _} = lists:foldl(Kept, {[], []}, Diagnostics),
    lists:reverse(Reversed).

%% Report §4.2, §11.5: Diagnostic, an unknown qualified name that no help
%% of the job's own stands for, with the helps the build and the prompt
%% give alike, in their order: the module that hides a library's, which
%% Took names (library_hidden/2), the module found nowhere, which IsFound
%% answers, with what the load path LoadPath says of its namespace and the
%% nearest of the first segments Beginnings lists (found_nowhere/4), and
%% else the nearest name its namespace exports (nearest_hinted/1); any
%% other diagnostic as it is.
-spec unknown_hinted(ern_diagnostic:diagnostic(),
                     fun(([atom()]) -> {ok, file:filename()} | none),
                     fun((atom()) -> boolean()),
                     {fun(() -> [atom()]), fun((atom()) -> [[atom(), ...] | none])},
                     load_path()) ->
          ern_diagnostic:diagnostic().
unknown_hinted(Diagnostic, Took, IsFound, Near, LoadPath) ->
    nearest_hinted(found_nowhere(library_hidden(Diagnostic, Took), IsFound, Near, LoadPath)).

%% Report §11.5: Diagnostic, a refusal that needs an order of another
%% module's type that has none, with the help that names where to give it
%% one, `export fn` and in a foreign type's and a type with no
%% constructor's without `derives compare`, where the file Took names for
%% the module is its source, which the job or the session compiles; any
%% other diagnostic as it is.
-spec compare_hinted(ern_diagnostic:diagnostic(),
                     fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
compare_hinted(#diagnostic{uncompared = {Module, Name, Underivable}} = Diagnostic, Took) ->
    case Took(Module) of
        {ok, File} ->
            case filename:extension(File) of
                ".ern" ->
                    Text = atom_to_list(Name),
                    Diagnostic#diagnostic{help = "give " ++ Text ++ " a compare in "
                                                 ++ ern_job:path_text(File) ++ ", "
                                                 ++ ern_typecheck:compare_ways(Text, Underivable,
                                                                              "export fn")};
                _ ->
                    Diagnostic
            end;
        none ->
            Diagnostic
    end;
compare_hinted(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5: Diagnostic, a refusal of `==` or of the equality
%% constraint that meets another module's abstract type that derives
%% neither `equality` nor `compare`, or of a `derives equality` over a field
%% that holds one, whose declaration may end in `derives equality`, with
%% the help that names the declaration to end, where the file Took names
%% for the module is its source, which the job or the session compiles;
%% any other diagnostic as it is.
-spec equality_hinted(ern_diagnostic:diagnostic(),
                      fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
equality_hinted(#diagnostic{unequal = {Module, Name}, help = undefined} = Diagnostic, Took) ->
    case Took(Module) of
        {ok, File} ->
            case filename:extension(File) of
                ".ern" ->
                    Diagnostic#diagnostic{help = "end " ++ atom_to_list(Name)
                                                 ++ "'s declaration in " ++ ern_job:path_text(File)
                                                 ++ " with `derives equality`"};
                _ ->
                    Diagnostic
            end;
        none ->
            Diagnostic
    end;
equality_hinted(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5, §4.2: Diagnostic, an unknown name before a field's
%% selection, with the help that writes it qualified where, its first
%% letter in uppercase, it is the first segment of a module the climb finds
%% from the module Namespace, the nearest first, whose file Took names,
%% that exports the field; any other diagnostic as it is. The segment is
%% one Beginnings lists, so the text written makes no name.
-spec lowercase_hinted(ern_diagnostic:diagnostic(), [atom()],
                       fun(([atom()]) -> {ok, file:filename()} | none), fun(() -> [atom()])) ->
          ern_diagnostic:diagnostic().
lowercase_hinted(#diagnostic{lowercase_module = {Capital, Field}, help = undefined} = Diagnostic,
                 Namespace, Took, Beginnings) ->
    Places = lists:reverse([lists:sublist(Namespace, Length)
                            || Length <- lists:seq(0, length(Namespace))]),
    Taken = [{Module, File}
             || Segment <- Beginnings(),
                atom_to_list(Segment) =:= Capital,
                Place <- Places, Module <- [Place ++ [Segment]],
                {ok, File} <- [Took(Module)]],
    case Taken of
        [{Module, File} | _] ->
            case is_exported_value(File, Module, Field) of
                true -> Diagnostic#diagnostic{help = "a module's name begins with an uppercase"
                                                     " letter, `" ++ Capital ++ "."
                                                     ++ atom_to_list(Field) ++ "`"};
                false -> Diagnostic
            end;
        [] ->
            Diagnostic
    end;
lowercase_hinted(Diagnostic, _Namespace, _Took, _Beginnings) ->
    Diagnostic.

%% The declarations a source holds; none when it is absent, reaches no
%% regular file, which is not opened (report §11), or does not parse.
source_declarations(File) ->
    case ern_job:source_read(File) of
        {ok, Bytes} ->
            case ern_parser:parse_string(Bytes) of
                {ok, Declarations} -> {ok, Declarations};
                {error, _} -> none
            end;
        {error, _} ->
            none
    end.

%% Whether the module Module, whose file is File, exports a value Field, as
%% a source's declarations export one (exported_names/1) or a compiled
%% module's interface does (interface_names/3).
is_exported_value(File, Module, Field) ->
    {Values, _} = case filename:extension(File) of
                      ".ern" ->
                          case source_declarations(File) of
                              {ok, Declarations} -> exported_names(Declarations);
                              none -> {[], []}
                          end;
                      _ ->
                          case read_erc(File) of
                              {ok, #{interface := #interface{types = Types, values = Named}}} ->
                                  interface_names(Module, maps:keys(Named), Types);
                              {error, _} ->
                                  {[], []}
                          end
                  end,
    lists:member(Field, Values).

%% Report §4.2, §11.5: the first segments a qualified name may begin with
%% in the module Namespace: the prelude's and the standard library's
%% namespaces, and each module's, a source under SourceRoot or a compiled
%% module under a root of the load path LoadPath, at its path or in its
%% directory, directly under the writer's namespace, under each namespace
%% enclosing it, or at the root (beginnings_of/2).
-spec beginnings([atom()], file:filename() | none, load_path()) -> [atom()].
beginnings(Namespace, SourceRoot, LoadPath) ->
    beginnings_of(Namespace, listed(SourceRoot, LoadPath)).

%% Report §11.5: the namespaces of two segments or more whose last is
%% Segment of the modules a job reaches, each source under SourceRoot and
%% each compiled module under a root of the load path, a source read
%% through a shell's access where one is given (ending_of/2).
-spec ending_in(atom(), file:filename() | none, load_path()) -> [[atom(), ...]].
ending_in(Segment, SourceRoot, LoadPath) ->
    ending_of(Segment, listed(SourceRoot, LoadPath)).

%% Report §11.5: the namespaces of the modules a job reaches, each source
%% under SourceRoot and each compiled module under a root of the load path
%% LoadPath, in order, once each: what the helps of a first segment found
%% nowhere read, listed once for all of a module's refusals (checked/5).
listed(SourceRoot, #load_path{roots = Roots}) ->
    Bases = [{SourceRoot, source} || SourceRoot =/= none] ++ [{Root, compiled} || Root <- Roots],
    lists:usort([Namespace || {Base, Kind} <- Bases, Namespace <- modules_under(Base, Kind, [])]).

%% The listing Listed, or where a check took none, the one listed/2 takes.
listing(unlisted, SourceRoot, LoadPath) -> listed(SourceRoot, LoadPath);
listing(Listed, _SourceRoot, _LoadPath) -> Listed.

%% Report §4.2, §11.5: the first segments beginnings/3 gives in the module
%% Namespace, of the modules Listed: each segment that follows the writer's
%% namespace, a namespace enclosing it or the root, in a module's
%% namespace, the module's own or one it stands in, beside the prelude's and
%% the standard library's.
beginnings_of(Namespace, Listed) ->
    Places = [lists:sublist(Namespace, Length) || Length <- lists:seq(0, length(Namespace))],
    lists:usort(given_namespaces()
                ++ [lists:nth(length(Place) + 1, Module)
                    || Module <- Listed, Place <- Places, length(Module) > length(Place),
                       lists:prefix(Place, Module)]).

%% Report §11.5: the namespaces of Listed of two segments or more whose
%% last is Segment.
ending_of(Segment, Listed) ->
    [Namespace || Namespace <- Listed, length(Namespace) >= 2, lists:last(Namespace) =:= Segment].

%% Report §11.5: whether the helps of Diagnostic may read the modules a job
%% reaches: a qualified name whose first segment, which IsFound answers,
%% is found nowhere (found_nowhere/4), and an unknown name before a field's
%% selection (lowercase_hinted/4).
is_listing_asked(#diagnostic{unknown_namespace = Unknown, lowercase_module = Lowercase},
                 IsFound) ->
    Lowercase =/= undefined
        orelse case Unknown of
                   [First | _] -> not (lists:member(First, given_namespaces())
                                       orelse IsFound(First));
                   _ -> false
               end.

%% The namespaces of the modules under Dir, each below Above.
modules_under(Dir, Kind, Above) ->
    lists:append([case {Type, ern_namespace:segment(entry_component(Name, Kind))} of
                      {file, {ok, Segment}} ->
                          [Above ++ [list_to_atom(Segment)]
                           || filename:extension(Name) =:= extension(Kind)];
                      {directory, {ok, Segment}} ->
                          modules_under(filename:join(Dir, Name), Kind,
                                        Above ++ [list_to_atom(Segment)]);
                      {_, error} ->
                          []
                  end || {Name, Type} <- ern_job:entries(Dir, Kind),
                         not ern_job:is_dot_name(Name)]).

%% The component a directory's entry names: a module's file without its
%% extension, and a directory's name.
entry_component(Name, Kind) ->
    case filename:extension(Name) =:= extension(Kind) of
        true -> filename:rootname(Name);
        false -> Name
    end.

%% Report §4.2, §11.5: Diagnostic, a qualified name unknown under a
%% namespace whose first segment's module at the root hides a library's
%% module, with a help naming the two, the module by the file the job took
%% for it, which Took answers, a source or a compiled form, or none where
%% the module is the library's own; any other diagnostic as it is.
-spec library_hidden(ern_diagnostic:diagnostic(),
                     fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
library_hidden(#diagnostic{unknown_namespace = [First | _], help = undefined} = Diagnostic,
               Took) ->
    Root = [First],
    Relative = ern_namespace:module_path(Root) ++ ".erc",
    case [Library || Library <- ern_tree:libraries(),
                     filelib:is_regular(filename:join(Library, Relative))] of
        [Library | _] ->
            case Took(Root) of
                {ok, File} ->
                    Segment = atom_to_list(First),
                    Diagnostic#diagnostic{help = Segment ++ " here is " ++ ern_job:path_text(File)
                                                 ++ ", which hides the library "
                                                 ++ library_name(Library)
                                                 ++ "; give it another name to reach the"
                                                 " library's"};
                none ->
                    Diagnostic
            end;
        [] ->
            Diagnostic
    end;
library_hidden(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5, §4.2: Diagnostic, a qualified name unknown under a
%% namespace whose first segment is found nowhere, neither the prelude's
%% or the standard library's nor a module's at the root, which IsFound
%% answers, refused by naming the module, a `use`'s target whole
%% (ern_resolve:refused_use/4), and §11.9: with the ending that says what
%% the installation's package holds at its namespace, an installed package
%% not built or one the project's manifest does not name
%% (installed_ending/2); any other as it is. A namespace the climb found
%% nearer than the root begins with the writer's own first segment, which
%% is found, and a target found nowhere is refused first, alone, so the
%% first segment of the namespace a name resolved to is the one written
%% wherever it is found nowhere.
%%
%% Report §11.5: where no help stands, and EndingIn answers one module that
%% has the segment as its last, the help writes that module's `use`, in the
%% shortest form of its target that reaches it, and the segment that then
%% names it (ern_diagnostic:use_help/1). Where no one module has it, or no
%% form of that one's target reaches it (ern_resolve:use_form/3), the help
%% names the nearest of the first segments Beginnings lists, where one is
%% near (ern_typecheck:plain_nearest_help/2); where none is, the refusal
%% is marked with the segment, which its module or its input refuses once
%% (refused_once/1).
-spec found_nowhere(ern_diagnostic:diagnostic(), fun((atom()) -> boolean()),
                    {fun(() -> [atom()]), fun((atom()) -> [[atom(), ...] | none])},
                    load_path()) ->
          ern_diagnostic:diagnostic().
found_nowhere(#diagnostic{code = Code, unknown_namespace = [First | _] = Namespace,
                          help = Help} = Diagnostic,
              IsFound, {Beginnings, EndingIn}, LoadPath) ->
    case lists:member(First, given_namespaces()) orelse IsFound(First) of
        true ->
            Diagnostic;
        false ->
            %% report §11.5: the refusal of a `use`'s target names it
            %% whole, and is the only one of its code here
            IsTarget = Code =:= 'unknown-module',
            {Nearest, Target} =
                case {Help, not IsTarget andalso EndingIn(First)} of
                    {undefined, [[_ | _] = Module]} ->
                        {ern_diagnostic:use_help(Module), Module};
                    {undefined, _} ->
                        {ern_typecheck:plain_nearest_help(First, Beginnings()), undefined};
                    _ ->
                        {Help, undefined}
                end,
            Missing = case IsTarget of
                          true -> Namespace;
                          false -> [First]
                      end,
            Ending = installed_ending(ern_namespace:module_path([First]), LoadPath),
            Diagnostic#diagnostic{code = 'unknown-module',
                                  message = "no module " ++ ern_namespace:text(Missing)
                                            ++ " under the source root or on the load path"
                                            ++ Ending,
                                  help = Nearest, use_target = Target,
                                  found_nowhere = case Nearest of
                                                      undefined -> First;
                                                      _ -> undefined
                                                  end}
    end;
found_nowhere(Diagnostic, _IsFound, _Beginnings, _LoadPath) ->
    Diagnostic.

%% Report §11.5: Diagnostic with the help that names the nearest name its
%% namespace exports, where the checker found one near and no other help
%% stands; any other as it is.
-spec nearest_hinted(ern_diagnostic:diagnostic()) -> ern_diagnostic:diagnostic().
nearest_hinted(#diagnostic{help = undefined, nearest_help = NearestHelp} = Diagnostic) ->
    Diagnostic#diagnostic{help = NearestHelp};
nearest_hinted(Diagnostic) ->
    Diagnostic.

%% The file a build takes for the module Root at the root: its source under
%% the source root, or its compiled form on the load path as a dependency's
%% is found (compiled_found/3); none where it is a library's own, its
%% source in the library's root or its form in the library's build.
-spec module_taken([atom()], file:filename() | none, load_path()) ->
          {ok, file:filename()} | none.
module_taken(Root, none, LoadPath) ->
    compiled_taken(Root, LoadPath, none, ern_tree:libraries());
module_taken(Root, SourceRoot, LoadPath) ->
    Path = ern_namespace:module_path(Root),
    Libraries = ern_tree:libraries(),
    IsLibraryRoot = lists:member(ern_job:absolute(SourceRoot),
                                 [library_root(Library) || Library <- Libraries]),
    Source = filename:join(SourceRoot, Path ++ ".ern"),
    case {looked_in(Path, SourceRoot, LoadPath), IsLibraryRoot} of
        {{none, _}, _} -> compiled_taken(Root, LoadPath, SourceRoot, Libraries);
        {_, true} -> none;
        _ ->
            case ern_job:is_source(Source) of
                true -> {ok, Source};
                false -> compiled_taken(Root, LoadPath, SourceRoot, Libraries)
            end
    end.

compiled_taken(Root, LoadPath, SourceRoot, Libraries) ->
    case compiled_found(Root, LoadPath, SourceRoot) of
        {Dir, Erc} ->
            case lists:member(Dir, Libraries) of
                true -> none;
                false -> {ok, Erc}
            end;
        none ->
            none
    end.

%% Report §4.2: whether a module stands at the root under the first segment
%% Segment, a source under SourceRoot or a compiled module under a root of
%% the load path, at its path or in its directory, each looked for where
%% §11.9 says, as namespace_test/3 answers below the root.
-spec at_root(atom(), file:filename() | none, load_path()) -> boolean().
at_root(Segment, GivenRoot, LoadPath) ->
    Path = ern_namespace:module_path([Segment]),
    {SourceRoot, DependencyRoots} = looked_in(Path, GivenRoot, LoadPath),
    Roots = [{SourceRoot, source} || SourceRoot =/= none]
        ++ [{Root, compiled} || Root <- DependencyRoots],
    lists:any(fun({Root, Kind}) -> holds_module(filename:join(Root, Path), Kind) end, Roots).

%% Report §11.1: the qualified names a module's forms name by name, a
%% prelude name or an operator's resolution among them.
named_references(#{definitions := Definitions, foreign_schemes := ForeignSchemes}) ->
    Forms = [Form || #definition{form = Form} <- Definitions] ++ maps:values(ForeignSchemes),
    [QualifiedName || {named, QualifiedName} <- ern_compile:references(Forms)].

%% Report §11.1: the modules of the build, of Namespaces, that a module's
%% forms name by name, Named, each the longest namespace of the build a
%% name begins with; a module named by hash is one it depends on, and is
%% checked before it.
referenced(Named, Namespace, Namespaces) ->
    lists:usort([Module || QualifiedName <- Named,
                           Module <- longest_module(QualifiedName, Namespaces),
                           Module =/= Namespace]).

%% Report §2.5, §9.6, §11.1: the modules outside the build, of Namespaces,
%% whose names a module's forms hold, Named, and the environment its check
%% ended with, Env, does not place, each the name less its last segment,
%% in a module of the standard library's own source root built without
%% that module, the installed library set aside: a hole's `toString`,
%% which names its type's module where the source names none, and a
%% member supplied at a prelude type, `Int.compare` for `List.sortBy`'s
%% requirement, whose scheme the prelude gives and whose function only its
%% type's module holds. A primitive of the prelude's, which the runtime
%% gives, no module holds. A build whose forms name nothing its check was
%% not given reads none.
named_outside(Named, Namespace, Namespaces, Env) ->
    lists:usort([Module || [_, _ | _] = QualifiedName <- Named,
                           longest_module(QualifiedName, Namespaces) =:= [],
                           ern_typecheck:position(QualifiedName, Env) =:= undefined,
                           ern_emitter:primitive(QualifiedName) =:= none,
                           ern_typecheck:described_type(QualifiedName, Env) =:= undefined,
                           Module <- [lists:droplast(QualifiedName)],
                           Module =/= Namespace]).

longest_module(QualifiedName, Namespaces) ->
    case [Prefix || Length <- lists:seq(length(QualifiedName) - 1, 1, -1),
                    Prefix <- [lists:sublist(QualifiedName, Length)],
                    lists:member(Prefix, Namespaces)] of
        [Module | _] -> [Module];
        [] -> []
    end.

%% A checked module written as Erlang source, written as a .erc, or kept in
%% memory for `ern doc`, which writes no .erc (report §11.4): the compiled
%% module where it is kept, none where it is written. Erlang source holds
%% no interface, but a service's and a spawn's hashes as the compiled
%% module does (§8.7), so its dependents are compiled against its hashes
%% too, which its check gave them (build/8). Report §11.1: Say says each
%% file written, with the module and its source. The Erlang source's first
%% line names the source as §11.5 writes a path (ern_job:path_text/1), so that no
%% line feed in it ends the comment.
emitted(erl, #build_module{namespace = Namespace, file = File} = Module,
        {Typed, _Interface, Env}, Build, OutputBase, Say) ->
    Erl = OutputBase ++ ".erl",
    ok = ern_job:make_dirs(Erl),
    Source = ern_compile:erl_source(Namespace, Typed, Env, maps:with([standard, canonical], Build)),
    ok = ern_job:write_output(Erl, unicode:characters_to_binary(["%% Generated by ern build from ",
                                                                 ern_job:path_text(File), "\n",
                                                                 Source])),
    Say(compiled_line(Module, Erl)),
    none;
emitted(erc, #build_module{namespace = Namespace} = Module, {Typed, Interface, Env},
        Build, OutputBase, Say) ->
    Erc = OutputBase ++ ".erc",
    ok = ern_job:make_dirs(Erc),
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    ok = ern_job:write_output(Erc, Beam),
    Say(compiled_line(Module, Erc)),
    none;
emitted({memory, _}, #build_module{namespace = Namespace, file = File},
        {Typed, Interface, Env}, Build, _OutputBase, Say) ->
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    %% report §11.4: `ern doc` says a module it compiled to read its page
    Say(["compiled ", ern_namespace:text(Namespace), " from ", ern_job:shown(File)]),
    Beam.

%% Report §11.1: --verbose's line of a module compiled, `compiled Net.Http
%% from src/net/http.ern to build/net/http.erc`.
compiled_line(#build_module{namespace = Namespace, file = File}, Written) ->
    ["compiled ", ern_namespace:text(Namespace), " from ", ern_job:shown(File), " to ",
     ern_job:shown(Written)].

%% Report §11.1: the interfaces a module is checked against, which its
%% `.erc` records: those of the modules its source names, Dependencies, and of
%% each module that declares a type an interface among them names, closed
%% over. A module of the standard library is left out, every interface of
%% the library being given to every checker already (ern_typecheck), except
%% in the library's own source root, where they are ordinary modules. The
%% closure is taken here, once the dependencies are compiled, and not when
%% the source is parsed: an interface exists only once its module is
%% built, and the order of a build needs nothing more, since a type reaches
%% an interface only through a module whose declaration reached that
%% module's checker, which this rule had already put among its dependencies.
-spec dependency_interfaces([atom()], [[atom()]], #{[atom()] => #interface{}}, load_path(),
                            file:filename(), reader()) -> [{[atom()], #interface{}}].
dependency_interfaces(Namespace, Dependencies, Interfaces, DependencyRoots, SourceRoot, Reader) ->
    Skip = case is_stdlib_root(SourceRoot) of
               true -> [Namespace];
               false -> [Namespace | [[Name] || Name <- stdlib_namespaces()]]
           end,
    Found = fun(User, Dependency) ->
                dependency_interface(User, Dependency, Interfaces, DependencyRoots,
                                     SourceRoot, Reader)
            end,
    reached([Found(Namespace, Dependency) || Dependency <- lists:usort(Dependencies)], Skip,
            Found).

%% A module reached through an interface is looked up as one that
%% interface's module names, the first such in the walk's order, so that a
%% refusal names a module that names it: of the pairs that share a module
%% named, ukeysort keeps the first.
reached(Have, Skip, Found) ->
    Named = lists:ukeysort(1, [{Namespace, User} || {User, Interface} <- Have,
                                                    Namespace <- type_modules(Interface),
                                                    not lists:member(Namespace, Skip),
                                                    not lists:keymember(Namespace, 1, Have)]),
    case Named of
        [] -> Have;
        _ -> reached(Have ++ [Found(User, Namespace) || {Namespace, User} <- Named], Skip, Found)
    end.

%% The modules whose types an interface names, in its values' schemes and
%% its types' constructors: a type's qualified name less its last segment.
%% A type of one segment is the prelude's or a built-in, and no module's.
type_modules(#interface{} = Interface) ->
    lists:usort([lists:droplast(QualifiedName) || QualifiedName <- type_names(Interface, []),
                                                  length(QualifiedName) >= 2]).

type_names({tcon, QualifiedName, Args}, Acc) when is_list(QualifiedName) ->
    type_names(Args, [QualifiedName | Acc]);
type_names(Term, Acc) when is_tuple(Term) ->
    type_names(tuple_to_list(Term), Acc);
type_names(Term, Acc) when is_map(Term) ->
    type_names(maps:to_list(Term), Acc);
type_names([Head | Tail], Acc) ->
    type_names(Tail, type_names(Head, Acc));
type_names(_, Acc) ->
    Acc.

%% Report §11.1: a module outside the source root is found by its namespace
%% under the build directory, then under each --load-path root in order,
%% and one whose source the source root holds under the build directory
%% alone, and report §11.9: a named package's under its build, one found
%% under any other root refused as a .erc of another module is, with the
%% same effect (found_by/4), but a stale one, which a build removes.
%% A stale .erc is no module. User is the module that names it, by its
%% source or by its interface, which a refusal names.
%%
%% Reader is the job that reads it: a build's, `{build, IsRootGiven}`,
%% refuses a .erc whose source the source root holds and has changed since
%% it was compiled, one another build of `ern` wrote, as one it cannot
%% read (is_this_build/1), and a .erc of another module with the advice of
%% a build given no source root where it was given none; the shell's,
%% `shell`, compiles such a source itself, and refuses a form another
%% build wrote as it places it, in `ern run`'s words (§11.2).
-spec dependency_interface([atom()], [atom()], #{[atom()] => #interface{}}, load_path(),
                           file:filename(), reader()) ->
          {[atom()], #interface{}}.
dependency_interface(User, Dependency, Interfaces,
                     #load_path{roots = [BuildRoot | _]} = DependencyRoots, SourceRoot, Reader) ->
    case Interfaces of
        #{Dependency := Interface} -> {Dependency, Interface};
        _ ->
            {Dir, Erc} = case found_by(Reader, Dependency, DependencyRoots, SourceRoot) of
                             none ->
                                 Relative = ern_namespace:module_path(Dependency) ++ ".erc",
                                 {BuildRoot, filename:join(BuildRoot, Relative)};
                             Found ->
                                 Found
                         end,
            Name = ern_namespace:text(Dependency),
            Missing = ["no module ", Name, ", which ", ern_namespace:text(User), " names: "],
            %% report §11.5: the refusal of a .erc not read, the path from
            %% the working directory, and the module that names the one not
            %% compiled, with the build's advice alone, since the shell
            %% compiles a source itself (§11.1, §11.2); report §4.1: or the
            %% cycle compiling it first would meet
            Unread = fun(Error) ->
                         case source_cycle(User, Dependency, SourceRoot, DependencyRoots) of
                             none -> [Missing, ern_job:shown(Erc), ": ", Error,
                                      compile_advice(Reader, Dependency, DependencyRoots)];
                             Cycle -> module_cycle(Cycle)
                         end
                     end,
            case read_erc(Erc) of
                %% report §11.1: a .erc of another module is none of this
                %% one's, stale or not
                {ok, #{interface := #interface{namespace = Held}}} when Held =/= Dependency ->
                    ern_job:fail(held_another(Erc, Held, Dependency, held_advice(Reader)));
                {ok, #{interface := Interface} = Chunk} ->
                    case {gone(Chunk, Dir, SourceRoot),
                          Reader =:= shell orelse is_this_build(Chunk)} of
                        {false, true} ->
                            case changed(Chunk, Dir, SourceRoot, Reader) of
                                false -> {Dependency, Interface};
                                Source -> ern_job:fail(changed_since(Erc, Source, Dependency))
                            end;
                        {false, false} ->
                            ern_job:fail(Unread(compiled_by(maps:get(compiler, Chunk, none))));
                        {Source, _} ->
                            ern_job:fail([Missing, gone_since(Erc, Source)])
                    end;
                {error, Error} ->
                    ern_job:fail(Unread(Error))
            end
    end.

%% Report §11, §11.1: whether this build of `ern` wrote a compiled form, as
%% its chunk records the build; a build and `ern doc` refuse a dependency
%% another build wrote, as one whose interface they cannot read, since a
%% run would refuse it, and take none of the modules it records it uses.
is_this_build(Chunk) ->
    maps:get(compiler, Chunk, none) =:= compiler_build().

%% Report §11.9: the compiled form of a dependency, Namespace, as the job
%% Reader finds it, one outside its named package's build refused
%% (found_out_of_place/4): a build's and `ern doc`'s pass over such a one
%% that is stale (built_found/3), which a build has removed, and `ern doc`
%% takes it only where no root after it holds the module, to refuse it as
%% stale (§11.1); the shell's takes the first found (compiled_found/3).
found_by(Reader, Namespace, LoadPath, SourceRoot) ->
    Found = case Reader of
                {build, _} -> built_found(Namespace, LoadPath, SourceRoot);
                shell -> compiled_found(Namespace, LoadPath, SourceRoot)
            end,
    case Found of
        none ->
            none;
        {Root, File} ->
            case found_out_of_place(Root, File, Namespace, LoadPath) of
                none ->
                    Found;
                Refusal ->
                    case Reader =/= shell
                         andalso is_stale_module(File, Namespace, Root, SourceRoot) of
                        true -> Found;
                        false -> ern_job:fail(Refusal)
                    end
            end
    end.

%% The advice for a dependency's .erc that cannot be read, or that another
%% build wrote, which a build gives and the shell does not
%% (dependency_interface/6). Report §11.9: a module at a named package's
%% namespace is compiled by the build of the root package, and not alone,
%% by `ern install` where the root package is the installation's.
compile_advice(shell, _Dependency, _LoadPath) ->
    "";
compile_advice({build, _}, Dependency, #load_path{named = Named}) ->
    case package_at(ern_namespace:module_path(Dependency), Named) of
        none -> ["; compile ", ern_namespace:text(Dependency), " first"];
        #named_package{installation = true} -> "; ern install builds it";
        #named_package{} -> "; ern build builds it"
    end.

%% The advice for a dependency's .erc that holds another module, as the
%% job that reads it gives it (held_another/4).
held_advice({build, false}) -> source_root;
held_advice(_Reader) -> rebuild.

%% Report §11.1, §11.2: the refusal of a compiled module, Erc, whose source,
%% Source, has changed since it was compiled, and of one whose source is
%% gone, in one text in every job that refuses one.
-spec changed_since(file:filename(), file:filename(), [atom()]) -> string().
changed_since(Erc, Source, Namespace) ->
    lists:flatten([changed_cause(Erc, Source), "; compile ", ern_namespace:text(Namespace),
                   " again first"]).

%% The cause alone, which a shell given a file writes at its start with
%% advice of its own (ern_shell:changed_at_start/1).
-spec changed_cause(file:filename(), file:filename()) -> string().
changed_cause(Erc, Source) ->
    lists:flatten([ern_job:shown(Erc), " was compiled from ", ern_job:shown(Source),
                   ", which has changed since"]).

-spec gone_since(file:filename(), file:filename()) -> string().
gone_since(Erc, Source) ->
    lists:flatten([ern_job:shown(Erc), " was compiled from ", ern_job:shown(Source),
                   ", which is not there"]).

%% Report §11.1, §4.1: a module not compiled that User uses, Dependency,
%% whose source under the source root uses User again, itself or through
%% the sources between, is a cycle, which a build of one file reports as a
%% build of the directory does, and not as a module to compile first: the
%% modules of the cycle, or none. A source that cannot be read or parsed
%% uses nothing here; its build says why.
source_cycle(User, Dependency, SourceRoot, DependencyRoots) ->
    case cycle_through([Dependency], User, [], SourceRoot, DependencyRoots) of
        {cycle, Cycle} -> Cycle;
        {seen, _} -> none
    end.

cycle_through([Namespace | _] = Path, User, Seen, SourceRoot, DependencyRoots) ->
    Uses = source_uses(Namespace, SourceRoot, DependencyRoots),
    case lists:member(User, Uses) of
        true ->
            {cycle, [User | Path]};
        false ->
            lists:foldl(fun(Used, {seen, SeenAcc}) ->
                                case lists:member(Used, SeenAcc) orelse lists:member(Used, Path) of
                                    true -> {seen, SeenAcc};
                                    false -> cycle_through([Used | Path], User, [Used | SeenAcc],
                                                           SourceRoot, DependencyRoots)
                                end;
                           (_, Cycle) ->
                                Cycle
                        end, {seen, Seen}, Uses)
    end.

%% The modules the source of Namespace under the source root uses, none
%% where it has none there, it does not parse, or it is at a named
%% package's namespace, which has no source there (report §11.9).
source_uses(Namespace, SourceRoot, DependencyRoots) ->
    Path = ern_namespace:module_path(Namespace),
    File = filename:join(SourceRoot, Path ++ ".ern"),
    {Looked, _} = looked_in(Path, SourceRoot, DependencyRoots),
    case Looked =/= none andalso ern_job:is_source(File) of
        false ->
            [];
        true ->
            try parse_module(module_of(ern_job:absolute(File), SourceRoot), SourceRoot,
                             DependencyRoots) of
                #build_module{dependencies = Dependencies} -> Dependencies
            catch
                throw:_ -> []
            end
    end.

%% Report §11.1, §4.2: the first root of the load path that holds a
%% module's compiled form, with the form's path under it, or none. A module
%% whose source the source root holds is the source root's, compiled or not,
%% and its compiled form is the build root's, the load path's first, alone;
%% a job with no source root, `none`, finds it under any of them. Report
%% §11.9: a named package's module is its build's, and no other module is;
%% one found under another root first is refused by the job that takes it
%% (looked_in/3, found_out_of_place/4).
compiled_found(Namespace, LoadPath, GivenRoot) ->
    Path = ern_namespace:module_path(Namespace),
    {SourceRoot, Roots} = looked_in(Path, GivenRoot, LoadPath),
    Looked = case SourceRoot =/= none
                  andalso ern_job:is_source(filename:join(SourceRoot, Path ++ ".ern")) of
                 true -> build_root_of(LoadPath);
                 false -> Roots
             end,
    first_holding(Path ++ ".erc", Looked).

%% Report §11.9, §11.1: the compiled form a build or `ern doc` takes for
%% Namespace, as compiled_found/3 finds it, but each one found outside its
%% named package's build that holds the module and is stale is passed
%% over, which a build has removed (stale_removed/4); the first such where
%% no root after them holds the module, which `ern doc` refuses as stale. A
%% compiled module there that is not stale is refused by the job that
%% takes it (found_out_of_place/4), and so is one that holds another
%% module, its namespace tested before its staleness.
built_found(Namespace, LoadPath, SourceRoot) ->
    case stale_found(Namespace, LoadPath, SourceRoot) of
        {[First | _], none} -> First;
        {_, Found} -> Found
    end.

%% The stale compiled modules of Namespace found outside its named
%% package's build, each with its root, in the load path's order, before
%% the compiled form found after them, or none.
stale_found(Namespace, #load_path{roots = Roots} = LoadPath, SourceRoot) ->
    case compiled_found(Namespace, LoadPath, SourceRoot) of
        {Root, File} = Found ->
            case found_out_of_place(Root, File, Namespace, LoadPath) =/= none
                andalso is_stale_module(File, Namespace, Root, SourceRoot) of
                true ->
                    Further = LoadPath#load_path{roots = lists:delete(Root, Roots)},
                    {Stale, After} = stale_found(Namespace, Further, SourceRoot),
                    {[Found | Stale], After};
                false ->
                    {[], Found}
            end;
        none ->
            {[], none}
    end.

%% Whether File, under the root Root, is a compiled module of Namespace
%% that is stale (gone/3).
is_stale_module(File, Namespace, Root, SourceRoot) ->
    case read_erc(File) of
        {ok, #{interface := #interface{namespace = Namespace}} = Chunk} ->
            gone(Chunk, Root, SourceRoot) =/= false;
        _ ->
            false
    end.

%% The build root, the load path's first root, where it provides a module
%% that is no named package's: none where it is a named package's build.
build_root_of(#load_path{roots = [BuildRoot | _], named = Named}) ->
    [BuildRoot || not is_build(BuildRoot, Named)];
build_root_of(#load_path{roots = []}) ->
    [].

%% The first root of Roots that holds a file at the path Relative, with the
%% file's path under it; none.
first_holding(Relative, Roots) ->
    case [{Dir, Candidate} || Dir <- Roots, Candidate <- [filename:join(Dir, Relative)],
                              filelib:is_regular(Candidate)] of
        [First | _] -> First;
        [] -> none
    end.

%% Report §11.1, §4.1: the modules a module outside the build uses, as its
%% compiled form records them, the form found as dependency_interface/6
%% finds it; none for a module whose form no root holds, does not read,
%% holds another module, was written by another build of `ern`
%% (is_this_build/1), is stale or stands outside its named package's build
%% (report §11.9), which is no module, and which the build refuses where a
%% module of its own uses it. A build's order reads each such module here,
%% first and once, so Say says it here (report §11.1, --verbose), and says
%% none it refuses.
recorded_uses(Namespace, DependencyRoots, SourceRoot, Say) ->
    case built_found(Namespace, DependencyRoots, SourceRoot) of
        {Dir, Erc} ->
            case found_out_of_place(Dir, Erc, Namespace, DependencyRoots) =:= none
                andalso read_erc(Erc) of
                {ok, #{interface := #interface{namespace = Namespace},
                       deps := DependencyHashes} = Chunk} ->
                    case is_this_build(Chunk) andalso gone(Chunk, Dir, SourceRoot) =:= false of
                        true ->
                            Say(["read ", ern_namespace:text(Namespace), " from ",
                                 ern_job:shown(Erc)]),
                            [Dependency || {Dependency, _} <- DependencyHashes];
                        false ->
                            []
                    end;
                _ ->
                    []
            end;
        none ->
            []
    end.

%% Report §11.1: a .erc under the root Dir is stale when the source it
%% records, from Dir, lies under the source root and is not there; the
%% source is returned, and false for a .erc that is not.
gone(#{source_path := Recorded}, Dir, SourceRoot) ->
    Source = ern_job:absolute(filename:join(Dir, unicode:characters_to_list(Recorded))),
    case ern_job:relative(Source, SourceRoot) =/= outside andalso not ern_job:is_source(Source) of
        true -> Source;
        false -> false
    end;
gone(_, _, _) ->
    false.

%% Report §11.1: the source a build's dependency's .erc under the root Dir
%% was compiled from, where it lies under the source root and has changed
%% since, as the .erc's hash of it tells; false for any other, and for a
%% .erc another job reads (dependency_interface/6).
changed(#{source_path := Recorded, source_hash := Hash}, Dir, SourceRoot, {build, _}) ->
    Source = ern_job:absolute(filename:join(Dir, unicode:characters_to_list(Recorded))),
    case ern_job:relative(Source, SourceRoot) =/= outside andalso ern_job:source_read(Source) of
        {ok, Bytes} ->
            case crypto:hash(sha256, Bytes) of
                Hash -> false;
                _ -> Source
            end;
        _ ->
            false
    end;
changed(_, _, _, _) ->
    false.

%% Report §11.1, §11.2, §11.9: the load path past the roots a job puts
%% first: the directories the options add, in the order the options are
%% given, a `--load-path`'s and the `ebin` of each application under a
%% `--libs-dir`; after them the root package's own `ebin`, where the job
%% runs code (§11.9), which the options carry as `{root_ebin, Dir}`, and
%% the directories of the named packages of the root package the job read,
%% `{named_package, Package}`, each that an option adds too standing at the
%% option's place alone; and last the build of each library of the
%% toolchain's own (Appendix G), so that a program names none of them. A
%% named package's build provides its package's namespaces alone,
%% whichever place it stands at.
%%
%% The roots that a `--load-path` puts there and that no `--libs-dir`, the
%% root package's `ebin`, a named package or a library puts there too are
%% kept apart, since a refusal names leaving that option out
%% (found_out_of_place/4).
%%
%% An application that an option and a named package both hold is refused
%% (one_holder/3).
%%
%% Where the root package the job read is a project's, the options carry
%% `{versions_installed, Function}`, kept, since a refusal of a module found
%% nowhere says what the installation's package holds that the project does
%% not name (installed_ending/2).
-spec load_path([term()]) -> load_path().
load_path(Options) ->
    Added = [{Key, Dir} || {Key, _} = Option <- Options, Dir <- added(Option)],
    AddedRoots = [Dir || {_, Dir} <- Added],
    Named = [Package || {named_package, Package} <- Options],
    RootEbin = proplists:get_value(root_ebin, Options, none),
    one_holder(Added, Named, RootEbin),
    Packaged = [RootEbin || RootEbin =/= none]
        ++ [Root || #named_package{roots = PackageRoots} <- Named, Root <- PackageRoots],
    Libraries = ern_tree:libraries(),
    Roots = AddedRoots ++ [Root || Root <- Packaged, not lists:member(Root, AddedRoots)]
        ++ Libraries,
    Others = [Dir || {libs_dir, Dir} <- Added] ++ Packaged ++ Libraries,
    #load_path{roots = Roots, named = Named,
               given_alone = [Dir || {load_path, Dir} <- Added, not lists:member(Dir, Others)],
               root_ebin = RootEbin,
               versions_installed = proplists:get_value(versions_installed, Options, none)}.

%% Report §11.9: an application that an option's directory, one of Added,
%% and a named package both hold is refused, where the host would load the
%% option's and say nothing: the first of them by the options' order, which
%% is Added's. A named package holds the application of its name where the
%% job put its `ebin` on the load path, which `ern build` and `ern doc` do
%% not. The package's own `ebin` that an option names too is one directory
%% of the load path, and the root package's own, RootEbin, holds no
%% application that a named package holds (gives_up_application/1).
one_holder(Added, Named, RootEbin) ->
    case [{Option, Name, PackageEbin}
          || {_, Ebin} = Option <- Added, filename:basename(Ebin) =:= "ebin", Ebin =/= RootEbin,
             #named_package{name = Name, roots = Roots} <- Named, Name =:= host_application(Ebin),
             PackageEbin <- Roots, filename:basename(PackageEbin) =:= "ebin",
             PackageEbin =/= Ebin] of
        [] ->
            ok;
        [{Option, Name, PackageEbin} | _] ->
            ern_job:fail([option_directory(Option), " and the named package ",
                          ern_job:shown(filename:dirname(PackageEbin)),
                          " both hold the application ", Name, ", and the host loads one"])
    end.

%% Report §11.9, §11.5: the directory of an application as the refusal
%% names it with the option that adds it.
option_directory({libs_dir, Ebin}) ->
    [ern_job:shown(filename:dirname(Ebin)), ", under --libs-dir,"];
option_directory({load_path, Ebin}) ->
    [ern_job:shown(Ebin), ", which --load-path names,"].

%% The load path of the directories Roots, in their order, which names no
%% package.
-spec load_path_of([file:filename()]) -> load_path().
load_path_of(Roots) ->
    #load_path{roots = Roots}.

%% Appendix E.28, report §11.2: the load path of the run in progress, put
%% as the job's program is loaded (ern_cli), where Code.load finds the
%% modules a module it loads uses.
-spec set_load_path(load_path()) -> ok.
set_load_path(LoadPath) ->
    persistent_term:put({?MODULE, load_path}, LoadPath).

%% Appendix E.28, report §11.2, §11.9: the load path of the run in
%% progress, its roots in order, the standard library aside, which every
%% run holds, and its named packages; none where no run of `ern` gave one,
%% as in a test that runs a program itself.
-spec load_path() -> load_path().
load_path() ->
    persistent_term:get({?MODULE, load_path}, load_path_of([])).

%% Report §11.1, §11.2: the load path with the root Root first, a build's
%% build root or a loaded module's root; a named package's build provides
%% no other namespace there either (§11.9, looked_in/3). A `--load-path`
%% that gives Root too no longer puts it there alone (found_out_of_place/4).
%% Root is one of the job's own, whose modules no refusal of a module that
%% hides a library's names (dependents/4).
-spec with_root(file:filename(), load_path()) -> load_path().
with_root(Root, #load_path{roots = Roots, given_alone = Alone, own = Own} = LoadPath) ->
    Absolute = ern_job:absolute(Root),
    LoadPath#load_path{roots = [Root | Roots],
                       given_alone = [Dir || Dir <- Alone, Dir =/= Absolute],
                       own = [Absolute | Own]}.

%% Report §11.2: the load path's directories in order.
-spec directories(load_path()) -> [file:filename()].
directories(#load_path{roots = Roots}) ->
    Roots.

%% Report §11.2, §11.9: whether a root of the load path gives up the
%% application of its name: one not named `ebin` to any `ebin` of the load
%% path, and the root package's own `ebin` to a named package's. The host is
%% given such a root in a form that names no application
%% (ern_code:without_application/1), and only there, since code:which/1
%% then answers a path that holds a `.`, from which a module that goes two
%% directories up to find its `priv` lands one too deep. The applications
%% the `ebin` roots hold are gathered once for the load path, so that its
%% roots are asked in time that grows with their count.
-spec gives_up_application(load_path()) -> fun((file:filename()) -> boolean()).
gives_up_application(#load_path{roots = Roots, root_ebin = RootEbin, named = Named}) ->
    Held = ebin_applications(Roots),
    NamedHeld = ebin_applications([Other || #named_package{roots = NamedRoots} <- Named,
                                            Other <- NamedRoots]),
    fun(Root) when Root =:= RootEbin ->
            sets:is_element(host_application(Root), NamedHeld);
       (Root) ->
            filename:basename(Root) =/= "ebin"
                andalso sets:is_element(host_application(Root), Held)
    end.

%% The applications Roots named `ebin` have.
ebin_applications(Roots) ->
    sets:from_list([host_application(Ebin) || Ebin <- Roots, filename:basename(Ebin) =:= "ebin"],
                   [{version, 2}]).

%% The application the host names by a directory of its code path.
host_application(Dir) ->
    application_name(case filename:basename(Dir) of
                         "ebin" -> filename:basename(filename:dirname(Dir));
                         Name -> Name
                     end).

%% Report §11.1, §11.2, §11.9, §4.2: where the module at the path Path,
%% `epx/window`, is looked for: the source root SourceRoot, or none, and the
%% roots of the load path in their order; a named package's module with no
%% source root, under every other root of the load path in its order and
%% then under that package's build, so that a compiled module found
%% elsewhere is found first, which the job refuses (found_out_of_place/4),
%% and any other module under the source root and the roots that are no
%% named package's build, wherever the build stands. Of each name this
%% asks whether its first segment is a named package's, and of each root
%% whether it is a named package's build, and neither question reads a
%% file; a load path that names no package asks neither.
-spec looked_in(string(), file:filename() | none, load_path()) ->
          {file:filename() | none, [file:filename()]}.
looked_in(_Path, SourceRoot, #load_path{roots = Roots, named = []}) ->
    {SourceRoot, Roots};
looked_in(Path, SourceRoot, #load_path{roots = Roots, named = Named}) ->
    case package_at(Path, Named) of
        none -> {SourceRoot, [Root || Root <- Roots, not is_build(Root, Named)]};
        #named_package{build = Build} -> {none, [Root || Root <- Roots, Root =/= Build] ++ [Build]}
    end.

%% Whether the root Root is a named package's build.
is_build(Root, Named) ->
    lists:keymember(Root, #named_package.build, Named).

%% Report §8.7, §11.9: each compiled module of the load path with its
%% root, in the load path's order, under the root that provides it: a
%% named package's build its package's namespaces alone, and any other root
%% every namespace but the named packages'; and a module at a named
%% package's namespace under any root, which a node's start finds as a
%% lookup does (looked_in/3) and refuses where it stands outside the
%% package's build (found_out_of_place/4). A node's start reads them so.
-spec compiled_on(load_path()) -> [{file:filename(), file:filename()}].
compiled_on(#load_path{roots = Roots, named = Named}) ->
    [{Root, File} || Root <- Roots, File <- ern_job:compiled_under(Root),
                     is_provided(Root, File, Named)].

is_provided(_Root, _File, []) ->
    true;
is_provided(Root, File, Named) ->
    package_at(filename:rootname(ern_job:relative(File, Root)), Named) =/= none
        orelse not is_build(Root, Named).

added({load_path, Dir}) -> [ern_job:absolute(Dir)];
added({libs_dir, Dir}) -> application_ebins(Dir);
added(_) -> [].

%% Report §11.2: each directory under Dir that holds `ebin` is an
%% application's, its `ebin` taken in the order of the directories' names;
%% two of one application's name are refused, where the host would take
%% the highest version (code_server's choose/3) and say nothing, and so is
%% a Dir under which none holds `ebin`, which would add nothing.
application_ebins(Dir) ->
    Names = case file:list_dir_all(Dir) of
                {ok, Found} -> lists:sort(Found);
                {error, Error} -> ern_job:refused(Dir, Error)
            end,
    Applications = [Name || Name <- Names, filelib:is_dir(filename:join([Dir, Name, "ebin"]))],
    Applications =/= [] orelse no_application(Dir),
    %% report §11: a name the host could not decode is refused, as a
    %% module's is (ern_job:sources/1)
    case [Name || Name <- Applications, is_binary(Name)] of
        [] -> ok;
        [Undecoded | _] ->
            ern_job:fail("a name that is not UTF-8: "
                         ++ ern_job:bytes_text(filename:join(Dir, Undecoded)))
    end,
    one_of_each_name(Dir, Applications),
    [ern_job:absolute(filename:join([Dir, Application, "ebin"])) || Application <- Applications].

%% Report §11.2: a `--libs-dir` under which no directory holds `ebin` is
%% refused, and where it holds `ebin` itself, an application's own
%% directory, with what to write after it, the directory above it written
%% as §11.7 writes a path into a command; the root has none above it.
-spec no_application(file:filename()) -> no_return().
no_application(Dir) ->
    Absolute = ern_job:absolute(Dir),
    Parent = filename:dirname(Absolute),
    Advice = case filelib:is_dir(filename:join(Dir, "ebin")) andalso Parent =/= Absolute of
                 true ->
                     ern_job:command_clause("; --libs-dir takes the directory that holds the"
                                            " application: --libs-dir ", ern_job:shown(Parent),
                                            "");
                 false ->
                     ""
             end,
    ern_job:fail(["no directory under ", Dir, " holds ebin, which --libs-dir names", Advice]).

%% Report §11.2: two directories of one application's name are refused,
%% naming every directory of that name, in the order of their names.
one_of_each_name(Dir, Applications) ->
    Add = fun(Application, Acc) ->
                  maps:update_with(application_name(Application),
                                   fun(Directories) -> [Application | Directories] end,
                                   [Application], Acc)
          end,
    ByName = lists:foldl(Add, #{}, Applications),
    case lists:sort([{Name, lists:sort(Directories)}
                     || Name := Directories <- ByName, length(Directories) > 1]) of
        [] ->
            ok;
        [{Name, Directories} | _] ->
            ern_job:fail([Dir, " holds more than one directory of the application ", Name, ", ",
                          lists:join(", ", lists:droplast(Directories)), " and ",
                          lists:last(Directories), ", which --libs-dir names"])
    end.

%% Report §11.2: an application's name, from its directory's, up to its
%% first `-`, as the host names it (code_server's discard_after_hyphen/1):
%% `foo-1.0` and `foo-bar` both hold `foo`.
application_name(Directory) ->
    hd(string:split(Directory, "-")).

%% Report §11.1: whether a .erc is current, and its interface where it is:
%% current when the source and its path from the build root, the namespace
%% each qualifier of the source resolves to (§4.2), and the build of the
%% compiler, which Against holds with the standard library's hash, are
%% those the .erc was built from, it was compiled against the dependencies'
%% interfaces and the standard library as they are, and the host will
%% load its code as the module's unit (§11). One whose records are not of
%% their kinds does not read (interface_chunk/1), and is not current.
current(Namespace, Erc, {SourceHash, SourcePath, Resolved}, DependencyHashes,
        #{stdlib := StdlibHash, compiler := CompilerBuild}, DependencyInterfaces) ->
    case ern_job:regular_bytes(Erc) of
        {ok, Beam} ->
            case interface_chunk(Beam) of
                {ok, #{interface := Interface, source_hash := SourceHash,
                       source_path := SourcePath, resolved := Resolved,
                       compiler := CompilerBuild} = Chunk} ->
                    case is_compiled_against(Chunk, DependencyHashes, DependencyInterfaces,
                                             StdlibHash)
                        andalso ern_chunk:is_loadable(ern_namespace:erlang_module(Namespace),
                                                      Beam) of
                        true -> {true, Interface};
                        false -> false
                    end;
                _ -> false
            end;
        {error, _} -> false
    end.

%% Report §11.1, §11.2: whether a compiled module, as its interface chunk
%% records it, was compiled against these interfaces of the modules it
%% uses, whose hashes DependencyHashes holds in order, and against this
%% standard library. Beside the hashes of the interfaces, the hash of each
%% other module's definition its forms reference is compared with the hash
%% that module's interface now holds, so that a change confined to a
%% dependency's bodies counts for a dependent whose forms name what
%% changed, and for no other.
-spec is_compiled_against(ern_interface:chunk(), [{[atom()], binary()}], [#interface{}],
                          binary() | none) -> boolean().
is_compiled_against(#{deps := RecordedHashes, references := References, stdlib := StdlibHash},
                    DependencyHashes, DependencyInterfaces, StdlibHash) ->
    Identities = lists:foldl(fun(Interface, Acc) ->
                                     maps:merge(Acc, ern_interface:identities(Interface))
                             end, #{}, DependencyInterfaces),
    lists:sort(RecordedHashes) =:= DependencyHashes
        andalso lists:all(fun({QualifiedName, Hash}) ->
                              maps:get(QualifiedName, Identities, undefined) =:= Hash
                          end, References);
is_compiled_against(_, _, _, _) ->
    false.

%% Report §11.1: the modules whose code shapes a .erc: those that compile,
%% and every module of the toolchain they call, which a test holds them to.
-spec compiler_modules() -> [module()].
compiler_modules() ->
    [ern_ast, ern_bitspec, ern_bound, ern_canonical, ern_char, ern_chunk, ern_compile,
     ern_descriptor, ern_diagnostic, ern_docs, ern_emitter, ern_exhaust, ern_format,
     ern_interface, ern_job, ern_lexer, ern_literal, ern_namespace, ern_parser, ern_prelude,
     ern_pretty, ern_resolve, ern_scope, ern_tree, ern_typecheck, ern_types, ern_build].

%% Report §11.1, §11.2: the build of ern, its version and a hash of the
%% modules that compile, so that a compiler changed under one version is
%% another; a .erc records the one that wrote it, which the build and the
%% shell's `:load` compare, and which `ern run`, `ern test` and Code.load
%% refuse where it is another (ern_cli, ern_code_load).
%%
%% It is found once, at the job's start (ern_cli:start/0), and kept for
%% the host's life, since no job replaces the compiler's files while a host
%% runs, and their digest, some milliseconds, would cost a Code.load more
%% than the load does (E.28); a persistent term is set at a launch and
%% never lazily, so that what a session counts of them holds.
-spec compiler_build() -> binary().
compiler_build() ->
    case persistent_term:get({?MODULE, compiler_build}, none) of
        none ->
            Hash = erlang:md5(term_to_binary([code_md5(ErlangModule)
                                              || ErlangModule <- compiler_modules()])),
            Build = <<(list_to_binary(?VERSION))/binary, $+,
                      (binary:encode_hex(Hash, lowercase))/binary>>,
            persistent_term:put({?MODULE, compiler_build}, Build),
            Build;
        Build ->
            Build
    end.

%% Report §11.2: the cause of a refusal of a compiled form another build of
%% `ern` wrote, naming the build it records, Recorded, in every job that
%% refuses one: its version and this build's where the two differ,
%% `compiled by ern 0.14.0, and this is ern 0.14.1`, its version alone
%% where they agree, the code having changed, and neither where it records
%% none of the form compiler_build/0 writes, or one whose version is not
%% three numbers (build_version/1). Both versions are the ones the builds
%% record, which the build compares.
compiled_by(Recorded) ->
    Running = build_version(compiler_build()),
    case build_version(Recorded) of
        none -> "compiled by another build of ern";
        Running -> "compiled by another build of ern " ++ Running;
        Version -> "compiled by ern " ++ Version ++ ", and this is ern " ++ Running
    end.

%% Report §11.2: the refusal of a compiled form another build of `ern`
%% wrote, the file named as Named, naming the build it records, Recorded
%% (compiled_by/1), and what mends it, in every job that refuses one and in
%% the shell's `:load`, in the same words.
-spec another_build(file:filename(), term()) -> string().
another_build(Named, Recorded) ->
    Named ++ ": " ++ compiled_by(Recorded) ++ "; ern build compiles it again".

%% Report §11.1, §11.2: the version of a build of `ern`, what stands before
%% the last `+` of its text, the digest of its code after it; none where
%% the text holds no `+`, or what stands before it is not three numbers as
%% a version is written (is_version/1), so that a refusal names no text a
%% form was crafted to hold.
build_version(Build) when is_binary(Build) ->
    case binary:matches(Build, <<"+">>) of
        [] ->
            none;
        Pluses ->
            Version = binary:part(Build, 0, element(1, lists:last(Pluses))),
            case is_version(Version) of
                true -> binary_to_list(Version);
                false -> none
            end
    end;
build_version(_) ->
    none.

%% Report §11.9, §11.7: a version, a package's and a release's: three
%% numbers joined by `.`, none written with a leading zero. The one test,
%% which the root package's reader, `ern install` and the build's record of
%% its own version (build_version/1) hold a version to.
-spec is_version(binary()) -> boolean().
is_version(Text) ->
    case binary:split(Text, <<".">>, [global]) of
        [_, _, _] = Numbers -> lists:all(fun is_numeral/1, Numbers);
        _ -> false
    end.

is_numeral(<<"0">>) -> true;
is_numeral(<<First, Rest/binary>>) when First >= $1, First =< $9 ->
    lists:all(fun(Digit) -> Digit >= $0 andalso Digit =< $9 end, binary_to_list(Rest));
is_numeral(_) -> false.

%% A module's code as the host digests it: as loaded, which is the code
%% that compiles, where the host has loaded the module; else as its file
%% holds it, which is what the host will load, so that a build that finds
%% every module current loads none of the compiler's code it does not run.
%% A file replaced between the digest and the load leaves the older code's
%% digest recorded, and a build in the next host compiles the module again.
code_md5(ErlangModule) ->
    case erlang:module_loaded(ErlangModule) of
        true ->
            ErlangModule:module_info(md5);
        false ->
            {ok, {ErlangModule, Md5}} = beam_lib:md5(code:which(ErlangModule)),
            Md5
    end.

read_erc(Erc) ->
    case ern_job:regular_bytes(Erc) of
        {ok, Bytes} ->
            case interface_chunk(Bytes) of
                {error, Error} -> {error, unread_cause(Bytes, Error)};
                Read -> Read
            end;
        {error, Error} ->
            {error, ern_job:reason(Error)}
    end.

%% Report §11, §11.2: the interface chunk of a compiled form as every job
%% reads it, the build, `ern doc`, a run, a test and the shell's `:load`
%% (ern_cli, ern_shell): one whose records are not of the kinds a build
%% writes does not read, as one of another format does not, since it is
%% another build's, and a job takes it as it takes such a form.
-spec interface_chunk(binary()) -> {ok, ern_interface:chunk()} | {error, string()}.
interface_chunk(Beam) ->
    case ern_interface:read(Beam) of
        {ok, Chunk} = Read ->
            case is_of_kind(Chunk) of
                true -> Read;
                false -> {error, "compiled by another build of ern"}
            end;
        {error, _} = Unread ->
            Unread
    end.

%% Report §11: whether what a compiled form records, which a job reads, is
%% of the kinds a build of `ern` writes: its module's namespace, segments;
%% its source's path, a text; that source's hash, bytes; the modules it
%% uses, each a namespace and a hash; and the definitions of theirs its
%% forms reference, each a qualified name and a hash. One whose records
%% are not is a form no job can read, another build's, since a .erc may
%% come from anywhere.
is_of_kind(#{interface := #interface{namespace = Namespace}} = Chunk) ->
    is_segments(Namespace)
        andalso is_text(maps:get(source_path, Chunk, <<>>))
        andalso is_binary(maps:get(source_hash, Chunk, <<>>))
        andalso is_named_hashes(maps:get(deps, Chunk, []))
        andalso is_named_hashes(maps:get(references, Chunk, [])).

is_segments([Segment | Rest]) -> is_atom(Segment) andalso is_segments(Rest);
is_segments(Rest) -> Rest =:= [].

is_text(Text) ->
    is_binary(Text) andalso is_list(unicode:characters_to_list(Text)).

%% A list of pairs, each a name in segments and a hash.
is_named_hashes([{Name, Hash} | Rest]) ->
    is_segments(Name) andalso is_binary(Hash) andalso is_named_hashes(Rest);
is_named_hashes(Rest) ->
    Rest =:= [].

%% Report §11.2: why a compiled form's interface chunk does not read, a
%% chunk of another format or of another shape naming the build it records
%% (compiled_by/1), and a file without one in the reader's Error.
unread_cause(Bytes, Error) ->
    case ern_interface:recorded_build(Bytes) of
        {ok, Recorded} -> compiled_by(Recorded);
        error -> Error
    end.

%% Report §11.1: remove every stale .erc under the mirror of the compiled
%% subtree, each said by Say, with the flag or without, and each directory
%% of the subtree the removals leave empty.
sweep(Dir, SourceRoot, BuildRoot, Say) ->
    Mirror = ern_job:absolute(filename:join(BuildRoot, ern_job:relative(Dir, SourceRoot))),
    lists:foreach(fun(Erc) ->
                      ok = ern_job:delete(Erc),
                      Say(["removed ", ern_job:shown(Erc)]),
                      remove_emptied(filename:dirname(Erc), Mirror, BuildRoot)
                  end, [Erc || Erc <- outputs(Mirror, ".erc"),
                               is_stale(Erc, BuildRoot, SourceRoot)]).

%% A .erc that does not read as this compiler's records nothing, and is
%% kept, one whose records are not of their kind among them (read_erc/1).
is_stale(Erc, BuildRoot, SourceRoot) ->
    case read_erc(Erc) of
        {ok, Chunk} -> gone(Chunk, BuildRoot, SourceRoot) =/= false;
        {error, _} -> false
    end.

%% Report §11.1: every file of an extension under a directory, passing over
%% each name that begins with a dot, as ern_job:sources/1 does, each symbolic link,
%% and a `lib` beside a `package.conf` (§11.9).
outputs(Dir, Extension) ->
    %% a name the host gives as its bytes is not UTF-8, and so no module's
    %% output, which is passed over as ern_job:sources/1 passes over a source
    case file:list_dir_all(Dir) of
        {ok, Names} ->
            lists:append([case file:read_link_info(Path) of
                              {ok, #file_info{type = directory}} -> outputs(Path, Extension);
                              {ok, #file_info{type = regular}} ->
                                  [Path || filename:extension(Name) =:= Extension];
                              _ -> []
                          end || Name <- lists:sort(Names), is_list(Name), hd(Name) =/= $.,
                                 not ern_job:is_packages(Name, Names),
                                 Path <- [filename:join(Dir, Name)]]);
        {error, _} -> []
    end.

%% Report §11.4: remove every document `ern doc` wrote in the mirror of the
%% documented subtree, Dir, under DocRoot whose module is not among Kept,
%% with --man or without, each said by Say, with --verbose or without, and
%% each directory the removals leave empty. A doc root holds the documents
%% of one source root, so a document of another's module goes too. A
%% document names its module in its title and stands at the module's place;
%% a file that does not is no document of `ern doc`'s, and is kept.
%%
%% No manual page is removed: `man3` is a directory many writers share, the
%% standard library's pages and another project's among them, and a page
%% records its source from the directory the run stood in, which tells no
%% project's page from another's (the log's No Run Removes a Page).
-spec sweep_documents(file:filename(), file:filename(), file:filename(), [[atom()]],
                      fun((iodata()) -> ok)) -> ok.
sweep_documents(Dir, SourceRoot, DocRoot, Kept, Say) ->
    Mirror = ern_job:absolute(filename:join(DocRoot, ern_job:relative(Dir, SourceRoot))),
    Names = [[atom_to_list(Segment) || Segment <- Namespace] || Namespace <- Kept],
    lists:foreach(fun(Document) ->
                      ok = ern_job:delete(Document),
                      Say(["removed ", ern_job:shown(Document)]),
                      remove_emptied(filename:dirname(Document), Mirror, DocRoot)
                  end, [Document || Document <- outputs(Mirror, ".md"),
                                    {ok, Segments} <- [document_of(Document, DocRoot)],
                                    not lists:member(Segments, Names)]).

%% The segments of the module a document documents, by its title, where
%% the document stands at that module's place in the mirror of the source,
%% `net/http.md`. A title is no module's name until the place agrees, so it
%% is read as text.
document_of(Document, DocRoot) ->
    Title = case binary:split(ern_job:read(Document), <<"\n">>, [global]) of
                [<<"# Ernest module ", NamespaceText/binary>> | _] -> title(NamespaceText);
                _ -> none
            end,
    case Title of
        none -> none;
        _ ->
            Segments = string:split(Title, ".", all),
            case ern_job:relative(Document, DocRoot) =:= ern_namespace:path(Segments) ++ ".md" of
                true -> {ok, Segments};
                false -> none
            end
    end.

title(Text) ->
    case unicode:characters_to_list(Text) of
        Title when is_list(Title) -> Title;
        _ -> none
    end.

%% A directory the sweep emptied, and each above it that it empties in turn,
%% up to the top of the swept subtree and never the root, Root; del_dir
%% removes a directory only when it is empty.
remove_emptied(Dir, Mirror, Root) ->
    case Dir =/= Root andalso ern_job:relative(Dir, Mirror) =/= outside andalso file:del_dir(Dir) of
        ok -> remove_emptied(filename:dirname(Dir), Mirror, Root);
        _ -> ok
    end.

%% Report §11.2: a source of the shell's load compiled in memory, as `ern
%% build` would compile it but writing nothing, since `:load` and
%% `:reload` write nothing: Module as the load found it
%% (source_module/4), with the modules it uses and the bytes it was read
%% as, which are parsed again and compiled, and whose digest its compiled
%% form records, the file not read again.
%%
%% SourceRoot is the source root and LoadPath the load path, the roots a
%% dependency outside the source root is found under by its namespace, in
%% order (§11.1). A dependency the
%% session has loaded is compiled against as Interfaces holds it, since it
%% has no `.erc` or one older than it. Units names the unit of each
%% namespace whose unit is not its module's Erlang name, the module's own
%% among them, where a reload brought a version as a unit of its own
%% (§11.2). Its spawn sites name its declarations under SiteNamespace, a
%% reload's version's, `Counter$2` (§11.2), or under the module's own
%% namespace where it is `own`. A refusal is a sentence, and diagnostics
%% come with the file they are in.
-spec compile_source(#build_module{}, file:filename(), load_path(),
                     #{[atom()] => #interface{}}, #{[atom()] => atom()}, own | [atom()]) ->
          {ok, [atom()], binary(), binary()} | {refused, string()}
          | {error, file:filename(), [ern_diagnostic:diagnostic()]}.
compile_source(#build_module{namespace = Namespace, file = File, relative = Relative,
                             dependencies = Dependencies, source = Bytes} = Module,
               SourceRoot, LoadPath, Interfaces, Units, SiteNamespace) ->
    try
        %% report §11.1: the module parsed again, from the bytes its hash
        %% is of, and resolved anew, as a build's turn parses it
        #build_module{resolved = Resolved} = Parsed =
            resolved_source(Module, ern_parser:parse_string(Bytes), SourceRoot, LoadPath),
        DependencyInterfaces = dependency_interfaces(Namespace, Dependencies, Interfaces,
                                                     LoadPath, SourceRoot, shell),
        DependencyHashes =
            lists:sort([{Dependency, ern_interface:hash(DependencyInterface)}
                        || {Dependency, DependencyInterface} <- DependencyInterfaces]),
        Hash = crypto:hash(sha256, Bytes),
        UsedInterfaces = [DependencyInterface || {_, DependencyInterface} <- DependencyInterfaces],
        case checked(Parsed, UsedInterfaces, SourceRoot, LoadPath) of
            {ok, Typed, Interface, Env} ->
                %% the dependencies are recorded as `ern build` records them, so
                %% the shell loads them before the module, and the namespace
                %% each qualifier resolved to, by which a reload finds it
                %% changed (report §11.2, §11.1)
                Build = #{source_hash => Hash, deps => DependencyHashes, resolved => Resolved,
                          source => list_to_binary(filename:basename(Relative)), units => Units},
                Sites = case SiteNamespace of
                            own -> #{};
                            _ -> #{site_namespace => SiteNamespace}
                        end,
                {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env,
                                                   maps:merge(Build, Sites)),
                {ok, Namespace, Beam, Hash};
            {error, Diagnostics} ->
                {error, File, Diagnostics}
        end
    catch
        throw:{cli_error, Message} -> {refused, Message};
        %% a source that does not lex or parse is refused as one that does
        %% not check is, its diagnostics given back and not raised
        throw:{errors, FailedFile, ParseDiagnostics} -> {error, FailedFile, ParseDiagnostics}
    end.

%%
%% Paths
%%

%% The path from the directory Base to Path, a `..` for each segment of Base
%% the two do not share, as the ErnI chunk records it.
path_from(Base, Path) ->
    unicode:characters_to_binary(unshared(filename:split(ern_job:absolute(Base)),
                                          filename:split(ern_job:absolute(Path)))).

unshared([Segment | Base], [Segment | Path]) -> unshared(Base, Path);
unshared(Base, Path) -> filename:join([".." || _ <- Base] ++ Path).
