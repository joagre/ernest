%% The primitives behind Regex (report Appendix G.13): a pattern compiled
%% by the host's `re:compile`, and whether a text has a match, its first
%% match and its every match, found by the host's `re:run`. The host
%% answers terms no Ernest type describes: a compile's error as its message
%% and a byte offset, and a match as byte offsets, where the strings it
%% would cut answer a group that took no part as an empty one. So the
%% host's functions are called here, and the text is cut at the offsets,
%% the groups as many as the compiled pattern counts. The grapheme a
%% compile's error points at, the faults, `replace`, `replaceWith` and
%% `split` are the library's Ernest.
-module(ern_regex).

-export([compile/1, has_match/2, first/2, every/2]).

-type match() :: {'Match', binary(), [{'Some', binary()} | 'None']}.
-type answer(Found) :: {'Answer', Found} | 'PassedLimit' | 'CutCharacter'.

%% Appendix G.13: the pattern compiled with `unicode`, or the host's
%% message and the offset of the byte it points at. A text that is not
%% UTF-8 raises, which no `String` is.
-spec compile(binary()) -> {'Right', re:mp()} | {'Left', {binary(), non_neg_integer()}}.
compile(Text) ->
    case re:compile(Text, [unicode]) of
        {ok, Pattern} -> {'Right', Pattern};
        {error, {Message, Offset}} -> {'Left', {list_to_binary(Message), Offset}}
    end.

%% Appendix G.13: each primitive over the host's `re:run` answers what it
%% found, or the host's limit passed, which the host answers as no match
%% without `report_errors`, or a match or a group that begins or ends inside
%% a character, which `\C` matches part of.

%% Whether the text has a match, nothing captured and so nothing cut.
-spec has_match(binary(), re:mp()) -> {'Answer', boolean()} | 'PassedLimit'.
has_match(Text, Pattern) ->
    case re:run(Text, Pattern, [report_errors, {capture, none}]) of
        match -> {'Answer', true};
        nomatch -> {'Answer', false};
        {error, match_limit} -> 'PassedLimit';
        {error, match_limit_recursion} -> 'PassedLimit'
    end.

%% The first match, or `None`.
-spec first(binary(), re:mp()) -> answer({'Some', match()} | 'None').
first(Text, {re_pattern, Count, _, _, _} = Pattern) ->
    case re:run(Text, Pattern, [report_errors, {capture, all, index}]) of
        {match, Captures} ->
            case is_whole(Text, Captures) of
                true -> {'Answer', {'Some', match(Text, Count, Captures)}};
                false -> 'CutCharacter'
            end;
        nomatch -> {'Answer', 'None'};
        {error, match_limit} -> 'PassedLimit';
        {error, match_limit_recursion} -> 'PassedLimit'
    end.

%% Every match in the text's order, each with the text between it and the
%% match before it, and the text after the last.
-spec every(binary(), re:mp()) -> answer({[{binary(), match()}], binary()}).
every(Text, {re_pattern, Count, _, _, _} = Pattern) ->
    case re:run(Text, Pattern, [report_errors, global, {capture, all, index}]) of
        {match, Matches} -> cut(Text, Count, 0, Matches, []);
        nomatch -> {'Answer', {[], Text}};
        {error, match_limit} -> 'PassedLimit';
        {error, match_limit_recursion} -> 'PassedLimit'
    end.

cut(Text, _, Offset, [], Acc) ->
    {'Answer', {lists:reverse(Acc), binary:part(Text, Offset, byte_size(Text) - Offset)}};
cut(Text, Count, Offset, [[{Start, Length} | _] = Captures | Matches], Acc) ->
    case is_whole(Text, Captures) of
        true ->
            Before = binary:part(Text, Offset, Start - Offset),
            cut(Text, Count, Start + Length, Matches,
                [{Before, match(Text, Count, Captures)} | Acc]);
        false ->
            'CutCharacter'
    end.

%% The host answers an unset group at `{-1, 0}` and drops those unset at the
%% end, which are put back here, up to the pattern's count. Asking for each
%% group by number answers every one, at a third of the host's match more
%% on a text of a hundred bytes. The count is the compiled pattern's second
%% element, which the host's page does not promise and its own `re:split`
%% reads; a test holds it to the host's count.
match(Text, Count, [{Start, Length} | Groups]) ->
    Unset = lists:duplicate(Count - length(Groups), 'None'),
    {'Match', binary:part(Text, Start, Length), [group(Text, Group) || Group <- Groups] ++ Unset}.

%% Whether every capture begins and ends between characters, where the byte
%% is no continuation byte of UTF-8's, or is unset.
is_whole(Text, Captures) ->
    lists:all(fun(Capture) -> is_whole_capture(Text, Capture) end, Captures).

is_whole_capture(_, {-1, 0}) ->
    true;
is_whole_capture(Text, {Start, Length}) ->
    is_between(Text, Start) andalso is_between(Text, Start + Length).

is_between(Text, Index) when Index >= byte_size(Text) ->
    true;
is_between(Text, Index) ->
    binary:at(Text, Index) band 16#C0 =/= 16#80.

group(_, {-1, 0}) ->
    'None';
group(Text, {Start, Length}) ->
    {'Some', binary:part(Text, Start, Length)}.
