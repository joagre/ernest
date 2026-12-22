%% The formatter: each rule of report §11.6's layout on a small module,
%% what report §11.6 says it keeps, and a module that does not parse.
%% Regression tests, written with the formatter after the repository had
%% been laid out by it; test/ern_style_tests.erl's formatted_test_ holds
%% the repository's own modules and documents in its layout. Not covered
%% here: every production of Appendix A in every position, which the
%% repository's sources exercise.
-module(ern_format_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% The lines a text of lines is laid out as.
laid(Lines) ->
    {ok, Formatted} = ern_format:format(iolist_to_binary(lists:join("\n", Lines))),
    binary:split(string:trim(Formatted, trailing, "\n"), <<"\n">>, [global]).

%% A text laid out is laid out already.
fixed(Lines) ->
    Text = iolist_to_binary([lists:join("\n", Lines), "\n"]),
    ?assertEqual({ok, Text}, ern_format:format(Text)).

%% A text of lines laid out as the lines Expected, which are laid out
%% already.
laid_as(Expected, Lines) ->
    ?assertEqual([list_to_binary(Line) || Line <- Expected], laid(Lines)),
    fixed(Expected).

%% report §11.6: a block comment on a line of code stands apart from the
%% tokens around it by one space, but for none after an opening bracket
%% and none before a closing bracket or a separator. A regression test: it
%% was glued to a token the layout puts no space before, `- /* neg */1`,
%% and the release review found a space put after an opening bracket,
%% `h( /* f */ x)`
block_comment_apart_test() ->
    ?assertEqual([<<"fn f(x) =">>, <<"    - /* neg */ 1">>], laid(["fn f(x) = - /* neg */1"])),
    ?assertEqual([<<"fn g(x) =">>, <<"    h(/* f */ x)">>], laid(["fn g(x) = h( /* f */x)"])),
    ?assertEqual([<<"fn g(x) =">>, <<"    [/* a */ x, /* b */ x]">>],
                 laid(["fn g(x) = [ /* a */ x, /* b */ x]"])),
    fixed(["fn k(x) =", "    h(x /* last */)"]),
    fixed(["fn m(x) =", "    x /* a */ + 1"]).

%% report §11.6: a comment before the first item puts that item on a line
%% of its own, and the items a step in, a block comment that ends the
%% bracket's line as a line comment does; a first item after the comment
%% on its line stays there, and the items align under it. A regression
%% test: the first item was glued to a block comment that ended the line,
%% `f(/* a */x, y)`, which a second layout moved
block_comment_ending_bracket_line_test() ->
    ?assertEqual([<<"fn c(x, y) =">>, <<"    f(/* a */">>, <<"        x,">>, <<"        y)">>],
                 laid(["fn c(x, y) =", "    f( /* a */", "        x, y)"])),
    fixed(["fn d(x) =", "    [/* a */", "        x]"]),
    fixed(["fn h() =",
           "    someFunction(/* the first */ aVeryLongArgumentName,",
           "                                 anotherVeryLongArgumentName,",
           "                                 yetAnotherOneThatIsLong)"]).

%% report §11.6: only line breaks and the spaces between tokens change; a
%% literal's spelling, a parenthesis and the form a pipe took stay
keeps_what_was_written_test() ->
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    (x + 0x1F_FF) |> g">>,
                  <<>>,
                  <<"fn h(x) =">>,
                  <<"    x |> f() |> `raw`">>],
                 laid(["fn f(x)=(x+0x1F_FF)|>g", "fn h(x) = x |> f() |> `raw`"])).

%% report §11.6, §2.5: an interpolation is one token, written as it
%% stands, its holes and its escapes as written, and an operand like any
%% other
interpolation_test() ->
    ?assertEqual([<<"fn f(count, r) =">>,
                  <<"    \"count is \\{count}\\t\\{Config.port}\" <> \"\\{r.a.b}\"">>],
                 laid(["fn f(count,r)=\"count is \\{count}\\t\\{Config.port}\"<>\"\\{r.a.b}\""])).

%% report §11.6, §3.5: a constructor's several positional fields, which
%% the checker refuses, are laid out as written, one a line where they do
%% not fit. A regression test: the formatter crashed on them
several_positional_fields_test() ->
    ?assertEqual([<<"type Alias = Either(String, Int)">>],
                 laid(["type Alias = Either(String,Int)"])),
    fixed(["type Long =",
           "    Long(Map(String, List(Int)),",
           "         Map(String, List(String)),",
           "         Option(Map(String, Float)),",
           "         Int,",
           "         Int,",
           "         Int)"]).

%% report Appendix A, §11.6: a constructor's several positional types, a
%% function type among them, laid out parse to the tree the source does
%% and lay out to themselves. A regression test: the parser kept the first
%% `,` as the lexer's position where the tree holds a span, so the tree of
%% the text laid out differed there from the source's
several_positional_fields_keep_the_tree_test() ->
    lists:foreach(fun(Source) ->
                          {ok, Laid} = ern_format:format(Source),
                          ?assertNotEqual(Source, Laid),
                          {ok, Tree} = ern_parser:parse_string(Source),
                          {ok, LaidTree} = ern_parser:parse_string(Laid),
                          ?assertEqual(unspanned(Tree), unspanned(LaidTree)),
                          ?assertEqual({ok, Laid}, ern_format:format(Laid))
                  end,
                  [<<"type T = Foo( Int ,Int )\n">>, <<"type T = Int(()->()->T ,  Int)\n">>]).

%% report §11.6, §5.10: a constructor pattern's several patterns naming no
%% field, which the checker refuses, are laid out as written. A regression
%% test: the parser refused them, so `ern format` refused the file
several_positional_patterns_test() ->
    Laid = ["fn f(o) =",
            "    match o {",
            "        Some(a, b) -> a",
            "      | Geo.Circle(_, Some(c), d) -> c",
            "    }"],
    ?assertEqual([list_to_binary(Line) || Line <- Laid],
                 laid(["fn f(o) = match o { Some(a,b) -> a | Geo.Circle(_,Some(c),  d) -> c }"])),
    fixed(Laid).

%% report §11.6: only the spaces between tokens change, and a bitstring's
%% segment is written with its specifiers together. A regression test,
%% written after the code; it does not cover a segment with a size
specifiers_together_test() ->
    fixed(["fn f(x) =", "    <<x:int-big>>"]).

%% report §11.6, §5.7: the parentheses around a pipe's stage, which make no
%% node, and a foreign type whose parameters share a name stay as written.
%% Regression tests, of crashes the programs generated from Appendix A found
written_whole_test() ->
    fixed(["fn f(x) =", "    x |> (g(1)) |> ((h)(2))"]),
    %% a pipe in parentheses is the stage's callee, a value the pipe applies
    %% (report §5.7); the form the generated programs' seed 7463993 found
    fixed(["fn f(x, a) =", "    x |> (a |> g)"]),
    fixed(["fn f(x, a) =", "    x |> ((a |> g(1)) |> h)(2) |> ((a |> g))"]),
    fixed(["foreign type T(a, a=, a)"]).

%% report §11.6, §11.5: an operand in parentheses stays in them before the
%% same operator, a call's, a pipe's and a selection's as an operator's.
%% A regression test, of a crash the programs generated from Appendix A
%% found: the operand's start was taken from its first operand, inside the
%% parenthesis, so the chain ran through it
parenthesized_operand_test() ->
    fixed(["fn f(d, e) =", "    (d - 1) - e"]),
    fixed(["fn f(d, e) =", "    a || (d() - 1) - e"]),
    fixed(["fn f(a, b, e) =", "    ((a |> g(b)) - 1) - e"]),
    fixed(["fn f(a, e) =", "    (a.b - 1) - e"]),
    fixed(["fn f(a) =", "    (a) - (a - 1) - a"]).

%% report §11.6, §5.10: a pattern's parentheses stay as written, nested
%% ones too, in a parameter, a `let`, a clause, a field, a segment and at
%% either side of `::`, the spaces inside them taken out, and a pattern
%% standing after its opening parenthesis begins a line there
parenthesized_pattern_test() ->
    fixed(["fn f((x) : Int, (#(a, (b)))) = {",
           "    let ((c)) = x;",
           "    match a {",
           "        (Some(v) as head) :: rest -> head",
           "      | (x :: xs) :: (-1) :: _ -> x",
           "      | x :: (rest as all) -> x",
           "      | <<(n):size(8)>> -> n",
           "      | Snapshot(seen = (seen), other = ((-1))) -> seen",
           "    }",
           "}"]),
    ?assertEqual([<<"fn f(xs) =">>,
                  <<"    match xs {">>,
                  <<"        (x :: (y)) :: _ -> x">>,
                  <<"    }">>],
                 laid(["fn f(xs) = match xs { (  x :: ( y ) ) :: _ -> x }"])),
    ?assertEqual([<<"fn f(xs) =">>,
                  <<"    match xs {">>,
                  <<"        (Snapshot(directoryOfTheProgram = d,">>,
                  <<"                  seenSoFarInTheRun = s,">>,
                  <<"                  otherFieldOfTheSnapshot = o) as snapshot) :: _ -> d">>,
                  <<"    }">>],
                 laid(["fn f(xs) = match xs { (Snapshot(directoryOfTheProgram = d,"
                       " seenSoFarInTheRun = s, otherFieldOfTheSnapshot = o) as snapshot)"
                       " :: _ -> d }"])).

%% report §11.6: a function's head ends at `=` and its body begins on the
%% next line, one step in; a block's brace ends the head's line
head_test() ->
    ?assertEqual([<<"fn f(x : Int) : Int =">>,
                  <<"    x + 1">>,
                  <<>>,
                  <<"fn g() = {">>,
                  <<"    let y = 1;">>,
                  <<"    y">>,
                  <<"}">>],
                 laid(["fn f(x : Int) : Int = x + 1", "fn g() = { let y = 1; y }"])).

%% report §11.6: a bracket that does not fit holds one item a line, each
%% under the first, and closes on the last; one that fits stays on its line
bracket_test() ->
    Head = "fn run(state : State, screen : Address(ScreenMsg), from : String, line : Int, "
           "input : String, printing : Bool) : State receiving ShellMsg = go(state)",
    ?assertEqual([<<"fn run(state : State,">>,
                  <<"       screen : Address(ScreenMsg),">>,
                  <<"       from : String,">>,
                  <<"       line : Int,">>,
                  <<"       input : String,">>,
                  <<"       printing : Bool) : State receiving ShellMsg =">>,
                  <<"    go(state)">>],
                 laid([Head])),
    fixed(["let point = Point(x = 1, y = 2)"]).

%% report §11.6: a head that fits one line stays on it, its result type
%% after the closing parenthesis
result_type_on_one_line_test() ->
    fixed(["fn parse(tokens : List(Token)) : Either(ParseError, #(Expression, List(Token))) =",
           "    go(tokens)"]).

%% report §11.6: a head too long for one line breaks between its
%% parameters, and its result type stays after the closing parenthesis
%% where that line still holds the `=`, and a block body's `{` with it
result_type_stays_test() ->
    laid_as(["fn parse(tokens : List(Token),",
             "         operators : List(Char)) : Either(ParseError, #(Expression, List(Token)))"
             " = {",
             "    go(tokens)",
             "}"],
            ["fn parse(tokens : List(Token), operators : List(Char)) : Either(ParseError, "
             "#(Expression, List(Token))) = { go(tokens) }"]),
    laid_as(["fn parse(tokens : List(Token),",
             "         operators : List(Char)) : Either(ParseError, #(Expression, List(Token))) =",
             "    go(tokens)"],
            ["fn parse(tokens : List(Token), operators : List(Char)) : Either(ParseError, "
             "#(Expression, List(Token))) = go(tokens)"]).

%% report §11.6: a head's result type that does not fit on the line of the
%% parameters' closing parenthesis begins the next line, a step in, opening
%% with its `:`; the body stays where it was, a block's statements a step
%% in and its brace at the head's column, any other body a step in on the
%% line after the `=`, and the last parameter's type, which no longer makes
%% room for the result, stays on its line
result_type_moves_test() ->
    Next = "next : (List(Token)) -> Either(ParseError, #(Expression, List(Token)))",
    laid_as(["fn leftAssociative(tokens : List(Token),",
             "                   operators : List(Char),",
             "                   " ++ Next ++ ")",
             "    : Either(ParseError, #(Expression, List(Token))) = {",
             "    let #(left, rest) <- next(tokens);",
             "    joined(left, rest, operators, next)",
             "}"],
            ["fn leftAssociative(tokens : List(Token), operators : List(Char), " ++ Next
             ++ ") : Either(ParseError, #(Expression, List(Token))) = { let #(left, rest) <- "
             "next(tokens); joined(left, rest, operators, next) }"]),
    laid_as(["fn joined(left : Expression,",
             "          tokens : List(Token),",
             "          " ++ Next ++ ")",
             "    : Either(ParseError, #(Expression, List(Token))) =",
             "    match tokens {",
             "        _ -> Right(#(left, tokens))",
             "    }"],
            ["fn joined(left : Expression, tokens : List(Token), " ++ Next
             ++ ") : Either(ParseError, #(Expression, List(Token))) = match tokens "
             "{ _ -> Right(#(left, tokens)) }"]).

%% report §11.6: the parameters break first, so a head that fits with its
%% parameters one a line keeps its result type beside them, though the
%% parameters alone would fit one line
parameters_break_first_test() ->
    laid_as(["fn run(aParameterWithAName : List(Token),",
             "       anotherParameterWithAName : List(Char)) : Either(String, Int) =",
             "    go(tokens)"],
            ["fn run(aParameterWithAName : List(Token), anotherParameterWithAName : List(Char))"
             " : Either(String, Int) = go(tokens)"]).

%% report §11.6: a head whose parameters cannot break, none or one, the
%% bracket of one item not breaking, moves its result type that does not
%% fit
result_type_moves_unbroken_test() ->
    laid_as(["fn noParameters()",
             "    : Either(ParseErrorOfAVeryLongName, #(ExpressionOfALongName, "
             "List(TokenOfALongName))) =",
             "    go()"],
            ["fn noParameters() : Either(ParseErrorOfAVeryLongName, #(ExpressionOfALongName, "
             "List(TokenOfALongName))) = go()"]),
    laid_as(["fn oneParameter(tokens : List(Token))",
             "    : Either(ParseErrorOfAName, #(ExpressionOfALongName, List(Token))) =",
             "    go()"],
            ["fn oneParameter(tokens : List(Token)) : Either(ParseErrorOfAName, "
             "#(ExpressionOfALongName, List(Token))) = go()"]).

%% report §11.6: a lambda's head and a `foreign fn`'s are laid out so; a
%% lambda's result type steps in from the column the lambda begins at, its
%% line fits with a block's brace, as a function's does, though it fits up
%% to the `=`, and the lambda's body after the `=` keeps its own rule
result_type_lambda_and_foreign_test() ->
    Head = "fn(tokens : List(Token), operators : List(Char)) : "
           "Either(ParseErrorOfAVeryLongName, #(Expression, List(Token))) =",
    LongerHead = "fn(tokens : List(Token), operators : List(Char)) : "
                 "Either(ParseErrorOfAVeryLongNameIndeed, #(Expression, List(Token))) =",
    laid_as(["fn f() = {",
             "    run(fn(tokens : List(Token),",
             "           operators : List(Char))",
             "            : Either(ParseErrorOfAVeryLongName, #(Expression, List(Token))) = {",
             "            go(tokens)",
             "        },",
             "        1);",
             "    run(1,",
             "        fn(tokens : List(Token),",
             "           operators : List(Char))",
             "            : Either(ParseErrorOfAVeryLongNameIndeed, #(Expression, List(Token))) "
             "= go(tokens))",
             "}"],
            ["fn f() = { run(" ++ Head ++ " { go(tokens) }, 1); run(1, " ++ LongerHead
             ++ " go(tokens)) }"]),
    fixed(["fn f() = {",
           "    run(1,",
           "        fn(tokens : List(Token),",
           "           operators : List(Char)) : Either(ParseErrorOfAVeryLongName, "
           "#(Expression, List(Token))) =",
           "            go(tokens))",
           "}"]),
    laid_as(["foreign fn reload(session : Session,",
             "                  interrupt : ShellMsg)",
             "    : Either(String, #(Session, List(String), List(Int))) receiving ShellMsg =",
             "    \"ern_shell:reload/2\""],
            ["foreign fn reload(session : Session, interrupt : ShellMsg) : Either(String, "
             "#(Session, List(String), List(Int))) receiving ShellMsg = \"ern_shell:reload/2\""]).

%% report §11.6, §4.9: a result type's `receiving` and the requirement
%% that follows it on its line move with it, as one
result_type_moves_whole_test() ->
    laid_as(["fn moved(aParameterWithAName : List(Token),",
             "         anotherParameterWithAName : List(Char))",
             "    : Map(a, Int) receiving ServerMsg needs a.compare, a.show =",
             "    go(tokens)"],
            ["fn moved(aParameterWithAName : List(Token), anotherParameterWithAName : List(Char))"
             " : Map(a, Int) receiving ServerMsg needs a.compare, a.show = go(tokens)"]).

%% report §11.6: a moved result type too long for its line breaks its own
%% brackets, by the bracket rule
result_type_moved_breaks_test() ->
    laid_as(["fn tooLong(aParameterWithAName : List(Token),",
             "           anotherParameterWithAName : List(Char))",
             "    : Either(ParseErrorOfAVeryLongName,",
             "             #(ExpressionOfALongName, List(TokenOfALongName), Map(String, Int))) =",
             "    go(tokens)"],
            ["fn tooLong(aParameterWithAName : List(Token), anotherParameterWithAName : "
             "List(Char)) : Either(ParseErrorOfAVeryLongName, #(ExpressionOfALongName, "
             "List(TokenOfALongName), Map(String, Int))) = go(tokens)"]).

%% report §11.6: a function type's result, after its `->`, is no head's: in
%% a parameter it stays on its line and breaks its own brackets, and a
%% head's result type that is a function type moves whole
function_type_result_test() ->
    laid_as(["fn apply(tokens : List(Token),",
             "         next : (List(Token)) -> Either(ParseErrorOfAVeryLongName,",
             "                                        #(ExpressionOfAName, List(Token)))) : Int =",
             "    go(tokens)"],
            ["fn apply(tokens : List(Token), next : (List(Token)) -> Either("
             "ParseErrorOfAVeryLongName, #(ExpressionOfAName, List(Token)))) : Int = go(tokens)"]),
    laid_as(["fn curried(aParameterWithAName : List(Token),",
             "           anotherParameterWithAName : List(Char))",
             "    : (List(Token), List(Char)) -> Either(ParseErrorOfAName, List(Token)) =",
             "    go"],
            ["fn curried(aParameterWithAName : List(Token), anotherParameterWithAName : "
             "List(Char)) : (List(Token), List(Char)) -> Either(ParseErrorOfAName, List(Token))"
             " = go"]).

%% report §11.6: a comment that ends the line of the parameters' closing
%% parenthesis stays beside it, so the result type, which cannot follow it
%% on its line, begins the next; a block comment there that leaves room
%% keeps the result type on its line
result_type_after_comment_test() ->
    laid_as(["fn commented(aParameterWithAName : List(Token),",
             "             anotherParameterWithAName : List(Char)) // why",
             "    : Int =",
             "    go(tokens)"],
            ["fn commented(aParameterWithAName : List(Token), anotherParameterWithAName : "
             "List(Char)) // why", ": Int = go(tokens)"]),
    fixed(["fn commentedFits(aParameterWithAName : List(Token),",
           "                 anotherParameterWithAName : Char) /* why */ : Int =",
           "    go(tokens)"]).

%% report §11.6: a last item that opens a brace keeps the items on the
%% bracket's line, its contents a step in from that line
hug_test() ->
    ?assertEqual([<<"let s = spawn(fn() = {">>,
                  <<"    tick();">>,
                  <<"    s">>,
                  <<"})">>],
                 laid(["let s = spawn(fn() = { tick(); s })"])).

%% report §11.6: a first item that opens a brace keeps the bracket's line
%% where the items after it fit after the closing brace on its line, the
%% block's lines a step in as a last item's are; where they do not fit,
%% the bracket holds one item a line. Written with the rule: the first item
%% was laid one item a line, its block a step in from the column after the
%% parenthesis
first_item_hug_test() ->
    laid_as(["fn f(doomed, limit) = {",
             "    let _ = spawnMonitored(fn() = {",
             "        let _ = Address.call(doomed, Calls.Hold, limit);",
             "        Unit",
             "    }, fn(down) = Ended(down));",
             "    1",
             "}"],
            ["fn f(doomed, limit) = {",
             "    let _ = spawnMonitored(fn() = {",
             "                               let _ = Address.call(doomed, Calls.Hold, limit);",
             "                               Unit",
             "                           },",
             "                           fn(down) = Ended(down));",
             "    1",
             "}"]),
    laid_as(["fn g(x) =",
             "    h(match x {",
             "        A -> 1",
             "      | B -> 2",
             "    }, y, z)"],
            ["fn g(x) = h(match x { A -> 1 | B -> 2 }, y, z)"]),
    laid_as(["fn k() =",
             "    spawnMonitored(fn() = {",
             "                       a();",
             "                       b()",
             "                   },",
             "                   fn(down) = Ended(down),",
             "                   aVeryLongNameThatGoesOnAndOn,",
             "                   anotherVeryLongNameThatGoesOnAndOnAndOn)"],
            ["fn k() = spawnMonitored(fn() = { a(); b() }, fn(down) = Ended(down), "
             "aVeryLongNameThatGoesOnAndOn, anotherVeryLongNameThatGoesOnAndOnAndOn)"]).

%% report §11.6: a bitstring is a bracket, so its last segment that opens a
%% brace keeps the segments on the bracket's line, but a segment with a size
%% or a type goes on past its brace, and the segments stand aligned. A
%% regression test, written after the code, which aligned a bitstring's
%% segments always; it does not cover a bitstring pattern, whose segments
%% open no brace
bitstring_hug_test() ->
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    <<match x {">>,
                  <<"        1 -> 2">>,
                  <<"      | _ -> 3">>,
                  <<"    }>>">>],
                 laid(["fn f(x) = <<match x { 1 -> 2 | _ -> 3 }>>"])),
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    <<match x {">>,
                  <<"          1 -> 2">>,
                  <<"        | _ -> 3">>,
                  <<"      }:size(8)>>">>],
                 laid(["fn f(x) = <<match x { 1 -> 2 | _ -> 3 }:size(8)>>"])).

%% report §11.6: a match, a receive and a block run over lines however
%% short, a clause a line, a further one led by its bar
brace_test() ->
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    match x {">>,
                  <<"        Some(y) -> y">>,
                  <<"      | None -> 0">>,
                  <<"    }">>],
                 laid(["fn f(x) = match x { Some(y) -> y | None -> 0 }"])).

%% report §11.6: an `if` stays on one line when it fits, and otherwise
%% breaks at every `then` and `else`, `else if` on one line; a block
%% branch stays beside its `then`, and `else` follows its brace
if_test() ->
    fixed(["let a = if b then c else d"]),
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    if x < 0 then">>,
                  <<"        \"a negative number, which the rest of this does not take\"">>,
                  <<"    else if x == 0 then">>,
                  <<"        \"zero\"">>,
                  <<"    else">>,
                  <<"        \"positive\"">>],
                 laid(["fn f(x) = if x < 0 then \"a negative number, which the rest of this"
                       " does not take\" else if x == 0 then \"zero\" else \"positive\""])),
    ?assertEqual([<<"fn g(x) =">>,
                  <<"    if x then {">>,
                  <<"        a();">>,
                  <<"        b()">>,
                  <<"    } else">>,
                  <<"        c()">>],
                 laid(["fn g(x) = if x then { a(); b() } else c()"])).

%% report §11.6: where every clause's body fits whole on its arrow's line,
%% each stays there, a trailing comment beside it, as a table
clauses_table_test() ->
    fixed(["fn f(x) =",
           "    match x {",
           "        Some(names) -> String.join(List.map(names, fn(name) = name <> \" n\"), \", \")",
           "      | None -> \"\" // none",
           "    }"]).

%% report §11.6: where one clause's body does not fit whole on its arrow's
%% line, every body of the construct begins the line after its arrow, a
%% step in from the clause's line, a short one and an `if` among them
clauses_down_test() ->
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    match x {">>,
                  <<"        Markdown.Paragraph([Markdown.Emphasis([Markdown.Text(text)])]) ->">>,
                  <<"            String.startsWith(text, \"Since \")">>,
                  <<"      | Markdown.Break ->">>,
                  <<"            false">>,
                  <<"      | _ ->">>,
                  <<"            if x then">>,
                  <<"                \"a branch long enough that this if cannot stand on one line"
                    " with its else\"">>,
                  <<"            else">>,
                  <<"                \"no\"">>,
                  <<"    }">>],
                 laid(["fn f(x) = match x {",
                       "    Markdown.Paragraph([Markdown.Emphasis([Markdown.Text(text)])]) ->"
                       " String.startsWith(text, \"Since \")",
                       "  | Markdown.Break -> false",
                       "  | _ -> if x then \"a branch long enough that this if cannot stand on"
                       " one line with its else\" else \"no\"",
                       "}"])),
    %% a comment after an arrow keeps its body off the arrow's line, and
    %% so every body of the construct
    ?assertEqual([<<"fn g(x) =">>,
                  <<"    match x {">>,
                  <<"        A -> // why">>,
                  <<"            1">>,
                  <<"      | B ->">>,
                  <<"            2">>,
                  <<"    }">>],
                 laid(["fn g(x) = match x { A -> // why", "1 | B -> 2 }"])).

%% report §11.6: a block never fits whole, so a construct with a block
%% clause has every body on the line after its arrow but the block's,
%% which opens its brace on the arrow's line; a body whose first line ends
%% in a brace or `then` begins the next line as any other
clauses_block_test() ->
    ?assertEqual([<<"fn f(x) =">>,
                  <<"    match x {">>,
                  <<"        Some(y) -> {">>,
                  <<"            let z = y;">>,
                  <<"            z">>,
                  <<"        }">>,
                  <<"      | Other(y) ->">>,
                  <<"            match y {">>,
                  <<"                1 -> 2">>,
                  <<"              | _ -> 3">>,
                  <<"            }">>,
                  <<"      | Both(c) ->">>,
                  <<"            if c then {">>,
                  <<"                a()">>,
                  <<"            } else {">>,
                  <<"                b()">>,
                  <<"            }">>,
                  <<"      | None ->">>,
                  <<"            0">>,
                  <<"    }">>],
                 laid(["fn f(x) = match x { Some(y) -> { let z = y; z }"
                       " | Other(y) -> match y { 1 -> 2 | _ -> 3 }"
                       " | Both(c) -> if c then { a() } else { b() } | None -> 0 }"])).

%% report §11.6: a receive's `after` clause is a clause: a table with the
%% others where its body and theirs fit whole, every body down where its
%% does not or another's does not, and its block's brace on its arrow's line
after_clause_test() ->
    fixed(["fn f() =",
           "    receive {",
           "        Ping -> 1",
           "      | after 2000 -> 2",
           "    }"]),
    ?assertEqual([<<"fn f() =">>,
                  <<"    receive {">>,
                  <<"        Ping ->">>,
                  <<"            1">>,
                  <<"      | after 2000 ->">>,
                  <<"            String.join(List.map(names, fn(name) = name <> \" is a long name"
                    " and more\"), \", \")">>,
                  <<"    }">>],
                 laid(["fn f() = receive { Ping -> 1 | after 2000 -> String.join(List.map("
                       "names, fn(name) = name <> \" is a long name and more\"), \", \") }"])),
    ?assertEqual([<<"fn f() =">>,
                  <<"    receive {">>,
                  <<"        Ping ->">>,
                  <<"            1">>,
                  <<"      | after 2000 -> {">>,
                  <<"            let y = 1;">>,
                  <<"            y + 1">>,
                  <<"        }">>,
                  <<"    }">>],
                 laid(["fn f() = receive { Ping -> 1 | after 2000 -> { let y = 1; y + 1 } }"])),
    ?assertEqual([<<"fn f() =">>,
                  <<"    receive {">>,
                  <<"        Ping -> {">>,
                  <<"            ping();">>,
                  <<"            1">>,
                  <<"        }">>,
                  <<"      | after 2000 ->">>,
                  <<"            2">>,
                  <<"    }">>],
                 laid(["fn f() = receive { Ping -> { ping(); 1 } | after 2000 -> 2 }"])).

%% report §11.6: each match decides its own clauses: one inside a body on
%% the line after its arrow is a table where its bodies fit, and lays its
%% own bodies down where one of its does not, whatever the match around it
nested_clauses_test() ->
    fixed(["fn f(x, y) =",
           "    match x {",
           "        A ->",
           "            match y {",
           "                B -> 1",
           "              | C -> 2",
           "            }",
           "      | D ->",
           "            3",
           "    }"]),
    fixed(["fn f(x, y) =",
           "    match x {",
           "        A ->",
           "            match y {",
           "                B -> {",
           "                    b();",
           "                    1",
           "                }",
           "              | C ->",
           "                    2",
           "            }",
           "      | D ->",
           "            3",
           "    }"]),
    %% a lambda's match after a bracket's last item decides its own too
    fixed(["fn g(xs) =",
           "    List.map(xs, fn(x) = match x {",
           "        A -> 1",
           "      | B -> 2",
           "    })"]).

%% report §11.6, Appendix A, §2.1: each declaration begins a line of its
%% own, however the source placed it, one that begins with `type`,
%% `export`, `abstract` or `foreign` after an expression among them
declaration_words_begin_their_lines_test() ->
    laid_as(["fn f() =",
             "    x",
             "",
             "export fn g() =",
             "    1",
             "",
             "fn h() =",
             "    y",
             "",
             "type T = A",
             "",
             "let z = h",
             "",
             "abstract type S = S(Int)",
             "",
             "let w = z /* c */",
             "",
             "foreign type Pid",
             "",
             "let v = w",
             "",
             "export type alias A = Int"],
            ["fn f() = x",
             "export fn g() = 1 fn h() = y",
             "type T = A let z = h",
             "  abstract type S = S(Int)",
             "let w = z /* c */",
             "foreign type Pid let v = w",
             "    export type alias A = Int"]).

%% report §2.4, §11.6: `type`, `export`, `abstract` and `foreign`, which
%% are reserved, and `alias`, `derives`, `needs` and `receiving`, read by
%% their position, are laid out at their places as the words they are
%% there; the words read by position are names everywhere else
words_read_by_position_test() ->
    laid_as(["export abstract type Event(receiving) = Event(kind : receiving, needs : Int)"
             " derives equality",
             "",
             "export foreign type Pid",
             "",
             "foreign fn self() : Pid =",
             "    \"erlang:self/0\"",
             "",
             "type alias Pair(receiving) = #(receiving, receiving)",
             "",
             "let derives = 3",
             "",
             "fn alias(needs : (Int) -> Int receiving m) : Int receiving m =",
             "    needs(derives)",
             "",
             "fn kind(e : Event(String)) : String =",
             "    match e {",
             "        Event(kind = t, =needs) -> t",
             "    }",
             "",
             "fn made(alias : String) : Event(String) = {",
             "    let receiving = Event(kind = alias, needs = 1);",
             "    let derives = receiving.kind;",
             "    Event(kind = \"\\{derives}\", needs = receiving.needs)",
             "}"],
            ["export   abstract type Event(receiving)=Event(kind:receiving,needs:Int)"
             " derives   equality",
             "export foreign   type Pid",
             "foreign fn self():Pid=\"erlang:self/0\"",
             "type   alias Pair(receiving)=#(receiving,receiving)",
             "let derives=3",
             "fn alias(needs:(Int)->Int receiving m):Int   receiving m=needs(derives)",
             "fn kind(e:Event(String)):String=match e{Event(kind=t,=needs)->t}",
             "fn made(alias:String):Event(String)={let receiving=Event(kind=alias,needs=1);",
             "let derives=receiving.kind;Event(kind=\"\\{derives}\",needs=receiving.needs)}"]).

%% report §11.6, §3.12: an alias's body after its `=` stays on its line
%% when it fits, and otherwise begins the next line, a step in; one space
%% stands between the words of its head, and an abstract one is kept as
%% written, for the checker to refuse
alias_test() ->
    laid_as(["type alias Pair(a) = #(a, a)"], ["type alias   Pair(a)=#(a,a)"]),
    laid_as(["type alias VeryLongNameForAnAliasThatIsQuiteLong(a) =",
             "    Map(String, List(#(a, a, Option(List(String)))))"],
            ["type alias VeryLongNameForAnAliasThatIsQuiteLong(a) = Map(String, List(#(a, a,"
             " Option(List(String)))))"]),
    fixed(["export abstract type alias Q = Int"]),
    fixed(["/// A step.", "export type alias Step = (Int) -> Int receiving String"]).

%% report §11.6: a lambda's body after its `=` stays on its line whole or
%% up to a brace that ends its first line, and otherwise begins the next
%% line, a step in; a lambda has no other rule of its own
lambda_test() ->
    fixed(["let f = List.map(xs, fn(x) = x + 1)"]),
    ?assertEqual([<<"let names =">>,
                  <<"    List.map(Shell.Command.commands,">>,
                  <<"             fn(c) =">>,
                  <<"                 Shell.Complete.Name(text = \":\" <> c.name,">>,
                  <<"                                     kind = Shell.Complete.Value,">>,
                  <<"                                     shown = Shell.Command.line(c)))">>],
                 laid(["let names = List.map(Shell.Command.commands, fn(c) ="
                       " Shell.Complete.Name(text = \":\" <> c.name, kind = Shell.Complete.Value,"
                       " shown = Shell.Command.line(c)))"])).

%% report §11.6: a lambda's body that does not fit whole and ends its first
%% line in a `then` begins the next line, where a `let`'s stays, so that the
%% `else` stands under the `if` and not at the lambda's column, where it
%% read as the call's next argument; one that ends its first line in a brace
%% stays. A regression test: the `then` rule held for a lambda's body as for
%% a `let`'s
lambda_then_test() ->
    ?assertEqual([<<"let total =">>,
                  <<"    List.foldLeft(titles,">>,
                  <<"                  0,">>,
                  <<"                  fn(acc, title) =">>,
                  <<"                      if List.contains(title.holders, patron) then">>,
                  <<"                          acc + title.count + List.length(title.holders)">>,
                  <<"                      else">>,
                  <<"                          acc)">>],
                 laid(["let total = List.foldLeft(titles, 0, fn(acc, title) = if List.contains("
                       "title.holders, patron) then acc + title.count + List.length("
                       "title.holders) else acc)"])),
    fixed(["let total = if List.contains(title.holders, patron) then",
           "    acc + title.count + List.length(title.holders) + List.length(title.waiting) + 1",
           "else",
           "    acc"]),
    fixed(["fn f(xs) =",
           "    List.map(xs,",
           "             fn(x) = if x then {",
           "                 a();",
           "                 b()",
           "             } else {",
           "                 c()",
           "             })"]).

%% report §11.6: a `let`'s value is a body, as a lambda's is: on the
%% `let`'s line when it fits whole or its first line ends in a brace or
%% `then`, and otherwise on the next line, a step in
let_test() ->
    ?assertEqual([<<"let group : Address(Supervisor.GroupMsg) =">>,
                  <<"    spawn(Supervisor.group(Supervisor.OneForAll,"
                    " RestartLimit(restarts = 3, within = 5000)))">>],
                 laid(["let group : Address(Supervisor.GroupMsg) = spawn("
                       "Supervisor.group(Supervisor.OneForAll, RestartLimit(restarts = 3,"
                       " within = 5000)))"])),
    fixed(["let readers = match keys {",
           "    Some(#(reader, _)) -> [Process.fromAddress(reader)]",
           "  | None -> []",
           "}"]),
    ?assertEqual([<<"fn f(x) = {">>,
                  <<"    let y <-">>,
                  <<"        Either.map(Fs.read(Path(\"a file name of thir"
                    "ty-seven character\"), 5000), String.fromUtf8);">>,
                  <<"    y">>,
                  <<"}">>],
                 laid(["fn f(x) = { let y <- Either.map(Fs.read(Path(\"a file name of thir"
                       "ty-seven character\"), 5000), String.fromUtf8); y }"])).

%% report §11.6: a `let`'s value that neither fits whole on its line nor
%% ends its first line in a brace or `then` begins the next line, though a
%% lambda inside it fits whole on that first line. A regression test: the
%% lambda's body was taken for the value's, which stayed on the `let`'s line
%% with its bracket aligned far to the right
let_lambda_test() ->
    ?assertEqual([<<"fn f(xs) = {">>,
                  <<"    let ys =">>,
                  <<"        List.map(xs, fn(x) = x + 1) |> List.filter(fn(y) = y > 2)"
                    " |> List.reverse |> List.length;">>,
                  <<"    ys">>,
                  <<"}">>],
                 laid(["fn f(xs) = { let ys = List.map(xs, fn(x) = x + 1) |> List.filter("
                       "fn(y) = y > 2) |> List.reverse |> List.length; ys }"])),
    fixed(["let settingsAbout =",
           "    String.join(List.map(settings, fn(#(setting, value)) = setting <> \" \" <> value),"
           " \", \")",
           "        <> \"; :set alone shows them\""]).

%% report §11.6: a line an operator opens carries its expression on, a step
%% in; an operator binding tighter carries on the operand above, a step more
operators_test() ->
    ?assertEqual([<<"let ok =">>,
                  <<"    negative == \":set depth takes 0 or more\"">>,
                  <<"        && unknown">>,
                  <<"            == \":set takes depth, length, output or timing, and not a thing"
                    " more than these four ones\"">>],
                 laid(["let ok = negative == \":set depth takes 0 or more\" && unknown =="
                       " \":set takes depth, length, output or timing, and not a thing more"
                       " than these four ones\""])).

%% report §11.6: a type whose alternatives run past the line breaks after
%% its `=` and holds one alternative a line, a doc block before a later one
%% at its bar
types_test() ->
    ?assertEqual([<<"type ShellMsg =">>,
                  <<"    Typed(String)">>,
                  <<"  | Eof">>,
                  <<"  | Interrupted">>,
                  <<"  | Done(Outcome)">>,
                  <<"  | Reported(Process.FaultReport)">>,
                  <<"  | Ready">>,
                  <<"  | NoKeys">>],
                 laid(["type ShellMsg = Typed(String) | Eof | Interrupted | Done(Outcome)"
                       " | Reported(Process.FaultReport) | Ready | NoKeys"])),
    fixed(["type Inline =",
           "    /// Text.",
           "    Text(String)",
           "  /// A break.",
           "  | Break"]),
    %% a type of one alternative that does not fit breaks after its `=` too,
    %% before a bracket of its own parameters or of its fields; a regression
    %% test: it broke inside its parameters
    ?assertEqual([<<"type SetOps(s, a) =">>,
                  <<"    SetOps(empty : s, put : (s, a) -> s, contains : (s, a) -> Bool,"
                    " union : (s, s) -> s)">>],
                 laid(["type SetOps(s, a) = SetOps(empty : s, put : (s, a) -> s,"
                       " contains : (s, a) -> Bool, union : (s, s) -> s)"])),
    fixed(["type Msg =",
           "    Start(command : Command,",
           "          ms : Int,",
           "          owner : Process,",
           "          reply : Reply(Either(Io.Error, Address(ProgramMessage))))"]),
    fixed(["type P = P(x : Int, y : Int)"]),
    %% report §3.5, §4.4: a type's `derives` ends its declaration, either word
    fixed(["type P = P(x : Int, y : Int) derives compare"]),
    fixed(["export abstract type Stack(a) = Stack(List(a)) derives equality"]),
    %% a doc block before the first field puts the fields a step in
    fixed(["type Point = Point(",
           "    /// Across.",
           "    x : Int,",
           "    /// Up.",
           "    y : Int)"]).

%% report §3.5, §11.6: a type with no constructor ends after its
%% parameters, its doc block above it; a type's `=` stands on its first
%% line, and opens the next after a line comment that follows the name
no_constructor_test() ->
    fixed(["type Quiet"]),
    fixed(["/// A tag.", "export type Void(a, b)", "", "type Feet"]),
    laid_as(["export type Void(a, b)"], ["export   type Void( a,b )"]),
    laid_as(["type T = A | B"], ["type T", "= A | B"]),
    fixed(["type U // why", "= A | B"]).

%% report §11.6: a comment stays beside the token it was beside: a line
%% comment ends its line, one on a line of its own stands at the code's
%% indentation, and one before a closing brace with the content before it;
%% a line comment after an opening bracket ends the bracket's line, and
%% the items stand a step in
comments_test() ->
    ?assertEqual([<<"// A file's comment.">>,
                  <<"fn f(x) = {">>,
                  <<"    // the first">>,
                  <<"    let y =">>,
                  <<"        [1, // one">>,
                  <<"         2];">>,
                  <<"    y /* inline */ + x">>,
                  <<"    // the last">>,
                  <<"}">>],
                 laid(["// A file's comment.",
                       "fn f(x) = {",
                       "// the first",
                       "  let y = [1, // one",
                       " 2];",
                       "  y /* inline */ + x",
                       "        // the last",
                       "}"])),
    fixed(["fn b() : List(Int) =",
           "    [ // the first",
           "        1,",
           "        2]"]),
    ?assertEqual([<<"fn e() : Int =">>,
                  <<"    f( // a">>,
                  <<"        x,">>,
                  <<"        y)">>],
                 laid(["fn e() : Int =", "    f(// a", "      x,", "      y)"])).

%% report §11.6: a comment that ends the text, with no line feed after it,
%% is kept; it had been lost (regression test)
last_comment_test() ->
    ?assertEqual({ok, <<"fn f(n) =\n    n * 2 // doubled\n">>},
                 ern_format:format(<<"fn f(n) =\n    n * 2       // doubled">>)).

%% report §11.6: a blank line inside a construct is kept, one where there
%% were several, and none after an opening bracket or before a closing
%% one; one blank line stands between two top-level declarations
blank_lines_test() ->
    ?assertEqual([<<"fn f() = {">>,
                  <<"    let a = 1;">>,
                  <<>>,
                  <<"    a">>,
                  <<"}">>,
                  <<>>,
                  <<"fn g() =">>,
                  <<"    2">>],
                 laid(["fn f() = {", "", "    let a = 1;", "", "", "", "    a", "", "}",
                       "fn g() = 2"])).

%% report §11.6: a doc block is kept as written, and an Ernest example in
%% it that is a body alone is laid out as a function's body is
doc_examples_test() ->
    ?assertEqual([<<"/// Adds one.">>,
                  <<"///">>,
                  <<"/// ```ernest">>,
                  <<"/// match f(1) {">>,
                  <<"///     2 -> true">>,
                  <<"///   | _ -> false">>,
                  <<"/// }">>,
                  <<"/// // => true">>,
                  <<"/// ```">>,
                  <<"export fn f(n : Int) : Int =">>,
                  <<"    n + 1">>],
                 laid(["/// Adds one.",
                       "///",
                       "/// ```ernest",
                       "/// match f(1) { 2 -> true | _ -> false }",
                       "/// // => true",
                       "/// ```",
                       "export fn f(n : Int) : Int = n + 1"])).

%% report §11.6, §11.2: an example in a doc block is laid out as §11.2
%% reads one, its `use`s, its declarations and then its body, a blank line
%% between the declarations and the body where the example has one, and so
%% is an Ernest block of a CommonMark text. Written with the rule: an
%% example with declarations and a body was left as written
doc_example_declarations_and_body_test() ->
    laid_as(["/// Doubles.",
             "///",
             "/// ```ernest",
             "/// use LibA.Deep",
             "///",
             "/// fn twice(x : Int) : Int =",
             "///     x * Deep.two()",
             "///",
             "/// let k = 1",
             "/// let z = twice(k);",
             "/// z + 1",
             "/// ```",
             "///",
             "/// ```ernest",
             "/// use Lib.Box",
             "/// Box.open(1)",
             "/// ```",
             "///",
             "/// ```ernest",
             "/// fn d(x) =",
             "///     x * 2",
             "///",
             "/// // the body",
             "/// d(3)",
             "/// // => 6",
             "/// ```",
             "fn f() =",
             "    1"],
            ["/// Doubles.",
             "///",
             "/// ```ernest",
             "/// use LibA.Deep",
             "/// fn twice(x : Int) : Int =   x * Deep.two()",
             "/// let k   = 1",
             "/// let z = twice( k );",
             "/// z+1",
             "/// ```",
             "///",
             "/// ```ernest",
             "/// use   Lib.Box",
             "/// Box.open( 1 )",
             "/// ```",
             "///",
             "/// ```ernest",
             "/// fn d(x)  =  x * 2",
             "///",
             "///",
             "/// // the body",
             "/// d( 3 )",
             "/// // => 6",
             "/// ```",
             "fn f() = 1"]),
    Laid = <<"```ernest\nfn d(x) =\n    x * 2\n\nd(3)\n```\n">>,
    ?assertEqual(Laid, ern_format:markdown(<<"```ernest\nfn d(x)  =  x * 2\n\nd( 3 )\n```\n">>)),
    ?assertEqual(Laid, ern_format:markdown(Laid)).

%% report §2.2, §11.6: a doc block's examples are its fenced `ernest`
%% blocks as CommonMark finds them, as `ern test` finds them: a fence of
%% tildes and one indented in a list item are laid out, the indented one's
%% lines indented as its fence is, and a block of another language, or one
%% whose info string's first word is another, is not. A regression test,
%% written after the code: the formatter read only three backticks and
%% `ernest` at the start of a line's text, so `~~~ernest` was left as it
%% was, and a block of `ernestx` was laid out
doc_example_fences_test() ->
    ?assertEqual([<<"/// Fences.">>,
                  <<"///">>,
                  <<"/// ~~~ernest">>,
                  <<"/// match f(1) {">>,
                  <<"///     2 -> true">>,
                  <<"///   | _ -> false">>,
                  <<"/// }">>,
                  <<"/// ~~~">>,
                  <<"///">>,
                  <<"/// - an item:">>,
                  <<"///">>,
                  <<"///   ```ernest">>,
                  <<"///   match f(2) {">>,
                  <<"///       3 -> true">>,
                  <<"///     | _ -> false">>,
                  <<"///   }">>,
                  <<"///   ```">>,
                  <<"///">>,
                  <<"/// ```ernestx">>,
                  <<"/// match f(3) { 4 -> true | _ -> false }">>,
                  <<"/// ```">>,
                  <<"export fn f(n : Int) : Int =">>,
                  <<"    n + 1">>],
                 laid(["/// Fences.",
                       "///",
                       "/// ~~~ernest",
                       "/// match f(1) { 2 -> true | _ -> false }",
                       "/// ~~~",
                       "///",
                       "/// - an item:",
                       "///",
                       "///   ```ernest",
                       "///   match f(2) { 3 -> true | _ -> false }",
                       "///   ```",
                       "///",
                       "/// ```ernestx",
                       "/// match f(3) { 4 -> true | _ -> false }",
                       "/// ```",
                       "export fn f(n : Int) : Int = n + 1"])).

%% report §11.6: a module's doc block stands with one blank line after it,
%% whatever follows it, a `use`, a `///` block, a comment or a declaration,
%% and with none where nothing does
module_doc_block_layout_test() ->
    laid_as(["//! The module.", "", "use A.B"], ["//! The module.", "use A.B"]),
    laid_as(["//! The module.", "", "/// F.", "fn f() =", "    1"],
            ["//! The module.", "/// F.", "fn f() = 1"]),
    laid_as(["//! The module.", "", "// a note", "fn f() =", "    1"],
            ["//! The module.", "// a note", "fn f() = 1"]),
    laid_as(["//! The module.", "", "fn f() =", "    1"],
            ["//! The module.", "", "", "fn f() = 1"]),
    fixed(["//! The module."]).

%% report §11.6: any other doc block stands directly above what it
%% documents, a declaration, a constructor or a field, and no blank line
%% stands among a doc block's lines; a `///` block first in the file
%% documents the first declaration, and stands directly above it
doc_block_directly_above_test() ->
    laid_as(["/// F.", "///", "/// More.", "fn f() =", "    1"],
            ["/// F.", "///", "", "/// More.", "", "", "fn f() = 1"]),
    laid_as(["fn a() =", "    1", "", "/// F.", "/// More.", "fn f() =", "    1"],
            ["fn a() = 1", "/// F.", "", "/// More.", "", "fn f() = 1"]),
    laid_as(["type T =",
             "    /// A.",
             "    A(",
             "        /// x.",
             "        x : Int)",
             "  /// B.",
             "  | B"],
            ["type T =", "    /// A.", "", "    A(", "    /// x.", "", "    x : Int)",
             "    /// B.", "", "  | B"]).

%% report §11.6: a comment among a doc block's lines stays where it is, and
%% so does one between a doc block and what it documents, with no blank
%% line among them
doc_block_comments_stay_test() ->
    laid_as(["/// F.", "// a note", "/// More.", "fn f() =", "    1"],
            ["/// F.", "", "// a note", "", "/// More.", "fn f() = 1"]),
    laid_as(["//! M.", "/* a", "   block */", "//! More.", "", "fn f() =", "    1"],
            ["//! M.", "/* a", "   block */", "", "//! More.", "fn f() = 1"]),
    laid_as(["/// F.", "// a note", "fn f() =", "    1"],
            ["/// F.", "", "// a note", "", "fn f() = 1"]).

%% report §11.6: a comment above a doc block stands one blank line apart
%% from it, the module's and any other
comment_above_doc_block_test() ->
    laid_as(["// Header.", "", "//! M.", "", "fn f() =", "    1"],
            ["// Header.", "//! M.", "fn f() = 1"]),
    laid_as(["fn a() =", "    1", "", "// about f", "", "/// F.", "fn f() =", "    1"],
            ["fn a() = 1", "", "// about f", "/// F.", "fn f() = 1"]),
    fixed(["// Header.", "", "//! M.", "", "// about f", "", "/// F.", "fn f() =", "    1"]).

%% report §11.6: each line of an example in the module's doc block is
%% measured with the `//! ` before it, as one in a `///` block is with the
%% `/// `; an example that a comment stands among the lines of is left as
%% it is, since its layout could not keep the comment in its place
module_doc_example_test() ->
    laid_as(["//! M.",
             "//!",
             "//! ```ernest",
             "//! match f(1) {",
             "//!     2 -> true",
             "//!   | _ -> false",
             "//! }",
             "//! ```",
             "",
             "fn f(x) =",
             "    x + 1"],
            ["//! M.",
             "//!",
             "//! ```ernest",
             "//! match f(1) { 2 -> true | _ -> false }",
             "//! ```",
             "fn f(x) = x + 1"]),
    fixed(["/// F.",
           "///",
           "/// ```ernest",
           "/// match f(1) { 2 -> true | _ -> false }",
           "// a note",
           "/// ```",
           "fn f(x) =",
           "    x + 1"]).

%% report §11.6: a raw string in a doc block's example that is laid out as
%% a body keeps its lines as written, however few or many spaces open
%% them. A regression test: the wrapper's four columns
%% were taken from them, changing the string
doc_example_raw_string_test() ->
    fixed(["/// A value.",
           "///",
           "/// ```ernest",
           "/// let s = `a",
           "///     b`;",
           "/// String.length(s)",
           "/// ```",
           "export let x : Int = 1"]),
    fixed(["/// ```ernest",
           "/// let s = `a",
           "///  `;",
           "/// String.length(s)",
           "/// ```",
           "export let x : Int = 1"]).

%% report §11.6: each line of a doc block's example is measured with the
%% indentation and the `/// ` before it, so that the file's line fits
%% within 100 columns, an example laid out as a module as one laid out as a
%% body, in a doc block at the top level and in one on a constructor; a
%% line of 100 columns stays. A regression test: an example laid out as a
%% module was given its `/// ` after a layout in 100 columns, and one in an
%% indented doc block was laid out as at the top level, so that a line of
%% each stood at up to 104 columns
doc_example_width_test() ->
    ?assertEqual([<<"/// Joins the words.">>,
                  <<"///">>,
                  <<"/// ```ernest">>,
                  <<"/// fn sample() : String =">>,
                  <<"///     Example.joined([\"alpha\",">>,
                  <<"///                     \"beta\",">>,
                  <<"///                     \"gamma\",">>,
                  <<"///                     \"delta\",">>,
                  <<"///                     \"epsilon\",">>,
                  <<"///                     \"zeta\",">>,
                  <<"///                     \"eta\",">>,
                  <<"///                     \"theaaaaaaaaa\"])">>,
                  <<"/// ```">>,
                  <<"export fn joined(words : List(String)) : String =">>,
                  <<"    String.join(words, \" \")">>],
                 laid(["/// Joins the words.",
                       "///",
                       "/// ```ernest",
                       "/// fn sample() : String =",
                       "///     Example.joined([\"alpha\", \"beta\", \"gamma\", \"delta\","
                       " \"epsilon\", \"zeta\", \"eta\", \"theaaaaaaaaa\"])",
                       "/// ```",
                       "export fn joined(words : List(String)) : String =",
                       "    String.join(words, \" \")"])),
    ?assertEqual([<<"type Shape =">>,
                  <<"    /// A circle.">>,
                  <<"    ///">>,
                  <<"    /// ```ernest">>,
                  <<"    /// Example.area(Example.Circle(radius = 1.0,">>,
                  <<"    ///                             label = \"unit circle of the plane\",">>,
                  <<"    ///                             more = \"yyyy\"))">>,
                  <<"    /// ```">>,
                  <<"    ///">>,
                  <<"    /// ```ernest">>,
                  <<"    /// fn sample() : Float =">>,
                  <<"    ///     Example.area(Example.Circle(radius = 1.0,">>,
                  <<"    ///                                 label = \"unit circle of the"
                    " plane\",">>,
                  <<"    ///                                 more = \"\"))">>,
                  <<"    /// ```">>,
                  <<"    Circle(radius : Float, label : String, more : String)">>,
                  <<"  | Square(side : Float)">>],
                 laid(["type Shape =",
                       "    /// A circle.",
                       "    ///",
                       "    /// ```ernest",
                       "    /// Example.area(Example.Circle(radius = 1.0,"
                       " label = \"unit circle of the plane\", more = \"yyyy\"))",
                       "    /// ```",
                       "    ///",
                       "    /// ```ernest",
                       "    /// fn sample() : Float =",
                       "    ///     Example.area(Example.Circle(radius = 1.0,"
                       " label = \"unit circle of the plane\", more = \"\"))",
                       "    /// ```",
                       "    Circle(radius : Float, label : String, more : String)",
                       "  | Square(side : Float)"])),
    Full = [<<"/// ```ernest">>,
            <<"/// fn sample() : String =">>,
            <<"///     Example.joined([\"alpha\", \"beta\", \"gamma\", \"delta\", \"epsilon\","
              " \"zeta\", \"eta\", \"theaaaaaaaa\"])">>,
            <<"/// ```">>,
            <<"export fn joined(words : List(String)) : String =">>,
            <<"    String.join(words, \" \")">>,
            <<>>,
            <<"type Shape =">>,
            <<"    /// ```ernest">>,
            <<"    /// Example.area(Example.Circle(radius = 1.0,"
              " label = \"unit circle of the plane\", more = \"yyy\"))">>,
            <<"    /// ```">>,
            <<"    ///">>,
            <<"    /// ```ernest">>,
            <<"    /// fn sample() : Float =">>,
            <<"    ///     Example.area(Example.Circle(radius = 1.0,"
              " label = \"unit circle of the plan\", more = \"\"))">>,
            <<"    /// ```">>,
            <<"    Circle(radius : Float, label : String, more : String)">>,
            <<"  | Square(side : Float)">>],
    ?assertEqual([100, 100, 100], [string:length(Line) || Line <- Full,
                                                         string:length(Line) > 60]),
    fixed(Full).

%% report §11.6: a module that does not parse is not laid out, one whose
%% doc block documents nothing among them, as `ern build` refuses it. A
%% regression test for the doc block: the formatter parsed without the doc
%% blocks and laid the module out
not_parsed_test() ->
    ?assertMatch({error, _}, ern_format:format(<<"fn f( = 1">>)),
    ?assertMatch({error, _}, ern_format:format(<<"let s = \"open">>)),
    ?assertMatch({error, #diagnostic{message = "a doc block documents nothing here"}},
                 ern_format:format(<<"fn f() : Int = {\n    /// stray\n    1\n}\n">>)).

%% report §11.6: in a CommonMark text, an Ernest block that parses as a
%% module or that §11.2 reads as an example is laid out, and any other is
%% left
markdown_test() ->
    Markdown = <<"Text.\n\n```ernest\nfn f() = { a; b }\n```\n\n```ernest\n1 +\n```\n\n"
                 "```ernest-rejected\nlet x = match y { A -> 1 }\n```\n">>,
    ?assertEqual(<<"Text.\n\n```ernest\nfn f() = {\n    a;\n    b\n}\n```\n\n```ernest\n1 +\n"
                   "```\n\n```ernest-rejected\nlet x = match y {\n    A -> 1\n}\n```\n">>,
                 ern_format:markdown(Markdown)).

%% report §11.6: a doc block is kept as written, the spaces that end a line
%% among them, and so is a raw string in one of its examples. A regression
%% test: both lost their trailing spaces
doc_trailing_spaces_test() ->
    fixed(["/// A line  ", "/// broken.", "export let x : Int = 1"]),
    fixed(["/// A value.", "///", "/// ```ernest", "/// let s = `a   ", "/// b`", "/// ```",
           "export let x : Int = 1"]).

%% report §11.6: a blank line after a comment on a line of its own is kept,
%% where the comment follows an opening bracket too. A regression test: it
%% was dropped
blank_after_comment_test() ->
    fixed(["fn f(x : Int) : Int = {", "    // one", "", "    let y = x;", "    y", "}"]).

%% report §11.6: comments directly under a declaration, with a blank line
%% after them, stay beside it, and the blank line between two declarations
%% comes after them; one directly above a declaration is its. A regression
%% test: the blank line went before them
comment_under_declaration_test() ->
    fixed(["type T = A | B", "// after the type", "", "export let x : Int = 1"]),
    fixed(["export let y : Int = 2", "// one", "// two", "", "// before x",
           "export let x : Int = 1"]),
    ?assertEqual([<<"export let y : Int = 2">>, <<>>, <<"// before x">>,
                  <<"export let x : Int = 1">>],
                 laid(["export let y : Int = 2", "// before x", "export let x : Int = 1"])).

%% report §11.6: an Ernest block of a CommonMark text that does not parse
%% is left as it is, the indentation of its lines too. A regression test:
%% an indented one was re-indented
markdown_unparsed_indented_test() ->
    Markdown = <<"- an item\n\n   ```ernest\n   let  = (\n  x\n   ```\n">>,
    ?assertEqual(Markdown, ern_format:markdown(Markdown)).

%% report §2.2, §11.6: a `///` after code is an error, and the module is
%% left as it is. A regression test: the formatter stopped with an
%% internal error
doc_comment_after_code_test() ->
    ?assertMatch({error, _}, ern_format:format(<<"export let x : Int = 1 /// note\n">>)).

%% report §5.6, §11.6: a path in a record update is written as its
%% segments joined by dots, a bracket's item as any field; written after
%% the code
update_path_test() ->
    fixed(["type Pool = Pool(name : String, stats : Stats)", "",
           "fn f(p : Pool) : Pool =",
           "    Pool(..p, stats.indexed = 1, name = \"q\")"]),
    ?assertEqual([<<"fn f(s) =">>, <<"    Site(..s, pool.stats.hits = 5)">>],
                 laid(["fn f(s) = Site( ..s , pool . stats . hits = 5 )"])).

%% report §5.6, §5.10, §11.6: a pun is written tight, `=seen`, as the
%% report writes it, in a construction, a record update and a pattern,
%% and stands as an item of a bracket that does not fit. Written after the
%% code
pun_test() ->
    fixed(["fn f(directory, seen) =", "    Snapshot(=directory, seen = s)"]),
    ?assertEqual([<<"fn f(p, seen) =">>, <<"    Snapshot(..p, =seen)">>],
                 laid(["fn f(p, seen) = Snapshot( ..p , = seen )"])),
    ?assertEqual([<<"fn f(s) =">>,
                  <<"    match s {">>,
                  <<"        Snapshot(=seen, dir = d) -> seen">>,
                  <<"    }">>],
                 laid(["fn f(s) = match s { Snapshot( = seen,dir = d) -> seen }"])),
    fixed(["fn f(a) =",
           "    Snapshot(=directoryOfTheProgram,",
           "             =seenSoFarInTheRun,",
           "             =attachedSessions,",
           "             =localHalfOfTheShell,",
           "             =sizeOfTheScreen)"]).

%% report §11.6, §5.6, §5.10: a field given or matched by its own name
%% alone is written as a pun, in a construction, a record update, a fill
%% and a pattern, however the pair was spaced or broken over lines, and the
%% bracket it shortens is joined where it now fits
long_pair_test() ->
    ?assertEqual([<<"fn f(directory, seen) =">>, <<"    Snapshot(=directory, seen = s)">>],
                 laid(["fn f(directory, seen) = Snapshot(directory = directory, seen = s)"])),
    ?assertEqual([<<"fn f(p, seen) =">>, <<"    Snapshot(..p, =seen)">>],
                 laid(["fn f(p, seen) = Snapshot(..p, seen=seen)"])),
    ?assertEqual([<<"fn f(toList) =">>, <<"    Operations(..Set, =toList)">>],
                 laid(["fn f(toList) = Operations(..Set, toList =", "    toList)"])),
    ?assertEqual([<<"fn f(s) =">>,
                  <<"    match s {">>,
                  <<"        Snapshot(=seen, dir = d) -> seen">>,
                  <<"    }">>],
                 laid(["fn f(s) = match s { Snapshot(seen = seen, dir = d) -> seen }"])),
    ?assertEqual([<<"fn f(a) =">>, <<"    Snapshot(=directoryOfTheProgram, =seenSoFarInTheRun)">>],
                 laid(["fn f(a) =",
                       "    Snapshot(directoryOfTheProgram = directoryOfTheProgram,",
                       "             seenSoFarInTheRun = seenSoFarInTheRun)"])).

%% report §11.6: only a field given or matched by its own name alone is
%% written as a pun: a value in parentheses, a qualified name, a pattern
%% with `as`, another name, a path and a positional field stay as written
long_pair_stays_test() ->
    fixed(["fn f(seen) =", "    Snapshot(seen = (seen))"]),
    fixed(["fn f(s) =", "    match s {", "        Snapshot(seen = (seen)) -> seen", "    }"]),
    fixed(["fn f() =", "    Snapshot(seen = Mod.seen)"]),
    fixed(["fn f(s) =", "    match s {", "        Snapshot(seen = seen as all) -> all", "    }"]),
    fixed(["fn f(seen) =", "    Snapshot(seen = other)"]),
    fixed(["fn f(p, indexed) =", "    Pool(..p, stats.indexed = indexed)"]),
    fixed(["fn f(seen) =", "    Snapshot(seen = seen + 1)"]),
    fixed(["fn f(x) =", "    Some(x)"]).

%% report §11.6: a field with a comment within it, between its name and its
%% value, stays as written; a comment before its name or after its value
%% stays beside the pun, as it stands beside one written so
long_pair_comment_test() ->
    fixed(["fn f(seen) =", "    Snapshot(seen = /* why */ seen)"]),
    fixed(["fn f(seen) =", "    Snapshot(seen /* why */ = seen)"]),
    fixed(["fn f(seen) =", "    Snapshot(seen = // why", "             seen)"]),
    ?assertEqual(laid(["fn f(seen, y) = Snapshot( // lead",
                       "    /* before */ =seen, // after",
                       "    =y /* last */)"]),
                 laid(["fn f(seen, y) = Snapshot( // lead",
                       "    /* before */ seen = seen, // after",
                       "    y = y /* last */)"])).

%% report §11.6: what the formatter writes lexes, comments and all, to what
%% it read, but for each field given or matched by its own name alone,
%% whose `seen = seen` is `=seen`; and it parses to the tree the source
%% does, a pun being the long pair read textually (report §5.6, §5.10)
long_pair_keeps_the_tokens_test() ->
    Source = <<"// A module.\n"
               "fn f(p, seen, x) = {\n"
               "    let a = Snapshot(seen = seen, dir = (dir), x = Mod.x, y = y); // trailing\n"
               "    let b = Snapshot(..p, seen = seen, stats.indexed = indexed);\n"
               "    let c = Ops(..Set, toList = toList, x = /* within */ x);\n"
               "    match a {\n"
               "        Snapshot(seen = seen, d = d, e = e as all) -> seen\n"
               "    }\n"
               "}\n">>,
    {ok, Laid} = ern_format:format(Source),
    ?assertEqual(punned(lexed(Source)), lexed(Laid)),
    ?assertNotEqual(lexed(Source), lexed(Laid)),
    {ok, Tree} = ern_parser:parse_string(Source),
    {ok, LaidTree} = ern_parser:parse_string(Laid),
    ?assertEqual(unspanned(Tree), unspanned(LaidTree)),
    ?assertEqual({ok, Laid}, ern_format:format(Laid)).

%% A text's tokens, comments among them, each its symbol and its text.
lexed(Text) ->
    {ok, Tokens} = ern_lexer:tokenize(Text, [comments]),
    [{ern_lexer:symbol(Token), case Token of {_, _, Value} -> Value; _ -> none end}
     || Token <- Tokens].

%% Tokens with each field given or matched by its own name alone, a name
%% after `(` or `,`, `=` and the same name before `,` or `)`, as a pun.
punned([{Symbol, _} = Before, {ident, Name}, {'=', _} = Equals, {ident, Name}, {Next, _} = After
        | Rest])
  when (Symbol =:= '(' orelse Symbol =:= ','), (Next =:= ',' orelse Next =:= ')') ->
    [Before, Equals, {ident, Name} | punned([After | Rest])];
punned([Token | Rest]) ->
    [Token | punned(Rest)];
punned([]) ->
    [].

%% A tree with every span taken out, so that two trees differ only where
%% their nodes do.
unspanned({Line, Column, {EndLine, EndColumn}})
  when is_integer(Line), is_integer(Column), is_integer(EndLine), is_integer(EndColumn) ->
    span;
unspanned(Tuple) when is_tuple(Tuple) ->
    list_to_tuple([unspanned(Element) || Element <- tuple_to_list(Tuple)]);
unspanned(List) when is_list(List) ->
    [unspanned(Element) || Element <- List];
unspanned(Other) ->
    Other.

%% report §11.6: a doc block's examples are laid out with the pun, and so
%% is a CommonMark text's Ernest block
long_pair_in_examples_test() ->
    ?assertEqual([<<"/// ```ernest">>,
                  <<"/// Snapshot(=seen)">>,
                  <<"/// ```">>,
                  <<"export let x : Int = 1">>],
                 laid(["/// ```ernest", "/// Snapshot(seen = seen)", "/// ```",
                       "export let x : Int = 1"])),
    ?assertEqual(<<"```ernest\nlet s = Snapshot(=seen)\n```\n">>,
                 ern_format:markdown(<<"```ernest\nlet s = Snapshot(seen = seen)\n```\n">>)).

%% report §11.6: a module is laid out in time that grows with its text and
%% not with its square, a long line among it: a function on one line, a
%% list of integers of about 2,000 bytes and of about 8,000, takes under
%% eight times the host's count of reductions at four times the text. A
%% regression test: each token's text was cut from its line by a walk from
%% the line's start, so the work grew about 13 times.
long_line_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      One = format_reductions(long_line(2000)),
                      Four = format_reductions(long_line(8000)),
                      ?assert(Four < 8 * One)
                  end}.

%% A function whose body is a list of integers on one line of about Size
%% bytes.
long_line(Size) ->
    Items = lists:join(", ", [integer_to_list(100000 + Index)
                              || Index <- lists:seq(1, Size div 8)]),
    iolist_to_binary(["fn f() : List(Int) = [", Items, "]\n"]).

%% report §11.6, §5.7: a chain of one operator is laid out in time that
%% grows with its operands and not with their square: a function whose
%% body is a chain of `<>` of strings, of `|>` of calls or of `+` of
%% integers, of 1,000 operands and of 4,000, takes under eight times the
%% host's count of reductions at four times the operands. A regression
%% test: each operand's first token was found by a walk down the chain to
%% its first operand, and the operands gathered by copying those before
%% each, so the work grew about N times.
chain_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Over = [{Operator, One, Four}
                              || Operator <- ["<>", "|>", "+"],
                                 One <- [format_reductions(chain(Operator, 1000))],
                                 Four <- [format_reductions(chain(Operator, 4000))],
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% A function whose body is a chain of Operator of Count operands after the
%% first, each on a line of its own, as the layout writes it.
chain(Operator, Count) ->
    {Head, Operand} = case Operator of
                          "<>" -> {"fn f() : String =\n    \"0\"",
                                   fun(Index) -> ["\"", integer_to_list(Index), "\""] end};
                          "|>" -> {"fn f(n : Int) : Int =\n    n",
                                   fun(Index) -> ["inc(", integer_to_list(Index), ")"] end};
                          "+" -> {"fn f(n : Int) : Int =\n    n", fun integer_to_list/1}
                      end,
    iolist_to_binary([Head, [["\n        ", Operator, " ", Operand(Index)]
                             || Index <- lists:seq(1, Count)], "\n"]).

%% The reductions of laying out Text.
format_reductions(Text) ->
    {reductions, Before} = erlang:process_info(self(), reductions),
    {ok, _} = ern_format:format(Text),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% report §11.6, its rule for a module's `use`s, beside the blank line
%% after the module's doc block
uses_test() ->
    laid_as(["//! The module.",
             "",
             "use Libsodium.SecretBox",
             "use A.B.C",
             "use Io",
             "",
             "fn f() =",
             "    1"],
            ["//! The module.", "", "", "use Libsodium.SecretBox", "", "", "use A.B.C",
             "use Io", "fn f() = 1"]),
    laid_as(["use A", "use B", "", "fn f() =", "    1"], ["use A use B fn f() = 1"]),
    laid_as(["use A.B"], ["use A", "", ".B"]),
    fixed(["use A.B", "use C"]).

%% report §11.6: every comment among the `use`s stays beside the token it
%% was beside, and no blank line stands between two `use`s around it; a
%% comment directly under the last with a blank line after it stays with
%% the `use`s, and one directly above the first declaration with it
uses_comments_test() ->
    laid_as(["// first",
             "use A.B // trailing",
             "// note",
             "use C.D",
             "/* last */",
             "",
             "// about f",
             "fn f() =",
             "    1"],
            ["// first", "use A.B // trailing", "", "// note", "", "use C.D", "/* last */", "",
             "// about f", "fn f() = 1"]).

%% report §11.6: an Ernest example in a doc block that parses as a module,
%% its `use`s among it, is laid out as one
doc_example_uses_test() ->
    laid_as(["/// Seals.",
             "///",
             "/// ```ernest",
             "/// use Libsodium.SecretBox",
             "/// use A.B",
             "///",
             "/// fn f() =",
             "///     SecretBox.seal(1)",
             "/// ```",
             "fn g() =",
             "    1"],
            ["/// Seals.",
             "///",
             "/// ```ernest",
             "/// use Libsodium.SecretBox",
             "///",
             "/// use A.B",
             "/// fn f() = SecretBox.seal(1)",
             "/// ```",
             "fn g() = 1"]),
    ?assertEqual(<<"```ernest\nuse A.B\n\nfn f() =\n    B.x\n```">>,
                 ern_format:markdown(<<"```ernest\nuse   A.B\nfn f() = B.x\n```">>)).
