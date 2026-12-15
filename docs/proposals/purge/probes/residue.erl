%% What a delete and a purge never give back. One unit is made N times
%% under N names by the back end (ern_compile:from_compiled/7), each loaded,
%% called, deleted and purged; the host's code memory, atom count and
%% total memory are read before and after, once the code memory has
%% stopped falling after the last purge. What is left, divided by N, is
%% what each distinct unit costs the host for its life. Run from the
%% repository's root:
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'residue:main(["build/libs/http/http.erc", "200"])' -s init stop
%% and again/1, `residue:again(["<an .erc>", "200"])`, the same unit under
%% its own name N times, which leaves nothing more behind.
-module(residue).
-export([main/1, again/1]).

again([File, Count]) ->
    {ok, Beam} = file:read_file(File),
    {ok, {Unit, Stripped}} = beam_lib:strip(Beam),
    Cycle = fun() ->
                    {module, Unit} = code:load_binary(Unit, "r", Stripped),
                    _ = Unit:module_info(md5),
                    true = code:delete(Unit),
                    false = code:purge(Unit)
            end,
    Cycle(),
    Code0 = settled(),
    [Cycle() || _ <- lists:seq(1, list_to_integer(Count))],
    io:format("~s more cycles of one unit under its own name: code ~p bytes more~n",
              [Count, settled() - Code0]),
    ok.

main([File, Count]) ->
    N = list_to_integer(Count),
    {ok, Beam} = file:read_file(File),
    Interfaces = ern_prelude:stdlib_interfaces()
        ++ [I || D <- ["build/libs"], F <- filelib:wildcard(filename:join(D, "**/*.erc")),
                 {ok, B} <- [file:read_file(F)], {ok, #{interface := I}} <- [ern_interface:read(B)]],
    Prelude = ern_typecheck:held_prelude_env(),
    {ok, Chunk} = ern_interface:read(Beam),
    {ok, Recorded} = ern_canonical:read(Beam),
    Made = [begin
                Unit = list_to_atom("ern@residue$" ++ integer_to_list(K)),
                {ok, M} = ern_compile:from_compiled(Beam, Chunk, Recorded, Unit, Interfaces,
                                                    Prelude, #{}),
                {ok, {Unit, Stripped}} = beam_lib:strip(M),
                {Unit, Stripped}
            end || K <- lists:seq(1, N)],
    [{Unit1, Stripped1} | _] = Made,
    {module, Unit1} = code:load_binary(Unit1, "r", Stripped1),
    Loaded = erlang:memory(code),
    true = code:delete(Unit1), false = code:purge(Unit1),
    erlang:garbage_collect(),
    Code0 = settled(), Atoms0 = erlang:system_info(atom_count),
    io:format("one unit loaded: ~p bytes of code~n", [Loaded - Code0]),
    lists:foreach(fun({Unit, Stripped}) ->
                          {module, Unit} = code:load_binary(Unit, "r", Stripped),
                          _ = Unit:module_info(md5),
                          true = code:delete(Unit),
                          false = code:purge(Unit)
                  end, tl(Made)),
    Code1 = settled(), Atoms1 = erlang:system_info(atom_count),
    io:format("~p more units loaded, deleted and purged: code ~p bytes more, ~p a unit; "
              "atoms ~p more, ~p a unit~n",
              [N - 1, Code1 - Code0, (Code1 - Code0) div (N - 1),
               Atoms1 - Atoms0, (Atoms1 - Atoms0) div (N - 1)]),
    ok.

%% The code memory once it has not fallen over ten reads a millisecond
%% apart, the literal area collector's work done.
settled() ->
    settled(erlang:memory(code), 0).

settled(Code, 10) ->
    Code;
settled(Code, Same) ->
    receive after 1 -> ok end,
    case erlang:memory(code) of
        Code -> settled(Code, Same + 1);
        Lower when Lower < Code -> settled(Lower, 0);
        Higher -> settled(Higher, 0)
    end.
