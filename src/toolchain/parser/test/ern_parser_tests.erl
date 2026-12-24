%% The parser: the tree each form of Appendix A builds, the spans its nodes
%% carry (report §11.5), and the errors it refuses a text with, with their
%% help lines and whether the shell takes another line (§11.2).
-module(ern_parser_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("parser/include/ern_ast.hrl").
-include_lib("parser/include/ern_fence.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

expression(Text) ->
    {ok, Expr} = ern_parser:parse_expr(Text),
    Expr.

declaration(Text) ->
    {ok, [Declaration]} = ern_parser:parse_string(Text),
    Declaration.

declarations(Text) ->
    {ok, Declarations} = ern_parser:parse_string(Text),
    Declarations.

refusal(Text) ->
    {error, #diagnostic{message = Message}} = ern_parser:parse_string(Text),
    Message.

expression_refusal(Text) ->
    {error, #diagnostic{message = Message}} = ern_parser:parse_expr(Text),
    Message.

help(Text) ->
    {error, #diagnostic{help = Help}} = ern_parser:parse_string(Text),
    Help.

refusal_and_help(Text) ->
    {error, #diagnostic{message = Message, help = Help}} = ern_parser:parse_string(Text),
    {Message, Help}.

expression_help(Text) ->
    {error, #diagnostic{help = Help}} = ern_parser:parse_expr(Text),
    Help.

expression_refusal_and_help(Text) ->
    {error, #diagnostic{message = Message, help = Help}} = ern_parser:parse_expr(Text),
    {Message, Help}.

%% The pattern of a match's one clause.
pattern_of(Text) ->
    #e_match{clauses = [#clause{pattern = Pattern}]} =
        expression("match x { " ++ Text ++ " -> 0 }"),
    Pattern.

%% The type a `let` is annotated with.
type_of(Text) ->
    #let_declaration{annotation = Annotation} = declaration("let x : " ++ Text ++ " = y"),
    Annotation.

is_incomplete_expression(Text) ->
    {error, #diagnostic{incomplete = Incomplete}} = ern_parser:parse_expr(Text),
    Incomplete.

is_incomplete_program(Text) ->
    {error, #diagnostic{incomplete = Incomplete}} = ern_parser:parse_string(Text),
    Incomplete.

%% Where an unfinished expression stopped: the call it stopped within, and
%% what may stand there.
stopped_within(Text) ->
    {error, #diagnostic{incomplete = true, within = Within, expected = Expected}} =
        ern_parser:parse_expr(Text),
    {Within, Expected}.

%%
%% Expressions
%%

%% report §2.5
literals_test() ->
    ?assertMatch(#e_literal{kind = int, value = 42}, expression("42")),
    ?assertMatch(#e_literal{kind = float, value = 1.5}, expression("1.5")),
    ?assertMatch(#e_literal{kind = char, value = $a}, expression("'a'")),
    ?assertMatch(#e_literal{kind = string, value = <<"hi">>}, expression("\"hi\"")),
    ?assertMatch(#e_literal{kind = bool, value = true}, expression("true")).

%% report §2.3, §4.2
names_test() ->
    ?assertMatch(#e_var{namespace = [], name = x}, expression("x")),
    ?assertMatch(#e_var{namespace = ['Net', 'Http'], name = parse}, expression("Net.Http.parse")),
    ?assertMatch(#e_constructor{namespace = [], name = 'None', args = none}, expression("None")),
    ?assertMatch(#e_constructor{namespace = ['Net', 'Http'], name = 'Request',
                                args = {positional, _}},
                 expression("Net.Http.Request(x)")).

%% report §2.6
precedence_test() ->
    ?assertMatch(#e_binop{operator = '+', left = #e_literal{value = 1},
                          right = #e_binop{operator = '*', left = #e_literal{value = 2},
                                           right = #e_literal{value = 3}}},
                 expression("1 + 2 * 3")),
    ?assertMatch(#e_binop{operator = '-', left = #e_binop{operator = '-', left = #e_var{name = a},
                                                          right = #e_var{name = b}},
                          right = #e_var{name = c}},
                 expression("a - b - c")),
    ?assertMatch(#e_binop{operator = '::', left = #e_var{name = a},
                          right = #e_binop{operator = '::', left = #e_var{name = b},
                                           right = #e_var{name = c}}},
                 expression("a :: b :: c")),
    ?assertMatch(#e_binop{operator = '||', left = #e_binop{operator = '&&',
                                                           left = #e_binop{operator = '=='},
                                                           right = #e_var{name = c}},
                          right = #e_var{name = d}},
                 expression("a == b && c || d")),
    ?assertMatch(#e_binop{operator = '::', left = #e_binop{operator = '+'},
                          right = #e_var{name = xs}},
                 expression("1 + 2 :: xs")),
    ?assertMatch(#e_binop{operator = '<>', left = #e_literal{}, right = #e_call{}},
                 expression("\"a\" <> Int.toString(n)")).

%% report §2.6, §5.1
unary_minus_test() ->
    ?assertMatch(#e_negation{expr = #e_literal{value = 1}}, expression("-1")),
    ?assertMatch(#e_negation{expr = #e_call{callee = #e_var{name = f}}}, expression("-f(x)")),
    ?assertMatch(#e_binop{operator = '*', left = #e_negation{}, right = #e_literal{value = 3}},
                 expression("-2 * 3")),
    ?assertMatch(#e_binop{operator = '-', left = #e_var{name = a}, right = #e_negation{}},
                 expression("a - -b")).

%% report §4.8: `!` is prefix negation, and binds like prefix `-`
unary_not_test() ->
    ?assertMatch(#e_not{expr = #e_literal{value = true}}, expression("!true")),
    ?assertMatch(#e_not{expr = #e_call{callee = #e_var{name = f}}}, expression("!f(x)")),
    ?assertMatch(#e_not{expr = #e_binop{operator = '&&'}}, expression("!(a && b)")),
    ?assertMatch(#e_binop{operator = '&&', left = #e_not{}, right = #e_var{name = b}},
                 expression("!a && b")).

%% report §5.2
calls_test() ->
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = []}, expression("f()")),
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_var{name = x}, #e_literal{}]},
                 expression("f(x, 1)")),
    ?assertMatch(#e_call{callee = #e_call{callee = #e_var{name = f}, args = [_]}, args = [_]},
                 expression("f(a)(b)")),
    ?assertMatch(#e_call{callee = #e_var{namespace = ['Address'], name = call}},
                 expression("Address.call(c, fn(r) = Get(reply = r), 1000)")).

%% report §5.7: the pipe binds loosest, below ||, and takes a
%% parenthesized lambda
pipe_precedence_test() ->
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_binop{operator = '+'}]},
                 expression("a + b |> f")),
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_binop{operator = '||'}]},
                 expression("a || b |> f")),
    ?assertMatch(#e_call{callee = #e_lambda{}, args = [#e_var{name = x}]},
                 expression("x |> (fn(y) = y + 1)")).

%% report §5.7
pipe_rewrite_test() ->
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_var{name = x}]},
                 expression("x |> f")),
    ?assertMatch(#e_call{callee = #e_var{name = f},
                         args = [#e_var{name = x}, #e_var{name = a}, #e_var{name = b}]},
                 expression("x |> f(a, b)")),
    ?assertMatch(#e_call{callee = #e_call{callee = #e_var{name = f}, args = [#e_var{name = a}]},
                         args = [#e_var{name = x}, #e_var{name = b}]},
                 expression("x |> f(a)(b)")),
    %% parentheses around the right-hand side change nothing: a
    %% parenthesized call is a call the pipe fills, and a parenthesized
    %% callee is the callee
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_var{name = x}, #e_var{name = a}]},
                 expression("x |> (f(a))")),
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_var{name = x}, #e_var{name = a}]},
                 expression("x |> (f)(a)")),
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = [#e_var{name = x}]},
                 expression("x |> (f)")),
    ?assertMatch(#e_call{callee = #e_var{name = c},
                         args = [#e_call{callee = #e_var{name = b}, args = [#e_var{name = a}]}]},
                 expression("a |> b |> c")).

%% report §5.7: a pipe in parentheses is no call, and the outer pipe does
%% not fill it: its value is applied, in the order §5.1 gives; a call whose
%% callee is such a pipe is filled as any call is. A regression test, of
%% the fill the parser made of it, `f(x, a)`
pipe_into_pipe_test() ->
    ?assertMatch(#e_call{pipe = true, args = [#e_var{name = x}],
                         callee = #e_call{pipe = true, callee = #e_var{name = f},
                                          args = [#e_var{name = a}]}},
                 expression("x |> (a |> f)")),
    ?assertMatch(#e_call{pipe = true, args = [#e_var{name = x}],
                         callee = #e_call{pipe = true, callee = #e_var{name = f},
                                          args = [#e_var{name = a}, #e_var{name = b}]}},
                 expression("x |> ((a |> f(b)))")),
    ?assertMatch(#e_call{pipe = true, args = [#e_var{name = x}, #e_var{name = c}],
                         callee = #e_call{pipe = true, callee = #e_var{name = f},
                                          args = [#e_var{name = a}]}},
                 expression("x |> (a |> f)(c)")).

%% report §5.7: a parenthesized right-hand side is parsed once, each
%% level's pipe a value the one outside it applies. A regression test: the
%% check parsed it twice at every level, so that nesting took exponential
%% time, two seconds at a depth of 22.
pipe_nesting_test_() ->
    {timeout, 5,
     fun() ->
         Source = lists:duplicate(40, "x |> (") ++ "x" ++ lists:duplicate(40, ")"),
         ?assertEqual(40, applications(expression(lists:flatten(Source))))
     end}.

applications(#e_call{pipe = true, callee = Callee, args = [#e_var{name = x}]}) ->
    1 + applications(Callee);
applications(#e_var{name = x}) ->
    0.

%% report §5.1, §5.7: the call a pipe writes is marked, so that x is
%% evaluated before a computed callee; a written call is not
pipe_marks_call_test() ->
    ?assertMatch(#e_call{pipe = true, callee = #e_call{pipe = false}}, expression("x |> f(a)(b)")),
    ?assertMatch(#e_call{pipe = true}, expression("x |> (f(a))")),
    ?assertMatch(#e_call{pipe = true}, expression("x |> f")),
    ?assertMatch(#e_call{pipe = false}, expression("f(x, a)")).

%% report §3.5, Appendix A: `.` and an ident after a primary select a
%% field, chained and after a call; an uppercase first segment still
%% begins a qualified name
field_selection_test() ->
    ?assertMatch(#e_selection{expr = #e_var{name = s}, field = upper}, expression("s.upper")),
    ?assertMatch(#e_selection{expr = #e_selection{expr = #e_var{name = s}, field = at}, field = x},
                 expression("s.at.x")),
    ?assertMatch(#e_selection{expr = #e_call{}, field = y}, expression("f(1).y")),
    ?assertMatch(#e_selection{expr = #e_var{namespace = ['Stack'], name = empty}, field = items},
                 expression("Stack.empty.items")),
    ?assertMatch(#e_binop{operator = '+', left = #e_selection{}, right = #e_selection{}},
                 expression("p.x + p.y")).

%% report §5.6
constructors_test() ->
    ?assertMatch(#e_constructor{name = 'Some', args = {positional, #e_literal{value = 5}}},
                 expression("Some(5)")),
    ?assertMatch(#e_constructor{name = 'Person', base = undefined,
                                args = {named, [#field_set{name = name, expr = #e_literal{}},
                                                #field_set{name = age, expr = #e_literal{}}]}},
                 expression("Person(name = \"A\", age = 30)")),
    ?assertMatch(#e_constructor{name = 'Person', base = #e_var{name = p},
                                args = {named, [#field_set{name = age}]}},
                 expression("Person(..p, age = 31)")),
    ?assertMatch(#e_constructor{name = 'Some', args = {positional, #e_var{name = x}}},
                 expression("Some(x)")).

%% report §3.2, §3.3
tuples_lists_test() ->
    ?assertMatch(#e_tuple{elements = [#e_literal{}, #e_literal{}]}, expression("#(1, 2)")),
    %% a tuple has two components or more, as a value, a type and a pattern,
    %% which a `)` after one says; report §11.5: any other token there is
    %% refused as what stands in the `)`'s place. A regression test: `#(a; 1)`
    %% was told it had one component
    ?assertEqual("a tuple has two components or more", expression_refusal("#(1)")),
    ?assertEqual("a tuple has two components or more", refusal("fn f(x : #(Int)) : Int = 1")),
    ?assertEqual("a tuple has two components or more",
                 refusal("fn f(x : Int) : Int = match x { #(y) -> y }")),
    ?assertEqual("expected `,` or `)` instead of `;`", expression_refusal("#(a; 1)")),
    ?assertEqual("expected `,` or `)` instead of `;`", refusal("fn f(x : #(Int; Int)) : Int = 1")),
    ?assertEqual("expected `,` or `)` instead of `=`",
                 refusal("fn f(x : Int) : Int = match x { #(y = 1) -> y }")),
    ?assertMatch(#e_list{elements = []}, expression("[]")),
    ?assertMatch(#e_list{elements = [#e_literal{}, #e_literal{}, #e_literal{}]},
                 expression("[1, 2, 3]")).

%% report Appendix A
parens_produce_no_node_test() ->
    ?assertMatch(#e_binop{operator = '*', left = #e_binop{operator = '+'}, right = #e_literal{}},
                 expression("(1 + 2) * 3")),
    ?assertMatch(#e_var{name = x}, expression("((x))")).

%% report §5.4
block_test() ->
    ?assertMatch(#e_block{statements = [#binding{pattern = #p_var{name = x}, operator = '=',
                                                 expr = #e_literal{value = 5}},
                                        #binding{pattern = #p_tuple{}, operator = '<-',
                                                 annotation = undefined},
                                        #binding{pattern = #p_var{name = m},
                                                 annotation = #t_named{name = 'Map'}},
                                        #fn_declaration{name = helper, params = [_]},
                                        #e_call{}]},
                 expression("{ let x = 5; let #(a, b) <- f(x);"
                            " let m : Map(String, Int) = Map.empty;"
                            " fn helper(y) = y; helper(x) }")),
    ?assertMatch(#e_block{statements = [#e_lambda{}, #e_var{}]},
                 expression("{ fn(x) = x; y }")).

%% report §4.5, Appendix A's Return: a result annotation is written `: T`
%% in a declaration, a foreign one and a lambda, and a `->` after the
%% parameters is refused (an_arrow_after_the_parameters_test); a function
%% type keeps its arrow, and a `receiving` after one is the type's
result_annotation_test() ->
    ?assertMatch([#fn_declaration{result_type = #t_named{name = 'Int'}}],
                 declarations("fn f(x : Int) : Int = x")),
    ?assertMatch([#foreign_fn_declaration{result_type = #t_named{name = 'Int'}}],
                 declarations("foreign fn g() : Int = \"m:g/0\"")),
    ?assertMatch(#e_lambda{result_type = #t_named{name = 'Int'}}, expression("fn(x) : Int = x")),
    ?assertMatch([#fn_declaration{result_type = #t_fn{effect = #t_named{name = 'M'}},
                                  effect = undefined}],
                 declarations("fn f() : (Int) -> Int receiving M = g")),
    ?assertMatch([#fn_declaration{result_type = #t_fn{effect = undefined},
                                  effect = #t_named{name = 'M'}}],
                 declarations("fn f() : ((Int) -> Int) receiving M = g")),
    %% Appendix A: a second `receiving` after a function type's own is
    %% refused, the function's mailbox type written around the type in
    %% parentheses. A regression test: `(A) -> B receiving M receiving N`
    %% was a second spelling of it
    ?assertEqual("a second `receiving` after a function type's own",
                 refusal("fn f() : (Int) -> Int receiving M receiving N = g")),
    ?assertEqual("a second `receiving` after a function type's own",
                 expression_refusal("fn() : (Int) -> Int receiving M receiving N = g")),
    ?assertMatch([#fn_declaration{result_type = #t_fn{effect = #t_named{name = 'M'}},
                                  effect = #t_named{name = 'N'}}],
                 declarations("fn f() : ((Int) -> Int receiving M) receiving N = g")),
    %% and in a function type's own result alike
    ?assertEqual("a second `receiving` after a function type's own",
                 refusal("fn f(g : () -> (Int) -> Int receiving M receiving N) = g")),
    [#fn_declaration{params = [#param{annotation = #t_fn{result_type = Result,
                                                         effect = #t_named{name = 'N'}}}]}] =
        declarations("fn f(g : () -> ((Int) -> Int receiving M) receiving N) = g"),
    ?assertMatch(#t_fn{effect = #t_named{name = 'M'}}, Result),
    %% a parenthesized `receiving`'s type is no parenthesis around the function type
    ?assertEqual("a second `receiving` after a function type's own",
                 refusal("fn f() : (Int) -> Int receiving (M) receiving N = g")).

%% report §2.4, §11.5: a reserved word where a name, a type or a pattern
%% stands is said to be reserved and to name nothing, `true` and `false`
%% among them; elsewhere it is called one. A regression test: the message
%% named the word alone, and a reader took it for a name, and then said
%% what was expected but not that the word names nothing
reserved_word_named_test() ->
    Reserved = fun(Word) -> "`" ++ Word ++ "` is a reserved word, and names nothing" end,
    ?assertEqual(Reserved("match"), refusal("let match = 1")),
    ?assertEqual(Reserved("as"), refusal("fn f(as : Int) = 1")),
    ?assertEqual(Reserved("true"), refusal("let true = 1")),
    ?assertEqual(Reserved("when"), refusal("type T = T(when : Int)")),
    ?assertEqual(Reserved("after"), refusal("fn f(x : Int) : Int = match x { y as after -> 1 }")),
    ?assertEqual(Reserved("after"), refusal("fn f() : Int = List.after")),
    ?assertEqual(Reserved("else"), refusal("type else = A")),
    ?assertEqual(Reserved("after"), refusal("fn f(p : Int) : Int = p.after")),
    ?assertEqual("expected `type` or `fn` after `foreign` instead of the reserved word `let`",
                 refusal("foreign let x = 1")).

%% report §5.3
lambda_test() ->
    ?assertMatch(#e_lambda{params = [#param{pattern = #p_var{name = x}, annotation = undefined}],
                           result_type = undefined, effect = undefined,
                           body = #e_binop{operator = '+'}},
                 expression("fn(x) = x + 1")),
    ?assertMatch(#e_lambda{params = [], result_type = #t_named{name = 'Unit'},
                           effect = #t_named{name = 'Never'}, body = #e_constructor{name = 'Unit'}},
                 expression("fn() : Unit receiving Never = Unit")),
    %% the body extends to the enclosing delimiter
    ?assertMatch(#e_call{args = [#e_var{}, #e_lambda{body = #e_binop{operator = '+'}}]},
                 expression("List.map(xs, fn(x) = x + 1)")),
    ?assertMatch(#e_call{args = [#e_var{}, #e_lambda{body = #e_call{}}, #e_literal{}]},
                 expression("f(a, fn(r) = g(r), 1)")).

%% report §5.8
if_test() ->
    ?assertMatch(#e_if{condition = #e_binop{operator = '=='}, then_branch = #e_literal{},
                       else_branch = #e_binop{operator = '+'}},
                 expression("if n == 0 then 1 else n + 1")),
    ?assertMatch(#e_if{else_branch = #e_block{}}, expression("if c then a else { b }")).

%% report §5.9
match_test() ->
    ?assertMatch(#e_match{scrutinee = #e_var{name = xs},
                          clauses = [#clause{pattern = #p_list{elements = []}, guard = undefined,
                                             body = #e_literal{}},
                                     #clause{pattern = #p_cons{}, guard = #e_binop{operator = '>'},
                                             body = #e_var{}},
                                     #clause{pattern = #p_wildcard{}}]},
                 expression("match xs { [] -> 0 | h :: _ when h > 0 -> h | _ -> 1 }")),
    ?assertMatch(#e_match{clauses = [#clause{body = #e_match{}}, #clause{}]},
                 expression("match a { Some(b) -> match b { 1 -> x | _ -> y } | None -> z }")).

%% report §2.2: a doc block attaches to a declaration, to a constructor
%% above it or above its `|`, to a field, and a `//!` block to the module;
%% elsewhere it is an error
doc_attachment_test() ->
    Source = <<"//! The module.\n\n/// T.\ntype T =\n    /// A.\n    A(\n    /// f.\n"
               "    x : Int)\n    /// B.\n  | B\n/// S.\nabstract type S = S(Int)\n">>,
    {ok, Declarations} = ern_parser:parse_string(Source),
    ?assertMatch([#module_doc{text = <<"The module.">>},
                  #type_declaration{doc = <<"T.">>,
                                    constructors =
                                        [#constructor{doc = <<"A.">>,
                                                      fields = {named, [#field{doc = <<"f.">>}]}},
                                         #constructor{doc = <<"B.">>}]},
                  #abstract_declaration{doc = <<"S.">>}],
                 Declarations),
    ?assertMatch({error, #diagnostic{message = "a doc block documents nothing here"}},
                 ern_parser:parse_string(<<"fn f() = {\n    /// stray\n    1\n}\n">>)).

%% report §11.4: a heading in the module's doc block is of level two or
%% deeper, and in a declaration's, a constructor's or a field's of level
%% three or deeper; one above is an error at its `///` or `//!` line, and a
%% heading in fenced code is code. A regression test: a declaration's `#`
%% became a section of the manual page
doc_heading_level_test() ->
    Module = "//! The module.\n//!\n//! # Wrong\n\nfn f() = 1\n",
    ?assertMatch({error, #diagnostic{span = {3, 1, {3, 4}}, help = "write it `##`" ++ _}},
                 ern_parser:parse_string(list_to_binary(Module))),
    Declaration = "fn g() = 1\n\n/// F.\n///\n/// ## Wrong\nfn f() = 1\n",
    ?assertMatch({error, #diagnostic{span = {5, 1, _}, help = "write it `###`" ++ _}},
                 ern_parser:parse_string(list_to_binary(Declaration))),
    Fine = "//! The module.\n//!\n//! ## Examples\n//!\n//! ```\n//! # a comment\n//! ```\n\n"
           "/// F.\n///\n/// ### Errors\nfn f() = 1\n",
    ?assertMatch({ok, _}, ern_parser:parse_string(list_to_binary(Fine))).

%% report §11.4, §2.2: a heading's line is its own, whatever blank lines
%% and comments stand among the block's lines before it, and its column
%% its `///`'s or its `//!`'s
shallow_heading_across_blank_lines_test() ->
    Module = "//! The module.\n\n// a note\n  //! # Wrong\n",
    ?assertMatch({error, #diagnostic{code = 'shallow-heading', span = {4, 3, {4, 6}}}},
                 ern_parser:parse_string(list_to_binary(Module))),
    Declaration = "/// F.\n\n/// ```\n\n/// # code\n/// ```\n\n/// ## Wrong\nfn f() = 1\n",
    ?assertMatch({error, #diagnostic{code = 'shallow-heading', span = {8, 1, _}}},
                 ern_parser:parse_string(list_to_binary(Declaration))).

%% report §2.2: the one reader of a doc block's fenced code, CommonMark's:
%% a fence of three or more backticks or tildes after up to three spaces,
%% its info string's first word its language, its content's lines without
%% as many spaces as the fence had, up to a closing fence of its character
%% at least as long, before nothing but spaces, or up to the text's end; a
%% backtick in a backtick fence's info string, four spaces before it, or a
%% shorter closing fence, makes none. A regression test, written after the
%% code: three readers disagreed, one a pattern of three backticks alone
fenced_test() ->
    Lines = fun(Text) -> binary:split(Text, <<"\n">>, [global]) end,
    ?assertMatch([<<"a">>,
                  #fence{language = <<"ernest">>, indent = 2,
                         lines = [<<"   x">>, <<"y">>, <<"  ```">>], closing = <<"  ````  ">>,
                         content = [<<" x">>, <<"y">>, <<"```">>]},
                  <<"b">>],
                 ern_parser:fenced(Lines(<<"a\n  ````ernest  more\n   x\ny\n  ```\n"
                                           "  ````  \nb">>))),
    ?assertMatch([#fence{language = <<"ernest">>, lines = [<<"x">>, <<"```">>],
                         closing = <<"~~~">>}],
                 ern_parser:fenced(Lines(<<"~~~ernest\nx\n```\n~~~">>))),
    ?assertEqual([<<"```ernest`">>, <<"    ```ernest">>, <<"``ernest">>],
                 ern_parser:fenced(Lines(<<"```ernest`\n    ```ernest\n``ernest">>))),
    ?assertMatch([#fence{language = <<>>, lines = [<<"x">>], closing = none}],
                 ern_parser:fenced(Lines(<<"```\nx">>))),
    %% the lines a block takes, its fences and its content
    ?assertEqual([3, 2], [ern_parser:line_count(Fence)
                          || Fence <- ern_parser:fenced(Lines(<<"a\n```\nx\n```\nb\n```\ny">>)),
                             is_record(Fence, fence)]).

%% report §5.9: a clause lists one or more patterns separated by `or`
or_pattern_test() ->
    ?assertMatch(#e_match{clauses = [#clause{pattern =
                                                 #p_or{alternatives =
                                                           [#p_constructor{name = 'A'},
                                                            #p_constructor{name = 'B'}]},
                                             body = #e_literal{}},
                                     #clause{pattern = #p_constructor{name = 'C'},
                                             guard = #e_literal{}}]},
                 expression("match x { A or B -> 1 | C when true -> 2 }")),
    ?assertMatch(#e_receive{clauses = [#clause{pattern = #p_or{alternatives = [_, _, _]}}]},
                 expression("receive { A or B or C -> 1 }")).

%% report §5.10, §11.5: an `or` inside a pattern is refused at the
%% alternatives it joins, and in a clause the help writes the clause's
%% alternatives out whole, a literal, a pun and `as` as written, and a
%% size as a help writes an argument; a `let` and a parameter take no `or`,
%% and have no help. A regression test, written after the code. Report
%% §2.1: a literal is written as Ernest writes it, a bidirectional control
%% and a separator as `\u{...}`.
or_inside_a_pattern_test() ->
    Refused = "an `or` stands between a clause's whole patterns",
    ?assertMatch({error, #diagnostic{message = Refused, span = {1, 13, {1, 26}}}},
                 ern_parser:parse_expr("match x { #(Paste or Load, _) -> 0 }")),
    Clause = fun(Patterns) ->
                 expression_refusal_and_help("match x { " ++ Patterns ++ " -> 0 }")
             end,
    Help = fun(Text) -> "write the clause's alternatives out: `" ++ Text ++ "`" end,
    ?assertEqual({Refused, Help("#(Paste, _) or #(Load, _)")}, Clause("#(Paste or Load, _)")),
    ?assertEqual({Refused, Help("[1, 3] or [2, 3] or []")}, Clause("[1 or 2, 3] or []")),
    ?assertEqual({Refused, Help("Some(\"a\\n\" as s) or Some('b' as s)")},
                 Clause("Some(\"a\\n\" as s or 'b' as s)")),
    ?assertEqual({Refused, Help("Some(\"a\\u{202E}b\") or Some('\\u{2028}')")},
                 Clause("Some(\"a\\u{202e}b\" or '\\u{2028}')")),
    ?assertEqual({Refused, Help("P(=x, y = -1) or P(=x, y = 2.5)")},
                 Clause("P(=x, y = -1 or 2.5)")),
    ?assertEqual({Refused, Help("#(A, C) as t or #(A, D) as t or #(B, C) as t or #(B, D) as t")},
                 Clause("#(A or B, C or D) as t")),
    ?assertEqual({Refused, Help("Some(x :: rest) or Some([])")}, Clause("Some(x :: rest or [])")),
    ?assertEqual({Refused, Help("<<0:size(n)-big, _:bytes>> or <<1:size(n)-big, _:bytes>>")},
                 Clause("<<0 or 1:size(n)-big, _:bytes>>")),
    ?assertEqual({Refused, Help("<<0:size(-n)>> or <<1:size(-n)>>")},
                 Clause("<<0 or 1:size(-n)>>")),
    ?assertEqual({Refused, Help("<<0:size(p.n)>> or <<1:size(p.n)>>")},
                 Clause("<<0 or 1:size(p.n)>>")),
    ?assertEqual({Refused, undefined}, refusal_and_help("fn f(x) = { let #(a or b, c) = x; c }")),
    ?assertEqual({Refused, undefined}, refusal_and_help("fn f(#(a or b, c)) = c")).

%% report §6.3
receive_test() ->
    ?assertMatch(#e_receive{clauses = [#clause{pattern = #p_constructor{name = 'Inc'}},
                                       #clause{pattern = #p_constructor{name = 'Get'}}],
                            'after' = undefined},
                 expression("receive { Inc(k) -> counter(n + k) | Get(reply = r) -> counter(n) }")),
    ?assertMatch(#e_receive{clauses = [#clause{}],
                            'after' = #after_clause{timeout = #e_literal{value = 1000},
                                                    body = #e_constructor{name = 'None'}}},
                 expression("receive { Data(n) -> Some(n) | after 1000 -> None }")),
    ?assertMatch(#e_receive{clauses = [#clause{}],
                            'after' = #after_clause{timeout = #e_literal{value = 0}}},
                 expression("receive { _ -> hello | after 0 -> world }")).

%% report §6.3, Appendix A, §11.5: a `receive` has a pattern clause, so one
%% with an `after` clause alone is refused at the `after`, naming the wait
%% for a time over the `after`'s time as a help writes it, a literal, a `-`
%% before it or not, a name or a field's selection, and `...` otherwise, in
%% an expression as in a declaration
receive_takes_a_message_test() ->
    Refusal = fun(Time) ->
                      {"a `receive` takes a message",
                       "to wait a time, write `Clock.sleep(" ++ Time ++ ")`"}
              end,
    ?assertEqual(Refusal("0"), expression_refusal_and_help("receive { after 0 -> world }")),
    ?assertEqual(Refusal("1000"),
                 refusal_and_help("fn a() : Int receiving Int = receive { after 1000 -> 0 }")),
    ?assertMatch({error, #diagnostic{message = "a `receive` takes a message",
                                     help = "to wait a time, write `Clock.sleep(100)`",
                                     span = {3, 9, _}}},
                 ern_parser:parse_string("fn f() : Unit = {\n    receive {\n"
                                         "        after 100 -> Unit\n    }\n}\n")),
    ?assertEqual(Refusal("ms"),
                 refusal_and_help("fn f(ms : Int) : Unit = receive { after ms -> Unit }")),
    ?assertEqual(Refusal("2.5"), expression_refusal_and_help("receive { after 2.5 -> world }")),
    ?assertEqual(Refusal("-5"), expression_refusal_and_help("receive { after -5 -> world }")),
    ?assertEqual(Refusal("state.ms"),
                 refusal_and_help("fn f(state : State) : Unit ="
                                  " receive { after state.ms -> Unit }")),
    ?assertEqual(Refusal("..."),
                 refusal_and_help("fn f(ms : Int) : Unit = receive { after ms * 2 -> Unit }")).

%% report §6.3, Appendix A: the `after` clause of a `receive` comes last, so
%% one a clause follows is refused at the `after` for its place, first or
%% between two clauses; report §11.5: one a pattern clause follows has the
%% help that moves it after them, and one a second `after` clause follows,
%% already after them, has none. A regression test: the first of two `after`
%% clauses was told to move after the pattern clauses, where it stood
after_clause_comes_last_test() ->
    Refusal = {"the `after` clause of a `receive` comes last",
               "move it after the pattern clauses"},
    ?assertEqual(Refusal,
                 expression_refusal_and_help("receive { after 5 -> Unit | x -> Unit }")),
    ?assertEqual(Refusal,
                 expression_refusal_and_help("receive { x -> 1 | after 5 -> 2 | y -> 3 }")),
    ?assertEqual(Refusal,
                 refusal_and_help("fn a() : Int receiving Int ="
                                  " receive { after 1000 -> 0 | n -> n }")),
    ?assertMatch({error, #diagnostic{span = {2, 5, _}}},
                 ern_parser:parse_string("fn f() : Unit = receive {\n    after 5 -> Unit\n"
                                         "  | x -> Unit\n}\n")),
    ?assertMatch({error, #diagnostic{message = "the `after` clause of a `receive` comes last",
                                     help = undefined, span = {1, 49, _}}},
                 ern_parser:parse_string("fn a() : Int receiving Int = receive { n -> n"
                                         " | after 1000 -> 0 | after 2000 -> 1 }")).

%% report §3.1, §3.5: a constructor's several positional fields parse,
%% with where the first `,` stands, for the checker, which tells a type
%% applied from them and refuses the rest (ern_typecheck_tests). A
%% regression test: the parser refused them first, so `type Alias =
%% Either(String, Int)` was told only of the fields
several_positional_fields_test() ->
    ?assertMatch({ok, [#type_declaration{
                           constructors = [#constructor{
                                              name = 'Vec',
                                              fields = {positionals,
                                                        [#t_named{name = 'Float'},
                                                         #t_named{name = 'Float'}],
                                                        {1, 21, _}}}]}]},
                 ern_parser:parse_string("type Vec = Vec(Float, Float)")),
    ?assertMatch({ok, [#type_declaration{
                           constructors = [#constructor{name = 'Dot'},
                                           #constructor{fields = {positionals, [_, _, _], _}}]}]},
                 ern_parser:parse_string("type Shape = Dot | Box(Int, Int, Int)")).

%% report §3.12, Appendix A: `type alias Name(a) = Type` parses to an alias
%% declaration whose body is a type, exported, abstract for the checker to
%% refuse, and with no parameter; report §2.4: `alias` is a word after
%% `type` alone, and an identifier elsewhere; report §11.2: the head alone
%% is no whole declaration; report §11.5: `derives` after its body is
%% refused at `derives`
alias_declaration_test() ->
    ?assertMatch({ok, [#alias_declaration{name = 'Pair', params = [a], export = true,
                                          body = #t_tuple{elements = [#t_var{name = a},
                                                                      #t_var{name = a}]},
                                          name_span = {1, 19, _}}]},
                 ern_parser:parse_string("export type alias Pair(a) = #(a, a)")),
    ?assertMatch({ok, [#alias_declaration{name = 'Step', params = [], body = #t_fn{}}]},
                 ern_parser:parse_string("type alias Step = (Int) -> Int")),
    ?assertMatch({ok, [#abstract_declaration{declaration = #alias_declaration{name = 'Q'}}]},
                 ern_parser:parse_string("abstract type alias Q = Int")),
    ?assertMatch({ok, [#let_declaration{name = alias}]}, ern_parser:parse_string("let alias = 1")),
    ?assertMatch({ok, [#type_declaration{name = 'Alias'}]},
                 ern_parser:parse_string("type Alias = Alias(Int)")),
    ?assertMatch({error, #diagnostic{incomplete = true}}, ern_parser:parse_string("type alias P")),
    ?assertMatch({error, #diagnostic{message = "`derives` follows a type's constructors, and the"
                                               " alias Mat3 has none",
                                     span = {1, 23, _}}},
                 ern_parser:parse_string("type alias Mat3 = Int derives compare")).

%% report §5.10: a constructor pattern that holds more than one pattern
%% naming no field, `V(p, q)`, which Appendix A does not derive, is read,
%% each an Appendix A pattern, and handed on whole for the checker, which
%% refuses it by the constructor's fields (ern_typecheck_tests); an `or`
%% among them is refused as one inside any pattern is. A field pattern
%% after a positional one and a trailing `,` are refused as what stands
%% where the patterns are read. One positional field, named fields and two
%% constructors side by side parse. A regression test: the parser refused
%% the `,` with a help naming the fields `x` and `y`, which `Down` has not
several_positional_patterns_test() ->
    ?assertMatch(#p_constructor{name = 'Down',
                                args = {positionals, [#p_wildcard{}, #p_wildcard{}]}},
                 pattern_of("Down(_, _)")),
    ?assertMatch(#p_tuple{elements = [#p_constructor{namespace = ['Geo'], name = 'Circle',
                                                     args = {positionals,
                                                             [#p_var{name = a},
                                                              #p_constructor{name = 'Some'},
                                                              #p_tuple{}]}},
                                      #p_var{name = d}]},
                 pattern_of("#(Geo.Circle(a, Some(b), #(c, _)), d)")),
    ?assertEqual({"an `or` stands between a clause's whole patterns",
                  "write the clause's alternatives out: `Down(p, A) or Down(p, B)`"},
                 expression_refusal_and_help("match m { Down(p, A or B) -> 0 }")),
    ?assertMatch({error, #diagnostic{span = {1, 26, _},
                                     message = "expected `,` or `)` instead of `=`",
                                     help = undefined}},
                 ern_parser:parse_expr("match m { Down(p, reason = r) -> 0 }")),
    ?assertMatch({error, #diagnostic{span = {1, 18, _},
                                     message = "expected a pattern instead of `)`",
                                     help = undefined}},
                 ern_parser:parse_expr("match m { Some(p,) -> 0 }")),
    ?assertMatch(#p_constructor{args = {positional, #p_var{name = x}}}, pattern_of("A(x)")),
    ?assertMatch(#p_constructor{args = {named, [_, _]}}, pattern_of("A(x = a, y = b)")),
    ?assertMatch(#p_tuple{elements = [#p_constructor{name = 'A'}, #p_constructor{name = 'B'}]},
                 pattern_of("#(A(x), B(y))")).

%% report §2.4: `receiving` is an identifier outside its place, a
%% variable, a function's and a `let`'s name, a parameter, a record's
%% field, selected, given, punned and matched, a pattern's variable, a
%% type variable, a hole's name and a block's local
words_read_by_position_as_names_test() ->
    Word = receiving,
    Text = atom_to_list(Word),
    ?assertMatch(#e_var{name = Word}, expression(Text)),
    ?assertMatch(#fn_declaration{name = Word, params = [#param{pattern = #p_var{name = Word}}],
                                 body = #e_var{name = Word}},
                 declaration("fn " ++ Text ++ "(" ++ Text ++ " : Int) : Int = " ++ Text)),
    ?assertMatch(#let_declaration{name = Word}, declaration("let " ++ Text ++ " = 1")),
    ?assertMatch(#type_declaration{
                    constructors = [#constructor{fields = {named, [#field{name = Word}]}}]},
                 declaration("type Event = Event(" ++ Text ++ " : String)")),
    ?assertMatch(#e_selection{field = Word}, expression("e." ++ Text)),
    ?assertMatch(#e_constructor{args = {named, [#field_set{name = Word, expr = #e_literal{}}]}},
                 expression("Event(" ++ Text ++ " = \"click\")")),
    ?assertMatch(#e_constructor{args = {named, [#field_set{name = Word,
                                                           expr = #e_var{name = Word}}]}},
                 expression("Event(=" ++ Text ++ ")")),
    ?assertMatch(#p_constructor{args = {named, [#field_pattern{name = Word,
                                                               pattern = #p_var{name = t}}]}},
                 pattern_of("Event(" ++ Text ++ " = t)")),
    ?assertMatch(#p_var{name = Word}, pattern_of(Text)),
    ?assertMatch(#t_named{args = [#t_var{name = Word}]}, type_of("List(" ++ Text ++ ")")),
    ?assertMatch(#e_interpolation{parts = [#e_var{name = Word}]},
                 expression("\"\\{" ++ Text ++ "}\"")),
    ?assertMatch(#e_interpolation{parts = [#e_selection{field = Word}]},
                 expression("\"\\{r." ++ Text ++ "}\"")),
    ?assertMatch(#e_block{statements = [#binding{pattern = #p_var{name = Word}},
                                        #e_var{name = Word}]},
                 expression("{ let " ++ Text ++ " = 1; " ++ Text ++ " }")),
    %% a type variable named `receiving` in a result type and as the
    %% mailbox type after the word
    ?assertMatch(#fn_declaration{result_type = #t_var{name = receiving},
                                 effect = #t_var{name = receiving}},
                 declaration("fn f(x : receiving) : receiving receiving receiving = x")),
    ?assertMatch(#t_fn{result_type = #t_var{name = receiving}, effect = #t_var{name = m}},
                 type_of("(m) -> receiving receiving m")),
    ?assertMatch(#type_declaration{params = [t, receiving]},
                 declaration("type Box(t, receiving) = Box(t, receiving)")).

%% report §2.4: `type`, `export`, `abstract` and `foreign` are reserved
%% words, and where a name, a field's name, a type variable or a pattern
%% stands each is refused as reserved, `record.type` among them, with no
%% help, since no declaration may follow it there
words_reserved_again_test() ->
    [begin
         Reserved = {"`" ++ Word ++ "` is a reserved word, and names nothing", undefined},
         ?assertEqual(Reserved, expression_refusal_and_help("record." ++ Word)),
         ?assertEqual(Reserved, expression_refusal_and_help("f(record." ++ Word ++ ")")),
         ?assertEqual(Reserved, refusal_and_help("let " ++ Word ++ " = 1")),
         ?assertEqual(Reserved, refusal_and_help("fn " ++ Word ++ "() = 1")),
         ?assertEqual(Reserved, refusal_and_help("fn f(" ++ Word ++ " : Int) = 1")),
         ?assertEqual(Reserved, refusal_and_help("type Event = Event(" ++ Word
                                                 ++ " : String)")),
         ?assertEqual({"expected an expression instead of the reserved word `" ++ Word ++ "`",
                       undefined},
                      expression_refusal_and_help("Event(" ++ Word ++ " = 1)")),
         ?assertEqual(Reserved, refusal_and_help("type Box(" ++ Word ++ ") = Box(Int)")),
         ?assertEqual(Reserved, expression_refusal_and_help("\"\\{" ++ Word ++ "}\"")),
         ?assertEqual(Reserved, expression_refusal_and_help("\"\\{r." ++ Word ++ "}\"")),
         ?assertEqual(Reserved,
                      expression_refusal_and_help("match x { " ++ Word ++ " -> 0 }")),
         ?assertEqual({"expected an expression instead of the reserved word `" ++ Word ++ "`",
                       undefined},
                      expression_refusal_and_help(Word))
     end || Word <- ["type", "export", "abstract", "foreign"]].

%% report §2.4, Appendix A: `export`, `type`, `abstract` and `foreign` are
%% read at the start of each declaration they begin, `alias` after `type`,
%% and `receiving` after a function type's result and a result annotation
words_read_at_their_places_test() ->
    ?assertMatch([#type_declaration{export = true, name = 'T'},
                  #abstract_declaration{export = true,
                                        declaration = #type_declaration{name = 'S'}},
                  #alias_declaration{export = true, name = 'P'},
                  #abstract_declaration{declaration = #alias_declaration{name = 'Q'}},
                  #foreign_type_declaration{export = true, name = 'Pid'},
                  #foreign_fn_declaration{export = true, name = self},
                  #fn_declaration{export = true, name = f,
                                  effect = #t_named{name = 'M'},
                                  params = [#param{annotation = #t_fn{effect = #t_var{name = m}}}]},
                  #let_declaration{export = true, name = x}],
                 declarations("export type T = T\n"
                              "export abstract type S = S(Int)\n"
                              "export type alias P = Int\n"
                              "abstract type alias Q = Int\n"
                              "export foreign type Pid\n"
                              "export foreign fn self() : Pid = \"erlang:self/0\"\n"
                              "export fn f(g : (Int) -> Int receiving m) : Int receiving M = 1\n"
                              "export let x = 1\n")).

%% report §2.4, Appendix A, §2.1: a declaration whose body ends in an
%% expression ends there, and `type`, `export`, `abstract` or `foreign`
%% after it begins the next declaration, on its line or the next alike, a
%% doc block above it among them
words_after_a_body_test() ->
    Source = ["fn f() = x", "type T = T", "let a = g(1)", "export fn h() = 1",
              "fn i() = y", "abstract type S = S(Int)", "fn j() = 1", "foreign type Pid",
              "let b = z", "foreign fn self() : Pid = \"erlang:self/0\"",
              "fn k(kind : Int) = kind", "type alias A = Int"],
    [?assertMatch([#fn_declaration{body = #e_var{name = x}}, #type_declaration{name = 'T'},
                   #let_declaration{body = #e_call{}}, #fn_declaration{export = true},
                   #fn_declaration{body = #e_var{name = y}}, #abstract_declaration{},
                   #fn_declaration{body = #e_literal{}}, #foreign_type_declaration{},
                   #let_declaration{body = #e_var{name = z}}, #foreign_fn_declaration{},
                   #fn_declaration{body = #e_var{name = kind}},
                   #alias_declaration{name = 'A'}],
                  declarations(lists:join(Gap, Source)))
     || Gap <- [" ", "\n"]],
    ?assertMatch([#fn_declaration{body = #e_var{name = x}},
                  #type_declaration{doc = <<"T.">>, name = 'T'},
                  #fn_declaration{body = #e_var{name = y}},
                  #fn_declaration{doc = <<"Exported.">>, export = true},
                  #fn_declaration{body = #e_literal{}},
                  #abstract_declaration{doc = <<"S.">>},
                  #let_declaration{body = #e_var{name = z}},
                  #foreign_type_declaration{doc = <<"Pid.">>}],
                 declarations("fn f() = x\n/// T.\ntype T = T\n"
                              "fn g() = y\n/// Exported.\nexport fn h() = 1\n"
                              "fn i() = 1\n/// S.\nabstract type S = S(Int)\n"
                              "let a = z\n/// Pid.\nforeign type Pid\n")).

%% report §11.5, §5.4: `type`, `export`, `abstract` or `foreign` in a
%% block, where a statement begins or straight after a statement, has the
%% help that a block declares a `fn` or a `let`, the word as written, on
%% one line and across lines alike; anywhere else after an expression,
%% inside a bracket among them, the word is refused with no help
a_word_after_an_expression_test() ->
    Refused = fun(Text) ->
                      {error, #diagnostic{span = {Line, Column, _}, message = Message,
                                          help = Help}} = ern_parser:parse_string(Text),
                      {Line, Column, Message, Help}
              end,
    Block = fun(Word) ->
                    "a block declares a `fn` or a `let`, and `" ++ Word
                    ++ "` stands at the module's top level"
            end,
    After = fun(Word) -> "expected `;` or `}` instead of the reserved word `" ++ Word ++ "`" end,
    Begins = fun(Word) ->
                     "expected an expression instead of the reserved word `" ++ Word ++ "`"
             end,
    [begin
         ?assertEqual({3, 5, After(Word), Block(Word)},
                      Refused("fn f(x : Int) : Int = {\n    " ++ Statement ++ "\n    " ++ Word
                              ++ " T = A;\n    x\n}\n")),
         ?assertEqual({1, 26 + length(Statement), After(Word), Block(Word)},
                      Refused("fn f(x : Int) : Int = { " ++ Statement ++ " " ++ Word
                              ++ " T = A; x }")),
         ?assertEqual({1, 27 + length(Statement), Begins(Word), Block(Word)},
                      Refused("fn f(x : Int) : Int = { " ++ Statement ++ "; " ++ Word
                              ++ " T = A; x }")),
         ?assertEqual({2, 5, Begins(Word), Block(Word)},
                      Refused("fn f(x : Int) : Int = {\n    " ++ Word ++ "\n}\n"))
     end || Word <- ["export", "type", "abstract", "foreign"],
            Statement <- ["x", "let y = x", "fn g() : Int = x"]],
    ?assertEqual({"expected `,` or `)` instead of the reserved word `type`", undefined},
                 refusal_and_help("fn f() = g(x type)")),
    ?assertMatch([#let_declaration{body = #e_var{name = f}}, #fn_declaration{export = true},
                  #let_declaration{body = #e_var{name = g}},
                  #type_declaration{name = 'T'}],
                 declarations("let y = f export fn g() = 1 let z = g type T = A")),
    ?assertMatch([#let_declaration{}, #fn_declaration{}, #let_declaration{}],
                 declarations("let x = 1 fn g() = 2 let y = 3")),
    ?assertMatch([#type_declaration{name = 'T'}, #fn_declaration{export = true}],
                 declarations("type T = A export fn main() : Unit = Unit")).

%% report §2.4, §4.7: a `receiving` after a marked variable is the
%% function's where a type name, a `#(` or a name follows it, whatever
%% comes after, and the mark is refused with its help; elsewhere, before a
%% `(` or `export` among them, it is a body that names `receiving`, and
%% `needs` so where no member follows it
mark_before_a_word_read_by_position_test() ->
    Mark = "the equality mark is written in a foreign function's parameters alone",
    Refused = {Mark, "write `a`; the compiler infers the mark"},
    ?assertEqual(Mark, refusal("fn f() : a= receiving M = 1")),
    ?assertEqual(Mark, refusal("fn f() : a= needs a.show = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 10, _}, message = Mark}},
                 ern_parser:parse_string("fn f() : a= receiving Int\nexport fn g() = 1")),
    ?assertEqual(Refused, refusal_and_help("fn f() : a= receiving b")),
    ?assertEqual(Refused, refusal_and_help("fn f() : a= receiving #(Int, Int) = 1")),
    ?assertEqual(Refused, refusal_and_help("fn f() : a= receiving List(")),
    ?assertEqual({"expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of `=`",
                  "there is no assignment: `let` binds a name, and equality is written `==`"},
                 refusal_and_help("fn f() : a= receiving (Int) = 1")),
    ?assertEqual({"expected a declaration (`type`, `abstract`, `fn`, `let`, `foreign`) instead"
                  " of `=`", undefined},
                 refusal_and_help("fn f() : a= receiving export = 1")),
    ?assertMatch([#fn_declaration{body = #e_call{callee = #e_var{name = receiving}}}],
                 declarations("fn f(receiving : (Int) -> a) : a= receiving(1)")),
    ?assertMatch([#fn_declaration{result_type = #t_var{name = a},
                                  body = #e_var{name = receiving}}],
                 declarations("fn f() : a = receiving")),
    ?assertMatch([#fn_declaration{body = #e_var{name = receiving}}, #type_declaration{}],
                 declarations("fn f() : a = receiving\ntype T = T")),
    ?assertMatch([#fn_declaration{body = #e_var{name = needs}}, #fn_declaration{export = true}],
                 declarations("fn f() : a = needs\nexport fn g() = 1")),
    ?assertMatch(#e_block{statements = [#binding{expr = #e_call{callee = #e_var{name = receiving}}},
                                        _]},
                 expression("{ let x : a = receiving(y); x }")).

%% report §5.11: there is no `unit`; a size counts bits, and octets for
%% `bytes`, and the error says to write it so. A regression test: `unit`
%% was a second way to scale a size
no_unit_specifier_test() ->
    ?assertEqual("there is no `unit` specifier", expression_refusal("<<x:size(n)-unit(8)>>")),
    ?assertEqual("there is no `unit` specifier", expression_refusal("<<1:unit>>")),
    %% the help writes the size given: a regression test
    ?assertMatch({error, #diagnostic{span = {1, 13, _},
                                     help = "a size counts bits, and octets for `bytes`: write"
                                            " `size(2 * 8)`"}},
                 ern_parser:parse_expr("<<n:size(2)-unit(8)>>")),
    ?assertMatch({error, #diagnostic{help = "a size counts bits, and octets for `bytes`: write"
                                            " the size multiplied by the unit"}},
                 ern_parser:parse_expr("<<x:size(n)-unit(8)>>")).

%% report §5.11: a specifier's name is an ordinary identifier outside a
%% specifier list, so a segment's value, a size's expression and a pattern's
%% variable may be named `size`, `int` or `little`. A regression test: the
%% parser conformed before it was written; the checker's half is in
%% ern_typecheck_tests.
specifier_names_are_identifiers_test() ->
    ?assertMatch(#e_bitstring{segments = [#bit_segment{value = #e_var{name = size},
                                                       specs = [{size, #e_var{name = int}}, big]}]},
                 expression("<<size:size(int)-big>>")),
    #e_match{clauses = [#clause{pattern = Pattern}]} =
        expression("match b { <<size:size(16), little:bytes>> -> size }"),
    ?assertMatch(#p_bitstring{segments = [#bit_segment{value = #p_var{name = size},
                                                       specs = [{size, #e_literal{value = 16}}]},
                                          #bit_segment{value = #p_var{name = little},
                                                       specs = [bytes]}]}, Pattern).

%%
%% Patterns
%%

%% report §5.10
patterns_test() ->
    ?assertMatch(#p_wildcard{}, pattern_of("_")),
    ?assertMatch(#p_var{name = '_x'}, pattern_of("_x")),
    ?assertMatch(#p_var{name = y}, pattern_of("y")),
    ?assertMatch(#p_literal{kind = int, value = 1}, pattern_of("1")),
    ?assertMatch(#p_literal{kind = int, value = -1}, pattern_of("-1")),
    ?assertMatch(#p_literal{kind = float, value = -2.5}, pattern_of("-2.5")),
    %% report §3.1: no negative zero, so `-0.0` is the zero; a regression
    %% test, it was the host's negative zero, which no value matched
    ?assertMatch(#p_literal{kind = float, value = +0.0}, pattern_of("-0.0")),
    ?assertMatch(#p_literal{kind = string, value = <<"let">>}, pattern_of("\"let\"")),
    ?assertMatch(#p_literal{kind = char, value = $-}, pattern_of("'-'")),
    ?assertMatch(#p_literal{kind = bool, value = false}, pattern_of("false")).

%% report §5.10
constructor_patterns_test() ->
    ?assertMatch(#p_constructor{name = 'None', args = none}, pattern_of("None")),
    ?assertMatch(#p_constructor{name = 'Some', args = {positional, #p_var{name = v}}},
                 pattern_of("Some(v)")),
    ?assertMatch(#p_constructor{name = 'Get',
                                args = {named, [#field_pattern{name = reply,
                                                               pattern = #p_var{name = r}}]}},
                 pattern_of("Get(reply = r)")),
    ?assertMatch(#p_constructor{name = 'Get', args = {named, []}}, pattern_of("Get()")),
    ?assertMatch(#p_constructor{name = 'Player',
                                args = {named, [#field_pattern{pattern = #p_literal{}}]}},
                 pattern_of("Player(alive = false)")),
    ?assertMatch(#p_constructor{namespace = ['Net', 'Http'], name = 'Request',
                                args = {named, [_, _]}},
                 pattern_of("Net.Http.Request(method = m, path = p)")),
    ?assertMatch(#p_constructor{args = {positional,
                                        #p_as{pattern = #p_constructor{name = 'Snapshot'},
                                              name = snap}}},
                 pattern_of("Some(Snapshot(dir = d) as snap)")).

%% report §5.10
compound_patterns_test() ->
    ?assertMatch(#p_tuple{elements = [#p_var{}, #p_constructor{}]}, pattern_of("#(x, Some(y))")),
    ?assertMatch(#p_list{elements = []}, pattern_of("[]")),
    ?assertMatch(#p_list{elements = [#p_tuple{elements = [#p_wildcard{}, #p_var{}]}]},
                 pattern_of("[#(_, v)]")),
    ?assertMatch(#p_cons{head = #p_var{name = h}, tail = #p_var{name = t}}, pattern_of("h :: t")),
    ?assertMatch(#p_cons{head = #p_literal{value = $-},
                         tail = #p_cons{head = #p_literal{value = $>}}},
                 pattern_of("'-' :: '>' :: r")),
    ?assertMatch(#p_as{pattern = #p_cons{}, name = all}, pattern_of("x :: rest as all")).

%% report §5.10, Appendix A's AtomPat: a pattern in parentheses is that
%% pattern, at either side of `::`, inside `as`, in a constructor's field,
%% a tuple, a list and a segment, nested ones too; parentheses make no
%% node, as an expression's make none
parenthesized_patterns_test() ->
    ?assertMatch(#p_cons{head = #p_as{pattern = #p_constructor{name = 'Some'}, name = head},
                         tail = #p_var{name = rest}},
                 pattern_of("(Some(v) as head) :: rest")),
    ?assertMatch(#p_cons{head = #p_cons{head = #p_var{name = x}, tail = #p_var{name = xs}},
                         tail = #p_var{name = rest}},
                 pattern_of("(x :: xs) :: rest")),
    ?assertMatch(#p_cons{head = #p_var{name = x}, tail = #p_as{pattern = #p_var{name = rest}}},
                 pattern_of("x :: (rest as r)")),
    ?assertMatch(#p_as{pattern = #p_as{pattern = #p_var{name = x}, name = a}, name = b},
                 pattern_of("(x as a) as b")),
    ?assertMatch(#p_var{name = x}, pattern_of("((x))")),
    ?assertMatch(#p_literal{value = -1}, pattern_of("(-1)")),
    ?assertMatch(#p_constructor{args = {named, [#field_pattern{name = seen,
                                                               pattern = #p_var{name = seen}}]}},
                 pattern_of("Snapshot(seen = (seen))")),
    ?assertMatch(#p_constructor{args = {positional, #p_var{name = v}}}, pattern_of("Some((v))")),
    ?assertMatch(#p_tuple{elements = [#p_var{name = a}, #p_wildcard{}]}, pattern_of("#((a), (_))")),
    ?assertMatch(#p_list{elements = [#p_cons{}]}, pattern_of("[(x :: _)]")),
    ?assertMatch(#p_bitstring{segments = [#bit_segment{value = #p_var{name = x},
                                                       specs = [{size, _}]}]},
                 pattern_of("<<(x) : size(8)>>")).

%% report §5.10, Appendix A's Param and Binding: a parameter, a block's
%% `let` and a `receive`'s clause take a pattern in parentheses too, a
%% parameter's annotation after its `)`
parenthesized_pattern_sites_test() ->
    ?assertMatch([#fn_declaration{params = [#param{pattern = #p_var{name = plan},
                                                   annotation = #t_named{name = 'Plan'}},
                                            #param{pattern = #p_tuple{}}]}],
                 declarations("fn f((plan) : Plan, (#(a, b))) = a")),
    ?assertMatch(#e_lambda{params = [#param{pattern = #p_var{name = x}}]},
                 expression("fn((x)) = x")),
    ?assertMatch(#e_block{statements = [#binding{pattern = #p_var{name = id},
                                                 expr = #e_lambda{}}, _]},
                 expression("{ let (id) = fn(x) = x; id }")),
    ?assertMatch(#e_receive{clauses = [#clause{pattern = #p_cons{head = #p_as{}}}]},
                 expression("receive { (Some(v) as m) :: _ -> v }")).

%% report §11.5: a pattern in parentheses spans its parentheses, nested
%% ones too, as an expression in parentheses does
parenthesized_pattern_span_test() ->
    ?assertMatch(#p_var{span = {1, 11, {1, 16}}}, pattern_of("((x))")),
    ?assertMatch(#p_cons{head = #p_as{span = {1, 11, {1, 28}}}},
                 pattern_of("(Some(v) as head) :: rest")).

%% report §5.10, §11.5: what parentheses do not make a pattern: an `or`
%% inside them is refused as one inside any pattern is, with the clause's
%% alternatives written out; an annotation stands after a parameter's `)`;
%% a pun is a field's; and `-` takes a number
refused_parenthesized_patterns_test() ->
    ?assertEqual({"an `or` stands between a clause's whole patterns",
                  "write the clause's alternatives out: `A :: rest or B :: rest`"},
                 expression_refusal_and_help("match x { (A or B) :: rest -> 0 }")),
    ?assertEqual({"an `or` stands between a clause's whole patterns", undefined},
                 refusal_and_help("fn f(xs) = { let x :: (y or z) = xs; x }")),
    ?assertEqual("expected `)` instead of `:`", refusal("fn f((x : Int)) = x")),
    ?assertEqual("expected `)` instead of `:`",
                 expression_refusal("match x { (y : Int) -> 0 }")),
    ?assertEqual("expected a pattern instead of `=`",
                 expression_refusal("match s { Snapshot((=seen)) -> 0 }")),
    ?assertEqual("expected a number after `-` in a pattern instead of `(`",
                 expression_refusal("match x { -(1) -> 0 }")).

%% report §11.5, §3.1, §3.2: `()` where a pattern stands names Unit's one
%% value, as where an expression stands, and a `,` after an expression or
%% a pattern in parentheses names how a tuple is written
parenthesized_pattern_helps_test() ->
    Unit = "Unit's one value is written `Unit`",
    ?assertEqual({"expected a pattern instead of `)`", Unit},
                 expression_refusal_and_help("match x { () -> 0 }")),
    ?assertEqual({"expected a pattern instead of `)`", Unit},
                 expression_refusal_and_help("{ let () = Unit; 0 }")),
    ?assertEqual({"expected a pattern instead of `)`", Unit}, refusal_and_help("fn f(()) = 0")),
    Tuple = {"expected `)` instead of `,`", "a tuple is written `#(a, b)`"},
    ?assertEqual(Tuple, refusal_and_help("fn sum((a, b) : #(Int, Int)) : Int = a + b")),
    ?assertEqual(Tuple, expression_refusal_and_help("match p { (a, b) -> a }")),
    ?assertEqual(Tuple, expression_refusal_and_help("{ let pair = (1, 2); pair }")),
    ?assertEqual(Tuple, expression_refusal_and_help("f((1, 2))")),
    ?assertMatch({error, #diagnostic{span = {1, 16, _}}},
                 ern_parser:parse_expr("{ let pair = (1, 2); pair }")).

%% report §11.5, §5.10: a pattern a help writes has the parentheses it
%% needs and no others: around a cons's head that is a cons or an `as`,
%% its tail that is an `as`, and an `as` named again
pattern_text_parentheses_test() ->
    Text = fun(Pattern) -> ern_parser:pattern_text(pattern_of(Pattern)) end,
    ?assertEqual("(Some(1) as x) :: rest", Text("(Some(1) as x) :: rest")),
    ?assertEqual("(_ :: _) :: _", Text("(_ :: _) :: _")),
    ?assertEqual("x :: (rest as r)", Text("x :: (rest as r)")),
    ?assertEqual("(x as a) as b", Text("((x as a)) as b")),
    ?assertEqual("x :: y :: rest as all", Text("((x) :: (y :: (rest))) as all")),
    ?assertEqual("#(a, b as c)", Text("#((a), (b as c))")),
    ?assertEqual("Some(x :: xs)", Text("Some((x :: xs))")).

%%
%% Types
%%

%% report §3, §3.4
types_test() ->
    ?assertMatch(#t_named{namespace = [], name = 'Int', args = []}, type_of("Int")),
    ?assertMatch(#t_var{name = a}, type_of("a")),
    ?assertMatch(#t_named{name = 'Map', args = [#t_named{name = 'String'}, #t_var{name = v}]},
                 type_of("Map(String, v)")),
    ?assertMatch(#t_named{namespace = ['Ets'], name = 'Table', args = [_, _]},
                 type_of("Ets.Table(k, v)")),
    ?assertMatch(#t_tuple{elements = [#t_named{name = 'Int'}, #t_named{name = 'Bool'}]},
                 type_of("#(Int, Bool)")),
    ?assertMatch(#t_fn{params = [], result_type = #t_named{name = 'Unit'}, effect = undefined},
                 type_of("() -> Unit")),
    ?assertMatch(#t_fn{params = [#t_named{name = 'A'}, #t_named{name = 'B'}],
                       result_type = #t_named{name = 'C'}, effect = #t_named{name = 'M'}},
                 type_of("(A, B) -> C receiving M")),
    ?assertMatch(#t_named{name = 'Int'}, type_of("(Int)")),
    %% receiving binds to the nearest arrow
    ?assertMatch(#t_fn{result_type = #t_fn{effect = #t_named{name = 'M'}}, effect = undefined},
                 type_of("(A) -> (B) -> C receiving M")),
    ?assertMatch(#t_fn{result_type = #t_fn{effect = undefined}, effect = #t_named{name = 'M'}},
                 type_of("(A) -> ((B) -> C) receiving M")),
    ?assertMatch(#t_fn{params = [#t_fn{params = [#t_var{name = a}], result_type = #t_var{name = b},
                                       effect = #t_var{name = e}}, #t_var{name = a}]},
                 type_of("((a) -> b receiving e, a) -> b receiving e")).

%%
%% Declarations
%%

%% report §3.5, §4.3
type_declaration_test() ->
    ?assertMatch(#type_declaration{export = false, name = 'Direction', params = [],
                                   constructors = [#constructor{name = 'North', fields = none},
                                                   #constructor{name = 'South'}]},
                 declaration("type Direction = North | South")),
    ?assertMatch(#type_declaration{export = true, name = 'Option', params = [a],
                                   constructors = [#constructor{name = 'None'},
                                                   #constructor{name = 'Some',
                                                                fields = {positional,
                                                                          #t_var{name = a}}}]},
                 declaration("export type Option(a) = None | Some(a)")),
    ?assertMatch(#type_declaration{constructors = [#constructor{
                                                       name = 'Snapshot',
                                                       fields = {named,
                                                                 [#field{name = dir,
                                                                         annotation = #t_named{}},
                                                                  #field{name = seen}]}}]},
                 declaration("type Snapshot = Snapshot(dir : Path, seen : Map(Path, Int))")),
    #type_declaration{constructors = [#constructor{name = 'Upgrade', fields = {named, Fields}}]} =
        declaration("type M = Upgrade(migrate : (Int) -> Int, next : (Int) -> Unit receiving M)"),
    ?assertMatch([#field{annotation = #t_fn{}}, #field{annotation = #t_fn{effect = #t_named{}}}],
                 Fields).

%% report §3.5, §4.3, Appendix A: a type declaration without `=` declares a
%% type with no constructor, with parameters or without, exported or not,
%% and ends after its parameters; in a source file a line that opens with
%% `=` after it carries the declaration on (§11.2), and an abstract one
%% parses, which §4.4 refuses
no_constructor_declaration_test() ->
    ?assertMatch(#type_declaration{export = false, name = 'Quiet', params = [],
                                   constructors = [], derives = undefined},
                 declaration("type Quiet")),
    ?assertMatch(#type_declaration{export = true, name = 'Void', params = [a, b],
                                   constructors = []},
                 declaration("export type Void(a, b)")),
    ?assertMatch([#type_declaration{name = 'Meters', constructors = []},
                  #type_declaration{name = 'Feet', constructors = []},
                  #fn_declaration{name = f}],
                 declarations("type Meters\ntype Feet\nfn f() : Int = 1\n")),
    ?assertMatch(#type_declaration{name = 'T', constructors = [#constructor{name = 'A'},
                                                               #constructor{name = 'B'}]},
                 declaration("type T\n= A | B\n")),
    ?assertMatch(#abstract_declaration{declaration = #type_declaration{name = 'Quiet',
                                                                       constructors = []}},
                 declaration("abstract type Quiet")).

%% report §3.5, Appendix A: no declaration opens with a type name, so one
%% after a type's head is a constructor whose `=` was left out, refused as
%% the `=` expected
type_name_after_a_head_test() ->
    ?assertEqual("expected `=` instead of the type name `Red`",
                 refusal("type Color Red | Green")),
    ?assertEqual("expected `=` instead of the type name `Pair`",
                 refusal("type Pair(a) Pair(#(a, a))")).

%% report §3.5, §11.5: `derives` follows a type's constructors, and one
%% without has the text that says so
derives_without_constructors_test() ->
    ?assertEqual({"`derives` follows a type's constructors, and Quiet has none", undefined},
                 refusal_and_help("type Quiet derives compare")),
    ?assertEqual("`derives` follows a type's constructors, and Void has none",
                 refusal("export abstract type Void(a) derives equality")).

%% report §4.4: an abstract type is a type declaration marked `abstract`, and
%% has no signature
abstract_declaration_test() ->
    ?assertMatch(#abstract_declaration{export = true,
                                       declaration =
                                           #type_declaration{name = 'Stack', params = [a],
                                                             constructors =
                                                                 [#constructor{name = 'Stack'}]}},
                 declaration("export abstract type Stack(a) = Stack(List(a))")).

%% report §4.5
fn_declaration_test() ->
    ?assertMatch(#fn_declaration{export = true, member_of = undefined, name = main, params = [],
                                 result_type = #t_named{name = 'Unit'},
                                 effect = #t_named{name = 'Never'},
                                 body = #e_call{}, doc = undefined},
                 declaration("export fn main() : Unit receiving Never = Io.println(\"hi\")")),
    ?assertMatch(#fn_declaration{name = double,
                                 params = [#param{pattern = #p_var{name = n},
                                                  annotation = #t_named{name = 'Int'}}],
                                 result_type = #t_named{name = 'Int'}, effect = undefined},
                 declaration("fn double(n : Int) : Int = n * 2")),
    ?assertMatch(#fn_declaration{name = twice, params = [#param{annotation = undefined}],
                                 result_type = undefined},
                 declaration("fn twice(n) = n + n")),
    ?assertMatch(#fn_declaration{member_of = undefined, name = push,
                                 params = [#param{pattern = #p_var{}},
                                           #param{pattern = #p_constructor{name = 'Stack'},
                                                  annotation = #t_named{name = 'Stack'}}]},
                 declaration("fn push(x : a, Stack(xs) : Stack(a)) : Stack(a) = Stack(x :: xs)")),
    ?assertMatch(#fn_declaration{member_of = 'Stack', name = compare},
                 declaration("fn Stack.compare(a : Stack(Int), b : Stack(Int)) : Ordering ="
                             " Equal")),
    ?assertMatch(#fn_declaration{member_of = 'Distance', name = negate},
                 declaration("fn Distance.negate(Distance(a)) : Distance = Distance(-a)")),
    ?assertMatch(#fn_declaration{member_of = 'Distance', name = '+'},
                 declaration("fn Distance.+(Distance(a), Distance(b)) : Distance ="
                             " Distance(a + b)")),
    ?assertMatch(#fn_declaration{params = [#param{pattern = #p_constructor{name = 'Snapshot'}}]},
                 declaration("fn seenCount(Snapshot(seen = entries) : Snapshot) : Int ="
                             " Map.size(entries)")).

%% report §4.6
let_declaration_test() ->
    ?assertMatch(#let_declaration{export = false, name = pi,
                                  annotation = #t_named{name = 'Float'},
                                  body = #e_literal{kind = float}},
                 declaration("let pi : Float = 3.14")),
    ?assertMatch(#let_declaration{export = true, name = empty, annotation = #t_named{},
                                  body = #e_constructor{name = 'Stack'}},
                 declaration("export let empty : Stack(a) = Stack([])")),
    ?assertMatch(#let_declaration{name = x, annotation = undefined}, declaration("let x = 1")).

%% report §4.7
foreign_declaration_test() ->
    ?assertMatch(#foreign_type_declaration{export = true, name = 'Table', params = [k, v]},
                 declaration("export foreign type Table(k, v)")),
    ?assertMatch(#foreign_type_declaration{export = false, name = 'Handle', params = []},
                 declaration("foreign type Handle")),
    %% a parameter that requires equality, Appendix A's ForeignVar
    ?assertMatch(#foreign_type_declaration{params = [k, v], equality = [true, false]},
                 declaration("export foreign type Table(k=, v)")),
    ?assertMatch({error, _}, ern_parser:parse_string("type T(a=) = T(a)")),
    ?assertMatch(#foreign_fn_declaration{export = true, name = member,
                                         params = [#param{pattern = #p_var{name = t},
                                                          annotation = #t_named{}},
                                                   #param{pattern = #p_var{name = key},
                                                          annotation = #t_var{name = k}}],
                                         result_type = #t_named{name = 'Bool'},
                                         effect = #t_var{name = m},
                                         implementation = <<"ets:member/2">>},
                 declaration("export foreign fn member(t : Table(k, v), key : k) : Bool"
                             " receiving m = \"ets:member/2\"")),
    ?assertMatch(#foreign_fn_declaration{name = atom, effect = undefined},
                 declaration("foreign fn atom(name : String) : Foreign.Term ="
                             " \"erlang:binary_to_atom/1\"")).

%% report §3, §4.7, Appendix A's ListedType: in a list of types a type
%% variable followed by `=` is marked, a parameter's whole type in a
%% foreign function among them; after a type that is no list's, `=` is
%% the body's
listed_type_mark_test() ->
    ?assertMatch(#foreign_fn_declaration{params = [#param{annotation = #t_var{name = a,
                                                                             equality = true}},
                                                   #param{annotation = #t_named{
                                                              args = [#t_var{equality = false}]}}]},
                 declaration("foreign fn member(element : a=, list : List(a)) : Bool ="
                             " \"lists:member/2\"")),
    #foreign_fn_declaration{params = [#param{annotation = #t_tuple{elements = Elements}}]} =
        declaration("foreign fn f(pair : #(k=, (v=) -> Int)) : Int = \"m:f/1\""),
    ?assertMatch([#t_var{equality = true}, #t_fn{params = [#t_var{equality = true}]}], Elements),
    %% `needs` after a result type is the requirement's, and `=` the body's
    ?assertMatch(#fn_declaration{result_type = #t_var{name = a, equality = false},
                                 body = #e_var{name = needs}},
                 declaration("fn f(needs : a) : a = needs")),
    %% in a foreign function's parameter a mark in parentheses is refused,
    %% the help naming the lists of types where it stands
    ?assertEqual({"a type in parentheses takes no equality mark",
                  "the mark stands in a list of types, as `List(a=)` or `(a=) -> Bool`"},
                 refusal_and_help("foreign fn f(x : List((a=))) : Int = \"m:f/1\"")),
    %% report §4.7: the process-only mark is refused wherever it is
    %% written, `receiving e+` among them; a regression test, where it was
    %% a syntax error that named the next token
    Plus = {"the process-only mark is never written", "write `e`; the compiler infers the mark"},
    ?assertEqual(Plus, refusal_and_help("fn f() : Unit receiving e+ = Unit")),
    ?assertEqual(Plus, refusal_and_help("fn f(g : () -> Unit receiving e+) : Unit = g()")),
    ?assertEqual(Plus, refusal_and_help("foreign fn f(x : List(e+)) : Int = \"m:f/1\"")),
    ?assertMatch({error, #diagnostic{span = {1, 25, {1, 27}}}},
                 ern_parser:parse_string("fn f() : Unit receiving e+ = Unit")),
    %% report §11.5, Appendix A's Param: a function's parameter takes a
    %% type and no list of types, so a mark there is refused over the
    %% variable and the mark, as one elsewhere outside a foreign function
    %% is; a regression test, written after the code, where the refusal
    %% stood at the `=` without a help
    ?assertEqual({"the equality mark is written in a foreign function's parameters alone",
                  "write `a`; the compiler infers the mark"},
                 refusal_and_help("fn f(x : a=) : Int = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 10, {1, 12}}}},
                 ern_parser:parse_string("fn f(x : a=) : Int = 1")),
    ?assertEqual("the equality mark is written in a foreign function's parameters alone",
                 expression_refusal("fn(x : a=) = x")).

%% report §3, §4.7, Appendix A's ParenType, Return, LetDecl and Binding: a
%% mark that ends no type the grammar derives, in parentheses, `(a=)`, or
%% before the `=` of a body or a binding, `: a= = x`, is refused here, over
%% the parentheses or over the variable and its mark, in the words the
%% checker gives a mark the grammar derives where it stands; a regression
%% test, where the parser read each as a mark for the checker to refuse
%% and so took a text that is no sentence of Appendix A
underived_mark_test() ->
    Plain = {"the equality mark is written in a foreign function's parameters alone",
             "write `a`; the compiler infers the mark"},
    Result = {"a foreign function's result type takes no equality mark",
              "mark a in the parameters, `a=`"},
    [?assertEqual({Text, Plain}, {Text, refusal_and_help(Text)})
     || Text <- ["let x : (a=) = 1", "let x : a= = 1", "fn f(x : (a=)) : Int = 1",
                 "fn f(x : a) : a= = x", "fn f() = fn(x : a) : a= = x",
                 "fn f() = { let x : a= = 1; x }", "fn f() = { let x : (a=) = 1; x }",
                 "type T(a) = T((a=))", "fn f(x : List((a=))) : Int = 1"]],
    ?assertEqual({"the equality mark is written in a foreign function's parameters alone",
                  "write `m`; the compiler infers the mark"},
                 refusal_and_help("fn f() : Unit receiving m= = Unit")),
    [?assertEqual({Text, Result}, {Text, refusal_and_help(Text)})
     || Text <- ["foreign fn f(x : List(a=)) : a= = \"m:f/1\"",
                 "foreign fn f(x : List(a=)) : (a=) = \"m:f/1\"",
                 "foreign fn f(x : List(a=)) : Unit receiving (a=) = \"m:f/1\""]],
    ?assertMatch({error, #diagnostic{span = {1, 9, {1, 13}}}},
                 ern_parser:parse_string("let x : (a=) = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 9, {1, 11}}}},
                 ern_parser:parse_string("let x : a= = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 30, {1, 32}}}},
                 ern_parser:parse_string("foreign fn f(x : List(a=)) : a= = \"m:f/1\"")).

%% report §4.7: a mark before a `receiving`, a binding's `<-` and a
%% requirement's `needs`, and in a constructor's field, named or
%% positional, is refused at the mark, as one before a body's `=` is; a
%% body that names `needs` is no requirement
marks_outside_a_foreign_declaration_test() ->
    Plain = {"the equality mark is written in a foreign function's parameters alone",
             "write `a`; the compiler infers the mark"},
    [?assertEqual({Text, Plain}, {Text, refusal_and_help(Text)})
     || Text <- ["fn f() : a= receiving m = 1", "fn f(y : Int) : Int = { let x : a= <- y; x }",
                 "fn f(x : a) : a= needs a.compare = x", "type Box(a) = Box(value : a=)",
                 "type Box(a) = Box(a=)", "type Box(a, b) = Box(b, a=)",
                 "type Box(a) = Box(count : Int, value : a=)"]],
    ?assertMatch({error, #diagnostic{span = {1, 10, {1, 12}}}},
                 ern_parser:parse_string("fn f() : a= receiving m = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 27, {1, 29}}}},
                 ern_parser:parse_string("type Box(a) = Box(value : a=)")),
    ?assertMatch(#fn_declaration{body = #e_var{name = needs}},
                 declaration("fn f() : a = needs")).

%% report §2.2
doc_comments_test() ->
    ?assertMatch([#fn_declaration{doc = <<"Adds one.\nReally.">>}],
                 declarations("/// Adds one.\n/// Really.\nfn inc(n) = n + 1")),
    ?assertMatch([#type_declaration{doc = <<"A table">>}],
                 declarations("/// A table\nexport type T = T")),
    %% a doc block documents nothing and is an error inside an expression,
    %% above a `fn` in a block, and after the last declaration
    Nothing = "a doc block documents nothing here",
    ?assertEqual(Nothing, refusal("fn f() = {\n    /// not a doc\n    1\n}")),
    ?assertEqual(Nothing, refusal("fn f() = {\n    /// not a doc\n    fn g() = 1;\n    g()\n}")),
    ?assertEqual(Nothing, refusal("fn inc(n) = n + 1\n/// at the end\n")),
    %% and so is one above a lambda, which `fn` before a bracket opens and
    %% no declaration; it had failed as an expression expected (regression
    %% test)
    ?assertEqual(Nothing, refusal("let f =\n    /// not a doc\n    fn(x) = x")),
    ?assertEqual(Nothing, refusal("fn g() =\n    List.map(xs,\n             /// not a doc\n"
                                  "             fn(x) = x)")).

%% report §2.2: `///` lines with no token between them are one doc block,
%% whatever blank lines and comments stand among them, and it documents
%% the declaration, the constructor or the field that begins at the token
%% after it, a blank line between them or none
doc_block_across_blank_lines_test() ->
    ?assertMatch([#fn_declaration{doc = <<"One.\nTwo.">>}],
                 declarations("/// One.\n\n// a note\n/// Two.\n\nfn f() = 1")),
    ?assertMatch([#fn_declaration{doc = undefined}, #fn_declaration{doc = <<"F.">>}],
                 declarations("fn a() = 1\n/// F.\n\n\nfn f() = 1")),
    ?assertMatch([#type_declaration{constructors = [#constructor{doc = <<"A.">>},
                                                    #constructor{doc = <<"B.">>}]}],
                 declarations("type T =\n    /// A.\n\n    A\n    /// B.\n\n  | B")),
    ?assertMatch([#type_declaration{
                     constructors = [#constructor{fields = {named, [#field{doc = <<"x.">>}]}}]}],
                 declarations("type T = T(\n    /// x.\n\n    x : Int)")).

%% report §2.2: a `///` block first in the file, a blank line after it or
%% none, documents the first declaration, and the module has no doc block
first_doc_block_documents_the_first_declaration_test() ->
    ?assertMatch([#fn_declaration{doc = <<"first">>}],
                 declarations("/// first\n\nfn inc(n) = n + 1")),
    ?assertMatch([#fn_declaration{doc = <<"first\nsecond">>}],
                 declarations("/// first\n\n/// second\n\nfn inc(n) = n + 1")).

%% report §2.2: the `//!` lines before the module's first token and its
%% first `///` are the module's doc block, whatever token stands after it:
%% a `use`, a `///`, a declaration, or the end of the module
module_doc_block_test() ->
    ?assertMatch([#module_doc{text = <<"M.">>}, #use{}, #fn_declaration{doc = undefined}],
                 declarations("//! M.\nuse A.B\nfn f() = 1")),
    ?assertMatch([#module_doc{text = <<"M.\nMore.">>}, #fn_declaration{doc = <<"F.">>}],
                 declarations("// a header\n\n//! M.\n\n// a note\n//! More.\n/// F.\nfn f() = 1")),
    ?assertMatch([#module_doc{text = <<"M.">>}, #fn_declaration{doc = undefined}],
                 declarations("//! M.\nfn f() = 1")),
    ?assertMatch([#module_doc{text = <<"M.">>}], declarations("//! M.\n")),
    ?assertMatch([#module_doc{span = {1, 1, {4, 1}}, text = <<"M.\nN.">>}],
                 declarations("//! M.\n\n//! N.")).

%% report §2.2: a `//!` anywhere but before the module's first token and
%% its first `///` is an error: after a token, after the first token, after
%% a `///`, and in a doc example's module and an input at the prompt
%% (§11.2), where it is no incomplete input. Report §11.5: in a module the
%% help says where one stands, and in an input and an example that they
%% have none, the help written with the fix
module_doc_block_misplaced_test() ->
    Help = "a `//!` line stands at the head of a module, before its first `use`, declaration"
           " and `///`; a comment is written `//`",
    Refused = {"a doc block documents nothing here", Help},
    NoneHere = "an input and an example have no module doc block; a comment is written `//`",
    ?assertEqual(Refused, refusal_and_help("use A.B\n//! M.\nfn f() = 1")),
    ?assertEqual(Refused, refusal_and_help("fn f() = 1\n\n//! M.\n")),
    ?assertEqual(Refused, refusal_and_help("fn f() = {\n    //! M.\n    1\n}")),
    ?assertEqual(Refused, refusal_and_help("/// F.\n//! M.\nfn f() = 1")),
    ?assertEqual(Refused, refusal_and_help("//! M.\n/// F.\n//! N.\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{span = {2, 1, _}, help = Help, incomplete = false}},
                 ern_parser:parse_string("fn f() =\n//! M.\n")),
    NoPage = fun(Text) -> ern_parser:parse_string(Text, [example]) end,
    ?assertMatch({error, #diagnostic{span = {1, 1, _}, help = NoneHere, incomplete = false}},
                 NoPage("//! M.\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{help = NoneHere, incomplete = false}}, NoPage("//! M.")),
    ?assertMatch({ok, [#fn_declaration{doc = <<"F.">>}]}, NoPage("/// F.\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{help = NoneHere, incomplete = false}},
                 ern_parser:parse_expr("//! M.\n1")),
    ?assertMatch({error, #diagnostic{help = NoneHere, incomplete = false}},
                 ern_parser:parse_statement("//! M.")),
    ?assertMatch({error, #diagnostic{span = {1, 1, _}, help = NoneHere}},
                 ern_parser:parse_string("//! M.\nfn f() = 1", [input])),
    ?assertMatch({error, #diagnostic{span = {1, 1, _}, help = NoneHere}},
                 ern_parser:parse_example("//! M.\n1")),
    %% a `///` at the input's end stays incomplete, since the declaration it
    %% documents may follow
    ?assertMatch({error, #diagnostic{incomplete = true}}, NoPage("/// F.\n")).

%% report §2.2: a tuple's `#(` opens a bracket as `(` does, so a
%% declaration after a type that holds a tuple type still ends the type,
%% and a doc block inside the function's body documents nothing, an error,
%% and is not taken for a constructor's. A regression test: `#(` was not
%% counted and `)` was, so the type never ended and the doc block was kept
%% as a doc token the expression could not parse.
doc_after_tuple_type_test() ->
    Nothing = "a doc block documents nothing here",
    ?assertEqual(Nothing, refusal("type T = A(#(Int, Int)) | B\n\n"
                                  "fn g(x : Int) : Int =\n    /// not a doc\n    x\n")),
    ?assertEqual(Nothing, refusal("fn f() = #(1, 2)\ntype T = A\n\n"
                                  "fn g(x : Int) : Int =\n    /// not a doc\n    x\n")).

%% report §2.2, §11.2, §11.5: a doc block inside a type documents a
%% constructor or a named field and no type a field holds; one with nothing
%% after it lets the shell take another line; and an error no later than
%% the token a doc block stands above, as an unclosed or extra bracket
%% makes, is reported in its place. Regression tests
doc_placement_test() ->
    Nothing = "a doc block documents nothing here",
    ?assertEqual(Nothing, refusal("type T = A(\n    /// doc\n    Int)")),
    ?assertEqual(Nothing, refusal("type T = A(x :\n    /// doc\n    Int)")),
    ?assertMatch([#type_declaration{constructors = [#constructor{doc = <<"one">>}]}],
                 declarations("type T =\n    /// one\n    A(x : Int)")),
    ?assert(is_incomplete_program("/// The module.")),
    ?assertNot(is_incomplete_program("fn f() = {\n    /// not a doc\n    1\n}")),
    ?assertEqual("expected `,` or `)` instead of the reserved word `fn`",
                 refusal("fn f() : Int = g(1\n\n/// Two.\nfn g(x : Int) : Int = 2")),
    ?assertEqual("expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                 " instead of `}`",
                 refusal("fn f() : Int = 1 }\n\n/// Two.\nfn g() : Int = 2")).

%% report Appendix B
several_declarations_test() ->
    ?assertMatch([#type_declaration{}, #fn_declaration{name = main},
                  #fn_declaration{name = counter}],
                 declarations("type CounterMsg = Inc(Int) | Get(reply : Reply(Int))\n"
                              "export fn main() : Unit = { let c = spawn(fn() = counter(0));"
                              " send(c, Inc(5)) }\n"
                              "fn counter(n : Int) : Unit receiving CounterMsg = receive {\n"
                              "    Inc(k) -> counter(n + k)\n"
                              "  | Get(reply = r) -> { answer(r, n); counter(n) }\n}")).

%%
%% Errors, including the mandated diagnostics
%%

%% report Appendix A: two fns of one name in a row are two declarations,
%% which the checker refuses (report §4.5); a regression test of the
%% parser's reading, since it once refused them itself
two_clause_function_test() ->
    [#fn_declaration{name = f}, #fn_declaration{name = f}] =
        declarations("fn f(0) = 1\nfn f(n) = n"),
    #e_block{statements = [#fn_declaration{}, #fn_declaration{}, #e_call{}]} =
        expression("{ fn f(0) = 1; fn f(n) = n; f(1) }").

%% report §5.2, §11.5: an operand directly after an expression is refused,
%% naming the token found
juxtaposition_test() ->
    ?assertEqual("the name `x` cannot follow an expression", refusal("fn g() = f x")),
    ?assertEqual("a call is written `f(x)`, and statements are separated by `;`",
                 help("fn g() = f x")),
    ?assertEqual("the integer `1` cannot follow an expression",
                 expression_refusal("{ let a = f 1; a }")).

%% report §2.5, §5.2, §11.5: an interpolation is an operand, and one
%% directly after an expression is refused as a literal is
interpolation_juxtaposition_test() ->
    ?assertEqual("an interpolation cannot follow an expression",
                 refusal("fn g() = f \"a \\{x}\"")).

%% report §2.5, Appendix A's Primary: an interpolation is a primary, its
%% text runs and its holes in order, each hole the name or the field
%% selection it holds, spanned where it stands inside the string; the
%% interpolation spans the string, and is an operand like any other
interpolation_test() ->
    #e_interpolation{span = {1, 1, {1, 33}},
                     parts = [<<"a ">>,
                              #e_var{span = {1, 6, {1, 17}}, namespace = ['Config'],
                                     written = ['Config'], name = port},
                              <<" b ">>,
                              #e_selection{span = {1, 23, {1, 31}}, field = target,
                                           field_span = {1, 25, {1, 31}},
                                           expr = #e_var{span = {1, 23, {1, 24}},
                                                         name = r}}]} =
        expression("\"a \\{Config.port} b \\{r.target}\""),
    #e_binop{operator = '<>', left = #e_interpolation{parts = [#e_var{name = x}]},
             right = #e_literal{kind = string}} = expression("\"\\{x}\" <> \"y\""),
    #e_call{args = [#e_interpolation{}]} = expression("f(\"\\{x}!\")"),
    #e_selection{expr = #e_interpolation{}, field = n} = expression("\"\\{x}!\".n").

%% report §2.5, §5.10, §11.5: a pattern takes a literal and no
%% interpolation, refused at the string with the help to compare in a
%% guard
interpolation_pattern_test() ->
    ?assertEqual({"a string in a pattern holds no hole",
                  "bind the value and compare it in a guard"},
                 refusal_and_help("fn f(s) = match s { \"a\\{s}\" -> 1 | _ -> 2 }")),
    ?assertMatch({error, #diagnostic{span = {1, 21, _}}},
                 ern_parser:parse_string("fn f(s) = match s { \"a\\{s}\" -> 1 | _ -> 2 }")),
    ?assertEqual("a string in a pattern holds no hole",
                 expression_refusal("{ let \"\\{x}\" = y; y }")).

%% report §2.4, §2.5, §11.5: a hole that holds a reserved word, alone or
%% as a field, `true` among them, is refused at the word as the word is
%% outside a hole, with no help; in a pattern the string is refused first
reserved_word_in_hole_test() ->
    Reserved = fun(Word) -> {"`" ++ Word ++ "` is a reserved word, and names nothing", undefined}
               end,
    ?assertEqual(Reserved("after"), refusal_and_help("fn f() : String = \"x \\{after}\"")),
    ?assertEqual(Reserved("when"), refusal_and_help("fn f() : String = \"x \\{when}\"")),
    ?assertEqual(Reserved("after"), refusal_and_help("fn f(r) : String = \"x \\{r.after}\"")),
    ?assertEqual(Reserved("if"), refusal_and_help("fn f() : String = \"x \\{Config.if}\"")),
    ?assertEqual(Reserved("true"), refusal_and_help("fn f() : String = \"x \\{true}\"")),
    ?assertEqual(Reserved("after"), refusal_and_help("let after = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 24, {1, 29}}}},
                 ern_parser:parse_string("fn f() : String = \"x \\{after}\"")),
    ?assertMatch({error, #diagnostic{span = {1, 27, {1, 31}}}},
                 ern_parser:parse_string("fn f(r) : String = \"x \\{r.then}\"")),
    ?assertEqual("a string in a pattern holds no hole",
                 refusal("fn f(s) = match s { \"a\\{after}\" -> 1 | _ -> 2 }")).

%% report §2.5, §8.4, §11.5: a foreign function's implementation is a
%% string literal, and an interpolation there is refused as the token it is
interpolation_implementation_test() ->
    ?assertEqual("expected the implementation name as a string instead of an interpolation",
                 refusal("foreign fn f() : Int = \"\\{x}\"")).

%% report §5.4
trailing_semicolon_test() ->
    ?assertEqual("a block ends with an expression", expression_refusal("{ let x = 1; x; }")),
    ?assertEqual("remove the trailing `;`", expression_help("{ let x = 1; x; }")),
    ?assertEqual("a block ends with an expression, not a `let`",
                 expression_refusal("{ let x = 1 }")),
    ?assertEqual("a block needs at least one expression", expression_refusal("{}")).

%% report §5.8
if_without_else_test() ->
    ?assertEqual("`if` needs an `else`", expression_refusal("if c then a")),
    ?assertEqual("every `if` is an expression; give the other branch a value",
                 expression_help("if c then a")).

%% report §11.5: a help line says what is true of the input whatever the
%% parser cannot know. A regression test: `Io.println` as a type was told
%% `Io(println)`, `_p` was told it began `_p`, and `Circle()` was told it
%% had no fields, which the parser cannot see
help_lines_hold_test() ->
    ?assertEqual("a type's arguments are written in parentheses, as `List(a)`, and a lowercase"
                 " name after `.` names a value", help("fn f(x : Io.println) : Int = 1")),
    ?assertEqual("a type name begins with an uppercase letter: `P`", help("type _p = A")),
    ?assertEqual("a type name begins with an uppercase letter", help("type _1 = A")).

%% report §4.6
toplevel_bind_arrow_test() ->
    ?assertEqual("`<-` is a block form", refusal("let x <- f()")),
    ?assertEqual("a top-level `let` uses `=`", help("let x <- f()")).

%% report §5, §5.9: `if` and a lambda stand as an operand only in
%% parentheses; a `match` and a `receive`, ending at their own `}`, stand
%% as one as a block does
non_operand_forms_test() ->
    ?assertEqual("`if` is not an operand", expression_refusal("1 + if c then a else b")),
    ?assertEqual("parenthesize it", expression_help("1 + if c then a else b")),
    ?assertEqual("`fn` is not an operand", expression_refusal("x |> fn(y) = y")),
    ?assertMatch(#e_binop{operator = '+', right = #e_if{}}, expression("1 + (if c then a else b)")),
    ?assertMatch(#e_negation{expr = #e_match{}}, expression("-match x { _ -> 1 }")),
    ?assertMatch(#e_binop{operator = '||', left = #e_binop{operator = '&&', right = #e_match{}}},
                 expression("a && match x { _ -> true } || b")),
    ?assertMatch(#e_binop{operator = '+', left = #e_receive{}},
                 expression("receive { _ -> 1 } + 2")).

%% report §2.6, §4.8: an operator that may be no member is refused after
%% `.` with the six that may be named, in a declaration's name and in a
%% requirement, `<` among the refused
operator_grammar_test() ->
    ?assertEqual("expected an expression instead of `+`", expression_refusal("f(+)")),
    ?assertEqual("expected a name instead of `+`", refusal("fn +(a, b) = a")),
    ?assertEqual("expected a name after `.` instead of `|>`", expression_refusal("Int.|>")),
    ?assertEqual("expected a name after `.` instead of `==`", expression_refusal("Int.==")),
    ?assertEqual("expected `+`, `-`, `*`, `/`, `%`, `<>`, `compare` or `negate` after `.`"
                 " instead of `|>`",
                 refusal("fn T.|>(a) = a")),
    ?assertEqual("expected `+`, `-`, `*`, `/`, `%`, `<>`, `compare` or `negate` after `.`"
                 " instead of `<`",
                 refusal("fn T.<(a, b) = true")),
    ?assertEqual("expected `+`, `-`, `*`, `/`, `%`, `<>`, `compare`, `negate` or `show` after"
                 " `.` instead of `<`",
                 refusal("fn f(x : a) : Bool needs a.< = true")),
    #fn_declaration{name = '<>', member_of = 'T'} = declaration("fn T.<>(a, b) = a"),
    #fn_declaration{requirement = [#member{name = '%'}]} =
        declaration("fn f(x : a) : a needs a.% = x").

%% report §4.5, §4.6, Appendix A's DeclName and LetDecl: a member is an
%% operator, `compare` or `negate`, declared with `fn`
member_names_test() ->
    ?assertEqual({"push cannot be a member of Stack: a member is `+`, `-`, `*`, `/`, `%`,"
                  " `<>`, `compare` or `negate`",
                  "a type's other operations are functions of its module: write `fn push`"},
                 refusal_and_help("fn Stack.push(s, x) = s")),
    ?assertEqual({"size cannot be a member of Stack: a member is `+`, `-`, `*`, `/`, `%`,"
                  " `<>`, `compare` or `negate`",
                  "a type's other operations are functions of its module: write `fn size`"},
                 refusal_and_help("foreign fn Stack.size(s : Stack) : Int = \"m:f/1\"")),
    ?assertEqual({"a `let` declares no member of Stack",
                  "a type's values are named in its module, as its functions are:"
                  " write `let empty`"},
                 refusal_and_help("let Stack.empty = Stack([])")),
    ?assertEqual({"a `let` declares no member of Money",
                  "a member is declared with `fn`: write `fn Money.+(...)`"},
                 refusal_and_help("let Money.+ = 1")),
    ?assertEqual({"a `let` declares no member of Money",
                  "a member is declared with `fn`: write `fn Money.compare(...)`"},
                 refusal_and_help("let Money.compare = 1")),
    ?assertEqual({"expected a name instead of the type name `Stack`",
                  "a value's name begins with a lowercase letter"},
                 refusal_and_help("let Stack = 1")).

%% report Appendix A: `_` is no expression, and empty parentheses after a
%% constructor, or two arguments, are a call of its value, which the checker
%% refuses (report §5.6)
constructor_call_and_wildcard_test() ->
    ?assertEqual("`_` is a pattern, not an expression", expression_refusal("_ + 1")),
    #e_call{callee = #e_constructor{name = 'None', args = none}, args = []} =
        expression("None()"),
    #e_call{callee = #e_constructor{name = 'Pair', args = none}, args = [_, _]} =
        expression("Pair(1, 2)").

%% report Appendix A, §4.5, §4.7: a declaration's name, and a foreign
%% function's result type, where its form asks for them
declaration_form_errors_test() ->
    ?assertEqual("expected a name instead of the type name `Stack`", refusal("fn Stack(x) = x")),
    ?assertEqual("a foreign function declares its result type",
                 refusal("foreign fn f(x : Int) = \"m:f/1\"")),
    %% `export` begins a declaration, once: a regression test, the list had
    %% left it out
    ?assertEqual("expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                 " instead of `}`",
                 refusal("fn f() = 1\n}")),
    ?assertEqual("expected a declaration (`type`, `abstract`, `fn`, `let`, `foreign`) instead of"
                 " `}`",
                 refusal("export }")).

%% report §4.2, §11.5, the log's *The Head's Refusal Names `use`*: where a
%% `use` may stand, at a module's head and after its `use`s, the refusal of
%% a token that begins nothing names it; after the module's first
%% declaration, and after `export` or a doc block, it lists the
%% declarations alone
head_refusal_names_use_test() ->
    Head = "expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
           " `foreign`) instead of `}`",
    Declarations = "expected a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                   " `foreign`) instead of `}`",
    ?assertEqual(Head, refusal("}")),
    ?assertEqual(Head, refusal("use A.B\n}")),
    ?assertEqual(Head, refusal("use A.B use C }")),
    ?assertEqual(Declarations, refusal("type T = T\n}")),
    ?assertEqual(Declarations, refusal("use A.B\nfn f() = 1 }")),
    ?assertEqual("expected a declaration (`type`, `abstract`, `fn`, `let`, `foreign`) instead of"
                 " `}`",
                 refusal("export }")).

%% report §11.2's **Inputs**: an input at the prompt that begins with a
%% `use` holds `use`s and then declarations, none of them a `let`, so the
%% refusal of what follows its `use`s, or a declaration after them, lists
%% no `let`; an input that begins otherwise, a doc example's text and a
%% module keep it
input_after_its_uses_lists_no_let_test() ->
    Refusal = fun(Text, Options) ->
                      {error, #diagnostic{message = Message}} =
                          ern_parser:parse_string(Text, Options),
                      Message
              end,
    ?assertEqual("expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`,"
                 " `foreign`) instead of the integer `42`",
                 Refusal("use Lib.Box\n42", [input])),
    ?assertEqual("expected a declaration (`export`, `type`, `abstract`, `fn`, `foreign`) instead"
                 " of the integer `42`",
                 Refusal("use Lib.Box\ntype T = A\n42", [input])),
    ?assertEqual("expected a declaration (`type`, `abstract`, `fn`, `foreign`) instead of `}`",
                 Refusal("use Lib.Box\nexport }", [input])),
    ?assertEqual("expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                 " instead of the integer `42`",
                 Refusal("type T = A\n42", [input])),
    [?assertEqual("expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the integer `42`",
                  Refusal("use Lib.Box\n42", Options))
     || Options <- [[example], []]].

%% report §11.2: a doc example is read as a module's `use`s and
%% declarations followed by its body, by its tokens: the body begins at the
%% first statement that begins no top-level declaration, whatever its line,
%% at a `fn` or a `let` that a `;` ends, a pattern `let` among them, and at
%% a `;` after any other declaration. A
%% `(` or a `-` continues the declaration before it, so such an example,
%% and one without a body, is refused where it ends, with the help that
%% says where the body goes. An example whose first token is `use` is read
%% by the rule for an input. A doc block before the body documents nothing,
%% and a `//!` is refused. The body is a block's statements that the end of
%% input closes, refused there where it is unfinished, and a `use` in it
%% is refused as a misplaced `use`
example_read_by_its_tokens_test() ->
    [?assertEqual({ok, Seam}, ern_parser:parse_example(Text))
     || {Text, Seam} <- [{"fn d(x) = x * 2\nd(3)", {2, 1}},
                         {"fn d(x) = x * 2 d(3)", {1, 17}},
                         {"fn d(x) = x * 2;\nd(3)", {1, 1}},
                         {"let a = 1;\n-a", {1, 1}},
                         {"let #(a, b) = #(1, 2);\na", {1, 1}},
                         {"use A.B\nuse C\ntype T = X\nlet a = 1\na", {5, 1}},
                         {"use", {1, 1}},
                         {"use.size", {1, 1}},
                         {"use + 1", {1, 1}},
                         {"fn(x) = x", {1, 1}},
                         {"1 + 2", {1, 1}}]],
    NoBody = "an example ends with an expression, not a declaration",
    Help = "write the body after the declarations, and end a `fn` or a `let` before it with `;`",
    [?assertMatch({error, #diagnostic{span = {Line, Column, _}, code = 'missing-block-value',
                                      message = NoBody, help = Help}},
                  ern_parser:parse_example(Text))
     || {Text, Line, Column} <- [{"fn d(x) = x * 2\n(d(3))", 2, 7},
                                 {"let a = 1\n-a", 2, 3},
                                 {"type T = A", 1, 11},
                                 {"use A.B", 1, 8}]],
    [?assertMatch({error, #diagnostic{span = {1, 1, _}, code = 'detached-doc-block'}},
                  ern_parser:parse_example(Text))
     || Text <- ["/// Doc.\nf()", "//! Doc.\nf()", "/// Doc.\nlet a = 1;\na"]],
    Unfinished = "expected an expression instead of the end of input",
    [?assertMatch({error, #diagnostic{span = {Line, Column, _}, code = 'unexpected-token',
                                      message = Unfinished}},
                  ern_parser:parse_example(Text))
     || {Text, Line, Column} <- [{"1 +", 1, 4}, {"three(", 1, 7}, {"fn d(x) = x;\nd(", 2, 3}]],
    ?assertMatch({error, #diagnostic{span = {2, 10, _}, code = 'missing-block-value'}},
                 ern_parser:parse_example("f();\nlet x = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 3, _},
                                     message = "expected `;` or the end of input instead of `}`"}},
                 ern_parser:parse_example("1 }")),
    ?assertMatch({error, #diagnostic{span = {1, 18, _},
                                     message = "expected an expression instead of `;`"}},
                 ern_parser:parse_example("export fn f() = 1;\nf()")),
    ?assertMatch({error, #diagnostic{span = {2, 5, _}, misplaced_use = true}},
                 ern_parser:parse_example("fn f() = 1\nuse A.B\nf()")).

%% report §11.2, §11.5: a `use` that a doc example writes after its first
%% declaration or in its body stands in the body of the function it is
%% compiled into, where the parser marks its refusal as a misplaced `use`'s
example_use_marked_misplaced_test() ->
    [?assertMatch({error, #diagnostic{misplaced_use = true}},
                  ern_parser:parse_string(Text, [example]))
     || Text <- ["fn f() = 1\nfn docExample() = Io.show({ use A.B\nf()\n})",
                 "fn docExample() = Io.show({ f();\nuse A.B;\nf()\n})"]].

%% report Appendix A, §11.5: what the parser expected where the input
%% stopped or went astray, a bracket's close, an operand, the input's end;
%% a `,` where a list of items may go on, and the close alone where it
%% may not
expected_token_errors_test() ->
    ?assertEqual("expected `,` or `)` instead of `;`", expression_refusal("f(a;")),
    ?assertEqual("expected `)` instead of `;`", expression_refusal("(a;")),
    ?assertEqual("expected an expression instead of the end of input", expression_refusal("1 +")),
    ?assertEqual("expected end of input instead of `)`", expression_refusal("1)")).

%% report §11.5: a parse error names the token it found in one form, by
%% its kind and, for a name, a type name, a number, a reserved word and a
%% symbol, its text as written, a float's as Ernest writes its value
token_found_test() ->
    Found = fun(Source) ->
                    "expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`,"
                    " `let`, `foreign`) instead of " ++ Rest = refusal(Source),
                    Rest
            end,
    ?assertEqual("the name `x`", Found("x")),
    ?assertEqual("the type name `Coin`", Found("Coin")),
    ?assertEqual("the integer `1`", Found("1")),
    ?assertEqual("the float `100000.0`", Found("1.0e5")),
    ?assertEqual("the float `1.0e-6`", Found("0.000001")),
    ?assertEqual("the reserved word `match`", Found("match")),
    ?assertEqual("the reserved word `true`", Found("true")),
    ?assertEqual("a string literal", Found("\"s\"")),
    ?assertEqual("an interpolation", Found("\"s \\{x}\"")),
    ?assertEqual("a character literal", Found("'c'")),
    ?assertEqual("`}`", Found("}")),
    ?assertEqual("expected an expression instead of a doc block",
                 refusal("fn f() : Int =\n/// D.\nfn g() : Int = 1")),
    ?assertEqual("expected an expression instead of the end of input", refusal("fn f() : Int =")).

%% report §5.4, §11.5: where a let's name stands alone, an annotation's `:`
%% may follow it, and the message names it; after an annotation, it does
%% not
let_operator_test() ->
    ?assertEqual("expected `:`, `=` or `<-` instead of the integer `1`",
                 expression_refusal("{ let x 1; x }")),
    ?assertEqual("expected `=` or `<-` instead of the integer `1`",
                 expression_refusal("{ let x : Int 1; x }")).

%% report §11.5: a list of items in parentheses names the `,` that may go
%% on where it may, in a declaration, a type and an expression; a
%% constructor's one positional field, declared or matched, names its `)`
%% alone, a `,` there being refused with its own message
items_close_test() ->
    ?assertEqual("expected `,` or `)` instead of the name `b`", refusal("type T(a b) = T")),
    ?assertEqual("expected `,` or `)` instead of the name `y`", refusal("fn f(x y) = 1")),
    ?assertEqual("expected `,` or `)` instead of the type name `Int`",
                 refusal("fn f(g : List(Int Int)) = 1")),
    ?assertEqual("expected `,` or `)` instead of the name `y`",
                 expression_refusal("match p { P(x = a y = b) -> 1 }")),
    ?assertEqual("expected `)` instead of the type name `Int`", refusal("type T = T(Int Int)")),
    ?assertEqual("expected `)` instead of the name `b`",
                 expression_refusal("match p { Some(a b) -> 1 }")).

%% report §11.5, §3.3, §5.11: a list's and a bitstring's items name the
%% `,` that may go on beside the closing `]` or `>>`, in an expression and
%% in a pattern, as a tuple's and a call's do. A regression test: they
%% named the close alone
list_and_bitstring_close_test() ->
    ?assertEqual("expected `,` or `]` instead of `;`", expression_refusal("[1, 2; 3]")),
    ?assertEqual("expected `,` or `>>` instead of `;`", expression_refusal("<<1, 2; 3>>")),
    ?assertEqual("expected `,` or `]` instead of the name `b`",
                 expression_refusal("match x { [a b] -> 1 }")),
    ?assertEqual("expected `,` or `>>` instead of the name `b`",
                 expression_refusal("match x { <<a b>> -> 1 }")),
    ?assertEqual("expected `,` or `)` instead of `;`", expression_refusal("#(1, 2; 3)")).

%% report §3.1, §11.5: `()` where an expression stands has the help that
%% names Unit's one value, wherever the operand stands; a call's, a
%% lambda's and a constructor's empty parentheses are no operand and parse
%% as before, and `#()`, which is no `()`, has no such help. A regression
%% test, written after the code: the error had no help
empty_parentheses_name_unit_test() ->
    Help = "Unit's one value is written `Unit`",
    ?assertMatch({error, #diagnostic{span = {1, 28, _},
                                     message = "expected an expression instead of `)`",
                                     help = Help}},
                 ern_parser:parse_string("export fn main() : Unit = ()")),
    ?assertEqual(Help, expression_help("f(1, ())")),
    ?assertEqual(Help, expression_help("{ let u = ( ); u }")),
    ?assertEqual(undefined, expression_help("#()")),
    ?assertMatch(#e_call{callee = #e_var{name = f}, args = []}, expression("f()")),
    ?assertMatch(#e_lambda{params = [], body = #e_constructor{name = 'Unit'}},
                 expression("fn() = Unit")),
    ?assertMatch(#e_call{callee = #e_constructor{name = 'None'}, args = []},
                 expression("None()")),
    ?assertMatch(#e_literal{value = 1}, expression("(1)")).

%% report §3, §3.1, §11.5: `()` where a type stands names Unit and how its
%% one value is written, and a parameter list without `->` how a tuple type
%% is written. A regression test, written after the code: the first help
%% said `()` wrote Unit's value, against §3.1, and the second quoted half
%% its code; it does not cover `()` at the input's end, which the shell
%% continues
type_form_helps_test() ->
    ?assertEqual({"expected a type inside the parentheses, or `->` after them",
                  "the type with one value is Unit, and its value is written `Unit`"},
                 refusal_and_help("fn f(x : ()) : Int = 1")),
    ?assertEqual({"expected `->` after a parameter list instead of `)`",
                  "a tuple type is written with `#(`, as `#(Int, Int)`"},
                 refusal_and_help("fn f(x : (Int, Int)) : Int = 1")).

%% report §3, §4.2: a type's form, a parameter list's `->` and a qualified
%% type's last name
type_form_errors_test() ->
    ?assertEqual("expected `->` after a parameter list instead of `=`",
                 refusal("let f : (A, B) = x")),
    ?assertEqual("expected a type name; a qualified type ends in an uppercase name",
                 refusal("let x : Int.foo = 1")).

%% report §2.4, §3.4, §11.5, Appendix I: a `fn` where a type stands is a
%% reserved word where a type was expected, coded `reserved-word` as any
%% other reserved word there, with the help that names how a function type
%% is written, the same fixed example wherever the type stands; the form it
%% names parses. A regression test, written after the code: the error had
%% no help, and then a message that said only that `fn` names nothing; and
%% its code was `unexpected-token`
function_type_without_fn_test() ->
    Help = "a function type is written without `fn`, as `(Int) -> Int`",
    ?assertMatch({error, #diagnostic{span = {1, 10, _}, code = 'reserved-word',
                                     message = "expected a type instead of the reserved word `fn`",
                                     help = Help}},
                 ern_parser:parse_string("fn f(g : fn(Int) -> Int) : Int = g(1)")),
    ?assertEqual(Help, help("fn f() : fn(String) -> Bool = g")),
    ?assertEqual(Help, help("type T = A(List(fn() -> Int))")),
    ?assertEqual(Help, expression_help("fn(g : fn(Int) -> Int) = g(1)")),
    ?assertMatch(#t_fn{params = [#t_named{name = 'Int'}], result_type = #t_named{name = 'Int'}},
                 type_of("(Int) -> Int")),
    ?assertMatch(#e_lambda{params = [#param{annotation = #t_fn{}}]},
                 expression("fn(g : (Int) -> Int) = g(1)")).

%% report §2.6, §11.5: max-munch reads `a<-1` as a binding arrow, and the
%% error says how to write the comparison
negative_comparison_help_test() ->
    ?assertEqual("expected `then` instead of `<-`", expression_refusal("if a<-1 then 1 else 2")),
    ?assertEqual("`<-` is one token; write `a < -1` to compare with a negative number",
                 expression_help("if a<-1 then 1 else 2")),
    %% and so it does after a top-level body: a regression test, where it
    %% had no help
    ?assertEqual("`<-` is one token; write `a < -1` to compare with a negative number",
                 help("fn f(a : Int) : Bool = a<-1")).

%% report §11.5, §5.5, §2.6: a `<-` after a statement of a block, a name,
%% a pattern or a `let`, binds after `let`, and the help writes it so and
%% names the comparison too
an_arrow_after_a_statement_test() ->
    Help = "`<-` binds after `let`, as `let n <- o`; write `a < -1` to compare with a negative"
           " number",
    ?assertMatch({error, #diagnostic{span = {2, 7, _},
                                     message = "expected `;` or `}` instead of `<-`",
                                     help = Help}},
                 ern_parser:parse_string("fn f(o : Option(Int)) : Option(Int) = {\n"
                                         "    n <- o;\n"
                                         "    Some(n + 1)\n"
                                         "}\n")),
    ?assertEqual({"expected `;` or `}` instead of `<-`", Help},
                 expression_refusal_and_help("{ #(a, b) <- o; Some(a) }")),
    ?assertEqual({"expected `;` or `}` instead of `<-`", Help},
                 expression_refusal_and_help("{ let b = a<-1; b }")),
    ?assertEqual({"expected `;` or `}` instead of `<-`", Help},
                 expression_refusal_and_help("{ x; n <- o }")),
    ?assertMatch(#e_block{statements = [#binding{operator = '<-'}, _]},
                 expression("{ let n <- o; n }")).

%% report §4.8, §11.5: `++` is refused at its second `+`, with the help
%% that names `<>`, wherever the operator stands; a `+` apart from the
%% first, and `++` before an operand, have no such help
concatenation_help_test() ->
    Help = "write `<>` to concatenate",
    ?assertMatch({error, #diagnostic{span = {2, 21, _},
                                     message = "expected an expression instead of `+`",
                                     help = Help}},
                 ern_parser:parse_string("export fn main() : Unit =\n"
                                         "    Io.println(\"a\" ++ \"b\")")),
    ?assertEqual(Help, expression_help("[1] ++ [2]")),
    ?assertEqual(Help, expression_help("1 * 2 ++ 3")),
    ?assertEqual(Help, expression_help("a ++b")),
    ?assertEqual(Help, expression_help("1 :: a ++ b")),
    ?assertEqual(Help, help("fn f(a : String) : String = a ++ a")),
    ?assertEqual(undefined, expression_help("1 + + 2")),
    ?assertEqual(undefined, expression_help("1 +/* */+ 2")),
    ?assertEqual(undefined, expression_help("f(++a)")).

%% report §5.11, §11.5: a specifier is one of §5.11's, `bits` and `native`
%% being Erlang's, not Ernest's, and the help lists them; an integer where
%% a specifier is expected, a size written as Erlang writes it, has §11.5's
%% help that writes the size, the integer written. The helps are a
%% regression test, written after the code: it does not cover a token
%% after the colon other than a name or an integer
bitstring_specifier_errors_test() ->
    ?assertEqual({"unknown bitstring specifier `wide`",
                  "a specifier is `size(N)`, `bytes`, `int`, `float`, `utf8`, `utf16`, `utf32`,"
                  " `big`, `little`, `signed` or `unsigned`"},
                 expression_refusal_and_help("<<x:wide>>")),
    ?assertEqual({"expected a bitstring specifier instead of the integer `1`",
                  "a size is written `size(1)`"},
                 expression_refusal_and_help("<<b:1>>")),
    ?assertEqual("unknown bitstring specifier `bogus`", expression_refusal("<<x:bogus>>")),
    ?assertEqual("unknown bitstring specifier `bits`", expression_refusal("<<x:bits>>")),
    ?assertEqual("unknown bitstring specifier `native`",
                 expression_refusal("<<x:size(32)-native>>")).

%% report §11.5, §5.11, §2.4: a `:` after a segment's specifiers joins
%% them to those after it as Erlang's `/` does, and where each part after
%% it to the segment's end is a whole specifier, the help joins every
%% specifier of the segment with `-`, each as the segment writes it, a
%% size's spaces kept and its literal as its value is written, in a
%% pattern and in an expression alike. Where a part after it is no whole
%% specifier, or the segment does not end after them, there is no help; in
%% an expression it had the help of a module's function. A regression test
%% for the second half: the help wrote a name that is no specifier,
%% `size(8)-word`, and a size without its argument, `bytes-size`, and
%% only the last specifier before the `:`, `size(8)-big` for
%% `int-size(8) : big`
a_colon_between_specifiers_test() ->
    Expected = "expected `,` or `>>` instead of `:`",
    Joined = fun(Specifiers) -> "specifiers are joined by `-`, as `" ++ Specifiers ++ "`" end,
    ?assertEqual({Expected, Joined("size(31)-bytes")},
                 expression_refusal_and_help("match b { <<head:size(31):bytes, last>> -> last }")),
    ?assertEqual({Expected, Joined("size(31)-bytes")},
                 expression_refusal_and_help("<<head:size(31):bytes, last>>")),
    ?assertEqual({Expected, Joined("size(n * 8)-bytes")},
                 expression_refusal_and_help("<<head:size(n * 8):bytes>>")),
    ?assertEqual({Expected, Joined("size(n*8)-bytes")},
                 expression_refusal_and_help("<<head:size(n*8):bytes>>")),
    ?assertEqual({Expected, Joined("size(16)-bytes")},
                 expression_refusal_and_help("<<head:size(0x10):bytes>>")),
    ?assertEqual({Expected, Joined("big-size(n - 1)-unsigned")},
                 expression_refusal_and_help("<<x:big-size(n - 1):unsigned>>")),
    ?assertEqual({Expected, Joined("int-size(8)-big")},
                 expression_refusal_and_help("<<n : int-size(8) : big>>")),
    ?assertEqual({Expected, Joined("int-big-signed")},
                 expression_refusal_and_help("match b { <<n:int:big-signed, rest:bytes>> -> n }")),
    ?assertEqual({Expected, Joined("utf8-big")},
                 expression_refusal_and_help("match b { <<c:utf8:big>> -> c }")),
    ?assertEqual({Expected, Joined("bytes-size(4)")},
                 expression_refusal_and_help("match b { <<x:bytes:size(4)>> -> x }")),
    ?assertEqual({Expected, Joined("bytes-size(n * 8)")},
                 expression_refusal_and_help("<<x:bytes:size(n * 8)>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:size(8):word>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:bytes:size(4>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:bytes:size>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:bytes:unit(8)>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:int:big:signed>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<x:int:big y>>")),
    ?assertEqual({Expected, undefined}, expression_refusal_and_help("<<head:size(8):16>>")),
    ?assertEqual({Expected, undefined},
                 expression_refusal_and_help("match b { <<x:size(8):16>> -> x }")).

%% report §11.5: no row of the table fits a token after a segment's
%% specifiers, which has no help in an expression and in a pattern alike,
%% where a token after a segment's value has the help of a token after an
%% expression or a pattern. A regression test: in an expression it had the
%% help of a call, read from the segment's value
after_specifiers_test() ->
    ?assertEqual({"expected `,` or `>>` instead of the name `y`", undefined},
                 expression_refusal_and_help("<<x:bytes y>>")),
    ?assertEqual({"expected `,` or `>>` instead of `<>`", undefined},
                 expression_refusal_and_help("match b { <<x:bytes <> y>> -> 1 }")),
    ?assertEqual({"the name `y` cannot follow an expression",
                  "a call is written `f(x)`, and statements are separated by `;`"},
                 expression_refusal_and_help("<<x y>>")),
    ?assertEqual({"expected `,` or `>>` instead of `<>`",
                  "no pattern takes a part of a string; match on `String.stripPrefix` or"
                  " `String.stripSuffix`"},
                 expression_refusal_and_help("match b { <<x <> y>> -> 1 }")).

%% report §5.10: a pattern's `-` comes before a number
negative_pattern_errors_test() ->
    ?assertEqual("expected a number after `-` in a pattern instead of the name `x`",
                 expression_refusal("match y { -x -> 1 }")).

%% report §11.5
lexer_errors_pass_through_test() ->
    ?assertMatch({error, #diagnostic{span = {1, 10, _},
                                     message = "the string literal never closes"}},
                 ern_parser:parse_string("fn f() = \"abc")).

%% report §11.5: a node's span runs from its first token to the end of its
%% last, so a call includes its closing paren, an operator expression its
%% right operand, a block its closing brace, and a declaration its body
spans_test() ->
    {ok, #e_call{span = {1, 1, {1, 8}}}} = ern_parser:parse_expr("f(x, y)"),
    {ok, #e_binop{span = {1, 1, {1, 9}}, left = #e_var{span = {1, 1, {1, 2}}}}} =
        ern_parser:parse_expr("a + g(b)"),
    {ok, #e_block{span = {1, 1, {2, 6}}}} = ern_parser:parse_expr("{ x;\n  y }"),
    {ok, [#fn_declaration{span = {1, 1, {1, 14}}, body = #e_literal{span = {1, 11, {1, 14}}}}]} =
        ern_parser:parse_string("fn f(x) = 123\n"),
    {ok, #e_literal{span = {1, 1, {1, 5}}}} = ern_parser:parse_expr("\"ab\"\n"),
    %% a parenthesized expression spans its parentheses, nested ones too: a
    %% regression test, its span began after `(` and ended at `)`
    {ok, #e_binop{span = {1, 1, {1, 8}}}} = ern_parser:parse_expr("(1 + 2)"),
    {ok, #e_call{args = [#e_literal{span = {1, 3, {1, 6}}}]}} = ern_parser:parse_expr("g((1))"),
    ok.

%% report §11.5, Appendix A's ParenType: a type in parentheses spans its
%% parentheses, nested ones too, as a parenthesized expression does, and
%% they make no node. A regression test: its span began at the type inside
%% and ended at the outer `)`, so a label on it began a column late
parenthesized_type_span_test() ->
    [#fn_declaration{params = [#param{annotation = #t_named{name = 'Int',
                                                            span = {1, 10, {1, 15}}}}],
                     result_type = #t_fn{span = {1, 19, {1, 33}},
                                         params = [#t_named{span = {1, 21, {1, 24}}}]}}] =
        declarations("fn f(x : (Int)) : ((Int) -> Int) = g\n"),
    [#fn_declaration{params = [#param{annotation = #t_named{name = 'Int',
                                                            span = {1, 10, {1, 17}}}}]}] =
        declarations("fn f(x : ((Int))) = x\n"),
    ok.

%% report §11.5, §5.9: an or-pattern spans its alternatives, from the
%% first to the end of the last. A regression test: its span was the first
%% alternative's alone, so a diagnostic on it underlined too little.
or_pattern_span_test() ->
    {ok, #e_match{clauses = [#clause{pattern = #p_or{span = {1, 11, {1, 23}}}}, _]}} =
        ern_parser:parse_expr("match x { 1 or 2 or 33 -> 0 | _ -> 1 }").

%% report §11.5: a parse error's span is the offending token
error_span_test() ->
    ?assertMatch({error, #diagnostic{span = {1, 8, {1, 9}}}},
                 ern_parser:parse_string("fn f() ; x\n")),
    ?assertMatch({error, #diagnostic{span = {1, 6, {1, 11}}}}, ern_parser:parse_expr("f(x) hello")).

%%
%% The example programs
%%

%% report Appendix A: the examples, the standard library and the
%% libraries exercise every AST record the emitter must handle
ast_coverage_test() ->
    {ok, Header} = file:read_file("src/toolchain/parser/include/ern_ast.hrl"),
    {match, Matches} = re:run(Header, "-record\\(([a-z_]+),",
                              [global, {capture, all_but_first, list}]),
    Declared = lists:usort([list_to_atom(Name) || [Name] <- Matches]),
    Used = lists:usort(lists:foldl(fun(File, Acc) ->
                                       {ok, Source} = file:read_file(File),
                                       {ok, Declarations} = ern_parser:parse_string(Source),
                                       tags(Declarations, Acc)
                                   end, [], ernest_files())),
    ?assertEqual([], Declared -- Used).

tags(Node, Acc) when is_tuple(Node), is_atom(element(1, Node)) ->
    lists:foldl(fun tags/2, [element(1, Node) | Acc], tl(tuple_to_list(Node)));
tags(Nodes, Acc) when is_list(Nodes) ->
    lists:foldl(fun tags/2, Acc, Nodes);
tags(_, Acc) ->
    Acc.

%% report Appendix B: every program of ernest_files/0 parses
examples_parse_test_() ->
    Files = ernest_files(),
    ?assert(length(Files) >= 12),
    [{File, fun() ->
                {ok, Source} = file:read_file(File),
                ?assertMatch({ok, [_ | _]}, ern_parser:parse_string(Source))
            end} || File <- Files].

%% The examples, the standard library and the libraries together: all are
%% Ernest we own, and the libraries are where a foreign type lives. A name
%% that begins with a dot is an editor's artifact and no module (report
%% §11.1).
ernest_files() ->
    Found = filelib:wildcard("examples/**/*.ern")
        ++ filelib:wildcard("test/fixtures/programs/**/*.ern")
        ++ filelib:wildcard("src/stdlib/*.ern")
        ++ filelib:wildcard("src/libs/*/*.ern"),
    [File || File <- Found, hd(filename:basename(File)) =/= $.].

%% report §1, Appendix A: the grammar fragments in the sections are Appendix
%% A's rules; Appendix A is the truth and this test keeps the fragments equal
%% to it. The grammar stands in the bare fences; an ```ernest fence is code.
grammar_fragments_test() ->
    {ok, Language} = file:read_file("report/language.md"),
    Others = ["report/runtime.md", "report/toolchain.md", "report/shell.md"],
    {Start, _} = binary:match(Language, <<"## Appendix A. Grammar">>),
    {End, _} = binary:match(Language, <<"## Appendix B">>,
                            [{scope, {Start, byte_size(Language) - Start}}]),
    %% the sections are the language's, the runtime's, the toolchain's and
    %% the shell's
    InAppendix = fragments("report/language.md", Language, {Start, End - Start}),
    InSections = fragments("report/language.md", Language, {0, Start})
        ++ lists:append([fragments(File, Text, {0, byte_size(Text)})
                         || File <- Others, {ok, Text} <- [file:read_file(File)]]),
    Appendix = maps:from_list(lists:append([Rules || {_, _, Rules} <- InAppendix])),
    Sections = maps:from_list(lists:append([Rules || {_, _, Rules} <- InSections])),
    %% a block is checked where it writes one of the appendix's rules
    Checked = [{File, Line} || {File, Line, [_ | _] = Rules} <- InAppendix ++ InSections,
                               lists:any(fun({Name, _}) -> is_map_key(Name, Appendix) end,
                                         Rules)],
    [ok = ern_helpers:record_checked(?MODULE, File,
                                     [Line || {Each, Line} <- Checked, Each =:= File])
     || File <- ["report/language.md" | Others]],
    ?assert(map_size(Appendix) > 40),
    ?assertEqual([],
                 [Name || Name := Rule <- Appendix,
                          maps:get(Name, Sections, undefined) =/= Rule]).

%% The bare blocks of the part of File's Text that Scope bounds, {Offset,
%% Length} in bytes: each block's file, the line its fence opens on, and its
%% rules, each a name and the rule with its spaces made one, in order. The
%% test records the blocks it holds to the appendix's rules
%% (ern_helpers:record_checked/3), which tools/documents.ern's listing
%% reads.
fragments(File, Text, {Offset, _} = Scope) ->
    All = fun(Subject, Regex, Options) ->
              case re:run(Subject, Regex, [global, unicode | Options]) of
                  {match, Matches} -> Matches;
                  nomatch -> []
              end
          end,
    Part = binary:part(Text, Scope),
    [{File, 1 + length(binary:matches(binary:part(Text, 0, Offset + At), <<"\n">>)),
      [{Name, re:replace(Rule, "\\s+", " ", [global, unicode, {return, list}])}
       || [Rule, Name] <- All(binary:part(Part, Block), "^((\\w+)\\s*=[\\s\\S]*?\\s\\.)$",
                              [multiline, {capture, all_but_first, list}])]}
     || [{At, _}, {_, 0}, Block] <- All(Part, "```([\\w-]*)\n([\\s\\S]*?)```",
                                         [{capture, all, index}])].

%% report §5.11, Appendix A BitExpr, BitPat, BitSpec: segments with
%% dash-separated specifiers and a size of an expression, in an expression
%% and in a pattern
bitstrings_test() ->
    ?assertMatch(#e_bitstring{segments = []}, expression("<<>>")),
    ?assertMatch(#e_bitstring{segments = [#bit_segment{value = #e_literal{value = 1}, specs = []},
                                          #bit_segment{value = #e_var{name = x},
                                                       specs = [{size, #e_binop{operator = '+'}},
                                                                big,
                                                                signed]},
                                          #bit_segment{value = #e_var{name = b}, specs = [bytes]}]},
                 expression("<<1, x:size(n + 1)-big-signed, b:bytes>>")),
    ?assertMatch(#e_bitstring{segments = [#bit_segment{specs = [{size, #e_var{}}, little,
                                                                signed]}]},
                 expression("<<x:size(n)-little-signed>>")),
    ?assertMatch(#e_match{clauses = [#clause{pattern = #p_bitstring{segments =
                                                   [#bit_segment{value = #p_var{name = len},
                                                                 specs = [{size, _}, big]},
                                                    #bit_segment{value = #p_var{name = body},
                                                                 specs = [{size,
                                                                           #e_var{name = len}},
                                                                          bytes]},
                                                    #bit_segment{value = #p_wildcard{},
                                                                 specs = [utf8]}]}}
                                     | _]},
                 expression("match b { <<len:size(16)-big, body:size(len)-bytes, _:utf8>> -> len"
                            " | _ -> 0 }")),
    ?assertEqual("unknown bitstring specifier `word`", expression_refusal("<<1:word>>")).

%% report §11.2, §2.5: an input the parser cannot finish is marked, so
%% that the shell takes another line for it. It ran out of tokens where
%% more were expected, or the lexer ended inside a raw string or a block
%% comment, both of which may span lines; a string or a char literal may
%% not, so an unfinished one is an error whatever follows.
incomplete_test() ->
    ?assert(is_incomplete_expression("1 + ")),
    ?assert(is_incomplete_expression("{ 1")),
    ?assert(is_incomplete_expression("match x {")),
    ?assert(is_incomplete_expression("`a raw string")),
    ?assertNot(is_incomplete_expression("1 + * 2")),
    ?assertNot(is_incomplete_expression("\"a string")),
    ?assertNot(is_incomplete_expression("'c")),
    ?assert(is_incomplete_program("fn f() =")),
    ?assert(is_incomplete_program("type T = A | ")),
    ?assert(is_incomplete_program("/* a comment")),
    ?assertMatch({ok, _}, ern_parser:parse_string("fn f() = 1")),
    %% an `if` whose `else` is still to come, and a parameter list whose
    %% `->` is; a regression test: the error stood at the `if` or the
    %% bracket, and the input was refused
    ?assert(is_incomplete_expression("if c then a")),
    ?assertNot(is_incomplete_expression("if c then a )")),
    ?assert(is_incomplete_program("fn f(g : ()")),
    %% a tuple whose second component is still to come, as a value, a type
    %% and a pattern; a regression test: the input was refused as a tuple
    %% of one component
    ?assert(is_incomplete_expression("#(1")),
    ?assert(is_incomplete_program("let x : #(Int")),
    ?assert(is_incomplete_expression("match x { #(y")).

%% report §11.2: an input that stops inside a call says which call and
%% which argument, the innermost call first, for `Shift-Tab`; `expected`
%% still says what may stand there, for completion
within_call_test() ->
    ?assertEqual({#enclosing{namespace = ['List'], name = map, argument = 1}, expression},
                 stopped_within(<<"List.map(xs, ">>)),
    ?assertEqual({#enclosing{namespace = ['List'], name = map, argument = 0}, expression},
                 stopped_within(<<"List.map(">>)),
    ?assertEqual({#enclosing{namespace = [], name = g, argument = 1}, expression},
                 stopped_within(<<"f(g(1, ">>)),
    ?assertMatch({#enclosing{namespace = [], name = f, argument = 1}, _},
                 stopped_within(<<"f(1, 2">>)),
    ?assertMatch({undefined, _}, stopped_within(<<"1 + ">>)).

%% report Appendix A: ern_ast:walk/3 visits every node of the syntax in
%% pre-order, into lists and nested records, threading its accumulator.
ast_walk_test() ->
    Names = ern_ast:walk(fun(#e_var{name = Name}, Acc) -> [Name | Acc]; (_, Acc) -> Acc end,
                         expression("f(a, g(b), [c])"), []),
    ?assertEqual([f, a, g, b, c], lists:reverse(Names)).

%%
%% Requirements, derived members and the fill
%%

%% report §4.9, Appendix A's Requirement and Member: a requirement follows
%% the result type, its members a type variable's compare, negate, operator
%% or show; written after the code
requirement_test() ->
    #fn_declaration{requirement = [#member{member_of = a, name = compare},
                                   #member{member_of = b, name = '+'},
                                   #member{member_of = a, name = show}]} =
        declaration("fn f(x : a, y : b) : a receiving m needs a.compare, b.+, a.show = x"),
    #fn_declaration{requirement = []} = declaration("fn f(x : a) : a = x"),
    ?assertEqual("`zero` is not what a requirement names: `+`, `-`, `*`, `/`, `%`, `<>`,"
                 " `compare`, `negate` or `show`",
                 refusal("fn f(x : a) : a needs a.zero = x")),
    %% the member underlined whole: a regression test
    ?assertMatch({error, #diagnostic{span = {1, 23, {1, 29}}}},
                 ern_parser:parse_string("fn f(x : a) : a needs a.zero = x")),
    ?assertEqual("a lambda declares no requirement",
                 expression_refusal("fn(x : a) : a needs a.compare = x")).

%% report §11.5, §4.9: a help writes what the user is to write in
%% backticks, a requirement's `needs a.compare` among it. A regression
%% test: the help wrote it plain
requirement_help_test() ->
    Help = "a requirement names a member of a type variable, as `needs a.compare`",
    ?assertEqual({"expected `.` after a instead of `,`", Help},
                 refusal_and_help("fn f(x : a) : a needs a, a.+ = x")),
    ?assertEqual({"expected a type variable instead of the integer `1`", Help},
                 refusal_and_help("fn f(x : a) : a needs 1 = x")).

%% report §4.5, Appendix A's Primary and QName: a member's name stands in
%% no expression, so an operator after `.` is refused with the operator to
%% write, a type variable's `a.+` and a qualified `Int.+` and
%% `Prelude.List.<>` alike, an operator after an expression that is no
%% name by the operator, and `a.compare` parses as the selection it is,
%% which the checker refuses (§4.9); in a type and in a pattern a member's
%% name is refused in their own terms, a regression test of the two,
%% written after the code, which were told of an expression
member_test() ->
    Help = fun(Operator) ->
                   "write `x " ++ Operator ++ " y`, or where a function is wanted a lambda,"
                       " `fn(x, y) = x " ++ Operator ++ " y`"
           end,
    ?assertEqual({"`a.+` names a member, which an expression reaches through `+`", Help("+")},
                 expression_refusal_and_help("a.+(x, y)")),
    ?assertEqual({"`Int.+` names a member, which an expression reaches through `+`", Help("+")},
                 expression_refusal_and_help("List.foldLeft(xs, 0, Int.+)")),
    ?assertEqual({"`Prelude.List.<>` names a member, which an expression reaches through `<>`",
                  Help("<>")},
                 expression_refusal_and_help("Prelude.List.<>([1], [2])")),
    ?assertEqual({"`+` after `.` names a member, which an expression reaches through `+`",
                  Help("+")},
                 expression_refusal_and_help("f(x).+(y)")),
    %% the name and the operator underlined whole
    ?assertMatch({error, #diagnostic{span = {1, 9, {1, 14}}}},
                 ern_parser:parse_string("let x = Int.*")),
    ?assertEqual("expected a type name; a qualified type ends in an uppercase name",
                 refusal("fn f(x : Int.+) : Int = 1")),
    ?assertMatch({error, #diagnostic{span = {1, 10, {1, 15}}}},
                 ern_parser:parse_string("fn f(x : Int.+) : Int = 1")),
    ?assertEqual("expected a constructor; a pattern cannot name a function or value",
                 refusal("fn f(x) = match x { Int.+ -> 1 }")),
    #fn_declaration{body = #e_call{callee = #e_selection{expr = #e_var{name = a},
                                                         field = compare}}} =
        declaration("fn f(x : a, y : a) : Ordering needs a.compare = a.compare(x, y)").

%% report Appendix A, §4.9: a declaration with a requirement that binds a
%% name that is one of its type variables parses, as any binding does; a
%% regression test of the parser's reading, since it once refused it itself
requirement_binding_parses_test() ->
    #fn_declaration{} = declaration("fn f(a : a) : a needs a.compare = a"),
    #fn_declaration{} = declaration("fn f(x : a) : a needs a.compare = { let a = x; a }").

%% report §3.5, §4.4, Appendix A's TypeDecl: `derives compare` or `derives
%% equality` after a type's constructors, the word kept, and nothing else
%% derived; the parser takes `derives equality` on any type, which the
%% checker refuses where the type is not abstract
derives_test() ->
    #type_declaration{derives = {compare, {1, 17, _}}} =
        declaration("type T = T(Int) derives compare"),
    #type_declaration{derives = undefined} = declaration("type T = T(Int)"),
    #abstract_declaration{declaration = #type_declaration{derives = {compare, {_, _, _}}}} =
        declaration("export abstract type T = A | B(Int) derives compare"),
    #abstract_declaration{declaration = #type_declaration{derives = {equality, {1, 37, _}}}} =
        declaration("export abstract type T = A | B(Int) derives equality"),
    #type_declaration{derives = {equality, _}} = declaration("type T = T(Int) derives equality"),
    ?assertEqual("`derives` names compare or equality, not the name `order`",
                 refusal("type T = T derives order")),
    ?assertEqual("`derives` names compare or equality, not the name `show`",
                 refusal("type T = T derives show")).

%% report §3.5, §4.4, §11.5, Appendix A's TypeDecl: `derives` names one
%% word, and a `,` after it, which asks for both, is refused at the `,` with
%% the help that `derives compare` gives equality, where it was refused as
%% no declaration
derives_one_word_test() ->
    Help = "`derives compare` gives an abstract type its equality too",
    ?assertEqual({"`derives` names one of compare and equality", Help},
                 refusal_and_help("export abstract type T = T(Int) derives compare, equality")),
    ?assertEqual({"`derives` names one of compare and equality", Help},
                 refusal_and_help("export abstract type T = T(Int) derives equality, compare")),
    ?assertMatch({error, #diagnostic{span = {1, 48, _}}},
                 ern_parser:parse_string("export abstract type T = T(Int) derives compare,"
                                         " equality")).

%% report §5.6, Appendix A's Fields: the fields after `..` may be left out,
%% where the name after it is a namespace, which the checker decides;
%% written after the code
fill_test() ->
    #e_constructor{name = 'Ops', base = #e_constructor{namespace = [], name = 'Set', args = none},
                   args = {named, []}} = expression("Ops(..Set)"),
    #e_constructor{base = #e_constructor{namespace = ['Net'], name = 'Http'},
                   args = {named, [#field_set{name = parse}]}} =
        expression("Ops(..Net.Http, parse = mine)"),
    #e_constructor{base = #e_var{name = p}, args = {named, []}} = expression("Ops(..p)").

%% report §5.6, Appendix A's UpdateSet: in a record update a field may be
%% a path, its segments after the name; a construction and a pattern refuse
%% one; an unfinished path tells completion the segments typed (§11.2);
%% written after the code
update_path_test() ->
    #e_constructor{base = #e_var{name = pool},
                   args = {named, [#field_set{name = stats, path = [indexed]},
                                   #field_set{name = name, path = []}]}} =
        expression("Pool(..pool, stats.indexed = 1, name = \"q\")"),
    #e_constructor{args = {named, [#field_set{name = pool, path = [stats, hits]}]}} =
        expression("Site(..site, pool.stats.hits = 5)"),
    Help = "write the field's value as a construction, or update a value with `..`",
    ?assertEqual({"a path stands in a record update only", Help},
                 {expression_refusal("Pool(name = \"p\", stats.indexed = 1)"),
                  expression_help("Pool(name = \"p\", stats.indexed = 1)")}),
    ?assertEqual("a path stands in a record update only", expression_refusal("Box(s.indexed = 1)")),
    Pattern = {"a path stands in a record update only, not in a pattern",
               "match the field with a constructor pattern of its own"},
    ?assertEqual(Pattern, refusal_and_help("fn f(p) = match p { Pool(stats.indexed = n) -> n }")),
    ?assertEqual(Pattern,
                 refusal_and_help("fn f(p) = match p { Pool(name = x, stats.indexed = n) -> n }")),
    {#enclosing{namespace = [], name = 'Pool', argument = none},
     #expected_field{kind = field, namespace = [], constructor_name = 'Pool', segments = [stats]}} =
        stopped_within(<<"Pool(..pool, stats.">>),
    {_, #expected_field{segments = [pool, stats]}} = stopped_within(<<"Site(..site, pool.stats.">>).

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

%% report §5.6, Appendix A's FieldSet and UpdateSet: a pun, `=seen`, is
%% `seen = seen` read textually, the tree the plain form makes, alone,
%% beside a plain field, in a record update and in a fill; the field spans
%% the pun from its `=`, the name its identifier. A pun in a constructor
%% the parser cannot tell is positional, `Some(=x)`, names a field, which
%% the checker refuses. Written after the code; the programs generated from
%% Appendix A reach the pun in every place the grammar admits it
pun_test() ->
    ?assertEqual(unspanned(expression("Snapshot(directory = directory, seen = seen)")),
                 unspanned(expression("Snapshot(=directory, =seen)"))),
    ?assertEqual(unspanned(expression("Snapshot(directory = directory, seen = s)")),
                 unspanned(expression("Snapshot(=directory, seen = s)"))),
    ?assertEqual(unspanned(expression("Snapshot(..p, seen = seen)")),
                 unspanned(expression("Snapshot(..p, =seen)"))),
    ?assertEqual(unspanned(expression("Operations(..Set, toList = toList)")),
                 unspanned(expression("Operations(..Set, =toList)"))),
    #e_constructor{args = {named, [#field_set{span = {1, 10, {1, 15}}, name = seen, path = [],
                                              expr = #e_var{span = {1, 11, {1, 15}},
                                                            namespace = [], name = seen}}]}} =
        expression("Snapshot(=seen)"),
    #e_constructor{name = 'Some', args = {named, [#field_set{name = x}]}} =
        expression("Some(=x)").

%% report §5.10, Appendix A's FieldPat: a pun in a pattern, `=seen`, is
%% `seen = seen`, binding seen, alone and beside a plain field pattern,
%% the field spanning the pun and the variable its identifier; written
%% after the code
pattern_pun_test() ->
    ?assertEqual(unspanned(pattern_of("Snapshot(seen = seen)")),
                 unspanned(pattern_of("Snapshot(=seen)"))),
    ?assertEqual(unspanned(pattern_of("Snapshot(dir = d, seen = seen)")),
                 unspanned(pattern_of("Snapshot(dir = d, =seen)"))),
    #p_constructor{args = {named, [#field_pattern{span = {1, 20, {1, 25}}, name = seen,
                                                  pattern = #p_var{span = {1, 21, {1, 25}},
                                                                   name = seen}}]}} =
        pattern_of("Snapshot(=seen)"),
    #p_constructor{name = 'Some', args = {named, [#field_pattern{name = x}]}} =
        pattern_of("Some(=x)").

%% Appendix A's FieldSet, UpdateSet and FieldPat: a pun is `=` and a name
%% alone, so what follows the name is refused where the fields end, and
%% what is no name after `=` where a field's name stands; an input that
%% stops after the `=` stops where a field's name stands, for completion
%% and `Shift-Tab` (report §11.2). Written after the code; it does not
%% cover the shell's completion itself, which reads the tag
pun_is_a_name_alone_test() ->
    ?assertEqual("expected `,` or `)` instead of `+`", expression_refusal("Snapshot(=count + 1)")),
    ?assertEqual("expected `,` or `)` instead of `.`",
                 expression_refusal("Pool(..p, =stats.hits)")),
    ?assertEqual("expected a name instead of the integer `1`", expression_refusal("Snapshot(=1)")),
    ?assertEqual("expected `,` or `)` instead of the reserved word `as`",
                 refusal("fn f(s) = match s { Snapshot(=seen as all) -> 0 }")),
    ?assertEqual({#enclosing{namespace = [], name = 'Snapshot', argument = none},
                  #expected_field{kind = field, namespace = [], constructor_name = 'Snapshot'}},
                 stopped_within(<<"Snapshot(=">>)),
    ?assertMatch({_, #expected_field{kind = field, constructor_name = 'Snapshot'}},
                 stopped_within(<<"match s { Snapshot(=">>)).

%% report §11.5, §5.4, §4.8: an `=` after an expression is answered by the
%% help that there is no assignment, on a first line that names what was
%% expected there: a block's statement, the prompt's input, a clause's
%% body, a condition, a match's scrutinee, a `receive`'s last clause, an
%% `if`'s branch, a parenthesis, a tuple's component, a list's element, a
%% bitstring's segment and a size in it, and a declaration's body where the
%% next declaration would begin. A regression test: a tuple's first
%% component was told the tuple had one, an `if`'s branch that the `if`
%% had no `else`, and a declaration's body got no help
an_equals_sign_after_an_expression_test() ->
    Assignment = "there is no assignment: `let` binds a name, and equality is written `==`",
    Declaration = "expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of `=`",
    ?assertEqual({"expected `;` or `}` instead of `=`", Assignment},
                 refusal_and_help("fn f(total : Int) : Int = { total = total + 1; total }")),
    ?assertEqual({"expected `;` or `}` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : Int = { x = 1; x }")),
    ?assertEqual({"expected `;` or `}` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : Int = { let y = x = 1; y }")),
    {error, #diagnostic{message = AtPrompt, help = PromptHelp}} =
        ern_parser:parse_statement("total = total + 1"),
    ?assertEqual({"expected end of input instead of `=`", Assignment}, {AtPrompt, PromptHelp}),
    ?assertEqual({"expected end of input instead of `=`", Assignment},
                 expression_refusal_and_help("x = 1")),
    ?assertEqual({"expected `}` instead of `=`", Assignment},
                 expression_refusal_and_help("match x { Some(y) -> y = 1 }")),
    ?assertEqual({"expected `}` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : Int = match x { 1 -> 2 | _ -> x = 3 }")),
    ?assertEqual({"expected `{` instead of `=`", Assignment},
                 expression_refusal_and_help("match x = 1 { y -> y }")),
    ?assertEqual({"expected `}` instead of `=`", Assignment},
                 expression_refusal_and_help("receive { x -> x = 1 }")),
    ?assertEqual({"expected `then` instead of `=`", Assignment},
                 expression_refusal_and_help("if x = 1 then 2 else 3")),
    ?assertMatch({error, #diagnostic{message = "expected `else` instead of `=`",
                                     help = Assignment, span = {1, 61, _}}},
                 ern_parser:parse_string("fn a(ready : Bool, count : Int) : Int ="
                                         " if ready then count = count + 1 else count")),
    ?assertEqual({"expected `)` instead of `=`", Assignment},
                 expression_refusal_and_help("(x = 1)")),
    ?assertEqual({"expected `)` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : Int = (x = 1)")),
    ?assertMatch({error, #diagnostic{message = "expected `,` or `)` instead of `=`",
                                     help = Assignment, span = {1, 35, _}}},
                 ern_parser:parse_string("fn a(x : Int) : #(Int, Int) = #(x = 1, y = 2)")),
    ?assertEqual({"expected `,` or `)` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : #(Int, Int) = #(x = 1)")),
    ?assertEqual({"expected `,` or `)` instead of `=`", Assignment},
                 expression_refusal_and_help("#(a, x = 1)")),
    ?assertEqual({"expected `,` or `]` instead of `=`", Assignment},
                 expression_refusal_and_help("[x = 1]")),
    ?assertEqual({"expected `,` or `]` instead of `=`", Assignment},
                 refusal_and_help("fn a(x : Int) : List(Int) = [x = 1]")),
    ?assertEqual({"expected `,` or `>>` instead of `=`", Assignment},
                 expression_refusal_and_help("<<x = 1>>")),
    ?assertEqual({"expected `)` instead of `=`", Assignment},
                 expression_refusal_and_help("<<x:size(8 = 1)>>")),
    ?assertEqual({"expected `)` instead of `=`", Assignment},
                 expression_refusal_and_help("<<x:size(8)-unit(8 = 1)>>")),
    ?assertEqual({Declaration, Assignment},
                 refusal_and_help("fn isZero(x : Int) : Bool = x = 0")),
    ?assertEqual({Declaration, Assignment}, refusal_and_help("let flag : Bool = 1 = 1")),
    ?assertEqual({Declaration, Assignment},
                 refusal_and_help("fn a(x : Int) : Bool = x > 0 && x = 1")),
    %% a declaration's place after no body, at the module's start or after
    %% a type, follows no expression
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of `=`", undefined},
                 refusal_and_help("= 1")),
    ?assertEqual({Declaration, undefined}, refusal_and_help("type T = A\n= 1")).

%% report §11.5, §5.2: an `=` after a function call's argument is answered
%% by the help that an argument is given by its position
an_equals_sign_after_an_argument_test() ->
    Refusal = {"expected `,` or `)` instead of `=`",
               "an argument is given by its position, and equality is written `==`"},
    ?assertEqual(Refusal, expression_refusal_and_help("area(width = 2, height = 3)")),
    ?assertEqual(Refusal, expression_refusal_and_help("List.map(xs = 1)")),
    ?assertEqual(Refusal, refusal_and_help("fn a(x : Int) : Int = f(x = 1)")).

%% report §11.5, §5.6, §5.9, §6.3: an `=` after a constructor's argument,
%% where it may name a field, and where a clause's `->` is expected, after a
%% pattern, a guard or an `after`'s time, where it may stand for `->`, has no
%% help. A regression test: an `after`'s time and a guard were told that
%% there is no assignment
an_equals_sign_without_a_help_test() ->
    Item = {"expected `,` or `)` instead of `=`", undefined},
    Arrow = {"expected `->` instead of `=`", undefined},
    ?assertEqual(Item, expression_refusal_and_help("Some(f(x) = 1)")),
    ?assertEqual(Item, refusal_and_help("fn a(x : Int) : Option(Int) = Some(f(x) = 1)")),
    ?assertEqual(Item, refusal_and_help("fn a(x : Int) : P = P(x + 1 = 2)")),
    ?assertEqual(Item, refusal_and_help("fn a(a : Int) : Point = Point(x = a = 1, y = 2)")),
    ?assertEqual(Item, expression_refusal_and_help("P(..p = 1)")),
    ?assertEqual(Item, expression_refusal_and_help("P(a, b = 1)")),
    ?assertEqual(Arrow, expression_refusal_and_help("match x { y = 1 -> y }")),
    ?assertEqual(Arrow, refusal_and_help("fn a(x : Int) : Int = match x { y = 1 -> y }")),
    ?assertEqual(Arrow,
                 refusal_and_help("fn a(x : Option(Int)) : Int = match x { Some(y) = y }")),
    ?assertEqual(Arrow, expression_refusal_and_help("match x { y when y = 1 -> y }")),
    ?assertEqual(Arrow, expression_refusal_and_help("match x { y when y > 0 = y }")),
    ?assertEqual(Arrow, refusal_and_help("fn a() : Int receiving Int ="
                                         " receive { n -> n | after 1000 = 0 }")).

%% report §11.5: the name `import` where a declaration stands, or before a
%% type name in a block or at the prompt, is answered by the help that there
%% is no `import`
there_is_no_import_test() ->
    Help = "there is no `import`: a module is named where it is used, as `List.map`",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `import`", Help},
                 refusal_and_help("import List\nfn f() : Int = 1")),
    ?assertEqual({"the type name `List` cannot follow an expression", Help},
                 refusal_and_help("fn f() : Int = { import List; 1 }")),
    {error, #diagnostic{message = AtPrompt, help = PromptHelp}} =
        ern_parser:parse_statement("import List"),
    ?assertEqual({"the type name `List` cannot follow an expression", Help},
                 {AtPrompt, PromptHelp}),
    ?assertEqual({"the name `import` cannot follow an expression", Help},
                 expression_refusal_and_help("f() import List")),
    ?assertEqual("a call is written `f(x)`, and statements are separated by `;`",
                 expression_help("imports List")).

%% report §11.2: an input at the prompt, read as an expression or as a
%% statement, that opens with `=`, as the line after a `type T` that Enter
%% ran, is refused with the help that writes the `=` at the end of the line
%% before it, whatever follows the `=`
an_input_opening_with_equals_test() ->
    Refused = {"expected an expression instead of `=`",
               "an input ends with its line; write the `=` at the end of the line before it"},
    ?assertEqual(Refused, expression_refusal_and_help("= A | B")),
    {error, #diagnostic{message = Message, help = Help}} = ern_parser:parse_statement("= A | B"),
    ?assertEqual(Refused, {Message, Help}),
    ?assertEqual(Refused, expression_refusal_and_help("=1")).

%% report §11.5, §4.2: an input at the prompt that begins with the name
%% `import` has the help that there is no `import` whatever follows the
%% name, read as an expression and as a statement; one that parses, a use
%% of a name the session binds, is no refusal, and the name later in an
%% input keeps the help it has there. A regression test: `import counter`
%% had the help for a call
import_at_the_prompt_test() ->
    Help = "there is no `import`: a module is named where it is used, as `List.map`",
    ?assertEqual({"the name `counter` cannot follow an expression", Help},
                 expression_refusal_and_help("import counter")),
    ?assertEqual({"the name `gleam` cannot follow an expression", Help},
                 expression_refusal_and_help("import gleam/io")),
    ?assertEqual({"expected end of input instead of `{`", Help},
                 expression_refusal_and_help("import { a } from \"b\"")),
    {error, #diagnostic{help = StatementHelp}} = ern_parser:parse_statement("import counter"),
    ?assertEqual(Help, StatementHelp),
    ?assertMatch({ok, #e_call{callee = #e_var{name = import}}}, ern_parser:parse_expr("import(1)")),
    ?assertMatch({ok, #e_binop{left = #e_var{name = import}}}, ern_parser:parse_expr("import + 1")),
    ?assertEqual("a call is written `f(x)`, and statements are separated by `;`",
                 expression_help("f(import) counter")).

%% report §11.5, §4.2: the name `open` where a declaration stands, before a
%% type name, and at the start of an input at the prompt, has the help that
%% there is no `open`, as `import` has
there_is_no_open_test() ->
    Help = "there is no `open`: a module is named where it is used, as `List.map`",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `open`", Help},
                 refusal_and_help("open List\nfn f() : Int = 1")),
    ?assertEqual({"the type name `List` cannot follow an expression", Help},
                 refusal_and_help("fn f() : Int = { let open = 1; open List }")),
    ?assertEqual({"the name `open` cannot follow an expression", Help},
                 expression_refusal_and_help("f() open List")),
    ?assertEqual({"the name `lists` cannot follow an expression", Help},
                 expression_refusal_and_help("open lists")),
    {error, #diagnostic{help = StatementHelp}} = ern_parser:parse_statement("open List"),
    ?assertEqual(Help, StatementHelp),
    ?assertEqual("a call is written `f(x)`, and statements are separated by `;`",
                 expression_help("f(open) counter")).

%% report §11.5, §4.2: the name `import` or `open` before a type name as an
%% operator's right operand has the help that there is no `import`, or no
%% `open`, as it has where it stands alone. A regression test: `1 + import
%% List` had the help for a call
import_after_an_operator_test() ->
    Refusal = "the type name `List` cannot follow an expression",
    ?assertEqual({Refusal, "there is no `import`: a module is named where it is used, as"
                           " `List.map`"},
                 refusal_and_help("fn f() : Int = { let a = 1 + import List; a }")),
    ?assertEqual({Refusal, "there is no `open`: a module is named where it is used, as"
                           " `List.map`"},
                 refusal_and_help("fn f() : Int = g(1) + open List")),
    ?assertEqual({Refusal, "there is no `import`: a module is named where it is used, as"
                           " `List.map`"},
                 expression_refusal_and_help("!import List")).

%% report §11.5, §4.1, §4.2: a `-` where a declaration stands writes an
%% Erlang attribute, and has the help that a module has none, or before the
%% name `import` the help that there is no `import`
an_attribute_test() ->
    Refusal = "expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
              " `foreign`) instead of `-`",
    Attribute = "a module has no attributes: its name is its file's, and `export` stands before"
                " what it exports",
    ?assertEqual({Refusal, Attribute}, refusal_and_help("-module(foo).\nfn f() : Int = 1")),
    ?assertEqual({Refusal, Attribute}, refusal_and_help("-export([f/1]).")),
    ?assertEqual({Refusal, Attribute}, refusal_and_help("-type t() :: integer().")),
    ?assertEqual({Refusal, "there is no `import`: a module is named where it is used, as"
                           " `List.map`"},
                 refusal_and_help("-import(lists, [map/2]).")),
    ?assertEqual({Refusal, undefined}, refusal_and_help("-Foo")),
    ?assertEqual({"expected a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of `-`", undefined},
                 refusal_and_help("type T = A\n- 1")).

%% report §11.5, §2.2: a `%` where an expression or a declaration stands
%% begins an Erlang comment
a_percent_comment_test() ->
    Help = "a comment begins with `//`",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of `%`", Help},
                 refusal_and_help("%% a comment\nfn f() : Int = 1")),
    ?assertEqual({"expected an expression instead of `%`", Help},
                 expression_refusal_and_help("{ % a note\n1 }")),
    ?assertEqual({"expected an expression instead of `%`", Help},
                 expression_refusal_and_help("1 %% a note")),
    ?assertMatch(#e_binop{operator = '%'}, expression("5 % 2")).

%% report §11.5, §4.5: an `=` after a parameter, where §4.7 refuses no
%% mark, gives it a default value, which no parameter has
a_default_value_test() ->
    Refusal = {"expected `,` or `)` instead of `=`", "a parameter has no default value"},
    ?assertEqual(Refusal, refusal_and_help("fn f(x = 1) : Int = x")),
    ?assertEqual(Refusal, refusal_and_help("fn f(x : Int = 1) : Int = x")),
    ?assertEqual(Refusal, refusal_and_help("fn f(a : Int, b : List(Int) = []) : Int = a")),
    ?assertEqual(Refusal, expression_refusal_and_help("fn(x : Int = 1) = x")),
    ?assertEqual(Refusal, refusal_and_help("foreign fn f(x : Int = 1) : Int = \"erlang:abs/1\"")),
    ?assertEqual({"the equality mark is written in a foreign function's parameters alone",
                  "write `a`; the compiler infers the mark"},
                 refusal_and_help("fn f(x : a = 1) : Int = 1")).

%% report §11.5, §4.8: Erlang's `=<` and `/=`, an `=` straight before a `<`
%% and straight after a `/`; apart from them the `=` assigns and divides,
%% and after a constructor's argument it has no help
an_erlang_comparison_test() ->
    LessOrEqual = "less than or equal is written `<=`",
    Inequality = "inequality is written `!=`",
    ?assertEqual({"expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of `=`", LessOrEqual},
                 refusal_and_help("fn f(a : Int, b : Int) : Bool = a =< b")),
    ?assertEqual({"expected end of input instead of `=`", LessOrEqual},
                 expression_refusal_and_help("a =< b")),
    ?assertEqual({"expected `,` or `)` instead of `=`", LessOrEqual},
                 expression_refusal_and_help("f(a =< b)")),
    ?assertEqual({"expected an expression instead of `=`", Inequality},
                 expression_refusal_and_help("a /= b")),
    ?assertEqual({"expected an expression instead of `=`", Inequality},
                 refusal_and_help("fn f(a : Int, b : Int) : Bool = a /= b")),
    ?assertEqual({"expected an expression instead of `=`", LessOrEqual},
                 expression_refusal_and_help("a /=< b")),
    ?assertEqual({"expected end of input instead of `=`",
                  "there is no assignment: `let` binds a name, and equality is written `==`"},
                 expression_refusal_and_help("a = < b")),
    ?assertEqual({"expected an expression instead of `=`", undefined},
                 expression_refusal_and_help("a / = b")),
    ?assertEqual({"expected `,` or `)` instead of `=`", undefined},
                 expression_refusal_and_help("Some(f(a) =< b)")).

%% report §11.5, §5.6: an `=` after a field's selection changes the field,
%% which a record built anew with `..` does; after a call's argument the
%% argument's help stands, and where a clause's `->` is expected none
an_equals_sign_after_a_selection_test() ->
    Help = "there is no assignment: a record with a field changed is a new value,"
           " `Point(..p, x = 1)`",
    ?assertEqual({"expected `;` or `}` instead of `=`", Help},
                 refusal_and_help("fn a(p : Point) : Point = { p.x = 2; p }")),
    ?assertEqual({"expected end of input instead of `=`", Help},
                 expression_refusal_and_help("p.age = 2")),
    ?assertEqual({"expected `,` or `)` instead of `=`",
                  "an argument is given by its position, and equality is written `==`"},
                 expression_refusal_and_help("f(p.x = 1)")),
    ?assertEqual({"expected `->` instead of `=`", undefined},
                 expression_refusal_and_help("match n { m when m.size = 1 -> 1 | _ -> 0 }")).

%% report §11.5, §3.2, §5.4: a `,` after a statement of a block writes a
%% tuple or separates statements as another language does; in parentheses
%% it is a tuple's alone
a_comma_after_a_statement_test() ->
    Help = "a tuple is written `#(a, b)`, and statements are separated by `;`",
    ?assertEqual({"expected `;` or `}` instead of `,`", Help},
                 expression_refusal_and_help("{inc, 5}")),
    ?assertEqual({"expected `;` or `}` instead of `,`", Help},
                 refusal_and_help("fn f() : Int = { let x = 1, 2; x }")),
    ?assertEqual({"expected `)` instead of `,`", "a tuple is written `#(a, b)`"},
                 expression_refusal_and_help("(1, 2)")),
    ?assertEqual({"expected end of input instead of `,`", undefined},
                 expression_refusal_and_help("1, 2")).

%% report §11.5, §5.6: a `:` after a named field's value, a pun's among
%% them, or after an update's base follows no field's name, and has no
%% help, a name after it among them, which is no module's function. A
%% regression test: the help wrote the value or the base as a field's name
a_colon_after_a_named_field_test() ->
    Item = {"expected `,` or `)` instead of `:`", undefined},
    ?assertEqual(Item, expression_refusal_and_help("P(x = y : Int)")),
    ?assertEqual(Item, refusal_and_help("fn f(y : Int) : P = P(x = y : Int)")),
    ?assertEqual(Item, expression_refusal_and_help("P(..p : 1)")),
    ?assertEqual(Item, expression_refusal_and_help("P(..p, x = y : 1)")),
    ?assertEqual(Item, expression_refusal_and_help("P(x = y : z)")),
    ?assertEqual(Item, expression_refusal_and_help("P(=y : z)")).

%% report §11.5, §5.6, §5.10: a `:` after a constructor's argument that is
%% a name, in a construction or a constructor's pattern, gives a field its
%% value as another language's record does; an argument that is no name,
%% and a call's, have no help
a_field_colon_test() ->
    Item = "expected `,` or `)` instead of `:`",
    Field = fun(Name) -> "a field takes its value with `=`, `" ++ Name ++ " = ...`" end,
    ?assertEqual({Item, Field("made")},
                 expression_refusal_and_help("Tally(made : 0, refused : 0)")),
    ?assertEqual({"expected `=` instead of `:`", Field("refused")},
                 expression_refusal_and_help("Tally(made = 0, refused : 0)")),
    ?assertEqual({Item, Field("b")}, expression_refusal_and_help("P(a, b : 1)")),
    ?assertEqual({"expected `)` instead of `:`", Field("x")},
                 expression_refusal_and_help("match p { P(x : px) -> px }")),
    ?assertEqual({"expected `=` instead of `:`", Field("y")},
                 expression_refusal_and_help("match p { P(x = 1, y : py) -> py }")),
    ?assertEqual({Item, Field("y")}, expression_refusal_and_help("match p { P(1, y : py) -> py }")),
    ?assertEqual({Item, undefined}, expression_refusal_and_help("P(f(x) : 1)")),
    ?assertEqual({"expected `)` instead of `:`", undefined},
                 expression_refusal_and_help("match p { P(1 : px) -> px }")),
    ?assertEqual({Item, undefined}, expression_refusal_and_help("g(x : Int)")).

%% report §11.5, §4.2, §4.7: a `:` after a name, a type name or a
%% qualified name in an expression, where a name follows it, names another
%% language's module function, and after a name, which may name a module of
%% Erlang's, `erlang:node`, the `foreign fn` that declares one of its
%% functions; a type after it is no name, and in a pattern, which holds no
%% module's function, the row does not stand
a_module_colon_test() ->
    Help = "a module's function is written with `.`, as `List.map`",
    Erlang = "a module's function is written with `.`, as `List.map`, and a function of Erlang's"
             " is declared as a `foreign fn`",
    ?assertEqual({"expected end of input instead of `:`", Erlang},
                 expression_refusal_and_help("lists:map(f, xs)")),
    ?assertEqual({"expected end of input instead of `:`", Erlang},
                 expression_refusal_and_help("erlang:node()")),
    ?assertEqual({"expected end of input instead of `:`", Help},
                 expression_refusal_and_help("Counter:count(0)")),
    ?assertEqual({"expected end of input instead of `:`", Help},
                 expression_refusal_and_help("List.map:count(0)")),
    ?assertEqual({"expected `;` or `}` instead of `:`", Help},
                 expression_refusal_and_help("{ Geo.Point:x(1); 1 }")),
    ?assertEqual({"expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of `:`", Erlang},
                 refusal_and_help("fn f() : Unit = io:format(1)")),
    ?assertEqual({"expected end of input instead of `:`", undefined},
                 expression_refusal_and_help("f(x):y")),
    ?assertEqual({"expected end of input instead of `:`", undefined},
                 expression_refusal_and_help("x : Int")),
    ?assertEqual({"expected `,` or `]` instead of `:`", undefined},
                 refusal_and_help("fn f(xs : List(Int)) : Int ="
                                  " match xs { [x:rest] -> x | _ -> 0 }")),
    ?assertEqual({"expected `,` or `]` instead of `:`", Erlang},
                 refusal_and_help("fn f(x : Int, rest : List(Int)) : List(Int) = [x:rest]")).

%% report §11.5, §5.3: a `->` after an expression writes another
%% language's lambda; where an `if`'s `then` is expected it has no help
a_lambda_arrow_test() ->
    Help = "a lambda is written `fn(x) = x + 1`",
    ?assertEqual({"expected `,` or `)` instead of `->`", Help},
                 expression_refusal_and_help("spawn(fun() -> Unit end)")),
    ?assertEqual({"expected end of input instead of `->`", Help},
                 expression_refusal_and_help("x -> x + 1")),
    ?assertEqual({"expected `then` instead of `->`", undefined},
                 expression_refusal_and_help("if x > 0 -> 1")).

%% report §11.5, §5.9, §5.4: a `;` after a clause's body separates clauses
%% as another language does
a_semicolon_after_a_clause_test() ->
    Help = "clauses are separated by `|`, and a clause of several statements is a block,"
           " `p -> { a; b }`",
    ?assertEqual({"expected `}` instead of `;`", Help},
                 expression_refusal_and_help("receive { A -> Unit ; B -> Unit }")),
    ?assertEqual({"expected `}` instead of `;`", Help},
                 expression_refusal_and_help("match m { A -> f(); g() | B -> Unit }")),
    ?assertEqual({"expected `}` instead of `;`", Help},
                 expression_refusal_and_help("receive { A -> 1 | after 10 -> 2; 3 }")),
    ?assertMatch(#e_block{}, expression("{ match m { A -> 1 }; 2 }")).

%% report §11.5, §5.9, §5.4: a name, a type name, a literal, a `_`, a `#(`
%% or a `[` after a clause's body, where it begins a pattern that `or`,
%% `when` or `->` follows, begins the next clause without its `|`, on a
%% later line and on the body's line alike, in a `match` and a `receive`,
%% after a body that ends in an `if`'s `else` branch, a lambda's body or an
%% `after` clause's; the rows above it in the table keep their helps there,
%% an `andalso`, a `div`, an `end`, an `import` before a type name and a
%% token after `case`, `not`, `catch` or `return`; a name that no `->`
%% follows keeps the help of a call, and so does a block's statement
a_clause_without_its_bar_test() ->
    Help = "clauses are separated by `|`, and a clause of several statements is a block,"
           " `p -> { a; b }`",
    Call = "a call is written `f(x)`, and statements are separated by `;`",
    Clauses = fun(First, Second) -> "match x {\n  " ++ First ++ "\n  " ++ Second ++ "\n}" end,
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("Some(n) -> \"some\"", "None -> \"none\""))),
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 refusal_and_help("fn f(x : Option(Int)) : Int = " ++
                                  Clauses("Some(n) -> n", "None -> 0"))),
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 expression_refusal_and_help("receive {\n  Some(n) -> n\n  None -> 0\n}")),
    ?assertEqual({"the name `n` cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("1 -> 2", "n -> n"))),
    ?assertEqual({"the integer `3` cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("1 -> 2", "3 -> 4"))),
    ?assertEqual({"a string literal cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("\"a\" -> 1", "\"b\" -> 2"))),
    ?assertEqual({"expected `}` instead of `_`", Help},
                 expression_refusal_and_help(Clauses("Some(n) -> n", "_ -> 0"))),
    ?assertEqual({"expected `}` instead of `#(`", Help},
                 expression_refusal_and_help(Clauses("#(1, n) -> n", "#(_, _) -> 0"))),
    ?assertEqual({"expected `}` instead of `[`", Help},
                 expression_refusal_and_help(Clauses("[] -> 0", "[_] -> 1"))),
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("Some(n) -> if n > 0 then 1 else 2",
                                                     "None -> 0"))),
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 expression_refusal_and_help(Clauses("Some(n) -> fn() = n", "None -> fn() = 0"))),
    ?assertEqual({"expected `}` instead of `_`", Help},
                 expression_refusal_and_help(Clauses("Some(n) -> fn() = n", "_ -> fn() = 0"))),
    ?assertEqual({"the type name `B` cannot follow an expression", Help},
                 expression_refusal_and_help("receive {\n  A -> 1\n  | after 10 -> 2\n"
                                             "  B -> 3\n}")),
    ?assertEqual({"the name `end` cannot follow an expression",
                  "there is no `end`: a `match`, a `receive` and a block end at `}`"},
                 expression_refusal_and_help(Clauses("Some(n) -> 1", "end"))),
    ?assertEqual({"the name `andalso` cannot follow an expression",
                  "they are written `&&` and `||`"},
                 expression_refusal_and_help(Clauses("Some(n) -> n > 0", "andalso n < 9 -> 1"))),
    ?assertEqual({"the name `div` cannot follow an expression",
                  "integer division is written `/`, its remainder `%`"},
                 expression_refusal_and_help(Clauses("Some(n) -> n", "div 2 -> 1"))),
    ?assertEqual({"the name `import` cannot follow an expression",
                  "there is no `import`: a module is named where it is used, as `List.map`"},
                 expression_refusal_and_help(Clauses("Some(n) -> n", "import List"))),
    ?assertEqual({"the name `n` cannot follow an expression",
                  "a `match` is written `match x { 1 -> a | _ -> b }`"},
                 expression_refusal_and_help(Clauses("Some(n) -> case", "n -> 1"))),
    ?assertEqual({"the name `n` cannot follow an expression", "negation is written `!b`"},
                 expression_refusal_and_help(Clauses("Some(n) -> not", "n -> 1"))),
    ?assertEqual({"the name `n` cannot follow an expression",
                  "nothing catches a fault: a failure a program expects is a value, an `Either`"},
                 expression_refusal_and_help(Clauses("Some(n) -> catch", "n -> 1"))),
    ?assertEqual({"the integer `0` cannot follow an expression",
                  "there is no `return`: a block's value is its last expression's"},
                 expression_refusal_and_help(Clauses("Some(n) -> return", "0"))),
    ?assertEqual({"the name `n` cannot follow an expression", Call},
                 expression_refusal_and_help("match x { Some(n) -> show n }")),
    ?assertEqual({"the type name `None` cannot follow an expression", Help},
                 expression_refusal_and_help("match x { Some(n) -> n None -> 0 }")),
    ?assertEqual({"the integer `2` cannot follow an expression", Help},
                 expression_refusal_and_help("match x { 1 -> 10 2 -> 20 }")),
    ?assertEqual({"the integer `2` cannot follow an expression", Help},
                 expression_refusal_and_help("match x {\n  1 -> 10\n  2 -> 20\n}")),
    ?assertEqual({"the integer `3` cannot follow an expression", Help},
                 expression_refusal_and_help("match x { 1 -> 2 3 or 4 -> 5 }")),
    ?assertEqual({"the name `n` cannot follow an expression", Help},
                 expression_refusal_and_help("match x { 1 -> 2 n when n > 0 -> 3 }")),
    ?assertEqual({"the type name `Some` cannot follow an expression", Help},
                 expression_refusal_and_help("receive { None -> 0 Some(#(a, [b])) -> b }")),
    ?assertEqual({"expected `}` instead of `_`", Help},
                 expression_refusal_and_help("match x { 1 -> 2 _ -> 3 }")),
    ?assertEqual({"expected `}` instead of `#(`", Help},
                 expression_refusal_and_help("match x { 1 -> 2 #(_, _) -> 3 }")),
    ?assertEqual({"expected `}` instead of `[`", Help},
                 expression_refusal_and_help("match x { 1 -> 2 [_] -> 3 }")),
    ?assertEqual({"the name `n` cannot follow an expression", Call},
                 expression_refusal_and_help("match x {\n  Some(m) -> show\n  n\n}")),
    ?assertEqual({"the type name `None` cannot follow an expression", Call},
                 expression_refusal_and_help("match x { Some(n) -> n None + 0 }")),
    ?assertEqual({"expected `}` instead of `_`", undefined},
                 expression_refusal_and_help("match x { 1 -> 2 _ }")),
    ?assertEqual({"the integer `2` cannot follow an expression", Call},
                 expression_refusal_and_help("{\n  1\n  2 -> 3\n}")).

%% report §11.5, §5.10, Appendix E.5: a `<>` after a pattern takes a part of
%% a string, as Erlang's `++` does, which no pattern does: in a clause, a
%% `receive`'s clause, a block's `let` and its `<-`, a parameter, a lambda's
%% parameter and a pattern inside another, a constructor's, a tuple's, a
%% list's, a field's and one in parentheses; after an annotation it follows
%% a type and has no help, and in an expression it concatenates
a_string_part_in_a_pattern_test() ->
    Help = "no pattern takes a part of a string; match on `String.stripPrefix` or"
           " `String.stripSuffix`",
    ?assertEqual({"expected `->` instead of `<>`", Help},
                 expression_refusal_and_help("match line { \"inc \" <> rest -> 1 | _ -> 0 }")),
    ?assertEqual({"expected `->` instead of `<>`", Help},
                 refusal_and_help("fn f(line : String) : Int ="
                                  " match line { \"inc \" <> rest -> 1 | _ -> 0 }")),
    ?assertEqual({"expected `->` instead of `<>`", Help},
                 expression_refusal_and_help("receive { \"inc \" <> rest -> 1 }")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of `<>`", Help},
                 expression_refusal_and_help("{ let \"inc \" <> rest = line; 1 }")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of `<>`", Help},
                 expression_refusal_and_help("{ let \"inc \" <> rest <- line; Right(1) }")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", Help},
                 refusal_and_help("fn f(\"inc \" <> rest) : Int = 1")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", Help},
                 expression_refusal_and_help("fn(\"inc \" <> rest) = 1")),
    ?assertEqual({"expected `)` instead of `<>`", Help},
                 expression_refusal_and_help("match x { Some(\"inc \" <> rest) -> 1 }")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", Help},
                 expression_refusal_and_help("match x { P(1, \"inc \" <> rest) -> 1 }")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", Help},
                 expression_refusal_and_help("match x { #(\"inc \" <> rest, _) -> 1 }")),
    ?assertEqual({"expected `,` or `]` instead of `<>`", Help},
                 expression_refusal_and_help("match x { [\"inc \" <> rest] -> 1 }")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", Help},
                 expression_refusal_and_help("match x { P(a = \"inc \" <> rest) -> 1 }")),
    ?assertEqual({"expected `)` instead of `<>`", Help},
                 expression_refusal_and_help("match x { (\"inc \" <> rest) -> 1 }")),
    ?assertEqual({"expected `=` or `<-` instead of `<>`", undefined},
                 expression_refusal_and_help("{ let s : String <> rest = line; 1 }")),
    ?assertEqual({"expected `,` or `)` instead of `<>`", undefined},
                 refusal_and_help("fn f(s : String <> rest) : Int = 1")),
    ?assertMatch(#e_binop{operator = '<>'}, expression("\"inc \" <> rest")).

%% report §11.5, §6.2: a `!` after an expression sends as Erlang does
a_send_bang_test() ->
    Help = "a send is written `send(address, message)`",
    ?assertEqual({"expected end of input instead of `!`", Help},
                 expression_refusal_and_help("counter ! 5")),
    ?assertEqual({"expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of `!`", Help},
                 refusal_and_help("fn f(pid, m) = pid ! m")).

%% report §11.5, §5.4: the token after a `.`, where it is a `}`, the end of
%% the input, `fn` or `let`, follows a statement ended with a `.` as Erlang
%% ends a form; such an input ends where the grammar expects more, which
%% completion reads, though the prompt runs it (§11.2). A type name after
%% a `.` that follows an expression names no field, on its line or the
%% next, and has the help too, written with the fix
a_closing_dot_test() ->
    Help = "nothing ends with `.`, and statements are separated by `;`",
    ?assertEqual({"expected a field's name instead of the type name `Io`", Help},
                 refusal_and_help("fn f() : Unit = {\n  Io.println(\"a\").\n"
                                  "  Io.println(\"b\")\n}")),
    ?assertEqual({"expected a field's name instead of the type name `Io`", Help},
                 refusal_and_help("fn f() : Unit = Io.println(\"a\").\nIo.println(\"b\")")),
    ?assertEqual({"expected a field's name instead of `}`", Help},
                 refusal_and_help("fn f() : Unit = { Io.println(\"a\"). }")),
    ?assertEqual({"expected a field's name instead of the end of input", Help},
                 refusal_and_help("fn f() : Unit = Io.println(\"a\").")),
    ?assertEqual({"`fn` is a reserved word, and names nothing", Help},
                 refusal_and_help("fn f() : Int = 1.\nfn g() : Int = 2")),
    ?assertEqual({"expected a name after `.` instead of the end of input", Help},
                 refusal_and_help("fn f() : Int = Io.")),
    ?assert(is_incomplete_expression("Io.println(\"a\").")),
    ?assertEqual({"expected a field's name instead of the type name `Y`", Help},
                 expression_refusal_and_help("x.Y")),
    ?assertEqual({"`let` is a reserved word, and names nothing", Help},
                 expression_refusal_and_help("x.let")),
    ?assertEqual({"`fn` is a reserved word, and names nothing", Help},
                 refusal_and_help("fn f() : Int = 1. fn g() : Int = 2")),
    ?assertEqual({"`let` is a reserved word, and names nothing", Help},
                 expression_refusal_and_help("{ let x = y.\nlet z = x; z }")).

%% report §11.5, §2.1, Appendix A: the token after a `.` is read by what it
%% is, never by its line. The name `use` before a type name, or a
%% declaration's word before a token that may follow it there, has the
%% help of a closing `.` on either line, wherever the `.` stands; so does
%% the end of the input after a `use`'s or a path's `.`. `record.type`
%% alone is refused as a reserved word. Any other token after the `.`
%% selects or qualifies across a line. A regression test: `42.` before
%% `export fn` or `type` on the next line selected a field `export`, or
%% refused `type Color` as an expression
the_token_after_a_dot_test() ->
    Help = "nothing ends with `.`, and statements are separated by `;`",
    Reserved = fun(Word) -> {"`" ++ Word ++ "` is a reserved word, and names nothing", Help} end,
    [begin
         ?assertEqual(Reserved("export"),
                      refusal_and_help("fn answer() : Int = 42." ++ Gap
                                       ++ "export fn main() : Unit = {}")),
         ?assertEqual(Reserved("type"),
                      refusal_and_help("fn answer() : Int = 42." ++ Gap ++ "type Color = Red")),
         ?assertEqual(Reserved("abstract"),
                      refusal_and_help("let x = 1." ++ Gap ++ "abstract type S = S(Int)")),
         ?assertEqual(Reserved("foreign"),
                      refusal_and_help("let x = a." ++ Gap ++ "foreign type Pid")),
         ?assertEqual(Reserved("type"),
                      refusal_and_help("let x = Io." ++ Gap ++ "type alias A = Int")),
         ?assertEqual({"expected a field's name instead of the name `use`", Help},
                      refusal_and_help("fn f() = 1\nlet x = a." ++ Gap ++ "use Lib.Box")),
         ?assertEqual({"expected a type name after `.` instead of the name `use`", Help},
                      refusal_and_help("use Lib." ++ Gap ++ "use Box.C\nfn f() = 1")),
         ?assertEqual(Reserved("fn"), refusal_and_help("use Lib.Box." ++ Gap ++ "fn f() = 1")),
         ?assertMatch({_, Help}, refusal_and_help("fn Coin." ++ Gap ++ "fn g() = 1")),
         ?assertMatch({_, Help}, refusal_and_help("fn f(x : a) : Int needs a." ++ Gap
                                                  ++ "export fn g() = 1"))
     end || Gap <- [" ", "\n"]],
    ?assertEqual({"`type` is a reserved word, and names nothing", undefined},
                 expression_refusal_and_help("record.type")),
    ?assertEqual({"`export` is a reserved word, and names nothing", undefined},
                 expression_refusal_and_help("record.export + 1")),
    ?assertEqual({"`type` is a reserved word, and names nothing", Help},
                 expression_refusal_and_help("record.type T")),
    ?assertMatch({error, #diagnostic{help = Help, incomplete = true, expected = typename}},
                 ern_parser:parse_string("use Lib.")),
    ?assertMatch({error, #diagnostic{help = Help, incomplete = true}},
                 ern_parser:parse_expr("Stats(..s, stats.")),
    ?assertMatch({error, #diagnostic{help = Help, incomplete = true}},
                 ern_parser:parse_string("fn f(x : a) : Int needs a.")),
    ?assertMatch(#e_selection{field = y}, expression("x.\ny")),
    ?assertMatch(#e_selection{field = y}, expression("x. // a comment\ny")),
    ?assertMatch(#e_selection{field = y}, expression("x. /* a\ncomment */ y")),
    ?assertMatch(#e_selection{field = use}, expression("x.\nuse")),
    ?assertMatch(#e_call{callee = #e_var{namespace = ['Io'], name = println}},
                 expression("Io.\nprintln(1)")),
    ?assertMatch(#e_call{callee = #e_var{namespace = ['Net', 'Http'], name = parse}},
                 expression("Net.\nHttp.parse(x)")),
    ?assertMatch(#let_declaration{annotation = #t_named{namespace = ['Map'], name = 'Map'}},
                 declaration("let m : Map.\nMap(Int, Int) = x")),
    ?assertMatch(#e_match{}, expression("match x { Option.\nSome(y) -> y }")),
    ?assertMatch(#fn_declaration{member_of = 'Coin', name = compare},
                 declaration("fn Coin.\ncompare(a : Coin, b : Coin) : Int = 0")),
    ?assertMatch(#fn_declaration{requirement = [#member{name = show}]},
                 declaration("fn f(x : a) : Int needs a.\nshow = 0")),
    ?assertMatch(#use{target = ['Lib', 'Box']}, hd(declarations("use Lib.\nBox\nfn f() = 1"))),
    ?assertMatch(#e_constructor{}, expression("Stats(..s, stats.\nindexed = 1)")),
    ?assertMatch(#e_selection{field = port, expr = #e_var{name = config}},
                 expression("config\n.port")),
    ?assertMatch(#e_selection{field = y}, expression("x . y")),
    ?assertMatch(#e_constructor{base = #e_var{name = p}},
                 expression("Point(..\np, x = 1)")).

%% report §11.5, §3.2, §5.10: an integer after a `.` that follows an
%% expression takes a tuple's component as another language does, and is
%% refused at the integer, in a declaration's body, at the prompt and in a
%% block alike, as after a type name, where it has no help; a float the
%% lexer makes of `p.1.0` is refused there with no help, and an integer on
%% a later line has the help it has on the `.`'s line
a_tuple_component_test() ->
    Help = "a tuple's component is taken by a pattern, `let #(first, _) = p`",
    Refusal = "expected a name after `.` instead of the integer `0`",
    ?assertEqual({Refusal, Help}, refusal_and_help("fn f(p : #(Int, Int)) : Int = p.0")),
    {error, #diagnostic{message = AtPrompt, help = PromptHelp}} =
        ern_parser:parse_statement("p.0"),
    ?assertEqual({Refusal, Help}, {AtPrompt, PromptHelp}),
    ?assertMatch({error, #diagnostic{message = Refusal, help = Help, span = {1, 3, _}}},
                 ern_parser:parse_expr("p.0")),
    ?assertEqual({Refusal, Help}, expression_refusal_and_help("{ let x = p.0; x }")),
    ?assertEqual({"expected a name after `.` instead of the integer `1`", Help},
                 expression_refusal_and_help("f(p).1")),
    ?assertEqual({"expected a name after `.` instead of the integer `1`", undefined},
                 expression_refusal_and_help("List.1")),
    ?assertEqual({"expected a name after `.` instead of the float `1.0`", undefined},
                 expression_refusal_and_help("p.1.0")),
    ?assertEqual({Refusal, Help}, expression_refusal_and_help("p.\n0")).

%% report §11.5, §5.9, §4.8, §7.1, §7.3, §5.4: a token after the name
%% `case`, or after a call of it, `not`, `catch`, `try` or `return`,
%% unqualified, writes another language's form, and so do the names
%% `andalso`, `orelse`, `div`, `rem` and `end` after an expression; an `=`
%% after such a name keeps its own help
an_erlang_word_test() ->
    Match = "a `match` is written `match x { 1 -> a | _ -> b }`",
    Catch = "nothing catches a fault: a failure a program expects is a value, an `Either`",
    Return = "there is no `return`: a block's value is its last expression's",
    Division = "integer division is written `/`, its remainder `%`",
    Logic = "they are written `&&` and `||`",
    Call = "a call is written `f(x)`, and statements are separated by `;`",
    ?assertEqual({"the name `total` cannot follow an expression", Match},
                 expression_refusal_and_help("case total of 5 -> 1 end")),
    ?assertEqual({"the name `of` cannot follow an expression", Match},
                 expression_refusal_and_help("case (x) of 1 -> 2 end")),
    ?assertEqual({"the integer `1` cannot follow an expression", Match},
                 expression_refusal_and_help("Io.println(case 1 { 1 -> \"a\" })")),
    ?assertEqual({"expected end of input instead of `{`", Match},
                 expression_refusal_and_help("case { 1 -> 2 }")),
    ?assertEqual({"the reserved word `true` cannot follow an expression",
                  "negation is written `!b`"},
                 expression_refusal_and_help("not true")),
    ?assertEqual({"the integer `1` cannot follow an expression", Catch},
                 expression_refusal_and_help("catch 1 / 0")),
    ?assertEqual({"the name `f` cannot follow an expression", Catch},
                 expression_refusal_and_help("try f()")),
    ?assertEqual({"the integer `0` cannot follow an expression", Return},
                 refusal_and_help("fn f(x : Int) : Int = if x == 0 then return 0 else x")),
    ?assertEqual({"the name `x` cannot follow an expression", Return},
                 expression_refusal_and_help("1 + return x")),
    ?assertEqual({"the name `andalso` cannot follow an expression", Logic},
                 expression_refusal_and_help("a andalso b")),
    ?assertEqual({"the name `orelse` cannot follow an expression", Logic},
                 expression_refusal_and_help("a orelse b")),
    ?assertEqual({"the name `div` cannot follow an expression", Division},
                 expression_refusal_and_help("5 div 2")),
    ?assertEqual({"the name `rem` cannot follow an expression", Division},
                 expression_refusal_and_help("5 rem 2")),
    ?assertEqual({"the name `end` cannot follow an expression",
                  "there is no `end`: a `match`, a `receive` and a block end at `}`"},
                 expression_refusal_and_help("(start end) / 2")),
    ?assertEqual({"expected `;` or `}` instead of `=`",
                  "there is no assignment: `let` binds a name, and equality is written `==`"},
                 expression_refusal_and_help("{ case = 5; 1 }")),
    ?assertEqual(Call, expression_help("Erlang.case x")),
    ?assertEqual(Call, expression_help("not(x) y")).

%% report §11.5, §5.10, §5.3, §5.5: `let assert` before a type name, a
%% `#(`, a `[` or a name writes another language's pattern that can fail,
%% in a block and at the top level, and a name after the name `use` its
%% callback; any other token after them has the help it has elsewhere
let_assert_and_use_test() ->
    Assert = "use `match` for a pattern that can fail",
    Use = "a callback is a lambda, `f(x, fn(n) = ...)`, and `let n <- e` takes the value of an"
          " Either or an Option",
    ?assertMatch({error, #diagnostic{span = {2, 16, _},
                                     message = "expected `:`, `=` or `<-` instead of the type name"
                                               " `Some`",
                                     help = Assert}},
                 ern_parser:parse_string("export fn main() : Unit = {\n"
                                         "    let assert Some(n) = String.toInt(\"3\");\n"
                                         "    Io.println(Int.toString(n))\n"
                                         "}\n")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of `#(`", Assert},
                 expression_refusal_and_help("{ let assert #(a, b) = p; a }")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of `[`", Assert},
                 expression_refusal_and_help("{ let assert [x] = l; x }")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of the name `x`", Assert},
                 expression_refusal_and_help("{ let assert x = 1; x }")),
    ?assertEqual({"expected `=` instead of the type name `Ok`", Assert},
                 refusal_and_help("let assert Ok(x) = f()")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of `(`", undefined},
                 expression_refusal_and_help("{ let assert (x) = 1; x }")),
    ?assertEqual({"expected `:`, `=` or `<-` instead of the type name `Some`", undefined},
                 expression_refusal_and_help("{ let sure Some(n) = f(); n }")),
    ?assertMatch(#e_block{statements = [#binding{pattern = #p_var{name = assert}}, _]},
                 expression("{ let assert = 1; assert }")),
    ?assertMatch({error, #diagnostic{span = {2, 9, _},
                                     message = "the name `n` cannot follow an expression",
                                     help = Use}},
                 ern_parser:parse_string("export fn main() : Unit = {\n"
                                         "    use n <- Option.map(String.toInt(\"3\"));\n"
                                         "    Io.println(Int.toString(n))\n"
                                         "}\n")),
    ?assertEqual({"the name `n` cannot follow an expression", Use},
                 refusal_and_help("fn f() = use n <- g()")),
    ?assertEqual({"the integer `1` cannot follow an expression",
                  "a call is written `f(x)`, and statements are separated by `;`"},
                 expression_refusal_and_help("{ use 1; 2 }")).

%% report §11.5, §5.4, §2.4: in a block, `type`, `export`, `abstract` or
%% `foreign` where a statement begins or straight after a statement says
%% that a block declares a `fn` or a `let`, the word as written, whatever
%% follows it; inside a statement's expression it has no help
a_declaration_in_a_block_test() ->
    Block = fun(Word) ->
                    "a block declares a `fn` or a `let`, and `" ++ Word ++ "` stands at the"
                        " module's top level"
            end,
    Begins = fun(Word) ->
                     "expected an expression instead of the reserved word `" ++ Word ++ "`"
             end,
    After = fun(Word) -> "expected `;` or `}` instead of the reserved word `" ++ Word ++ "`" end,
    ?assertMatch({error, #diagnostic{span = {2, 5, _},
                                     message = "expected an expression instead of the reserved"
                                               " word `type`",
                                     help = "a block declares a `fn` or a `let`, and `type` stands"
                                            " at the module's top level"}},
                 ern_parser:parse_string("export fn main() : Unit = {\n"
                                         "    type Color = Red | Green;\n"
                                         "    Io.println(\"hi\")\n"
                                         "}\n")),
    ?assertEqual({Begins("type"), Block("type")},
                 expression_refusal_and_help("{ type alias A = Int; 1 }")),
    ?assertEqual({Begins("export"), Block("export")},
                 expression_refusal_and_help("{ export fn f() : Int = 1; 1 }")),
    ?assertEqual({Begins("export"), Block("export")},
                 expression_refusal_and_help("{ export\ntype T = A; 1 }")),
    ?assertEqual({Begins("abstract"), Block("abstract")},
                 expression_refusal_and_help("{ abstract type S = S(Int); 1 }")),
    ?assertEqual({Begins("foreign"), Block("foreign")},
                 expression_refusal_and_help("{ foreign fn self() : Int = \"erlang:self/0\"; 1 }")),
    ?assertEqual({Begins("foreign"), Block("foreign")},
                 expression_refusal_and_help("{ x; foreign type Pid; 1 }")),
    ?assertEqual({Begins("type"), Block("type")}, expression_refusal_and_help("{ type x; 1 }")),
    ?assertEqual({Begins("type"), Block("type")}, expression_refusal_and_help("{ type }")),
    ?assertEqual({After("type"), Block("type")},
                 expression_refusal_and_help("{ x\ntype T = A }")),
    ?assertEqual({After("export"), Block("export")},
                 expression_refusal_and_help("{ let y = x export fn f() = 1; y }")),
    ?assertEqual({Begins("type"), undefined},
                 expression_refusal_and_help("{ let x = type T; x }")),
    ?assertEqual({"expected `,` or `)` instead of the reserved word `type`", undefined},
                 expression_refusal_and_help("{ f(x type); 1 }")).

%% report §11.5, §5.10: a `..`, or a `_` after a named field's pattern,
%% directly in a constructor's pattern leaves fields out as another
%% language does; the help writes the pattern of the named fields written
%% before it, and where none is written says how positional fields are
%% matched. A `_` that names no field matches one
a_rest_of_fields_test() ->
    Positional = "write `_` for each positional field, and leave a named one out",
    ?assertEqual({"expected a name instead of `..`", "leave the other fields out, `Point(x = 1)`"},
                 expression_refusal_and_help("match p { Point(x = 1, ..) -> 1 }")),
    ?assertEqual({"expected a name instead of `_`", "leave the other fields out, `Point(x = 1)`"},
                 expression_refusal_and_help("match p { Point(x = 1, _) -> 1 }")),
    ?assertEqual({"expected a name instead of `..`",
                  "leave the other fields out, `Geo.Point(=x, y = [1, _])`"},
                 expression_refusal_and_help("match p { Geo.Point(=x, y = [1, _], ..) -> 1 }")),
    ?assertEqual({"expected a pattern instead of `..`", Positional},
                 expression_refusal_and_help("match o { Some(..) -> 1 }")),
    ?assertEqual({"expected a pattern instead of `..`", Positional},
                 expression_refusal_and_help("match p { P(1, ..) -> 1 }")),
    ?assertMatch(#p_constructor{args = {positional, #p_wildcard{}}}, pattern_of("Some(_)")).

%% report §11.5, §3.3, §5.10: a `..` where a list's element is expected,
%% or a `|` after one, writes another language's head and tail, in a
%% pattern and an expression; the help joins the elements written before
%% it with `::`, an expression's as a help writes an argument
a_list_head_and_tail_test() ->
    Cons = fun(Heads) -> "a list's head and tail are written `" ++ Heads ++ " :: ...`" end,
    Bar = "expected `,` or `]` instead of `|`",
    ?assertEqual({"expected a pattern instead of `..`", Cons("first")},
                 expression_refusal_and_help("match xs { [first, ..rest] -> first }")),
    ?assertEqual({Bar, Cons("x")}, expression_refusal_and_help("match xs { [x | rest] -> 1 }")),
    ?assertEqual({"expected a pattern instead of `..`", Cons("x")},
                 expression_refusal_and_help("match xs { [.., last] -> 1 }")),
    ?assertEqual({Bar, Cons("a :: (b as c) :: (A or B)")},
                 expression_refusal_and_help("match xs { [a, b as c, A or B | t] -> 1 }")),
    ?assertEqual({Bar, Cons("1 :: x")}, expression_refusal_and_help("[1, x | xs]")),
    ?assertEqual({"expected an expression instead of `..`", Cons("x")},
                 expression_refusal_and_help("[..xs]")),
    ?assertEqual({"expected an expression instead of `..`", Cons("...")},
                 expression_refusal_and_help("[f(x), ..xs]")),
    ?assertEqual({Bar, Cons("1.5 :: \"a\" :: -2 :: [] :: None :: p.x")},
                 expression_refusal_and_help("[1.5, \"a\", -2, [], None, p.x | xs]")).

%% report §11.5, §6.3: an `after` refused where an expression has ended has
%% the help that gives the clause's place, inside the braces and last: at a
%% block's `;` or `}`, at a declaration's place after a body, at a
%% `receive`'s `}`, at the prompt's end, after a call's or a constructor's
%% argument and after a guard
an_after_where_an_expression_has_ended_test() ->
    Help = "a `receive`'s `after` clause is its last, inside the braces: `| after 1000 -> ...`",
    Declaration = "expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of the reserved word `after`",
    ?assertEqual({"expected `;` or `}` instead of the reserved word `after`", Help},
                 refusal_and_help("fn f() : Int = { receive { x -> x } after 1000 -> 0 }")),
    ?assertEqual({Declaration, Help},
                 refusal_and_help("fn f() : Int = receive { x -> x } after 1000 -> 0")),
    ?assertEqual({Declaration, Help},
                 refusal_and_help("fn a() : Int receiving Int ="
                                  " receive { n -> n } after 1000 -> 0")),
    ?assertEqual({Declaration, Help}, refusal_and_help("let x = 1 after")),
    ?assertEqual({"expected `}` instead of the reserved word `after`", Help},
                 refusal_and_help("fn a() : Int receiving Int ="
                                  " receive { n -> n after 1000 -> 0 }")),
    ?assertEqual({"expected `}` instead of the reserved word `after`", Help},
                 refusal_and_help("fn a() : Int receiving Int ="
                                  " receive { n -> n after 1000 = 0 }")),
    ?assertEqual(Help, expression_help("receive { x -> x } after 1000 -> 0")),
    {error, #diagnostic{help = PromptHelp}} =
        ern_parser:parse_statement("receive { x -> x } after 1000 -> 0"),
    ?assertEqual(Help, PromptHelp),
    ?assertEqual(Help, expression_help("f(x after 1000)")),
    ?assertEqual(Help, expression_help("P(x after 1000)")),
    ?assertEqual(Help, expression_help("match x { y when y > 0 after 1000 -> 0 }")).

%% report §11.5, §6.3, §2.4: an `after` refused where a name or a pattern is
%% expected has no help under the line that says it is reserved: a `let`'s
%% name, a parameter, a field, a function's name, a pattern, a selected
%% field and a match's clause; nor has one where an expression or a type is
%% expected, or after a parameter, where no expression has ended. A
%% regression test: each was pointed at a `receive`'s `after` clause
an_after_where_a_name_stands_test() ->
    Reserved = {"`after` is a reserved word, and names nothing", undefined},
    ?assertEqual(Reserved, refusal_and_help("fn a() : Int = { let after = 1; after }")),
    ?assertEqual(Reserved, refusal_and_help("let after = 1")),
    ?assertEqual(Reserved, refusal_and_help("fn a(after : Int) : Int = after")),
    ?assertEqual(Reserved, refusal_and_help("fn a(p : Int) : Int = match p { after -> after }")),
    ?assertEqual(Reserved, refusal_and_help("type Point = Point(after : Int)")),
    ?assertEqual(Reserved, refusal_and_help("fn after() : Int = 1")),
    ?assertEqual(Reserved,
                 refusal_and_help("fn a(p : Int) : Int = match p { 1 -> 2 | after 1000 -> 0 }")),
    ?assertEqual(Reserved, expression_refusal_and_help("timer.after")),
    ?assertEqual({"expected an expression instead of the reserved word `after`", undefined},
                 refusal_and_help("fn f() : Int = after")),
    ?assertEqual(Reserved, refusal_and_help("fn f(x : after) : Int = 1")),
    ?assertEqual({"expected `,` or `)` instead of the reserved word `after`", undefined},
                 refusal_and_help("fn f(x after) = x")),
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the reserved word `after`", undefined},
                 refusal_and_help("after 1000 -> 0")).

%% report §11.5, §4.5, §5.3: a `->` after a function's parameters, a
%% declaration's, a lambda's or a foreign one's, is refused at the arrow with
%% one message whatever follows it, a type, a requirement, a brace, a body or
%% the input's end, and the help writes the result type and the body both;
%% the grammar is unchanged; the help is an example, `as in`, since its
%% types and its body are not the code's, written so with the fix. A
%% regression test: the refusal read a type ahead and then `=` or
%% `receiving`, and called the rest a body, so that `-> Bool needs`, `-> Int
%% {` and a foreign function's result type were told a body follows `=`
an_arrow_after_the_parameters_test() ->
    Refusal = {"a function's result type follows `:` and its body `=`, not `->`",
               "as in `fn(x) : Int = x + 1`"},
    ?assertMatch({error, #diagnostic{span = {1, 17, _}}},
                 ern_parser:parse_string("fn inc(x : Int) -> Int = x + 1")),
    ?assertEqual(Refusal, refusal_and_help("fn inc(x : Int) -> Int = x + 1")),
    ?assertEqual(Refusal, refusal_and_help("fn inc(x : Int) -> x + 1")),
    ?assertEqual(Refusal,
                 refusal_and_help("fn smaller(x : a, y : a) -> Bool needs a.compare = x < y")),
    ?assertEqual(Refusal, refusal_and_help("fn answer() -> Int { 42 }")),
    ?assertEqual(Refusal,
                 refusal_and_help("fn loop() -> Unit receiving Int = receive { _ -> Unit }")),
    ?assertEqual(Refusal, refusal_and_help("foreign fn g() -> \"m:g/0\"")),
    ?assertEqual(Refusal, refusal_and_help("fn pair(x : Int) -> #(Int, Int) = #(x, x)")),
    ?assertEqual(Refusal, refusal_and_help("fn inc(x : Int) -> Int")),
    ?assertEqual(Refusal, refusal_and_help("fn f() -> Io.println(\"hi\")")),
    ?assertEqual(Refusal, refusal_and_help("foreign fn g() -> Int = \"m:g/0\"")),
    ?assertEqual(Refusal, expression_refusal_and_help("fn(x) -> x + 1")),
    ?assertEqual(Refusal, expression_refusal_and_help("fn(x) -> { x }")),
    ?assertEqual(Refusal, expression_refusal_and_help("fn(x) -> Int = x")).

%% report Appendix A's Program and Use, §4.2: a module's `use`s stand after
%% its doc block and before its first declaration, each its type names as
%% written, its span `use` and the names, its target's the names alone
uses_test() ->
    ?assertMatch([#use{span = {1, 1, {1, 24}}, target = ['Libsodium', 'SecretBox'],
                       target_span = {1, 5, {1, 24}}}],
                 declarations("use Libsodium.SecretBox")),
    ?assertMatch([#module_doc{text = <<"The module.">>},
                  #use{target = ['A', 'B', 'C']},
                  #use{target = ['Io']},
                  #fn_declaration{name = f}],
                 declarations("//! The module.\n\nuse A.B.C\nuse Io\n\nfn f() = 1")),
    ?assertMatch([#use{target = ['A']}, #use{target = ['B']}, #fn_declaration{}],
                 declarations("use A use B fn f() = 1")),
    ?assertMatch([#use{target = ['A', 'B']}, #type_declaration{name = 'T'}],
                 declarations("use A\n.B\ntype T = T")),
    ?assert(is_incomplete_program("use A.")),
    ?assert(is_incomplete_program("use")).

%% report §2.4: `use` is a word only where a module's first declaration may
%% begin, and an identifier everywhere else: a binding, a function, a
%% parameter and a field
use_is_an_identifier_elsewhere_test() ->
    ?assertMatch([#let_declaration{name = use}, #fn_declaration{name = use},
                  #type_declaration{}, #fn_declaration{body = #e_selection{field = use}}],
                 declarations("let use = 1\n\nfn use(use : Int) = use\n\n"
                              "type R = R(use : Int)\n\nfn g(r : R) = r.use")),
    ?assertMatch(#e_block{statements = [#binding{pattern = #p_var{name = use}}, _]},
                 expression("{ let use = 1; use + 1 }")),
    ?assertMatch(#e_call{callee = #e_var{name = use}}, expression("use(1)")).

%% report §11.5, §4.2: a name after the name `use`, at a module's head,
%% first in an input at the prompt and at a doc example's head, which is a
%% module's (§11.2), writes a module's name in lowercase, and has the help
%% that names it with an uppercase letter; a string after it first in an
%% input names a file, which `:load` loads. Written with the fix: a name
%% had the help of Gleam's `use`, which a module's head never holds, and a
%% string none
a_name_after_use_at_the_head_test() ->
    Use = "a `use` names a module, whose name begins with an uppercase letter, as in"
          " `use Shop.Order`",
    ?assertMatch({error, #diagnostic{span = {1, 5, _},
                                     message = "expected a type name instead of the name `geo`",
                                     help = Use}},
                 ern_parser:parse_string("use geo.Vec\nfn g() = 1")),
    ?assertEqual({"expected a type name instead of the name `x`", Use},
                 refusal_and_help("//! The module.\n\nuse A.B\nuse x <- f()")),
    ?assertMatch({error, #diagnostic{help = Use}}, ern_parser:parse_string("use shop", [input])),
    ?assertMatch({error, #diagnostic{help = Use}}, ern_parser:parse_example("use geo.Vec\n1")),
    ?assertMatch({error, #diagnostic{message = "expected a type name instead of a string literal",
                                     help = "a module is loaded with `:load`, as in `:load Main`"}},
                 ern_parser:parse_string("use \"main.ern\"", [input])),
    ?assertMatch({error, #diagnostic{help = undefined}},
                 ern_parser:parse_string("use \"main.ern\"")),
    ?assertMatch({error, #diagnostic{help = undefined}},
                 ern_parser:parse_string("use A.B\nuse \"main.ern\"", [input])),
    ?assertEqual({"expected a type name instead of `(`", undefined},
                 refusal_and_help("use (A)")).

%% report §11.5, §4.2: a `.` and a name after the type names of a `use`
%% name what the type names hold, and the help writes the `use` of them
%% and the module it gives, the type names as typed, its target held for
%% the shell's `:load`, or after one type name says that the module needs
%% none; neither names the name, which no check reads. A regression test:
%% the help wrote `SecretBox.seal` and `Io.println`
a_name_after_a_use_test() ->
    ?assertMatch({error, #diagnostic{span = {1, 25, _},
                                     message = "expected a type name instead of the name `seal`",
                                     help = "write `use Libsodium.SecretBox`, and `SecretBox`"
                                            " then names it",
                                     written_use = ['Libsodium', 'SecretBox']}},
                 ern_parser:parse_string("use Libsodium.SecretBox.seal")),
    ?assertEqual({"expected a type name instead of the name `println`",
                  "`Io` names it without a `use`"},
                 refusal_and_help("use Io.println\n\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{written_use = undefined}},
                 ern_parser:parse_string("use Io.println")),
    ?assertEqual({"expected a type name instead of `+`", undefined},
                 refusal_and_help("use Int.+")),
    %% report §11.5: a `}` after the `.` ended the `use`
    ?assertEqual({"expected a type name after `.` instead of `}`",
                  "nothing ends with `.`, and statements are separated by `;`"},
                 refusal_and_help("use A.\n}")).

%% report §11.5, §4.2: the name `use` before a type name, or the type name
%% after it, anywhere but before the module's first declaration, has the
%% help that says where a `use` stands, on one line and across lines alike:
%% at the top level, as a statement, after an expression, inside brackets
%% and in an operand; after `export`, before the module's first
%% declaration or before no type name, the help that a `use` takes none;
%% before what is no type name, the help any name has
a_use_out_of_place_test() ->
    Placed = "a `use` stands before its module's first declaration",
    Declaration = "expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`)"
                  " instead of the name `use`",
    Follows = "the name `use` cannot follow an expression",
    ?assertMatch({error, #diagnostic{span = {3, 1, _}, help = Placed}},
                 ern_parser:parse_string("fn f() = 1\n\nuse A.B")),
    [begin
         ?assertEqual({Follows, Placed}, refusal_and_help("let x = 1" ++ Gap ++ "use A")),
         ?assertEqual({Follows, Placed},
                      refusal_and_help("fn f() = if a then b else c" ++ Gap ++ "use A.B")),
         ?assertEqual({Declaration, Placed}, refusal_and_help("type T = A" ++ Gap ++ "use A.B")),
         ?assertEqual({Declaration, Placed},
                      refusal_and_help("use A.B" ++ Gap ++ "type alias T = Int" ++ Gap
                                       ++ "use C.D")),
         ?assertEqual({Follows, Placed}, refusal_and_help("fn f() = g(1" ++ Gap ++ "use A.B)")),
         ?assertEqual({Follows, Placed},
                      refusal_and_help("fn f() = {" ++ Gap ++ "1" ++ Gap ++ "use A.B" ++ Gap
                                       ++ "}"))
     end || Gap <- [" ", "\n"]],
    ?assertEqual({"the type name `A` cannot follow an expression", Placed},
                 refusal_and_help("fn f() = {\n    use A.B;\n    1\n}")),
    ?assertEqual({"the type name `A` cannot follow an expression", Placed},
                 expression_refusal_and_help("{ 1; use A; 2 }")),
    ?assertEqual({"the type name `A` cannot follow an expression", Placed},
                 expression_refusal_and_help("1 + use A")),
    ?assertEqual({"the type name `Lib` cannot follow an expression", Placed},
                 refusal_and_help("let x = use Lib.Box")),
    ?assertMatch({error, #diagnostic{span = {1, 13, _}, help = Placed, misplaced_use = true}},
                 ern_parser:parse_string("let x = use Lib.Box")),
    ?assertEqual({"expected a declaration (`type`, `abstract`, `fn`, `let`, `foreign`) instead"
                  " of the name `use`", "a `use` takes no `export`"},
                 refusal_and_help("export use A.B")),
    ?assertEqual(Placed, help("fn f() = 1\n\nexport use A.B")),
    ?assertEqual("a `use` takes no `export`", help("fn f() = 1\n\nexport use x")),
    Call = "a call is written `f(x)`, and statements are separated by `;`",
    ?assertEqual({Follows, Call}, refusal_and_help("fn f() = 1 use x")),
    ?assertEqual({Declaration, undefined}, refusal_and_help("type T = A use 1")).

%% report §11.5, §4.2: the name `import` or `open` before two or more type
%% names joined by `.`, where a declaration stands or at the start of an
%% input at the prompt, has the help that there is none and writes the
%% `use` of the type names as typed; before one, the help that there is
%% none alone, and in a block too
import_before_a_namespace_test() ->
    Import = "there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `import`", Import},
                 refusal_and_help("import Libsodium.SecretBox\n\nfn f() = 1")),
    ?assertEqual(Import, help("use A.B\nimport Libsodium.SecretBox.{seal}")),
    ?assertEqual(Import, help("fn f() = 1\nimport Libsodium.SecretBox")),
    ?assertEqual(Import, help("-import Libsodium.SecretBox")),
    ?assertEqual("there is no `open`: write `use A.B.C`, and `C` then names it",
                 help("open A.B.C")),
    ?assertEqual({"the type name `Libsodium` cannot follow an expression", Import},
                 expression_refusal_and_help("import Libsodium.SecretBox")),
    %% report §11.5: the help that writes a `use` holds its target, for the
    %% shell to write the `:load` first, at the prompt and where a
    %% declaration stands
    [?assertMatch({error, #diagnostic{written_use = ['Libsodium', 'SecretBox']}}, Parsed)
     || Parsed <- [ern_parser:parse_expr("import Libsodium.SecretBox"),
                   ern_parser:parse_string("import Libsodium.SecretBox"),
                   ern_parser:parse_expr("alias Libsodium.SecretBox")]],
    ?assertMatch({error, #diagnostic{written_use = undefined}}, ern_parser:parse_expr("import A")),
    {error, #diagnostic{help = StatementHelp}} =
        ern_parser:parse_statement("open Libsodium.SecretBox"),
    ?assertEqual("there is no `open`: write `use Libsodium.SecretBox`, and `SecretBox` then"
                 " names it", StatementHelp),
    NoImport = "there is no `import`: a module is named where it is used, as `List.map`",
    ?assertEqual(NoImport, help("import List")),
    ?assertEqual(NoImport, help("fn f() = { import A.B; 1 }")).

%% report §11.5, §4.2: the name `alias` before two or more type names
%% joined by `.`, where a declaration stands or at the start of an input at
%% the prompt, has the help that writes their `use`, as typed; before one,
%% none
alias_before_a_namespace_test() ->
    Alias = "write `use Libsodium.SecretBox`, and `SecretBox` then names it",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `alias`", Alias},
                 refusal_and_help("alias Libsodium.SecretBox\n\nfn f() = 1")),
    ?assertEqual(Alias, help("fn f() = 1\nalias Libsodium.SecretBox")),
    ?assertEqual({"the type name `Libsodium` cannot follow an expression", Alias},
                 expression_refusal_and_help("alias Libsodium.SecretBox")),
    {error, #diagnostic{help = StatementHelp}} =
        ern_parser:parse_statement("alias Libsodium.SecretBox"),
    ?assertEqual(Alias, StatementHelp),
    ?assertEqual(undefined, help("alias SecretBox")),
    ?assertEqual("a call is written `f(x)`, and statements are separated by `;`",
                 help("fn f() = { alias A.B; 1 }")).

%% report §11.5: the name `alias` after a declaration's body, on its line
%% or the next, before no type names joined by `.`, has the help any other
%% name has there, and the declaration's refusal before a number. A
%% regression test: the parser crashed, reading its help
alias_after_a_declaration_test() ->
    Refused = {"the name `alias` cannot follow an expression",
               "a call is written `f(x)`, and statements are separated by `;`"},
    ?assertEqual(Refused, refusal_and_help("fn f() : Int = 1 alias x")),
    ?assertEqual(Refused, refusal_and_help("fn f() : Int = 1\nalias x")),
    ?assertEqual(Refused, refusal_and_help("fn f() : Int = 1 alias 3")),
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `alias`", undefined},
                 refusal_and_help("alias 3")).

%% report §2.2: the module's doc block, its `//!` lines, stands before its
%% first `use`; a `///` block before a `use`, or below the `use`s with no
%% declaration after it, documents nothing and is an error, and one below
%% the `use`s documents the declaration after it, whatever blank lines
%% stand between
doc_blocks_beside_uses_test() ->
    Nothing = "a doc block documents nothing here",
    ?assertMatch([#use{}, #fn_declaration{doc = <<"f">>}],
                 declarations("use A.B\n\n/// f\nfn f() = 1")),
    ?assertMatch([#use{}, #fn_declaration{doc = <<"f">>}],
                 declarations("use A.B\n/// f\n\nfn f() = 1")),
    ?assertEqual(Nothing, refusal("/// directly before\nuse A.B\n\nfn f() = 1")),
    ?assertEqual(Nothing, refusal("/// first\n\nuse A.B\n\nfn f() = 1")),
    ?assertEqual(Nothing, refusal("//! The module.\n\n/// directly before\nuse A.B")),
    ?assertEqual(Nothing, refusal("use A.B\nuse C.D\n\n/// below\n")),
    ?assertEqual(Nothing, refusal("use A.B\n/// between\nuse C.D")).

%% report §2.4, §11.5: `type`, `export`, `abstract` or `foreign` after an
%% expression inside a bracket or a clause, where no declaration may begin,
%% is a reserved word, refused by the token the parser expects there, with
%% no help, on one line and across lines alike
a_declaration_word_inside_brackets_test() ->
    [begin
         ?assertEqual({"expected `,` or `)` instead of the reserved word `type`", undefined},
                      refusal_and_help("fn f() = g(x" ++ Gap ++ "type)")),
         ?assertEqual({"expected `,` or `]` instead of the reserved word `export`", undefined},
                      refusal_and_help("fn f() = [x" ++ Gap ++ "export]")),
         ?assertEqual({"expected `,` or `)` instead of the reserved word `abstract`", undefined},
                      refusal_and_help("fn f() = #(x" ++ Gap ++ "abstract, 1)")),
         ?assertEqual({"expected `}` instead of the reserved word `foreign`", undefined},
                      refusal_and_help("fn f() = match x { 1 -> a" ++ Gap ++ "foreign }"))
     end || Gap <- [" ", "\n"]],
    ?assertMatch([#fn_declaration{}, #type_declaration{}], declarations("fn f() = 1\ntype T = A")).

%% report §2.2: a doc block between `export`, `abstract` or `foreign` and
%% the word after it stands inside a declaration's head and documents
%% nothing, in a module and in a doc example alike. Written with the fix:
%% it was refused as an unexpected token
doc_block_inside_a_declaration_head_test() ->
    Detached = fun({error, #diagnostic{span = {2, 1, _}, code = 'detached-doc-block',
                                       message = "a doc block documents nothing here"}}) -> true;
                  (_) -> false
               end,
    [?assert(Detached(ern_parser:parse_string(Text)))
     || Text <- ["export\n/// D.\nfn g() : Int = 2", "abstract\n/// D.\ntype T = T",
                 "foreign\n/// D.\nfn f(x : Int) : Int = \"erlang:abs/1\"",
                 "export\n/// D.\nabstract type T = T"]],
    ?assert(Detached(ern_parser:parse_example("export\n/// D.\nfn g() : Int = 2;\ng()"))).

%% report §2.2, Appendix I: a `///` in a doc example's body, or inside a
%% call's brackets there, documents nothing, and is refused with the code a
%% module's has; a `//!` there is refused as one in an example. Written
%% with the fix: each was refused as an unexpected token
doc_block_in_an_example_body_test() ->
    Doc = "a doc block stands directly above a top-level declaration, a constructor or a named"
          " field; a comment is written `//`",
    Example = "an input and an example have no module doc block; a comment is written `//`",
    Refused = fun(Text) ->
                      {error, #diagnostic{span = {2, 1, _}, code = 'detached-doc-block',
                                          help = Help}} = ern_parser:parse_example(Text),
                      Help
              end,
    ?assertEqual(Doc, Refused("1;\n/// D.\n2")),
    ?assertEqual(Doc, Refused("f(\n/// D.\n1)")),
    ?assertEqual(Doc, Refused("1;\n/// D.\nfn g() = 2;\ng()")),
    ?assertEqual(Example, Refused("1;\n//! D.\n2")),
    ?assertEqual(Example, Refused("f(\n//! D.\n1)")),
    ?assertMatch({error, #diagnostic{span = {1, 3, _}, code = 'unexpected-token'}},
                 ern_parser:parse_example("1 2;\n/// D.\n3")),
    %% report §2.2: inside a declaration before the body, as in a module.
    %% Written with the fix
    ?assertEqual(Doc, Refused("fn f() = {\n/// D.\n1 }\nf()")),
    ?assertEqual(Doc, Refused("let x = g(\n/// D.\n1)\nx")),
    ?assertMatch({error, #diagnostic{code = 'detached-doc-block', help = Doc}},
                 ern_parser:parse_string("fn f() = {\n/// D.\n1 }")).

%% report §11.5, §11.4: a `///` block that stands first in its file, before
%% a `use`, is refused as detached, and one first in its file with a
%% heading of level two refused as shallow, each with the help that names
%% `//!`, the module's doc block it was meant as; elsewhere, and in an
%% input, the help is the one each has. Written with the fix
first_doc_block_in_its_file_test() ->
    Help = "a module's doc block is written with `//!`",
    ?assertMatch({error, #diagnostic{span = {1, 1, _}, code = 'detached-doc-block', help = Help}},
                 ern_parser:parse_string("/// The shop.\n\nuse Shop.Order\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{span = {2, 1, _}, code = 'shallow-heading', help = Help}},
                 ern_parser:parse_string("/// The shop.\n/// ## Examples\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{code = 'shallow-heading', help = "write it `###`" ++ _}},
                 ern_parser:parse_string("//! M.\n/// F.\n/// ## Examples\nfn f() = 1")),
    [?assertMatch({error, #diagnostic{code = 'detached-doc-block', help = "a doc block" ++ _}},
                  ern_parser:parse_string(Text, Options))
     || {Text, Options} <- [{"fn f() = 1\n/// F.\n", []}, {"/// F.\nuse A.B", [input]}]].

%% report §11.5, §11.2: a doc example's `let` before its body that binds a
%% pattern, or binds with `<-`, is refused as a top-level `let` is, with
%% the help that ends it with `;` in place of any other; one that binds a
%% name with `=` is a declaration. Written with the fix
example_let_ended_by_a_semicolon_test() ->
    Help = "end the `let` with `;`, and the example's body begins at it",
    ?assertMatch({error, #diagnostic{span = {1, 5, _},
                                     message = "expected a name instead of `#(`", help = Help}},
                 ern_parser:parse_example("let #(a, b) = #(1, 2)\na + b")),
    ?assertMatch({error, #diagnostic{span = {1, 7, _}, code = 'bind-outside-block', help = Help}},
                 ern_parser:parse_example("let a <- Some(1)\nSome(a)")),
    ?assertMatch({error, #diagnostic{help = Help}},
                 ern_parser:parse_example("/// D.\nlet _ = 1\n2")),
    ?assertMatch({ok, {1, 1}}, ern_parser:parse_example("let #(a, b) = #(1, 2);\na + b")),
    ?assertMatch({ok, {2, 1}}, ern_parser:parse_example("let me = 1\nme")).

%% report §11.5, §4.6: a `#(`, a `[` or a `_` where a top-level `let`'s
%% name stands has the help that a pattern is bound in a block; an input's
%% `let` at the prompt is a block's (§11.2), and its refusal has none.
%% Written with the fix
top_level_let_of_a_pattern_test() ->
    Help = "a top-level `let` binds one name; a pattern is bound in a block",
    ?assertEqual({"expected a name instead of `#(`", Help},
                 refusal_and_help("let #(x, y) = #(1, 2)")),
    ?assertEqual({"expected a name instead of `[`", Help}, refusal_and_help("let [x] = [1]")),
    ?assertEqual({"expected a name instead of `_`", Help}, refusal_and_help("let _ = 1")),
    ?assertMatch({error, #diagnostic{help = undefined}},
                 ern_parser:parse_string("let #(x, y) = #(1 2)", [input])).

%% report §11.5, §4.2: another language's habits after a `use`'s type
%% names: `as`, which names the target otherwise, and a `{` after the `.`,
%% which imports its names; each has the help the table writes, the names
%% as typed, and the `{` the help that names the module whatever the
%% braces hold. Written with the fix, and a regression test of the `{`:
%% its help wrote the first name in the braces, `Order.parse`
habits_after_a_use_test() ->
    As = "a `use` names its target by its last segment, `Order`, and by no other name",
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the reserved word `as`", As},
                 refusal_and_help("use Shop.Order as O\nfn f() = 1")),
    ?assertMatch({error, #diagnostic{help = As}},
                 ern_parser:parse_string("use Shop.Order as O", [input])),
    ?assertMatch({error, #diagnostic{help = As}},
                 ern_parser:parse_example("use Shop.Order as O\n1")),
    Braced = {"expected a type name instead of `{`",
              "write `use Shop.Order`, and `Order` then names it"},
    ?assertEqual(Braced, refusal_and_help("use Shop.Order.{parse, total}")),
    ?assertEqual(Braced, refusal_and_help("use Shop.Order.{Order}")),
    ?assertEqual(Braced, refusal_and_help("use Shop.Order.{")),
    ?assertMatch({error, #diagnostic{written_use = ['Shop', 'Order']}},
                 ern_parser:parse_string("use Shop.Order.{parse}", [input])),
    %% report §11.5, §4.2: after one type name, which no `use` shortens, the
    %% help that the module needs none, whatever the braces hold
    OneName = {"expected a type name instead of `{`", "`Io` names it without a `use`"},
    ?assertEqual(OneName, refusal_and_help("use Io.{println}")),
    ?assertEqual(OneName, refusal_and_help("use Io.{Show}")).

%% report §11.5, §4.2, §4.4, §3.5, §11.2: Gleam's habits where a declaration
%% stands: `pub`, the word after it as typed where it begins a declaration,
%% and at the prompt before `fn`, `type` or `let` the help that a
%% declaration there takes no word; `opaque` after `export`; and a `{`
%% straight after a type's name or parameters. Written with the fix
habits_of_a_declaration_test() ->
    ?assertEqual({"expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`,"
                  " `foreign`) instead of the name `pub`",
                  "a declaration is exported with `export`, as `export fn`"},
                 refusal_and_help("pub fn main() = 1")),
    ?assertEqual("a declaration is exported with `export`, as `export type`",
                 help("fn f() = 1\npub type T = T")),
    ?assertEqual("a declaration is exported with `export`", help("pub const x = 1")),
    Prompt = "there is no `pub`, and a declaration at the prompt is written without it",
    [?assertEqual(Prompt, expression_help(Text))
     || Text <- ["pub fn main() = 1", "pub let x = 1", "pub type T = T"]],
    ?assertEqual({"expected a declaration (`type`, `abstract`, `fn`, `let`, `foreign`) instead of"
                  " the name `opaque`",
                  "a type whose constructors its module keeps is `export abstract type`"},
                 refusal_and_help("export opaque type T = T")),
    Brace = "a type's constructors follow `=`, as in `type Msg = Inc(Int) | Reset`",
    [?assertMatch({error, #diagnostic{message = "expected a declaration" ++ _, help = Brace}},
                  ern_parser:parse_string(Text))
     || Text <- ["type Msg { Inc(Int) }", "type Box(a) { Box(a) }",
                 "export abstract type Msg { Inc(Int) }"]],
    ?assertEqual(undefined, help("type Msg = Inc\n{ 1 }")).

%% report §11.5, Appendix E.2: a `[` after an expression takes an element
%% as another language does, and a `<-` after a `||` inside a list's
%% brackets writes a comprehension; each has the help that names Ernest's
%% form, and a `<-` in a list without the `||` keeps the help that it is
%% one token. Written with the fix
habits_of_a_list_test() ->
    Index = "a list's element is taken with `List.get(list, index)`, and statements are"
            " separated by `;`",
    ?assertEqual({"expected end of input instead of `[`", Index},
                 expression_refusal_and_help("xs[0]")),
    ?assertEqual(Index, expression_help("{ xs[0] }")),
    ?assertEqual(Index, help("fn f(xs : List(Int)) = xs[0]")),
    Comprehension = "there are no comprehensions: `List.map` and `List.filter` make the list",
    ?assertEqual({"expected `,` or `]` instead of `<-`", Comprehension},
                 expression_refusal_and_help("[x * 2 || x <- [1, 2]]")),
    ?assertEqual(Comprehension, expression_help("[x || x <- xs, x > 1]")),
    ?assertEqual("`<-` is one token; write `a < -1` to compare with a negative number",
                 expression_help("[a <- b]")).

%% report §11.5, §11.2, shell.md's **Inputs**: a doc example whose first
%% tokens are `use` and `=` or `!` is read by the rule for an input at the
%% prompt, and refused with the help that token has after a name. Written
%% with the fix
example_use_before_an_operator_test() ->
    ?assertMatch({error, #diagnostic{span = {1, 5, _},
                                     message = "expected a type name instead of `=`",
                                     help = "there is no assignment: `let` binds a name, and"
                                            " equality is written `==`"}},
                 ern_parser:parse_example("use = 3")),
    ?assertMatch({error, #diagnostic{help = "a send is written `send(address, message)`"}},
                 ern_parser:parse_example("use ! 3")).
