%% The shims behind Json (report Appendix G.6). The host's `json` reads a
%% text into terms no Ernest type describes, and raises on a text it cannot
%% read, which Ernest cannot catch; so the host's functions are called here,
%% their terms written as `Json.Value`'s and a raise as what it names and
%% where. The library's Ernest reads the rest of a text, an error's
%% character and position, and where an object that names a member twice
%% begins, by the object's number (repeated_object/1), and in it where the
%% name appears a second time.
-module(ern_json).

-export([decode/1, repeated_object/1, format/1, encode/1]).

-type value() :: 'Null' | {'Boolean', boolean()} | {'Integer', integer()} | {'Real', float()}
               | {'Text', binary()} | {'Array', [value()]} | {'Object', #{binary() => value()}}.
-type decoded() :: {'Decoded', value(), binary()} | 'EndMet'
                 | {'InvalidByte', non_neg_integer()}
                 | {'InvalidSequence', binary(), non_neg_integer()}
                 | {'IntegerTooLong', binary()}
                 | {'NamedTwice', binary()}.

%% Appendix G.6: the value the bytes write and the bytes after it, or what
%% the host raised and at which byte. `json:decode/3` raises the three
%% errors its page lists, and calls the decoders given to build each
%% value, in the order of the text: a number, null and an array or an
%% object as it ends, and an element or a member's value as it is pushed,
%% which is where a string and a boolean, which have no decoder, are seen.
%% It answers the text left after the value, white space among it.
%%
%% The bytes are a text's, or the first bytes of one, which may end inside
%% a character; the host answers such an end as the text's.
%%
%% The host's raise carries the byte's or the sequence's offset in the
%% text as its error's position (position/1). A number the host cannot
%% hold is the decoder's own throw, with no offset: an integer longer than
%% the host holds, on which `binary_to_integer/1` raises `system_limit`.
%%
%% An object that names a member twice is refused, as the decoder's own
%% throw: the map of its members is smaller than their count, which is
%% compared once at the object's end, and only then are the members read for
%% the name, the first the object names a second time (repeated/2). The
%% host gives its decoders no offset, so the throw has none; the library's
%% Ernest finds the name's second appearance, each name it reads there that
%% holds a `\` decoded here.
-spec decode(binary()) -> decoded().
decode(Text) ->
    try json:decode(Text, ok, decoders()) of
        {Term, ok, Rest} -> {'Decoded', value(Term), Rest}
    catch
        throw:{too_long, Digits} -> {'IntegerTooLong', Digits};
        throw:{repeated, Name} -> {'NamedTwice', Name};
        error:unexpected_end -> 'EndMet';
        error:{invalid_byte, _}:Trace -> {'InvalidByte', position(Trace)};
        error:{unexpected_sequence, Bytes}:Trace -> {'InvalidSequence', Bytes, position(Trace)}
    end.

decoders() ->
    #{array_push => fun(Element, Acc) -> [value(Element) | Acc] end,
      array_finish => fun(Acc, OldAcc) -> {{'Array', lists:reverse(Acc)}, OldAcc} end,
      object_push => fun(Name, Member, Acc) -> [{Name, value(Member)} | Acc] end,
      object_finish => fun object/2,
      integer => fun integer/1,
      float => fun(Digits) -> {'Real', binary_to_float(Digits)} end,
      null => 'Null'}.

object(Acc, OldAcc) ->
    Members = maps:from_list(Acc),
    map_size(Members) =:= length(Acc) orelse throw({repeated, repeated(lists:reverse(Acc), #{})}),
    {{'Object', Members}, OldAcc}.

%% The first name of the members, in the text's order, that one before it
%% holds.
repeated([{Name, _} | Members], Seen) ->
    case Seen of
        #{Name := _} -> Name;
        #{} -> repeated(Members, Seen#{Name => seen})
    end.

integer(Digits) ->
    try {'Integer', binary_to_integer(Digits)}
    catch error:system_limit -> throw({too_long, Digits})
    end.

%% Appendix G.6: the number of the first object to name a member twice in
%% a text decode/1 answered `NamedTwice` for, the objects numbered from 1
%% as the host begins them, in the order of their `{` outside strings. The
%% host's decoder is run once more, its decoders building no value: an
%% object's accumulator holds the names pushed, its number and the count of
%% objects begun, which its end hands back to the accumulator around it,
%% so that nothing before the object's end raises, as decode/1 found.
-spec repeated_object(binary()) -> pos_integer().
repeated_object(Text) ->
    try json:decode(Text, {[], 0, 0}, numbering()) of
        _ -> erlang:error(no_repeat)
    catch
        throw:{repeated, Number} -> Number
    end.

numbering() ->
    #{object_start => fun({_, _, Count}) -> {[], Count + 1, Count + 1} end,
      object_push => fun(Name, _, {Names, Number, Count}) -> {[Name | Names], Number, Count} end,
      object_finish => fun numbered/2,
      array_start => fun({_, _, Count}) -> {[], 0, Count} end,
      array_push => fun(_, Acc) -> Acc end,
      array_finish => fun({_, _, Count}, {Names, Number, _}) -> {array, {Names, Number, Count}} end,
      integer => fun(_) -> number end,
      float => fun(_) -> number end,
      null => null}.

numbered({Names, Number, Count}, {OuterNames, Outer, _}) ->
    map_size(maps:from_keys(Names, seen)) =:= length(Names) orelse throw({repeated, Number}),
    {object, {OuterNames, Outer, Count}}.

%% The offset of the byte or the sequence the host's decoder could not
%% read, which its raise carries as the error's position.
position([{_, _, _, Info} | _]) ->
    maps:get(position, maps:get(cause, proplists:get_value(error_info, Info))).

%% A string and a boolean as `Json.Value`'s; every other value a decoder
%% built already is one.
value(Text) when is_binary(Text) -> {'Text', Text};
value(Bool) when is_boolean(Bool) -> {'Boolean', Bool};
value(Value) -> Value.

%% Appendix G.6: the value laid out by `json:format/3`, which calls the
%% encoder given on every value it holds and on every member's name, and
%% lays out an array by the host's terms it holds, so it is given those; an
%% object's members in the order of their names, which its page leaves to
%% the program.
-spec format(value()) -> binary().
format(Value) ->
    iolist_to_binary(json:format(term(Value), fun formatted/3, #{})).

term('Null') -> null;
term({'Array', Values}) -> [term(Value) || Value <- Values];
term({'Object', Map}) -> maps:map(fun(_, Member) -> term(Member) end, Map);
term({_, Value}) -> Value.

formatted(Map, Encode, State) when is_map(Map) ->
    json:format_key_value_list(lists:keysort(1, maps:to_list(Map)), Encode, State);
formatted(Term, Encode, State) -> json:format_value(Term, Encode, State).

%% Appendix G.6: the value on one line by `json:encode/2`, which calls the
%% encoder given on every value it holds; an object's members in the order
%% format/1 writes them.
-spec encode(value()) -> binary().
encode(Value) ->
    iolist_to_binary(json:encode(term(Value), fun encoded/2)).

encoded(Map, Encode) when is_map(Map) ->
    json:encode_key_value_list(lists:keysort(1, maps:to_list(Map)), Encode);
encoded(Term, Encode) -> json:encode_value(Term, Encode).
