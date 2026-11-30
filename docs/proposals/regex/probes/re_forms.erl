%% What the host's re answers for the forms libs/regex would shim.
%% OTP alone: erlc re_forms.erl && erl -noshell -run re_forms main
-module(re_forms).
-export([main/0]).

main() ->
    {ok, P} = re:compile(<<"(a)(x)?(b)?(y)?">>, [unicode]),
    show("find, trailing unset", re:run(<<"za">>, P, [{capture, all, binary}])),
    show("find, inner unset", re:run(<<"zab">>, P, [{capture, all, binary}])),
    show("find, offsets", re:run(<<"za">>, P, [{capture, all, index}])),
    {ok, G} = re:compile(<<"(,)">>, [unicode]),
    show("split, a group", re:split(<<"a,b,,">>, G, [{return, binary}])),
    {ok, C} = re:compile(<<",">>, [unicode]),
    show("split", re:split(<<"a,b,,">>, C, [{return, binary}])),
    show("split, trim", re:split(<<"a,b,,">>, C, [{return, binary}, trim])),
    show("split of \"\"", re:split(<<>>, C, [{return, binary}])),
    show("replace", re:replace(<<"ab ab">>, <<"(a)(b)">>, <<"\\2\\1&">>,
                               [global, unicode, {return, binary}])),
    show("compile error", re:compile(<<"ab(c">>, [unicode])),
    show("compile error after two letters", re:compile(<<"äö(c"/utf8>>, [unicode])),
    {ok, D} = re:compile(<<"\\d">>, [unicode]),
    show("\\d on an Arabic-Indic digit", re:run(<<"٣"/utf8>>, D)),
    {ok, U} = re:compile(<<"(*UCP)\\d">>, [unicode]),
    show("(*UCP)\\d on it", re:run(<<"٣"/utf8>>, U)),
    {ok, E} = re:compile(<<"x*">>, [unicode]),
    show("every empty match", re:run(<<"aé"/utf8>>, E, [global, {capture, all, binary}])),
    {ok, Peer, _} = peer:start(#{name => peer:random_name(), connection => standard_io}),
    {ok, A} = re:compile(<<"a+">>, [unicode]),
    show("a pattern run on another node",
         peer:call(Peer, erlang, apply,
                   [fun() -> try re:run(<<"baa">>, A) catch error:R -> {error, R} end end, []])),
    {ok, X} = re:compile(<<"a+">>, [unicode, export]),
    show("an exported pattern imported there",
         peer:call(Peer, erlang, apply, [fun() -> re:run(<<"baa">>, re:import(X)) end, []])),
    peer:stop(Peer),
    show("PCRE2", re:version()),
    halt().

show(What, Value) ->
    io:format("~s: ~p~n", [What, Value]).
