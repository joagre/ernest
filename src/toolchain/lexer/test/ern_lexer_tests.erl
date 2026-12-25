%% The lexer: each token of report §2, its spellings and the errors it
%% refuses a text with, each at its line and column.
-module(ern_lexer_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Token list without positions and without the trailing eof.
tokens(Text) ->
    {ok, Tokens} = ern_lexer:tokenize(Text),
    [without_position(Token) || Token <- Tokens, element(1, Token) =/= eof].

without_position({Kind, _Position, DocLines}) when Kind =:= doc; Kind =:= module_doc ->
    {Kind, ern_lexer:doc_text(DocLines)};
without_position({Kind, _Position, Value}) -> {Kind, Value};
without_position({Symbol, _Position}) -> Symbol.

%% Where the lexer refuses a text, and what it says.
refusal(Text) ->
    {error, #diagnostic{span = {Line, Column, _}, message = Message}} = ern_lexer:tokenize(Text),
    {Line, Column, Message}.

%% report §2.1: a control character but tab, line feed and carriage return
%% is an error wherever it stands, a doc block and a comment among them. A
%% regression test: a doc block carried one to every terminal that showed
%% it, and a string and a comment were taken as they were. Report §11.5:
%% the help line writes its escape
control_character_test() ->
    Refused = "control character U+001B",
    ?assertEqual({1, 7, Refused}, refusal("/// a \e[2J doc\nlet x = 1\n")),
    ?assertEqual({2, 6, Refused}, refusal("\n// a \e comment\n")),
    ?assertEqual({1, 11, Refused}, refusal("let s = \"a\eb\"")),
    ?assertMatch({error, #diagnostic{help = "a string or a character literal writes it `\\u{1B}`"}},
                 ern_lexer:tokenize("let s = \"a\eb\"")),
    ?assertEqual({1, 10, "control character U+009B"}, refusal("let s = \"\x{9B}\"")),
    ?assertMatch([_ | _], tokens("let s = \"tab\there\"\r\n")).

%% report §2.1, §11.5: each of the fourteen characters §2.1 refuses beside
%% the control characters is refused at its column in every place the test
%% puts it, the six kinds of text and the space between two tokens, and
%% the help names its escape; the first of two refused characters is the
%% one reported, and U+200D and U+00E9 are lexed as text
bidirectional_refused_test() ->
    Fourteen = [16#061C, 16#200E, 16#200F, 16#202A, 16#202B, 16#202C, 16#202D, 16#202E,
                16#2066, 16#2067, 16#2068, 16#2069, 16#2028, 16#2029],
    Places = [{"// a ", " comment\n", 6}, {"/* a ", " */\n", 6}, {"/// a ", " doc\n", 7},
              {"let s = \"a", "b\"\n", 11}, {"let c = '", "'\n", 10},
              {"let r = `a", "b`\n", 11}, {"let x =", "1\n", 8}],
    lists:foreach(fun(Char) ->
                      Kind = case Char of
                                 16#2028 -> "line separator";
                                 16#2029 -> "paragraph separator";
                                 _ -> "bidirectional control"
                             end,
                      Message = lists:flatten(io_lib:format("~ts U+~4.16.0B", [Kind, Char])),
                      [?assertEqual({Char, {2, Column, Message}},
                                    {Char, refusal(["\n", Before, Char, After])})
                       || {Before, After, Column} <- Places]
                  end, Fourteen),
    Refused = fun(Text) ->
                  {error, #diagnostic{span = {Line, Column, _}, message = Message, help = Help}} =
                      ern_lexer:tokenize(Text),
                  {Line, Column, Message, Help}
              end,
    ?assertEqual({1, 11, "bidirectional control U+202E",
                  "a string or a character literal writes it `\\u{202E}`"},
                 Refused([<<"let s = \"a">>, 16#202E, <<"b\"">>])),
    ?assertEqual({1, 6, "line separator U+2028",
                  "a string or a character literal writes it `\\u{2028}`"},
                 Refused(["// a ", 16#2028, " comment"])),
    ?assertEqual({1, 10, "paragraph separator U+2029",
                  "a string or a character literal writes it `\\u{2029}`"},
                 Refused(["let c = '", 16#2029, "'"])),
    ?assertEqual({1, 8, "bidirectional control U+061C",
                  "a string or a character literal writes it `\\u{61C}`"},
                 Refused(["let x =", 16#061C, "1"])),
    %% the first of a control character and one of these is refused
    ?assertEqual({1, 4, "control character U+001B"}, refusal(["// \e ", 16#202E])),
    ?assertEqual({1, 4, "bidirectional control U+202E"}, refusal(["// ", 16#202E, " \e"])),
    ?assertMatch([{string, <<"a", 16#200D/utf8, 16#E9/utf8, "b">>}],
                 tokens(["// ", 16#200D, 16#E9, "\n\"a", 16#200D, 16#E9, "b\""])),
    ?assertMatch([{string, <<"a", 16#202E/utf8, "b">>}], tokens("\"a\\u{202E}b\"")).

%% report §2.4: the seventeen reserved words, `type`, `export`, `abstract`
%% and `foreign` among them, `true` and `false` tokens of their own
reserved_words_test() ->
    ?assertEqual([match, 'when', 'receive', 'after', 'or', as, 'if', then, 'else', fn, 'let',
                  type, export, abstract, foreign, {bool, true}, {bool, false}],
                 tokens("match when receive after or as if then else fn let type export"
                        " abstract foreign true false")).

%% report §2.4: the five words read by position, and `compare`, `negate`
%% and `show`, are identifiers, which the parser reads as Appendix A's
%% words where they stand
words_read_by_position_test() ->
    ?assertEqual([{ident, alias}, {ident, use}, {ident, derives}, {ident, needs},
                  {ident, receiving}, {ident, compare}, {ident, negate}, {ident, show}],
                 tokens("alias use derives needs receiving compare negate show")).

%% report §2.4, §2.5
literals_true_false_test() ->
    ?assertEqual([{bool, true}, {bool, false}], tokens("true false")).

%% report §2.3
identifiers_test() ->
    ?assertEqual([{ident, x}, {ident, foo_bar1}, {ident, '_x'}, '_', {ident, tryIt}],
                 tokens("x foo_bar1 _x _ tryIt")).

%% report §2.3
typenames_test() ->
    ?assertEqual([{typename, 'Int'}, {typename, 'Http_server'}, {typename, 'T1'}],
                 tokens("Int Http_server T1")).

%% report §2.3: a name is at most 255 characters long, and a longer one is
%% refused where it begins. A regression test: the lexer raised system_limit
%% from list_to_atom before
name_length_test() ->
    Long = lists:duplicate(255, $a),
    ?assertEqual([{ident, list_to_atom(Long)}], tokens(Long)),
    ?assertEqual({1, 3, "a name is at most 255 characters long"}, refusal("x " ++ Long ++ "a")),
    ?assertEqual({1, 1, "a name is at most 255 characters long"},
                 refusal(lists:duplicate(256, $A))).

%% report §2.3
qualified_name_test() ->
    ?assertEqual([{typename, 'Net'}, '.', {typename, 'Http'}, '.', {ident, parse}],
                 tokens("Net.Http.parse")),
    ?assertEqual([{typename, 'Int'}, '.', '+'], tokens("Int.+")).

%% report §2.5
integers_test() ->
    ?assertEqual([{int, 0}, {int, 42}, {int, 123456789012345678901234567890}],
                 tokens("0 42 123456789012345678901234567890")).

%% report §2.5: a float has a point or an exponent, `1e10` among them;
%% `1e` is still an integer an `e` follows
exponent_floats_test() ->
    ?assertEqual([{float, 1.0e10}, {float, 100.0}, {float, 2.0e-3}], tokens("1e10 1E+2 2e-3")),
    ?assertEqual({1, 2, "`e` cannot follow a number directly"}, refusal("1e")).

%% report §4.8: `!` is a symbol of its own, and `!=` stays one token
not_symbol_test() ->
    ?assertEqual(['!', {ident, ok}], tokens("!ok")),
    ?assertEqual([{ident, a}, '!=', {ident, b}], tokens("a != b")),
    ?assertEqual(['!', '(', {ident, a}, ')'], tokens("!(a)")).

%% report §2.5: hexadecimal, octal, and binary integers, the prefix lowercase
based_integers_test() ->
    ?assertEqual([{int, 16#10FFFF}, {int, 255}, {int, 8#644}, {int, 10}, {int, 0}],
                 tokens("0x10FFFF 0xfF 0o644 0b1010 0x0")),
    ?assertEqual({1, 5, "`2` is not a binary digit"}, refusal("0b102")),
    ?assertEqual({1, 1, "`0x` needs a hexadecimal digit"}, refusal("0x")),
    %% the article goes with the base: a regression test, which wrote "a octal"
    ?assertEqual({1, 1, "`0o` needs an octal digit"}, refusal("0o")),
    ?assertEqual({1, 4, "`8` is not an octal digit"}, refusal("0o78")),
    ?assertEqual({1, 1, "a base prefix is lowercase: `0x`"}, refusal("0XFF")).

%% report §2.5: nothing word-like directly after a number
number_then_word_test() ->
    ?assertEqual({1, 3, "`p` cannot follow a number directly"}, refusal("12px")),
    ?assertEqual({1, 4, "`x` cannot follow a number directly"}, refusal("1.5x")).

%% report §2.5: an `_` between two digits groups them; anywhere else in a
%% number it is an error
digit_separators_test() ->
    ?assertEqual([{int, 1000000}, {int, 16#FFFFFFFF}, {int, 2#10101010}, {int, 8#7_55},
                  {float, 3.141592}, {float, 1.0e10}],
                 tokens("1_000_000 0xFFFF_FFFF 0b1010_1010 0o7_55 3.141_592 1.0e1_0")),
    ?assertEqual({1, 2, "`_` must stand between two digits"}, refusal("1_")),
    ?assertEqual({1, 2, "`_` must stand between two digits"}, refusal("1__0")),
    ?assertEqual({1, 3, "`_` must stand between two digits"}, refusal("0x_FF")),
    ?assertEqual({1, 4, "`_` must stand between two digits"}, refusal("1.5_")),
    ?assertEqual([{int, 1000}, '..', {int, 2000}], tokens("1_000..2_000")).

%% report §2.5
floats_test() ->
    ?assertEqual([{float, 1.0}, {float, 3.25}, {float, 1.0e-9}, {float, 2.5e3},
                  {float, 1.0e9}],
                 tokens("1.0 3.25 1.0e-9 2.5E+3 1.0e9")).

%% report §2.5: a float literal beyond the largest finite Float is an error
%% at the literal, not a crash; one below the smallest is 0.0. A regression
%% test, written after the fix; it covers the lexer alone, not how `ern build` or
%% the shell shows the diagnostic.
float_literal_out_of_range_test() ->
    ?assertEqual({1, 5, "the float literal is beyond the largest finite Float"},
                 refusal("x = 1.0e400")),
    ?assertEqual({1, 1, "the float literal is beyond the largest finite Float"},
                 refusal("1.7976931348623159e308")),
    ?assertEqual([{float, 1.7976931348623157e308}], tokens("1.7976931348623157e308")),
    ?assertEqual([{float, 0.0}], tokens("1.0e-400")).

%% report §2.5, §2.6
int_then_dots_test() ->
    ?assertEqual([{int, 1}, '..', {int, 2}], tokens("1..2")),
    ?assertEqual([{int, 1}, '.', {ident, x}], tokens("1.x")).

%% report §2.5
negative_is_prefix_operator_test() ->
    ?assertEqual(['-', {int, 1}], tokens("-1")).

%% report §2.5
chars_test() ->
    ?assertEqual([{char, $a}, {char, $\n}, {char, $'}, {char, $\\}, {char, 16#1F600},
                  {char, $"}],
                 tokens("'a' '\\n' '\\'' '\\\\' '\\u{1F600}' '\"'")).

%% report §2.5
strings_test() ->
    ?assertEqual([{string, <<"hello, world">>}], tokens("\"hello, world\"")),
    ?assertEqual([{string, <<"a\nb\r\tc\"'\\">>}], tokens("\"a\\nb\\r\\tc\\\"'\\\\\"")),
    ?assertEqual([{string, <<"é"/utf8>>}], tokens("\"\\u{e9}\"")),
    ?assertEqual([{string, <<"ö"/utf8>>}], tokens(<<"\"ö\""/utf8>>)),
    ?assertEqual([{string, <<>>}], tokens("\"\"")).

%% report §2.6
symbols_max_munch_test() ->
    ?assertEqual(['#(', '<<', '>>', '<-', '->', '==', '!=', '<=', '>=', '&&', '||',
                  '|>', '<>', '::', '..'],
                 tokens("#( << >> <- -> == != <= >= && || |> <> :: ..")),
    ?assertEqual(['(', ')', '{', '}', '[', ']', ',', ';', ':', '=', '|', '.',
                  '+', '-', '*', '/', '%', '<', '>'],
                 tokens("( ) { } [ ] , ; : = | . + - * / % < >")),
    ?assertEqual([{ident, x}, '<-', {ident, y}], tokens("x<-y")),
    ?assertEqual([{ident, x}, '<', '-', {ident, y}], tokens("x< -y")),
    ?assertEqual([{ident, a}, '||', {ident, b}], tokens("a||b")),
    ?assertEqual([{ident, a}, '|', {ident, b}], tokens("a|b")).

%% report §2.2
line_comment_test() ->
    ?assertEqual([{ident, a}, {ident, b}], tokens("a // comment\nb")),
    ?assertEqual([{ident, a}], tokens("a // comment at eof")).

%% report §2.2
four_slashes_is_a_comment_test() ->
    %% a doc comment is `///` not followed by a fourth slash, so `////` is
    %% an ordinary comment, and it ends a doc block
    ?assertEqual([{ident, a}], tokens("//// ruler\na")),
    ?assertEqual([{doc, <<"one">>}, {ident, a}], tokens("/// one\n//// ruler\na")),
    ?assertEqual([{doc, <<"">>}, {ident, a}], tokens("///\na")).

%% report §2.2: one space after `///` is dropped, and a tab or a further space kept
doc_line_drops_one_space_test() ->
    ?assertEqual([{doc, <<"one">>}], tokens("/// one")),
    ?assertEqual([{doc, <<"    four">>}], tokens("///     four")),
    ?assertEqual([{doc, <<"\ttab">>}], tokens("///\ttab")),
    ?assertEqual([{doc, <<"x">>}], tokens("///x")),
    ?assertEqual([{doc, <<"a\n  b">>}], tokens("/// a\n///   b")).

%% report §2.2
block_comment_test() ->
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* x */ b")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* x /* nested */ still */ b")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* multi\nline\n*/ b")),
    ?assertEqual({1, 3, "the block comment never closes"}, refusal("a /* x /* y */")).

%% report §2.2, §11.6: with the formatter's `comments` option every
%% ordinary comment is a token, as written, and the other tokens' spans
%% are the same; without it there are none. Regression test.
comment_tokens_test() ->
    Source = <<"a // one\n/* two /* three */ */ b //// four">>,
    {ok, With} = ern_lexer:tokenize(Source, [comments]),
    ?assertEqual([{ident, a}, {comment, <<"// one">>}, {comment, <<"/* two /* three */ */">>},
                  {ident, b}, {comment, <<"//// four">>}, eof],
                 [case Token of {Kind, _, Value} -> {Kind, Value}; {Kind, _} -> Kind end
                  || Token <- With]),
    {ok, Without} = ern_lexer:tokenize(Source),
    ?assertEqual(Without, [Token || Token <- With, element(1, Token) =/= comment]).

%% report §2.2
doc_block_test() ->
    ?assertEqual([{doc, <<"one\ntwo">>}, {ident, a}], tokens("/// one\n/// two\na")),
    ?assertEqual([{doc, <<"x">>}, {ident, a}], tokens("  /// x\r\n  a")),
    ?assertEqual([{doc, <<"no space">>}], tokens("///no space")),
    ?assertEqual([{doc, <<"">>}], tokens("///")).

%% report §2.2: `///` lines with no token between them are one doc block,
%% whatever blank lines and comments stand among them, and a blank line
%% adds nothing to its text; an empty line of it is written `///`
doc_block_across_blank_lines_and_comments_test() ->
    ?assertEqual([{doc, <<"one\ntwo">>}, {ident, a}], tokens("/// one\n\n\n/// two\na")),
    ?assertEqual([{doc, <<"one\ntwo\nthree">>}, {ident, a}],
                 tokens("/// one\n// a note\n/// two\n/* a\nblock */ //// ruler\n/// three\na")),
    ?assertEqual([{doc, <<"one\n\ntwo">>}, {ident, a}], tokens("/// one\n///\n/// two\na")),
    ?assertEqual([{doc, <<"one">>}, {ident, a}, {doc, <<"two">>}, {ident, b}],
                 tokens("/// one\na\n/// two\nb")),
    %% each line with where its `///` stands
    {ok, [{doc, Position, DocLines}, {ident, {6, 1, _, _}, a} | _]} =
        ern_lexer:tokenize("/// one\n\n  // a note\n    /// two\n\na"),
    ?assertEqual({1, 1, {5, 1}, {1, 1}}, Position),
    ?assertEqual([{1, 1, <<"one">>}, {4, 5, <<"two">>}], DocLines).

%% report §2.2, §11.6: with `comments`, the comments among a doc block's
%% lines follow the block's token, in the order they stand, and a comment
%% after the block's last line follows as any other does
comments_among_doc_lines_test() ->
    {ok, Tokens} = ern_lexer:tokenize("/// one\n// a\n\n/* b */\n/// two\n// c\nx", [comments]),
    ?assertEqual([{doc, {1, 1}}, {comment, {2, 1}}, {comment, {4, 1}}, {comment, {6, 1}},
                  {ident, {7, 1}}, {eof, {7, 2}}],
                 [{element(1, Token), {Line, Column}}
                  || Token <- Tokens, {Line, Column, _, _} <- [ern_lexer:position(Token)]]).

%% report §2.2, and CLAUDE.md's *What the user wants of Ernest*: the work
%% of lexing a doc block grows with its lines and the comments among them,
%% and not with their square. The work is the host's count of the
%% reductions of the lexing, for a block of 1,000 lines with a comment
%% after each and for one eight times as long, with the comments kept and
%% without; the bound is a tenth over eight. Written with the fix, and
%% seen to fail without it: the comments gathered after each line were
%% appended to those of every later line
doc_block_comments_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      [?assert(doc_block_reductions(8000, Options)
                               < 8.8 * doc_block_reductions(1000, Options))
                       || Options <- [[], [comments]]]
                  end}.

%% The reductions of lexing a doc block of Count lines, a comment after
%% each, under Options.
doc_block_reductions(Count, Options) ->
    Text = lists:append(lists:duplicate(Count, "/// a line\n// a note\n")) ++ "x",
    {reductions, Before} = erlang:process_info(self(), reductions),
    {ok, [{doc, _, DocLines} | _]} = ern_lexer:tokenize(Text, Options),
    {reductions, After} = erlang:process_info(self(), reductions),
    Count = length(DocLines),
    After - Before.

%% report §2.2: `//!` to end of line is a module's doc comment, and its
%% lines with no token between them form one doc block, read as a `///`
%% block's; a `///` line ends it, as a `//!` line ends a `///` block
module_doc_comment_test() ->
    ?assertEqual([{module_doc, <<"The module.">>}, {ident, use}],
                 tokens("//! The module.\nuse")),
    ?assertEqual([{module_doc, <<"one\n\n  two">>}], tokens("//! one\n//!\n\n// note\n//!   two")),
    ?assertEqual([{module_doc, <<"m">>}, {doc, <<"d">>}, fn], tokens("//! m\n/// d\nfn")),
    ?assertEqual([{doc, <<"d">>}, {module_doc, <<"m">>}], tokens("/// d\n\n//! m")),
    ?assertEqual([{module_doc, <<"x">>}], tokens("//!x")).

%% report §2.2: a `///` after a token on its line is an error, where the
%% `///` stands; one after a block comment alone begins a doc block, and
%% `////` after code is an ordinary comment. A regression test: it began a
%% doc block, which documented what came after it
doc_comment_after_code_test() ->
    Said = "a doc comment `///` stands on a line of its own; a note after code is written `//`",
    ?assertEqual({1, 3, Said}, refusal("a /// note\nb")),
    ?assertEqual({2, 11, Said}, refusal("f(\n    x, y) /// note\n")),
    ?assertEqual([{doc, <<"doc">>}, {ident, a}], tokens("/* c */ /// doc\na")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a //// ruler\nb")).

%% report §2.2: a `//!` after a token on its line is an error, as a `///`
%% is, with the message the `///` has and the `//!` in its place
module_doc_comment_after_code_test() ->
    Said = "a doc comment `//!` stands on a line of its own; a note after code is written `//`",
    ?assertEqual({1, 3, Said}, refusal("a //! note\nb")),
    ?assertMatch({ok, _}, ern_lexer:tokenize("/* c */ //! doc\na")).

%% report §11.5 (line and column in errors)
positions_test() ->
    {ok, Tokens} = ern_lexer:tokenize("fn main() =\n    x"),
    ?assertEqual([{fn, {1, 1, {1, 3}, {1, 1}}}, {ident, {1, 4, {1, 8}, {1, 3}}, main},
                  {'(', {1, 8, {1, 9}, {1, 8}}}, {')', {1, 9, {1, 10}, {1, 9}}},
                  {'=', {1, 11, {1, 12}, {1, 10}}}, {ident, {2, 5, {2, 6}, {1, 12}}, x},
                  {eof, {2, 6, {2, 6}, {2, 6}}}],
                 Tokens).

%% report §11.5
position_after_multiline_things_test() ->
    {ok, [_, {ident, {3, 4, _, _}, b} | _]} = ern_lexer:tokenize("a /* x\ny\n*/ b"),
    {ok, [{string, {1, 1, _, _}, _}, {ident, {1, 11, _, _}, b} | _]} =
        ern_lexer:tokenize("\"a\\u{e9}\" b"),
    {ok, [{doc, {1, 1, _, _}, _}, {ident, {3, 1, _, _}, a} | _]} =
        ern_lexer:tokenize("/// x\n/// y\na"),
    {ok, [{char, {1, 1, _, _}, _}, {ident, {1, 6, _, _}, b} | _]} = ern_lexer:tokenize("'\\n' b").

%% report §2.1
bom_is_stripped_test() ->
    ?assertEqual([{ident, a}], tokens([16#FEFF | "a"])).

%% report §2.1: a source is UTF-8, and bytes that are not are refused
%% where the first of them stands. A regression test: the catalog of
%% diagnostics, which cannot hold such bytes, found no test that gave the
%% error, and the release review found it placed at 1:1
not_utf8_test() ->
    ?assertEqual({1, 10, "input is not valid UTF-8"}, refusal(<<"fn f() = ", 16#FF>>)),
    ?assertEqual({2, 2, "input is not valid UTF-8"},
                 refusal(<<16#EF, 16#BB, 16#BF, "a\n\t", 16#C3, "b", 16#FF>>)),
    %% a sequence cut off at the end, an overlong one, an encoded surrogate
    %% and a lone continuation byte, each at the byte that begins it, and
    %% before a control character earlier in the source
    ?assertEqual({1, 3, "input is not valid UTF-8"}, refusal(<<"ab", 16#E2, 16#82>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#C0, 16#80>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#ED, 16#A0, 16#80>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#80>>)),
    ?assertEqual({2, 2, "input is not valid UTF-8"}, refusal(<<"a\e\nb", 16#FF>>)).

%% report §2.5: a string ends on its line, at its closing quote
string_literal_errors_test() ->
    ?assertEqual({1, 1, "the string literal never closes"}, refusal("\"abc")),
    ?assertEqual({1, 5, "a line break in a string literal"}, refusal("\"abc\ndef\"")),
    %% report §11.5: the fix stands in the help line
    ?assertMatch({error, #diagnostic{help = "use `\\n`"}}, ern_lexer:tokenize("\"abc\ndef\"")).

%% report §2.5: an escape is one of §2.5's, and `\u{...}` names a Unicode
%% scalar value in one to six hex digits
escape_errors_test() ->
    %% an input that ends just after a backslash; a regression test, as the
    %% unterminated string
    ?assertEqual({1, 2, "the input ends inside an escape"}, refusal("\"\\")),
    ?assertEqual({1, 2, "unknown escape `\\q`"}, refusal("\"\\q\"")),
    %% a line break after a backslash is named, not printed into the message; a
    %% regression test, the catalog of diagnostics having found it printed
    ?assertEqual({1, 2, "a line break cannot follow `\\`"}, refusal("\"\\\nx\"")),
    ?assertMatch({error, #diagnostic{help = "use `\\n`"}}, ern_lexer:tokenize("\"\\\nx\"")),
    ?assertEqual({1, 2, "`\\u{D800}` is not a Unicode scalar value"}, refusal("\"\\u{D800}\"")),
    ?assertEqual({1, 2, "`\\u{110000}` is not a Unicode scalar value"}, refusal("\"\\u{110000}\"")),
    %% report Appendix I: a surrogate and a value above U+10FFFF are one
    %% error, named for its rule. A regression test: it was named for the
    %% surrogate alone
    [?assertMatch({error, #diagnostic{code = 'non-scalar-escape'}}, ern_lexer:tokenize(Text))
     || Text <- ["\"\\u{D800}\"", "\"\\u{110000}\""]],
    ?assertEqual({1, 2, "`\\u{` needs one to six hexadecimal digits followed by `}`"},
                 refusal("\"\\u{1234567}\"")),
    ?assertEqual({1, 2, "`\\u{` needs one to six hexadecimal digits"}, refusal("\"\\u{}\"")).

%% report §2.5, §11.5: an unknown escape's help lists the escapes, names
%% the one that writes any code point, and names the raw string, which takes
%% a backslash as written. A regression test, written after the code: it does
%% not cover the help's wording beyond this one escape
unknown_escape_help_test() ->
    {error, #diagnostic{help = Help}} = ern_lexer:tokenize("\"\\a\""),
    ?assertEqual("the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t` and `\\u{...}`, which"
                 " writes any code point, a bell as `\\u{7}`; a raw string, between backticks,"
                 " takes a backslash as written", Help).

%% report §2.5: a char literal holds one code point and closes on its line
char_literal_errors_test() ->
    ?assertEqual({1, 1, "empty character literal"}, refusal("''")),
    %% a literal of two code points is closed, and named as what it is; a
    %% regression test, the catalog of diagnostics having found it called
    %% unterminated
    ?assertEqual({1, 1, "a character literal holds one code point"}, refusal("'ab'")),
    ?assertMatch({error, #diagnostic{help = "a string is written between double quotes"}},
                 ern_lexer:tokenize("'ab'")),
    ?assertEqual({1, 1, "the character literal never closes"}, refusal("'a")),
    ?assertEqual({1, 1, "the character literal never closes"}, refusal("'ab\n'")),
    ?assertEqual({1, 1, "a line break in a character literal"}, refusal("'\n'")),
    ?assertMatch({error, #diagnostic{help = "use `'\\n'`"}}, ern_lexer:tokenize("'\n'")).

%% report §2.1, §2.3: a character no token begins with is refused where it
%% stands
illegal_character_test() ->
    ?assertEqual({2, 3, "illegal character `@`"}, refusal("a\n  @")),
    ?assertEqual({1, 1, "illegal character `é`"}, refusal(<<"é"/utf8>>)),
    ?assertEqual({1, 9, "illegal character `§`"}, refusal(<<"let x = §"/utf8>>)).

%% report §2.1, §11: a format character no token begins with, which every
%% escape escapes, is named by its code point, as a control character is,
%% and not written as itself. A regression test: it stood between the
%% backquotes, where the eye does not see it
illegal_format_character_test() ->
    [?assertEqual({1, 9, "illegal character U+" ++ Hex},
                  refusal(<<"let x = ", Char/utf8, "1">>))
     || {Char, Hex} <- [{16#200B, "200B"}, {16#FEFF, "FEFF"}, {16#00AD, "00AD"},
                        {16#2060, "2060"}, {16#E0001, "E0001"}]].

%% report §2.1: a `#` that no `(` follows begins no token; report §11.5:
%% one before a `{` has the help that makes a map
lone_hash_test() ->
    Map = "a map is made by `Map.fromList([#(k, v)])`",
    ?assertMatch({error, #diagnostic{span = {1, 9, _}, message = "illegal character `#`",
                                     help = Map}},
                 ern_lexer:tokenize("let m = #{a => 1}")),
    ?assertMatch({error, #diagnostic{message = "illegal character `#`", help = undefined}},
                 ern_lexer:tokenize("let m = # (1, 2)")),
    ?assertMatch({error, #diagnostic{message = "illegal character `#`", help = undefined}},
                 ern_lexer:tokenize("let m = #[1]")),
    ?assertMatch([_ | _], tokens("let t = #(1, 2)")).

%% report §11.5: a token's position is its line, column, end, and the end of the
%% token before it
token_spans_test() ->
    {ok, Tokens} = ern_lexer:tokenize("ab  +\n\"cd\" 12"),
    ?assertEqual([{ident, {1, 1, {1, 3}, {1, 1}}, ab},
                  {'+', {1, 5, {1, 6}, {1, 3}}},
                  {string, {2, 1, {2, 5}, {1, 6}}, <<"cd">>},
                  {int, {2, 6, {2, 8}, {2, 5}}, 12},
                  {eof, {2, 8, {2, 8}, {2, 8}}}], Tokens).

%% report Appendix B, the language guide §1
hello_program_test() ->
    Source = "export fn main() : Unit = Io.println(\"hello, world\")",
    ?assertEqual([export, fn, {ident, main}, '(', ')', ':', {typename, 'Unit'},
                  '=', {typename, 'Io'}, '.', {ident, println}, '(',
                  {string, <<"hello, world">>}, ')'],
                 tokens(Source)).

%% report §6.3
receive_clause_test() ->
    Source = "receive {\n    Inc(k) -> counter(n + k)\n  | after 0 -> world\n}",
    ?assertEqual(['receive', '{', {typename, 'Inc'}, '(', {ident, k}, ')', '->',
                  {ident, counter}, '(', {ident, n}, '+', {ident, k}, ')', '|', 'after',
                  {int, 0}, '->', {ident, world}, '}'],
                 tokens(Source)).

%% report §2.5: a raw string is a String taken as written, no escapes, and may
%% span lines, a CR before a line break dropped
raw_string_test() ->
    ?assertEqual([{string, <<"\\d+\\.\\d+">>}], tokens("`\\d+\\.\\d+`")),
    ?assertEqual([{string, <<>>}], tokens("``")),
    ?assertEqual([{string, <<"say \"hi\"">>}], tokens("`say \"hi\"`")),
    ?assertEqual([{string, <<"a\nb">>}], tokens("`a\nb`")),
    ?assertEqual([{string, <<"a\nb">>}], tokens("`a\r\nb`")),
    {ok, [_, {ident, {2, 4, _, _}, _} | _]} = ern_lexer:tokenize("`a\nb` x"),
    ?assertEqual({1, 1, "the raw string never closes"}, refusal("`abc")).

%%
%% Interpolations
%%

%% An interpolation's parts with each hole's tokens without positions.
parts(Text) ->
    [{interpolation, Parts}] = tokens(Text),
    [case Part of
         {hole, _, HoleTokens} -> [without_position(Token) || Token <- HoleTokens];
         _ -> Part
     end || Part <- Parts].

%% report §2.5: a hole makes a string between double quotes an
%% interpolation, its text runs and its holes in order, a run that is empty
%% left out: a hole first, last, alone and beside another; a string without
%% one is a string literal still
interpolation_parts_test() ->
    ?assertEqual([<<"count is ">>, [{ident, count}]], parts("\"count is \\{count}\"")),
    ?assertEqual([[{ident, count}], <<" left">>], parts("\"\\{count} left\"")),
    ?assertEqual([[{ident, count}]], parts("\"\\{count}\"")),
    ?assertEqual([[{ident, first}], [{ident, last}]], parts("\"\\{first}\\{last}\"")),
    ?assertEqual([<<"a ">>, [{ident, x}], <<" b ">>, [{ident, y}], <<" c">>],
                 parts("\"a \\{x} b \\{y} c\"")),
    ?assertEqual([{string, <<"count is {count}">>}], tokens("\"count is {count}\"")).

%% report §2.5: a hole holds a name, qualified or not, or a field selected
%% from one at any depth, its tokens those the name has outside a string
interpolation_paths_test() ->
    ?assertEqual([[{typename, 'Config'}, '.', {ident, port}]], parts("\"\\{Config.port}\"")),
    ?assertEqual([[{typename, 'Net'}, '.', {typename, 'Http'}, '.', {ident, limit}]],
                 parts("\"\\{Net.Http.limit}\"")),
    ?assertEqual([[{ident, request}, '.', {ident, target}, '.', {ident, authority}]],
                 parts("\"\\{request.target.authority}\"")),
    ?assertEqual([[{typename, 'M'}, '.', {ident, config}, '.', {ident, port}]],
                 parts("\"\\{M.config.port}\"")),
    ?assertEqual([[{ident, '_x2'}]], parts("\"\\{_x2}\"")).

%% report §2.5: an escape stands beside a hole as it stands anywhere in a
%% string, a `\\` before `{` among them, which writes a backslash and holds
%% no hole
interpolation_escapes_test() ->
    ?assertEqual([<<"\t">>, [{ident, x}], <<"\nA\"">>], parts("\"\\t\\{x}\\n\\u{41}\\\"\"")),
    ?assertEqual([<<"\\">>, [{ident, x}]], parts("\"\\\\\\{x}\"")),
    ?assertEqual([{string, <<"\\{x}">>}], tokens("\"\\\\{x}\"")),
    ?assertEqual([<<"\x{e9}"/utf8>>, [{ident, x}]], parts(<<"\"\x{e9}\\{x}\""/utf8>>)).

%% report §2.5, §11.5: a hole's tokens stand at their own columns inside
%% the string, an escape before it taking its written width, and the
%% interpolation spans the string from quote to quote
interpolation_positions_test() ->
    {ok, [{interpolation, {1, 1, {1, 26}, {1, 1}}, Parts}, {ident, {1, 27, _, {1, 26}}, b},
          {eof, _}]} = ern_lexer:tokenize("\"\\u{e9} \\{Config.port.n}\" b"),
    ?assertMatch([<<_/binary>>,
                  {hole, {1, 9, {1, 25}, _},
                   [{typename, {1, 11, {1, 17}, {1, 11}}, 'Config'},
                    {'.', {1, 17, {1, 18}, {1, 17}}}, {ident, {1, 18, {1, 22}, {1, 18}}, port},
                    {'.', {1, 22, {1, 23}, {1, 22}}}, {ident, {1, 23, {1, 24}, {1, 23}}, n}]}],
                 Parts).

%% report §2.5: a hole that holds anything else, or does not close, is an
%% error at its `\{`: an operator, nothing, a missing `}`, a space, a
%% literal, `_`, a type name alone or last, a `.` that nothing follows,
%% and a reserved word that does not stand alone or as a field. Report
%% §11.5: the help binds the value first and names the raw string, where
%% `\{` is text
malformed_hole_test() ->
    Message = "`\\{` needs a name, or a field of one, followed by `}`",
    [?assertEqual({Text, {1, 4, Message}}, {Text, refusal(Text)})
     || Text <- ["\"a \\{count + 1}\"", "\"a \\{}\"", "\"a \\{count\"", "\"a \\{count",
                 "\"a \\{ count}\"", "\"a \\{count }\"", "\"a \\{1}\"", "\"a \\{_}\"",
                 "\"a \\{Int}\"", "\"a \\{a.B}\"", "\"a \\{a.}\"", "\"a \\{a..b}\"",
                 "\"a \\{f(x)}\"", "\"a \\{-x}\"", "\"a \\{\"x\"}\"", "\"a \\{if + 1}\"",
                 "\"a \\{after\""]],
    ?assertMatch({error, #diagnostic{help = "bind any other value first, `let ... = ...`; a raw"
                                            " string, between backticks, takes `\\{` as written"}},
                 ern_lexer:tokenize("\"\\{}\"")),
    %% a column after an escape is the escape's written width
    ?assertEqual({1, 9, Message}, refusal("\"\\u{e9} \\{}\"")).

%% report §2.4, §11.5: a reserved word that stands in a hole alone or as
%% a field, `true` and `false` among them, is the token it is outside a
%% string, at its own column, which the parser refuses at the word as it
%% does there
reserved_word_in_hole_test() ->
    {ok, [{interpolation, _, [<<"a ">>, {hole, _, [{'after', {1, 6, {1, 11}, _}}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"a \\{after}\""),
    {ok, [{interpolation, _, [{hole, _, [{ident, _, r}, {'.', _}, {'when', {1, 6, {1, 10}, _}}]}]},
          {eof, _}]} = ern_lexer:tokenize("\"\\{r.when}\""),
    {ok, [{interpolation, _, [{hole, _, [{typename, _, 'Config'}, {'.', _}, {'if', _}]}]},
          {eof, _}]} = ern_lexer:tokenize("\"\\{Config.if}\""),
    {ok, [{interpolation, _, [{hole, _, [{bool, _, true}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{true}\"").

%% report §2.4, §2.5: a word read by its position is a name, and a hole
%% holds it as one, alone or as a field; a reserved word `type` there is
%% the reserved word, for the parser to refuse
word_read_by_position_in_hole_test() ->
    {ok, [{interpolation, _, [{hole, _, [{ident, {1, 4, {1, 9}, _}, alias}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{alias}\""),
    {ok, [{interpolation, _, [{hole, _, [{type, {1, 4, {1, 8}, _}}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{type}\""),
    {ok, [{interpolation, _, [{hole, _, [{ident, _, r}, {'.', _},
                                          {ident, {1, 6, {1, 15}, _}, receiving}]}]},
          {eof, _}]} = ern_lexer:tokenize("\"\\{r.receiving}\"").

%% report §2.5: a raw string takes `\{` as written, and a character
%% literal has no hole, `\{` being an unknown escape there
no_hole_in_raw_string_or_char_test() ->
    ?assertEqual([{string, <<"a\\{b}">>}], tokens("`a\\{b}`")),
    ?assertEqual({1, 2, "unknown escape `\\{`"}, refusal("'\\{'")).

%% report §2.5, §11.2: under `no_new_names` a name in a hole the host has
%% not met is the stand-in, as an identifier's is outside a string
hole_no_new_names_test() ->
    {ok, [{interpolation, _, [{hole, _, [{ident, _, '$unmet'}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{zqxHoleNeverMet}\"", [no_new_names]),
    {ok, [{interpolation, _, [{hole, _, [{ident, _, count}]}]}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{count}\"", [no_new_names]).
