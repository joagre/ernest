%% Diagnostics, report §11.5: one record for every stage, rendered as the
%% first line `file:line:column: [code] message`, then the source with a
%% gutter, the spans underlined and labeled, and at most one help line. A
%% source's lines are cut here, for the excerpt and the formatter, and the
%% lexer reads each line's end as they do.
-module(ern_diagnostic).

-export([span/1, short/2, format/3, source_lines/1, without_bom/1, without_return/1]).

-export_type([position/0, span/0, diagnostic/0]).

-include_lib("shared/include/ern_diagnostic.hrl").

-type span() :: {pos_integer(), pos_integer(), {pos_integer(), pos_integer()}}.
%% line, column, and the end, exclusive, as line and column
-type diagnostic() :: #diagnostic{}.

%% A token's position, which carries the end of the token before it as
%% well; the lexer's `position()` is this type.
-type position() :: {pos_integer(), pos_integer(), {pos_integer(), pos_integer()},
                     {pos_integer(), pos_integer()}}.

%% A span from a token's position, or a span as it is.
-spec span(position() | span()) -> span().
span({Line, Column, End, _PreviousEnd}) -> {Line, Column, End};
span({_, _, _} = Span) -> Span.

%% The first line alone: what a tool parses, the error code in brackets
%% after the place (report §11.5, Appendix I).
-spec short(string(), diagnostic()) -> string().
short(File, #diagnostic{span = {Line, Column, _}, code = ErrorCode, message = Message}) ->
    lists:flatten(io_lib:format("~ts:~B:~B: [~ts] ~ts", [File, Line, Column, ErrorCode, Message])).

%% The first line, then the source with the spans underlined, the primary
%% with `^`, each label's with `-` followed by the label, and the help line.
-spec format(string(), unicode:chardata(), diagnostic()) -> string().
format(File, Source, #diagnostic{span = Span, labels = Labels, help = Help} = Diagnostic) ->
    Lines = lines(Source),
    Marks = lists:sort([{Span, $^, ""}
                        | [{LabelSpan, $-, Label} || {LabelSpan, Label} <- Labels]]),
    Width = length(integer_to_list(lists:max([Line || {{Line, _, _}, _, _} <- Marks]))),
    Body = marks(Marks, Lines, Width, 0),
    HelpLine = case Help of
                   undefined -> [];
                   _ -> [gutter(Width), "= help: ", Help, "\n"]
               end,
    lists:flatten([short(File, Diagnostic), "\n", Body, HelpLine]).

%% Each mark: the line before it when it is the first mark and the line
%% exists, a line `...` where lines are passed over since the last one
%% shown (report §11.5), the source line unless it was just printed, then
%% the underline.
marks([], _, _, _) ->
    [];
marks([{{Line, Column, End}, Mark, Label} | Rest], Lines, Width, LastPrinted) ->
    LineBefore = case LastPrinted =:= 0 andalso Line > 1 of
                     true -> source_line(Line - 1, Lines, Width);
                     false when LastPrinted > 0, Line > LastPrinted + 1 -> "...\n";
                     false -> []
                 end,
    SourceLine = case Line =:= LastPrinted of
                     true -> [];
                     false -> source_line(Line, Lines, Width)
                 end,
    Suffix = case Label of "" -> ""; _ -> " " ++ Label end,
    Underline = [gutter(Width), lists:duplicate(Column - 1, $\s),
                 lists:duplicate(width(Line, Column, End, Lines), Mark), Suffix,
                 "\n"],
    [LineBefore, SourceLine, Underline | marks(Rest, Lines, Width, Line)].

source_line(LineNumber, Lines, Width) ->
    case LineNumber =< length(Lines) of
        true ->
            [io_lib:format("~*B |", [Width, LineNumber]), text(lists:nth(LineNumber, Lines)), "\n"];
        false -> []
    end.

%% A source line behind its gutter's bar, its trailing blanks trimmed; a
%% line of blanks leaves no space behind the bar, so that no line of a
%% diagnostic ends in a space.
text(Line) ->
    case string:trim(Line, trailing, " ") of
        [] -> [];
        Trimmed -> [" ", Trimmed]
    end.

gutter(Width) -> [lists:duplicate(Width, $\s), " | "].

%% The underline's width: the span on its first line, at least one column.
width(Line, Column, {Line, EndColumn}, _) ->
    max(1, EndColumn - Column);
width(Line, Column, _, Lines) when Line =< length(Lines) ->
    max(1, length(lists:nth(Line, Lines)) - Column + 1);
width(_, _, _, _) ->
    1.

%% Report §11.5: the source's lines as an excerpt shows them, each
%% character one column (shown/1).
lines(Source) ->
    [[shown(Char) || Char <- Line] || Line <- source_lines(Source)].

%% Report §2.1, §11.5: a source's lines as the lexer counts them, which
%% the excerpt and the formatter read: a leading byte-order mark is
%% stripped, a line ends at a line feed, and a carriage return before it
%% ends the line with it; a carriage return anywhere else is a column of
%% the line. A byte that begins no UTF-8 character is U+FFFD, so that the
%% lexer's refusal of one shows its line.
-spec source_lines(unicode:chardata()) -> [string()].
source_lines(Source) ->
    [without_return(Line) || Line <- string:split(chars(Source), "\n", all)].

%% Report §2.1: characters without the byte-order mark that leads them.
-spec without_bom(string()) -> string().
without_bom([16#FEFF | Rest]) -> Rest;
without_bom(Chars) -> Chars.

%% A line without the carriage return that ends it.
-spec without_return(string()) -> string().
without_return(Line) ->
    case lists:reverse(Line) of
        [$\r | Rest] -> lists:reverse(Rest);
        _ -> Line
    end.

chars(<<_/binary>> = Source) -> without_bom(decoded(Source));
chars(Source) -> chars(unicode:characters_to_binary(Source)).

decoded(<<Char/utf8, Rest/binary>>) -> [Char | decoded(Rest)];
decoded(<<_, Rest/binary>>) -> [16#FFFD | decoded(Rest)];
decoded(<<>>) -> [].

%% Report §11.5: an excerpt shows a tab as a space, a control character
%% as its picture, and one of U+0080 to U+009F, a bidirectional control or
%% a line or a paragraph separator (§2.1) as U+FFFD, one column each, so
%% that the caret stays under it and none of a source's reaches the
%% terminal to reorder or break the line.
shown($\t) -> $\s;
shown(Char) when Char < 16#20 -> 16#2400 + Char;
shown(16#7F) -> 16#2421;
shown(Char) when Char >= 16#80, Char =< 16#9F -> 16#FFFD;
shown(Char) ->
    case ern_literal:is_bidirectional_or_separator(Char) of
        true -> 16#FFFD;
        false -> Char
    end.
