%% What a version of a module shares with the one before, over a module's
%% committed history, each version built by today's compiler. A history is
%% a directory of versions in order, `001`, `002` and on, each holding the
%% module's `.erc` under `build` where that version still compiles. Made
%% and run from the repository's root:
%%
%%   path=src/libs/http/http.ern; out=$D/http; k=0
%%   for commit in $(git log --reverse --format=%h -- $path); do
%%       k=$((k + 1)); dir=$out/$(printf %03d $k); mkdir -p $dir
%%       git show $commit:$path > $dir/$(basename $path)
%%       bin/ern build --source-root $dir --build-root $dir/build $dir/$(basename $path)
%%   done
%%   erlc -I src/toolchain -o $D shared.erl
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'shared:main(["'$D'/http", ...])' -s init stop
%%
%% For each history, over each pair of versions whose commits follow one
%% another and both compile:
%%   held     the later version's definitions whose hash the earlier one
%%            holds, by count and by the bytes of their entries in the row
%%            the code table keeps (ern_code:encoded/1);
%%   same     of those, the ones whose entry is the same bytes;
%%   moved    of those, the ones whose entry is the same once each line is
%%            counted from the definition's first.
%% And over every version that compiles, as a node that loaded each would
%% hold them:
%%   code     what the loads take of the host's code memory, each version
%%            loaded in a host of its own;
%%   row      the rows as the code table keeps them, measured as freed.erl
%%            measures one;
%%   entries  of that, the definitions' entries, each a definition's form
%%            and its form with the source's lines as one compressed
%%            binary; the rest of a row is the fields kept as terms;
%%   sourced  the entries were each the form with the lines alone, the
%%            form being it stripped (ern_canonical:stripped/1), which the
%%            probe checks of every definition;
%%   lines    the lines and columns alone, in the form's order;
%%   by hash  the entries with each form kept once by its hash, and every
%%            version's lines beside it;
%%   by entry the entries each the form with its lines counted from the
%%            definition's first, kept once where the hash and those lines
%%            are the same, and a word a definition a version for its
%%            first line.
%% Each of the last three with what it returns of code and row.
%%
%% And largest/1, `shared:largest(["build/libs/http/http.erc"])`: what a
%% reader of a unit's largest definition pays, the median of 31 runs in
%% microseconds, for the entry as kept, decoded, and for the form with the
%% lines alone, decoded and then stripped for the form.
-module(shared).
-export([main/1, largest/1]).

-include_lib("checker/include/ern_canonical.hrl").

%% A definition of a version as the measures read it: its hash, its entry
%% as the row keeps it, its form, its form with the lines alone and with
%% each line counted from its first, and its lines alone, each encoded.
-record(entry, {hash, kept, form, sourced, moved, lines}).

%% A version: its number in the history, its definitions, what its row
%% takes in the code table, and its file.
-record(version, {number, entries, row, file}).

-spec main([string()]) -> ok.
main(Histories) ->
    lists:foreach(fun history/1, Histories).

-spec largest([string()]) -> ok.
largest([File]) ->
    {ok, Beam} = file:read_file(File),
    {ok, #recorded{definitions = Definitions}} = ern_canonical:read(Beam),
    {_, Kept, Alone} = lists:max([{byte_size(encoded({Form, Sourced})),
                                   encoded({Form, Sourced}), encoded(Sourced)}
                                  || #definition{form = Form, sourced = Sourced} <- Definitions]),
    io:format("as kept: ~p bytes, decoded in ~p; the lines alone: ~p bytes, decoded and "
              "stripped in ~p~n",
              [byte_size(Kept), median(fun() -> binary_to_term(Kept) end),
               byte_size(Alone),
               median(fun() -> ern_canonical:stripped(binary_to_term(Alone)) end)]).

median(Run) ->
    lists:nth(16, lists:sort([element(1, timer:tc(Run)) || _ <- lists:seq(1, 31)])).

history(Directory) ->
    Versions = [version(list_to_integer(filename:basename(Version)), File)
                || Version <- lists:sort(filelib:wildcard(filename:join(Directory, "*"))),
                   [File | _] <- [filelib:wildcard(filename:join(Version, "build/**/*.erc"))]],
    Pairs = [{Earlier, Later}
             || {#version{number = Number, entries = Earlier},
                 #version{number = Next, entries = Later}}
                    <- lists:zip(lists:droplast(Versions), tl(Versions)),
                Next =:= Number + 1],
    Compared = [compared(Earlier, Later) || {Earlier, Later} <- Pairs],
    [Count, Held, Bytes, HeldBytes, Same, Moved] =
        [lists:sum([element(Index, Pair) || Pair <- Compared]) || Index <- lists:seq(1, 6)],
    io:format("~n~s: ~p versions compile, ~p pairs~n",
              [filename:basename(Directory), length(Versions), length(Pairs)]),
    io:format("  held     ~p of ~p definitions, ~s; ~s of the row's bytes; "
              "the least pair ~s~n",
              [Held, Count, share(Held, Count), share(HeldBytes, Bytes),
               share(lists:min([{HeldOne / max(CountOne, 1), HeldOne, CountOne}
                                || {CountOne, HeldOne, _, _, _, _} <- Compared]))]),
    io:format("  same     ~p of the ~p held, ~s~n", [Same, Held, share(Same, Held)]),
    io:format("  moved    ~p of the ~p held, ~s~n", [Moved, Held, share(Moved, Held)]),
    All = lists:append([Entries || #version{entries = Entries} <- Versions]),
    Code = lists:sum([code(File) || #version{file = File} <- Versions]),
    Row = lists:sum([RowBytes || #version{row = RowBytes} <- Versions]),
    Entries = total(#entry.kept, All),
    Sourced = total(#entry.sourced, All),
    ByHash = total(#entry.form, lists:ukeysort(#entry.hash, All)) + total(#entry.lines, All),
    ByEntry = total(#entry.moved,
                    lists:usort(fun(One, Other) ->
                                        {One#entry.hash, One#entry.moved}
                                            =< {Other#entry.hash, Other#entry.moved}
                                end, All))
        + length(All) * erlang:system_info(wordsize),
    io:format("  code     ~p~n  row      ~p, ~s of code and row~n  entries  ~p~n",
              [Code, Row, share(Row, Code + Row), Entries]),
    io:format("  lines    ~p~n", [total(#entry.lines, All)]),
    lists:foreach(fun({Name, Shared}) ->
                          io:format("  ~-8s ~p, which returns ~s of code and row~n",
                                    [Name, Shared, share(Entries - Shared, Code + Row)])
                  end, [{"sourced", Sourced}, {"by hash", ByHash}, {"by entry", ByEntry}]).

%% A version read from its compiled form: its definitions, each form
%% checked to be its form with the lines, stripped, and what its row takes
%% in the code table, as freed.erl measures it: the record with each
%% definition's entry in its form, in a table, and the bytes of the
%% binaries past 64, which are off the table.
version(Number, File) ->
    {ok, Beam} = file:read_file(File),
    {ok, #recorded{definitions = Definitions} = Recorded} = ern_canonical:read(Beam),
    Entries = [begin
                   Form = ern_canonical:stripped(Sourced),
                   #entry{hash = Hash, kept = encoded({Form, Sourced}), form = encoded(Form),
                          sourced = encoded(Sourced), moved = moved(Sourced),
                          lines = encoded(lines(Sourced))}
               end || #definition{hash = Hash, form = Form, sourced = Sourced} <- Definitions],
    Kept = Recorded#recorded{
             definitions = [Definition#definition{form = Entry, sourced = none}
                            || {Definition, #entry{kept = Entry}}
                                   <- lists:zip(Definitions, Entries)]},
    Table = ets:new(row, [set]),
    Empty = ets:info(Table, memory),
    true = ets:insert(Table, {key, Kept}),
    InTable = (ets:info(Table, memory) - Empty) * erlang:system_info(wordsize),
    ets:delete(Table),
    #version{number = Number, entries = Entries, file = File,
             row = InTable + lists:sum([byte_size(Entry) || #entry{kept = Entry} <- Entries,
                                                            byte_size(Entry) > 64])}.

%% A pair of versions: the later one's definitions, those the earlier one
%% holds by hash, the bytes of each in the row, and of those held, the
%% entries that are the same bytes and the same once the lines are moved.
compared(Earlier, Later) ->
    Before = #{Hash => Entry || #entry{hash = Hash} = Entry <- Earlier},
    Held = [{Entry, maps:get(Entry#entry.hash, Before)}
            || Entry <- Later, is_map_key(Entry#entry.hash, Before)],
    {length(Later), length(Held),
     total(#entry.kept, Later), total(#entry.kept, [Entry || {Entry, _} <- Held]),
     length([same || {#entry{kept = Kept}, #entry{kept = Kept}} <- Held]),
     length([same || {#entry{moved = Moved}, #entry{moved = Moved}} <- Held])}.

total(Field, Entries) ->
    lists:sum([byte_size(element(Field, Entry)) || Entry <- Entries]).

encoded(Term) ->
    term_to_binary(Term, [compressed]).

%% Each line and column of a form with its source woven in, in its order.
lines({'$at', {Line, Column, _}, Node}) ->
    [{Line, Column} | lines(Node)];
lines(Term) when is_tuple(Term) ->
    lines(tuple_to_list(Term));
lines([Head | Tail]) ->
    lines(Head) ++ lines(Tail);
lines(_) ->
    [].

%% A form with its source woven in, each line counted from the first of
%% them, encoded; where it holds no line, as it is.
moved(Sourced) ->
    case lines(Sourced) of
        [] -> encoded(Sourced);
        Lines -> encoded(moved(Sourced, lists:min([Line || {Line, _} <- Lines])))
    end.

moved({'$at', {Line, Column, Name}, Node}, First) ->
    {'$at', {Line - First, Column, Name}, moved(Node, First)};
moved(Term, First) when is_tuple(Term) ->
    list_to_tuple(moved(tuple_to_list(Term), First));
moved([Head | Tail], First) ->
    [moved(Head, First) | moved(Tail, First)];
moved(Term, _) ->
    Term.

%% What a version's load takes of the code memory of a host that never
%% held its name, the binary stripped as a load of it is measured in
%% freed.erl.
code(File) ->
    {ok, Beam} = file:read_file(File),
    {ok, {Unit, Stripped}} = beam_lib:strip(Beam),
    {ok, Peer, _} = peer:start(#{connection => standard_io}),
    Before = peer:call(Peer, erlang, memory, [code]),
    {module, Unit} = peer:call(Peer, code, load_binary, [Unit, "shared", Stripped]),
    After = peer:call(Peer, erlang, memory, [code]),
    peer:stop(Peer),
    After - Before.

share({_, Held, Count}) ->
    share(Held, Count).

share(_, 0) ->
    "none";
share(Part, Whole) ->
    io_lib:format("~.1f%", [100 * Part / Whole]).
