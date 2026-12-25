%% Lexer for Ernest, report section 2. Input is Unicode text; output is a
%% flat token list ending in {eof, Position}. Every token carries a
%% position(): the line and column of its first character, both 1-based,
%% columns in code points, then where it ends and where the token before it
%% ended.
%%
%% Tokens: {int | float | char | string | bool | ident | typename | doc |
%% module_doc, Position, Value} and {Symbol, Position} for reserved words,
%% operators, and delimiters. A doc token holds a `///` block's lines, a
%% module_doc token a `//!` block's, each line with where its `///` or
%% `//!` stands (report §2.2); doc_text/1 joins them. With `comments`, an
%% ordinary comment is a token {comment, Position, Text} too, one among a
%% doc block's lines after the block's token (tokenize/2).
%%
%% A string between double quotes that holds a hole is {interpolation,
%% Position, Parts} (report §2.5): its text runs, each a binary that is not
%% empty, and its holes, each {hole, Position, Tokens}, the tokens of the
%% name or the field it holds at their own columns, as they are lexed
%% outside a string. One without a hole is a `string` token.
-module(ern_lexer).

-export([tokenize/1, tokenize/2, doc_text/1, symbol/1, position/1]).

-include_lib("shared/include/ern_diagnostic.hrl").

-export_type([position/0, token/0, part/0, doc_line/0]).

-type position() :: ern_diagnostic:position().
%% line, column, the end (exclusive) as line and column, and the end of the
%% previous token, from which the parser sets a node's end (report §11.5)
-type token() ::
    {int, position(), integer()}
  | {float, position(), float()}
  | {char, position(), char()}
  | {string, position(), unicode:unicode_binary()}
  | {interpolation, position(), [part()]}
  | {bool, position(), boolean()}
  | {ident, position(), atom()}
  | {typename, position(), atom()}
  | {doc | module_doc, position(), [doc_line()]}
  | {comment, position(), unicode:unicode_binary()}
  | {atom(), position()}.

%% Report §2.2: a doc block's line, the line and the column of its `///`
%% or `//!` and its text.
-type doc_line() :: {pos_integer(), pos_integer(), unicode:unicode_binary()}.

%% Report §2.5: an interpolation's text run, or one of its holes.
-type part() :: unicode:unicode_binary() | {hole, position(), [token()]}.

%% Report §2.4: the reserved words but `true` and `false`, which
%% word_token/3 makes tokens of their own; a word read by its position is
%% an identifier to the lexer, and the parser reads it at its place.
-define(RESERVED, [match, 'when', 'receive', 'after', 'or', as, 'if', then, 'else', fn,
                   'let', type, export, abstract, foreign]).

%% Longest first, so that the first symbol symbol_at/2 finds in the list
%% is the longest, max-munch.
-define(SYMBOLS, ["#(", "<<", ">>", "<-", "->", "==", "!=", "<=", ">=", "&&",
                  "||", "|>", "<>", "::", "..",
                  "(", ")", "{", "}", "[", "]", ",", ";", ":", "=", "|", ".",
                  "+", "-", "*", "/", "%", "<", ">", "!"]).

%% What a call reads under its options, read once: whether a comment is a
%% token, and whether a name the host has not met is the stand-in.
-record(lexing, {comments, no_new_names}).

-spec tokenize(unicode:chardata()) -> {ok, [token()]} | {error, ern_diagnostic:diagnostic()}.
tokenize(Source) ->
    tokenize(Source, []).

%% With `comments`, every ordinary comment is a token too, `{comment,
%% Position, Text}` with the text as written, for the formatter (report
%% §11.6); it moves no other token's previous end, so the parser's spans
%% are the same. With `no_new_names`, a name the host has not met is the
%% stand-in `'$unmet'`: the host keeps a name it has met for ever, so text
%% that is read and not run, a line being typed, is read so (report §11.2).
-spec tokenize(unicode:chardata(), [comments | no_new_names]) ->
          {ok, [token()]} | {error, ern_diagnostic:diagnostic()}.
tokenize(Source, Options) ->
    Lexing = #lexing{comments = lists:member(comments, Options),
                     no_new_names = lists:member(no_new_names, Options)},
    case unicode:characters_to_list(Source) of
        Chars when is_list(Chars) ->
            Text = ern_diagnostic:without_bom(Chars),
            try refuse_controls(Text, 1, 1), lex(Text, 1, 1, {1, 1}, [], Lexing) of
                Tokens -> {ok, Tokens}
            catch
                throw:{lex_error, Diagnostic} -> {error, Diagnostic}
            end;
        {_, Decoded, _} ->
            {Line, Column} = place(ern_diagnostic:without_bom(Decoded), 1, 1),
            {error, diagnostic(Line, Column, 'invalid-utf8', "input is not valid UTF-8", false)}
    end.

%% Report §2.1: where the byte after the characters stands, the first that
%% begins no UTF-8 character.
place([], Line, Column) -> {Line, Column};
place([$\n | Rest], Line, _) -> place(Rest, Line + 1, 1);
place([_ | Rest], Line, Column) -> place(Rest, Line, Column + 1).

%% Report §2.1: a control character but tab, line feed and carriage
%% return, a bidirectional control and a line or a paragraph separator are
%% each an error wherever they stand, a comment and a doc block among them,
%% so that no source carries one to a terminal or reorders the line a
%% reader sees; the first is refused, and its help writes the escape
%% (§11.5).
refuse_controls([], _, _) ->
    ok;
refuse_controls([$\n | Rest], Line, _) ->
    refuse_controls(Rest, Line + 1, 1);
refuse_controls([Char | _], Line, Column) when Char < 16#20, Char =/= $\t, Char =/= $\r;
                                               Char >= 16#7F, Char =< 16#9F ->
    refused(Line, Column, "control character", Char);
refuse_controls([Char | Rest], Line, Column) ->
    case ern_literal:is_bidirectional_or_separator(Char) of
        true -> refused(Line, Column, refused_kind(Char), Char);
        false -> refuse_controls(Rest, Line, Column + 1)
    end.

-spec refused(pos_integer(), pos_integer(), string(), char()) -> no_return().
refused(Line, Column, Kind, Char) ->
    error_at(Line, Column, 'control-character', io_lib:format("~ts U+~4.16.0B", [Kind, Char]),
             lists:flatten(["a string or a character literal writes it `",
                            ern_literal:escape(Char, none), "`"])).

refused_kind(16#2028) -> "line separator";
refused_kind(16#2029) -> "paragraph separator";
refused_kind(_) -> "bidirectional control".

%%
%% Main loop. Acc is reversed; PreviousEnd is the end of the last token
%% emitted.
%%

lex([], Line, Column, PreviousEnd, Acc, _Lexing) ->
    lists:reverse([{eof, {Line, Column, {Line, Column}, PreviousEnd}} | Acc]);
lex([$\n | Rest], Line, _Column, PreviousEnd, Acc, Lexing) ->
    lex(Rest, Line + 1, 1, PreviousEnd, Acc, Lexing);
lex([Char | Rest], Line, Column, PreviousEnd, Acc, Lexing)
  when Char =:= $\s; Char =:= $\t; Char =:= $\r ->
    lex(Rest, Line, Column + 1, PreviousEnd, Acc, Lexing);
%% report §2.2: `///` begins a doc comment, `//!` a module's doc comment
%% and `////` an ordinary one
lex("////" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_line_comment("////", Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("///" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_doc(doc, Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("//!" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_doc(module_doc, Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("//" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_line_comment("//", Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("/*" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    {Text, Rest1, EndLine, EndColumn} =
        block_comment(Rest, 1, Line, Column + 2, Line, Column, "*/"),
    Position = {Line, Column, {EndLine, EndColumn}, PreviousEnd},
    lex(Rest1, EndLine, EndColumn, PreviousEnd,
        with_comment(Lexing#lexing.comments, Text, Position, Acc), Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $0, Char =< $9 ->
    {Kind, Value, Rest, EndColumn} = number(Input, Line, Column),
    refuse_word_after_number(Rest, Line, EndColumn),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [{Kind, {Line, Column, {Line, EndColumn}, PreviousEnd}, Value} | Acc], Lexing);
lex([$" | Rest], Line, Column, PreviousEnd, Acc, Lexing) ->
    {Parts, Rest1, EndColumn} = string_body(Rest, Line, Column + 1, Column, [], [], Lexing),
    Position = {Line, Column, {Line, EndColumn}, PreviousEnd},
    lex(Rest1, Line, EndColumn, {Line, EndColumn}, [quoted(Position, Parts) | Acc], Lexing);
lex([$` | Rest], Line, Column, PreviousEnd, Acc, Lexing) ->
    %% report §2.5: a raw string, no escapes, may span lines
    {Chars, Rest1, EndLine, EndColumn} = raw_body(Rest, Line, Column + 1, Line, Column, []),
    lex(Rest1, EndLine, EndColumn, {EndLine, EndColumn},
        [{string, {Line, Column, {EndLine, EndColumn}, PreviousEnd},
          unicode:characters_to_binary(Chars)} | Acc], Lexing);
lex([$' | Rest], Line, Column, PreviousEnd, Acc, Lexing) ->
    {Char, Rest1, EndColumn} = char_body(Rest, Line, Column),
    lex(Rest1, Line, EndColumn, {Line, EndColumn},
        [{char, {Line, Column, {Line, EndColumn}, PreviousEnd}, Char} | Acc], Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $a, Char =< $z; Char =:= $_ ->
    {Name, Rest} = word(Input, Line, Column),
    EndColumn = Column + length(Name),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [word_token(Name, {Line, Column, {Line, EndColumn}, PreviousEnd}, Lexing) | Acc],
        Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $A, Char =< $Z ->
    {Name, Rest} = word(Input, Line, Column),
    EndColumn = Column + length(Name),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [{typename, {Line, Column, {Line, EndColumn}, PreviousEnd}, name(Name, Lexing)} | Acc],
        Lexing);
lex(Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    case symbol_at(Input, ?SYMBOLS) of
        {Symbol, Rest, Length} ->
            EndColumn = Column + Length,
            lex(Rest, Line, EndColumn, {Line, EndColumn},
                [{Symbol, {Line, Column, {Line, EndColumn}, PreviousEnd}} | Acc], Lexing);
        none ->
            %% report §2.1: a character that begins no token, `#` with no
            %% `(` after it among them; report §11.5: one before a `{`
            %% writes a map as another language does
            Help = case Input of
                       [$#, ${ | _] -> "a map is made by `Map.fromList([#(k, v)])`";
                       _ -> undefined
                   end,
            error_at(Line, Column, 'illegal-character', illegal(hd(Input)), Help)
    end.

%% Report §2.1, §11: a character that begins no token as its refusal names
%% it, between backquotes, or, one every escape escapes, a format
%% character, by its code point, as a control character is named
%% (refused/4), so that none stands unseen in the line.
illegal(Char) ->
    case ern_literal:is_escaped(Char) of
        true -> ["illegal character U+", string:pad(integer_to_list(Char, 16), 4, leading, $0)];
        false -> io_lib:format("illegal character `~ts`", [[Char]])
    end.

%%
%% Comments
%%

%% A `//` or `////` comment runs to the end of its line.
lex_line_comment(Opener, Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    {Body, Rest} = line(Input),
    Text = Opener ++ Body,
    EndColumn = Column + length(Text),
    lex(Rest, Line, EndColumn, PreviousEnd,
        with_comment(Lexing#lexing.comments, Text,
                     {Line, Column, {Line, EndColumn}, PreviousEnd}, Acc),
        Lexing).

%% Report §2.2: a doc block, of `///` lines or of `//!` lines, Kind, whose
%% first line's text is Input, a token of its own; with `comments`, the
%% comments among its lines follow it. A doc comment after a token on its
%% line is an error.
lex_doc(Kind, Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    not is_after_token(Acc, Line)
        orelse error_at(Line, Column, 'trailing-doc-comment',
                        ["a doc comment `", opener(Kind), "` stands on a line of its own; a note"
                         " after code is written `//`"]),
    {DocLines, Comments, Rest, EndLine} = doc_block(Kind, Input, Line, Column, PreviousEnd, [], []),
    Token = {Kind, {Line, Column, {EndLine, 1}, PreviousEnd}, DocLines},
    Among = case Lexing#lexing.comments of
                true -> Comments;
                false -> []
            end,
    lex(Rest, EndLine, 1, {EndLine, 1}, Among ++ [Token | Acc], Lexing).

opener(doc) -> "///";
opener(module_doc) -> "//!".

%% Report §2.2: whether a token stands before this point on the line.
is_after_token([{Kind, _, _} | Before], Line)
  when Kind =:= comment; Kind =:= doc; Kind =:= module_doc ->
    is_after_token(Before, Line);
is_after_token([Token | _], Line) ->
    {_, _, {EndLine, _}, _} = position(Token),
    EndLine =:= Line;
is_after_token([], _Line) ->
    false.

with_comment(true, Text, Position, Acc) ->
    [{comment, Position, unicode:characters_to_binary(Text)} | Acc];
with_comment(false, _Text, _Position, Acc) ->
    Acc.

%% Report §2.2: a doc block's lines, from the text after the first one's
%% `///` or `//!`, Input: each line of its Kind after it with no token
%% between, whatever blank lines and comments stand among them. One space
%% after the `///` or the `//!` is dropped. Answers the lines, the comments
%% among them as tokens, reversed, the rest from the line after the last
%% one, and that line's number. Lines and Comments gather in reverse, so
%% that a block's cost grows with its lines and its comments.
doc_block(Kind, Input, Line, Column, PreviousEnd, Lines, Comments) ->
    Content = case Input of [$\s | Rest] -> Rest; _ -> Input end,
    {Text, Rest1} = line(Content),
    Lines1 = [{Line, Column, unicode:characters_to_binary(Text)} | Lines],
    %% Rest1 is the line's line feed and what follows, or nothing, so no
    %% column is read before the next line's
    case next_doc_line(Kind, Rest1, Line, Column, PreviousEnd, []) of
        {yes, Rest2, NextLine, NextColumn, Among} ->
            doc_block(Kind, Rest2, NextLine, NextColumn, PreviousEnd, Lines1, Among ++ Comments);
        no ->
            {lists:reverse(Lines1), Comments, after_newline(Rest1), Line + 1}
    end.

line(Input) -> line(Input, []).

line([$\n | _] = Rest, Acc) -> {ern_diagnostic:without_return(lists:reverse(Acc)), Rest};
line([], Acc) -> {ern_diagnostic:without_return(lists:reverse(Acc)), []};
line([Char | Rest], Acc) -> line(Rest, [Char | Acc]).

after_newline([$\n | Rest]) -> Rest;
after_newline(Rest) -> Rest.

%% The next line of a doc block of Kind, past blank lines and comments, the
%% comments gathered reversed: the text after its `///` or `//!`, where it
%% stands, and the comments; no where a token, the end of the input or a
%% doc comment of the other kind comes first.
next_doc_line(Kind, [$\n | Rest], Line, _Column, PreviousEnd, Comments) ->
    next_doc_line(Kind, Rest, Line + 1, 1, PreviousEnd, Comments);
next_doc_line(Kind, [Char | Rest], Line, Column, PreviousEnd, Comments)
  when Char =:= $\s; Char =:= $\t; Char =:= $\r ->
    next_doc_line(Kind, Rest, Line, Column + 1, PreviousEnd, Comments);
next_doc_line(Kind, "////" ++ _ = Input, Line, Column, PreviousEnd, Comments) ->
    among_comment(Kind, Input, Line, Column, PreviousEnd, Comments);
next_doc_line(doc, "///" ++ Rest, Line, Column, _PreviousEnd, Comments) ->
    {yes, Rest, Line, Column, Comments};
next_doc_line(module_doc, "//!" ++ Rest, Line, Column, _PreviousEnd, Comments) ->
    {yes, Rest, Line, Column, Comments};
next_doc_line(_Kind, "///" ++ _, _Line, _Column, _PreviousEnd, _Comments) ->
    no;
next_doc_line(_Kind, "//!" ++ _, _Line, _Column, _PreviousEnd, _Comments) ->
    no;
next_doc_line(Kind, "//" ++ _ = Input, Line, Column, PreviousEnd, Comments) ->
    among_comment(Kind, Input, Line, Column, PreviousEnd, Comments);
next_doc_line(Kind, "/*" ++ Rest, Line, Column, PreviousEnd, Comments) ->
    {Text, Rest1, EndLine, EndColumn} =
        block_comment(Rest, 1, Line, Column + 2, Line, Column, "*/"),
    Comment = {comment, {Line, Column, {EndLine, EndColumn}, PreviousEnd},
               unicode:characters_to_binary(Text)},
    next_doc_line(Kind, Rest1, EndLine, EndColumn, PreviousEnd, [Comment | Comments]);
next_doc_line(_Kind, _Input, _Line, _Column, _PreviousEnd, _Comments) ->
    no.

%% A line comment among a doc block's lines, and the next line after it.
among_comment(Kind, Input, Line, Column, PreviousEnd, Comments) ->
    {Text, Rest} = line(Input),
    EndColumn = Column + length(Text),
    Comment = {comment, {Line, Column, {Line, EndColumn}, PreviousEnd},
               unicode:characters_to_binary(Text)},
    next_doc_line(Kind, Rest, Line, EndColumn, PreviousEnd, [Comment | Comments]).

%% Report §2.2: a doc block's text, its lines joined by line feeds.
-spec doc_text([doc_line()]) -> unicode:unicode_binary().
doc_text(DocLines) ->
    iolist_to_binary(lists:join(<<"\n">>, [Text || {_, _, Text} <- DocLines])).

%% A block comment's text, from its `/*` to its `*/`, gathered reversed in
%% Seen as it is read, and what follows it.
block_comment([], _Depth, _Line, _Column, StartLine, StartColumn, _Seen) ->
    unfinished_at(StartLine, StartColumn, 'unclosed-delimiter', "the block comment never closes");
block_comment("*/" ++ Rest, 1, Line, Column, _StartLine, _StartColumn, Seen) ->
    {lists:reverse("/*" ++ Seen), Rest, Line, Column + 2};
block_comment("*/" ++ Rest, Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth - 1, Line, Column + 2, StartLine, StartColumn, "/*" ++ Seen);
block_comment("/*" ++ Rest, Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth + 1, Line, Column + 2, StartLine, StartColumn, "*/" ++ Seen);
block_comment([$\n | Rest], Depth, Line, _Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth, Line + 1, 1, StartLine, StartColumn, [$\n | Seen]);
block_comment([Char | Rest], Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth, Line, Column + 1, StartLine, StartColumn, [Char | Seen]).

%%
%% Numbers, report §2.5: int = decimal | "0x" hexdigit {["_"] hexdigit} |
%% "0o" ... | "0b" ...; float = decimal ("." decimal [exponent] | exponent); decimal =
%% digit {["_"] digit}. Returns the kind, the value, the rest, and the
%% column after the text, underscores counted.
%%

number([$0, Prefix | Rest], Line, Column) when Prefix =:= $x; Prefix =:= $o; Prefix =:= $b ->
    {Base, Name} = case Prefix of
                       $x -> {16, "a hexadecimal"};
                       $o -> {8, "an octal"};
                       $b -> {2, "a binary"}
                   end,
    {Digits, Consumed, Rest1} = digits(Rest, fun(Char) -> digit_value(Char) < Base end),
    case {Digits, Rest} of
        {[], [$_ | _]} ->
            error_at(Line, Column + 2, 'misplaced-underscore', "`_` must stand between two digits");
        {[], _} ->
            error_at(Line, Column, 'empty-base-prefix',
                     [$`, $0, Prefix, $`] ++ " needs " ++ Name ++ " digit");
        _ -> ok
    end,
    EndColumn = Column + 2 + Consumed,
    case Rest1 of
        [Char | _] when Char =/= $_ ->
            case is_word_char(Char) of
                true -> error_at(Line, EndColumn, 'digit-outside-base',
                                 [$`, Char, $`] ++ " is not " ++ Name ++ " digit");
                false -> ok
            end;
        _ ->
            ok
    end,
    {int, list_to_integer(Digits, Base), Rest1, EndColumn};
number([$0, Prefix | _], Line, Column) when Prefix =:= $X; Prefix =:= $O; Prefix =:= $B ->
    error_at(Line, Column, 'uppercase-base-prefix',
             "a base prefix is lowercase: `0" ++ [Prefix + 32, $`]);
number(Input, Line, Column) ->
    {Whole, WholeWidth, AfterWhole} = digits(Input, fun is_digit/1),
    case AfterWhole of
        [$., Digit | _] when Digit >= $0, Digit =< $9 ->
            {Fraction, FractionWidth, AfterFraction} = digits(tl(AfterWhole), fun is_digit/1),
            {Exponent, ExponentWidth, AfterExponent} = exponent(AfterFraction),
            Text = Whole ++ "." ++ Fraction ++ Exponent,
            {float, float_value(Text, Line, Column), AfterExponent,
             Column + WholeWidth + 1 + FractionWidth + ExponentWidth};
        _ ->
            case exponent(AfterWhole) of
                {"", 0, _} ->
                    {int, list_to_integer(Whole), AfterWhole, Column + WholeWidth};
                %% report §2.5: an exponent alone makes a float, `1e10`;
                %% the host reads a float only with its point
                {Exponent, ExponentWidth, AfterExponent} ->
                    {float, float_value(Whole ++ ".0" ++ Exponent, Line, Column), AfterExponent,
                     Column + WholeWidth + ExponentWidth}
            end
    end.

%% Report §2.5: nothing word-like directly after a number.
refuse_word_after_number([$_ | _], Line, Column) ->
    error_at(Line, Column, 'misplaced-underscore', "`_` must stand between two digits");
refuse_word_after_number([Next | _], Line, Column) ->
    case is_word_char(Next) of
        true -> error_at(Line, Column, 'letter-after-number',
                         [$`, Next, $`] ++ " cannot follow a number directly");
        false -> ok
    end;
refuse_word_after_number([], _, _) ->
    ok.

%% A float literal's value, rounded to the nearest Float. One that rounds
%% beyond the largest finite Float is an error at the literal (report §2.5);
%% one that rounds below the smallest is 0.0.
float_value(Text, Line, Column) ->
    try
        list_to_float(Text)
    catch
        error:badarg ->
            error_at(Line, Column, 'float-too-large',
                     "the float literal is beyond the largest finite Float")
    end.

%% The digits IsDigit accepts, a single `_` allowed between two of them:
%% the digits without it, the characters consumed, and the rest. An `_`
%% that does not stand between two digits is left in the rest.
digits(Input, IsDigit) ->
    digits(Input, IsDigit, [], 0).

digits([$_, Digit | Rest], IsDigit, Acc, Consumed) when Acc =/= [] ->
    case IsDigit(Digit) of
        true -> digits(Rest, IsDigit, [Digit | Acc], Consumed + 2);
        false -> {lists:reverse(Acc), Consumed, [$_, Digit | Rest]}
    end;
digits([Digit | Rest] = Input, IsDigit, Acc, Consumed) ->
    case IsDigit(Digit) of
        true -> digits(Rest, IsDigit, [Digit | Acc], Consumed + 1);
        false -> {lists:reverse(Acc), Consumed, Input}
    end;
digits([], _, Acc, Consumed) ->
    {lists:reverse(Acc), Consumed, []}.

is_digit(Char) -> digit_value(Char) < 10.

is_hex(Char) -> digit_value(Char) < 16.

digit_value(Char) when Char >= $0, Char =< $9 -> Char - $0;
digit_value(Char) when Char >= $a, Char =< $f -> Char - $a + 10;
digit_value(Char) when Char >= $A, Char =< $F -> Char - $A + 10;
digit_value(_) -> 99.

exponent([Marker, Sign, Digit | Rest]) when (Marker =:= $e orelse Marker =:= $E),
                                            (Sign =:= $+ orelse Sign =:= $-),
                                            Digit >= $0, Digit =< $9 ->
    {Digits, Consumed, Rest1} = digits([Digit | Rest], fun is_digit/1),
    {[Marker, Sign | Digits], Consumed + 2, Rest1};
exponent([Marker, Digit | Rest]) when (Marker =:= $e orelse Marker =:= $E),
                                      Digit >= $0, Digit =< $9 ->
    {Digits, Consumed, Rest1} = digits([Digit | Rest], fun is_digit/1),
    {[Marker | Digits], Consumed + 1, Rest1};
exponent(Rest) ->
    {"", 0, Rest}.

%%
%% Strings and chars. Content excludes the quote, backslash, LF, and CR.
%%

%% A string between double quotes on its line, which begins at StartColumn:
%% its parts, the rest and the column after its closing quote. Chars is
%% the text run being read and Parts the parts before it, both reversed.
string_body([], Line, _Column, StartColumn, _Chars, _Parts, _Lexing) ->
    error_at(Line, StartColumn, 'unclosed-delimiter', "the string literal never closes");
string_body([$" | Rest], _Line, Column, _StartColumn, Chars, Parts, _Lexing) ->
    {lists:reverse(with_text(Chars, Parts)), Rest, Column + 1};
string_body([Char | _], Line, Column, _StartColumn, _Chars, _Parts, _Lexing)
  when Char =:= $\n; Char =:= $\r ->
    error_at(Line, Column, 'line-break-in-literal', "a line break in a string literal",
             "use `\\n`");
string_body([$\\, ${ | Rest], Line, Column, StartColumn, Chars, Parts, Lexing) ->
    {Hole, Rest1, EndColumn} = hole(Rest, Line, Column, Lexing),
    string_body(Rest1, Line, EndColumn, StartColumn, [], [Hole | with_text(Chars, Parts)],
                Lexing);
string_body([$\\ | Rest], Line, Column, StartColumn, Chars, Parts, Lexing) ->
    {Char, Rest1, Length} = escape(Rest, Line, Column),
    string_body(Rest1, Line, Column + 1 + Length, StartColumn, [Char | Chars], Parts, Lexing);
string_body([Char | Rest], Line, Column, StartColumn, Chars, Parts, Lexing) ->
    string_body(Rest, Line, Column + 1, StartColumn, [Char | Chars], Parts, Lexing).

%% The parts read so far with the text run Chars, where it is not empty.
with_text([], Parts) -> Parts;
with_text(Chars, Parts) -> [unicode:characters_to_binary(lists:reverse(Chars)) | Parts].

%% Report §2.5: a string between double quotes is a `string` token where it
%% holds no hole, and an `interpolation` where it holds one.
quoted(Position, []) -> {string, Position, <<>>};
quoted(Position, [Text]) when is_binary(Text) -> {string, Position, Text};
quoted(Position, Parts) -> {interpolation, Position, Parts}.

%% Report §2.5: a hole after its `\{`, which stands at Column, `{ typename
%% "." } ident { "." ident }` and `}`, its names as the tokens they are
%% outside a string, each at its own column; the rest, and the column after
%% the `}`. Anything else is refused at the `\{`, but a reserved word where
%% a name stands, which the parser refuses at the word as it refuses it
%% outside a string (report §11.5).
hole(Input, Line, Column, Lexing) ->
    Start = Column + 2,
    {Tokens, Rest, EndColumn} = hole_names(Input, Line, Start, {Line, Start}, [], Column, Lexing),
    {{hole, {Line, Column, {Line, EndColumn}, {Line, Column}}, Tokens}, Rest, EndColumn}.

%% The qualifier's type names, each followed by `.`, and then the name.
hole_names(Input, Line, Column, PreviousEnd, Acc, HoleColumn, Lexing) ->
    case hole_word(Input, Line, Column, PreviousEnd, Lexing) of
        {{typename, _, _} = Token, [$. | Rest], EndColumn} ->
            Dot = {'.', {Line, EndColumn, {Line, EndColumn + 1}, {Line, EndColumn}}},
            hole_names(Rest, Line, EndColumn + 1, {Line, EndColumn + 1}, [Dot, Token | Acc],
                       HoleColumn, Lexing);
        {Token, Rest, EndColumn} ->
            is_hole_name(Token) orelse malformed_hole(Line, HoleColumn),
            hole_fields(Rest, Line, EndColumn, [Token | Acc], HoleColumn, Lexing);
        none ->
            malformed_hole(Line, HoleColumn)
    end.

%% The fields selected after the name, each `.` and a name, and the `}`.
hole_fields([$} | Rest], _Line, Column, Acc, _HoleColumn, _Lexing) ->
    {lists:reverse(Acc), Rest, Column + 1};
hole_fields([$. | Rest], Line, Column, Acc, HoleColumn, Lexing) ->
    Dot = {'.', {Line, Column, {Line, Column + 1}, {Line, Column}}},
    case hole_word(Rest, Line, Column + 1, {Line, Column + 1}, Lexing) of
        {Token, Rest1, EndColumn} ->
            is_hole_name(Token) orelse malformed_hole(Line, HoleColumn),
            hole_fields(Rest1, Line, EndColumn, [Token, Dot | Acc], HoleColumn, Lexing);
        none ->
            malformed_hole(Line, HoleColumn)
    end;
hole_fields(_, Line, _Column, _Acc, HoleColumn, _Lexing) ->
    malformed_hole(Line, HoleColumn).

%% Report §2.4, §2.5: a word that stands as a hole's name or field: a name,
%% or a reserved word, `true` and `false` among them, for the parser to
%% refuse; a type name and `_` are none.
is_hole_name({ident, _, _}) -> true;
is_hole_name({bool, _, _}) -> true;
is_hole_name({Word, _}) -> lists:member(Word, ?RESERVED);
is_hole_name(_) -> false.

%% A word in a hole as the token it is outside one, with the rest and the
%% column after it; none where no word begins.
hole_word([Char | _] = Input, Line, Column, PreviousEnd, Lexing)
  when Char >= $a, Char =< $z; Char =:= $_; Char >= $A, Char =< $Z ->
    {Name, Rest} = word(Input, Line, Column),
    EndColumn = Column + length(Name),
    Position = {Line, Column, {Line, EndColumn}, PreviousEnd},
    Token = case Char >= $A andalso Char =< $Z of
                true -> {typename, Position, name(Name, Lexing)};
                false -> word_token(Name, Position, Lexing)
            end,
    {Token, Rest, EndColumn};
hole_word(_, _, _, _, _) ->
    none.

%% Report §2.5, §11.5: a hole that holds anything else, or does not close;
%% the help names the binding that holds any other value, and the raw
%% string, where `\{` is text.
-spec malformed_hole(pos_integer(), pos_integer()) -> no_return().
malformed_hole(Line, Column) ->
    error_at(Line, Column, 'malformed-hole',
             "`\\{` needs a name, or a field of one, followed by `}`",
             "bind any other value first, `let ... = ...`; a raw string, between backticks,"
             " takes `\\{` as written").

%% Report §2.5: everything up to the next backtick, a line break being a
%% line feed and a carriage return before it dropped.
raw_body([], _Line, _Column, StartLine, StartColumn, _Acc) ->
    unfinished_at(StartLine, StartColumn, 'unclosed-delimiter', "the raw string never closes");
raw_body([$` | Rest], Line, Column, _StartLine, _StartColumn, Acc) ->
    {lists:reverse(Acc), Rest, Line, Column + 1};
raw_body([$\r, $\n | Rest], Line, _Column, StartLine, StartColumn, Acc) ->
    raw_body(Rest, Line + 1, 1, StartLine, StartColumn, [$\n | Acc]);
raw_body([$\n | Rest], Line, _Column, StartLine, StartColumn, Acc) ->
    raw_body(Rest, Line + 1, 1, StartLine, StartColumn, [$\n | Acc]);
raw_body([Char | Rest], Line, Column, StartLine, StartColumn, Acc) ->
    raw_body(Rest, Line, Column + 1, StartLine, StartColumn, [Char | Acc]).

char_body([$\\ | Rest], Line, Column) ->
    {Char, Rest1, Length} = escape(Rest, Line, Column + 1),
    closed_char(Char, Rest1, Line, Column, Column + 2 + Length);
char_body([$' | _], Line, Column) ->
    error_at(Line, Column, 'empty-character', "empty character literal");
char_body([Char | _], Line, Column) when Char =:= $\n; Char =:= $\r ->
    error_at(Line, Column, 'line-break-in-literal', "a line break in a character literal",
             "use `'\\n'`");
char_body([Char | Rest], Line, Column) ->
    closed_char(Char, Rest, Line, Column, Column + 2);
char_body([], Line, Column) ->
    error_at(Line, Column, 'unclosed-delimiter', "the character literal never closes").

closed_char(Char, [$' | Rest], _Line, _StartColumn, QuoteColumn) ->
    {Char, Rest, QuoteColumn + 1};
closed_char(_Char, Rest, Line, StartColumn, _QuoteColumn) ->
    case is_closed_on_line(Rest) of
        true -> error_at(Line, StartColumn, 'multi-character-literal',
                         "a character literal holds one code point",
                         "a string is written between double quotes");
        false -> error_at(Line, StartColumn, 'unclosed-delimiter',
                          "the character literal never closes")
    end.

%% Whether a quote closes a char literal later on its line, past more than
%% one code point.
is_closed_on_line([$' | _]) -> true;
is_closed_on_line([$\\, Char | Rest]) when Char =/= $\n, Char =/= $\r -> is_closed_on_line(Rest);
is_closed_on_line([Char | _]) when Char =:= $\n; Char =:= $\r -> false;
is_closed_on_line([_ | Rest]) -> is_closed_on_line(Rest);
is_closed_on_line([]) -> false.

%% After the backslash: the code point, the rest, and the characters the
%% escape took after the backslash.
escape([$' | Rest], _Line, _Column) -> {$', Rest, 1};
escape([$" | Rest], _Line, _Column) -> {$", Rest, 1};
escape([$\\ | Rest], _Line, _Column) -> {$\\, Rest, 1};
escape([$n | Rest], _Line, _Column) -> {$\n, Rest, 1};
escape([$r | Rest], _Line, _Column) -> {$\r, Rest, 1};
escape([$t | Rest], _Line, _Column) -> {$\t, Rest, 1};
escape([$u, ${ | Rest], Line, Column) ->
    {Hex, Rest1} = lists:splitwith(fun is_hex/1, Rest),
    case {Hex, Rest1} of
        {[], _} -> error_at(Line, Column, 'malformed-unicode-escape',
                            "`\\u{` needs one to six hexadecimal digits");
        {_, [$} | Rest2]} when length(Hex) =< 6 ->
            CodePoint = list_to_integer(Hex, 16),
            case CodePoint =< 16#10FFFF
                andalso not (CodePoint >= 16#D800 andalso CodePoint =< 16#DFFF) of
                true -> {CodePoint, Rest2, 3 + length(Hex)};
                false ->
                    error_at(Line, Column, 'non-scalar-escape',
                             "`\\u{" ++ Hex ++ "}` is not a Unicode scalar value")
            end;
        _ -> error_at(Line, Column, 'malformed-unicode-escape',
                      "`\\u{` needs one to six hexadecimal digits followed by `}`")
    end;
escape([Char | _], Line, Column) when Char =:= $\n; Char =:= $\r ->
    error_at(Line, Column, 'line-break-in-literal', "a line break cannot follow `\\`", "use `\\n`");
escape([Char | _], Line, Column) ->
    %% report §2.5: the help lists the escapes, and the one that writes any
    %% code point, and names the raw string, which takes a backslash as written
    error_at(Line, Column, 'unknown-escape', io_lib:format("unknown escape `\\~ts`", [[Char]]),
             "the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t` and `\\u{...}`, which"
             " writes any code point, a bell as `\\u{7}`; a raw string, between backticks,"
             " takes a backslash as written");
escape([], Line, Column) ->
    error_at(Line, Column, 'unclosed-delimiter', "the input ends inside an escape").

%%
%% Words: identifiers, type names, reserved words, bool literals, wildcard.
%%

%% Report §2.3: a word is at most 255 characters long.
word(Input, Line, Column) ->
    {Name, Rest} = lists:splitwith(fun is_word_char/1, Input),
    case length(Name) =< 255 of
        true -> {Name, Rest};
        false -> error_at(Line, Column, 'name-too-long', "a name is at most 255 characters long")
    end.

is_word_char(Char) -> (Char >= $a andalso Char =< $z) orelse (Char >= $A andalso Char =< $Z)
                      orelse (Char >= $0 andalso Char =< $9) orelse Char =:= $_.

word_token("_", Position, _) -> {'_', Position};
word_token("true", Position, _) -> {bool, Position, true};
word_token("false", Position, _) -> {bool, Position, false};
word_token(Name, Position, Lexing) ->
    Atom = name(Name, Lexing),
    case lists:member(Atom, ?RESERVED) of
        true -> {Atom, Position};
        false -> {ident, Position, Atom}
    end.

%% A name as the atom a token carries; under `no_new_names`, one the host
%% has not met is the stand-in, and no atom is made.
name(Name, #lexing{no_new_names = true}) ->
    try list_to_existing_atom(Name) catch error:badarg -> '$unmet' end;
name(Name, #lexing{no_new_names = false}) ->
    list_to_atom(Name).

%%
%% Symbols
%%

symbol_at(_Input, []) ->
    none;
symbol_at(Input, [Text | Texts]) ->
    case lists:prefix(Text, Input) of
        true -> {list_to_atom(Text), lists:nthtail(length(Text), Input), length(Text)};
        false -> symbol_at(Input, Texts)
    end.

%% A token is {Symbol, Position} or {Symbol, Position, Value}, a shape
%% that is the lexer's own, its symbol its kind or the reserved word or
%% the symbol it is.
-spec symbol(token()) -> atom().
symbol(Token) -> element(1, Token).

-spec position(token()) -> position().
position(Token) -> element(2, Token).

%%
%% Errors
%%

%% Report §11.5: each refusal with its error code, one of Appendix I's.
-spec error_at(pos_integer(), pos_integer(), ern_error_code:code(), io_lib:chars()) ->
          no_return().
error_at(Line, Column, ErrorCode, Message) ->
    error_at(Line, Column, ErrorCode, Message, undefined).

-spec error_at(pos_integer(), pos_integer(), ern_error_code:code(), io_lib:chars(),
               string() | undefined) -> no_return().
error_at(Line, Column, ErrorCode, Message, Help) ->
    Diagnostic = diagnostic(Line, Column, ErrorCode, lists:flatten(Message), false),
    throw({lex_error, Diagnostic#diagnostic{help = Help}}).

%% Report §11.2, §2.5: a raw string and a block comment may span lines, so
%% more input can finish one, and the diagnostic says so; a string or a
%% char literal may not, and an unfinished one is an error whatever follows.
-spec unfinished_at(pos_integer(), pos_integer(), ern_error_code:code(), string()) ->
          no_return().
unfinished_at(Line, Column, ErrorCode, Message) ->
    throw({lex_error, diagnostic(Line, Column, ErrorCode, Message, true)}).

%% A diagnostic at the character at Line and Column.
diagnostic(Line, Column, ErrorCode, Message, Incomplete) ->
    #diagnostic{span = {Line, Column, {Line, Column + 1}}, code = ErrorCode, message = Message,
                incomplete = Incomplete}.
