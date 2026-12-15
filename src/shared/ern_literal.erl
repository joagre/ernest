%% A value as Ernest writes its literal, report §2.5 and Appendix E.9: a
%% float's shortest digits laid out, and a string and a character with the
%% escapes they need. The runtime's printer of values (ern_show),
%% `Float.toString`, the parser's helps, which write a pattern back, and
%% the lexer's, which writes an escape, each write a literal so, and the
%% rule is written once, here, with §2.1's set of the characters beyond
%% the control characters that no source holds and every escape escapes.
%%
%% A text is escaped by a walk of its binary that appends to its answer
%% (escaped/3), which a fault's cause is written by too
%% (ern_show:controls/2), so that writing a large text holds the text and
%% its answer and no list of its characters.
-module(ern_literal).

-export([float_text/1, string_text/1, char_text/1, escape/2, escaped/3,
         is_bidirectional_or_separator/1]).

%% Report Appendix E.9: the shortest digits that read back as the same
%% value, which float_to_list/2's `short` gives, written plain from 0.0001
%% to below 1.0e16 and as one digit, the point, the rest and the exponent
%% beyond, the exponent's sign only when negative. It is Erlang, since the
%% runtime's printer needs the same layout
%% (the log's *The Principles Review of 2026-10-09, the Judgments*).
-spec float_text(float()) -> string().
float_text(Float) when Float < 0 -> [$- | float_text(-Float)];
float_text(Float) when Float == 0 -> "0.0";
float_text(Float) ->
    {Digits, Point} = digits(float_to_list(Float, [short])),
    case Float >= 1.0e-4 andalso Float < 1.0e16 of
        true -> plain(Digits, Point);
        false -> scientific(Digits, Point)
    end.

%% The significant digits of short's text, and where the point stands among
%% them: the value is 0.Digits times ten to Point.
digits(Short) ->
    {Mantissa, Exponent} = case string:split(Short, "e") of
                               [Before, After] -> {Before, list_to_integer(After)};
                               [Before] -> {Before, 0}
                           end,
    [Whole, Fraction] = string:split(Mantissa, "."),
    All = Whole ++ Fraction,
    Leading = length(lists:takewhile(fun(Char) -> Char =:= $0 end, All)),
    Digits = lists:reverse(lists:dropwhile(fun(Char) -> Char =:= $0 end,
                                           lists:reverse(lists:nthtail(Leading, All)))),
    {Digits, length(Whole) - Leading + Exponent}.

plain(Digits, Point) when Point =< 0 ->
    "0." ++ lists:duplicate(-Point, $0) ++ Digits;
plain(Digits, Point) when Point >= length(Digits) ->
    Digits ++ lists:duplicate(Point - length(Digits), $0) ++ ".0";
plain(Digits, Point) ->
    {Whole, Fraction} = lists:split(Point, Digits),
    Whole ++ "." ++ Fraction.

scientific([First | Rest], Point) ->
    [First, $. | case Rest of [] -> "0"; _ -> Rest end] ++ "e" ++ integer_to_list(Point - 1).

-spec string_text(unicode:unicode_binary()) -> unicode:unicode_binary().
string_text(Text) ->
    <<(escaped(Text, fun(Char) -> escape(Char, $") end, <<$">>))/binary, $">>.

-spec char_text(char()) -> unicode:chardata().
char_text(Char) -> [$', escape(Char, $'), $'].

%% Report §2.5: the escapes a literal needs, the quote being the literal's
%% own, or `none` outside a literal. Report §2.1: a control character, a
%% bidirectional control and a line or a paragraph separator, which no
%% source holds, are written as `\u{...}`, `"a\u{202E}b"`.
-spec escape(char(), char() | none) -> unicode:chardata().
escape(Quote, Quote) -> [$\\, Quote];
escape($\\, _) -> "\\\\";
escape($\n, _) -> "\\n";
escape($\t, _) -> "\\t";
escape($\r, _) -> "\\r";
escape(Char, _) when Char < 16#20; Char >= 16#7F, Char =< 16#9F -> code_point_escape(Char);
escape(Char, _) ->
    case is_bidirectional_or_separator(Char) of
        true -> code_point_escape(Char);
        false -> [Char]
    end.

%% Report §2.5: a character as `\u{...}` writes it, its code point in hex,
%% upper case and unpadded, `\u{1B}`, `\u{202E}`.
code_point_escape(Char) -> "\\u{" ++ integer_to_list(Char, 16) ++ "}".

%% Text, appended to Acc, with each character as Escape writes it, which
%% answers `[Char]` for a character written as itself. A run of such
%% characters is appended as the bytes Text holds, taken whole where the
%% run ends, so that the walk makes no list of the characters. A text that
%% is not UTF-8 matches no clause and raises.
-spec escaped(unicode:unicode_binary(), fun((char()) -> unicode:chardata()), binary()) ->
          unicode:unicode_binary().
escaped(Text, Escape, Acc) ->
    escaped(Text, Text, 0, Escape, Acc).

%% Rest is what is left of Text, and the run not yet appended begins at
%% Start, a byte of Text.
escaped(<<Char/utf8, Rest/binary>>, Text, Start, Escape, Acc) ->
    case Escape(Char) of
        [Char] ->
            escaped(Rest, Text, Start, Escape, Acc);
        Escaped ->
            Next = byte_size(Text) - byte_size(Rest),
            Run = binary:part(Text, Start, Next - byte_size(<<Char/utf8>>) - Start),
            escaped(Rest, Text, Next, Escape,
                    <<Acc/binary, Run/binary, (unicode:characters_to_binary(Escaped))/binary>>)
    end;
escaped(<<>>, Text, Start, _, Acc) ->
    <<Acc/binary, (binary:part(Text, Start, byte_size(Text) - Start))/binary>>.

%% Report §2.1: a bidirectional control, U+061C, U+200E, U+200F, U+202A to
%% U+202E and U+2066 to U+2069, or a line or a paragraph separator, U+2028
%% and U+2029, which no source holds, as it holds no control character,
%% and which every escape escapes as it escapes one (§11): a literal's and
%% a fault's cause's, `\u{202E}` (escape/2, ern_show:controls/2), the job's
%% own (ern_job:control_free/1) and JSON's (ern_conf:quoted/1). A peer's
%% name holds none of them either (§12.5). It is no class of the
%% character's, and Char.isControl keeps the control characters alone.
-spec is_bidirectional_or_separator(char()) -> boolean().
is_bidirectional_or_separator(Char) when Char < 16#061C; Char > 16#2069 ->
    false;
is_bidirectional_or_separator(Char) ->
    lists:member(Char, [16#061C, 16#200E, 16#200F, 16#2028, 16#2029])
        orelse (Char >= 16#202A andalso Char =< 16#202E)
        orelse (Char >= 16#2066 andalso Char =< 16#2069).
