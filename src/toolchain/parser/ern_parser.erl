%% Parser for Ernest, report Appendix A. Recursive descent over the token
%% list from ern_lexer, threading {Node, Rest}; a precedence-climbing
%% loop for binary operators, and right recursion for `::` in patterns.
%% First-token dispatch; the bounded lookaheads the paragraph after
%% Appendix A's grammar decides; no backtracking. Errors are thrown and
%% returned as {error, #diagnostic{}}.
%% Every node's span runs from its first token to the end of the token
%% before the rest, set by spanned/1.
-module(ern_parser).

-export([parse/1, parse_string/1, parse_string/2, parse_example/1, example_parts/1, parse_expr/1,
         parse_expr/2, parse_statement/1, parse_statement/2, parse_type/1, fenced/1, line_count/1,
         is_use_expression/1, is_declaration_word/1, pattern_text/1]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("parser/include/ern_fence.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Report §2.4: the reserved words a top-level declaration begins with
%% beside `fn` and `let`, which no block declares.
-define(DECLARATION_WORDS, [export, type, abstract, foreign]).
-define(DECLARATION_STARTS, [fn, 'let' | ?DECLARATION_WORDS]).
-define(SPECS, [bytes, int, float, utf8, utf16, utf32, big, little, signed, unsigned]).

%% A refusal's help: its text, none, or `misplaced_use`, the help of a `use`
%% where none may stand, which its diagnostic marks (diagnostic/4).
-type help() :: string() | undefined | misplaced_use.

-spec parse([ern_lexer:token()]) -> {ok, [tuple()]} | {error, ern_diagnostic:diagnostic()}.
parse(Tokens) ->
    parse(Tokens, module).

%% The same, the tokens read as Reading says: a `module`'s, a doc
%% `example`'s, which has no page, or an `input`'s at the prompt, which
%% has none either. Report §2.2: only a module has a doc block of its own,
%% and a `//!` elsewhere is refused; an input's refusals are its own
%% (program/2).
parse(Tokens, Reading) ->
    try
        {ModuleDoc, Tokens1} = case Reading of
                                   module -> module_doc(Tokens);
                                   _ -> {undefined, Tokens}
                               end,
        ok = check_placed_docs(Tokens1, Reading),
        Declarations = program(Tokens1, Reading),
        ok = doc_headings(Tokens, Reading),
        {ok, case ModuleDoc of undefined -> Declarations; _ -> [ModuleDoc | Declarations] end}
    catch
        throw:{parse_error, #diagnostic{} = Diagnostic} ->
            {error, incomplete_at_end(Tokens, first_doc_helped(Reading, Tokens, Diagnostic))}
    end.

%% Report §11.5: a `///` block that stands first in its file, before a
%% `use`, is refused as detached with the help that names `//!`, the
%% module's doc block it was likely meant as.
first_doc_helped(module, [{doc, Position, _}, {ident, _, use} | _],
                 #diagnostic{code = 'detached-doc-block', span = Span} = Diagnostic) ->
    case ern_diagnostic:span(Position) of
        Span -> Diagnostic#diagnostic{help = module_doc_help()};
        _ -> Diagnostic
    end;
first_doc_helped(_Reading, _Tokens, Diagnostic) ->
    Diagnostic.

module_doc_help() ->
    "a module's doc block is written with `//!`".

%% Report §11.2: the parser stopped at the end of the input, so more input
%% could finish it and the shell takes another line. The parser is the one
%% that knows; no other reader of a diagnostic looks at the flag.
incomplete_at_end(Tokens, #diagnostic{span = Span} = Diagnostic) ->
    {eof, Position} = lists:last(Tokens),
    case ern_diagnostic:span(Position) of
        Span -> Diagnostic#diagnostic{incomplete = true};
        _ -> Diagnostic
    end.

-spec parse_string(unicode:chardata()) -> {ok, [tuple()]} | {error, ern_diagnostic:diagnostic()}.
parse_string(Text) ->
    parse_string(Text, []).

%% The same, the text read under the options: with `no_new_names` the
%% shell reads a line being typed and makes no name of it (the lexer's
%% option); with `example` the text is a doc example's module, and with
%% `input` an input at the prompt, neither of which has a page (parse/2).
-spec parse_string(unicode:chardata(), [no_new_names | example | input]) ->
          {ok, [tuple()]} | {error, ern_diagnostic:diagnostic()}.
parse_string(Text, Options) ->
    Reading = case {lists:member(input, Options), lists:member(example, Options)} of
                  {true, _} -> input;
                  {false, true} -> example;
                  {false, false} -> module
              end,
    case ern_lexer:tokenize(Text, Options -- [example, input]) of
        {ok, Tokens} -> parse(Tokens, Reading);
        {error, _} = Error -> Error
    end.

%% Report §11.2: where a doc example's body begins, the line and the column
%% of its first token. The example is read as a module's `use`s and
%% declarations followed by its body, and its declarations are parsed as a
%% module's, their refusal answered here; the body is the caller's to
%% compile, a function's (ern_examples:laid_out/3).
-spec parse_example(unicode:chardata()) ->
          {ok, {pos_integer(), pos_integer()}} | {error, ern_diagnostic:diagnostic()}.
parse_example(Text) ->
    case ern_lexer:tokenize(Text) of
        {ok, Tokens} ->
            try
                ok = no_module_doc_in_example(Tokens),
                {ok, example_body(Tokens)}
            catch
                throw:{parse_error, #diagnostic{} = Diagnostic} -> {error, Diagnostic}
            end;
        {error, _} = Error ->
            Error
    end.

%% Report §11.2: a doc example's `use`s and declarations, and its body,
%% the text parted where the body's first token begins (parse_example/1),
%% a column counted in code points, as the lexer counts it; or the refusal
%% of its declarations.
-spec example_parts(unicode:chardata()) ->
          {ok, {unicode:unicode_binary(), unicode:unicode_binary()}}
              | {error, ern_diagnostic:diagnostic()}.
example_parts(Text) ->
    case parse_example(Text) of
        {ok, {Line, Column}} ->
            Lines = binary:split(unicode:characters_to_binary(Text), <<"\n">>, [global]),
            {Above, [Own | Below]} = lists:split(Line - 1, Lines),
            {Left, Right} = lists:split(Column - 1, unicode:characters_to_list(Own)),
            {ok, {unicode:characters_to_binary([[Kept, "\n"] || Kept <- Above] ++ [Left]),
                  unicode:characters_to_binary(lists:join("\n", [Right | Below]))}};
        {error, _} = Error ->
            Error
    end.

%% One expression, an input at the prompt, for tests and the shell.
-spec parse_expr(unicode:chardata()) -> {ok, tuple()} | {error, ern_diagnostic:diagnostic()}.
parse_expr(Text) ->
    parse_expr(Text, []).

-spec parse_expr(unicode:chardata(), [no_new_names]) ->
          {ok, tuple()} | {error, ern_diagnostic:diagnostic()}.
parse_expr(Text, Options) ->
    parse_one(Text, Options,
              fun(Tokens) -> ok = check_docs_attached(Tokens, input), expr(Tokens) end,
              expression).

%% One statement of a block, for the shell: report §11.2, a `let` at the
%% prompt is a block `let`.
-spec parse_statement(unicode:chardata()) -> {ok, tuple()} | {error, ern_diagnostic:diagnostic()}.
parse_statement(Text) ->
    parse_statement(Text, []).

-spec parse_statement(unicode:chardata(), [no_new_names]) ->
          {ok, tuple()} | {error, ern_diagnostic:diagnostic()}.
parse_statement(Text, Options) ->
    parse_one(Text, Options,
              fun(Tokens) -> ok = check_docs_attached(Tokens, input), statement(Tokens) end,
              expression).

%% One type, for the prelude tables and tests.
-spec parse_type(unicode:chardata()) -> {ok, tuple()} | {error, ern_diagnostic:diagnostic()}.
parse_type(Text) ->
    parse_one(Text, [], fun type/1, type).

%% What Parse reads from the whole of Text, which must end there; EndsIn is
%% what Parse reads ends in, an `expression`, a statement's last among
%% them, or a `type` (report §11.5).
parse_one(Text, Options, Parse, EndsIn) ->
    case ern_lexer:tokenize(Text, Options) of
        {ok, Tokens} ->
            try
                case Parse(Tokens) of
                    {Node, [{eof, _}]} -> {ok, Node};
                    {Node, Rest} when EndsIn =:= expression ->
                        instead_after_expression("end of input", Rest, {other, ended(Node)});
                    {_, [Token | _]} ->
                        expected_instead("end of input", Token)
                end
            catch
                throw:{parse_error, #diagnostic{} = Diagnostic} ->
                    {error, incomplete_at_end(Tokens, prompt_helped(EndsIn, Tokens, Diagnostic))}
            end;
        {error, _} = Error ->
            Error
    end.

%% Report §11.5, §4.2: an input at the prompt, an expression or a statement,
%% that begins with the name `import` or `open` and does not parse has the
%% help that says there is none, whatever follows the name, and writes the
%% `use` of the type names after it where two or more follow; one that
%% begins with the name `alias` before such type names has the help that
%% writes their `use`. One that parses, a use of such a name the session
%% binds, is not refused.
prompt_helped(expression, [{ident, _, Name} | Rest], Diagnostic)
  when Name =:= import; Name =:= open ->
    Diagnostic#diagnostic{help = module_word_help(Name, Rest)};
prompt_helped(expression, [{ident, _, alias} | Rest], Diagnostic) ->
    case alias_help(Rest) of
        undefined -> Diagnostic;
        Help -> Diagnostic#diagnostic{help = Help}
    end;
%% Report §11.2: an input ends with its line where the parser can finish
%% it, so one that opens with `=` was meant as the end of the line before
%% it, `type T` among them, whatever input stood before it.
prompt_helped(expression, [{'=', _} | _], Diagnostic) ->
    Diagnostic#diagnostic{help = "an input ends with its line; write the `=` at the end of the"
                                 " line before it"};
%% Report §11.5, §11.2: Gleam's `pub` before a declaration at the prompt,
%% where a declaration is the session's without a word.
prompt_helped(expression, [{ident, _, pub}, {Word, _} | _], Diagnostic)
  when Word =:= fn; Word =:= type; Word =:= 'let' ->
    Diagnostic#diagnostic{help = "there is no `pub`, and a declaration at the prompt is written"
                                 " without it"};
prompt_helped(_, _, Diagnostic) ->
    Diagnostic.

%% Report §2.2: the `//!` lines before the module's first token and its
%% first `///` are the module's documentation, whatever token follows them.
module_doc([{module_doc, Position, DocLines} | Rest]) ->
    {#module_doc{span = ern_diagnostic:span(Position), text = ern_lexer:doc_text(DocLines)},
     Rest};
module_doc(Tokens) ->
    {undefined, Tokens}.

%% Report §11.4: a heading in the module's doc block is of level two or
%% deeper, and one in a declaration's, a constructor's or a field's of
%% level three or deeper, the levels above being the page's own; one above
%% is an error at its `///` or `//!` line. A heading in fenced code is code.
%% A `///` block first in a module's file was likely meant as its module's
%% doc block, and the help names `//!`.
doc_headings([{doc, _, DocLines} | Rest], module) ->
    helped(module_doc_help(), fun() -> headings(DocLines, 3) end),
    doc_headings(Rest, other);
doc_headings(Tokens, _Reading) ->
    lists:foreach(fun({module_doc, _, DocLines}) -> headings(DocLines, 2);
                     ({doc, _, DocLines}) -> headings(DocLines, 3);
                     (_) -> ok
                  end, Tokens).

headings(DocLines, Lowest) ->
    headings(fenced([Text || {_, _, Text} <- DocLines]), DocLines, Lowest).

headings([#fence{} = Fence | Parts], DocLines, Lowest) ->
    headings(Parts, lists:nthtail(line_count(Fence), DocLines), Lowest);
headings([Text | Parts], [{Line, Column, _} | DocLines], Lowest) ->
    Level = heading_level(binary_to_list(unindented(Text, 3))),
    Level =:= 0 orelse Level >= Lowest
        orelse throw({parse_error, heading_too_high(Line, Column, Level, Lowest)}),
    headings(Parts, DocLines, Lowest);
headings([], [], _Lowest) ->
    ok.

%% Report §2.2: a CommonMark text's lines as its fenced code blocks part
%% them (CommonMark 0.31, *Fenced code blocks*), each line outside a block
%% as it is and each block a #fence{}. An opening fence is a run of three
%% or more backticks, or of three or more tildes, after up to three spaces,
%% and its info string the rest of its line, which holds no backtick after
%% backticks. The block's content is every line after it up to a closing
%% fence, a run of its character at least as long after up to three spaces
%% and before nothing but spaces and tabs, or up to the text's end. The
%% one reader of fences, which ern_format and ern_examples ask too.
-spec fenced([binary()]) -> [binary() | #fence{}].
fenced([]) ->
    [];
fenced([Line | Rest]) ->
    case opening(Line) of
        {Char, Length, Indent, Info} ->
            {Lines, Closing, After} = fence_content(Rest, Char, Length, []),
            [#fence{language = first_word(Info), indent = Indent, opening = Line, lines = Lines,
                    closing = Closing, content = [unindented(Kept, Indent) || Kept <- Lines]}
             | fenced(After)];
        none ->
            [Line | fenced(Rest)]
    end.

%% Report §2.2: the count of the text's lines a fenced block takes, its
%% opening line, its content's and its closing line where it has one.
-spec line_count(#fence{}) -> pos_integer().
line_count(#fence{lines = Lines, closing = Closing}) ->
    1 + length(Lines) + length([Closing || Closing =/= none]).

%% An opening fence's character, its length, the spaces before it and its
%% info string; none for a line that opens no block.
opening(Line) ->
    Unindented = unindented(Line, 3),
    Indent = byte_size(Line) - byte_size(Unindented),
    case fence_run(Unindented) of
        {$`, Length, Info} ->
            case binary:match(Info, <<"`">>) of
                nomatch -> {$`, Length, Indent, Info};
                _ -> none
            end;
        {$~, Length, Info} ->
            {$~, Length, Indent, Info};
        none ->
            none
    end.

%% A block's content's lines up to its closing fence, the closing line, and
%% the lines after it; or every line, none and nothing where the text ends
%% first.
fence_content([], _Char, _Length, Acc) ->
    {lists:reverse(Acc), none, []};
fence_content([Line | Rest], Char, Length, Acc) ->
    case fence_run(unindented(Line, 3)) of
        {Char, Closing, After} when Closing >= Length ->
            case string:trim(After, both, " \t\r") of
                <<>> -> {lists:reverse(Acc), Line, Rest};
                _ -> fence_content(Rest, Char, Length, [Line | Acc])
            end;
        _ ->
            fence_content(Rest, Char, Length, [Line | Acc])
    end.

%% A run of three or more backticks or tildes at a line's start: its
%% character, its length and what follows it; none for a line that begins
%% otherwise.
fence_run(<<Char, _/binary>> = Line) when Char =:= $`; Char =:= $~ ->
    Rest = string:trim(Line, leading, [Char]),
    case byte_size(Line) - byte_size(Rest) of
        Length when Length >= 3 -> {Char, Length, Rest};
        _ -> none
    end;
fence_run(_) ->
    none.

%% An info string's first word, which names the block's language.
first_word(Info) ->
    hd(string:lexemes(Info, " \t\r") ++ [<<>>]).

%% A line without up to that many spaces before it.
unindented(<<$\s, Rest/binary>>, Count) when Count > 0 -> unindented(Rest, Count - 1);
unindented(Line, _) -> Line.

%% CommonMark's ATX heading: one to six `#`, then a space, a tab or the
%% line's end; 0 for a line that is no heading.
heading_level(Line) ->
    {Marks, Rest} = lists:splitwith(fun(Char) -> Char =:= $# end, Line),
    case {length(Marks), Rest} of
        {Level, []} when Level >= 1, Level =< 6 -> Level;
        {Level, [Next | _]} when Level >= 1, Level =< 6, Next =:= $\s orelse Next =:= $\t -> Level;
        _ -> 0
    end.

heading_too_high(Line, Column, Level, 2) ->
    #diagnostic{span = {Line, Column, {Line, Column + 3}}, code = 'shallow-heading',
                message = lists:flatten(io_lib:format("a heading of level ~B in the module's doc "
                                                      "block, which the page's title is", [Level])),
                help = "write it `##` or deeper: the module's page has its title at level 1"};
heading_too_high(Line, Column, Level, 3) ->
    #diagnostic{span = {Line, Column, {Line, Column + 3}}, code = 'shallow-heading',
                message = lists:flatten(io_lib:format("a heading of level ~B in a declaration's "
                                                      "doc block, which the page's sections are",
                                                      [Level])),
                help = "write it `###` or deeper: each declaration is a section of level 2"}.

%% A doc token stands only where report §2.2 attaches it: before a
%% top-level declaration, or, inside a type declaration, before a
%% constructor or a field, whatever blank lines stand between; anywhere
%% else it documents nothing and is an error. A `//!` block here stands
%% after the module's first token or its first `///`, or in a text Reading
%% reads that has no page, and is an error wherever it stands.
%%
%% InType is true inside a type or abstract type declaration, where no
%% expression can occur. Depth counts the open brackets, so that only a
%% declaration's word outside every bracket is top-level, or ends a type.
%% The brackets counted are those inside which a declaration's word or a
%% documented part stands: a block's braces, whose `let` and `fn` declare
%% nothing at the top level, and the parentheses of a type's parameters,
%% its fields and a tuple type, whose type names are no constructors; no
%% such word stands directly inside a list's brackets or a bitstring's.
check_docs_attached(Tokens, Reading) ->
    check_docs_attached(Tokens, false, 0, Reading).

check_docs_attached([{module_doc, Position, _} | _], _InType, _Depth, Reading) ->
    throw({parse_error, module_doc_misplaced(Position, Reading)});
check_docs_attached([{doc, _, _} | [{module_doc, _, _} | _] = Rest], InType, Depth, Reading) ->
    %% the `//!` is the error, whatever the `///` documents
    check_docs_attached(Rest, InType, Depth, Reading);
check_docs_attached([{doc, Position, _}, Next | Rest], InType, Depth, Reading) ->
    Attached = (Depth =:= 0 andalso is_declaration_start(Next, Rest))
               orelse (InType andalso is_documented_part(Next, Rest, Depth)),
    case {Attached, Next} of
        {true, _} ->
            check_docs_attached([Next | Rest], InType, Depth, Reading);
        {false, {eof, _}} ->
            %% report §11.2: the declaration it documents may come on the
            %% next line, so the shell takes one
            throw({parse_error, (doc_documents_nothing(Position))#diagnostic{incomplete = true}});
        {false, _} ->
            throw({parse_error, doc_documents_nothing(Position)})
    end;
check_docs_attached([Token | Rest], InType, Depth, Reading) ->
    {InType1, Depth1} =
        case ern_lexer:symbol(Token) of
            Symbol when Symbol =:= '('; Symbol =:= '#('; Symbol =:= '{' -> {InType, Depth + 1};
            Symbol when Symbol =:= ')'; Symbol =:= '}' -> {InType, Depth - 1};
            _ when Depth =:= 0 ->
                {is_type_head([Token | Rest])
                 orelse (InType andalso not lists:member(ern_lexer:symbol(Token),
                                                         ?DECLARATION_STARTS)),
                 Depth};
            _ -> {InType, Depth}
        end,
    check_docs_attached(Rest, InType1, Depth1, Reading);
check_docs_attached([], _, _, _) ->
    ok.

doc_documents_nothing(Position) ->
    diagnostic(Position, 'detached-doc-block', "a doc block documents nothing here",
               "a doc block stands directly above a top-level declaration, a constructor or a"
               " named field; a comment is written `//`").

%% Report §2.2: a doc example's first `//!` block, in Tokens, wherever it
%% stands, refused before the example is parsed, as check_placed_docs/2
%% refuses a module's at once.
no_module_doc_in_example(Tokens) ->
    case lists:keyfind(module_doc, 1, Tokens) of
        {module_doc, Position, _} -> throw({parse_error, module_doc_misplaced(Position, example)});
        false -> ok
    end.

%% Report §2.2: a `//!` block that is not the module's, of a text Reading
%% reads. The text may end after it, but nothing that follows makes it the
%% module's, so it is no incomplete input (report §11.2). Report §11.5: an
%% input and a doc example have no module doc block, and the help says so.
module_doc_misplaced(Position, module) ->
    diagnostic(Position, 'detached-doc-block', "a doc block documents nothing here",
               "a `//!` line stands at the head of a module, before its first `use`, declaration"
               " and `///`; a comment is written `//`");
module_doc_misplaced(Position, _Reading) ->
    diagnostic(Position, 'detached-doc-block', "a doc block documents nothing here",
               "an input and an example have no module doc block; a comment is written `//`").

%% Report §2.2: inside a type declaration, a doc block documents a
%% constructor or its `|`, outside every bracket, or a named field's name,
%% and no type a field holds.
is_documented_part({typename, _, _}, _, 0) -> true;
is_documented_part({'|', _}, _, 0) -> true;
is_documented_part({ident, _, _}, [{':', _} | _], _) -> true;
is_documented_part(_, _, _) -> false.

%% Report §11.5: a doc block placed where it documents nothing is refused,
%% unless the module holds an error no later than the token the doc block
%% stands above: a misplaced bracket makes such an error, and makes a
%% well-placed doc block look misplaced, so that error is reported. No
%% bracket makes a `//!` block the module's, so one is refused at once.
check_placed_docs(Tokens, Reading) ->
    try
        check_docs_attached(Tokens, Reading)
    catch
        throw:{parse_error, #diagnostic{span = DocSpan} = DocDiagnostic} ->
            case [{Kind, Next}
                  || {{Kind, Position, _}, Next} <- lists:zip(lists:droplast(Tokens), tl(Tokens)),
                     is_doc(Kind), ern_diagnostic:span(Position) =:= DocSpan] of
                [{doc, Next} | _] ->
                    Above = ern_diagnostic:span(ern_lexer:position(Next)),
                    throw({parse_error, earlier_error(Tokens, Above, DocDiagnostic)});
                _ ->
                    throw({parse_error, DocDiagnostic})
            end
    end.

is_doc(Kind) -> Kind =:= doc orelse Kind =:= module_doc.

earlier_error(Tokens, {AboveLine, AboveColumn, _}, DocDiagnostic) ->
    try program([Token || Token <- Tokens, not is_doc(ern_lexer:symbol(Token))]) of
        _ -> DocDiagnostic
    catch
        throw:{parse_error, #diagnostic{span = {Line, Column, _}} = Diagnostic}
          when {Line, Column} =< {AboveLine, AboveColumn} -> Diagnostic;
        throw:{parse_error, _} -> DocDiagnostic
    end.

%% `fn` before a bracket opens a lambda, not a declaration. Report §2.4: a
%% word a declaration begins with begins one directly under a doc block at
%% the top level, whatever follows it, as it does at a declaration's place
%% (declaration/2), so that the declaration is refused where it is wrong.
is_declaration_start({fn, _}, [{'(', _} | _]) -> false;
is_declaration_start(Token, _) -> lists:member(ern_lexer:symbol(Token), ?DECLARATION_STARTS).

%% Report §2.4, Appendix A: whether Tokens begin with `type`, `export`,
%% `abstract` or `foreign` and a token that may follow that word in a
%% declaration, as in `type Point`.
is_declaration_head([{Word, _} | Rest]) ->
    lists:member(Word, ?DECLARATION_WORDS) andalso is_declaration_head(Word, Rest);
is_declaration_head(_) ->
    false.

%% The same of the word Word before Tokens.
is_declaration_head(type, [{typename, _, _} | _]) ->
    true;
is_declaration_head(type, [{ident, _, alias} | _]) ->
    true;
is_declaration_head(export, [Next | _]) ->
    lists:member(ern_lexer:symbol(Next), [type, abstract, foreign, fn, 'let']);
is_declaration_head(abstract, [{type, _} | _]) ->
    true;
is_declaration_head(foreign, [{Next, _} | _]) ->
    Next =:= type orelse Next =:= fn;
is_declaration_head(_, _) ->
    false.

%% Appendix A's TypeDecl and AliasDecl, which begin with `type`.
is_type_head([{type, _} | _]) -> true;
is_type_head(_) -> false.

%%
%% Program and declarations
%%

%% Appendix A's Program: the module's `use`s, then its declarations.
program(Tokens) ->
    program(Tokens, module).

%% The same of a text Reading reads (parse/2). Report §11.2's **Inputs**:
%% an input that begins with a `use` holds `use`s and then declarations,
%% none of them a `let`, so a refusal after its `use`s names no `let`; an
%% input's `let` is a block's, so no help names a top-level `let`.
program(Tokens, Reading) ->
    {Uses, Tokens1} = uses(Tokens, [], Reading),
    Within = case {Reading, Uses} of
                 {input, [_ | _]} -> use_input;
                 {input, []} -> input;
                 _ -> module
             end,
    Uses ++ after_uses(Uses, Tokens1, fun() -> declarations(Tokens1, Within, []) end).

%% Within is what the declarations stand in (declaration/4).
declarations([{eof, _}], _Within, Acc) ->
    lists:reverse(Acc);
declarations(Tokens, Within, Acc) ->
    Parse = fun() -> declaration(Tokens, Acc =:= [], expression_ended(Acc), Within) end,
    {Declaration, Tokens1} = case is_type_brace(Tokens, Acc) of
                                 true -> helped_at(hd(Tokens), type_brace_help(), Parse);
                                 false -> Parse()
                             end,
    declarations(Tokens1, Within, [Declaration | Acc]).

%% Report §11.5, §3.5: whether Tokens begin with a `{` straight after the
%% name or the parameters of a type's declaration, the last of Acc, where
%% another language opens its constructors.
is_type_brace([{'{', _} | _], [#type_declaration{constructors = []} | _]) ->
    true;
is_type_brace([{'{', _} | _],
              [#abstract_declaration{declaration = #type_declaration{constructors = []}} | _]) ->
    true;
is_type_brace(_, _) ->
    false.

type_brace_help() ->
    "a type's constructors follow `=`, as in `type Msg = Inc(Int) | Reset`".

%% Report §11.2: a doc example's `use`s and declarations, and the place of
%% the first token of its body, the statements of a block. An example whose
%% first token is `use` is read as an expression or as a `use` by the rule
%% for an input at the prompt (**Inputs**), and a `=` or a `!` after it has
%% the help it has there, after a name (§11.5).
example_body([{ident, _, use} = Use | Rest] = Tokens) ->
    case is_use_expression(Tokens) of
        true ->
            body_place(Tokens);
        false ->
            Parse = fun() ->
                            {Uses, Rest1} = uses(Tokens, [], example),
                            after_uses(Uses, Rest1, fun() -> example_declarations(Rest1, true) end)
                    end,
            case Rest of
                [{Operator, _} | _] when Operator =:= '='; Operator =:= '!' ->
                    {Var, _} = primary([Use | Rest]),
                    helped(after_expression_help({other, Var}, Rest), Parse);
                _ ->
                    Parse()
            end
    end;
example_body(Tokens) ->
    example_declarations(Tokens, true).

%% Report §11.2: where an example's declarations end and its body begins,
%% as its paragraph on an example reads them; the declaration's own parse
%% decides which token continues it. Report §2.2: a doc block before the
%% body documents nothing. First is whether no declaration stands before.
example_declarations([{eof, Position}], _First) ->
    fail(Position, 'missing-block-value', "an example ends with an expression, not a declaration",
         "write the body after the declarations, and end a `fn` or a `let` before it with `;`");
example_declarations([{doc, Position, _} | Rest] = Tokens, First) ->
    case is_example_declaration(Rest) of
        true -> example_declaration(Tokens, First);
        false -> throw({parse_error, doc_documents_nothing(Position)})
    end;
example_declarations(Tokens, First) ->
    case is_example_declaration(Tokens) of
        true -> example_declaration(Tokens, First);
        false -> body_place(Tokens)
    end.

%% A declaration's refusal after an expression is not met here, since a
%% token that cannot continue the expression begins the body. Report
%% §11.5: a `let` refused as a top-level `let` that a block would take, one
%% that binds a pattern or binds with `<-`, has the help that ends it with
%% `;`, which makes it the body's. Report §2.2: a doc block inside the
%% declaration documents nothing (doc_refused/2).
example_declaration(Tokens, First) ->
    try declaration(Tokens, First, none, example) of
        {_, Rest} -> example_declarations(Rest, false)
    catch
        throw:{parse_error, #diagnostic{code = ErrorCode} = Diagnostic} ->
            case {doc_refused(Tokens, Diagnostic), is_block_let(undocumented(Tokens), ErrorCode)} of
                {Diagnostic, true} ->
                    throw({parse_error, Diagnostic#diagnostic{help = "end the `let` with `;`, and"
                                                                     " the example's body begins"
                                                                     " at it"}});
                {Refused, _} ->
                    throw({parse_error, Refused})
            end
    end.

%% Whether Tokens begin a `let` that a block binds and a top-level `let`
%% does not, refused with ErrorCode: one whose pattern is no name, or one
%% that binds with `<-`.
is_block_let([{'let', _} | _], 'bind-outside-block') ->
    true;
is_block_let([{'let', _} | Rest], _ErrorCode) ->
    try pattern(Rest) of
        {#p_var{}, _} -> false;
        _ -> true
    catch
        throw:{parse_error, _} -> false
    end;
is_block_let(_, _) ->
    false.

undocumented([{doc, _, _} | Tokens]) -> Tokens;
undocumented(Tokens) -> Tokens.

%% Report §11.2: where the body, Tokens, begins. The body is the statements
%% of a block that the example's end closes, and is refused as one, so that
%% a body unfinished where the example ends is refused at the end of input.
%% Report §2.2: no doc block stands in a body, so one the body's parse
%% stops at documents nothing, and a `//!` was refused before.
body_place([Token | _] = Tokens) ->
    try statements(Tokens, [], eof) of
        _ -> ok
    catch
        throw:{parse_error, Diagnostic} -> throw({parse_error, doc_refused(Tokens, Diagnostic)})
    end,
    {Line, Column, _, _} = ern_lexer:position(Token),
    {Line, Column}.

%% Report §2.2: the refusal of a parse of Tokens, in an example, that
%% stopped at a doc block, which documents nothing there; any other
%% refusal, Diagnostic, as it is.
doc_refused(Tokens, #diagnostic{span = Span} = Diagnostic) ->
    case [Position || {doc, Position, _} <- Tokens, ern_diagnostic:span(Position) =:= Span] of
        [Position | _] -> doc_documents_nothing(Position);
        [] -> Diagnostic
    end.

%% Report §11.2, §2.4: whether Tokens begin a top-level declaration of an
%% example: `export`, `type`, `abstract` or `foreign`, a `fn` that names
%% what it declares, or a `let`, where no `;` ends the `fn` or the `let`
%% read as a statement. One that is no statement is read as a module's
%% declaration, which refuses it as a module would.
is_example_declaration([{Word, _} | _]) when Word =:= export; Word =:= type; Word =:= abstract;
                                             Word =:= foreign ->
    true;
is_example_declaration([{fn, _}, {'(', _} | _]) ->
    false;
is_example_declaration([{Word, _} | _] = Tokens) when Word =:= fn; Word =:= 'let' ->
    try statement(Tokens) of
        {_, [{';', _} | _]} -> false;
        _ -> true
    catch
        throw:{parse_error, _} -> true
    end;
is_example_declaration(_) ->
    false.

%% Report §11.2's **Inputs**: whether Tokens begin with `use` and are read
%% as an expression, where that word ends the input or the token after it
%% can continue an expression that begins with a name, as in `use` and
%% `use.size`; the shell asks it of an input, and a doc example is read so
%% too.
-spec is_use_expression([ern_lexer:token()]) -> boolean().
is_use_expression([{ident, _, use}, Next | _]) ->
    element(1, Next) =:= eof orelse continues_name(Next);
is_use_expression(_) ->
    false.

%% Report §2.4, §4.2: `use` is a word where a module's first declaration
%% may begin, so every `use` before it begins a `use`. Reading is what
%% reads them (parse/2), and the first `use` of an input is told apart.
uses([{ident, Position, use} | Rest], Acc, Reading) ->
    {Use, Rest1} = use(Position, Rest, Reading =:= input andalso Acc =:= []),
    uses(Rest1, [Use | Acc], Reading);
uses(Tokens, Acc, _Reading) ->
    {lists:reverse(Acc), Tokens}.

%% Report §11.5, §4.2: what Parse reads after the `use`s, Uses, whose
%% first of Tokens, the `as` after the last one's type names, writes
%% another language's alias of a module, which Ernest names by its last
%% segment.
after_uses([_ | _] = Uses, [{as, _} = As | _], Parse) ->
    #use{target = Target} = lists:last(Uses),
    helped_at(As, "a `use` names its target by its last segment, `"
                  ++ atom_to_list(lists:last(Target)) ++ "`, and by no other name", Parse);
after_uses(_Uses, _Tokens, Parse) ->
    Parse().

%% Appendix A's Use: `use` and type names joined by `.`. Report §11.5: a
%% name after `use` writes a module's name in lowercase, and a string
%% after the first `use` of an input, FirstInInput, a file another
%% language loads, which `:load` loads; a name after the type names names
%% what they hold, which a `use` of them reaches.
use(_Position, [{ident, _, _} = Token | _], _FirstInInput) ->
    expected_instead("a type name", Token,
                     "a `use` names a module, whose name begins with an uppercase letter, as in"
                     " `use Shop.Order`");
use(_Position, [{string, _, _} = Token | _], true) ->
    expected_instead("a type name", Token, "a module is loaded with `:load`, as in `:load Main`");
use(Position, Tokens, _FirstInInput) ->
    {First, FirstPosition, Rest} = expect_typename_position(Tokens),
    {Target, Rest1} = use_target(Rest, [First]),
    spanned({#use{span = Position, target = Target,
                  target_span = ern_diagnostic:span(span_through(FirstPosition, Tokens, Rest1))},
             Rest1}).

%% Report §11.5, §4.2: a `{` after the `.` after the type names imports
%% names as another language does, and the help says how the first name in
%% the braces is written (braced_use_help/2).
use_target([{'.', _} | [Token | Rest] = Tokens], Acc) ->
    dot_ended(Tokens, "expected a type name after `.`",
              fun() ->
                  case Token of
                      {typename, _, Name} ->
                          use_target(Rest, [Name | Acc]);
                      {ident, _, Name} ->
                          expected_instead("a type name", Token,
                                           used_name_help(lists:reverse(Acc), Name));
                      {'{', Position} ->
                          {ErrorCode, Message} = instead("expected a type name", Token),
                          wanted(typename, Position, ErrorCode, Message,
                                 braced_use_help(lists:reverse(Acc), Rest));
                      _ ->
                          expect_typename_position(Tokens)
                  end
              end);
use_target(Rest, Acc) ->
    {lists:reverse(Acc), Rest}.

%% Report §11.5, §4.2: the help of a name after a `use`'s type names,
%% `Target.name`, which names it without a `use` after one type name and
%% after the `use` of them after more.
used_name_help([Only], Name) ->
    "`" ++ atom_to_list(Only) ++ "." ++ atom_to_list(Name) ++ "` names it without a `use`";
used_name_help(Target, Name) ->
    use_then_help(Target, Name).

%% The help of a `{` after a `use`'s type names, Target, before Tokens:
%% after one type name, which a `use` cannot shorten, the first name in
%% the braces written whole, and no help where none stands first; after
%% more, the `use` of them and how that name is then written.
braced_use_help([_] = Target, [{ident, _, Name} | _]) ->
    used_name_help(Target, Name);
braced_use_help([_], _) ->
    undefined;
braced_use_help(Target, [{ident, _, Name} | _]) ->
    use_then_help(Target, Name);
braced_use_help(Target, _) ->
    "write `use " ++ dotted(Target) ++ "`".

use_then_help(Target, Name) ->
    "write `use " ++ dotted(Target) ++ "`, and `" ++ atom_to_list(lists:last(Target)) ++ "."
    ++ atom_to_list(Name) ++ "` then names it".

%% The expression the declaration before ends in, a function's or a
%% `let`'s body, or none (report §11.5).
expression_ended([#fn_declaration{body = Body} | _]) -> Body;
expression_ended([#let_declaration{body = Body} | _]) -> Body;
expression_ended(_) -> none.

%% The expression a statement, an input at the prompt among them, ends in:
%% a binding's and a `fn`'s body, and an expression itself.
ended(#binding{expr = Expr}) -> Expr;
ended(#fn_declaration{body = Body}) -> Body;
ended(Expr) -> Expr.

%% First is whether no declaration stands before, so that a `use` may
%% stand here; Ended is the expression the declaration before ends in, or
%% none; Within is what the declaration stands in: a `module`, an input at
%% the prompt, `input`, or one that began with a `use`, `use_input`, where
%% no `let` may stand, or a doc `example`, where a body may follow its
%% declaration's (expr/2).
declaration(Tokens, First, Ended, Within) ->
    Place = case Within of
                example -> example;
                _ -> declaration
            end,
    {Doc, Tokens1} = doc(Tokens),
    {Export, Tokens2} = case Tokens1 of
                            [{export, _} | Rest] -> {true, no_doc_after(Rest)};
                            _ -> {false, Tokens1}
                        end,
    case Tokens2 of
        [{type, _} | _] -> type_declaration(Tokens2, Doc, Export);
        [{abstract, _} | _] -> abstract_declaration(Tokens2, Doc, Export);
        [{fn, _} | _] -> fn_declaration(Tokens2, Doc, Export, Place);
        [{'let', _} | _] -> let_declaration(Tokens2, Doc, Export, Place, Within);
        [{foreign, _} | _] -> foreign_declaration(Tokens2, Doc, Export);
        [{'<-', _} = Token | _] ->
            expected_instead("a declaration", Token);
        [Token | _] ->
            %% Appendix A's Declaration: `export` may begin one, once; the
            %% log's *The Head's Refusal Names `use`*: where a `use` may
            %% stand, before the module's first declaration, it is named
            %% too (report §4.2)
            Words = ["`export`" || not Export] ++ ["`type`", "`abstract`", "`fn`"]
                    ++ ["`let`" || Within =/= use_input] ++ ["`foreign`"],
            Declarations = "a declaration (" ++ lists:append(lists:join(", ", Words)) ++ ")",
            Starts = case not Export andalso First of
                         true -> "a `use` or " ++ Declarations;
                         false -> Declarations
                     end,
            After = case Export of
                        false -> Ended;
                        true -> none
                    end,
            %% report §11.5, §4.2: a `use` takes no `export`, and after the
            %% module's first declaration a `use` before a type name stands
            %% where none may; §4.4: `abstract` is the word for another
            %% language's `opaque`
            Help = case {Export, Tokens2} of
                       {true, [{ident, _, use}, {typename, _, _} | _]} when not First ->
                           misplaced_use;
                       {true, [{ident, _, use} | _]} -> "a `use` takes no `export`";
                       {true, [{ident, _, opaque} | _]} ->
                           "a type whose constructors its module keeps is `export abstract type`";
                       _ -> declaration_help(Tokens2, After)
                   end,
            wanted(declaration, ern_lexer:position(Token), 'unexpected-token',
                   "expected " ++ Starts ++ " instead of " ++ describe(Token), Help)
    end.

%% Report §11.5, §4.2, §4.1, §2.2: the name `import` or `open` where a
%% declaration stands has the help that says there is none, and writes the
%% `use` of two or more type names after it, and a `-` before the name
%% `import` too; the name `alias` before such type names writes their
%% `use`, and the name `use` before a type name says where a `use`
%% stands; a `-` before any other name or a reserved word writes a
%% module's attribute as Erlang does, and a `%` its comment; the name
%% `pub`, Gleam's, names `export`. A token directly after a declaration's
%% body, the expression After, has the help it has after any expression.
declaration_help([{ident, _, Name} | Rest], _After) when Name =:= import; Name =:= open ->
    module_word_help(Name, Rest);
declaration_help([{ident, _, alias} | Rest] = Tokens, After) ->
    case alias_help(Rest) of
        undefined -> declaration_help_after(Tokens, After);
        Help -> Help
    end;
declaration_help([{ident, _, use}, {typename, _, _} | _], _After) ->
    misplaced_use;
declaration_help([{ident, _, pub} | Rest], _After) ->
    pub_help(Rest);
declaration_help([{'%', _} | _], _After) ->
    comment_help();
declaration_help([{'-', _}, {ident, _, import} | Rest], _After) ->
    module_word_help(import, Rest);
declaration_help([{'-', _}, {ident, _, _} | _], _After) ->
    attribute_help();
declaration_help([{'-', _}, Next | _], _After) ->
    case reserved_word(Next) of
        {ok, _} -> attribute_help();
        none -> undefined
    end;
declaration_help(Tokens, After) ->
    declaration_help_after(Tokens, After).

%% Report §11.5, §4.2: Gleam's `pub` where a declaration stands, before
%% Tokens, names `export`, and how it stands before the word after it where
%% that word begins a declaration.
pub_help([Next | _]) ->
    case lists:member(ern_lexer:symbol(Next), ?DECLARATION_STARTS) of
        true -> "a declaration is exported with `export`, as `export "
                ++ atom_to_list(ern_lexer:symbol(Next)) ++ "`";
        false -> "a declaration is exported with `export`"
    end.

declaration_help_after(_, none) ->
    undefined;
declaration_help_after(Tokens, After) ->
    after_expression_help({other, After}, Tokens).

%% Report §11.5, §4.2: there is no `import`, and no `open`; where two or
%% more type names joined by `.` follow the word, Tokens, the help writes
%% their `use`, as typed.
module_word_help(Word, Tokens) ->
    case joined_typenames(Tokens) of
        [_, _ | _] = Target ->
            "there is no `" ++ atom_to_list(Word) ++ "`: " ++ use_written_help(Target);
        _ ->
            no_module_word_help(Word)
    end.

no_module_word_help(Word) ->
    "there is no `" ++ atom_to_list(Word) ++ "`: a module is named where it is used, as"
    " `List.map`".

%% Report §11.5, §4.2: the name `alias` before two or more type names
%% joined by `.`, Tokens, writes OCaml's or Elixir's alias of a module,
%% which their `use` gives; undefined before anything else.
alias_help(Tokens) ->
    case joined_typenames(Tokens) of
        [_, _ | _] = Target -> use_written_help(Target);
        _ -> undefined
    end.

use_written_help(Target) ->
    "write `use " ++ dotted(Target) ++ "`, and `" ++ atom_to_list(lists:last(Target))
    ++ "` then names it".

%% Report §11.5, §4.2: the help of a `use` after the module's first
%% declaration, or as a statement of a block, which a help names as
%% `misplaced_use` until its diagnostic is made, so that the diagnostic
%% says what it refuses (diagnostic/4).
use_placed_help() ->
    "a `use` stands before its module's first declaration".

%% The type names joined by `.` that Tokens begin with, as written.
joined_typenames([{typename, _, Name}, {'.', _} | [{typename, _, _} | _] = Rest]) ->
    [Name | joined_typenames(Rest)];
joined_typenames([{typename, _, Name} | _]) ->
    [Name];
joined_typenames(_) ->
    [].

dotted(Names) ->
    lists:append(lists:join(".", [atom_to_list(Name) || Name <- Names])).

attribute_help() ->
    "a module has no attributes: its name is its file's, and `export` stands before what it"
    " exports".

comment_help() ->
    "a comment begins with `//`".

doc([{doc, _, DocLines} | Rest]) -> {ern_lexer:doc_text(DocLines), Rest};
doc(Tokens) -> {undefined, Tokens}.

%% Report §2.2: a doc block after `export`, `abstract` or `foreign`, the
%% first of Tokens, stands inside its declaration and documents nothing.
no_doc_after([{doc, Position, _} | _]) -> throw({parse_error, doc_documents_nothing(Position)});
no_doc_after(Tokens) -> Tokens.

%% Report §3.5, Appendix A's TypeDecl: without `=` the type has no
%% constructor, and its declaration ends after its parameters. `alias`
%% after `type` makes an alias (§2.4, §3.12).
type_declaration([{type, Position}, {ident, _, alias} | Rest], Doc, Export) ->
    alias_declaration(Position, Rest, Doc, Export);
type_declaration([{type, Position} | Rest], Doc, Export) ->
    {{Name, NameSpan, {Params, ParamSpans}}, Rest2} = type_head(Rest),
    {Constructors, Derives, Rest5} =
        case Rest2 of
            [{'=', _} | Rest3] ->
                {Declared, Rest4} = constructors(Rest3),
                {Derived, AfterDerives} = optional_derives(Rest4),
                {Declared, Derived, AfterDerives};
            [{ident, DerivesPosition, derives} | _] ->
                %% report §3.5, §11.5: there is nothing to derive over
                fail(DerivesPosition, 'derives-without-constructors',
                     "`derives` follows a type's constructors, and "
                     ++ atom_to_list(Name) ++ " has none");
            [{typename, _, _} = Token | _] ->
                %% report §3.5, Appendix A: no declaration opens with a type
                %% name, so one here is a constructor whose `=` was left out
                expected_instead("`=`", Token);
            _ ->
                {[], undefined, Rest2}
        end,
    spanned({#type_declaration{span = Position, doc = Doc, export = Export, name = Name,
                               params = Params, param_spans = ParamSpans,
                               constructors = Constructors, derives = Derives,
                               name_span = NameSpan},
             Rest5}).

%% Report §3.12, Appendix A's AliasDecl: an alias's name, its parameters
%% and its body, which is an annotation as a field's type is (§4.7). An
%% alias has no constructor, so `derives` after its body is refused with a
%% text of its own (§11.5).
alias_declaration(Position, Rest, Doc, Export) ->
    {{Name, NameSpan, {Params, ParamSpans}}, Rest2} = type_head(Rest),
    {Body, Rest3} = field_type(expect(Rest2, '=')),
    case Rest3 of
        [{ident, DerivesPosition, derives} | _] ->
            fail(DerivesPosition, 'derives-without-constructors',
                 "`derives` follows a type's constructors, and the alias "
                 ++ atom_to_list(Name) ++ " has none");
        _ ->
            spanned({#alias_declaration{span = Position, doc = Doc, export = Export,
                                        name = Name, params = Params, param_spans = ParamSpans,
                                        body = Body, name_span = NameSpan},
                     Rest3})
    end.

%% Appendix A's TypeDecl and AliasDecl: the head after `type` or `type
%% alias`, the type's name with its span, and its type variables and
%% their spans.
type_head(Tokens) ->
    {Name, Rest} = expect_typename(Tokens),
    NameSpan = ern_diagnostic:span(span_through(ern_lexer:position(hd(Tokens)), Tokens, Rest)),
    {Parameters, Rest1} = optional_typevars(Rest),
    {{Name, NameSpan, lists:unzip(Parameters)}, Rest1}.

%% Report §3.5, §4.4, §2.4, Appendix A's TypeDecl: `derives compare` or
%% `derives equality` after the constructors, the word kept with its span,
%% for the errors of what it derives; `derives` and the word after it are
%% identifiers read by their place, where no other can stand. A `,` after
%% the word asks for both, which the grammar does not take (§11.5).
optional_derives([{ident, {Line, Column, _, PreviousEnd}, derives},
                  {ident, {_, _, End, _}, Word} | Rest])
  when Word =:= compare; Word =:= equality ->
    case Rest of
        [{',', _} = Comma | _] ->
            fail(ern_lexer:position(Comma), 'derives-both',
                 "`derives` names one of compare and equality",
                 "`derives compare` gives an abstract type its equality too");
        _ ->
            {{Word, ern_diagnostic:span({Line, Column, End, PreviousEnd})}, Rest}
    end;
optional_derives([{ident, _, derives}, Token | _]) ->
    fail(ern_lexer:position(Token), 'unknown-derivation',
         "`derives` names compare or equality, not " ++ describe(Token));
optional_derives(Tokens) ->
    {undefined, Tokens}.

%% Each type variable with its span; that the parameters are distinct is
%% §4.3's rule, which the checker holds.
optional_typevars([{'(', _} | Rest]) ->
    {Parameters, Rest1} = separated(Rest, ',', fun typevar/1),
    {Parameters, expect_after_items(Rest1)};
optional_typevars(Tokens) ->
    {[], Tokens}.

typevar(Tokens) ->
    {Variable, Position, Rest} = expect_ident_position(Tokens),
    {{Variable, ern_diagnostic:span(Position)}, Rest}.

%% Report §2.2: a doc block before a constructor documents it, above the
%% constructor or above the `|` that leads it.
constructors(Tokens) ->
    {Constructor, Rest} = constructor(Tokens),
    constructors_rest(Rest, [Constructor]).

constructors_rest([{doc, _, DocLines}, {'|', _} | Rest], Acc) ->
    {Constructor, Rest1} = constructor(Rest, ern_lexer:doc_text(DocLines)),
    constructors_rest(Rest1, [Constructor | Acc]);
constructors_rest([{'|', _} | Rest], Acc) ->
    {Constructor, Rest1} = constructor(Rest),
    constructors_rest(Rest1, [Constructor | Acc]);
constructors_rest(Rest, Acc) ->
    {lists:reverse(Acc), Rest}.

constructor(Tokens) ->
    {Doc, Tokens1} = doc(Tokens),
    constructor(Tokens1, Doc).

constructor(Tokens, Doc) ->
    {Name, Position, Rest} = expect_typename_position(Tokens),
    Named = case Rest of
                [{'(', _}, {ident, _, _}, {':', _} | _] -> true;
                [{'(', _}, {doc, _, _}, {ident, _, _}, {':', _} | _] -> true;
                _ -> false
            end,
    case Rest of
        [{'(', _} | Rest1] when Named ->
            {Fields, Rest2} = separated(Rest1, ',', fun field/1),
            spanned({#constructor{span = Position, doc = Doc, name = Name,
                                  fields = {named, Fields}},
                     expect_after_items(Rest2)});
        [{'(', _} | Rest1] ->
            {Type, Rest2} = field_type(Rest1),
            case Rest2 of
                [{',', Comma} | Rest3] ->
                    %% report §3.1, §3.5: several positional fields, which
                    %% the checker refuses, as an alias where they read as
                    %% a type applied, `type Alias = Either(String, Int)`
                    {More, Rest4} = separated(Rest3, ',', fun field_type/1),
                    spanned({#constructor{span = Position, doc = Doc, name = Name,
                                          fields = {positionals, [Type | More],
                                                    ern_diagnostic:span(Comma)}},
                             expect_after_items(Rest4)});
                _ ->
                    spanned({#constructor{span = Position, doc = Doc, name = Name,
                                          fields = {positional, Type}},
                             expect(Rest2, ')')})
            end;
        _ ->
            spanned({#constructor{span = Position, doc = Doc, name = Name}, Rest})
    end.

field(Tokens) ->
    {Doc, Tokens1} = doc(Tokens),
    {Name, Position, Rest} = expect_ident_position(Tokens1),
    {Type, Rest1} = field_type(expect(Rest, ':')),
    spanned({#field{span = Position, doc = Doc, name = Name, annotation = Type}, Rest1}).

%% Report §4.7: a field's type, named or positional, is an annotation
%% outside a foreign declaration, so a type variable marked there is
%% refused as a parameter's is.
field_type(Tokens) ->
    {Type, Rest} = type(Tokens),
    unmarked(Type, Rest),
    {Type, Rest}.

abstract_declaration([{abstract, Position} | Rest], Doc, Export) ->
    {TypeDeclaration, Rest1} = case no_doc_after(Rest) of
                                   [{type, _} | _] ->
                                       type_declaration(Rest, undefined, false);
                                   [Token | _] ->
                                       fail(ern_lexer:position(Token), 'unexpected-token',
                                            "expected `type` after `abstract`")
                               end,
    spanned({#abstract_declaration{span = Position, doc = Doc, export = Export,
                                   declaration = TypeDeclaration}, Rest1}).

%% Place is where the body stands (expr/2): a top-level declaration's, or
%% a local function's in a block.
fn_declaration([{fn, Position} | Rest], Doc, Export, Place) ->
    {MemberOf, Name, Rest1} = declaration_name(Rest),
    NameSpan = ern_diagnostic:span(span_through(ern_lexer:position(hd(Rest)), Rest, Rest1)),
    {Params, Rest2} = params(Rest1),
    {ResultType, Effect, Rest3} = optional_result_type(Rest2, plain),
    {Requirement, Rest4} = optional_requirement(Rest3),
    {Body, Rest5} = expr(expect(Rest4, '='), Place),
    Declaration = #fn_declaration{span = Position, doc = Doc, export = Export,
                                  member_of = MemberOf, name = Name, params = Params,
                                  result_type = ResultType, effect = Effect,
                                  requirement = Requirement, body = Body, name_span = NameSpan},
    spanned({Declaration, Rest5}).

%% Report §4.9, §2.4, Appendix A's Requirement: `needs` and the members it
%% names, after the result type; `needs` is an identifier read by its place,
%% where no other can stand.
optional_requirement([{ident, _, needs} | Rest]) ->
    separated(Rest, ',', fun member/1);
optional_requirement(Tokens) ->
    {[], Tokens}.

%% Appendix A's Need, the member a requirement names: a type variable, `.`,
%% and compare, negate, an operator or show (report §4.9, §4.8, E.1).
member([{ident, Position, Variable}, {'.', _}, Token | Rest]) ->
    Expected = "expected " ++ members_text(requirement) ++ " after `.`",
    after_dot([Token | Rest], Expected),
    Name = case Token of
               {ident, {_, _, End, _}, Word} ->
                   %% report §11.5: the error covers the member as written,
                   %% `a.zero`
                   {Line, Column, _, _} = Position,
                   lists:member(Word, [compare, negate, show])
                       orelse fail({Line, Column, End}, 'invalid-member',
                                   "`" ++ atom_to_list(Word) ++ "` is not what a requirement"
                                   " names: " ++ members_text(requirement)),
                   Word;
               _ ->
                   %% report §2.6: the message names the six operators that
                   %% may be members, since `<` is an operator too
                   is_userop(Token)
                       orelse fail(ern_lexer:position(Token), 'unexpected-token',
                                   Expected ++ " instead of " ++ describe(Token)),
                   ern_lexer:symbol(Token)
           end,
    spanned({#member{span = Position, member_of = Variable, name = Name}, Rest});
member([{ident, _, Variable}, Token | _]) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected `.` after " ++ atom_to_list(Variable) ++ " instead of " ++ describe(Token),
         "a requirement names a member of a type variable, as `needs a.compare`");
member([Token | _]) ->
    {ErrorCode, Message} = instead("expected a type variable", Token),
    fail(ern_lexer:position(Token), ErrorCode, Message,
         "a requirement names a member of a type variable, as `needs a.compare`").

%% Report §4.5, Appendix A's DeclName: a member, declared with `fn`, is an
%% operator, `compare` or `negate`, what the language resolves by the
%% operand's type; a type's other operations are functions of its module.
declaration_name([{ident, _, Name} | Rest]) ->
    {undefined, Name, Rest};
declaration_name([{typename, _, MemberOf}, {'.', _}, Token | Rest]) ->
    Expected = "expected " ++ members_text(declaration) ++ " after `.`",
    after_dot([Token | Rest], Expected),
    case Token of
        {ident, Position, Name} ->
            lists:member(Name, [compare, negate])
                orelse fail(Position, 'invalid-member',
                            atom_to_list(Name) ++ " cannot be a member of "
                            ++ atom_to_list(MemberOf) ++ ": a member is "
                            ++ members_text(declaration),
                            "a type's other operations are functions of its module: write `fn "
                            ++ atom_to_list(Name) ++ "`"),
            {MemberOf, Name, Rest};
        _ ->
            %% report §2.6: the message names the six operators that may
            %% be members, since `<` is an operator too
            is_userop(Token)
                orelse fail(ern_lexer:position(Token), 'unexpected-token',
                            Expected ++ " instead of " ++ describe(Token)),
            {MemberOf, ern_lexer:symbol(Token), Rest}
    end;
declaration_name([{typename, _, _} = Token | _]) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected a name instead of " ++ describe(Token),
         "a function's name begins with a lowercase letter");
declaration_name([Token | _]) ->
    {ErrorCode, Message} = instead("expected a name", Token),
    fail(ern_lexer:position(Token), ErrorCode, Message).

%% Report §4.5, §4.6, Appendix A's LetDecl: a `let` declares no member.
%% Report §11.5: a pattern where its name stands, as a block's `let` takes
%% one, has the help that says a top-level `let` binds a name, but in an
%% input at the prompt, Within, whose `let` is a block's (program/2).
let_name([{ident, _, Name} | Rest], _Within) ->
    {Name, Rest};
let_name([{typename, Position, MemberOf}, {'.', _}, {ident, _, Name} | _] = Tokens, _Within)
  when Name =/= compare, Name =/= negate ->
    after_dot(tl(tl(Tokens)), "expected a name after `.`"),
    fail(Position, 'let-member', "a `let` declares no member of " ++ atom_to_list(MemberOf),
         "a type's values are named in its module, as its functions are:"
         " write `let " ++ atom_to_list(Name) ++ "`");
let_name([{typename, Position, MemberOf}, {'.', _} | _] = Tokens, _Within) ->
    {_, Member, _} = declaration_name(Tokens),
    fail(Position, 'let-member', "a `let` declares no member of " ++ atom_to_list(MemberOf),
         "a member is declared with `fn`: write `fn " ++ atom_to_list(MemberOf) ++ "."
         ++ atom_to_list(Member) ++ "(...)`");
let_name([{typename, _, _} = Token | _], _Within) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected a name instead of " ++ describe(Token),
         "a value's name begins with a lowercase letter");
let_name([Token | _], Within) ->
    {ErrorCode, Message} = instead("expected a name", Token),
    Help = case Within =/= input andalso lists:member(ern_lexer:symbol(Token), ['#(', '[', '_']) of
               true -> "a top-level `let` binds one name; a pattern is bound in a block";
               false -> undefined
           end,
    fail(ern_lexer:position(Token), ErrorCode, Message, Help).

params(Tokens) ->
    Rest = expect(Tokens, '('),
    case Rest of
        [{')', _} | Rest1] -> {[], Rest1};
        _ ->
            {Params, Rest1} = separated(Rest, ',', fun param/1),
            {Params, expect_after_params(Rest1)}
    end.

%% Report §11.5, §4.5: the `)` after the parameters, where an `=` gives a
%% parameter a default value, as other languages do, that a mark does not
%% explain (unmarked/2).
expect_after_params([{'=', _} = Token | _]) ->
    expected_instead(items_expected(')'), Token, "a parameter has no default value");
expect_after_params(Tokens) ->
    expect_after_items(Tokens).

param(Tokens) ->
    {Pattern, Rest} = pattern(Tokens),
    no_or_inside([Pattern], param),
    case Rest of
        [{':', _} | Rest1] ->
            {Type, Rest2} = type(Rest1),
            unmarked(Type, Rest2),
            spanned({#param{span = ern_ast:span(Pattern), pattern = Pattern, annotation = Type},
                     Rest2});
        [{'<>', _} = Token | _] ->
            %% report §11.5: refused as params/1 refuses it, with the help
            %% a `<>` has after a pattern
            expected_instead(items_expected(')'), Token, after_pattern_help(Token));
        _ ->
            spanned({#param{span = ern_ast:span(Pattern), pattern = Pattern}, Rest})
    end.

%% Report §4.7, §11.5, Appendix A's Param: a parameter's type is no list of
%% types, so a type variable marked there, `x : a=`, is refused over the
%% variable and its mark in the words of a mark elsewhere outside a foreign
%% function.
unmarked(#t_var{span = Span, name = Name}, [{'=', MarkPosition} | _]) ->
    refuse_mark(mark_span(ern_diagnostic:span(Span), MarkPosition), plain, Name);
unmarked(_, _) ->
    ok.

%% Report §4.7: a mark of the variable Name where none is written, refused
%% over Span in the words of where it stands, which the checker gives a
%% mark Appendix A derives too (ern_ast:mark_refusal/2).
-spec refuse_mark(ern_diagnostic:span(), result | plain | process_only, atom()) -> no_return().
refuse_mark(Span, Where, Name) ->
    {ErrorCode, Message, Help} = ern_ast:mark_refusal(Where, Name),
    fail(Span, ErrorCode, Message, Help).

mark_span({Line, Column, _}, {_, _, End, _}) ->
    {Line, Column, End}.

%% Report §4.7, Appendix A: a type variable marked `=` before the `=` of a
%% body or a binding, `: a= = x`, before a `receiving`, a binding's `<-`
%% or a requirement's `needs`, ends no type the grammar derives, so it is
%% refused over the variable and its mark, in the words of a foreign
%% function's result under `result` and of any other annotation under
%% `plain`. Report §2.4: a `needs` is a requirement's where a member
%% follows it, `needs a.show`, and a `receiving` a function's where a type
%% name, a `#(` or a name follows it, the token after it alone deciding;
%% either is an expression's, a body that names it, where not, `=
%% receiving(x)` among them.
unmarked_before_body({#t_var{span = Span, name = Name},
                      [{'=', MarkPosition}, Next | Rest]} = Parsed, Marks) ->
    IsMark = case {Next, Rest} of
                 {{'=', _}, _} -> true;
                 {{ident, _, receiving}, [{typename, _, _} | _]} -> true;
                 {{ident, _, receiving}, [{'#(', _} | _]} -> true;
                 {{ident, _, receiving}, [{ident, _, _} | _]} -> true;
                 {{'<-', _}, _} -> true;
                 {{ident, _, needs}, [{ident, _, _}, {'.', _} | _]} -> true;
                 _ -> false
             end,
    case IsMark of
        true -> refuse_mark(mark_span(ern_diagnostic:span(Span), MarkPosition), Marks, Name);
        false -> Parsed
    end;
unmarked_before_body(Parsed, _) ->
    Parsed.

%% Report §4.5, Appendix A's Return: a result annotation is written `: T`,
%% as a parameter's is. Marks is `result` in a foreign function and `plain`
%% in any other (type/2).
%%
%% Report §11.5, §5.3: a `->` after the parameters, a declaration's, a
%% foreign one's or a lambda's, is refused with one message whatever
%% follows it, since other languages write a function's result type after
%% `->` and a lambda's body too; the help writes both.
optional_result_type([{'->', Position} | _], _Marks) ->
    fail(Position, 'arrow-result-type',
         "a function's result type follows `:` and its body `=`, not `->`",
         "as in `fn(x) : Int = x + 1`");
optional_result_type([{':', _} | Rest], Marks) ->
    {Type, Rest1} = unmarked_before_body(type(Rest, Marks), Marks),
    case Rest1 of
        [{ident, Position, receiving} | Rest2] ->
            %% Appendix A: a function type's `receiving` is its own, so the
            %% function's mailbox type after one is written around the type
            %% in parentheses, the one spelling (principle 2)
            not is_bare_effectful_function(Type) orelse
                fail(Position, 'second-receiving',
                     "a second `receiving` after a function type's own",
                     "write the function's mailbox type after the type in parentheses,"
                     " `: ((A) -> B receiving M) receiving N`"),
            {Effect, Rest3} = unmarked_before_body(type(Rest2, Marks), Marks),
            {Type, Effect, Rest3};
        _ ->
            {Type, undefined, Rest1}
    end;
optional_result_type(Tokens, _Marks) ->
    {undefined, undefined, Tokens}.

%% Whether the type is a function type with a `receiving` of its own, written
%% without parentheses around it: it ends where its mailbox type does, with
%% no `)` of its own after it (report §11.5).
is_bare_effectful_function(#t_fn{span = {_, _, End}, effect = Effect}) when Effect =/= undefined ->
    {_, _, EffectEnd} = ern_ast:span(Effect),
    EffectEnd =:= End;
is_bare_effectful_function(_) ->
    false.

let_declaration([{'let', Position} | Rest], Doc, Export, Place, Within) ->
    {Name, Rest1} = let_name(Rest, Within),
    {Annotation, Rest2} = case Rest1 of
                              [{':', _} | AfterColon] ->
                                  unmarked_before_body(type(AfterColon), plain);
                              _ -> {undefined, Rest1}
                          end,
    Rest3 = case {Rest2, Annotation} of
                {[{'<-', ArrowPosition} | _], _} -> fail(ArrowPosition, 'bind-outside-block',
                                                         "`<-` is a block form",
                                                         "a top-level `let` uses `=`");
                {[{'=', _} | AfterEquals], _} -> AfterEquals;
                {[Token | _], undefined} ->
                    expected_instead("`=`", Token, assert_help(Name, Token));
                _ -> expect(Rest2, '=')
            end,
    {Body, Rest4} = expr(Rest3, Place),
    spanned({#let_declaration{span = Position, doc = Doc, export = Export, name = Name,
                              annotation = Annotation, body = Body},
             Rest4}).

foreign_declaration([{foreign, Position}, {type, _} | Rest], Doc, Export) ->
    {Name, Rest1} = expect_typename(Rest),
    NameSpan = ern_diagnostic:span(span_through(ern_lexer:position(hd(Rest)), Rest, Rest1)),
    {Parameters, Rest2} = case Rest1 of
                              [{'(', _} | AfterParen] ->
                                  {Written, AfterParameters} =
                                      separated(AfterParen, ',', fun foreign_type_parameter/1),
                                  {Written, expect_after_items(AfterParameters)};
                              _ -> {[], Rest1}
                          end,
    spanned({#foreign_type_declaration{span = Position, doc = Doc, export = Export, name = Name,
                                       params = [Parameter || {Parameter, _, _} <- Parameters],
                                       param_spans = [Span || {_, Span, _} <- Parameters],
                                       equality = [Equality || {_, _, Equality} <- Parameters],
                                       name_span = NameSpan},
             Rest2});
foreign_declaration([{foreign, Position}, {fn, _} | Rest], Doc, Export) ->
    {MemberOf, Name, Rest1} = declaration_name(Rest),
    NameSpan = ern_diagnostic:span(span_through(ern_lexer:position(hd(Rest)), Rest, Rest1)),
    Rest2 = expect(Rest1, '('),
    {Params, Rest3} = case Rest2 of
                          [{')', _} | _] -> {[], Rest2};
                          _ -> separated(Rest2, ',', fun foreign_param/1)
                      end,
    Rest4 = expect_after_params(Rest3),
    {ResultType, Effect, Rest5} = case optional_result_type(Rest4, result) of
                                      {undefined, _, _} ->
                                          fail(ern_lexer:position(hd(Rest4)),
                                               'foreign-without-result',
                                               "a foreign function declares its result type");
                                      Annotated -> Annotated
                                  end,
    Rest6 = expect(Rest5, '='),
    case Rest6 of
        [{string, ImplementationPosition, Implementation} | Rest7] ->
            spanned({#foreign_fn_declaration{span = Position, doc = Doc, export = Export,
                                             member_of = MemberOf, name = Name, params = Params,
                                             result_type = ResultType, effect = Effect,
                                             implementation = Implementation,
                                             implementation_span =
                                                 ern_diagnostic:span(ImplementationPosition),
                                             name_span = NameSpan},
                     Rest7});
        [Token | _] ->
            fail(ern_lexer:position(Token), 'unexpected-token',
                 "expected the implementation name as a string instead of " ++ describe(Token))
    end;
foreign_declaration([{foreign, _} | Rest], _Doc, _Export) ->
    [Token | _] = no_doc_after(Rest),
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected `type` or `fn` after `foreign` instead of " ++ describe(Token)).

%% Report §4.7, Appendix A: ForeignVar = typevar [ "=" ].
foreign_type_parameter(Tokens) ->
    {Name, Position, Rest} = expect_ident_position(Tokens),
    Span = ern_diagnostic:span(Position),
    case Rest of
        [{'=', _} | Rest1] -> {{Name, Span, true}, Rest1};
        _ -> {{Name, Span, false}, Rest}
    end.

foreign_param(Tokens) ->
    {Name, Position, Rest} = expect_ident_position(Tokens),
    {Variable, _} = spanned({#p_var{span = Position, name = Name}, Rest}),
    {Type, Rest1} = listed_type(expect(Rest, ':'), foreign),
    spanned({#param{span = Position, pattern = Variable, annotation = Type}, Rest1}).

%%
%% Types
%%

%% A type outside a foreign declaration, where a mark Appendix A derives,
%% one in a list of types, stands for the checker to refuse (report §4.7).
type(Tokens) ->
    type(Tokens, plain).

%% Marks: `foreign` within a foreign function's parameter, where a type
%% variable in a list of types may carry the equality mark (report §4.7),
%% `result` within a foreign function's result type and its mailbox type,
%% and `plain` elsewhere; it chooses the words that refuse a mark in
%% parentheses.
type([{'(', Position} | Rest], Marks) ->
    {Types, Rest1} = case Rest of
                         [{')', _} | _] -> {[], Rest};
                         _ -> separated(Rest, ',', listed(Marks))
                     end,
    parenthesized(Position, Types, expect_after_items(Rest1), Marks);
type([{'#(', Position} | Rest], Marks) ->
    {Elements, Rest1} = components(Position, separated(Rest, ',', listed(Marks))),
    spanned({#t_tuple{span = Position, elements = Elements}, expect_after_items(Rest1)});
type([{typename, Position, _} | _] = Tokens, Marks) ->
    case qualified(Tokens) of
        {{con, Namespace, Name}, [{'(', _} | Rest]} ->
            {Args, Rest1} = separated(Rest, ',', listed(Marks)),
            spanned({namespaced(#t_named{span = Position, name = Name, args = Args}, Namespace),
                     expect_after_items(Rest1)});
        {{con, Namespace, Name}, Rest} ->
            spanned({namespaced(#t_named{span = Position, name = Name}, Namespace), Rest});
        {{value, _, _}, Rest} ->
            %% report §11.5: over the whole name, with how an argument is
            %% written, which is true whether the name was meant as a type's
            %% argument, `List.a`, or is a value's, `Io.println`
            fail(span_through(Position, Tokens, Rest), 'unexpected-token',
                 "expected a type name; a qualified type ends in an uppercase name",
                 "a type's arguments are written in parentheses, as `List(a)`, and a lowercase"
                 " name after `.` names a value");
        {{member, _, _}, Rest} ->
            %% report §4.5: a member's name, `Int.+`, names no type
            fail(span_through(Position, Tokens, Rest), 'unexpected-token',
                 "expected a type name; a qualified type ends in an uppercase name")
    end;
type([{ident, Position, Name}, {'+', MarkPosition} | _], _Marks) ->
    %% report §4.7, §3.9: the process-only mark is inferred, and never
    %% written in any annotation
    refuse_mark(mark_span(ern_diagnostic:span(Position), MarkPosition), process_only, Name);
type([{ident, Position, Name} | Rest], _Marks) ->
    spanned({#t_var{span = Position, name = Name}, Rest});
type([{fn, Position} | _], _Marks) ->
    %% report §3.4, §2.4, §11.5: a function type is written without `fn`, a
    %% reserved word as any other is where a type stands, and the help names
    %% the form, a fixed example rather than the types written
    wanted(typename, Position, 'reserved-word',
           "expected a type instead of the reserved word `fn`",
           "a function type is written without `fn`, as `(Int) -> Int`");
type([Token | _], _Marks) ->
    {ErrorCode, Message} = instead("expected a type", Token),
    wanted(typename, ern_lexer:position(Token), ErrorCode, Message).

%% What reads one type of a list of types under Marks.
listed(Marks) ->
    fun(Tokens) -> listed_type(Tokens, Marks) end.

%% Report §3, Appendix A's ListedType: in a list of types, a type variable
%% followed by `=` is marked with equality (§4.7).
listed_type([{ident, Position, Name}, {'=', _} | Rest], _Marks) ->
    spanned({#t_var{span = Position, name = Name, equality = true}, Rest});
listed_type(Tokens, Marks) ->
    type(Tokens, Marks).

%% Appendix A's FnType and ParenType: the types in parentheses are a
%% function type's parameters where `->` follows them, else the one type
%% they hold.
parenthesized(Position, Params, [{'->', _} | Rest], Marks) ->
    {ResultType, Rest1} = type(Rest, Marks),
    case Rest1 of
        [{ident, ReceivingPosition, receiving} | Rest2] ->
            not is_bare_effectful_function(ResultType) orelse
                fail(ReceivingPosition, 'second-receiving',
                     "a second `receiving` after a function type's own",
                     "write the function's mailbox type after its result in parentheses,"
                     " `(A) -> ((B) -> C receiving M) receiving N`"),
            {Effect, Rest3} = type(Rest2, Marks),
            spanned({#t_fn{span = Position, params = Params, result_type = ResultType,
                           effect = Effect}, Rest3});
        _ ->
            spanned({#t_fn{span = Position, params = Params, result_type = ResultType}, Rest1})
    end;
parenthesized(_, [#t_var{span = Span, name = Name, equality = true}], _, foreign) ->
    %% report §3, §4.7: the mark stands in a list of types of a foreign
    %% function's parameters, and the help names them
    Text = atom_to_list(Name),
    fail(Span, 'misplaced-equality-mark', "a type in parentheses takes no equality mark",
         "the mark stands in a list of types, as `List(" ++ Text ++ "=)` or `(" ++ Text
         ++ "=) -> Bool`");
parenthesized(Position, [#t_var{name = Name, equality = true}], [Next | _], Marks) ->
    %% report §3, §4.7, Appendix A's ParenType: parentheses hold a type, and
    %% no type is a marked variable, so the mark is refused over the
    %% parentheses in the words of where it stands, a foreign function's
    %% result or any other annotation
    {Line, Column, _} = ern_diagnostic:span(Position),
    {_, _, _, End} = ern_lexer:position(Next),
    refuse_mark({Line, Column, End}, Marks, Name);
parenthesized(Position, [Type], Rest, _Marks) ->
    %% report §11.5: a type in parentheses spans its parentheses, as a
    %% parenthesized expression does, so a diagnostic underlines it whole;
    %% parentheses make no node
    spanned({setelement(2, Type, Position), Rest});
parenthesized(Position, [], Rest, _Marks) ->
    %% report §11.2: at the input's end a further line may hold the `->`
    Diagnostic = diagnostic(Position, 'unexpected-token',
                            "expected a type inside the parentheses, or `->` after them",
                            "the type with one value is Unit, and its value is written `Unit`"),
    throw({parse_error, Diagnostic#diagnostic{incomplete = is_at_end(Rest)}});
parenthesized(_, _, [Token | _], _Marks) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected `->` after a parameter list instead of " ++ describe(Token),
         "a tuple type is written with `#(`, as `#(Int, Int)`").

%% {typename "."} followed by a final segment. Returns {con, Namespace, Name}
%% for an uppercase final, {value, Namespace, Name} for an ident final, and
%% {member, Namespace, Operator} for an operator a type declares, which
%% each caller refuses in its own terms (report §4.5).
qualified([{typename, _, First} | Rest]) ->
    qualified(Rest, [], First).

qualified([{'.', _}, {typename, _, Next} | Rest], Namespace, Current) ->
    qualified(Rest, Namespace ++ [Current], Next);
qualified([{'.', _} | [{ident, _, Name} | Rest] = Tokens], Namespace, Current) ->
    after_dot(Tokens, "expected a name after `.`"),
    {{value, Namespace ++ [Current], Name}, Rest};
qualified([{'.', _} | [Token | Rest] = Tokens], Namespace, Current) ->
    %% report §11.5: the token after the `.` may show that it ended a
    %% statement
    after_dot(Tokens, "expected a name after `.`"),
    case is_userop(Token) of
        true ->
            {{member, Namespace ++ [Current], ern_lexer:symbol(Token)}, Rest};
        false ->
            {ErrorCode, Message} = instead("expected a name after `.`", Token),
            fail(ern_lexer:position(Token), ErrorCode, Message)
    end;
qualified(Rest, Namespace, Current) ->
    {{con, Namespace, Current}, Rest}.

%% Report §4.2: a node of a qualified name with its namespace as the source
%% writes it, which is its namespace too until ern_resolve resolves it.
namespaced(#e_var{} = Var, Namespace) ->
    Var#e_var{namespace = Namespace, written = Namespace};
namespaced(#e_constructor{} = Constructor, Namespace) ->
    Constructor#e_constructor{namespace = Namespace, written = Namespace};
namespaced(#p_constructor{} = Pattern, Namespace) ->
    Pattern#p_constructor{namespace = Namespace, written = Namespace};
namespaced(#t_named{} = Type, Namespace) ->
    Type#t_named{namespace = Namespace, written = Namespace}.

%% Report §2.6, Appendix A's userop: whether a token is an operator a type
%% may declare as its member.
is_userop({Operator, _}) -> lists:member(Operator, ?USEROPS);
is_userop(_) -> false.

%% Report §2.6, §4.5, §4.9: the names a member may have, as a message names
%% them: in a declaration the operators a type may declare, `compare` and
%% `negate`, and in a requirement `show` too.
members_text(Where) ->
    Operators = lists:append(lists:join(", ", ["`" ++ atom_to_list(Operator) ++ "`"
                                               || Operator <- ?USEROPS])),
    case Where of
        declaration -> Operators ++ ", `compare` or `negate`";
        requirement -> Operators ++ ", `compare`, `negate` or `show`"
    end.

%% Report §4.5, §11.5: a member written by its name where an expression
%% reaches it by its operator alone, with the operator to write; Written
%% quotes what the source wrote.
-spec member_written(ern_diagnostic:span(), string(), atom()) -> no_return().
member_written(Span, Written, Operator) ->
    Text = atom_to_list(Operator),
    fail(Span, 'named-member',
         Written ++ " names a member, which an expression reaches through `" ++ Text ++ "`",
         "write `x " ++ Text ++ " y`, or where a function is wanted a lambda, `fn(x, y) = x "
         ++ Text ++ " y`").

%%
%% Expressions
%%

expr(Tokens) ->
    expr(Tokens, other).

%% Report §11.5: an expression that stands where Place says, `clause_body`
%% as a clause's body, `declaration` as a top-level declaration's body, or
%% `other`, for the help of an operand directly after it. An `if`'s `else`
%% branch and a lambda's body end the expression they are part of, and
%% stand where it does. Report §11.2: `example` is a declaration's body in
%% a doc example, where an operand after it begins the example's body.
expr(Tokens, Place) ->
    {Expr, Rest} = case Tokens of
                       [{fn, Position} | AfterKeyword] -> lambda(AfterKeyword, Position, Place);
                       [{'if', Position} | AfterKeyword] -> if_expr(AfterKeyword, Position, Place);
                       _ -> binexpr(Tokens, 0)
                   end,
    refuse_juxtaposition({Place, Expr}, Rest),
    {Expr, Rest}.

%% `f x` where `f(x)` was meant: an operand directly after an expression,
%% with the help it has there (report §11.5).
refuse_juxtaposition({example, _}, _Tokens) ->
    ok;
refuse_juxtaposition(After, [Token | _] = Tokens) ->
    case is_operand(Token) of
        true -> refuse_operand(After, Tokens);
        false -> ok
    end.

%% The first of Tokens, an operand, refused after the expression After
%% holds, with the help it has there.
-spec refuse_operand({atom(), tuple()}, [tuple()]) -> no_return().
refuse_operand(After, [Token | _] = Tokens) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         describe(Token) ++ " cannot follow an expression",
         after_expression_help(After, Tokens)).

%% Report §2.4: whether Token is `export`, `type`, `abstract` or
%% `foreign`, the reserved words a top-level declaration begins with beside
%% `fn` and `let`; the shell asks it of an input's first token (§11.2).
-spec is_declaration_word(ern_lexer:token()) -> boolean().
is_declaration_word(Token) -> lists:member(ern_lexer:symbol(Token), ?DECLARATION_WORDS).

%% A name, a type name or a literal.
is_operand(Token) ->
    lists:member(ern_lexer:symbol(Token),
                 [ident, typename, int, float, char, string, interpolation, bool]).

lambda(Tokens, Position, Place) ->
    {Params, Rest1} = params(Tokens),
    {ResultType, Effect, Rest2} = optional_result_type(Rest1, plain),
    case Rest2 of
        [{ident, NeedsPosition, needs} | _] ->
            %% report §4.9: a requirement is a `fn` declaration's
            fail(NeedsPosition, 'lambda-requirement', "a lambda declares no requirement",
                 "declare a `fn` with the requirement and pass it");
        _ -> ok
    end,
    {Body, Rest3} = expr(expect(Rest2, '='), Place),
    spanned({#e_lambda{span = Position, params = Params, result_type = ResultType, effect = Effect,
                       body = Body}, Rest3}).

if_expr(Tokens, Position, Place) ->
    {Condition, Rest1} = expr(Tokens),
    {Then, Rest2} = expr(expect_after_expression(Rest1, then, {then, Condition})),
    case Rest2 of
        [{'else', _} | Rest3] ->
            {Else, Rest4} = expr(Rest3, Place),
            spanned({#e_if{span = Position, condition = Condition, then_branch = Then,
                           else_branch = Else}, Rest4});
        [{'=', _} | _] ->
            %% report §11.5: an `=` after the branch, an expression, is
            %% refused where it stands, in the `else`'s place
            instead_after_expression("`else`", Rest2, {other, Then});
        [Next | _] ->
            %% report §11.5: at the `if`, which the next line need not show;
            %% report §11.2: where the input ended there, a further line may
            %% hold the `else`, and the shell takes it
            Diagnostic = diagnostic(Position, 'missing-else', "`if` needs an `else`",
                                    "every `if` is an expression; give the"
                                    " other branch a value"),
            throw({parse_error, Diagnostic#diagnostic{incomplete = is_at_end([Next])}})
    end.

match_expr(Tokens, Position) ->
    {Scrutinee, Rest1} = expr(Tokens),
    Rest2 = expect_after_expression(Rest1, '{', {other, Scrutinee}),
    {Clauses, Rest3} = separated(Rest2, '|', fun clause/1),
    #clause{body = Body} = lists:last(Clauses),
    spanned({#e_match{span = Position, scrutinee = Scrutinee, clauses = Clauses},
             expect_after_expression(Rest3, '}', {clause_body, Body})}).

receive_expr(Tokens, Position) ->
    Rest = expect(Tokens, '{'),
    {Clauses, After, Rest1} = receive_clauses(Rest, []),
    Body = case After of
               #after_clause{body = AfterBody} -> AfterBody;
               undefined -> (lists:last(Clauses))#clause.body
           end,
    spanned({#e_receive{span = Position, clauses = Clauses, 'after' = After},
             expect_after_expression(Rest1, '}', {clause_body, Body})}).

%% Report §6.3, Appendix A: a `receive` has a pattern clause, and its
%% `after` clause comes last, so one followed by a clause is refused for
%% its place; a `receive` of an `after` clause alone is refused naming the
%% wait for a time, `Clock.sleep`, over the `after`'s time as a help
%% writes it (§11.5). Report §11.5: one a pattern clause follows has the
%% help that moves it after them, and one a second `after` clause follows,
%% which no place takes, has none; an `=` where the clause's `->` stands
%% has none either.
receive_clauses([{'after', Position} | Rest], Acc) ->
    {Timeout, Rest1} = expr(Rest),
    {Body, Rest2} = expr(expect_after_expression(Rest1, '->', {clause_arrow, Timeout}),
                         clause_body),
    case {Rest2, Acc} of
        {[{'|', _}, {'after', _} | _], _} ->
            fail(Position, 'misplaced-after', "the `after` clause of a `receive` comes last");
        {[{'|', _} | _], _} ->
            fail(Position, 'misplaced-after', "the `after` clause of a `receive` comes last",
                 "move it after the pattern clauses");
        {[{'}', _} | _], []} ->
            fail(Position, 'after-only-receive', "a `receive` takes a message",
                 "to wait a time, write `Clock.sleep(" ++ ern_ast:help_text(Timeout) ++ ")`");
        _ ->
            {After, _} = spanned({#after_clause{span = Position, timeout = Timeout,
                                                body = Body}, Rest2}),
            {lists:reverse(Acc), After, Rest2}
    end;
receive_clauses(Tokens, Acc) ->
    {Clause, Rest} = clause(Tokens),
    case Rest of
        [{'|', _} | Rest1] -> receive_clauses(Rest1, [Clause | Acc]);
        _ -> {lists:reverse([Clause | Acc]), undefined, Rest}
    end.

%% Report §5.9: a clause lists one or more patterns separated by `or`.
clause(Tokens) ->
    {Alternatives, Rest} = separated(Tokens, 'or', fun pattern/1),
    no_or_inside(Alternatives, clause),
    {Pattern, _} = case Alternatives of
                       [Single] -> {Single, Rest};
                       [First | _] -> spanned({#p_or{span = ern_ast:span(First),
                                                     alternatives = Alternatives}, Rest})
                   end,
    {Guard, Rest1} = case Rest of
                         [{'when', _} | AfterWhen] -> expr(AfterWhen);
                         _ -> {undefined, Rest}
                     end,
    %% report §11.5: an `=` where the clause's `->` stands has no help; a
    %% guard is an expression, after which an `after` has the help of its
    %% place, and a pattern is none
    Rest2 = case Guard of
                undefined -> expect_after_pattern(Rest1, '->');
                _ -> expect_after_expression(Rest1, '->', {clause_arrow, Guard})
            end,
    {Body, Rest3} = expr(Rest2, clause_body),
    spanned({#clause{span = ern_ast:span(Pattern), pattern = Pattern, guard = Guard, body = Body},
             Rest3}).

%% Precedence climbing. Higher binds tighter; report §2.6 numbers the levels
%% the other way round.
binexpr(Tokens, Min) ->
    {Left, Rest} = unary(Tokens),
    binexpr_loop(Left, Rest, Min).

binexpr_loop(_, [{'+', _}, {'+', {Line, Column, _, {Line, Column}} = Position} | _], _) ->
    %% report §11.5: no expression begins with `+`, so a `+` written against
    %% the operator `+` is `++`, which Ernest writes `<>`
    wanted(expression, Position, 'unexpected-token', "expected an expression instead of `+`",
           "write `<>` to concatenate");
binexpr_loop(_, [{'/', _}, {'=', {Line, Column, _, {Line, Column}} = Position} | Rest], _) ->
    %% report §11.5, §4.8: no expression begins with `=`, so one written
    %% against the operator `/` is Erlang's `/=`, which Ernest writes
    %% `!=`; where a `<` stands against it too, `=<` was meant first
    wanted(expression, Position, 'unexpected-token', "expected an expression instead of `=`",
           case is_less_than_after(Rest) of
               true -> less_or_equal_help();
               false -> "inequality is written `!=`"
           end);
binexpr_loop(Left, [{Operator, Position} | Rest] = Tokens, Min) ->
    case precedence(Operator) of
        {Precedence, Associativity} when Precedence >= Min ->
            NextMin = case Associativity of left -> Precedence + 1; right -> Precedence end,
            {Right, Rest1} = binexpr(Rest, NextMin),
            Combined = combine(Operator, from_left_operand(Left, Position), Left, Right),
            {Node, _} = spanned({Combined, Rest1}),
            binexpr_loop(Node, Rest1, Min);
        _ ->
            {Left, Tokens}
    end;
binexpr_loop(Left, Tokens, _Min) ->
    {Left, Tokens}.

%% Report §11.2's **Inputs**: whether Token can continue an expression
%% that begins with a name: a call's `(`, a selection's `.` or a binary
%% operator (calls/2, binexpr_loop/3).
-spec continues_name(ern_lexer:token()) -> boolean().
continues_name(Token) ->
    Symbol = ern_lexer:symbol(Token),
    Symbol =:= '(' orelse Symbol =:= '.' orelse precedence(Symbol) =/= none.

precedence('*') -> {7, left};
precedence('/') -> {7, left};
precedence('%') -> {7, left};
precedence('+') -> {6, left};
precedence('-') -> {6, left};
precedence('<>') -> {6, left};
precedence('::') -> {5, right};
precedence('==') -> {4, left};
precedence('!=') -> {4, left};
precedence('<') -> {4, left};
precedence('<=') -> {4, left};
precedence('>') -> {4, left};
precedence('>=') -> {4, left};
precedence('&&') -> {3, left};
precedence('||') -> {2, left};
precedence('|>') -> {1, left};
precedence(_) -> none.

%% `x |> f(a)` is `f(x, a)`; `x |> f` is `f(x)`; either call is marked as
%% a pipe's, since `x` is evaluated before the callee (report §5.1). A pipe
%% on the right, which stands there in parentheses alone, is no call, and
%% its value is applied: `x |> (a |> f)` is `f(a)(x)` (report §5.7).
combine('|>', Position, Piped, #e_call{pipe = false, callee = Callee, args = Args}) ->
    #e_call{span = Position, callee = Callee, args = [Piped | Args], pipe = true};
combine('|>', Position, Piped, Callee) ->
    #e_call{span = Position, callee = Callee, args = [Piped], pipe = true};
combine(Operator, Position, Left, Right) ->
    #e_binop{span = Position, operator = Operator, left = Left, right = Right}.

%% An operator expression spans from its left operand (report §11.5).
from_left_operand(Left, {_, _, End, PreviousEnd}) ->
    {Line, Column, _} = ern_diagnostic:span(ern_ast:span(Left)),
    {Line, Column, End, PreviousEnd}.

unary([{'-', Position} | Rest]) ->
    {Expr, Rest1} = postfix(Rest),
    spanned({#e_negation{span = Position, expr = Expr}, Rest1});
unary([{'!', Position} | Rest]) ->
    %% report §4.8: prefix negation on Bool
    {Expr, Rest1} = postfix(Rest),
    spanned({#e_not{span = Position, expr = Expr}, Rest1});
unary(Tokens) ->
    postfix(Tokens).

postfix(Tokens) ->
    {Primary, Rest} = primary(Tokens),
    calls(Primary, Rest).

calls(Callee, [{'(', _} | Rest]) ->
    {Args, Rest1} = case Rest of
                        [{')', _} | _] -> {[], Rest};
                        _ -> arguments(Callee, Rest, 0)
                    end,
    %% report §11.5, §5.2: an `=` after an argument names one
    Closed = inside(Callee, max(0, length(Args) - 1),
                    fun() -> expect_after_items(Rest1, ')', {argument, last(Args)}) end),
    {Call, Rest2} = spanned({#e_call{span = ern_ast:span(Callee), callee = Callee, args = Args},
                             Closed}),
    calls(Call, Rest2);
calls(Expr, [{'.', _} | [{ident, FieldPosition, Field} | Rest] = Tokens]) ->
    after_dot(Tokens, "expected a field's name"),
    %% report §3.5: a field selected from the value before it
    Unspanned = #e_selection{span = ern_ast:span(Expr), expr = Expr, field = Field,
                             field_span = ern_diagnostic:span(FieldPosition)},
    {Selection, Rest1} = spanned({Unspanned, Rest}),
    calls(Selection, Rest1);
calls(_Expr, [{'.', _}, {typename, Position, _} = Token | _]) ->
    %% report §11.5: a type name after the `.` names no field, so the `.`
    %% ended a statement, as Erlang ends a form
    fail(Position, 'unexpected-token', "expected a field's name instead of " ++ describe(Token),
         closing_dot_help());
calls(Expr, [{'.', _} | [Token | _] = After] = Tokens) ->
    %% report §11.5: the token after the `.` may show that it ended a
    %% statement, as Erlang ends a form; report §4.5, Appendix A: a member
    %% stands in no expression, a type variable's `a.+` among them; report
    %% §2.4: a reserved word where a field's name stands names nothing
    after_dot(After, "expected a field's name"),
    case {is_userop(Token), reserved_word(Token)} of
        {true, _} -> member_after(Expr, Token);
        {false, {ok, _}} ->
            {ErrorCode, Message} = instead("expected a field's name", Token),
            fail(ern_lexer:position(Token), ErrorCode, Message);
        {false, none} ->
            no_component_after(Token),
            {Expr, Tokens}
    end;
calls(Expr, Tokens) ->
    {Expr, Tokens}.

%% Report §11.5, §3.2: a number after a `.` that follows an expression
%% takes a tuple's component as another language does, and is refused at
%% the number in the words a type name's has (qualified/3); an integer has
%% the help that a pattern takes the component, and a float, which the
%% lexer makes of `p.1.0`, none.
no_component_after({int, Position, _} = Token) ->
    {ErrorCode, Message} = instead("expected a name after `.`", Token),
    fail(Position, ErrorCode, Message,
         "a tuple's component is taken by a pattern, `let #(first, _) = p`");
no_component_after({float, Position, _} = Token) ->
    {ErrorCode, Message} = instead("expected a name after `.`", Token),
    fail(Position, ErrorCode, Message);
no_component_after(_) ->
    ok.

%% Report §11.5's row for the token after a `.`: whether Tokens, the
%% tokens after it, show that a statement was ended with the `.`, wherever
%% the `.` stands. The row's type name, which an expression's `.` alone
%% refuses, is calls/2's.
is_after_closing_dot([{Symbol, _} | _]) when Symbol =:= '}'; Symbol =:= eof; Symbol =:= fn;
                                            Symbol =:= 'let' ->
    true;
is_after_closing_dot([{ident, _, use}, {typename, _, _} | _]) ->
    true;
is_after_closing_dot(Tokens) ->
    is_declaration_head(Tokens).

%% Report §11.5: the first of Tokens, the token after a `.`, refused where
%% it shows that a statement was ended with the `.`, Expected saying what
%% stands after the `.` there, with the help for a statement ended so.
after_dot([Token | _] = Tokens, Expected) ->
    case is_after_closing_dot(Tokens) of
        true ->
            {ErrorCode, Message} = instead(Expected, Token),
            fail(ern_lexer:position(Token), ErrorCode, Message, closing_dot_help());
        false ->
            ok
    end.

%% Parse, a site's own refusal of the end of the input after a `.`, with
%% the help for a statement ended with the `.`, so that the refusal keeps
%% what the parser wanted there (report §11.2); any other of Tokens, the
%% tokens after the `.`, is refused by after_dot/2.
dot_ended([{eof, _}], _Expected, Parse) ->
    helped(closing_dot_help(), Parse);
dot_ended(Tokens, Expected, Parse) ->
    after_dot(Tokens, Expected),
    Parse().

closing_dot_help() ->
    "nothing ends with `.`, and statements are separated by `;`".

%% The last of a list, or none of an empty one.
last([]) -> none;
last(Items) -> lists:last(Items).

%% Report §4.5, §11.5: an operator after `.` in an expression, over the
%% expression and the operator, named as written where the expression is
%% a name, `a.+`, and by the operator after `.` where it is not, `f(x).+`.
-spec member_after(tuple(), ern_lexer:token()) -> no_return().
member_after(Expr, {Operator, OperatorPosition}) ->
    {Line, Column, _} = ern_diagnostic:span(ern_ast:span(Expr)),
    {_, _, End, _} = OperatorPosition,
    Text = atom_to_list(Operator),
    Written = case Expr of
                  #e_var{namespace = [], name = Name} ->
                      "`" ++ atom_to_list(Name) ++ "." ++ Text ++ "`";
                  _ ->
                      "`" ++ Text ++ "` after `.`"
              end,
    member_written({Line, Column, End}, Written, Operator).

%% A call's arguments, each parsed as the argument it is, so that an input
%% that stops inside one says which.
arguments(Callee, Tokens, Index) ->
    {Argument, Rest} = inside(Callee, Index, fun() -> expr(Tokens) end),
    case Rest of
        [{',', _} | Rest1] ->
            {Arguments, Rest2} = arguments(Callee, Rest1, Index + 1),
            {[Argument | Arguments], Rest2};
        _ ->
            {[Argument], Rest}
    end.

%% Report §11.2: the call an unfinished input stops inside, its callee and
%% the argument at the cursor, for `Shift-Tab`; a callee that is not a name
%% names nothing.
inside(#e_var{namespace = Namespace, name = Name}, Index, Parse) ->
    within(Namespace, Name, Index, Parse);
inside(_, _, Parse) ->
    Parse().

%% What Parse reads, an error in it marked as stopping within Name's
%% Argument. The innermost call or constructor is the first to catch the
%% error, so it is the one that names itself.
within(Namespace, Name, Argument, Parse) ->
    try Parse()
    catch throw:{parse_error, #diagnostic{within = undefined} = Diagnostic} ->
        Enclosing = #enclosing{namespace = Namespace, name = Name, argument = Argument},
        throw({parse_error, Diagnostic#diagnostic{within = Enclosing}})
    end.

primary([{Kind, Position, Value} | Rest]) when Kind =:= int; Kind =:= float; Kind =:= char;
                                               Kind =:= string; Kind =:= bool ->
    spanned({#e_literal{span = Position, kind = Kind, value = Value}, Rest});
primary([{interpolation, Position, Parts} | Rest]) ->
    spanned({#e_interpolation{span = Position, parts = [interpolated(Part) || Part <- Parts]},
             Rest});
primary([{ident, Position, Name} | Rest]) ->
    spanned({#e_var{span = Position, name = Name}, Rest});
primary([{typename, Position, _} | _] = Tokens) ->
    case qualified(Tokens) of
        {{value, Namespace, Name}, Rest} ->
            spanned({namespaced(#e_var{span = Position, name = Name}, Namespace), Rest});
        {{con, Namespace, Name}, Rest} ->
            constructor_expr(Position, Namespace, Name, Rest);
        {{member, Namespace, Operator}, Rest} ->
            %% report §4.5, Appendix A's QName: a member's name, `Int.+`,
            %% stands in a declaration alone
            member_written(ern_diagnostic:span(span_through(Position, Tokens, Rest)),
                           "`" ++ ern_namespace:text(Namespace) ++ "." ++ atom_to_list(Operator)
                           ++ "`", Operator)
    end;
primary([{Open, _} | _] = Tokens) when Open =:= '#('; Open =:= '['; Open =:= '<<' ->
    bracketed(Tokens, expression);
primary([{'{', Position} | Rest]) ->
    block(Rest, Position);
primary([{match, Position} | Rest]) ->
    %% report §5.9: it ends at its own `}`, as a block does
    match_expr(Rest, Position);
primary([{'receive', Position} | Rest]) ->
    receive_expr(Rest, Position);
primary([{'(', _}, {')', Position} | _]) ->
    %% report §3.1, §11.5: `()` is no value, and the help says how Unit's
    %% one value is written
    wanted(expression, Position, 'unexpected-token', "expected an expression instead of `)`",
           "Unit's one value is written `Unit`");
primary([{'(', {Line, Column, _, _}} | Rest]) ->
    %% report §11.5: a parenthesized expression spans its parentheses, so a
    %% diagnostic underlines it whole; parentheses make no node
    {Expr, Rest1} = expr(Rest),
    Rest2 = close_parenthesized(Rest1, {expression, Expr}),
    {_, _, _, End} = ern_lexer:position(hd(Rest2)),
    {setelement(2, Expr, {Line, Column, End}), Rest2};
primary([{'_', Position} | _]) ->
    fail(Position, 'wildcard-expression', "`_` is a pattern, not an expression");
primary([{Keyword, Position} | _]) when Keyword =:= 'if'; Keyword =:= fn ->
    fail(Position, 'reserved-word-operand',
         "`" ++ atom_to_list(Keyword) ++ "` is not an operand", "parenthesize it");
primary([Token | _]) ->
    %% report §11.5, §2.2: a `%` where an expression stands begins
    %% another language's comment
    Help = case Token of
               {'%', _} -> comment_help();
               _ -> undefined
           end,
    wanted(expression, ern_lexer:position(Token), 'unexpected-token',
           "expected an expression instead of " ++ describe(Token), Help).

%% Report §2.5: an interpolation's text, and each hole the name or the
%% field it holds, read from its tokens as it is read outside a string, so
%% that its nodes and their spans are those the name would have there.
%% Report §2.4, §11.5: a reserved word the lexer passed where a name
%% stands is refused at the word, as it is where a name is expected.
interpolated({hole, _, Tokens}) ->
    case [Token || Token <- Tokens, reserved_word(Token) =/= none] of
        [Reserved | _] ->
            {ErrorCode, Message} = instead("expected a name", Reserved),
            fail(ern_lexer:position(Reserved), ErrorCode, Message);
        [] ->
            ok
    end,
    {_, _, {Line, Column} = End, _} = ern_lexer:position(lists:last(Tokens)),
    {Expr, [{eof, _}]} = postfix(Tokens ++ [{eof, {Line, Column, End, End}}]),
    Expr;
interpolated(Text) ->
    Text.

%% Report §3.2, §5.11, Appendix A: a tuple, a list or a bitstring, of
%% expressions or of patterns alike, as Kind says, and the closing bracket
%% read after an expression or a pattern (report §11.5).
bracketed([{'#(', Position} | Rest], Kind) ->
    {Elements, Rest1} = components(Position, separated(Rest, ',', element_parser(Kind))),
    spanned({bracketed_node(Kind, tuple, Position, Elements),
             closed(Kind, Rest1, ')', lists:last(Elements))});
bracketed([{'[', Position} | Rest], Kind) ->
    {Elements, Rest1} = case Rest of
                            [{']', _} | _] -> {[], Rest};
                            _ -> list_elements(Rest, Kind, [])
                        end,
    no_comprehension(Kind, Rest1, last(Elements)),
    spanned({bracketed_node(Kind, list, Position, Elements),
             closed(Kind, Rest1, ']', last(Elements))});
bracketed([{'<<', Position} | Rest], Kind) ->
    {Segments, Rest1} = bit_segments(Rest, Kind),
    spanned({bracketed_node(Kind, bitstring, Position, Segments), Rest1}).

%% Report §11.5, Appendix E.2: a `<-` after an element whose last operator
%% is `||` writes another language's comprehension, which Ernest has not.
no_comprehension(expression, [{'<-', _} = Arrow | _], #e_binop{operator = '||'}) ->
    fail(ern_lexer:position(Arrow), 'unexpected-token',
         "expected " ++ items_expected(']') ++ " instead of " ++ describe(Arrow),
         "there are no comprehensions: `List.map` and `List.filter` make the list");
no_comprehension(_Kind, _Tokens, _Last) ->
    ok.

element_parser(expression) -> fun expr/1;
element_parser(pattern) -> fun nested_pattern/1.

bracketed_node(expression, tuple, Position, Elements) ->
    #e_tuple{span = Position, elements = Elements};
bracketed_node(expression, list, Position, Elements) ->
    #e_list{span = Position, elements = Elements};
bracketed_node(expression, bitstring, Position, Segments) ->
    #e_bitstring{span = Position, segments = Segments};
bracketed_node(pattern, tuple, Position, Elements) ->
    #p_tuple{span = Position, elements = Elements};
bracketed_node(pattern, list, Position, Elements) ->
    #p_list{span = Position, elements = Elements};
bracketed_node(pattern, bitstring, Position, Segments) ->
    #p_bitstring{span = Position, segments = Segments}.

%% The bracket Close after the last of a bracket's items, Last, an
%% expression with the help a token has after it, or a pattern.
closed(expression, Tokens, Close, Last) -> expect_after_items(Tokens, Close, {other, Last});
closed(pattern, Tokens, Close, _Last) -> expect_after_patterns(Tokens, Close).

%% Report §3.3, §5.10, §11.5: a list's elements, of Kind, where a `..` that
%% stands for an element and a `|` after one write a list's head and tail
%% as other languages do, and the help writes them with `::` after the
%% elements written before, Written in reverse.
list_elements(Tokens, Kind, Written) ->
    {Element, Rest} = cons_helped(Tokens, Kind, Written),
    case Rest of
        [{',', _} | Rest1] ->
            list_elements(Rest1, Kind, [Element | Written]);
        [{'|', _} = Bar | _] ->
            expected_instead(items_expected(']'), Bar, cons_help(Kind, [Element | Written]));
        _ ->
            {lists:reverse([Element | Written]), Rest}
    end.

cons_helped([{'..', _} | _] = Tokens, Kind, Written) ->
    helped(cons_help(Kind, Written), fun() -> (element_parser(Kind))(Tokens) end);
cons_helped(Tokens, Kind, _Written) ->
    (element_parser(Kind))(Tokens).

cons_help(Kind, Written) ->
    Heads = case Written of
                [] -> ["x"];
                _ -> [element_text(Kind, Element) || Element <- lists:reverse(Written)]
            end,
    "a list's head and tail are written `" ++ lists:append([Head ++ " :: " || Head <- Heads])
    ++ "...`".

%% Report §11.5: an element as a help writes it, a pattern whole and an
%% expression as its help text.
element_text(pattern, Pattern) -> enclosed(Pattern, [p_cons, p_as, p_or]);
element_text(expression, Expr) -> ern_ast:help_text(Expr).

constructor_expr(Position, Namespace, Name, [{'(', _} = Paren | Rest]) ->
    case Rest of
        [{'..', _} | Rest1] ->
            %% report §5.6, Appendix A's Fields: a namespace after `..` may
            %% stand alone, which the checker decides
            {Base, Rest2} = expr(Rest1),
            {FieldSets, Rest3} = case Rest2 of
                                     [{',', _} | Rest4] ->
                                         separated(Rest4, ',', field_of(Namespace, Name, update));
                                     _ -> {[], Rest2}
                                 end,
            Last = case FieldSets of
                       [] -> Base;
                       _ -> (lists:last(FieldSets))#field_set.expr
                   end,
            spanned({namespaced(#e_constructor{span = Position, name = Name, base = Base,
                                               args = {named, FieldSets}}, Namespace),
                     expect_after_items(Rest3, ')', {named_field, Last})});
        [{ident, _, _}, {'=', _} | _] ->
            named_construction(Position, Namespace, Name, Rest);
        [{'=', _} | _] ->
            %% Appendix A: `=` before the first identifier, a pun's, names
            %% the fields as `=` after it does (report §5.6)
            named_construction(Position, Namespace, Name, Rest);
        [{')', _} | _] ->
            %% Appendix A: empty parentheses hold no constructor argument,
            %% so they are a call of the constructor's value, which the
            %% checker refuses (report §5.6)
            spanned({namespaced(#e_constructor{span = Position, name = Name}, Namespace),
                     [Paren | Rest]});
        [{eof, EndPosition} = EndToken | _] ->
            %% report §11.2: the input ends where the constructor's first
            %% argument would stand, and positional or named is not
            %% decided yet: what may stand here is a value or a field's
            %% name, and only the constructor's type tells which
            {ErrorCode, Message} = instead("expected an expression", EndToken),
            Diagnostic = diagnostic(EndPosition, ErrorCode, Message, undefined),
            Expected = #expected_field{kind = field_or_value, namespace = Namespace,
                                       constructor_name = Name},
            Enclosing = #enclosing{namespace = Namespace, name = Name, argument = none},
            throw({parse_error, Diagnostic#diagnostic{expected = Expected,
                                                      within = Enclosing}});
        _ ->
            {Expr, Rest1} = within(Namespace, Name, 0, fun() -> expr(Rest) end),
            case Rest1 of
                [{',', _} | Rest2] ->
                    %% Appendix A: two expressions or more are no constructor
                    %% argument but a call of the constructor's value, which
                    %% the checker refuses (report §5.6)
                    {Callee, _} = spanned({namespaced(#e_constructor{span = Position,
                                                                     name = Name}, Namespace),
                                           [Paren | Rest]}),
                    {More, Rest3} = arguments(Callee, Rest2, 1),
                    spanned({#e_call{span = ern_ast:span(Callee), callee = Callee,
                                     args = [Expr | More]},
                             expect_after_items(Rest3, ')', {constructor, lists:last(More)})});
                _ ->
                    no_path(Expr, Rest1),
                    spanned({namespaced(#e_constructor{span = Position, name = Name,
                                                       args = {positional, Expr}}, Namespace),
                             expect_after_items(Rest1, ')', {constructor, Expr})})
            end
    end;
constructor_expr(Position, Namespace, Name, Tokens) ->
    spanned({namespaced(#e_constructor{span = Position, name = Name}, Namespace), Tokens}).

named_construction(Position, Namespace, Name, Tokens) ->
    {FieldSets, Rest} = separated(Tokens, ',', field_of(Namespace, Name, construction)),
    #field_set{expr = Last} = lists:last(FieldSets),
    spanned({namespaced(#e_constructor{span = Position, name = Name, args = {named, FieldSets}},
                        Namespace),
             expect_after_items(Rest, ')', {named_field, Last})}).

%% Report §11.2: a field of this constructor, which the tag names, so
%% that completion knows which fields may stand at the cursor; and where
%% the input stops, which field's value it stops in, or `none` where a
%% field's name would stand, for `Shift-Tab`. Report §5.6: in an update the
%% field may be a path, `stats.indexed`, which a construction refuses.
%%
%% Report §5.6, Appendix A's FieldSet and UpdateSet: a pun, `=seen`, is
%% `seen = seen` read textually, the field and the name at the pun's
%% identifier, so that the checker and the emitter read one form; the
%% field spans the pun from its `=`.
field_of(Namespace, ConstructorName, Form) ->
    fun(Tokens) ->
        Expected = #expected_field{kind = field, namespace = Namespace,
                                   constructor_name = ConstructorName},
        case Tokens of
            [{'=', Position} | Rest] ->
                {Name, NamePosition, Rest1} = field_name(Expected, Rest),
                {Var, Rest2} = spanned({#e_var{span = NamePosition, name = Name}, Rest1}),
                spanned({#field_set{span = Position, name = Name, expr = Var}, Rest2});
            _ ->
                {Name, Position, Rest} = field_name(Expected, Tokens),
                {Segments, Rest1} = path_segments(Rest, Form, Expected, [Name]),
                {Expr, Rest2} = within(Namespace, ConstructorName, {field, Name},
                                       fun() -> expr(expect_field_equals(Rest1, Name)) end),
                spanned({#field_set{span = Position, name = Name, path = Segments, expr = Expr},
                         Rest2})
        end
    end.

%% A field's name, where a field's name stands for `Shift-Tab` and
%% completion alike (report §11.2).
field_name(#expected_field{namespace = Namespace, constructor_name = ConstructorName} = Expected,
           Tokens) ->
    within(Namespace, ConstructorName, none,
           fun() -> tagging(Expected, fun() -> expect_ident_position(Tokens) end) end).

%% The segments of a path after its first, each after a `.`, in an update;
%% completion is told the segments typed so far (report §11.2).
path_segments([{'.', DotPosition} | _], construction, _Expected, _SoFar) ->
    fail(DotPosition, 'misplaced-path', "a path stands in a record update only",
         "write the field's value as a construction, or update a value with `..`");
path_segments([{'.', _} | Rest], update, #expected_field{namespace = Namespace,
                                                         constructor_name = Name} = Expected,
              SoFar) ->
    Typed = Expected#expected_field{segments = lists:reverse(SoFar)},
    ParseSegment = fun() -> tagging(Typed, fun() -> expect_ident_position(Rest) end) end,
    {Segment, _, Rest1} = within(Namespace, Name, none,
                                 fun() -> dot_ended(Rest, "expected a field's name",
                                                    ParseSegment)
                                 end),
    path_segments(Rest1, update, Expected, [Segment | SoFar]);
path_segments(Tokens, _Form, _Expected, SoFar) ->
    {tl(lists:reverse(SoFar)), Tokens}.

%% Report §11.5, §5.6, §5.10: the `=` after a field's name Name, in a
%% construction or a pattern, where a `:` gives the field its value as
%% another language's record does.
expect_field_equals([{':', _} = Colon | _], Name) ->
    expected_instead("`=`", Colon, field_colon_help(Name));
expect_field_equals(Tokens, _Name) ->
    expect(Tokens, '=').

field_colon_help(Name) ->
    "a field takes its value with `=`, `" ++ atom_to_list(Name) ++ " = ...`".

%% Report §5.6: a path written where a construction's one positional
%% field stands, `C(a.b = e)`, is refused as a path, not as a `)` missing.
no_path(#e_selection{span = Span}, [{'=', _} | _]) ->
    fail(Span, 'misplaced-path', "a path stands in a record update only",
         "write the field's value as a construction, or update a value with `..`");
no_path(_, _) ->
    ok.

%%
%% Blocks
%%

block([{'}', Position} | _], _BlockPosition) ->
    fail(Position, 'empty-block', "a block needs at least one expression");
block(Tokens, Position) ->
    {Statements, Rest} = statements(Tokens, [], '}'),
    spanned({#e_block{span = Position, statements = Statements}, Rest}).

%% The statements of a block, which the token End closes: its `}`, or the
%% end of input, which closes a doc example's body (report §11.2), and
%% which a refusal after a statement names (closed_by/1).
statements(Tokens, Acc, End) ->
    {Statement, Rest} = statement(Tokens),
    case Rest of
        [{';', SemicolonPosition}, {End, _} | _] ->
            %% report §11.5: at the `;` the help says to remove
            fail(SemicolonPosition, 'missing-block-value',
                 "a block ends with an expression", "remove the trailing `;`");
        [{';', _} | Rest1] ->
            statements(Rest1, [Statement | Acc], End);
        [{End, EndPosition} | Rest1] ->
            case Statement of
                #binding{} ->
                    fail(EndPosition, 'missing-block-value',
                         "a block ends with an expression, not a `let`",
                         "add the expression the block is worth after it");
                #fn_declaration{} ->
                    fail(EndPosition, 'missing-block-value',
                         "a block ends with an expression, not a `fn`",
                         "add the expression the block is worth after it");
                _ ->
                    {lists:reverse([Statement | Acc]), Rest1}
            end;
        [{'<-', _} = Arrow | _] ->
            %% report §11.5, §5.5, §2.6: a `<-` after a statement binds as
            %% `let n <- o` does, or compares with a negative number
            {ErrorCode, Message} = instead("expected " ++ closed_by(End), Arrow),
            fail(ern_lexer:position(Arrow), ErrorCode, Message,
                 "`<-` binds after `let`, as `let n <- o`; write `a < -1` to compare with a"
                 " negative number");
        [Token | _] ->
            case is_declaration_word(Token) of
                true ->
                    %% report §11.5, §5.4: `type`, `export`, `abstract` or
                    %% `foreign` straight after a statement
                    expected_instead(closed_by(End), Token, block_word_help(Token));
                false ->
                    instead_after_expression(closed_by(End), Rest, {statement, ended(Statement)})
            end
    end.

%% Report §11.5: what may follow a block's statement, by what closes it.
closed_by('}') -> "`;` or `}`";
closed_by(eof) -> "`;` or the end of input".

%% Report §11.5, §5.4: the help of `type`, `export`, `abstract` or
%% `foreign` in a block, the word as written.
block_word_help(Token) ->
    "a block declares a `fn` or a `let`, and `" ++ atom_to_list(ern_lexer:symbol(Token))
    ++ "` stands at the module's top level".

statement([{Word, Position} = Token | _]) when Word =:= type; Word =:= export;
                                               Word =:= abstract; Word =:= foreign ->
    %% report §11.5, §5.4: one of the four where a statement begins
    wanted(expression, Position, 'unexpected-token',
           "expected an expression instead of " ++ describe(Token), block_word_help(Token));
statement([{'let', Position} | Rest]) ->
    {Pattern, Rest1} = pattern(Rest),
    no_or_inside([Pattern], binding),
    {Annotation, Rest2} = case Rest1 of
                              [{':', _} | AfterColon] ->
                                  unmarked_before_body(type(AfterColon), plain);
                              _ -> {undefined, Rest1}
                          end,
    %% report §5.4, §11.5: the message names what may stand, an annotation's
    %% `:` where none is written yet
    Expected = case Annotation of
                   undefined -> "`:`, `=` or `<-`";
                   _ -> "`=` or `<-`"
               end,
    {Operator, Rest3} = case {Rest2, Annotation} of
                            {[{'=', _} | AfterOperator], _} -> {'=', AfterOperator};
                            {[{'<-', _} | AfterOperator], _} -> {'<-', AfterOperator};
                            {[Token | _], undefined} ->
                                expected_instead(Expected, Token,
                                                 after_let_pattern_help(Pattern, Token));
                            {[Token | _], _} -> expected_instead(Expected, Token)
                        end,
    {Expr, Rest4} = expr(Rest3),
    spanned({#binding{span = Position, pattern = Pattern, annotation = Annotation,
                      operator = Operator, expr = Expr}, Rest4});
statement([{fn, _}, {'(', _} | _] = Tokens) ->
    expr(Tokens, statement);
statement([{fn, _} | _] = Tokens) ->
    fn_declaration(Tokens, undefined, false, other);
statement(Tokens) ->
    expr(Tokens, statement).

%% The help of Token after a block's `let` and its pattern, `let assert`'s
%% where it has one, and otherwise the help a token has after a pattern.
after_let_pattern_help(#p_var{name = Name}, Token) ->
    case assert_help(Name, Token) of
        undefined -> after_pattern_help(Token);
        Help -> Help
    end;
after_let_pattern_help(_Pattern, Token) ->
    after_pattern_help(Token).

%% Report §11.5, §5.10: a type name, a `#(`, a `[` or a name after `let
%% assert`, which another language writes for a pattern that can fail;
%% undefined after any other name or before any other token.
assert_help(assert, Token) ->
    case lists:member(ern_lexer:symbol(Token), [typename, '#(', '[', ident]) of
        true -> "use `match` for a pattern that can fail";
        false -> undefined
    end;
assert_help(_Name, _Token) ->
    undefined.

%%
%% Patterns
%%

pattern(Tokens) ->
    {Pattern, Rest} = conspat(Tokens),
    case Rest of
        [{as, _}, {ident, NamePosition, Name} | Rest1] ->
            spanned({#p_as{span = ern_ast:span(Pattern), pattern = Pattern, name = Name,
                           name_span = ern_diagnostic:span(NamePosition)}, Rest1});
        [{as, _}, Token | _] ->
            {ErrorCode, Message} = instead("expected a name after `as`", Token),
            fail(ern_lexer:position(Token), ErrorCode, Message);
        _ ->
            {Pattern, Rest}
    end.

%% Report §5.10: a pattern inside another. An `or` written there is held
%% as the alternatives it joins, so that the site of the whole pattern
%% refuses it with the whole in hand (no_or_inside/2).
nested_pattern(Tokens) ->
    case separated(Tokens, 'or', fun pattern/1) of
        {[Pattern], Rest} ->
            {Pattern, Rest};
        {[First | _] = Alternatives, Rest} ->
            spanned({#p_or{span = ern_ast:span(First), alternatives = Alternatives}, Rest})
    end.

%% Report §5.10, §11.5: an `or` stands between a clause's whole patterns,
%% and one inside a pattern is refused at the alternatives it joins. In a
%% clause the help writes the clause's alternatives out whole; a
%% parameter and a `let` take no `or`, so theirs has no help.
no_or_inside(Alternatives, Site) ->
    case inner_or(Alternatives) of
        none ->
            ok;
        #p_or{span = Span} ->
            fail(Span, 'nested-or', "an `or` stands between a clause's whole patterns",
                 or_help(Site, Alternatives))
    end.

%% The first `or` the patterns hold, read through their parts alone: a
%% segment's size is an expression, and holds no pattern of the clause's.
inner_or([]) ->
    none;
inner_or([#p_or{} = Or | _]) ->
    Or;
inner_or([Pattern | Patterns]) ->
    case inner_or(parts(Pattern)) of
        none -> inner_or(Patterns);
        Or -> Or
    end.

parts(#p_tuple{elements = Elements}) -> Elements;
parts(#p_list{elements = Elements}) -> Elements;
parts(#p_cons{head = Head, tail = Tail}) -> [Head, Tail];
parts(#p_as{pattern = Pattern}) -> [Pattern];
parts(#p_constructor{args = {positional, Pattern}}) -> [Pattern];
parts(#p_constructor{args = {positionals, Patterns}}) -> Patterns;
parts(#p_constructor{args = {named, Fields}}) ->
    [Pattern || #field_pattern{pattern = Pattern} <- Fields];
parts(#p_bitstring{segments = Segments}) -> [Value || #bit_segment{value = Value} <- Segments];
parts(_) -> [].

or_help(clause, Alternatives) ->
    Texts = [pattern_text(Whole) || Alternative <- Alternatives,
                                   Whole <- spread(Alternative)],
    "write the clause's alternatives out: `" ++ lists:append(lists:join(" or ", Texts)) ++ "`";
or_help(_, _) ->
    undefined.

%% Report §5.9: the whole patterns a pattern with an `or` inside it stands
%% for, in the order written, so that `#(A or B, C or D)` is four.
spread(#p_or{alternatives = Alternatives}) ->
    lists:append([spread(Alternative) || Alternative <- Alternatives]);
spread(#p_tuple{elements = Elements} = Tuple) ->
    [Tuple#p_tuple{elements = Spread} || Spread <- spread_each(Elements)];
spread(#p_list{elements = Elements} = List) ->
    [List#p_list{elements = Spread} || Spread <- spread_each(Elements)];
spread(#p_cons{head = Head, tail = Tail} = Cons) ->
    [Cons#p_cons{head = SpreadHead, tail = SpreadTail}
     || SpreadHead <- spread(Head), SpreadTail <- spread(Tail)];
spread(#p_as{pattern = Pattern} = As) ->
    [As#p_as{pattern = Spread} || Spread <- spread(Pattern)];
spread(#p_constructor{args = {positional, Pattern}} = Constructor) ->
    [Constructor#p_constructor{args = {positional, Spread}} || Spread <- spread(Pattern)];
spread(#p_constructor{args = {positionals, Patterns}} = Constructor) ->
    [Constructor#p_constructor{args = {positionals, Spread}} || Spread <- spread_each(Patterns)];
spread(#p_constructor{args = {named, Fields}} = Constructor) ->
    [Constructor#p_constructor{args = {named, Spread}} || Spread <- spread_each(Fields)];
spread(#field_pattern{pattern = Pattern} = Field) ->
    [Field#field_pattern{pattern = Spread} || Spread <- spread(Pattern)];
spread(#p_bitstring{segments = Segments} = Bitstring) ->
    [Bitstring#p_bitstring{segments = Spread} || Spread <- spread_each(Segments)];
spread(#bit_segment{value = Value} = Segment) ->
    [Segment#bit_segment{value = Spread} || Spread <- spread(Value)];
spread(Pattern) ->
    [Pattern].

%% Every choice of one whole for each part, in the order written.
spread_each([]) ->
    [[]];
spread_each([Part | Parts]) ->
    [[Spread | Others] || Spread <- spread(Part), Others <- spread_each(Parts)].

%% Report §11.5: a pattern as a help writes it whole, with the parentheses
%% it needs and no others (enclosed/2), a literal as Ernest writes its
%% value (§2.5), a field that binds its own name as a pun, and a size as
%% an expression's help text; the checker's help to annotate a parameter
%% that is a pattern writes it so too (§4.8, §4.9).
-spec pattern_text(tuple()) -> string().
pattern_text(#p_wildcard{}) ->
    "_";
pattern_text(#p_var{name = Name}) ->
    atom_to_list(Name);
pattern_text(#p_literal{kind = int, value = Value}) ->
    integer_to_list(Value);
pattern_text(#p_literal{kind = float, value = Value}) ->
    ern_literal:float_text(Value);
pattern_text(#p_literal{kind = bool, value = Value}) ->
    atom_to_list(Value);
pattern_text(#p_literal{kind = char, value = Value}) ->
    unicode:characters_to_list(ern_literal:char_text(Value));
pattern_text(#p_literal{kind = string, value = Value}) ->
    unicode:characters_to_list(ern_literal:string_text(Value));
pattern_text(#p_constructor{namespace = Namespace, name = Name, args = none}) ->
    ern_namespace:text(Namespace ++ [Name]);
pattern_text(#p_constructor{namespace = Namespace, name = Name, args = {positional, Pattern}}) ->
    ern_namespace:text(Namespace ++ [Name]) ++ "(" ++ pattern_text(Pattern) ++ ")";
pattern_text(#p_constructor{namespace = Namespace, name = Name, args = {positionals, Patterns}}) ->
    ern_namespace:text(Namespace ++ [Name]) ++ "(" ++ texts(fun pattern_text/1, Patterns) ++ ")";
pattern_text(#p_constructor{namespace = Namespace, name = Name, args = {named, Fields}}) ->
    ern_namespace:text(Namespace ++ [Name]) ++ "(" ++ texts(fun field_text/1, Fields) ++ ")";
pattern_text(#p_tuple{elements = Elements}) ->
    "#(" ++ texts(fun pattern_text/1, Elements) ++ ")";
pattern_text(#p_list{elements = Elements}) ->
    "[" ++ texts(fun pattern_text/1, Elements) ++ "]";
pattern_text(#p_cons{head = Head, tail = Tail}) ->
    enclosed(Head, [p_cons, p_as]) ++ " :: " ++ enclosed(Tail, [p_as]);
pattern_text(#p_as{pattern = Pattern, name = Name}) ->
    enclosed(Pattern, [p_as]) ++ " as " ++ atom_to_list(Name);
pattern_text(#p_or{alternatives = Alternatives}) ->
    lists:append(lists:join(" or ", [enclosed(Alternative, [p_as, p_or])
                                     || Alternative <- Alternatives]));
pattern_text(#p_bitstring{segments = Segments}) ->
    "<<" ++ texts(fun bit_segment_text/1, Segments) ++ ">>".

%% Report §5.10, §11.5: a part of a cons or an `as` written with the
%% parentheses it needs and no others: `::` groups to the right and binds
%% tighter than `as`, so a cons's head that is a cons or an `as`, its tail
%% that is an `as`, and an `as` named again stand in them.
enclosed(Pattern, Kinds) ->
    case lists:member(element(1, Pattern), Kinds) of
        true -> "(" ++ pattern_text(Pattern) ++ ")";
        false -> pattern_text(Pattern)
    end.

field_text(#field_pattern{name = Name, pattern = #p_var{name = Name}}) ->
    "=" ++ atom_to_list(Name);
field_text(#field_pattern{name = Name, pattern = Pattern}) ->
    atom_to_list(Name) ++ " = " ++ pattern_text(Pattern).

bit_segment_text(#bit_segment{value = Value, specs = []}) ->
    pattern_text(Value);
bit_segment_text(#bit_segment{value = Value, specs = Specs}) ->
    pattern_text(Value) ++ ":" ++ lists:append(lists:join("-", [spec_text(Spec) || Spec <- Specs])).

spec_text({size, Expr}) -> "size(" ++ ern_ast:help_text(Expr) ++ ")";
spec_text(Spec) -> atom_to_list(Spec).

texts(Text, Parts) ->
    lists:append(lists:join(", ", [Text(Part) || Part <- Parts])).

conspat(Tokens) ->
    {Head, Rest} = atompat(Tokens),
    case Rest of
        [{'::', Position} | Rest1] ->
            {Tail, Rest2} = conspat(Rest1),
            spanned({#p_cons{span = Position, head = Head, tail = Tail}, Rest2});
        _ ->
            {Head, Rest}
    end.

atompat([{'_', Position} | Rest]) ->
    spanned({#p_wildcard{span = Position}, Rest});
atompat([{ident, Position, Name} | Rest]) ->
    spanned({#p_var{span = Position, name = Name}, Rest});
atompat([{Kind, Position, Value} | Rest]) when Kind =:= int; Kind =:= float; Kind =:= char;
                                               Kind =:= string; Kind =:= bool ->
    spanned({#p_literal{span = Position, kind = Kind, value = Value}, Rest});
atompat([{'-', Position}, {Kind, _, Value} | Rest]) when Kind =:= int; Kind =:= float ->
    spanned({#p_literal{span = Position, kind = Kind, value = negated(Value)}, Rest});
atompat([{'-', _}, Token | _]) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected a number after `-` in a pattern instead of " ++ describe(Token));
atompat([{interpolation, Position, _} | _]) ->
    %% report §5.10, §2.5: a pattern takes a literal, and an interpolation
    %% is none
    fail(Position, 'pattern-hole', "a string in a pattern holds no hole",
         "bind the value and compare it in a guard");
atompat([{typename, Position, _} | _] = Tokens) ->
    case qualified(Tokens) of
        {{con, Namespace, Name}, Rest} -> constructor_pattern(Position, Namespace, Name, Rest);
        {_, Rest} ->
            %% a value's name or a member's, `Int.+`, which is a function
            fail(span_through(Position, Tokens, Rest), 'unexpected-token',
                 "expected a constructor; a pattern cannot name a function or value")
    end;
atompat([{Open, _} | _] = Tokens) when Open =:= '#('; Open =:= '['; Open =:= '<<' ->
    bracketed(Tokens, pattern);
atompat([{'(', _}, {')', Position} | _]) ->
    %% report §3.1, §11.5: `()` is no pattern, and the help says how Unit's
    %% one value is written, as where an expression stands
    wanted(pattern, Position, 'unexpected-token', "expected a pattern instead of `)`",
           "Unit's one value is written `Unit`");
atompat([{'(', {Line, Column, _, _}} | Rest]) ->
    %% report §5.10, §11.5: a pattern in parentheses is that pattern, and
    %% spans its parentheses as a parenthesized expression does, so that
    %% the formatter finds them; parentheses make no node. An `or` inside
    %% is held, and refused where the whole pattern stands (no_or_inside/2)
    {Pattern, Rest1} = nested_pattern(Rest),
    Rest2 = close_parenthesized(Rest1, pattern),
    {_, _, _, End} = ern_lexer:position(hd(Rest2)),
    {setelement(2, Pattern, {Line, Column, End}), Rest2};
atompat([Token | _]) ->
    {ErrorCode, Message} = instead("expected a pattern", Token),
    wanted(pattern, ern_lexer:position(Token), ErrorCode, Message).

constructor_pattern(Position, Namespace, Name, [{'(', _} | Rest]) ->
    case Rest of
        [{')', _} | Rest1] ->
            spanned({namespaced(#p_constructor{span = Position, name = Name, args = {named, []}},
                                Namespace),
                     Rest1});
        [{ident, _, _}, {'=', _} | _] ->
            named_pattern(Position, Namespace, Name, Rest);
        [{'=', _} | _] ->
            %% Appendix A: `=` before the first identifier, a pun's, names
            %% the fields as `=` after it does (report §5.10)
            named_pattern(Position, Namespace, Name, Rest);
        [{eof, EndPosition} = EndToken | _] ->
            %% report §11.2: as in an expression, a field's name or a
            %% pattern may stand here, and the constructor's type tells
            {ErrorCode, Message} = instead("expected a pattern", EndToken),
            wanted(#expected_field{kind = field_or_pattern, namespace = Namespace,
                                   constructor_name = Name},
                   EndPosition, ErrorCode, Message);
        _ ->
            {Pattern, Rest1} = positional_pattern(Rest),
            no_path_pattern(Pattern, Rest1),
            case Rest1 of
                [{',', _} | Rest2] ->
                    %% report §5.10: several patterns naming no field, which
                    %% the checker refuses by the constructor's fields
                    {More, Rest3} = separated(Rest2, ',', fun positional_pattern/1),
                    colon_after_pattern(Rest3, items_expected(')'), lists:last(More)),
                    spanned({namespaced(#p_constructor{span = Position, name = Name,
                                                       args = {positionals, [Pattern | More]}},
                                        Namespace),
                             expect_after_patterns(Rest3, ')')});
                _ ->
                    colon_after_pattern(Rest1, "`)`", Pattern),
                    spanned({namespaced(#p_constructor{span = Position, name = Name,
                                                       args = {positional, Pattern}}, Namespace),
                             expect_after_pattern(Rest1, ')')})
            end
    end;
constructor_pattern(Position, Namespace, Name, Tokens) ->
    spanned({namespaced(#p_constructor{span = Position, name = Name}, Namespace), Tokens}).

%% Report §11.5, §5.10: a pattern of a constructor's that names no field,
%% where a `..` leaves fields out as another language does, which a
%% constructor's pattern does by leaving named fields out alone.
positional_pattern(Tokens) ->
    fields_helped(Tokens, "write `_` for each positional field, and leave a named one out",
                  fun nested_pattern/1).

%% Report §11.5, §5.10: a `:` after a constructor's pattern that is a
%% name, Last, gives a field its value as another language's record does.
colon_after_pattern([{':', _} = Colon | _], Expected, #p_var{name = Name}) ->
    expected_instead(Expected, Colon, field_colon_help(Name));
colon_after_pattern(_, _, _) ->
    ok.

%% What Parse reads of Tokens, a `..` where it begins having the help Help.
fields_helped([{'..', _} | _] = Tokens, Help, Parse) ->
    helped(Help, fun() -> Parse(Tokens) end);
fields_helped(Tokens, _Help, Parse) ->
    Parse(Tokens).

%% What Parse reads, an error in it given the help Help.
helped(Help, Parse) ->
    try Parse()
    catch throw:{parse_error, #diagnostic{} = Diagnostic} ->
        throw({parse_error, Diagnostic#diagnostic{help = Help}})
    end.

%% What Parse reads, its refusal of Token given the help Help.
helped_at(Token, Help, Parse) ->
    Span = ern_diagnostic:span(ern_lexer:position(Token)),
    try Parse()
    catch throw:{parse_error, #diagnostic{span = Span} = Diagnostic} ->
        throw({parse_error, Diagnostic#diagnostic{help = Help}})
    end.

named_pattern(Position, Namespace, Name, Tokens) ->
    {Fields, Rest} = named_fields(Tokens, Namespace, Name, []),
    spanned({namespaced(#p_constructor{span = Position, name = Name, args = {named, Fields}},
                        Namespace),
             expect_after_patterns(Rest, ')')}).

%% Report §11.5, §5.10: a constructor's named field patterns, where a `..`
%% or a `_` after the fields Written, in reverse, leaves the others out as
%% another language does, and the help writes the pattern without it.
named_fields(Tokens, Namespace, Name, Written) ->
    Parse = field_pattern_of(Namespace, Name),
    {Field, Rest} =
        case Tokens of
            [{Symbol, _} | _] when Symbol =:= '..'; Symbol =:= '_' ->
                Fewer = #p_constructor{namespace = Namespace, name = Name,
                                       args = {named, lists:reverse(Written)}},
                helped("leave the other fields out, `" ++ pattern_text(Fewer) ++ "`",
                       fun() -> Parse(Tokens) end);
            _ ->
                Parse(Tokens)
        end,
    case Rest of
        [{',', _} | Rest1] -> named_fields(Rest1, Namespace, Name, [Field | Written]);
        _ -> {lists:reverse([Field | Written]), Rest}
    end.

%% Report §5.6: a path written where a constructor pattern's one
%% positional field stands, `C(a.b = p)`, is refused as a path.
no_path_pattern(#p_var{}, [{'.', DotPosition} | _]) ->
    fail(DotPosition, 'misplaced-path', "a path stands in a record update only, not in a pattern",
         "match the field with a constructor pattern of its own");
no_path_pattern(_, _) ->
    ok.

%% Report §11.2: a field of this constructor in a pattern, tagged as in
%% an expression, so that completion knows which fields may stand there.
%% Report §5.10, Appendix A's FieldPat: a pun, `=seen`, is `seen = seen`,
%% binding the variable at the pun's identifier, as in a construction.
field_pattern_of(Namespace, ConstructorName) ->
    fun(Tokens) ->
        Expected = #expected_field{kind = field, namespace = Namespace,
                                   constructor_name = ConstructorName},
        FieldName = fun(NameTokens) ->
                        tagging(Expected, fun() -> expect_ident_position(NameTokens) end)
                    end,
        case Tokens of
            [{'=', Position} | Rest] ->
                {Name, NamePosition, Rest1} = FieldName(Rest),
                {Var, Rest2} = spanned({#p_var{span = NamePosition, name = Name}, Rest1}),
                spanned({#field_pattern{span = Position, name = Name, pattern = Var}, Rest2});
            _ ->
                {Name, Position, Rest} = FieldName(Tokens),
                no_path_in_field_pattern(Rest),
                {Pattern, Rest1} = nested_pattern(expect_field_equals(Rest, Name)),
                spanned({#field_pattern{span = Position, name = Name, pattern = Pattern}, Rest1})
        end
    end.

%% Report §5.6: a path updates, and a pattern takes apart.
no_path_in_field_pattern([{'.', DotPosition} | _]) ->
    fail(DotPosition, 'misplaced-path', "a path stands in a record update only, not in a pattern",
         "match the field with a constructor pattern of its own");
no_path_in_field_pattern(_) ->
    ok.

%%
%% Bitstrings. Value is an expression or a pattern, as Kind says, and the
%% `>>` read after it as bracketed/2 reads a bracket.
%%

bit_segments([{'>>', _} | Rest], _Kind) ->
    {[], Rest};
bit_segments(Tokens, Kind) ->
    Parse = element_parser(Kind),
    {Segments, Rest} = separated(Tokens, ',',
                                 fun(SegmentTokens) -> bit_segment(SegmentTokens, Parse) end),
    {Segments, closed_segments(Kind, Rest, lists:last(Segments))}.

%% Report §11.5: the `>>` after the last segment, with the help a token has
%% after its value; no row of the table fits a token after a segment's
%% specifiers, which has none.
closed_segments(Kind, Rest, #bit_segment{value = Last, specs = []}) ->
    closed(Kind, Rest, '>>', Last);
closed_segments(_Kind, Rest, _Last) ->
    expect_after_items(Rest, '>>').

bit_segment(Tokens, Parse) ->
    {Value, Rest} = Parse(Tokens),
    case Rest of
        [{':', _} | Rest1] ->
            {Written, Rest2} = separated(Rest1, '-', fun written_spec/1),
            Specs = [Spec || {Spec, _, _} <- Written],
            no_unit(Specs),
            no_colon_after_spec(Written, Rest2),
            spanned({#bit_segment{span = ern_ast:span(Value), value = Value, specs = Specs},
                     Rest2});
        _ ->
            spanned({#bit_segment{span = ern_ast:span(Value), value = Value}, Rest})
    end.

%% A specifier with the tokens it begins at and those after it, between
%% which a help writes it (written_text/1).
written_spec(Tokens) ->
    {Spec, Rest} = bit_spec(Tokens),
    {{Spec, Tokens, Rest}, Rest}.

%% Report §5.11, §11.5: a `:` after a segment's specifiers, Written, joins
%% them to those after it as Erlang's `/` does. Where each part after it to
%% the segment's end is a whole specifier of §2.4's, the help writes every
%% specifier of the segment joined by `-`, each as the segment writes it;
%% otherwise there is none, and the `:` is refused as any token after a
%% segment's specifiers is (closed_segments/3).
no_colon_after_spec(Written, [{':', _} = Colon | After]) ->
    case specs_to_end(After) of
        {ok, WrittenAfter} ->
            Texts = [written_text(Spec) || Spec <- Written ++ WrittenAfter],
            expected_instead(items_expected('>>'), Colon,
                             "specifiers are joined by `-`, as `"
                             ++ lists:append(lists:join("-", Texts)) ++ "`");
        none ->
            ok
    end;
no_colon_after_spec(_Written, _Rest) ->
    ok.

%% The specifiers After writes up to the segment's end, a `,` or the
%% `>>`, where each is whole, a size with its argument closed and no
%% `unit`; none otherwise.
specs_to_end(After) ->
    try separated(After, '-', fun written_spec/1) of
        {WrittenAfter, [{Close, _} | _]} when Close =:= ','; Close =:= '>>' ->
            case lists:keymember(unit, 1, [Spec || {Spec, _, _} <- WrittenAfter]) of
                false -> {ok, WrittenAfter};
                true -> none
            end;
        _ ->
            none
    catch
        throw:{parse_error, _} -> none
    end.

%% A specifier as the segment writes it, from the tokens it begins at to
%% those after it.
written_text({_, Tokens, Rest}) ->
    tokens_text(lists:sublist(Tokens, length(Tokens) - length(Rest))).

%% Report §11.5: tokens as a help writes them, a name and a symbol as
%% written, a literal as its value is written (Appendix E.1), and a space
%% where the source holds one or more between two of them.
tokens_text([First | Rest]) ->
    token_text(First) ++ lists:append([[$\s || is_spaced(Token)] ++ token_text(Token)
                                       || Token <- Rest]).

%% Whether Token stands apart from the token before it.
is_spaced(Token) ->
    {Line, Column, _, PreviousEnd} = ern_lexer:position(Token),
    {Line, Column} =/= PreviousEnd.

token_text({int, _, Value}) -> integer_to_list(Value);
token_text({float, _, Value}) -> ern_literal:float_text(Value);
token_text({char, _, Value}) -> unicode:characters_to_list(ern_literal:char_text(Value));
token_text({string, _, Value}) -> unicode:characters_to_list(ern_literal:string_text(Value));
token_text({interpolation, _, Parts}) -> "\"" ++ lists:flatmap(fun part_text/1, Parts) ++ "\"";
token_text({_, _, Name}) -> atom_to_list(Name);
token_text({Symbol, _}) -> atom_to_list(Symbol).

%% Report §2.5: an interpolation's text run with the escapes it needs, and
%% a hole as written.
part_text({hole, _, Tokens}) ->
    "\\{" ++ tokens_text(Tokens) ++ "}";
part_text(Text) ->
    unicode:characters_to_list(
      ern_literal:escaped(Text, fun(Char) -> ern_literal:escape(Char, $") end, <<>>)).

bit_spec([{ident, _, size}, {'(', _} | Rest]) ->
    {Expr, Rest1} = expr(Rest),
    {{size, Expr}, expect_after_expression(Rest1, ')', {other, Expr})};
bit_spec([{ident, Position, unit}, {'(', _} | Rest]) ->
    %% refused by no_unit/1, which sees the size written beside it
    {Expr, Rest1} = expr(Rest),
    {{unit, Position, Expr}, expect_after_expression(Rest1, ')', {other, Expr})};
bit_spec([{ident, Position, unit} | _]) ->
    fail(Position, 'unit-specifier', "there is no `unit` specifier", unit_help(false, undefined));
bit_spec([{ident, Position, Name} | Rest]) ->
    case lists:member(Name, ?SPECS) of
        true -> {Name, Rest};
        false -> fail(Position, 'unknown-specifier',
                      "unknown bitstring specifier `" ++ atom_to_list(Name) ++ "`",
                      specifiers_help())
    end;
bit_spec([{int, _, Size} = Token | _]) ->
    %% report §5.11, §11.5: a size is written as a specifier of its own,
    %% where Erlang writes the number after the colon
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected a bitstring specifier instead of " ++ describe(Token),
         "a size is written `size(" ++ integer_to_list(Size) ++ ")`");
bit_spec([Token | _]) ->
    fail(ern_lexer:position(Token), 'unexpected-token',
         "expected a bitstring specifier instead of " ++ describe(Token)).

%% Report §5.11: the specifiers, as the help of one the language lacks
%% lists them.
specifiers_help() ->
    Specifiers = ["`size(N)`" | ["`" ++ atom_to_list(Spec) ++ "`" || Spec <- ?SPECS]],
    "a specifier is " ++ lists:append(lists:join(", ", lists:droplast(Specifiers))) ++ " or "
        ++ lists:last(Specifiers).

%% Report §5.11: a size counts bits, and octets for `bytes`, so no specifier
%% scales it; the help writes the size with the scale where both are
%% integers, `size(2 * 8)`.
no_unit(Specs) ->
    case lists:keyfind(unit, 1, Specs) of
        {unit, Position, Unit} ->
            fail(Position, 'unit-specifier', "there is no `unit` specifier",
                 unit_help(lists:keyfind(size, 1, Specs), Unit));
        false ->
            ok
    end.

unit_help({size, #e_literal{kind = int, value = Size}}, #e_literal{kind = int, value = Scale}) ->
    "a size counts bits, and octets for `bytes`: write `size(" ++ integer_to_list(Size) ++ " * "
    ++ integer_to_list(Scale) ++ ")`";
unit_help(_, _) ->
    "a size counts bits, and octets for `bytes`: write the size multiplied by the unit".

%%
%% Token helpers
%%

%% One or more of what Parse reads, separated by Separator.
separated(Tokens, Separator, Parse) ->
    {Item, Rest} = Parse(Tokens),
    case Rest of
        [{Separator, _} | Rest1] ->
            {Items, Rest2} = separated(Rest1, Separator, Parse),
            {[Item | Items], Rest2};
        _ ->
            {[Item], Rest}
    end.

expect([{Symbol, _} | Rest], Symbol) ->
    Rest;
expect([Token | _], Symbol) ->
    expected_instead("`" ++ atom_to_list(Symbol) ++ "`", Token).

%% Report §11.5: the bracket that closes a list of items, `)`, a list's
%% `]` or a bitstring's `>>`, where a `,` and a further item may stand
%% instead, and the message names both: after types, parameters or
%% patterns, and with /3 after expressions.
expect_after_items(Tokens) ->
    expect_after_items(Tokens, ')').

expect_after_items([{Close, _} | Rest], Close) ->
    Rest;
expect_after_items([Token | _], Close) ->
    expected_instead(items_expected(Close), Token).

expect_after_items([{Close, _} | Rest], Close, _After) ->
    Rest;
expect_after_items(Tokens, Close, After) ->
    instead_after_expression(items_expected(Close), Tokens, After).

items_expected(Close) ->
    "`,` or `" ++ atom_to_list(Close) ++ "`".

%% Report §11.5: Symbol after an expression, as a `then` or a `)`, where
%% After says where the expression stands (after_expression_help/2).
expect_after_expression([{Symbol, _} | Rest], Symbol, _After) ->
    Rest;
expect_after_expression(Tokens, Symbol, After) ->
    instead_after_expression("`" ++ atom_to_list(Symbol) ++ "`", Tokens, After).

%% Report §11.5: Symbol after a pattern, as a clause's `->`, or the bracket
%% Close that closes a list of items whose last is a pattern, with the help
%% the token has there (after_pattern_help/1).
expect_after_pattern([{Symbol, _} | Rest], Symbol) ->
    Rest;
expect_after_pattern([Token | _], Symbol) ->
    expected_instead("`" ++ atom_to_list(Symbol) ++ "`", Token, after_pattern_help(Token)).

expect_after_patterns([{Close, _} | Rest], Close) ->
    Rest;
expect_after_patterns([Token | _], Close) ->
    expected_instead(items_expected(Close), Token, after_pattern_help(Token)).

%% Report §11.5, §5.10, Appendix E.5: a `<>` after a pattern takes a part
%% of a string, as Erlang's `"inc " ++ Rest` does, which no pattern does.
after_pattern_help({'<>', _}) ->
    "no pattern takes a part of a string; match on `String.stripPrefix` or `String.stripSuffix`";
after_pattern_help(_) ->
    undefined.

%% Report §3.2, §11.5: the `)` that closes an expression or a pattern in
%% parentheses. A `,` there writes a tuple as another language writes one,
%% and has the help that writes Ernest's.
close_parenthesized([{',', _} = Token | _], _Kind) ->
    expected_instead("`)`", Token, "a tuple is written `#(a, b)`");
close_parenthesized(Tokens, {expression, Expr}) ->
    expect_after_expression(Tokens, ')', {other, Expr});
close_parenthesized(Tokens, pattern) ->
    expect_after_pattern(Tokens, ')').

%% What the parser expected instead of the first of Tokens after an
%% expression, with the help it has there.
-spec instead_after_expression(string(), [tuple()], {atom(), tuple() | none}) -> no_return().
instead_after_expression(Expected, [Token | _] = Tokens, After) ->
    expected_instead(Expected, Token, after_expression_help(After, Tokens)).

%% Report §11.5: the help of the first of Tokens, which the parser refuses
%% directly after an expression, by the first row of the table of §11.5's
%% helps that fits. After is {Place, Expr}: Expr the expression, and Place
%% where it stands, `constructor` as a constructor's argument,
%% `named_field` as a named field's value or an update's base,
%% `clause_arrow` where a clause's `->` is expected, `then` where an `if`'s
%% `then` is, `argument` as a call's argument, `statement` as a statement
%% of a block, `clause_body` as a clause's body, `declaration` as a
%% top-level declaration's body, and `other` anywhere else.
%% Report §6.3: an `after` has the help that gives its clause's place, a
%% `receive`'s last, which another sentence of §11.5 gives it.
after_expression_help(_, [{'after', _} | _]) ->
    "a `receive`'s `after` clause is its last, inside the braces: `| after 1000 -> ...`";
after_expression_help({Place, _}, [{'=', _} | _])
  when Place =:= constructor; Place =:= named_field; Place =:= clause_arrow ->
    %% the `=` names a field, or stands for the `->`
    undefined;
after_expression_help({Place, Expr}, [{'=', _} | Rest]) ->
    case is_less_than_after(Rest) of
        true -> less_or_equal_help();
        false -> equals_help(Place, Expr)
    end;
after_expression_help({statement, _}, [{',', _} | _]) ->
    "a tuple is written `#(a, b)`, and statements are separated by `;`";
after_expression_help({named_field, _}, [{':', _} | _]) ->
    %% a field's name stands before the `=`, not before the `:`
    undefined;
after_expression_help({constructor, #e_var{namespace = [], name = Name}}, [{':', _} | _]) ->
    field_colon_help(Name);
after_expression_help({Place, Expr}, [{':', _}, {ident, _, _} | _] = Tokens) ->
    case colon_help(Expr) of
        undefined -> named_help(Place, Expr, Tokens);
        Help -> Help
    end;
after_expression_help({then, _}, [{'->', _} | _]) ->
    undefined;
after_expression_help(_, [{'->', _} | _]) ->
    "a lambda is written `fn(x) = x + 1`";
after_expression_help({clause_body, _}, [{';', _} | _]) ->
    clauses_help();
after_expression_help(_, [{'!', _} | _]) ->
    "a send is written `send(address, message)`";
after_expression_help({Place, Expr}, Tokens) ->
    named_help(Place, Expr, Tokens).

clauses_help() ->
    "clauses are separated by `|`, and a clause of several statements is a block,"
    " `p -> { a; b }`".

%% Report §11.5, §5.3, §5.5: Gleam's `use`, `use x <- f()`.
callback_help() ->
    "a callback is a lambda, `f(x, fn(n) = ...)`, and `let n <- e` takes the value of an Either"
    " or an Option".

%% Report §11.5, §5.9: whether Tokens begin a later clause without its
%% `|`: a name, a type name, a literal, a `_`, a `#(` or a `[` that begins
%% a pattern, which `or`, `when` or `->` follows.
is_clause_start([Token | _] = Tokens) ->
    is_pattern_start(Token)
        andalso try pattern(Tokens) of
                    {_, [Next | _]} -> lists:member(ern_lexer:symbol(Next), ['or', 'when', '->'])
                catch
                    throw:{parse_error, _} -> false
                end.

is_pattern_start(Token) ->
    is_operand(Token) orelse lists:member(ern_lexer:symbol(Token), ['_', '#(', '[']).

%% Report §11.5, §5.2, §5.6, §5.4: an `=` after an argument names one;
%% after a field's selection it changes a record's field, and after any
%% other expression it assigns or compares.
equals_help(argument, _Expr) ->
    argument_help();
equals_help(_Place, #e_selection{}) ->
    "there is no assignment: a record with a field changed is a new value,"
    " `Point(..p, x = 1)`";
equals_help(_Place, _Expr) ->
    assignment_help().

%% Whether a `<` stands straight after the token before Tokens, an `=`.
is_less_than_after([{'<', {Line, Column, _, {Line, Column}}} | _]) -> true;
is_less_than_after(_) -> false.

less_or_equal_help() ->
    "less than or equal is written `<=`".

%% Report §11.5, §4.2, §4.7: the help of a `:` before a name, Erlang's
%% `lists:map`, after a name, which may be a module of Erlang's, whose
%% function a `foreign fn` declares, `erlang:node`; after a type name or a
%% qualified name, a module's function alone; none after any other
%% expression.
colon_help(#e_var{namespace = []}) ->
    module_function_help() ++ ", and a function of Erlang's is declared as a `foreign fn`";
colon_help(#e_var{}) ->
    module_function_help();
colon_help(#e_constructor{base = undefined, args = none}) ->
    module_function_help();
colon_help(_) ->
    undefined.

module_function_help() ->
    "a module's function is written with `.`, as `List.map`".

%% Report §11.5: the help of the first of Tokens after Expr, which stands
%% where Place says, by the name it follows, its expression's last operand,
%% or a call of `case`; and otherwise by the token itself.
named_help(Place, Expr, [Token | Rest]) ->
    Last = last_operand(Expr),
    case name_before(Last) of
        'case' ->
            "a `match` is written `match x { 1 -> a | _ -> b }`";
        none ->
            token_help(Place, Last, Token, Rest);
        Name ->
            case ern_ast:word_help(Name) of
                undefined -> token_help(Place, Last, Token, Rest);
                Help -> Help
            end
    end.

name_before(#e_var{namespace = [], name = Name}) -> Name;
name_before(#e_call{pipe = false, callee = #e_var{namespace = [], name = 'case'}}) -> 'case';
name_before(_) -> none.

%% The operand an expression ends in, through an operator's right operand
%% and a prefix operator's.
last_operand(#e_binop{right = Right}) -> last_operand(Right);
last_operand(#e_negation{expr = Expr}) -> last_operand(Expr);
last_operand(#e_not{expr = Expr}) -> last_operand(Expr);
last_operand(Expr) -> Expr.

%% Report §11.5, §5.3, §5.5, §4.8, §3.1, §5.4, §4.2, §5.2: another
%% language's operator or word, a name after the name `use`, the name
%% `import` or `open` before a type name, which the expression's last
%% operand before it is or the token is; after a top-level declaration's
%% body, where a declaration may follow, the name `import`, `open` or
%% `alias` before type names joined by `.`, and `pub`; the name `use`
%% before a type name, or the type name after it, a `use` where none may
%% stand; then, after a clause's body, a token that begins a pattern that
%% `or`, `when` or `->` follows, which begins the next clause without its
%% `|` (§5.9); and any other name or literal after an expression, a call
%% written without its parentheses.
token_help(_Place, #e_var{namespace = [], name = use}, {ident, _, _}, _Rest) ->
    callback_help();
token_help(_Place, _Expr, {ident, _, Name}, _Rest) when Name =:= 'andalso'; Name =:= 'orelse' ->
    "they are written `&&` and `||`";
token_help(_Place, _Expr, {ident, _, Name}, _Rest) when Name =:= 'div'; Name =:= 'rem' ->
    "integer division is written `/`, its remainder `%`";
token_help(_Place, _Expr, {ident, _, 'end'}, _Rest) ->
    "there is no `end`: a `match`, a `receive` and a block end at `}`";
token_help(_Place, #e_var{namespace = [], name = Name}, {typename, _, _}, _Rest)
  when Name =:= import; Name =:= open ->
    no_module_word_help(Name);
token_help(declaration, _Expr, {ident, _, Name}, [{typename, _, _} | _] = Rest)
  when Name =:= import; Name =:= open ->
    module_word_help(Name, Rest);
token_help(_Place, _Expr, {ident, _, Name}, [{typename, _, _} | _])
  when Name =:= import; Name =:= open ->
    no_module_word_help(Name);
token_help(declaration, _Expr, {ident, _, pub}, Rest) ->
    pub_help(Rest);
token_help(declaration, _Expr, {ident, _, alias} = Token, Rest) ->
    case alias_help(Rest) of
        undefined -> operand_help(declaration, [Token | Rest]);
        Help -> Help
    end;
token_help(_Place, _Expr, {ident, _, use}, [{typename, _, _} | _]) ->
    misplaced_use;
token_help(_Place, #e_var{namespace = [], name = use}, {typename, _, _}, _Rest) ->
    misplaced_use;
token_help(Place, _Expr, Token, Rest) ->
    operand_help(Place, [Token | Rest]).

%% The help of the first of Tokens after an expression at Place by the
%% tokens alone: the next clause's, a call's, or an index's.
operand_help(Place, [Token | _] = Tokens) ->
    IsLaterClause = Place =:= clause_body andalso is_clause_start(Tokens),
    case {IsLaterClause, is_operand(Token)} of
        {true, _} -> clauses_help();
        {false, true} -> "a call is written `f(x)`, and statements are separated by `;`";
        {false, false} when element(1, Token) =:= '[' ->
            %% report §11.5, Appendix E.2: another language's index
            "a list's element is taken with `List.get(list, index)`, and statements are"
            " separated by `;`";
        {false, false} -> undefined
    end.

assignment_help() ->
    "there is no assignment: `let` binds a name, and equality is written `==`".

argument_help() ->
    "an argument is given by its position, and equality is written `==`".

-spec expected_instead(string(), tuple()) -> no_return().
expected_instead(Expected, Token) ->
    expected_instead(Expected, Token, undefined).

%% What the parser expected instead of Token, with Help. Report §2.6,
%% §11.5: max-munch makes `a<-1` a binding arrow, which a comparison with a
%% negative number was meant as, so a `<-` has the help that says so.
-spec expected_instead(string(), tuple(), help()) -> no_return().
expected_instead(Expected, Token, Help) ->
    Message = "expected " ++ Expected ++ " instead of " ++ describe(Token),
    case ern_lexer:symbol(Token) of
        '<-' -> fail(ern_lexer:position(Token), 'unexpected-token', Message,
                     "`<-` is one token; write `a < -1` to compare with a negative number");
        _ -> fail(ern_lexer:position(Token), 'unexpected-token', Message, Help)
    end.

expect_ident_position([{ident, Position, Name} | Rest]) ->
    {Name, Position, Rest};
expect_ident_position([Token | _]) ->
    {ErrorCode, Message} = instead("expected a name", Token),
    fail(ern_lexer:position(Token), ErrorCode, Message).

expect_typename(Tokens) ->
    {Name, _, Rest} = expect_typename_position(Tokens),
    {Name, Rest}.

expect_typename_position([{typename, Position, Name} | Rest]) -> {Name, Position, Rest};
expect_typename_position([{ident, IdentPosition, Name} = Token | _]) ->
    Help = case meant_typename(atom_to_list(Name)) of
               none -> "a type name begins with an uppercase letter";
               Typename -> "a type name begins with an uppercase letter: `" ++ Typename ++ "`"
           end,
    Diagnostic = diagnostic(IdentPosition, 'unexpected-token',
                            "expected a type name instead of " ++ describe(Token),
                            Help),
    throw({parse_error, Diagnostic#diagnostic{expected = typename}});
expect_typename_position([Token | _]) ->
    {ErrorCode, Message} = instead("expected a type name", Token),
    wanted(typename, ern_lexer:position(Token), ErrorCode, Message).

%% The type name an identifier was meant as, its leading `_` gone and its
%% first letter uppercase, or none where no letter begins what is left.
meant_typename(Identifier) ->
    case lists:dropwhile(fun(Char) -> Char =:= $_ end, Identifier) of
        [First | Rest] when First >= $a, First =< $z -> [First - $a + $A | Rest];
        _ -> none
    end.

%% Report §11.5: the span from Position to the end of the last token
%% Tokens gave before Rest, so an error covers a qualified name whole. Rest
%% is a tail of Tokens, which the walk reaches after the tokens taken, so
%% that a span costs what its name holds and not the module's rest.
span_through({Line, Column, _, PreviousEnd}, Tokens, Rest) ->
    {_, _, End, _} = ern_lexer:position(last_before(Tokens, Rest)),
    {Line, Column, End, PreviousEnd}.

last_before([Token | Rest], Rest) -> Token;
last_before([_ | Tokens], Rest) -> last_before(Tokens, Rest).

%% Report §11.5: a node's span, from the node's first token to the end of
%% the token before the rest, which every token carries.
spanned({Node, [Next | _] = Rest}) ->
    {Line, Column, _} = ern_diagnostic:span(ern_ast:span(Node)),
    {_, _, _, End} = ern_lexer:position(Next),
    {setelement(2, Node, {Line, Column, End}), Rest}.

%% Report §2.4, §11.5: what was expected where a token stood instead, with
%% its error code; a reserved word where a name, a type or a pattern stands
%% names nothing, and is said to be reserved.
instead(Expected, Token) ->
    case reserved_word(Token) of
        {ok, Word} -> {'reserved-word', "`" ++ Word ++ "` is a reserved word, and names nothing"};
        none -> {'unexpected-token', Expected ++ " instead of " ++ describe(Token)}
    end.

%% Report §2.4: a word the lexer gives as a token of its own, `true` and
%% `false` among them, is a reserved word.
reserved_word({bool, _, Value}) ->
    {ok, atom_to_list(Value)};
reserved_word({eof, _}) ->
    none;
reserved_word({Symbol, _}) ->
    Text = atom_to_list(Symbol),
    case lists:all(fun(Char) -> Char >= $a andalso Char =< $z end, Text) of
        true -> {ok, Text};
        false -> none
    end;
reserved_word(_) ->
    none.

%% Report §11.5: the token a parse error found, by its kind and its text,
%% a number's text as Ernest writes its value (§2.5, E.8, E.9); a string,
%% an interpolation, a character, a doc block and the end of input by
%% their kind alone; and a symbol as written.
describe({ident, _, Name}) -> "the name `" ++ atom_to_list(Name) ++ "`";
describe({typename, _, Name}) -> "the type name `" ++ atom_to_list(Name) ++ "`";
describe({int, _, Value}) -> "the integer `" ++ integer_to_list(Value) ++ "`";
describe({float, _, Value}) -> "the float `" ++ ern_literal:float_text(Value) ++ "`";
describe({char, _, _}) -> "a character literal";
describe({string, _, _}) -> "a string literal";
describe({interpolation, _, _}) -> "an interpolation";
describe({bool, _, Value}) -> "the reserved word `" ++ atom_to_list(Value) ++ "`";
describe({Kind, _, _}) when Kind =:= doc; Kind =:= module_doc -> "a doc block";
describe({eof, _}) -> "the end of input";
describe({Symbol, _} = Token) ->
    case reserved_word(Token) of
        {ok, Word} -> "the reserved word `" ++ Word ++ "`";
        none -> "`" ++ atom_to_list(Symbol) ++ "`"
    end.

%% Report §3.2: a tuple has two components or more, as a type, a value
%% and a pattern alike, which a `)` after one says; any other token there
%% is refused as what stands in the `)`'s place (§11.5).
components(Position, {[_], [{')', _} | _]}) ->
    fail(Position, 'one-component-tuple', "a tuple has two components or more",
         "write the component itself, or add another");
components(_, Parsed) ->
    Parsed.

%% Report §11.5: each refusal with its error code, one of Appendix I's.
-spec fail(ern_diagnostic:position() | ern_diagnostic:span(), ern_error_code:code(), iodata()) ->
          no_return().
fail(Position, ErrorCode, Message) ->
    fail(Position, ErrorCode, Message, undefined).

%% Report §11.2: what the parser wanted here, for the shell's
%% completion, which asks what may stand at the cursor. Only the
%% categories completion acts on are marked; every other failure leaves
%% the field alone.
-spec wanted(term(), ern_diagnostic:position(), ern_error_code:code(), iodata()) -> no_return().
wanted(What, Position, ErrorCode, Message) ->
    wanted(What, Position, ErrorCode, Message, undefined).

-spec wanted(term(), ern_diagnostic:position(), ern_error_code:code(), iodata(), help()) ->
          no_return().
wanted(What, Position, ErrorCode, Message, Help) ->
    throw({parse_error,
           (diagnostic(Position, ErrorCode, Message, Help))#diagnostic{expected = What}}).

%% What a failure inside this call wanted, where the caller knows it and
%% the failing code does not: a field name belongs to its constructor.
tagging(What, Parse) ->
    try Parse()
    catch throw:{parse_error, #diagnostic{expected = undefined} = Diagnostic} ->
        throw({parse_error, Diagnostic#diagnostic{expected = What}})
    end.

%% Report §11.5: the message states the rule, the help line the fix.
-spec fail(ern_diagnostic:position() | ern_diagnostic:span(), ern_error_code:code(), iodata(),
           help()) -> no_return().
fail(Position, ErrorCode, Message, Help) ->
    throw({parse_error, diagnostic(Position, ErrorCode, Message, Help)}).

%% Report §3.1: a negated literal, and no negative zero, so `-0.0` is the
%% zero.
negated(Number) when Number == 0 -> Number;
negated(Number) -> -Number.

%% Whether what is left is the input's end, where a further line may finish
%% what the parser was reading (report §11.2).
is_at_end([{eof, _} | _]) -> true;
is_at_end(_) -> false.

diagnostic(Position, ErrorCode, Message, misplaced_use) ->
    (diagnostic(Position, ErrorCode, Message, use_placed_help()))#diagnostic{misplaced_use = true};
diagnostic(Position, ErrorCode, Message, Help) ->
    #diagnostic{span = ern_diagnostic:span(Position), code = ErrorCode,
                message = lists:flatten(Message), help = Help}.
