%% ern_namespace maps a path's components to a namespace's segments and back.
-module(ern_namespace_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.1: a component is words joined by single `_`, a word a
%% lowercase letter then lowercase letters and digits
component_shape_test() ->
    ?assert(ern_namespace:is_component("http")),
    ?assert(ern_namespace:is_component("httpv2")),
    ?assert(ern_namespace:is_component("ordered_set")),
    ?assert(ern_namespace:is_component("h_t_t_p")),
    ?assertNot(ern_namespace:is_component("Net")),
    ?assertNot(ern_namespace:is_component("9x")),
    %% a word begins with a letter, so `http_2` and `http2` cannot both be Http2
    ?assertNot(ern_namespace:is_component("http_2")),
    %% a `_` stands between two words
    ?assertNot(ern_namespace:is_component("_http")),
    ?assertNot(ern_namespace:is_component("http_")),
    ?assertNot(ern_namespace:is_component("ordered__set")),
    ?assertNot(ern_namespace:is_component("")).

%% report §4.2: the segment is each word with its first letter uppercased
%% and the `_` dropped, and the mapping is one-to-one both ways
segment_and_component_test() ->
    ?assertEqual({ok, "Http"}, ern_namespace:segment("http")),
    ?assertEqual({ok, "Httpv2"}, ern_namespace:segment("httpv2")),
    ?assertEqual({ok, "HttpV2"}, ern_namespace:segment("http_v2")),
    ?assertEqual({ok, "OrderedSet"}, ern_namespace:segment("ordered_set")),
    ?assertEqual({ok, "HTTP"}, ern_namespace:segment("h_t_t_p")),
    ?assertEqual(error, ern_namespace:segment("http_2")),
    ?assertEqual({ok, "http"}, ern_namespace:component("Http")),
    ?assertEqual({ok, "httpv2"}, ern_namespace:component("Httpv2")),
    ?assertEqual({ok, "http_v2"}, ern_namespace:component("HttpV2")),
    ?assertEqual({ok, "ordered_set"}, ern_namespace:component("OrderedSet")),
    ?assertEqual({ok, "h_t_t_p"}, ern_namespace:component("HTTP")),
    ?assertEqual(error, ern_namespace:component("orderedSet")),
    ?assertEqual(error, ern_namespace:component("Ordered_Set")),
    ?assertEqual(error, ern_namespace:component("Http.Parser")),
    ?assertEqual(error, ern_namespace:component("")),
    Components = ["http", "httpv2", "http_v2", "ordered_set", "h_t_t_p", "a1_b2"],
    [?assertEqual({ok, Component}, ern_namespace:component(Segment))
     || Component <- Components, {ok, Segment} <- [ern_namespace:segment(Component)]].

%% report §4.2, §11.2: a namespace from a path and the path from a namespace
namespace_and_path_test() ->
    ?assertEqual(['Net', 'HttpClient'], ern_namespace:namespace(["net", "http_client"])),
    ?assertEqual("net/http_client", ern_namespace:module_path(['Net', 'HttpClient'])),
    ?assertEqual("ordered_set", ern_namespace:module_path(['OrderedSet'])),
    ?assertEqual('ern@ordered_set', ern_namespace:erlang_module(['OrderedSet'])),
    ?assertEqual('ern@net@http_client', ern_namespace:erlang_module(['Net', 'HttpClient'])),
    %% the shell's own modules keep their spelling but for the case of a letter
    ?assertEqual('ern@$input1', ern_namespace:erlang_module(['$Input1'])),
    ?assertEqual(['$Input1'], ern_namespace:namespace(["$Input1"])).

%% report §4.2: a namespace and a qualified name as the source writes them.
%% A regression test, written as six copies of the function became one.
text_test() ->
    ?assertEqual("OrderedSet", ern_namespace:text(['OrderedSet'])),
    ?assertEqual("Net.Http.get", ern_namespace:text(['Net', 'Http', get])),
    ?assertEqual("", ern_namespace:text([])).

%% report §12.3, §8.4, Appendix E.21: a function of the host's as the host
%% writes it, quoted where the host quotes an atom, in a cause and in a
%% trace alike, and a fun the host holds no code for without its name. A
%% regression test, written after the code: a cause wrote `erlang:div/2`
%% where a trace wrote `erlang:'div'/2`; it does not cover the callers'
%% texts, which the boundary's and the trace's tests hold
host_function_text_test() ->
    ?assertEqual("erlang:abs/1", ern_namespace:host_function_text(erlang, abs, 1)),
    ?assertEqual("erlang:'div'/2", ern_namespace:host_function_text(erlang, 'div', 2)),
    ?assertEqual("erlang:'+'/2", ern_namespace:host_function_text(erlang, '+', 2)),
    ?assertEqual("ern@main:'-main/0-fun-0-'/1",
                 ern_namespace:host_function_text('ern@main', '-main/0-fun-0-', 1)),
    ?assertEqual("ern@main:/1", ern_namespace:host_function_text('ern@main', [], 1)).

%% report Appendix E.27, §12.3: a name as the host writes the atom of that
%% name, as io_lib:write_atom/1 writes it, bare or quoted with the host's
%% escapes: every atom the host's parser holds, each reserved word among
%% them, the names of the functions erlang and lists export, and names
%% with a quote, a backslash, controls, Latin-1's letters and characters
%% past Latin-1, a bidirectional control among them; given as text or as
%% characters, it makes no atom. Written with the code
atom_text_test() ->
    {ok, {_, [{atoms, Parsed}]}} = beam_lib:chunks(code:which(erl_parse), [atoms]),
    Exported = [Name || Module <- [erlang, lists], {Name, _} <- Module:module_info(exports)],
    Made = [binary_to_atom(Name)
            || Name <- [<<"Elixir.Foo">>, <<"valid?">>, <<>>, <<"a b">>, <<"it's">>, <<"a\\b">>,
                        <<"Abc">>, <<"_x">>, <<"9x">>, <<"aB9_@">>, <<"éa"/utf8>>,
                        <<"ßa"/utf8>>, <<"ÿ"/utf8>>, <<"Éa"/utf8>>, <<"aÀÞ"/utf8>>,
                        <<"a×b"/utf8>>, <<"a÷b"/utf8>>, <<"÷"/utf8>>, <<"αβ"/utf8>>,
                        <<"aα"/utf8>>, <<"a\x{202E}b"/utf8>>, <<"a\x{2028}b"/utf8>>,
                        <<"a\nb">>, <<"a", 0, "b">>, <<"\e\v\b\f\r\t\d">>, <<1, 31>>,
                        <<"\x{85}\x{9f}\x{a0}"/utf8>>]],
    ?assertEqual([], [Atom || Atom <- [Atom || {_, Atom} <- Parsed] ++ Exported ++ Made,
                              ern_namespace:atom_text(atom_to_binary(Atom))
                                  =/= unicode:characters_to_binary(io_lib:write_atom(Atom))]),
    ?assertEqual(<<"'a\\000b'">>, ern_namespace:atom_text(<<"a", 0, "b">>)),
    ?assertEqual(<<"ern@main">>, ern_namespace:atom_text("ern@main")),
    ?assertEqual(<<"'ern_namespace_tests_never?'">>,
                 ern_namespace:atom_text(<<"ern_namespace_tests_never?">>)),
    ?assertEqual(<<"'ern_namespace_tests_never!'">>,
                 ern_namespace:atom_text("ern_namespace_tests_never!")),
    [?assertError(badarg, binary_to_existing_atom(Name))
     || Name <- [<<"ern_namespace_tests_never?">>, <<"ern_namespace_tests_never!">>]].
