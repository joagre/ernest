%% Appendix E.28, report §11.2: Code.load, a compiled module and the modules
%% it uses loaded by a program after its node started, as `ern run` loads a
%% program's (ern_cli:program/4) and the shell's `:load` a compiled module
%% (ern_shell), with their refusals, and its top-level bindings evaluated in
%% an evaluator of the runtime's own while the caller waits.
%%
%% The module at the path names its root, the directory its namespace
%% descends from (§11.2), and each module it uses is found by its namespace
%% under that root and then on the run's load path (ern_build:load_path/0),
%% a named package's namespace under that package's build alone (§11.9),
%% each verified against its hashes (ern_canonical:is_verified/1) and
%% checked against the build of `ern` that wrote it, the interfaces it was
%% compiled against and the standard library the node holds, and a module
%% of a cycle among them refused (§4.1), and one that hides a library's
%% module another library depends on (§11.1).
%%
%% Each module becomes a unit of the node's (§11.2): the node's own where
%% the node holds that very code under its Erlang name and each module it
%% uses is its own too; else a unit of its Erlang name, loaded from its
%% file, where the host holds no code of the name and each module it uses
%% is under its own Erlang name; and else a unit made from its forms by the
%% back end (ern_compile:from_compiled/7), of its Erlang name where the
%% host holds none and of a name of its own otherwise, `ern@counter$2`,
%% linked to the units of the modules it uses, as the shell's load makes
%% one beside another of its name (ern_code:placement/4).
%%
%% The units are loaded by the host's atomic load, one batch, and enter the
%% code table, so that a spawn finds their definitions and an exchange
%% ships them (§8.7); a unit, once loaded, is held for the node's life
%% (§11.2).
%%
%% The bindings of the units without values, the units the node held and
%% had not evaluated among them, are evaluated in §8.5's order, each in a
%% body of mailbox type `Never` (§4.6), in an evaluator, a process of the
%% runtime's own that heads a spawn chain of its own and ends with them, or
%% lives on where it owns what a binding opened, while the caller waits
%% (ern_rt:evaluate_load/2), as the shell's load evaluates. One that
%% faults ends the evaluation and the evaluator: every process the
%% evaluation started is killed and the values its evaluation stored go, as
%% a refused load of the shell's is undone (ern_rt:withdraw_load/2), and the
%% load answers the fault as §8.5 reports it. The units the load brought
%% stay loaded, out of reach, since a process running before the load may
%% hold a function of one (§11.2); loaded again, unchanged, the module makes
%% no unit.
-module(ern_code_load).

-export([load/1]).

-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").

%% A module of the load as its compiled form gives it: its namespace, the
%% file it was read from, its bytes, its interface chunk (ern_interface)
%% and what it records of its definitions.
-record(found, {namespace, file, beam, chunk, recorded}).

%% A module of the load placed: the unit it is on the node, and how the
%% unit comes: held, the node's own; file, its compiled form loaded as it
%% is; forms, made from its forms by the back end.
-record(placed, {found, unit, made}).

%% A unit to load: its name, the file name the host gives it, its code, and
%% `file` where the code table reads its forms from that file, or what it
%% records, kept beside its code (made/2).
-record(made_unit, {unit, file_name, beam, recorded}).

%% Appendix E.28: `Right(Unit)`, or `Left` with the load's Io.Error.
-spec load({'Path', binary()}) -> {'Right', 'Unit'} | {'Left', term()}.
load({'Path', Path}) ->
    try
        evaluated(placed_and_loaded(Path, ern_build:load_path()))
    catch
        throw:{refused, Error} -> {'Left', Error}
    end.

%% Report §8.6: the load's reading of its files, its placing and its load
%% through the host's code server, which wait on the host's file and code
%% servers, where the look cannot see them deliver, so that the caller is
%% inside foreign code for the look meanwhile; the evaluation of the
%% bindings after it is Ernest code, in the evaluator, whose waits the look
%% reads, a deadlock among them, while the caller waits for it as the look
%% reads a wait (ern_rt:evaluate_load/2).
placed_and_loaded(Path, LoadPath) ->
    ern_rt:entered_foreign(),
    try
        Placed = placed(reach(Path, LoadPath)),
        loaded(Placed),
        Placed
    after
        ern_rt:left_foreign()
    end.

-spec refuse(term()) -> no_return().
refuse(Error) ->
    throw({refused, Error}).

%% Appendix E.28: the reason this node gives for a load it could not make,
%% as `Other(text)`.
-spec cannot(#found{}, iodata()) -> no_return().
cannot(#found{namespace = Namespace}, Reason) ->
    refuse({'Other', unicode:characters_to_binary(["this node could not load ",
                                                   ern_namespace:text(Namespace), ": ",
                                                   Reason])}).

%%
%% The reach, report §11.2
%%

%% The module at Path and every module it uses, directly or through
%% another, each once, those it uses before it, found under the module's
%% root and then on the load path Given. Appendix E.28: a path that names
%% a named pipe, a device or a socket is `NotAFile`, and is not opened; a
%% module of the reach is found where a regular file stands
%% (compiled_file/2). Report §11.9: a module at a named package's
%% namespace outside that package's build, and one in a named package's
%% build at another namespace, is `Invalid`.
reach(Path, Given) ->
    File = ern_job:absolute(unicode:characters_to_list(Path)),
    ern_code:is_unopened(File) andalso refuse('NotAFile'),
    #found{namespace = Namespace} = Module = found(File, any),
    Root = root(File, Namespace),
    ern_build:form_out_of_place(File, Namespace, Given) =:= none orelse refuse('Invalid'),
    LoadPath = ern_build:with_root(Root, Given),
    {Order, _} = with_dependencies(Module, LoadPath, [Namespace], {[], #{Namespace => Module}}),
    Reach = lists:reverse(Order),
    lists:foreach(fun(Found) -> same_interfaces(Found, Reach) end, Reach),
    Libraries = ern_tree:libraries(),
    lists:foreach(fun(Found) -> not_hiding(Found, Libraries, Given) end, Reach),
    Reach.

%% Appendix E.28, report §11.1: a module of the load at the namespace of a
%% library's module on which a module of a library or of a named package of
%% the load path Given depends, its source outside that library's source
%% root, is `Invalid` (ern_build:form_hiding/5); E.28 names no other module
%% that depends on it.
not_hiding(#found{file = File, chunk = Chunk}, Libraries, Given) ->
    ern_build:form_hiding(File, Chunk, Libraries, Given, fun() -> [] end) =:= none
        orelse refuse('Invalid').

%% Report §11.2: the directory a module's namespace descends from, the
%% file at the path its namespace names under it, each directory between
%% them of §11.1's path shape; a file elsewhere is no `.erc` of its module.
root(File, Namespace) ->
    Root = ern_job:root_of(File, Namespace),
    Relative = ern_namespace:module_path(Namespace) ++ ".erc",
    ern_job:relative(File, Root) =:= Relative
        andalso lists:all(fun ern_namespace:is_component/1,
                          filename:split(filename:rootname(Relative)))
        orelse refuse('Invalid'),
    Root.

%% Module's dependencies, each found on the load path and its own
%% dependencies before it, in Order, the last first; Seen by namespace.
%% Waiting are the modules whose dependencies are being found, Module
%% first. Appendix E.28, report §4.1, §11.1: a dependency among them uses
%% itself through the modules between, a cycle, and is `Invalid`.
with_dependencies(#found{chunk = #{deps := Dependencies}} = Module, LoadPath, Waiting,
                  {Order, Seen}) ->
    {Order1, Seen1} =
        lists:foldl(fun({Dependency, _}, {AccOrder, AccSeen}) ->
                            case lists:member(Dependency, Waiting) of
                                true -> refuse('Invalid');
                                false when is_map_key(Dependency, AccSeen) -> {AccOrder, AccSeen};
                                false ->
                                    Found = found(compiled_file(Dependency, LoadPath), Dependency),
                                    with_dependencies(Found, LoadPath, [Dependency | Waiting],
                                                      {AccOrder, AccSeen#{Dependency => Found}})
                            end
                    end, {Order, Seen}, Dependencies),
    {[Module | Order1], Seen1}.

%% Report §11.2: a module's compiled form found by its namespace on the
%% load path, the first root that holds it, and report §11.9: a named
%% package's under its build, one found under another root `Invalid`, as a
%% file that holds another module is (Appendix E.28,
%% ern_build:found_out_of_place/4); one the load path lacks is `NotFound`.
compiled_file(Namespace, LoadPath) ->
    Path = ern_namespace:module_path(Namespace),
    Relative = Path ++ ".erc",
    {none, Roots} = ern_build:looked_in(Path, none, LoadPath),
    case [{Dir, Found} || Dir <- Roots, Found <- [filename:join(Dir, Relative)],
                          filelib:is_regular(Found)] of
        [{Dir, Found} | _] ->
            ern_build:found_out_of_place(Dir, Found, Namespace, LoadPath) =:= none
                orelse refuse('Invalid'),
            Found;
        [] ->
            refuse('NotFound')
    end.

%% Appendix E.28: a compiled form read, of the namespace Expected or of
%% any: a file of this `ern`, whose interface and forms it can read, the
%% interface's records of their kinds (ern_build:interface_chunk/1), and
%% which this build of `ern` wrote (§11.1), which holds that namespace,
%% each of its definitions its hash, compiled against the standard
%% library the node holds, and whose code the host will load as the
%% module's unit (§11), asked here and not at the load, which may make the
%% unit from its forms instead (place/2); else `Invalid`. A path that
%% names no file is `NotFound`, and a file the host cannot read its reason
%% (Appendix E.1).
found(File, Expected) ->
    Beam = case file:read_file(File) of
               {ok, Bytes} -> Bytes;
               {error, Error} when Error =:= enoent; Error =:= enotdir -> refuse('NotFound');
               {error, eisdir} -> refuse('Invalid');
               {error, Error} -> refuse(ern_io:host_error(Error, fun file:format_error/1))
           end,
    case {ern_build:interface_chunk(Beam), ern_canonical:read(Beam)} of
        {{ok, #{interface := #interface{namespace = Namespace}} = Chunk},
         {ok, #recorded{definitions = Definitions} = Recorded}}
          when Expected =:= any; Expected =:= Namespace ->
            maps:get(compiler, Chunk, none) =:= ern_build:compiler_build()
                andalso ern_canonical:is_verified(Definitions)
                andalso lists:member(maps:get(stdlib, Chunk, none),
                                     [none, ern_prelude:stdlib_hash()])
                andalso ern_chunk:is_loadable(ern_namespace:erlang_module(Namespace), Beam)
                orelse refuse('Invalid'),
            #found{namespace = Namespace, file = File, beam = Beam, chunk = Chunk,
                   recorded = Recorded};
        _ ->
            refuse('Invalid')
    end.

%% Report §11.2: a module compiled against another interface of a module
%% it uses than the one the load found is `Invalid`, as `ern run` refuses
%% one before anything runs.
same_interfaces(#found{chunk = #{deps := Dependencies}}, Reach) ->
    lists:foreach(fun({Dependency, Hash}) ->
                          [#found{chunk = #{interface := Interface}}] =
                              [Found || #found{namespace = Namespace} = Found <- Reach,
                                        Namespace =:= Dependency],
                          ern_interface:hash(Interface) =:= Hash orelse refuse('Invalid')
                  end, Dependencies).

%%
%% The units, report §11.2
%%

%% Each module of the reach placed as a unit of the node's, in the reach's
%% order, a module's dependencies placed before it.
placed(Reach) ->
    {Placed, _} = lists:mapfoldl(fun place/2, #{}, Reach),
    Placed.

%% Units: the unit of each namespace placed so far. A unit made from these
%% very forms by an earlier load, linked to the same units, is taken as
%% the node holds it, under the module's Erlang name or one of its own, so
%% that loading a module again makes no unit (§11.2, ern_code:placement/4).
place(#found{namespace = Namespace, beam = Beam, recorded = Recorded,
             chunk = #{deps := Dependencies}} = Found, Units) ->
    DependencyUnits = [{Dependency, maps:get(Dependency, Units)}
                       || {Dependency, _} <- Dependencies],
    case ern_code:placement(Namespace, Beam, Recorded, DependencyUnits) of
        {error, Text} ->
            cannot(Found, Text);
        {Made, Unit} ->
            {#placed{found = Found, unit = Unit, made = Made}, Units#{Namespace => Unit}}
    end.

%% The units the node did not hold, made, loaded whole by the host's
%% atomic load, without `-on_load`, and in the code table with what they
%% record; and the node says where its loads near a limit of the host's
%% (§11.2). A load the host refuses loads none of them; one that would
%% pass a limit of the host's ends the host (§11.2).
loaded(Placed) ->
    Made = [made(Placing, Placed) || #placed{made = How} = Placing <- Placed, How =/= held],
    case Made of
        [] ->
            ok;
        _ ->
            case code:atomic_load([{Unit, FileName, Beam}
                                   || #made_unit{unit = Unit, file_name = FileName, beam = Beam}
                                          <- Made])
            of
                ok ->
                    lists:foreach(fun(#made_unit{unit = Unit, beam = Beam, recorded = file}) ->
                                          ern_code:loaded(Unit, Beam);
                                     (#made_unit{unit = Unit, beam = Beam, recorded = Recorded}) ->
                                          ern_code:loaded(Unit, Beam, Recorded)
                                  end, Made),
                    ern_carrier:say_limits();
                {error, [{Unit, What} | _]} ->
                    #placed{found = Found} = lists:keyfind(Unit, #placed.unit, Placed),
                    cannot(Found, ["the host did not load it, ", io_lib:format("~p", [What])])
            end
    end.

%% A unit to load, a #made_unit{}. A unit made from its forms is linked
%% through the interfaces of the modules of the load and the standard
%% library's, each module's code calling the unit it was placed as.
made(#placed{found = #found{file = File, beam = Beam}, unit = Unit, made = file}, _) ->
    #made_unit{unit = Unit, file_name = File, beam = Beam, recorded = file};
made(#placed{found = #found{beam = Beam, chunk = Chunk, recorded = Recorded} = Found, unit = Unit,
             made = forms}, Placed) ->
    Interfaces = [Interface || #placed{found = #found{chunk = #{interface := Interface}}}
                                   <- Placed]
        ++ ern_prelude:stdlib_interfaces(),
    Units = #{Namespace => PlacedUnit
              || #placed{found = #found{namespace = Namespace}, unit = PlacedUnit} <- Placed,
                 PlacedUnit =/= ern_namespace:erlang_module(Namespace)},
    Made = try ern_compile:from_compiled(Beam, Chunk, Recorded, Unit, Interfaces,
                                         ern_typecheck:held_prelude_env(), Units) of
               {ok, Compiled} -> Compiled
           catch
               error:Reason -> cannot(Found, ["its back end could not compile it, ",
                                              io_lib:format("~P", [Reason, 6])])
           end,
    #made_unit{unit = Unit, file_name = atom_to_list(Unit), beam = Made, recorded = Recorded}.

%%
%% The bindings, report §8.5
%%

%% Report §8.5, Appendix E.28: the bindings of each unit of the load whose
%% bindings have no value, those of the units it uses first, evaluated in
%% one evaluator, at Code.load's site until a binding names its own;
%% `Right(Unit)`, or the end of one, the load undone: every process the
%% evaluation started killed, and the values of the units it evaluated gone
%% (§8.5), so that a unit the node held and had not evaluated is without
%% them as before. The units it brought stay loaded and in the code table,
%% as a refused load of the shell's leaves them, their names in no
%% program's reach. The runtime makes the load whole or undoes it, however
%% the caller ends (ern_rt:evaluate_load/2). A load with no binding to
%% evaluate starts no evaluator.
evaluated(Placed) ->
    Units = [Unit || #placed{unit = Unit} <- Placed],
    evaluated_by([Unit || Unit <- ern_rt:ordered(Units),
                          erlang:function_exported(Unit, '$init', 0),
                          not ern_rt:is_initialized(Unit)]).

evaluated_by([]) ->
    {'Right', 'Unit'};
evaluated_by(Evaluated) ->
    case ern_rt:evaluate_load(Evaluated, <<"Code.load">>) of
        evaluated -> {'Right', 'Unit'};
        {ended, BindingSite, How} -> refuse({'Other', ended(BindingSite, How)})
    end.

%% Report §8.5, §11.2, Appendix E.28: a binding that faulted, by its site,
%% with its cause; and one whose evaluator was killed as it evaluated, as
%% the shell's load says it.
ended(BindingSite, {faulted, Cause, _Trace}) ->
    <<BindingSite/binary, " faulted: ", Cause/binary>>;
ended(BindingSite, killed) ->
    <<BindingSite/binary, " was killed">>.
