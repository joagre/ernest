%% A JSON file of the toolchain's own, a node's `ernest.conf` (report
%% §12.5, Appendix C) and a package's `package.conf` (§11.9), read the one
%% way: the text as one JSON value, each object in it `{object, Pairs}`, its
%% fields in the file's order and twice where the file gives one twice, and
%% an object's fields held to the names it knows. A fault is said in the
%% same words in either file; the reader of the file says it, after the
%% file's name, `ernest.conf: is not JSON`. And written the one way, in one
%% layout, by `ern config` and by `ern install` (written/1).
-module(ern_conf).

-export([decoded/1, pairs/3, fields/3, quoted/1, written/1]).

%% A JSON value as read; `too_large` stands where a number too large for
%% the host stood, in a value read with that fault alone (decoded/1).
-type value() :: {object, [{binary(), value()}]} | [value()] | binary() | number()
               | boolean() | null | too_large.
-export_type([value/0]).

%% The text as one JSON value, or the one fault that keeps it from being
%% read: no JSON, more than one value, or a number too large for the host
%% to hold, a whole number longer than it holds or one with a fraction or
%% an exponent past its range, `1e400`. That fault comes with the value
%% read, the atom `too_large` where each such number stands, so that a
%% reader may read the file's other fields all the same, a manifest's
%% `ernest` (report §11.9); the others come with none. A number too small
%% for the range, `1e-400`, is `0.0`, as the host reads it.
-spec decoded(binary()) ->
          {ok, value()} | {fault, string(), value() | none}.
decoded(Text) ->
    Decoders = #{object_start => fun(_) -> [] end,
                 object_push => fun(Name, Item, Acc) -> [{Name, Item} | Acc] end,
                 object_finish => fun(Acc, Outer) -> {{object, lists:reverse(Acc)}, Outer} end,
                 integer => fun integer/1, float => fun float_read/1},
    try json:decode(Text, ok, Decoders) of
        {Decoded, ok, Rest} ->
            case {string:trim(Rest), holds_too_large(Decoded)} of
                {<<>>, false} -> {ok, Decoded};
                {<<>>, true} -> {fault, "holds a number too large for the host to read", Decoded};
                _ -> {fault, "holds more than one JSON value", none}
            end
    catch
        error:_ -> {fault, "is not JSON", none}
    end.

%% The number a numeral gives, which is JSON, so that the host refuses it
%% only for its size or its range: `too_large` there, which no JSON value
%% is, since the decoder reads any exception of these functions as a
%% sequence that is not JSON. A float's numeral the decoder has written in
%% the host's form, `1.0e400`.
integer(Numeral) ->
    try binary_to_integer(Numeral)
    catch
        error:system_limit -> too_large
    end.

float_read(Numeral) ->
    try binary_to_float(Numeral)
    catch
        error:badarg -> too_large
    end.

holds_too_large(too_large) -> true;
holds_too_large({object, Pairs}) -> lists:any(fun({_, Item}) -> holds_too_large(Item) end, Pairs);
holds_too_large(Items) when is_list(Items) -> lists:any(fun holds_too_large/1, Items);
holds_too_large(_) -> false.

%% An object's fields in the order the object gives them, What naming it in
%% a fault, `the file` or `a peer`: `{field, Name, Value}` for the first
%% field of each name among Known, and the fault of each field whose name is
%% not among Known and of each given again, so that a reader that judges
%% the values says every fault in the order of where each stands.
%% `not_object` where Item is no object.
-spec pairs(string(), value(), [binary()]) ->
          [{field, binary(), value()} | {fault, string()}] | not_object.
pairs(What, {object, Pairs}, Known) ->
    {Said, _} = lists:mapfoldl(fun({Name, Item}, Given) -> pair(What, Name, Item, Known, Given) end,
                               [], Pairs),
    Said;
pairs(_What, _Item, _Known) ->
    not_object.

pair(What, Name, Item, Known, Given) ->
    case {lists:member(Name, Known), lists:member(Name, Given)} of
        {false, _} -> {{fault, What ++ " has the unknown field " ++ text(Name)}, Given};
        {true, true} -> {{fault, What ++ " gives " ++ text(Name) ++ " twice"}, Given};
        {true, false} -> {{field, Name, Item}, [Name | Given]}
    end.

%% The same as a map of the fields, a field given twice keeping its first
%% value, with the faults in the order the object gives them.
-spec fields(string(), value(), [binary()]) -> {#{binary() => value()}, [string()]} | not_object.
fields(What, Item, Known) ->
    case pairs(What, Item, Known) of
        not_object -> not_object;
        Said -> {maps:from_list([{Name, Value} || {field, Name, Value} <- Said]),
                 [Fault || {fault, Fault} <- Said]}
    end.

%% Report §11: a string the file gives, quoted as JSON writes it, each
%% character one, in a fault that names a value not of its form: `"0.11"`.
%% Every control character, format character and line or paragraph
%% separator (ern_literal:is_escaped/1) is written as its escape there,
%% `\u001B`, `\uFEFF`: the host's encoder writes those below U+0020 so, and
%% passes the others as they are, which are written in its form and its
%% capitals.
-spec quoted(binary()) -> string().
quoted(Text) ->
    lists:append([case ern_literal:is_escaped(Char) of
                      true -> json_escape(Char);
                      false -> [Char]
                  end || Char <- unicode:characters_to_list(iolist_to_binary(json:encode(Text)))]).

%% RFC 8259 §7: a character as JSON escapes it, `\u` and its four hex
%% digits, and one beyond U+FFFF as its two surrogates of UTF-16 so,
%% `\uDB40\uDC01`.
json_escape(Char) when Char > 16#FFFF ->
    <<High:16, Low:16>> = unicode:characters_to_binary([Char], utf8, utf16),
    json_escape(High) ++ json_escape(Low);
json_escape(Char) ->
    lists:flatten(io_lib:format("\\u~4.16.0B", [Char])).

text(Name) ->
    unicode:characters_to_list(Name).

%% Report §11.3, §11.9: Value as a file of the toolchain's own is written,
%% by the host's JSON formatter, each object `{object, Fields}` with its
%% fields in the order given, two spaces a level, and a line feed at its
%% end: the layout `ern config` writes `ernest.conf` in, and `ern install`
%% the installation's manifest.
-spec written(value() | map()) -> iolist().
written(Value) ->
    json:format(Value, fun ordered/3, #{indent => 2}).

%% An object whose fields keep the order given, for the host's JSON
%% formatter, which writes a map's fields in the order of their names;
%% every other value as the formatter writes it.
ordered({object, Fields}, Encode, State) ->
    json:format_key_value_list_checked(Fields, Encode, State);
ordered(Value, Encode, State) ->
    json:format_value(Value, Encode, State).
