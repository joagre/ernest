%% Where a unit made again from its recorded forms differs from the build's,
%% for a unit whose md5 remade_md5 found changed: its functions' names and
%% order, its `FunT` chunk, and each function whose instructions differ once
%% the labels, the lines and each fun's digest are left out, with the first
%% instructions that differ in the first of them. Run from the repository's
%% root:
%%
%%   erlc -o $D remade_diff.erl
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'remade_diff:main(["build/libs/http/http.erc", "build/libs"])' -s init stop
%%
%% The first argument is the unit's `.erc`, and each other a directory of
%% `.erc` files whose interfaces the remake is given beside the standard
%% library's.
%%
%% A fun's entry in `FunT` ends in 27 bits of the module's md5, which the
%% host's assembler writes there (beam_asm's finalize_fun_table/2), and
%% beam_disasm shows them in each `make_fun3`. So `FunT` differs wherever
%% the md5 does, and tells nothing of why; the digest is left out here.
-module(remade_diff).
-export([main/1]).

-include_lib("compiler/src/beam_disasm.hrl").

-spec main([string()]) -> ok.
main([File | Dirs]) ->
    {ok, Beam} = file:read_file(File),
    Interfaces = lists:usort(
                   [Interface || Dir <- Dirs,
                                 Erc <- filelib:wildcard(filename:join(Dir, "**/*.erc")),
                                 {ok, Bytes} <- [file:read_file(Erc)],
                                 {ok, #{interface := Interface}} <- [ern_interface:read(Bytes)]]
                   ++ ern_prelude:stdlib_interfaces()),
    {ok, {Unit, Md5}} = beam_lib:md5(Beam),
    {ok, Made} = ern_compile:from_compiled(Beam, Unit, Interfaces,
                                           ern_typecheck:held_prelude_env(), #{}),
    {ok, {Unit, MadeMd5}} = beam_lib:md5(Made),
    io:format("~p: the md5 is the build's: ~p~n", [Unit, Md5 =:= MadeMd5]),
    Built = functions(Beam),
    Remade = functions(Made),
    io:format("functions: ~p and ~p, the same names in the same order: ~p~n",
              [length(Built), length(Remade), names(Built) =:= names(Remade)]),
    io:format("FunT: ~p and ~p bytes, the same but for each entry's digest: ~p~n",
              [byte_size(fun_table(Beam)), byte_size(fun_table(Made)),
               entries(fun_table(Beam)) =:= entries(fun_table(Made))]),
    Other = maps:from_list(Remade),
    Differing = [{Name, Code, maps:get(Name, Other, [])}
                 || {Name, Code} <- Built, maps:get(Name, Other, []) =/= Code],
    io:format("functions whose instructions differ: ~p~n", [length(Differing)]),
    lists:foreach(fun({Name, _, _}) -> io:format("  ~p~n", [Name]) end, Differing),
    case Differing of
        [{Name, Code, OtherCode} | _] ->
            io:format("in ~p:~n", [Name]),
            shown(Code, OtherCode, 6);
        [] ->
            ok
    end.

%% A unit's functions in the order its code holds them, each with its
%% instructions as compared/1 leaves them.
functions(Beam) ->
    #beam_file{code = Code} = beam_disasm:file(Beam),
    [{{Name, Arity}, [compared(Instruction) || Instruction <- Instructions,
                                               element(1, Instruction) =/= label,
                                               element(1, Instruction) =/= line]}
     || #function{name = Name, arity = Arity, code = Instructions} <- Code].

names(Functions) ->
    [Name || {Name, _} <- Functions].

%% An instruction without what differs between two makes of the same code:
%% a label's number, and the digest a `make_fun3` shows.
compared({make_fun3, Function, Index, _Digest, Destination, Environment}) ->
    {make_fun3, Function, Index, digest, Destination, Environment};
compared(Instruction) ->
    unlabeled(Instruction).

unlabeled({f, _}) -> f;
unlabeled(Term) when is_list(Term) -> [unlabeled(Element) || Element <- Term];
unlabeled(Term) when is_tuple(Term) -> list_to_tuple(unlabeled(tuple_to_list(Term)));
unlabeled(Term) -> Term.

fun_table(Beam) ->
    {ok, {_, [{"FunT", Table}]}} = beam_lib:chunks(Beam, ["FunT"]),
    Table.

%% The table's entries, each without its last field, the digest; the label
%% stays, since two makes of functions in one order number them alike.
entries(<<_Count:32, Entries/binary>>) ->
    [Entry || <<Entry:20/binary, _Digest:32>> <= Entries].

%% The first Count pairs of instructions that differ, the build's first.
shown([Same | Built], [Same | Remade], Count) ->
    shown(Built, Remade, Count);
shown([Instruction | Built], [Other | Remade], Count) when Count > 0 ->
    io:format("  build   ~0p~n  remade  ~0p~n", [Instruction, Other]),
    shown(Built, Remade, Count - 1);
shown(_, _, _) ->
    ok.
