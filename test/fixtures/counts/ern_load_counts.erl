%% Report §11.2: what a shell's `:load` decodes, prepares for loading, reads,
%% lexes and hashes, counted by the host's call trace of every process of
%% the node the shell runs on, for ern_shell_tests'
%% load_reads_each_module_once. The shell loads it by `--libs-dir`, and
%% its prompt calls it through two `foreign fn`s.
-module(ern_load_counts).

-export([counting/1, counted/0]).

-include_lib("checker/include/ern_types.hrl").

%% Counting begun, of the load that follows, whose sources lie in the
%% directory Root. The standard library's interfaces, with what is held of
%% them, are let go first, so that the load takes them as the first load of
%% a job does.
-spec counting(binary()) -> 'Unit'.
counting(Root) ->
    Stdlib = [Namespace || #interface{namespace = Namespace} <- ern_prelude:stdlib_interfaces()],
    _ = ern_prelude:set_stdlib_directory(ern_prelude:stdlib_directory()),
    Tracer = spawn(fun() -> tracing(#{}) end),
    Session = trace:session_create(?MODULE, Tracer, []),
    persistent_term:put(?MODULE, {Session, Tracer, unicode:characters_to_list(Root), Stdlib}),
    [1 = trace:function(Session, Function, true, [Where]) || {Function, Where} <- traced()],
    _ = trace:process(Session, all, true, [call]),
    _ = trace:process(Session, Tracer, false, [call]),
    'Unit'.

%% What was counted since counting/1, a line each, `count Kind Name N`: each
%% module's interface chunk and canonical chunk decoded, by its unit; its
%% code prepared for loading, by the unit it is prepared as; each source of
%% the directory read and lexed, by its file's name; and the standard
%% library's hash, `stdlib`, as many times as each of its interfaces was
%% hashed.
-spec counted() -> binary().
counted() ->
    {Session, Tracer, Root, Stdlib} = persistent_term:get(?MODULE),
    _ = trace:session_destroy(Session),
    Tracer ! {counted, self()},
    Counts = receive {counts, Taken} -> Taken end,
    Sources = maps:from_list([{erlang:phash2(Bytes), File}
                              || File <- filelib:wildcard("*.ern", Root),
                                 {ok, Bytes} <- [file:read_file(filename:join(Root, File))]]),
    Lines = [{Kind, Name, Count}
             || {Kind, Key} := Count <- Counts,
                Name <- named(Kind, Key, Sources, Stdlib)],
    Hashed = lists:usort([Count || {hashed, _, Count} <- Lines]),
    Shown = [Line || {Kind, _, _} = Line <- Lines, Kind =/= hashed]
            ++ [{hashed, stdlib, Count} || Count <- Hashed],
    unicode:characters_to_binary([io_lib:format("count ~ts ~ts ~b~n", [Kind, Name, Count])
                                  || {Kind, Name, Count} <- lists:sort(Shown)]).

traced() ->
    [{{ern_interface, read, 1}, global},
     {{ern_canonical, read, 1}, global},
     {{erlang, prepare_loading, 2}, global},
     {{ern_shell, source_read, 2}, local},
     {{ern_lexer, tokenize, 2}, global},
     {{ern_interface, hash, 1}, global}].

tracing(Counts) ->
    receive
        {trace, _, call, {Module, Function, Arguments}} ->
            Key = key(Module, Function, Arguments),
            tracing(maps:update_with(Key, fun(Count) -> Count + 1 end, 1, Counts));
        {counted, From} ->
            From ! {counts, Counts}
    end.

key(ern_interface, read, [Beam]) -> {decoded_interface, unit(Beam)};
key(ern_canonical, read, [Beam]) -> {decoded_canonical, unit(Beam)};
key(erlang, prepare_loading, [Unit, _]) -> {prepared, Unit};
key(ern_shell, source_read, [_, File]) -> {read, filename:basename(File)};
key(ern_lexer, tokenize, [Text, _]) -> {lexed, erlang:phash2(Text)};
key(ern_interface, hash, [#interface{namespace = Namespace}]) -> {hashed, Namespace}.

%% The name a count is shown by, none for a text lexed that is no source
%% of the directory and for a hash of any other interface than the
%% standard library's.
named(lexed, Hash, Sources, _Stdlib) ->
    [File || #{Hash := File} <- [Sources]];
named(hashed, Namespace, _Sources, Stdlib) ->
    [stdlib || lists:member(Namespace, Stdlib)];
named(_Kind, Name, _Sources, _Stdlib) ->
    [Name].

unit(Beam) ->
    {ok, {Unit, _}} = beam_lib:chunks(Beam, []),
    Unit.
