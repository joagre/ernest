%% ern_diagnostic renders report §11.5's error format.
-module(ern_diagnostic_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

-define(SRC, "fn g() : Int =\n    f(\"x\")\nfn f(n : Int) : Int = n\n").

%% report §11.5: the source shows a control character as its picture, one
%% column, so the caret stays under it. A regression test: the line was
%% quoted as it was, and the diagnostic wrote the character to the terminal
control_picture_test() ->
    Diagnostic = #diagnostic{span = {1, 7, {1, 8}}, code = 'control-character',
                             message = "control character U+001B"},
    ?assertEqual("main.ern:1:7: [control-character] control character U+001B\n"
                 "1 | /// a \x{241B}[2J\n"
                 "  |       ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern", "/// a \e[2J\n", Diagnostic))).

%% report §11.5, §2.1: the source shows a bidirectional control and a line
%% or a paragraph separator as U+FFFD, one column, so the caret stays
%% under it and none reorders or breaks the line on the terminal
bidirectional_shown_test() ->
    Diagnostic = #diagnostic{span = {1, 11, {1, 12}}, code = 'control-character',
                             message = "bidirectional control U+202E"},
    ?assertEqual("main.ern:1:11: [control-character] bidirectional control U+202E\n"
                 "1 | let s = \"a\x{FFFD}b\x{FFFD}c\"\n"
                 "  |           ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern",
                                                     [<<"let s = \"a">>, 16#202E, "b", 16#2028,
                                                      "c\""],
                                                     Diagnostic))),
    Separator = #diagnostic{span = {2, 4, {2, 5}}, code = 'control-character',
                            message = "line separator U+2028"},
    ?assertEqual("main.ern:2:4: [control-character] line separator U+2028\n"
                 "1 | // \x{FFFD}\n"
                 "2 | // \x{FFFD} \x{FFFD}\n"
                 "  |    ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern",
                                                     ["// ", 16#2029, "\n// ", 16#2028, " ",
                                                      16#061C, "\n"],
                                                     Separator))).

%% report §11.5: the source shows a byte that begins no UTF-8 character
%% as U+FFFD, one column. A regression test: the release review found
%% `ern build` of such a source ending as a failure of ern itself
not_utf8_test() ->
    Diagnostic = #diagnostic{span = {2, 5, {2, 6}}, code = 'invalid-utf8',
                             message = "input is not valid UTF-8"},
    ?assertEqual("main.ern:2:5: [invalid-utf8] input is not valid UTF-8\n"
                 "1 | é\n"
                 "2 | a = \x{FFFD}\x{FFFD}\n"
                 "  |     ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern",
                                                     <<"\xC3\xA9\na = ", 16#FF, 16#C3>>,
                                                     Diagnostic))),
    %% a leading byte-order mark is not shown, so the caret stands at the
    %% lexer's column: a regression test, the excerpt kept it as a column
    AfterMark = #diagnostic{span = {1, 3, {1, 4}}, code = 'invalid-utf8',
                            message = "input is not valid UTF-8"},
    ?assertEqual("main.ern:1:3: [invalid-utf8] input is not valid UTF-8\n"
                 "1 | ab\x{FFFD}\n"
                 "  |   ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern",
                                                     <<16#EF, 16#BB, 16#BF, "ab", 16#FF>>,
                                                     AfterMark))).

%% report §11.5: a carriage return that ends a line with its line feed is
%% not shown, and one anywhere else is a column, shown as its picture, so
%% the caret after it stands under what the lexer counted. A regression
%% test: every carriage return was dropped, and the caret stood one column
%% early
carriage_return_test() ->
    Source = "a\r\nx\r y\r\n",
    {ok, [_, _, {ident, Position, y} | _]} = ern_lexer:tokenize(Source, []),
    Diagnostic = #diagnostic{span = ern_diagnostic:span(Position), code = 'unknown-name',
                             message = "unknown name y"},
    ?assertEqual("main.ern:2:4: [unknown-name] unknown name y\n"
                 "1 | a\n"
                 "2 | x\x{240D} y\n"
                 "  |    ^\n",
                 lists:flatten(ern_diagnostic:format("main.ern", Source, Diagnostic))).

%% report §11.5: the first line is file:line:column: [code] message
short_test() ->
    Diagnostic = #diagnostic{span = {2, 7, {2, 10}}, code = 'type-mismatch',
                             message = "expected Int, found String"},
    ?assertEqual("main.ern:2:7: [type-mismatch] expected Int, found String",
                 ern_diagnostic:short("main.ern", Diagnostic)).

%% report §11.5: the source with a gutter, the line before, the span
%% underlined with ^, a label's span with - and its text, and the help line
format_test() ->
    Diagnostic = #diagnostic{span = {2, 7, {2, 10}}, code = 'type-mismatch',
                             message = "expected Int, found String",
                             labels = [{{1, 11, {1, 14}}, "result type Int declared here"}],
                             help = "give f an Int"},
    ?assertEqual("main.ern:2:7: [type-mismatch] expected Int, found String\n"
                 "1 | fn g() : Int =\n"
                 "  |           --- result type Int declared here\n"
                 "2 |     f(\"x\")\n"
                 "  |       ^^^\n"
                 "  | = help: give f an Int\n",
                 ern_diagnostic:format("main.ern", ?SRC, Diagnostic)).

%% report §11.5: a line `...` stands for the lines an excerpt passes over.
%% A regression test: the gutter went from line 1 to line 4 unmarked
format_gap_test() ->
    Diagnostic = #diagnostic{span = {4, 5, {4, 8}}, code = 'type-mismatch',
                             message = "expected Int, found String",
                             labels = [{{1, 10, {1, 13}}, "declared Int here"}]},
    ?assertEqual("main.ern:4:5: [type-mismatch] expected Int, found String\n"
                 "1 | fn f() : Int = {\n"
                 "  |          --- declared Int here\n"
                 "...\n"
                 "4 |     \"x\"\n"
                 "  |     ^^^\n",
                 lists:flatten(ern_diagnostic:format("main.ern",
                                                     "fn f() : Int = {\n    let a = 1;\n"
                                                     "    let b = 2;\n    \"x\"\n}\n",
                                                     Diagnostic))).

%% report §11.5: without labels or help, only the primary span; the gutter
%% widens with the line number; a span past the line's end underlines to
%% the end; a span with no width is one caret
format_plain_test() ->
    Lines = lists:duplicate(11, "x = 1\n"),
    Diagnostic = #diagnostic{span = {11, 5, {12, 1}}, code = 'unknown-name', message = "m"},
    ?assertEqual("f:11:5: [unknown-name] m\n"
                 "10 | x = 1\n"
                 "11 | x = 1\n"
                 "   |     ^\n",
                 ern_diagnostic:format("f", Lines, Diagnostic)),
    ?assertEqual("f:1:3: [unknown-name] m\n"
                 "1 | x = 1\n"
                 "  |   ^\n",
                 ern_diagnostic:format("f", "x = 1\n",
                                       #diagnostic{span = {1, 3, {1, 3}}, code = 'unknown-name',
                                                   message = "m"})).

%% report §11.5: an empty source line shown in the gutter ends at its bar,
%% with no space after it. A regression test: the line ended in a space,
%% which an editor strips from a document that shows the diagnostic
format_empty_line_test() ->
    Diagnostic = #diagnostic{span = {3, 1, {3, 2}}, code = 'unknown-name', message = "m"},
    ?assertEqual("f:3:1: [unknown-name] m\n"
                 "2 |\n"
                 "3 | x\n"
                 "  | ^\n",
                 lists:flatten(ern_diagnostic:format("f", "a\n\nx\n", Diagnostic))).

%% report §11.5: a shown source line's trailing blanks are trimmed, so a
%% line of blanks ends at its bar and no line ends in a space. A
%% regression test: a line of blanks, and a line ending in a blank or a
%% tab, ended in spaces
format_trailing_blanks_test() ->
    Diagnostic = #diagnostic{span = {3, 1, {3, 2}}, code = 'unknown-name', message = "m"},
    ?assertEqual("f:3:1: [unknown-name] m\n"
                 "2 |\n"
                 "3 | x = 1\n"
                 "  | ^\n",
                 lists:flatten(ern_diagnostic:format("f", "a\n  \t \nx = 1 \t\n",
                                                     Diagnostic))).

%% report §11.5: a token position becomes its span
span_test() ->
    ?assertEqual({1, 2, {1, 5}}, ern_diagnostic:span({1, 2, {1, 5}, {1, 1}})),
    ?assertEqual({1, 2, {1, 5}}, ern_diagnostic:span({1, 2, {1, 5}})).

%% report §11.5: the help that writes a `use` names the module and no name
%% under it, and at the prompt it takes the `:load` first, after what the
%% help says before the `use`, that there is no `import`. Written with the
%% fix
use_help_test() ->
    Use = "write `use Shop.Order`, and `Order` then names it",
    ?assertEqual(Use, ern_diagnostic:use_help(['Shop', 'Order'])),
    Import = #diagnostic{help = "there is no `import`: " ++ Use,
                         written_use = ['Shop', 'Order']},
    ?assertEqual("there is no `import`: :load Shop.Order, then " ++ Use,
                 (ern_diagnostic:load_first(Import))#diagnostic.help),
    ?assertEqual(":load Shop.Order, then " ++ Use,
                 (ern_diagnostic:load_first(Import#diagnostic{help = Use}))#diagnostic.help).
