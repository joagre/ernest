%% Report §8.7: a node's code table, from each definition's identity to the
%% unit that holds it, and report §11.2: the host's limits on what a
%% runtime loads, which the runtime says it nears. A unit is a compiled
%% module of the host's, whose '$code'/0, which the compiler writes from
%% the canonical forms' hashes (ern_emitter), lists what it holds.
%%
%% loaded/2 reads '$code'/0 into the table as the unit loads: each function
%% by its hash, with its function, its arity and its reach, each lambda and
%% local function a spawn on a peer starts by its identity, with its
%% entry's function and arity and its reach, each type by its hash, each
%% top-level binding by its identity, its qualified name with its hash,
%% with the key its value is kept under (§8.5), and, whose initializer is a
%% ground term, a constant (§4.6), its getter and its value under
%% `{constant, Hash}`, since one form is one value whichever binding holds
%% it (§11.1), each foreign declaration's implementation and function by
%% its qualified name as text, as a spawn frame names it, and, in the
%% unit's own row, the units its code calls.
%%
%% Appendix E.28: each namespace a unit holds functions under has a row of
%% the unit's, by which Code.running finds a name's definitions in every
%% unit that holds one.
%%
%% Beside them a unit has rows of its own that its load adds: the
%% interface chunk the runner read of it and its documentation as it was
%% loaded (load/4).
%%
%% A unit loaded again with other code replaces its rows, and one unloaded
%% takes them with it, so that the table holds what the host holds and no
%% more (docs/memory_checks.md).
%%
%% Report §11.2: the canonical forms of a unit's definitions are kept
%% beside its code, with their names, the lines of their source and the
%% unit's foreign declarations (#recorded{}), which the exchange ships
%% onward (§12.7, recorded/2), in a row of the unit's own here, taken with
%% its other rows, so that the forms live as long as the code they
%% describe. A unit no file holds, a load's or an input's of the shell, or
%% an exchange's, has them written as it loads (loaded/3), each
%% definition's two forms one compressed binary beside its hash, group,
%% kind and names, so that a reader decodes what it reads alone
%% (decoded/1). A build's unit has them in the `.erc` it was loaded from,
%% read once, at the first request that needs them, and kept as a term.
%%
%% Report §11.2: the host's counts of what a runtime loads, which the
%% runtime says it nears, are kept as sums of what each unit it loads
%% adds, from the host's own read at the first load, in a second table
%% (nearing/0).
%%
%% The table is an ETS table, not a persistent term: it is written at each
%% load, which would make a persistent term collect every process each
%% time, and read where a definition is found by its identity, a spawn by
%% hash among them (§8.7), at the cost of one lookup, a fraction of the
%% spawn. A function or a type of one hash is one definition wherever it
%% is held (§8.7), so a hash may have rows in two units, and the table is
%% a bag. It is made at its first use, by a process of its own that holds
%% it for the host's life, since the units it describes stay loaded across
%% every run of the host: `ern test` over a directory runs many (§11.2).
-module(ern_code).

-export([ensure_loaded/1, own_loaded/1, own_file/1, own_builds/0, load_runtime/0,
         without_application/1, own_modules/0, load/4, documented/1, chunk/1,
         chunks/0, loaded/2, loaded/3, unloaded/1, spawnable/1, holders/1, linkable/1, valued/1,
         holder/1, ground/1, grounded/1, forms/1, recorded/2, definitions/2, decoded/1,
         called/1, absent_binding/1, absent_binding/2, foreign/2, declared/1, declared/2,
         present/1, function/2,
         function_text/2, value_text/1, is_free/1, is_held/2, fresh_unit/1, made_beside/3,
         placement/4, running/1, hashes/1, is_unopened/1, binding_keys/1, nearing/0, nearing/1,
         nearing/2, counts/0]).

-include_lib("checker/include/ern_canonical.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("emitter/include/ern_unit.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("runtime/include/ern_rt.hrl").

-export_type([host_table/0, reach/0]).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md):
%% the wait for the table's holder, which the look cannot see deliver, and
%% the holder's own. Code.hashes reads its file through the host's file
%% server, whose functions the look reads on top of the process's stack as
%% the host's work, and Code.running reads the host's stacks.
-receives({foreign_wait, [made/0]}).
-receives({own_process, [hold/1]}).

-define(TABLE, ern_code).
%% Report §11.2: the sums of the host's counts, one row a count.
-define(SUMS, ern_code_sums).

%% Report §11.2: the host's tables whose limits a load nears.
-type host_table() :: module_names | exports | lambdas | atoms.

%% Report §8.7: a function's reach as its unit lists it, the bindings by
%% their identities and the foreign declarations by their qualified names
%% (ern_canonical).
-type reach() :: {[{[atom()], binary()}], [[atom()]]}.

-type count() :: {host_table(), non_neg_integer(), pos_integer()}.

%%
%% A unit's load
%%

%% Report §11.2: a module loaded where the host holds no code of its name,
%% as the host's code:ensure_loaded/1 loads one at its first call: a unit
%% of the toolchain's own from its `.erc` (own_file/1), in the table as it
%% loads (load/3), and any other module as the host loads it, one of its
%% own or a `.beam` of the load path. A job's own process reaches a unit
%% through function/2, which loads it so.
-spec ensure_loaded(module()) -> {module, module()} | {error, term()}.
ensure_loaded(Module) ->
    case own_loaded(Module) of
        none -> code:ensure_loaded(Module);
        Loaded -> Loaded
    end.

%% The same of a module the host holds or a unit of the toolchain's own,
%% and none of any other module, which is left to the host's loader. The
%% runtime's error handler loads so (ern_rt:undefined_function/3), on
%% every process the runtime starts, and leaves the rest to the host's
%% handler, which tries a module whose load fails once at the call, so
%% that its on_load function runs once there, the run's load of the unit
%% having run it once before (§12, §12.3).
-spec own_loaded(module()) -> {module, module()} | {error, term()} | none.
own_loaded(Module) ->
    case erlang:module_loaded(Module) of
        true ->
            {module, Module};
        false ->
            case own_file(Module) of
                {ok, File} -> loaded_from(Module, File);
                none -> none
            end
    end.

%% A unit loaded from its file, read raw, not through the host's file
%% server, as the checker reads the library (ern_prelude).
loaded_from(Unit, File) ->
    case file:read_file(File, [raw]) of
        {ok, Beam} ->
            case load(Unit, File, Beam) of
                ok -> {module, Unit};
                {error, _} = Refused -> Refused
            end;
        {error, _} = Unread ->
            Unread
    end.

%% Report §11.1, §11.2: the `.erc` of a unit of the toolchain's own, found
%% by the namespace its Erlang name gives, `ern@` and its path with `@` for
%% `/`, in the standard library's directory, then in the shell's build and
%% in the builds of the four libraries the shell's build is compiled
%% against, libs/ansi, libs/markdown, libs/ets and libs/crypto; none where
%% none holds it, a program's unit among them, which its runner loads
%% (§11.2).
-spec own_file(module()) -> {ok, file:filename()} | none.
own_file(Module) ->
    case atom_to_list(Module) of
        "ern@" ++ Path ->
            Relative = lists:flatten(string:replace(Path, "@", "/", all)) ++ ".erc",
            Files = [filename:join(Root, Relative)
                     || Root <- [ern_prelude:stdlib_directory() | own_builds()], Root =/= none],
            case lists:search(fun is_regular/1, Files) of
                {value, File} -> {ok, File};
                false -> none
            end;
        _ ->
            none
    end.

%% Report §11.2, §12.5: the builds of the toolchain's own units beside the
%% standard library's, under the tree's `build` (ern_tree:build/1): the
%% shell's, which holds `ern unpack`'s Ernest beside the shell (§11.9), and
%% those of the four libraries it is compiled against, `Crypto` the job's,
%% which a unit's first call finds it in (own_file/1) and a development
%% build's floor digests (ern_carrier).
-spec own_builds() -> [file:filename()].
own_builds() ->
    [ern_tree:build(Build)
     || Build <- ["shell", "libs/ansi", "libs/markdown", "libs/ets", "libs/crypto"]].

%% Report §12: what a run loads at its start, so that the limit of open
%% files leaves its system processes, a fault's report and its end able to
%% run: the toolchain's own Erlang of the run's side (ern_tree:run_code/0),
%% each module with the host's modules it calls, and the host's modules
%% that the runner's report and the host's own call as a report is made,
%% which no table of the run's side names: a fault line's time (calendar),
%% a reason's text (file:format_error/1) and a term's (io_lib:format/2's
%% `~p`). The compiler, the shell, the host's TLS and what a foreign module
%% calls are loaded at their first call. The libraries' shims are on the
%% host's code path from here, first after the toolchain's own and before
%% the load path's other directories (ern_cli:host_path/1). The toolchain's
%% own modules, which tell the host's apart here, are found here for the
%% host's life (own_modules/0).
-spec load_runtime() -> ok.
load_runtime() ->
    ok = code:add_pathsz([without_application(Library) || Library <- ern_tree:libraries()]),
    Files = ern_tree:run_code(),
    Own = own_modules(),
    Host = [Called || File <- Files, Called <- absent_calls(File), not is_map_key(Called, Own)],
    ok = code:ensure_modules_loaded([list_to_atom(filename:basename(File, ".beam"))
                                     || File <- Files]),
    _ = code:ensure_modules_loaded(lists:usort([calendar, erl_posix_msg, io_lib_pretty | Host])),
    ok.

%% Report §11.2: the load path's directory Dir as the host's code path takes
%% it where it holds no application: a library's of the toolchain's, and one
%% that gives up its name (ern_build:gives_up_application/2). The host takes
%% every directory of its code path for an application's, named by the
%% directory, or by the one before a trailing `ebin`, up to its first `-`
%% (code_server's get_name/1), and the first directory of a name keeps it,
%% so that a program in a directory `matrix` would take the application
%% `matrix` from its package. A directory whose last segment is `.` gives
%% none, and its `.beam` files are found as before.
-spec without_application(file:filename()) -> file:filename().
without_application(Dir) ->
    filename:join(Dir, ".").

%% Report §10, Appendix E.21, §8.6: the modules of the toolchain's own
%% Erlang (ern_tree:own_code/0), which hold no test's, so that a test's own
%% module is the host's, as a program's foreign module is: a trace leaves
%% their frames out, and the look reads them as Ernest's (ern_rt). They are
%% found once in a host's life, at a run's start (load_runtime/0), before
%% any process of the program runs, so that processes that fault at once
%% each read them and none lists the toolchain's directories through the
%% host's one file server; and at the first ask in a host where no run has
%% started, a test of the runtime's.
-spec own_modules() -> #{module() => true}.
own_modules() ->
    case persistent_term:get({?MODULE, own_modules}, none) of
        none ->
            Own = maps:from_keys([list_to_atom(filename:basename(Beam, ".beam"))
                                  || Beam <- ern_tree:own_code()], true),
            persistent_term:put({?MODULE, own_modules}, Own),
            Own;
        Own ->
            Own
    end.

%% Report §12, §8.4: the modules a compiled form's code calls, loaded where
%% the host holds none of them, a unit's foreign functions' among them, so
%% that the limit of open files finds them loaded. A module the host does
%% not find is left to its first call, which faults as one the host lacks
%% does (§8.4); a unit it calls is its loader's (load/3, ensure_loaded/1).
calls_loaded(Beam) ->
    _ = code:ensure_modules_loaded(absent_calls(Beam)),
    ok.

%% The modules a compiled form's code calls that the host holds none of,
%% units aside, read from the form or from its file.
absent_calls(Compiled) ->
    {ok, {_, [{imports, Imports}]}} = beam_lib:chunks(Compiled, [imports]),
    lists:usort([Module || {Module, _, _} <- Imports, not erlang:module_loaded(Module),
                           not lists:prefix("ern@", atom_to_list(Module))]).

%% Whether a file is there, asked raw.
is_regular(File) ->
    case file:read_file_info(File, [raw]) of
        {ok, #file_info{type = regular}} -> true;
        _ -> false
    end.

%% Report §11.2, §8.7: a unit loaded from its compiled form Beam, which
%% the file File holds, and put in the table as it loads (loaded/2): a
%% program's module, and every module of the standard library at a run's
%% start (ern_rt). A unit the host holds already, with this very code from
%% this file, is taken as it is: `ern test` over a directory holds the
%% units it loaded across its modules' runs on one load path, and loads
%% such a unit again where a module on another load path uses its file, in
%% one node.
%%
%% A unit of a name the host holds other code of is an earlier program's,
%% which ran in this host and ended: an earlier run's of `ern test` over a
%% directory, which loaded the name from another load path's file, or an
%% earlier one's of the toolchain's own tests, which run program after
%% program in one host. The host's old code of the name is purged first,
%% which the host requires before it loads the name again, and which kills
%% no process, since every process of an ended program has ended with it
%% (§8.6), and reaches no function of it, since an adapted address the
%% earlier run made is dead (ern_rt:adapted/2). The host's refusal is
%% answered.
-spec load(module(), file:filename(), binary()) -> ok | {error, atom()}.
load(Unit, File, Beam) ->
    case is_held(Unit, Beam) andalso code:which(Unit) =:= File of
        true ->
            ok;
        false ->
            code:purge(Unit),
            case code:load_binary(Unit, File, Beam) of
                {module, Unit} ->
                    loaded(Unit, Beam);
                {error, _} = Refused ->
                    Refused
            end
    end.

%% Report §11.2: the same for a module the runner loads, a program's or its
%% node's build's, with the interface chunk the runner read of Beam as it
%% checked it (ern_interface), kept in a row of the unit's own as it was
%% loaded, so that what reads it later, the shell's interfaces of the
%% node's modules and a reload's dependencies, reads the code the node
%% runs and never the file, which a build may have written again or taken
%% away since; and so is its documentation, which `:doc` and `Shift-Tab`
%% read (documented/1); the rows go with the unit's other rows.
-spec load(module(), file:filename(), binary(), map()) -> ok | {error, atom()}.
load(Unit, File, Beam, Chunk) ->
    case load(Unit, File, Beam) of
        ok ->
            chunk_kept(Unit, Chunk),
            documentation_kept(Unit, Beam);
        {error, _} = Refused ->
            Refused
    end.

%% Report §11.2: a unit's interface chunk and its documentation chunk, the
%% host's `Docs`, as a compiled form of those two alone, with the atom
%% table the host reads a compiled form's name from, which the page writer
%% reads as it reads a file's (ern_page); none for a module without them.
documentation_kept(Unit, Beam) ->
    case beam_lib:chunks(Beam, ["AtU8", binary_to_list(ern_interface:chunk_name()), "Docs"]) of
        {ok, {_, Chunks}} ->
            {ok, Documented} = beam_lib:build_module(Chunks),
            row_kept(Unit, {{documented, Unit}, Unit, Documented});
        {error, beam_lib, _} ->
            ok
    end.

%% Report §11.2: the documentation of a unit the runner loaded, as it was
%% loaded, with its interface chunk, as a compiled form of those two
%% (load/4); none for any other unit.
-spec documented(module()) -> {ok, binary()} | none.
documented(Unit) ->
    case lookup({documented, Unit}) of
        [{_, _, Documented}] -> {ok, Documented};
        [] -> none
    end.

chunk_kept(Unit, Chunk) ->
    row_kept(Unit, {{chunk, Unit}, Unit, Chunk}).

%% A row of a unit's own beside the rows its load wrote, its chunk's, its
%% documentation's or its forms', which goes with them, since forget/2
%% takes the three keys too; none for a module that is no unit, which
%% holds nothing here (loaded/2). It replaces the unit's row of that key:
%% the same code loaded from another file, a second build of one source in
%% another root of a directory `ern test` is given (report §11.2), keeps
%% the unit's rows (loaded/2), and is kept with that file's chunk and
%% documentation, whose source path differs. The unit's own row is only
%% read, so that a row kept as the runner loads a unit and one kept as a
%% peer asks for its forms (recorded/2) cannot both write it.
row_kept(Unit, {Key, Unit, _} = Row) ->
    case lookup({unit, Unit}) of
        [_] ->
            true = ets:match_delete(?TABLE, {Key, Unit, '_'}),
            true = ets:insert(?TABLE, Row),
            ok;
        [] ->
            ok
    end.

%% Report §11.2: the interface chunk of a unit the runner loaded, as it was
%% loaded (load/4), or none for any other unit.
-spec chunk(module()) -> {ok, map()} | none.
chunk(Unit) ->
    case lookup({chunk, Unit}) of
        [{_, _, Chunk}] -> {ok, Chunk};
        [] -> none
    end.

%% Report §11.2, §8.7: every unit the runner loaded, with its interface
%% chunk as loaded, which a node's first shell session reads its modules
%% from, once in the node's life: a reading of the whole table, since the
%% chunks' rows are keyed by their units.
-spec chunks() -> [{module(), map()}].
chunks() ->
    try ets:select(?TABLE, [{{{chunk, '$1'}, '_', '$2'}, [], [{{'$1', '$2'}}]}])
    catch error:badarg -> []
    end.

%% Report §8.7: a unit's definitions put in the table as it loads, for a
%% unit the host loaded from its compiled form Beam, which a file holds:
%% the build's, whose forms the file holds. A unit whose code the table
%% holds already is passed over, and one loaded again with other code
%% replaces its rows. A module that is no unit, the host's or a foreign
%% function's, holds nothing here. The unit's own row holds its code's
%% digest, the keys of its rows, and the units its code calls, none for a
%% unit whose '$code'/0 lists none, as a shell's holder of values. What the
%% unit adds to the host's counts is added to their sums (summed/1), read
%% from its compiled form, and the modules its code calls are loaded with
%% it (calls_loaded/1).
-spec loaded(module(), binary()) -> ok.
loaded(Unit, Beam) ->
    loaded(Unit, Beam, none).

%% Report §11.2: the same, for a unit no file holds, with what its
%% compiled form records of its definitions, their canonical forms among
%% it, which is kept in a row of its own, each definition's forms encoded
%% (encoded/1).
-spec loaded(module(), binary(), #recorded{} | none) -> ok.
loaded(Unit, Beam, Recorded) ->
    ok = calls_loaded(Beam),
    case erlang:function_exported(Unit, '$code', 0) of
        true -> fill(Unit, Unit:module_info(md5), Beam, Recorded);
        false -> ok
    end.

fill(Unit, Md5, Beam, Recorded) ->
    ensure(),
    case ets:lookup(?TABLE, {unit, Unit}) of
        [{_, _, {Md5, _, _}}] ->
            ok;
        Previous ->
            forget(Unit, Previous),
            Code = Unit:'$code'(),
            Rows = lists:append([rows(Unit, QualifiedName, Held)
                                 || {QualifiedName, Held} <- Code])
                ++ [{{namespace, Namespace}, Unit, namespace} || Namespace <- namespaces(Code)]
                ++ [{{forms, Unit}, Unit, encoded(Recorded)} || Recorded =/= none]
                ++ declared_rows(Unit, Recorded),
            Keys = lists:usort([Key || {Key, _, _} <- Rows]),
            Calls = lists:append([Units || {_, {calls, Units}} <- Code]),
            true = ets:insert(?TABLE, [{{unit, Unit}, Unit, {Md5, Keys, Calls}} | Rows]),
            summed(Beam)
    end.

%% Appendix E.28: the namespaces a unit's code list names its functions
%% under, by which Code.running finds the units that hold a definition of
%% a name, a module's every version and an arrival among them: one for a
%% unit the build or a load made, and each its definitions' for an
%% arrival's, which names them by their own (ern_arrival).
namespaces(Code) ->
    lists:usort([lists:droplast(QualifiedName)
                 || {QualifiedName, {function, _, _, _, _, _}} <- Code]).

%% Report §12.7, §11.2: each foreign declaration a unit no file holds
%% records, by its qualified name as text, which declared/1,2 read: an
%% arrival's every one, those it linked to a fault among them, which no
%% other row names (ern_arrival).
declared_rows(_Unit, none) ->
    [];
declared_rows(Unit, #recorded{foreign = Foreign}) ->
    [{{declared, texts(QualifiedName)}, Unit, Declaration}
     || #foreign_function{qualified_name = QualifiedName} = Declaration <- Foreign].

%% A unit's rows for one of its declarations: a definition by its identity,
%% a binding's form by its hash too, which holders/1 finds where a lambda
%% written in the binding is spawned on a peer and the binding crosses for
%% its code (§12.7), a ground binding's value by the binding's identity
%% (§11.1), a lambda or a local function a spawn on a peer starts by its
%% identity, and a foreign declaration, which has no identity, by its
%% qualified name (Appendix H) as text, as a peer's frame and an
%% exchange's unit name it, whatever atoms the node has (§12.7).
rows(Unit, _, {function, Hash, Function, Arity, Reach, _}) ->
    [{{hash, Hash}, Unit, {function, Function, Arity, Reach}}];
rows(Unit, _, {lambda, Hash, Position, Function, Arity, Reach}) ->
    [{{lambda, Hash, Position}, Unit, {function, Function, Arity, Reach}}];
rows(Unit, QualifiedName, {binding, Hash, Key}) ->
    [{{binding, QualifiedName, Hash}, Unit, {binding, Key}}, {{hash, Hash}, Unit, binding}];
rows(Unit, _, {term, Hash, Getter, Term}) ->
    [{{constant, Hash}, Unit, {Getter, Term}}];
rows(Unit, _, {type, Hash}) ->
    [{{hash, Hash}, Unit, type}];
rows(Unit, QualifiedName, {foreign, HostModule, HostFunction, Function, Arity}) ->
    [{{foreign, texts(QualifiedName)}, Unit,
      {foreign, HostModule, HostFunction, Function, Arity}}];
rows(_, _, {names, _}) ->
    [];
rows(_, _, {calls, _}) ->
    [].

%% Report §8.7: a unit unloaded, its rows gone with it, and the runtime's
%% mark that its bindings have their values (ern_rt:uninitialized/1).
-spec unloaded(module()) -> ok.
unloaded(Unit) ->
    ok = ern_rt:uninitialized(Unit),
    forget(Unit, lookup({unit, Unit})).

%% The rows of a unit as the table holds them, each found by its key and
%% taken whole, since a key may name another unit's row beside it, and the
%% rows of its own that its load or a request kept beside them
%% (row_kept/2), whose keys name the unit alone.
forget(Unit, UnitRows) ->
    [true = ets:delete_object(?TABLE, Row)
     || {_, _, {_, Keys, _}} <- UnitRows, Key <- Keys,
        {_, Holder, _} = Row <- ets:lookup(?TABLE, Key), Holder =:= Unit],
    [true = ets:delete(?TABLE, {Kind, Unit}) || Kind <- [chunk, documented, forms]],
    [true = ets:delete_object(?TABLE, UnitRow) || UnitRow <- UnitRows],
    ok.

%%
%% The lookups, report §8.7
%%

%% Report §8.7: what a spawn on a peer names, by its identity: a function by
%% its hash, a lambda or a local function by its definition's hash and its
%% position, or a foreign function by its qualified name, its segments
%% atoms or text; the unit and the function that run it, its arity, which
%% is how many values it captured, and its reach, the bindings and the
%% foreign declarations it names, or none where no unit of this node holds
%% it. Where units hold it, the one that runs it is answering/1's.
-spec spawnable({hash, binary()} | {lambda, binary(), pos_integer()}
                | {foreign, [atom() | binary()]}) ->
          #held_function{} | none.
spawnable({foreign, QualifiedName}) ->
    case answering(lookup({foreign, texts(QualifiedName)})) of
        {_, Unit, {foreign, _, _, Function, Arity}} ->
            #held_function{unit = Unit, function = Function, arity = Arity,
                           reach = {[], [QualifiedName]}};
        none ->
            none
    end;
spawnable(Key) ->
    case answering([Row || {_, _, {function, _, _, _}} = Row <- lookup(Key)]) of
        {_, Unit, {function, Function, Arity, Reach}} ->
            #held_function{unit = Unit, function = Function, arity = Arity, reach = Reach};
        none ->
            none
    end.

%% Report §8.7: the units that hold an identity, a function's or a type's
%% by `{hash, Hash}` or a binding's by `{binding, QualifiedName, Hash}`, in
%% the order they were loaded, and by `{hash, Hash}` those that hold a
%% binding's form; none where this node holds it nowhere. By `{namespace,
%% Namespace}`, those that hold functions under it (namespaces/1).
-spec holders({hash, binary()} | {binding, [atom()], binary()} | {namespace, [atom()]}) ->
          [module()].
holders(Key) ->
    lists:uniq([Unit || {_, Unit, _} <- lookup(Key)]).

%% Report §8.7, §11.1: a definition of this node that another unit's code
%% can reach by its hash: a type, which has no function, in the first unit
%% loaded that holds it, or a function in a unit that exports it, the one
%% whose initializers have run, the latest loaded, as a peer's spawn is
%% answered (answering/1), with its reach; none where no unit holds it so.
%% A build's unit exports the functions its module exports, and an
%% exchange's every function it holds (§11.1), so a definition a unit
%% holds unexported is no definition another unit's code can call: a
%% peer's exchange counts it lacked and receives it (§12.7).
-spec linkable(binary()) -> {type, module()} | #held_function{} | none.
linkable(Hash) ->
    Rows = lookup({hash, Hash}),
    case [Unit || {_, Unit, type} <- Rows] of
        [Unit | _] ->
            {type, Unit};
        [] ->
            Exported = [Row || {_, Unit, {function, Function, Arity, _}} = Row <- Rows,
                               erlang:function_exported(Unit, Function, Arity)],
            case answering(Exported) of
                {_, Unit, {function, Function, Arity, Reach}} ->
                    #held_function{unit = Unit, function = Function, arity = Arity,
                                   reach = Reach};
                none ->
                    none
            end
    end.

%% Report §8.7, §11.1: a top-level binding by its identity, as a unit an
%% exchange makes reads it: the unit that holds it with its value in the
%% run in progress, the latest loaded of those, and its getter, which
%% every unit exports (ern_emitter); none where no unit holds it with its
%% value, which the exchange's `NotLoaded` answers first.
-spec valued({binding, [atom()], binary()}) -> {module(), atom()} | none.
valued(Key) ->
    case [{Unit, Getter} || {_, Unit, {binding, {_, Getter} = Kept}} <- lookup(Key),
                            ern_rt:binding_value(Unit, Kept) =/= absent] of
        [] -> none;
        Valued -> lists:last(Valued)
    end.

%% Report §12.7: the unit a unit an exchange makes reads a top-level
%% binding through, by its identity, and its getter: the one valued/1
%% answers, or where no unit holds it with its value, the latest loaded of
%% those that hold it, whose code reads it once a load or a run gives it a
%% value, and faults until then (ern_rt:binding/1), which no process
%% reaches, since a spawn whose reach names the binding reads it there
%% first (absent_binding/2); none where no unit holds it.
-spec holder({binding, [atom()], binary()}) -> {module(), atom()} | none.
holder(Key) ->
    case {valued(Key), [{Unit, Getter} || {_, Unit, {binding, {_, Getter}}} <- lookup(Key)]} of
        {none, []} -> none;
        {none, Held} -> lists:last(Held);
        {Valued, _} -> Valued
    end.

%% Report §11.1, §8.7: the value of a top-level binding whose initializer is
%% a ground term, by the hash of its form, as a unit that holds it lists
%% it, which a unit an exchange makes holds where its code reads the
%% binding; none for any other binding. One hash is one form, so every
%% unit that holds it lists one value, whatever the binding's name.
-spec ground(binary()) -> {term, term()} | none.
ground(Hash) ->
    case grounded(Hash) of
        {_, _, Term} -> {term, Term};
        none -> none
    end.

%% Report §4.6, §8.7: the same with the unit that lists it, the first loaded
%% of those, and its getter, which a unit that reads the value names as it
%% would read it, its code calling that unit (ern_arrival); none for a
%% binding no unit lists so.
-spec grounded(binary()) -> {module(), atom(), term()} | none.
grounded(Hash) ->
    case lookup({constant, Hash}) of
        [{_, Unit, {Getter, Term}} | _] -> {Unit, Getter, Term};
        [] -> none
    end.

%% Report §11.2, §8.7: what the unit Unit's compiled form records of its
%% definitions (#recorded{}), whole, each definition's forms decoded where
%% they are kept encoded: for the tests that read a unit's record, since a
%% peer's request and an arrival read the record as it is kept
%% (recorded/2) and decode the definitions they read alone; none where
%% kept_forms/1 answers none.
-spec forms(module()) -> {ok, #recorded{}} | none.
forms(Unit) ->
    case kept_forms(Unit) of
        {ok, #recorded{definitions = Definitions} = Kept} ->
            {ok, Kept#recorded{definitions = [decoded(Definition) || Definition <- Definitions]}};
        none ->
            none
    end.

%% Report §11.2, §8.7: the record as it is kept beside the unit's code, a
%% unit no file holds with each definition's forms encoded (loaded/3), or
%% what the `.erc` the host loaded it from holds, read as it is asked for,
%% where the file holds the unit's code still, and kept as a term; none
%% where neither is there, a file changed or gone among the ways, as a
%% build written under a running node changes it, so that a unit is never
%% described by forms its code was not compiled from. A file whose name
%% reaches no regular file is none, and is not opened (§11).
kept_forms(Unit) ->
    case lookup({forms, Unit}) of
        [{_, _, Kept}] ->
            {ok, Kept};
        [] ->
            File = code:which(Unit),
            case is_list(File) andalso is_regular(File) andalso file:read_file(File) of
                {ok, Bytes} ->
                    case holds_code(Unit, Bytes) andalso ern_canonical:read(Bytes) of
                        {ok, Recorded} -> {ok, kept(Unit, Recorded)};
                        _ -> none
                    end;
                _ ->
                    none
            end
    end.

%% Report §12.7: what the unit Unit's compiled form records, as it is kept
%% (kept_forms/1), each definition's forms encoded for a unit no file
%% holds, which decoded/1 opens, its foreign declarations and its bindings'
%% order terms; read once in one request of the exchange's or one arrival:
%% from Read, the units read so far, or from the table, Read growing by
%% it; none where kept_forms/1 answers none.
-spec recorded(module(), #{module() => #recorded{} | none}) ->
          {#recorded{} | none, #{module() => #recorded{} | none}}.
recorded(Unit, Read) ->
    case Read of
        #{Unit := Recorded} ->
            {Recorded, Read};
        #{} ->
            Recorded = case kept_forms(Unit) of
                           {ok, Kept} -> Kept;
                           none -> none
                       end,
            {Recorded, Read#{Unit => Recorded}}
    end.

%% Report §12.7: the definitions the unit Unit's compiled form records, as
%% recorded/2 reads them, their hashes, groups, kinds and names terms and
%% their forms encoded where the unit's are, with Read grown by it; no
%% definition where recorded/2 answers none.
-spec definitions(module(), #{module() => #recorded{} | none}) ->
          {[#definition{}], #{module() => #recorded{} | none}}.
definitions(Unit, Read) ->
    case recorded(Unit, Read) of
        {#recorded{definitions = Definitions}, Read1} -> {Definitions, Read1};
        {none, Read1} -> {[], Read1}
    end.

%% Report §11.2, §12.7: a definition as definitions/2 gives it, with its
%% form and its form with its source's lines as terms: the binary a unit no
%% file holds keeps of the two decoded (encoded/1), and a build's unit's,
%% terms already, as they are.
-spec decoded(#definition{}) -> #definition{}.
decoded(#definition{form = Encoded} = Definition) when is_binary(Encoded) ->
    {Form, Sourced} = binary_to_term(Encoded),
    Definition#definition{form = Form, sourced = Sourced};
decoded(#definition{} = Definition) ->
    Definition.

%% Report §11.2: a unit's record as the table keeps it for a unit no file
%% holds: each definition's form and its form with its source's lines as
%% one compressed binary in its form, which a form, a tuple, never is, and
%% its sourced none; the rest of it as it is. A record encodes to the same
%% bytes each time in one host, which the test for the same forms rests on
%% (made_from/3).
encoded(#recorded{definitions = Definitions} = Recorded) ->
    Recorded#recorded{
      definitions = [Definition#definition{form = term_to_binary({Form, Sourced}, [compressed]),
                                           sourced = none}
                     || #definition{form = Form, sourced = Sourced} = Definition
                            <- Definitions]}.

%% Whether a record kept is encoded/1's; one of no definition is the same
%% either way.
is_encoded(#recorded{definitions = [#definition{form = Form} | _]}) -> is_binary(Form);
is_encoded(#recorded{}) -> false.

%% Whether Bytes, a file's, are the code of the loaded Unit, as the host
%% digests it.
holds_code(Unit, Bytes) ->
    case ern_chunk:md5(Bytes) of
        {ok, Md5} -> erlang:module_loaded(Unit) andalso Unit:module_info(md5) =:= Md5;
        error -> false
    end.

%% Report §11.2: a build's unit's forms, read from its `.erc` at the first
%% request that needs them, kept as a term in a row of the unit's own from
%% then on (row_kept/2), as a unit no file holds keeps its record encoded,
%% so that a request never reads the file again; the forms of all the
%% units a build's requests reach are held so for the node's life, as
%% their units are, and the build bounds them (docs/memory_checks.md). A
%% module the table holds no unit of keeps nothing.
kept(Unit, Recorded) ->
    row_kept(Unit, {{forms, Unit}, Unit, Recorded}),
    Recorded.

%% Report §8.7, §11.2: the units the code of Unit calls, Unit among them:
%% those its row names (loaded/2), and those theirs name, each once. A
%% binding or a foreign declaration a function's reach names is read in
%% one of them, the unit of its module the calling code was compiled
%% against, which is not always the latest a node holds: a shell's build
%% calls its own units, though the session has loaded another version.
-spec called(module()) -> #{module() => true}.
called(Unit) ->
    called([Unit], #{}).

called([], Called) ->
    Called;
called([Unit | Units], Called) when is_map_key(Unit, Called) ->
    called(Units, Called);
called([Unit | Units], Called) ->
    Calls = case lookup({unit, Unit}) of
                [{_, _, {_, _, UnitCalls}}] -> UnitCalls;
                [] -> []
            end,
    called(Calls ++ Units, Called#{Unit => true}).

%% Report §8.7: the first of a reach's bindings, each by its identity,
%% without its value in the run in progress in every unit that holds it,
%% or none: what a peer that lacks a function asks of the bindings its
%% reach names before any of its code crosses (§12.7, The exchange), where
%% no unit of this node runs the function yet. Report §4.6: a constant has
%% its value wherever its form is, which a unit lists with its value
%% (ground/1), evaluated nowhere.
-spec absent_binding([{[atom()], binary()}]) -> {[atom()], binary()} | none.
absent_binding(Bindings) ->
    case [Binding || {QualifiedName, Hash} = Binding <- Bindings,
                     lookup({constant, Hash}) =:= [],
                     not lists:any(fun({_, Holder, {binding, Key}}) ->
                                           ern_rt:binding_value(Holder, Key) =/= absent
                                   end, lookup({binding, QualifiedName, Hash}))] of
        [] -> none;
        [Absent | _] -> Absent
    end.

%% Report §8.7, §11.2: the first of a reach's bindings, each by its
%% identity, without its value in the run in progress as the code of Unit
%% reads it, or none. It is read in the units Unit's code calls (called/1)
%% that hold it, and has its value where each of them has been initialized
%% and gave it one (§8.5), or where one of them lists it as a constant with
%% its value (§4.6, ground/1); one no such unit holds has none here. Nothing
%% is initialized because a peer asked.
-spec absent_binding(module(), [{[atom()], binary()}]) -> {[atom()], binary()} | none.
absent_binding(_Unit, []) ->
    none;
absent_binding(Unit, Bindings) ->
    Called = called(Unit),
    case [Binding || Binding <- Bindings, not has_value(Binding, Called)] of
        [] -> none;
        [Absent | _] -> Absent
    end.

has_value({QualifiedName, Hash}, Called) ->
    lists:any(fun({_, Holder, _}) -> is_map_key(Holder, Called) end, lookup({constant, Hash}))
        orelse held_with_value(QualifiedName, Hash, Called).

held_with_value(QualifiedName, Hash, Called) ->
    case [Row || {_, Holder, _} = Row <- lookup({binding, QualifiedName, Hash}),
                 is_map_key(Holder, Called)] of
        [] -> false;
        Read -> lists:all(fun({_, Holder, {binding, Key}}) ->
                                  ern_rt:binding_value(Holder, Key) =/= absent
                          end, Read)
    end.

%% A foreign declaration's implementations by its qualified name, its
%% segments atoms or text, each the unit of Called that holds it
%% (called/1) with the host's module and function it names (§8.4); none
%% where none of them does.
-spec foreign(#{module() => true}, [atom() | binary()]) -> [{module(), module(), atom()}].
foreign(Called, QualifiedName) ->
    [{Holder, HostModule, HostFunction}
     || {_, Holder, {foreign, HostModule, HostFunction, _, _}}
            <- lookup({foreign, texts(QualifiedName)}),
        is_map_key(Holder, Called)].

%% Report §8.7, §11.2: the declarations of a foreign function by its
%% qualified name, its segments atoms or text, that the units this node
%% keeps a record of record, each with the unit, a #foreign_function{}
%% whose module and function are atoms, or text where the node had no atom
%% of them as the unit's code arrived and linked the call to a fault
%% (ern_arrival), in the order the units were loaded. A unit a file holds
%% has none here: its code holds every declaration it records, which
%% foreign/2 finds.
-spec declared([atom() | binary()]) -> [{module(), #foreign_function{}}].
declared(QualifiedName) ->
    [{Holder, Declaration} || {_, Holder, Declaration} <- lookup({declared, texts(QualifiedName)})].

%% The same, of the units of Called (called/1).
-spec declared(#{module() => true}, [atom() | binary()]) -> [{module(), #foreign_function{}}].
declared(Called, QualifiedName) ->
    [Declared || {Holder, _} = Declared <- declared(QualifiedName), is_map_key(Holder, Called)].

%% A qualified name as text, which a peer gives and atoms the node has
%% name alike.
texts(QualifiedName) ->
    [case Segment of
         _ when is_atom(Segment) -> atom_to_binary(Segment);
         _ -> Segment
     end || Segment <- QualifiedName].

%% Report §8.7, §11.2: the row, among one identity's, of the unit that
%% answers a peer for it. A node holds one identity in several units where
%% a shell started with `--config-dir` holds its build's, loaded at its
%% start and never evaluated, beside the units its loads and its reloads
%% brought, each evaluated.
%%
%% A function's code reads its own unit's bindings, so the unit that
%% answers is one whose initializers have run, the latest loaded of them,
%% as the session uses its latest version; where none has run, the latest
%% loaded, since a function whose reach names no binding runs from any
%% unit, and the reach's check (absent_binding/2) refuses one whose code
%% reads a binding without its value. No other unit is tried where it does.
%% The table is a bag, which keeps one key's rows in the order they were
%% inserted, so the last row is the latest unit loaded.
answering([]) ->
    none;
answering(Rows) ->
    case [Row || {_, Unit, _} = Row <- Rows, ern_rt:is_initialized(Unit)] of
        [] -> lists:last(Rows);
        Initialized -> lists:last(Initialized)
    end.

%% Whether a module a foreign declaration names is on this node: loaded, or
%% where the host loads it from, the host's own or a `.beam` of the load
%% path (§11.2).
-spec present(module()) -> boolean().
present(HostModule) ->
    erlang:module_loaded(HostModule) orelse code:which(HostModule) =/= non_existing.

lookup(Key) ->
    try ets:lookup(?TABLE, Key) catch error:badarg -> [] end.

%%
%% A unit's functions by their names, report §11.1 and §11.2
%%

%% Report §11.1: the function of Unit, and its arity, that holds the
%% definition or the foreign function its qualified name names, as the
%% forms write it (Appendix H), which the unit's '$code'/0 lists, a
%% binding's its getter; none where Unit holds none of that name. A unit's
%% functions are named by their position in it (ern_emitter), so every caller
%% from Erlang by a name finds its function here: the entry point, the
%% shell's input and its program, and a library's function the toolchain
%% calls, `Markdown`'s for `ern doc`; a unit of the toolchain's own is
%% loaded as it is first asked for (ensure_loaded/1). A unit an exchange
%% made names its definitions by their names as text (§12.7), which no
%% caller names: a peer's spawn finds its function by its identity
%% (spawnable/1).
-spec function(module(), [atom()]) -> {atom(), arity()} | none.
function(Unit, QualifiedName) ->
    case ensure_loaded(Unit) =:= {module, Unit}
         andalso erlang:function_exported(Unit, '$code', 0) of
        true ->
            case [{Function, Arity} || {Named, Held} <- Unit:'$code'(), Named =:= QualifiedName,
                                       {Function, Arity} <- held_function(Held)] of
                [Found | _] -> Found;
                [] -> none
            end;
        false ->
            none
    end.

held_function({function, _, Function, Arity, _, _}) -> [{Function, Arity}];
held_function({binding, _, {_, Function}}) -> [{Function, 0}];
held_function({foreign, _, _, Function, Arity}) -> [{Function, Arity}];
held_function(_) -> [].

%% Report Appendix E.21, §11.2: a function of a loaded Unit as a fault's
%% trace names it, by the name the unit's spawn sites write the
%% declaration that holds it (§6.9), which the names its '$code'/0 lists
%% first give by one lookup (ern_emitter:names/3), so that a frame's name
%% costs the same whatever the unit holds (§10). A definition's or a
%% foreign function's function, '$3', is named by its qualified name under
%% the namespace the unit's sites name its declarations under, `Geo.area`,
%% a member's `Geo.Vec.+`, a reload's version's `Counter$2.worker`, and in
%% a shell's session under the session's as it prints, `$Session2.start`.
%% An input's expression, whose name no unit's code holds, is named as its
%% load recorded it, `$Session2.input 3`, read beside the unit's forms in
%% the table (input_name/1), at a cost of what the one input holds, and no
%% form decoded.
%%
%% A top-level binding's initializer, '$3.init', is named as the binding
%% is. A lambda or a local function is named as the top-level declaration
%% it is written in is, `Geo.area`, the frame's line its own, as a spawn
%% site at the same place is (E.21): one lifted to a function of its own,
%% '$3.2', the entry a spawn on a peer starts one by, '$3.2.entry', and a
%% fun the host compiles one to, `-'$3'/1-fun-0-` and `-'$3.init'/0-fun-0-`,
%% alike, and so are the clauses a `match` guard falls through to,
%% '$3.fallthrough1' and '$3.2.fallthrough1' (§5.9). A unit an exchange
%% made names each by the name its code frame gave it, as text, the
%% sender's, `Counter.worker` (§12.7). None for any other function, the
%% unit's '$init'/0 among them, and for a module that is no unit, which
%% keep the host's names.
-spec function_text(module(), atom()) -> string() | none.
function_text(Unit, Function) ->
    case erlang:function_exported(Unit, '$code', 0) andalso Unit:'$code'() of
        [{_, {names, Names}} | _] ->
            case maps:get(defining(atom_to_list(Function)), Names, none) of
                none -> none;
                input -> input_name(Unit);
                Name -> unicode:characters_to_list(Name)
            end;
        _ ->
            none
    end.

%% Report §8.4, Appendix E.21: a function value of a loaded unit as a trace
%% names a frame of it, without a line, since a value carries none: a
%% definition's function by its name, `Geo.area`, a lambda's or a local
%% function's by the top-level declaration it is written in, a binding's
%% among them, `Geo.scale` of `let scale = fn(x : Float) = x * 2.0` and of
%% a lambda inside its value. None for any other, the boundary's wrapper
%% around a function foreign code gave among them, which keeps the host's
%% name (ern_boundary).
-spec value_text(fun()) -> string() | none.
value_text(Function) ->
    case [erlang:fun_info(Function, Item) || Item <- [module, name]] of
        %% a fun's name is [] where the host holds no code for it
        [{module, Unit}, {name, Name}] when is_atom(Name) -> function_text(Unit, Name);
        _ -> none
    end.

%% The function of the definition whose code a function of a unit is, by
%% the function's name: '$3' of '$3', '$3.init', '$3.2', '$3.fallthrough1',
%% '$3.2.entry' and '$3.2.fallthrough1', and of a fun the host compiles in
%% one, -Function/Arity-fun-Index-, or a named one, a receive's wait among
%% them, -Function/Arity-Name/Arity-Index-, Function, the name of a fun
%% where the fun is made in one, holding no `/` before its own; none for
%% any other name.
defining("-" ++ Fun) ->
    case string:split(string:trim(Fun, leading, "-"), "/") of
        [Enclosing, _] -> defining(Enclosing);
        _ -> none
    end;
defining("$" ++ Numbered) ->
    case string:split(Numbered, ".", all) of
        [Number] -> existing_atom("$" ++ Number);
        [Number, _] -> existing_atom("$" ++ Number);
        [Number, _, "entry"] -> existing_atom("$" ++ Number);
        [Number, _, "fallthrough" ++ _] -> existing_atom("$" ++ Number);
        _ -> none
    end;
defining(_) ->
    none.

%% A function's name as the atom the host holds, or none where it holds
%% none, which no unit's function is named by.
existing_atom(Name) ->
    try list_to_existing_atom(Name)
    catch error:badarg -> none
    end.

%% Report §11.2: the name the sites of an input's expression write, which
%% the shell gives as the input runs, so that no unit's code holds it
%% (ern_emitter:site/2): its name as the input's load recorded it beside
%% the expression's form (ern_compile), in the record the table keeps of
%% every unit no file holds, read among the fields kept as terms beside
%% the forms encoded (encoded/1), so that no fault decodes one; none where
%% it keeps none.
input_name(Unit) ->
    case lookup({forms, Unit}) of
        [{_, _, #recorded{definitions = Definitions}}] ->
            case [Name || #definition{qualified_name = QualifiedName, name = Name} <- Definitions,
                          lists:last(QualifiedName) =:= '$input', Name =/= none] of
                [Name | _] -> ern_namespace:text(Name);
                [] -> none
            end;
        _ ->
            none
    end.

%%
%% A unit's name, report §11.2
%%

%% Report §11.2: whether the host holds no code of a unit's name, current
%% or old.
-spec is_free(module()) -> boolean().
is_free(Unit) ->
    not erlang:module_loaded(Unit) andalso not erlang:check_old_code(Unit).

%% Report §11.2: whether the host holds this very code as the unit's
%% current code; bytes whose digest the host cannot take, a `.erc` whose
%% code it will not load (§11), are none it holds.
-spec is_held(module(), binary()) -> boolean().
is_held(Unit, Beam) ->
    erlang:module_loaded(Unit) andalso ern_chunk:md5(Beam) =:= {ok, Unit:module_info(md5)}.

%% Report §11.2: a unit of a name of its own, for a module whose Erlang
%% name the node holds code of, as a reload's version and a compiled module
%% loaded beside another are: the name and `$` and a number,
%% `ern@counter$2`, the first the host holds no code of. The name is
%% measured against the host's limit before it is made an atom (§11.1).
-spec fresh_unit([atom()]) -> {ok, module()} | {error, binary()}.
fresh_unit(Namespace) ->
    fresh_unit(Namespace, 2).

fresh_unit(Namespace, Number) ->
    case version_unit(Namespace, Number) of
        {ok, Unit} ->
            case is_free(Unit) of
                true -> {ok, Unit};
                false -> fresh_unit(Namespace, Number + 1)
            end;
        {error, _} = Error ->
            Error
    end.

%% Report §11.2, Appendix E.28: the same, where a unit the node holds under
%% one of those names may be the one wanted, a unit an earlier load made
%% from the forms Recorded records that Takes takes: the first name, in
%% their order, of such a unit, held, or the host holds no code of, free.
%% The names are a module's versions, walked as a fresh name is; the load's
%% record is encoded once at most, at the first version whose row needs it
%% (made_from/3). The shell asks it of the versions a refused load left.
-spec made_beside([atom()], #recorded{}, fun((module()) -> boolean())) ->
          {free, module()} | {held, module()} | {error, binary()}.
made_beside(Namespace, Recorded, Takes) ->
    beside(Namespace, made(Recorded, Takes), none, 2).

%% The walk of a module's names from the version Number for a unit a load
%% made: Made asked of each unit the host holds, with the load's record
%% encoded, Encoded, or none before any test needed it, answering whether
%% the load made the unit and Encoded as the test left it.
beside(Namespace, Made, Encoded, Number) ->
    case version_unit(Namespace, Number) of
        {ok, Unit} ->
            case is_free(Unit) of
                true ->
                    {free, Unit};
                false ->
                    {IsMade, Encoded1} = case erlang:module_loaded(Unit) of
                                             true -> Made(Unit, Encoded);
                                             false -> {false, Encoded}
                                         end,
                    case IsMade of
                        true -> {held, Unit};
                        false -> beside(Namespace, Made, Encoded1, Number + 1)
                    end
            end;
        {error, _} = Error ->
            Error
    end.

%% The unit of a module's version Number, `ern@counter$2`, or the refusal
%% of a name past the host's limit.
version_unit(Namespace, Number) ->
    Text = ern_namespace:erlang_module_text(Namespace) ++ "$" ++ integer_to_list(Number),
    case length(Text) =< ern_namespace:host_name_limit() of
        true ->
            {ok, list_to_atom(Text)};
        false ->
            What = ["the name of ", ern_namespace:text(Namespace), "'s new unit, `", Text, "`,"],
            {error, unicode:characters_to_binary(
                      ern_namespace:host_name_text(lists:flatten(What), Text))}
    end.

%% Report §11.2, Appendix E.28: the test of a unit for a load whose compiled
%% form records Recorded, given the load's record encoded or none: whether
%% Takes takes the unit and it was made from the same forms, with the
%% record encoded as far as the test needed it.
made(Recorded, Takes) ->
    fun(Unit, Encoded) ->
            case Takes(Unit) of
                true -> made_from(Unit, Recorded, Encoded);
                false -> {false, Encoded}
            end
    end.

%% Report §11.2: whether Unit was made from the forms Recorded records, a
%% load's, given its record encoded, Encoded, or none: a row a unit no file
%% holds keeps encoded compared with the load's record encoded so, which is
%% encoded here where Encoded is none and answered for the next test, so
%% that no form is decoded; a build's unit's, kept as a term or read from
%% its file as kept_forms/1 reads it, compared with Recorded as it is.
made_from(Unit, Recorded, Encoded) ->
    case kept_forms(Unit) of
        {ok, Kept} ->
            case is_encoded(Kept) of
                true ->
                    Load = case Encoded of
                               none -> encoded(Recorded);
                               _ -> Encoded
                           end,
                    {Kept =:= Load, Load};
                false ->
                    {Kept =:= Recorded, Encoded}
            end;
        none ->
            {false, Encoded}
    end.

%% Report §8.7, §11.2, Appendix E.28: the unit a module whose compiled form
%% is Beam, which records Recorded, is placed as on this node, and how it
%% comes, Dependencies being each module it uses with the unit placed for
%% it, in the order its compiled form lists them, or `unknown` where none
%% is placed yet. Code.load places the modules of its reach so
%% (ern_code_load), and the shell the compiled forms it loads (ern_shell),
%% which reads none of what they record before their install: Recorded is
%% then none, and read here only where the host holds other code of the
%% module's Erlang name.
%%
%% held: the node holds the unit, under the module's Erlang name with this
%% very code and each module it uses under its own, or a unit an earlier
%% load made from these very forms linked to the same units, a refused
%% load's among them, which stays loaded (§11.2), so that a module loaded
%% again, unchanged, makes no unit. file: its compiled form loaded as it
%% is, under its Erlang name, where the host holds no code of the name and
%% each module it uses is under its own Erlang name. forms: a unit made
%% from its forms by the back end, linked to the units of the modules it
%% uses, under its Erlang name where the host holds no code of it, and else
%% under a name of its own, `ern@counter$2` (fresh_unit/1). Or the refusal
%% of a name the host does not hold.
%%
%% The units asked whether a load made them from these forms are the name's
%% the host holds other code of, in order, the load's record encoded once
%% at most among them (made_from/3).
-spec placement([atom()], binary(), #recorded{} | none, [{[atom()], module() | unknown}]) ->
          {held | file | forms, module()} | {error, binary()}.
placement(Namespace, Beam, Recorded, Dependencies) ->
    Plain = ern_namespace:erlang_module(Namespace),
    Linked = lists:all(fun({Dependency, Unit}) -> Unit =:= ern_namespace:erlang_module(Dependency)
                       end, Dependencies),
    DependencyUnits = [Unit || {_, Unit} <- Dependencies],
    case {Linked andalso is_held(Plain, Beam), is_free(Plain)} of
        {true, _} ->
            {held, Plain};
        {false, true} when Linked ->
            {file, Plain};
        {false, true} ->
            {forms, Plain};
        {false, false} ->
            Made = made(form_recorded(Recorded, Beam),
                        fun(Unit) -> dependencies(Unit) =:= DependencyUnits end),
            {IsMade, Encoded} = case erlang:module_loaded(Plain) of
                                    true -> Made(Plain, none);
                                    false -> {false, none}
                                end,
            case IsMade of
                true ->
                    {held, Plain};
                false ->
                    case beside(Namespace, Made, Encoded, 2) of
                        {held, Unit} -> {held, Unit};
                        {free, Unit} -> {forms, Unit};
                        {error, _} = Error -> Error
                    end
            end
    end.

%% What the compiled form Beam records, as the caller gives it or, where it
%% gives none, read.
form_recorded(none, Beam) ->
    {ok, Recorded} = ern_canonical:read(Beam),
    Recorded;
form_recorded(Recorded, _Beam) ->
    Recorded.

%% Report §8.5: the units a unit's code depends on, which its '$deps'/0
%% lists, none where it lists none.
dependencies(Unit) ->
    case erlang:function_exported(Unit, '$deps', 0) of
        true -> Unit:'$deps'();
        false -> []
    end.

%%
%% Appendix E.28: the Code module's running and hashes
%%

%% Appendix E.28, report §3.11: Code.running, the processes of this node,
%% the system processes excepted (Appendix E.21), whose stack holds a frame
%% of the definition of Hash, or of a definition of one of its names whose
%% mailbox type has Hash's mailbox type's hash: of the function each unit
%% that holds such a definition runs it by, which its row in the table
%% names (loaded/2), so that a unit the build loaded and one an arrival or
%% a load made of the same definition count alike (§8.7). Its names are
%% those the units that hold Hash list it under, since the call names Hash
%% alone; a definition of one of them is found in the code lists of the
%% units that hold functions under its namespace, a module's every version
%% among them (namespaces/1).
%%
%% A lambda's and a local function's frames are their own functions', '$N.P'
%% or a fun, and no definition's, and so are those of the clauses a guard
%% in their body falls through to, '$N.P.fallthroughK'; a wait of a timed
%% receive written in the definition's own body is the definition's, and
%% so are the clauses a guard there falls through to, '$N.fallthroughK',
%% whose frame is the definition's only one where the match is in its tail
%% (§5.9). A unit's function is one by its name, at one arity, so a frame
%% is matched by its name alone. The scan reads each process's stack once,
%% its input being the node's processes.
%%
%% Appendix E.28, report §10: the host keeps at most the innermost 64
%% frames of a stack, which the runtime sets at its start
%% (ern_rt:run_main/3), and keeps consecutive frames that return to one
%% call as one, so a frame beneath the 64 kept is not seen.
-spec running(binary()) -> [pid()].
running(Hash) ->
    Names = lists:usort([{QualifiedName, Mailbox}
                         || Holder <- holders({hash, Hash}),
                            {QualifiedName, Held, Mailbox} <- listed(Holder), Held =:= Hash,
                            Mailbox =/= none]),
    Hashes = lists:usort([Hash | [Held || {QualifiedName, Mailbox} <- Names,
                                          Unit <- holders({namespace,
                                                           lists:droplast(QualifiedName)}),
                                          {Named, Held, HeldMailbox} <- listed(Unit),
                                          {Named, HeldMailbox} =:= {QualifiedName, Mailbox}]]),
    Functions = #{{Unit, Function} => true
                  || Held <- Hashes,
                     {_, Unit, {function, Function, _, _}} <- lookup({hash, Held})},
    [Pid || map_size(Functions) > 0, Pid <- ern_rt:processes(), runs(Pid, Functions)].

%% Each function Unit's code list names, by its qualified name, with its
%% hash and its mailbox type's.
listed(Unit) ->
    case erlang:function_exported(Unit, '$code', 0) of
        true -> [{QualifiedName, Hash, Mailbox}
                 || {QualifiedName, {function, Hash, _, _, _, Mailbox}} <- Unit:'$code'()];
        false -> []
    end.

%% Whether Pid's stack holds a frame of one of Functions; a process that
%% has ended holds none.
runs(Pid, Functions) ->
    case erlang:process_info(Pid, current_stacktrace) of
        {current_stacktrace, Frames} ->
            lists:any(fun({ErlangModule, Function, _, _}) ->
                              is_map_key(frame_function(ErlangModule, Function), Functions)
                      end, Frames);
        undefined ->
            false
    end.

%% The function a frame is a frame of, by its module and its name. A timed
%% receive's wait written in a definition's own body is a fun the host
%% names -Function/Arity-Wait_N/0-Index- (ern_emitter's wait_prefix/1), and
%% is its function's; the clauses a guard there falls through to,
%% '$N.fallthroughK', are '$N''s (ern_emitter's fallthrough_name/1).
frame_function(Module, Function) ->
    Own = {Module, Function},
    case atom_to_list(Function) of
        "-" ++ Fun ->
            case string:split(Fun, "/") of
                [Enclosing, Rest] ->
                    case string:to_integer(Rest) of
                        {_, "-Wait_" ++ _} ->
                            frame_function(Module, list_to_existing_atom(Enclosing));
                        _ ->
                            Own
                    end;
                _ ->
                    Own
            end;
        "$" ++ Numbered ->
            case string:split(Numbered, ".") of
                [Number, "fallthrough" ++ _] -> {Module, list_to_existing_atom("$" ++ Number)};
                _ -> Own
            end;
        _ ->
            Own
    end.

%% Appendix E.28: Code.hashes, the definitions the compiled module at the
%% path records (§11.1), each its qualified name as text and its hash, the
%% digest in lowercase hexadecimal, in the order of their forms, which is
%% the order the module declares them; a foreign declaration has no hash
%% and no definition (Appendix H). A path that names no file answers
%% `NotFound`, one that names a named pipe, a device or a socket
%% `NotAFile`, unopened, and a file that is no `.erc` of this `ern`, whose
%% interface or forms are of another format or none, `Invalid`; a file the
%% host cannot read answers the host's reason (Appendix E.1).
-spec hashes({'Path', binary()}) -> {'Right', [{binary(), binary()}]} | {'Left', term()}.
hashes({'Path', Path}) ->
    case is_unopened(Path) of
        true -> {'Left', 'NotAFile'};
        false -> read_hashes(Path)
    end.

read_hashes(Path) ->
    case file:read_file(Path) of
        {ok, Bytes} ->
            case {ern_interface:read(Bytes), ern_canonical:read(Bytes)} of
                {{ok, _}, {ok, #recorded{definitions = Definitions}}} ->
                    {'Right', [{unicode:characters_to_binary(ern_namespace:text(QualifiedName)),
                                binary:encode_hex(DefinitionHash, lowercase)}
                               || #definition{qualified_name = QualifiedName,
                                              hash = DefinitionHash} <- Definitions]};
                _ ->
                    {'Left', 'Invalid'}
            end;
        {error, Error} ->
            {'Left', read_error(Error)}
    end.

%% Appendix E.28: whether a path reaches, a link followed, what is neither
%% a regular file nor a directory, a named pipe, a device or a socket,
%% which `load` and `hashes` do not open, since its read may never end.
-spec is_unopened(file:name_all()) -> boolean().
is_unopened(Path) ->
    case file:read_file_info(Path, [raw]) of
        {ok, #file_info{type = Type}} -> Type =/= regular andalso Type =/= directory;
        {error, _} -> false
    end.

%% Appendix E.28, E.1: a path that names no file, one whose directory does
%% not exist or is a file among them, is `NotFound`; any other reason the
%% host gives is its Io.Error.
-spec read_error(atom()) -> term().
read_error(enotdir) -> 'NotFound';
read_error(eisdir) -> 'Invalid';
read_error(Error) -> ern_io:host_error(Error, fun file:format_error/1).

%% Report §8.5, §11.2: the keys a unit's top-level bindings keep their
%% values under, as its '$code'/0 lists them; none for a module that is no
%% unit.
-spec binding_keys(module()) -> [term()].
binding_keys(Unit) ->
    case erlang:function_exported(Unit, '$code', 0) of
        true -> [Key || {_, {binding, _, Key}} <- Unit:'$code'()];
        false -> []
    end.

%%
%% The host's limits, report §11.2
%%

%% Report §11.2: the lines a load gives of the host's limits, one for each
%% limit the host's use has reached four fifths of, said once in the
%% runtime's life. The host gives its counts of module names, export
%% entries and lambdas only in its system information, a text of its whole
%% state that costs more than a small unit's compile (counts/0), so the
%% runtime does not read it at each load: it keeps a sum of each, from the
%% host's own read at the first load, adding what each unit it loads adds
%% (summed/1), and reads the atoms, which the host counts cheaply, at each
%% load.
%%
%% Where a sum, or the atoms, reach four fifths of a limit, the runtime
%% reads the host's counts, says the line of each the host's own count has
%% brought there, so that no line is said on a sum, and takes the host's
%% counts as its sums from then on; a count said is compared no more. A sum
%% leaves out what the runtime did not load, a host module loaded on its
%% own among it, so a line can come a little late, never early.
-spec nearing() -> [binary()].
nearing() ->
    ensure(),
    confirmed(estimated(), fun counts/0).

%% The same, the host's counts being Counts.
-spec nearing([count()]) -> [binary()].
nearing(Counts) ->
    ensure(),
    confirmed(Counts, fun() -> Counts end).

%% The lines of the counts the host's own, read by Read, has brought to
%% four fifths, where Estimated brings one there not said before.
confirmed(Estimated, Read) ->
    Said = [HostTable || {HostTable, _, _} <- Estimated, ets:member(?TABLE, {said, HostTable})],
    case nearing(Estimated, Said) of
        [] ->
            [];
        _ ->
            Counts = Read(),
            rebased(Counts),
            Near = nearing(Counts, Said),
            true = ets:insert(?TABLE, [{{said, HostTable}} || HostTable <- Near]),
            [line(HostTable, Entries, Limit) || {HostTable, Entries, Limit} <- Counts,
                                                 lists:member(HostTable, Near)]
    end.

%% The limits of Counts the host's use has reached four fifths of, but
%% those Said already.
-spec nearing([count()], [host_table()]) -> [host_table()].
nearing(Counts, Said) ->
    [HostTable || {HostTable, Entries, Limit} <- Counts, 5 * Entries >= 4 * Limit,
                  not lists:member(HostTable, Said)].

%% The sums of the host's counts the runtime keeps, none before the first
%% load, and the host's count of its atoms.
estimated() ->
    [Sum || HostTable <- [module_names, exports, lambdas], Sum <- ets:lookup(?SUMS, HostTable)]
        ++ [{atoms, erlang:system_info(atom_count), erlang:system_info(atom_limit)}].

%% Report §11.2: what a unit adds to the host's counts, at most, added to
%% their sums: a module name; an export entry for each function its export
%% table names and each its import table names, which the host makes where
%% none is yet; and a function entry for each lambda its table of lambdas
%% names, each table's count the first word of its chunk. The sums are the
%% host's own counts at the first load, which counts that unit.
summed(Beam) ->
    case ets:member(?SUMS, module_names) of
        false ->
            rebased(counts());
        true ->
            {ok, {_, Chunks}} = beam_lib:chunks(Beam, ["ExpT", "ImpT", "FunT"],
                                                [allow_missing_chunks]),
            [Exports, Imports, Lambdas] = [case Chunk of
                                               <<Count:32, _/binary>> -> Count;
                                               missing_chunk -> 0
                                           end || {_, Chunk} <- Chunks],
            _ = [ets:update_counter(?SUMS, HostTable, {2, Added})
                 || {HostTable, Added} <- [{module_names, 1}, {exports, Exports + Imports},
                                           {lambdas, Lambdas}]],
            ok
    end.

%% The host's counts taken as the sums.
rebased(Counts) ->
    true = ets:insert(?SUMS, [Count || {HostTable, _, _} = Count <- Counts, HostTable =/= atoms]),
    ok.

-spec line(host_table(), non_neg_integer(), pos_integer()) -> binary().
line(HostTable, Entries, Limit) ->
    iolist_to_binary(io_lib:format("the host has used ~B of its ~B ~s, which it never gives back",
                                   [Entries, Limit, text(HostTable)])).

text(module_names) -> "module names";
text(exports) -> "export entries";
text(lambdas) -> "lambdas";
text(atoms) -> "atoms".

%% Each of the host's limits with how much of it the host has used. The
%% atoms the host counts in functions of its own; the module names, the
%% export entries and the lambdas it reports only in its system
%% information, each an index table, as its crash dumps show them, with
%% its `limit` and its `entries`. The information is read once for the
%% three.
-spec counts() -> [count()].
counts() ->
    Information = erlang:system_info(info),
    [indexed(module_names, <<"module_code">>, Information),
     indexed(exports, <<"export_staged_index">>, Information),
     indexed(lambdas, <<"fun_staged_index">>, Information),
     {atoms, erlang:system_info(atom_count), erlang:system_info(atom_limit)}].

indexed(HostTable, Name, Information) ->
    [_, After] = binary:split(Information, <<"=index_table:", Name/binary, "\n">>),
    [Section | _] = binary:split(After, <<"\n=">>),
    Fields = maps:from_list([{Field, Value}
                             || Line <- binary:split(Section, <<"\n">>, [global, trim]),
                                [Field, Value] <- [binary:split(Line, <<": ">>)]]),
    #{<<"entries">> := Entries, <<"limit">> := Limit} = Fields,
    {HostTable, binary_to_integer(Entries), binary_to_integer(Limit)}.

%%
%% The table
%%

%% The table, made at its first use by a process of its own that holds it
%% for the host's life; where two make it at once, the second finds it
%% made.
ensure() ->
    case ets:whereis(?TABLE) of
        undefined -> made();
        _ -> ok
    end.

made() ->
    Caller = erlang:self(),
    {Holder, MonitorRef} = erlang:spawn_monitor(fun() -> hold(Caller) end),
    %% report §8.6: the holder is no process the look reads, so the wait
    %% is inside foreign code for it
    ern_rt:entered_foreign(),
    try
        receive
            {Holder, made} -> erlang:demonitor(MonitorRef, [flush]), ok;
            {'DOWN', MonitorRef, process, Holder, _} -> ok
        end
    after
        ern_rt:left_foreign()
    end.

%% The holder waits for nothing: the tables are its owner's, and live as
%% long as it does, which is the host's life; the sums' first, so that the
%% code table's being there says both are.
hold(Caller) ->
    try
        ?SUMS = ets:new(?SUMS, [named_table, public, set, {write_concurrency, true}]),
        ets:new(?TABLE, [named_table, public, bag, {read_concurrency, true}])
    of
        ?TABLE ->
            Caller ! {erlang:self(), made},
            receive after infinity -> ok end
    catch
        error:badarg -> ok
    end.
