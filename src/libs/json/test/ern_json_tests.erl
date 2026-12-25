%% The library over the host's `json` (report Appendix G.6), from the
%% Erlang side, where the decodes the library asks of the host are counted.
%% libs/json's own cases hold the rest of the section.
-module(ern_json_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix G.6: where an object names a member twice, `parse` reads
%% the text up to that object twice more to find where the object begins,
%% so the host decodes the text once more, numbering its objects, wherever
%% the object stands. Then it reads the object's names up to the name's
%% second appearance, and the host decodes only a name that holds a `\`,
%% here none in the first two texts and one in the third, the decode of the
%% text counted beside them. Written with the fix, without which the text's
%% first bytes were decoded again a number of times that grew as the
%% logarithm of the text's length, 18 for the longer text here; and a
%% regression test for the names, each of which was decoded
repeat_decoded_once_more_test() ->
    Objects = fun(Count) -> [[<<"{\"id\": ">>, integer_to_binary(N), <<"}, ">>]
                             || N <- lists:seq(1, Count)] end,
    Plain = <<"{\"p\": 1, \"p\": 2}]">>,
    Escaped = <<"{\"p\": 1, \"q\": 2, \"\\u0070\": 3}]">>,
    %% each object before the repeat's, the repeat's object, the bytes from
    %% the second appearance's `"` to the text's end, and the decodes
    Cases = [{1, Plain, 8, 1}, {10000, Plain, 8, 1}, {1, Escaped, 13, 2}],
    Texts = [iolist_to_binary([<<"[">>, Objects(Count), Repeat]) || {Count, Repeat, _, _} <- Cases],
    Repeated = fun(Column) -> {'Left', {'RepeatedMember', <<"p">>, {'Position', 1, Column}}} end,
    ?assertEqual([{Repeated(byte_size(Text) - Back + 1), Decodes, 1}
                  || {Text, {_, _, Back, Decodes}} <- lists:zip(Texts, Cases)],
                 [decodes(Text) || Text <- Texts]).

%% What `Json.parse` answers for the text, and the count of its calls of
%% the host's decode and of the decode that numbers the objects, in a
%% process of its own, which is traced.
decodes(Text) ->
    Parse = json(parse),
    Decodes = [{ern_json, decode, 1}, {ern_json, repeated_object, 1}],
    {module, ern_json} = code:ensure_loaded(ern_json),
    [1 = erlang:trace_pattern(MFA, true, [local]) || MFA <- Decodes],
    Self = self(),
    try
        {Parser, MonitorRef} = spawn_monitor(fun() ->
                                                 receive go -> ok end,
                                                 Self ! {parsed, Parse(Text)}
                                             end),
        1 = erlang:trace(Parser, true, [call]),
        Parser ! go,
        normal = receive {'DOWN', MonitorRef, process, Parser, ExitReason} -> ExitReason end,
        Parsed = receive {parsed, Got} -> Got end,
        list_to_tuple([Parsed | [calls(Parser, MFA, 0) || MFA <- Decodes]])
    after
        [erlang:trace_pattern(MFA, false, [local]) || MFA <- Decodes]
    end.

%% The library's function Name, loaded from its `.erc` after the standard
%% library, which a run loads first (ern_named:function/2), the top-level
%% bindings of the modules `parse` calls given their values (report §8.5).
json(Name) ->
    _ = ern_rt:stdlib_modules(),
    ok = ern_rt:init_modules(['ern@bytes', 'ern@string', 'ern@list', 'ern@map', 'ern@option',
                              'ern@either']),
    case erlang:module_loaded('ern@json') of
        true ->
            ok;
        false ->
            Erc = filename:join(ern_tree:build("libs/json"), "json.erc"),
            {ok, Bytes} = file:read_file(Erc),
            {module, 'ern@json'} = code:load_binary('ern@json', Erc, Bytes)
    end,
    ern_named:loaded('ern@json', Name).

calls(Parser, {Module, Function, Arity} = MFA, Count) ->
    receive
        {trace, Parser, call, {Module, Function, Arguments}} when length(Arguments) =:= Arity ->
            calls(Parser, MFA, Count + 1)
    after 0 ->
        Count
    end.
