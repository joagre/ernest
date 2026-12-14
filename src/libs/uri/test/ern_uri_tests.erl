%% The library's decoders (report Appendix G.12) from the Erlang side, where
%% a process's memory can be bounded: `percentDecode` and `parseQuery` each
%% given 1 MB in a process of its own, which the host ends where its heap
%% and the binaries it refers to pass four times the text. libs/uri's own
%% cases hold the rest of the section.
-module(ern_uri_tests).

-include_lib("eunit/include/eunit.hrl").

-define(SIZE, 1000000).

%% report Appendix G.12: `percentDecode` of 1 MB, every octet written as
%% `%41`, within four times the text. A regression test: the bytes were
%% split at every `%` into a list of their parts before any was decoded,
%% and the decode peaked at 90 times the text
percent_decode_bounded_test() ->
    Text = binary:copy(<<"%41">>, ?SIZE div 3),
    ?assertEqual({'Some', binary:copy(<<"A">>, ?SIZE div 3)}, bounded(percentDecode, Text)).

%% report Appendix G.12: `parseQuery` of 1 MB of `&`, a query of empty
%% parts alone, within four times the text. A regression test: the query
%% was split at every `&` into a list of its parts before any was read
query_parts_bounded_test() ->
    ?assertEqual({'Some', []}, bounded(parseQuery, binary:copy(<<"&">>, ?SIZE))).

%% report Appendix G.12: `parseQuery` of a value of 1 MB of `+`, each a
%% space, within four times the text. A regression test: each `+` was
%% replaced by a space through the host's list of every match, and the
%% query peaked at 340 times the text
query_spaces_bounded_test() ->
    Text = <<"a=", (binary:copy(<<"+">>, ?SIZE))/binary>>,
    ?assertEqual({'Some', [{<<"a">>, binary:copy(<<" ">>, ?SIZE)}]},
                 bounded(parseQuery, Text)).

%% What Uri's function Name answers for Text, run in a process of its own
%% that the host ends where its heap and the binaries it refers to pass four
%% times the text, or why the process ended otherwise, `killed` where the
%% host ended it. The four are the text, the answer, no larger, room for
%% the answer to grow into as it is appended to, and the collector's copies
%% of a heap that holds a few terms at once.
bounded(Name, Text) ->
    Function = (uri())(Name),
    Limit = #{size => 4 * byte_size(Text) div erlang:system_info(wordsize),
              kill => true, error_logger => false, include_shared_binaries => true},
    {Pid, Monitor} = spawn_opt(fun() -> exit({answered, Function(Text)}) end,
                               [monitor, {max_heap_size, Limit}]),
    receive
        {'DOWN', Monitor, process, Pid, {answered, Answer}} -> Answer;
        {'DOWN', Monitor, process, Pid, Reason} -> Reason
    end.

%% Uri's functions by their Ernest names, its unit loaded once from its .erc
%% under the library's build, as a program's load path gives it: it is no
%% unit of the toolchain's own, which ern_named finds alone
%% (ern_code:own_file/1). `Bytes`, which Uri calls, has its top-level
%% bindings evaluated, as a run's start evaluates them (report §8.5).
uri() ->
    case erlang:module_loaded('ern@uri') of
        true ->
            ok;
        false ->
            Erc = filename:join(ern_tree:build("libs/uri"), "uri.erc"),
            {ok, Bytes} = file:read_file(Erc),
            {module, 'ern@uri'} = code:load_binary('ern@uri', Erc, Bytes)
    end,
    _ = ern_rt:stdlib_modules(),
    ern_program:init('ern@bytes'),
    ern_named:functions('ern@uri').
