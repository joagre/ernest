%% Where a unit made again from its recorded forms differs from the build's,
%% for a unit whose md5 remade_md5 found changed: its functions' names and
%% order, its `FunT` chunk, and each function whose instructions differ once
%% the labels, the lines and each fun's digest are left out, with the first
%% instructions that differ in the first of them, and the variables the
%% Erlang forms of that fun's definition name in each make. Run from the
%% repository's root:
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
%%
%% host/0, `remade_diff:host()`, is OTP alone: one function compiled twice,
%% its two locals named as the build names them, after the source, and as a
%% remake does, by their count, with the environment of the fun that
%% captures both. The host holds a fun's captured variables in the order of
%% their names.
-module(remade_diff).
-export([main/1, host/0]).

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
    {ok, Chunk} = ern_interface:read(Beam),
    {ok, Recorded} = ern_canonical:read(Beam),
    {ok, Made} = ern_compile:from_compiled(Beam, Chunk, Recorded, Unit, Interfaces,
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
            shown(Code, OtherCode, 6),
            Definition = definition(Name),
            io:format("the variables of ~p~n  build   ~0p~n  remade  ~0p~n",
                      [Definition, variables(Definition, Beam), variables(Definition, Made)]);
        [] ->
            ok
    end.

-spec host() -> ok.
host() ->
    lists:foreach(
      fun({First, Second}) ->
              Text = lists:flatten(
                       io_lib:format("f(X, Y) -> ~s = {X}, ~s = {Y}, fun() -> {~s, ~s} end.",
                                     [First, Second, First, Second])),
              {ok, Tokens, _} = erl_scan:string(Text),
              {ok, Function} = erl_parse:parse_form(Tokens),
              Forms = [{attribute, 1, module, captured}, {attribute, 1, export, [{f, 2}]},
                       Function],
              {ok, captured, {captured, _, _, _, Code, _}} = compile:noenv_forms(Forms, [to_asm]),
              [Environment] = [Environment
                               || {function, f, 2, _, Instructions} <- Code,
                                  {make_fun3, _, _, _, _, {list, Environment}} <- Instructions],
              io:format("~s bound before ~s: the fun's environment is ~0p~n",
                        [First, Second, Environment])
      end, [{"Placed_1", "IsDirectory_2"}, {"L_1", "L_2"}]).

%% The function of the definition a fun is written in, which the host
%% names the fun after: `-$238.init/0-fun-4-` is of `$238.init/0`.
definition({Name, Arity}) ->
    case re:run(atom_to_list(Name), "^-(.*)/([0-9]+)-fun-[0-9]+-$",
                [{capture, all_but_first, list}]) of
        {match, [Function, FunctionArity]} ->
            {list_to_atom(Function), list_to_integer(FunctionArity)};
        nomatch ->
            {Name, Arity}
    end.

%% The variables the Erlang forms a make keeps name in a function, sorted.
variables({Name, Arity}, Beam) ->
    {ok, {_, [{abstract_code, {raw_abstract_v1, Forms}}]}} =
        beam_lib:chunks(Beam, [abstract_code]),
    [Function] = [Form || {function, _, FormName, FormArity, _} = Form <- Forms,
                          FormName =:= Name, FormArity =:= Arity],
    lists:sort(sets:to_list(erl_syntax_lib:variables(Function))).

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
