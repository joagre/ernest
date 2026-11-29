%% Whether a delete and a purge give memory back, and how much against what
%% a unit costs the node beside its code. For each `.erc`: the host's code
%% memory and atom count before a load, after it, and after a delete and a
%% purge; and the forms the unit records, as the code table keeps them for
%% a unit no file holds (a decoded term in an ETS row), and as the encoded
%% chunk would be kept (a binary in an ETS row). Run from the repository's
%% root:
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'freed:main(["build/libs/http/http.erc", ...])' -s init stop
-module(freed).
-export([main/1]).

main(Files) ->
    io:format("~-16s ~9s ~9s ~7s ~7s ~10s ~10s~n",
              ["unit", "code+", "code-", "atoms+", "atoms-", "forms_ets", "chunk_ets"]),
    [one(File) || File <- Files],
    io:format("this host: ~p bytes in all, ~p of them code~n",
              [erlang:memory(total), erlang:memory(code)]),
    ok.

one(File) ->
    {ok, Beam} = file:read_file(File),
    {ok, {Unit, Stripped}} = beam_lib:strip(Beam),
    erlang:garbage_collect(),
    Code0 = erlang:memory(code), Atoms0 = erlang:system_info(atom_count),
    {module, Unit} = code:load_binary(Unit, File, Stripped),
    Code1 = erlang:memory(code), Atoms1 = erlang:system_info(atom_count),
    true = code:delete(Unit),
    false = code:purge(Unit),
    Code2 = erlang:memory(code), Atoms2 = erlang:system_info(atom_count),
    {ok, Recorded} = ern_canonical:read(Beam),
    Name = binary_to_list(ern_canonical:chunk_name()),
    {ok, {_, [{_, Chunk}]}} = beam_lib:chunks(Beam, [Name]),
    io:format("~-16s ~9w ~9w ~7w ~7w ~10w ~10w~n",
              [lists:last(string:split(atom_to_list(Unit), "@", trailing)),
               Code1 - Code0, Code1 - Code2, Atoms1 - Atoms0, Atoms1 - Atoms2,
               in_ets(Recorded), in_ets(Chunk) + byte_size(Chunk)]).

%% What a row holding Term takes in an ETS table, in bytes; a binary's own
%% bytes are off the table, and counted by the caller.
in_ets(Term) ->
    Table = ets:new(t, [set]),
    Empty = ets:info(Table, memory),
    true = ets:insert(Table, {key, Term}),
    Bytes = (ets:info(Table, memory) - Empty) * erlang:system_info(wordsize),
    ets:delete(Table),
    Bytes.
