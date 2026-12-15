%% A unit made again from the forms its compiled form records, by the back
%% end a load uses (ern_compile:from_compiled/7), under its own name: is its
%% md5 the md5 of the unit as the build wrote it, and is a second make the
%% same as the first? Run from the repository's root:
%%
%%   erlc -o $D remade_md5.erl
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'remade_md5:main(["build/stdlib", "<a build root>", ...])' -s init stop
%%
%% Each argument is a directory of `.erc` files; each file is made again
%% with the interfaces of every directory's units and the standard
%% library's.
-module(remade_md5).
-export([main/1]).

main(Dirs) ->
    Files = lists:append([filelib:wildcard(filename:join(Dir, "**/*.erc")) || Dir <- Dirs]),
    Beams = [{File, element(2, file:read_file(File))} || File <- Files],
    Interfaces = lists:usort(
                   [Interface || {_, Beam} <- Beams,
                                 {ok, #{interface := Interface}} <- [ern_interface:read(Beam)]]
                   ++ ern_prelude:stdlib_interfaces()),
    Prelude = ern_typecheck:held_prelude_env(),
    Results = [one(File, Beam, Interfaces, Prelude) || {File, Beam} <- Beams],
    Same = length([ok || {_, same, _} <- Results]),
    io:format("~n~p of ~p made again with the build's md5~n", [Same, length(Results)]),
    ok.

one(File, Beam, Interfaces, Prelude) ->
    {ok, {Unit, Md5}} = beam_lib:md5(Beam),
    Result =
        try
            {ok, Chunk} = ern_interface:read(Beam),
            {ok, Recorded} = ern_canonical:read(Beam),
            {ok, Made1} = ern_compile:from_compiled(Beam, Chunk, Recorded, Unit, Interfaces,
                                                    Prelude, #{}),
            {ok, Made2} = ern_compile:from_compiled(Beam, Chunk, Recorded, Unit, Interfaces,
                                                    Prelude, #{}),
            {ok, {_, Md51}} = beam_lib:md5(Made1),
            {ok, {_, Md52}} = beam_lib:md5(Made2),
            Verdict = case {Md51 =:= Md5, Md51 =:= Md52} of
                          {true, true} -> same;
                          {false, true} -> differs_stable;
                          {_, false} -> unstable
                      end,
            Diff = case Verdict of
                       same -> [];
                       _ -> chunks_differing(Beam, Made1)
                   end,
            {Verdict, Diff}
        catch
            Class:Reason:Stack ->
                {failed, {Class, Reason, lists:sublist(Stack, 3)}}
        end,
    {Verdict1, Detail} = Result,
    io:format("~-50s ~p ~P~n", [File, Verdict1, Detail, 12]),
    {File, Verdict1, Detail}.

%% The chunks beam_lib:md5/1 reads that differ between the two forms.
chunks_differing(Beam1, Beam2) ->
    Names = ["AtU8", "Code", "StrT", "ImpT", "ExpT", "FunT", "LitT", "Meta"],
    [Name || Name <- Names,
             chunk(Beam1, Name) =/= chunk(Beam2, Name)].

chunk(Beam, Name) ->
    case beam_lib:chunks(Beam, [Name], [allow_missing_chunks]) of
        {ok, {_, [{_, Data}]}} -> Data;
        Other -> Other
    end.
