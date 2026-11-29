%% What a reader of a unit's forms pays where the code table keeps them
%% encoded, against what it pays today. For each `.erc`, in a table made as
%% the code table is, the median of 31 runs in a process of its own, in
%% microseconds:
%%   term     today's read, the row's decoded term copied out of the table;
%%   decode   the row's encoded chunk read and decoded by the host;
%%   plain    the same term decoded from its bytes uncompressed, which
%%            tells the inflation from the building of the term;
%%   checked  the chunk decoded as a file's is, as data alone
%%            (ern_chunk:term/1), which a build's unit pays today at the
%%            first request for its forms;
%%   encode   a unit's record encoded, which an arrival's load would pay,
%%            its compiled form carrying no chunk;
%%   same     today's test of a load's forms against a unit's, where they
%%            are the same: the term copied out and compared;
%%   bytes    that test over the encoded chunks.
%% And the record kept with each definition's form and sourced form as one
%% compressed binary, its other fields terms, as the code table keeps it
%% (ern_code:loaded/3): `apart`, what its row takes in
%% the table, the binaries with it, against `as_term`, today's, and
%% `encoded`, the chunk's; `compact`, the making of it, which a load pays;
%% and `largest`, the decode of the largest definition's, in microseconds.
%% Run from the repository's root:
%%
%%   erlc -I src/toolchain -o $D decode.erl
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'decode:main(["build/libs/http/http.erc", ...])' -s init stop
%%
%% And again/1, `decode:again(["build/stdlib", "build/libs", ...])`: of
%% every `.erc` under the directories, how many records, encoded again in
%% this host, give the bytes of their file's chunk, which the test over
%% the bytes rests on.
-module(decode).
-export([main/1, again/1]).

-include_lib("checker/include/ern_canonical.hrl").

-define(RUNS, 31).

main(Files) ->
    io:format("~-16s ~9s ~8s ~7s ~7s ~7s ~7s ~7s ~7s ~7s ~8s ~7s ~7s~n",
              ["unit", "as_term", "encoded", "term", "decode", "plain", "checked", "encode",
               "same", "bytes", "apart", "compact", "largest"]),
    [one(File) || File <- Files],
    ok.

again(Dirs) ->
    Files = lists:append([filelib:wildcard(filename:join(Dir, "**/*.erc")) || Dir <- Dirs]),
    Alike = [File || File <- Files,
                     {ok, Beam} <- [file:read_file(File)],
                     {ok, Recorded} <- [ern_canonical:read(Beam)],
                     {ok, ern_canonical:encode(Recorded)}
                         =:= ern_chunk:read(Beam, ern_canonical:chunk_name())],
    io:format("~p of ~p records encode again to their file's chunk~n",
              [length(Alike), length(Files)]),
    ok.

one(File) ->
    {ok, Beam} = file:read_file(File),
    {ok, {Unit, _}} = beam_lib:md5(Beam),
    {ok, Recorded} = ern_canonical:read(Beam),
    {ok, Chunk} = ern_chunk:read(Beam, ern_canonical:chunk_name()),
    Other = binary:copy(Chunk),
    Plain = term_to_binary(Recorded),
    Compact = compact(Recorded),
    Apart = [Forms || #definition{form = Forms} <- Compact#recorded.definitions],
    Largest = lists:last(lists:sort(fun(A, B) -> byte_size(A) =< byte_size(B) end, Apart)),
    Table = ets:new(t, [public, bag, {read_concurrency, true}]),
    true = ets:insert(Table, [{{forms, term}, Unit, Recorded}, {{forms, bytes}, Unit, Chunk}]),
    Term = fun() -> [{_, _, Held}] = ets:lookup(Table, {forms, term}), Held end,
    Bytes = fun() -> [{_, _, Held}] = ets:lookup(Table, {forms, bytes}), Held end,
    Row = [median(Term),
           median(fun() -> {_, Decoded} = binary_to_term(Bytes()), Decoded end),
           median(fun() -> binary_to_term(Plain) end),
           median(fun() -> {ok, {_, Decoded}} = ern_chunk:term(Bytes()), Decoded end),
           median(fun() -> ern_canonical:encode(Recorded) end),
           median(fun() -> true = Term() =:= Recorded end),
           median(fun() -> true = Bytes() =:= Other end),
           in_table(Compact) + lists:sum([byte_size(Forms) || Forms <- Apart,
                                                           byte_size(Forms) > 64]),
           median(fun() -> compact(Recorded) end),
           median(fun() -> binary_to_term(Largest) end)],
    io:format("~-16s ~9w ~8w ~7w ~7w ~7w ~7w ~7w ~7w ~7w ~8w ~7w ~7w~n",
              [lists:last(string:split(atom_to_list(Unit), "@", trailing)),
               erts_debug:flat_size(Recorded) * erlang:system_info(wordsize), byte_size(Chunk)
               | Row]),
    ets:delete(Table).

%% A unit's record with each definition's form and sourced form as one
%% compressed binary.
compact(#recorded{definitions = Definitions} = Recorded) ->
    Recorded#recorded{definitions = [Definition#definition{
                                       form = term_to_binary({Form, Sourced}, [compressed]),
                                       sourced = none}
                                     || #definition{form = Form, sourced = Sourced} = Definition
                                            <- Definitions]}.

%% What a row holding Term takes in a table, in bytes; a binary past 64
%% bytes is off the table, and counted by the caller.
in_table(Term) ->
    Table = ets:new(t, [set]),
    Empty = ets:info(Table, memory),
    true = ets:insert(Table, {key, Term}),
    Bytes = (ets:info(Table, memory) - Empty) * erlang:system_info(wordsize),
    ets:delete(Table),
    Bytes.

%% The median time of ?RUNS runs of Work, after one that is not counted, in
%% a process of its own, so that no measure rests on the heap another left.
median(Work) ->
    {Pid, Monitor} = spawn_monitor(fun() ->
                                           Work(),
                                           Times = [element(1, timer:tc(Work))
                                                    || _ <- lists:seq(1, ?RUNS)],
                                           exit({median, lists:nth(?RUNS div 2 + 1,
                                                                   lists:sort(Times))})
                                   end),
    receive {'DOWN', Monitor, process, Pid, {median, Time}} -> Time end.
