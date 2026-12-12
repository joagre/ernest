%% The library over the host's `re` (report Appendix G.13), from the Erlang
%% side, where the host's own functions stand beside it: `replace`,
%% `replaceWith`, and `split` by a pattern without a group, held to the
%% host's `re:replace` and `re:split` on texts and patterns drawn at random,
%% since the library writes its own three over its matches; and the group
%% count the library reads from the compiled pattern held to the host's own
%% count, which the host's page does not promise the pattern's tuple
%% carries. libs/regex's own cases hold the rest of the section.
%%
%% The draws come from a seed of their own, fresh each run and named in a
%% failure; ERN_SEED draws the same cases again.
-module(ern_regex_tests).

-include_lib("eunit/include/eunit.hrl").

-define(CASES, 1000).

%% report Appendix G.13: a match's groups are one entry for each group of
%% the pattern, and the library reads their count from the compiled
%% pattern; on a text where every group takes part, the host's own answer
%% holds every group, so its count is the host's. Groups the count must
%% not take, a non-capturing one, a class's parenthesis, an escaped one,
%% a quoted one and a comment's, stand beside groups a branch reset and a
%% name give
group_count_test() ->
    Find = (regex())(find),
    Cases = [{<<"a">>, <<"a">>},
             {<<"(a)(x)?(b)?(y)?">>, <<"axby">>},
             {<<"(?:a)(b)">>, <<"ab">>},
             {<<"(?|(a)|(b))">>, <<"b">>},
             {<<"(?<name>a)(b)">>, <<"ab">>},
             {<<"((g)h)">>, <<"gh">>},
             {<<"[(](i)">>, <<"(i">>},
             {<<"\\((j)">>, <<"(j">>},
             {<<"\\Q(\\E(k)">>, <<"(k">>},
             {<<"(?#(c)(d)">>, <<"d">>},
             {<<"(?x) \\# (e) # (f)\n">>, <<"#e">>},
             {<<"(é)(∑)"/utf8>>, <<"é∑"/utf8>>}],
    ?assertEqual([{Text, host_count(Text, Subject)} || {Text, Subject} <- Cases],
                 [{Text, library_count(Find, Text, Subject)} || {Text, Subject} <- Cases]).

host_count(Text, Subject) ->
    {match, Captures} = re:run(Subject, compiled(Text), [{capture, all, index}]),
    length(Captures) - 1.

library_count(Find, Text, Subject) ->
    {'Some', {'Match', _, Groups}} = Find(Subject, compiled(Text)),
    length(Groups).

%% report Appendix G.13: `replace` writes its text as it stands in place of
%% each match, as the host's `re:replace` writes a function's answer, where
%% the host's template would read `&`, `\1` and `$1`, on patterns with
%% groups and without
replace_against_host_test_() ->
    {timeout, 60, fun() -> drawn(fun replaced_as_host/1, pieces() ++ group_pieces()) end}.

replaced_as_host({Text, Pattern}) ->
    Compiled = compiled(Pattern),
    New = <<"<&\\1$1>">>,
    Library = ((regex())(replace))(Text, Compiled, New),
    Host = re:replace(Text, Compiled, fun(_, _) -> New end, [global, {return, binary}]),
    Library =:= Host.

%% report Appendix G.13: `replaceWith` writes what the function answers for
%% each match in place of the match, as the host's `re:replace` does with a
%% function of the match, on patterns with groups and without
replace_with_against_host_test_() ->
    {timeout, 60, fun() -> drawn(fun replaced_with_as_host/1, pieces() ++ group_pieces()) end}.

replaced_with_as_host({Text, Pattern}) ->
    Compiled = compiled(Pattern),
    Library = ((regex())(replaceWith))(Text, Compiled,
                                        fun({'Match', Found, _}) -> <<"<", Found/binary, ">">> end),
    Host = re:replace(Text, Compiled, fun(Whole, _) -> [<<"<">>, Whole, <<">">>] end,
                      [global, {return, binary}]),
    Library =:= Host.

%% report Appendix G.13: `split` by a pattern without a group answers the
%% parts the host's `re:split` answers, an empty match splitting where the
%% host's does, but for the empty text, which is one part where the host
%% gives none
split_against_host_test_() ->
    {timeout, 60, fun() -> drawn(fun split_as_host/1, pieces()) end}.

split_as_host({Text, Pattern}) ->
    Compiled = compiled(Pattern),
    Library = ((regex())(split))(Text, Compiled),
    Host = case re:split(Text, Compiled, [{return, binary}]) of
               [] when Text =:= <<>> -> [<<>>];
               Parts -> Parts
           end,
    Library =:= Host.

%% The law on ?CASES texts and patterns drawn from a seed of its own; the
%% first case that breaks it, with the seed. A text is up to ten
%% characters, a character of two bytes and a grapheme of two characters
%% among them, and a pattern up to three pieces, two halves of it
%% alternatives a time in four.
drawn(Law, Pieces) ->
    Seed = case os:getenv("ERN_SEED") of
               false -> erlang:phash2({erlang:monotonic_time(), self()});
               Given -> list_to_integer(Given)
           end,
    rand:seed(exsss, Seed),
    _ = regex(),
    Broken = [Case || Case <- [{text(), pattern(Pieces)} || _ <- lists:seq(1, ?CASES)],
                      not Law(Case)],
    ?assertEqual({Seed, []}, {Seed, lists:sublist(Broken, 1)}).

text() ->
    Characters = [<<"a">>, <<"b">>, <<"é"/utf8>>, <<"∑"/utf8>>, <<"1">>, <<" ">>, <<"A">>,
                  <<"e\x{301}"/utf8>>],
    iolist_to_binary([one_of(Characters) || _ <- lists:seq(1, rand:uniform(11) - 1)]).

pattern(Pieces) ->
    Drawn = iolist_to_binary([one_of(Pieces) || _ <- lists:seq(1, rand:uniform(3))]),
    case rand:uniform(4) of
        1 -> <<Drawn/binary, "|", (one_of(Pieces))/binary>>;
        _ -> Drawn
    end.

one_of(Elements) ->
    lists:nth(rand:uniform(length(Elements)), Elements).

%% Pieces of a pattern with no group: literals, classes, repeats that match
%% the empty text, anchors and lookarounds that match nothing but a place.
pieces() ->
    [<<"a">>, <<"b">>, <<"é"/utf8>>, <<".">>, <<"[ab]">>, <<"[^a]">>, <<"\\d">>, <<"\\s">>,
     <<"x*">>, <<"a*">>, <<"b?">>, <<"é+"/utf8>>, <<"(?:ab|é)"/utf8>>, <<"^">>, <<"$">>,
     <<"\\b">>, <<"\\B">>, <<"(?=a)">>, <<"(?!b)">>, <<"a+?">>, <<"[é∑]"/utf8>>, <<"(?:)">>,
     <<"(?i)A">>, <<"\\X">>].

%% Pieces with a group, one that takes no part among them, and a branch
%% reset, whose alternatives share their groups.
group_pieces() ->
    [<<"(a|b)">>, <<"(é)?"/utf8>>, <<"(x*)">>, <<"(?|(a)|b)">>].

compiled(Text) ->
    {ok, Pattern} = re:compile(Text, [unicode]),
    Pattern.

%% Regex's functions by their Ernest names, its unit loaded once from its
%% .erc under the library's build, as a program's load path gives it: it is
%% no unit of the toolchain's own, which ern_named finds alone
%% (ern_code:own_file/1).
regex() ->
    case erlang:module_loaded('ern@regex') of
        true ->
            ok;
        false ->
            Erc = filename:join(ern_tree:build("libs/regex"), "regex.erc"),
            {ok, Bytes} = file:read_file(Erc),
            {module, 'ern@regex'} = code:load_binary('ern@regex', Erc, Bytes)
    end,
    ern_named:functions('ern@regex').
