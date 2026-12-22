%% The formatter, report §11.6: a module in its one layout, where only
%% line breaks, the spaces between tokens and one spelling change, a field
%% given or matched by its own name alone, `seen = seen`, written as a
%% pun, `=seen`. Every other token is written as it was written, cut from
%% the source by its span, so a literal's spelling, a parenthesis and the
%% form a `|>` took stay as they are; every comment stays beside the token
%% it was beside.
%%
%% Two passes. The first walks the parse tree and builds a template of
%% the layout, one function per production of Appendix A, naming each
%% token in the order the source has it. The second walks the template in
%% that order with a cursor over the tokens, which fills in each token's
%% text and the comments before and after it, and yields the layout
%% ern_pretty prints. Parentheses make no node in the tree, so the second
%% pass finds a node's own by the brackets' pairs.
-module(ern_format).

-export([format/1, markdown/1, example/1]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("parser/include/ern_fence.hrl").

%% What the template reads: the code tokens and their text as written,
%% where each begins and ends, and each opening bracket's closing one.
-record(code, {tokens, texts, starts, ends, pairs}).

%% The cursor of the second pass: the next code token, the comments not
%% yet written, the last line written from the source, the symbol of what
%% was written last, a code token or a comment's kind, whether a blank
%% line must come before what comes next, and whether none may; whether a
%% doc block was written since the last code token, and whether a comment
%% on a line of its own was written last (report §11.6).
-record(cursor, {index = 1, trivia = [], last_line = 0, previous = none, force_blank = false,
                 tight = false, after_doc = false, comment_above = false}).

%% A comment or a doc block, which the second pass writes between the code
%% tokens: its kind, which is line, block, doc or module_doc; the line and
%% the column it begins at; the line it ends on; and its text, a doc
%% block's as the layout of its lines and the comments among them.
-record(trivium, {kind, line, column, end_line, text}).

%% A module in the layout, or the diagnostic that stopped it.
-spec format(unicode:chardata()) ->
          {ok, unicode:unicode_binary()} | {error, ern_diagnostic:diagnostic()}.
format(Text) ->
    format(Text, 0).

%% A module in the layout where Before columns stand before each of its
%% lines in the file (ern_pretty:render/2).
format(Text, Before) ->
    SourceLines = source_lines(Text),
    case ern_lexer:tokenize(Text, [comments]) of
        {error, _} = Error -> Error;
        {ok, Tokens} ->
            {CodeTokens, Trivia} = split(Tokens, SourceLines, Before),
            %% report §11.6, §2.2: the module is parsed as `ern build` parses
            %% it, its doc blocks in place, so that one that documents
            %% nothing is refused; the layout is made without them
            case {ern_parser:parse([Token || Token <- Tokens, ern_lexer:symbol(Token) =/= comment]),
                  ern_parser:parse(CodeTokens)} of
                {{error, _} = Error, _} -> Error;
                {_, {error, _} = Error} -> Error;
                {_, {ok, Declarations}} ->
                    {ok, laid_out(Declarations, CodeTokens, Trivia, SourceLines, Before)}
            end
    end.

%% The module's text in the layout: its template, resolved over every
%% code token and every comment, each written once.
laid_out(Declarations, CodeTokens, Trivia, SourceLines, Before) ->
    Code = code(CodeTokens, SourceLines),
    Template = module(Declarations, Code),
    {Layout, Cursor} = resolve(Template, Code, #cursor{trivia = Trivia}),
    {Tail, Cursor1} = lead_trivia(Cursor, Code),
    case {tuple_size(Code#code.tokens) =:= Cursor1#cursor.index, Cursor1#cursor.trivia} of
        {true, []} -> ok;
        _ -> error({not_all_written, Cursor1#cursor.index, Cursor1#cursor.trivia})
    end,
    ern_pretty:render([Layout, Tail], Before).

%% A CommonMark text with each Ernest block in the layout: one that
%% parses as a module is laid out as one, one that §11.2 reads as a doc
%% block's example, as that example, and any other is left as it is
%% (report §11.6). An Ernest block is a fenced block of the
%% language `ernest`, or of one the documents name after it, `ernest-` and
%% a word, an example that must not compile among them.
-spec markdown(unicode:unicode_binary()) -> unicode:unicode_binary().
markdown(Text) ->
    Lines = binary:split(Text, <<"\n">>, [global]),
    IsErnest = fun(Language) ->
                   Language =:= <<"ernest">> orelse string:prefix(Language, "ernest-") =/= nomatch
               end,
    Kept = fun(Line) -> Line end,
    iolist_to_binary(lists:join(<<"\n">>, fences(Lines, Kept, {Kept, IsErnest, 0}))).

%% Report §2.2, §11.6: lines whose CommonMark text ContentOf gives, each
%% fenced block among them whose language IsLaid takes laid out
%% (ern_parser:fenced/1), its lines indented as its opening fence is and
%% each made a line by LineOf, which puts Margin columns before it, and
%% measured with them; a line outside one, a block of another language,
%% an unclosed block and one that does not change, as written.
fences(Lines, ContentOf, Laying) ->
    laid_out_fences(ern_parser:fenced([ContentOf(Line) || Line <- Lines]), Lines, Laying).

laid_out_fences([#fence{} = Fence | Parts], Lines, Laying) ->
    {Own, Rest} = lists:split(ern_parser:line_count(Fence), Lines),
    laid_fence(Fence, Own, Laying) ++ laid_out_fences(Parts, Rest, Laying);
laid_out_fences([_Text | Parts], [Line | Rest], Laying) ->
    [Line | laid_out_fences(Parts, Rest, Laying)];
laid_out_fences([], [], _Laying) ->
    [].

laid_fence(#fence{closing = none}, Own, _Laying) ->
    Own;
laid_fence(#fence{language = Language, indent = Indent, content = Content}, [Opening | Own],
           {LineOf, IsLaid, Margin}) ->
    case IsLaid(Language) andalso fence(Content, Margin + Indent) of
        false ->
            [Opening | Own];
        Content ->
            [Opening | Own];
        Formatted ->
            Pad = binary:copy(<<" ">>, Indent),
            [Opening] ++ [LineOf(indent(Pad, Line)) || Line <- Formatted] ++ [lists:last(Own)]
    end.

%% An example's lines laid out, or as written where it is laid out as
%% neither a module nor an example (example/2).
fence(Lines, Before) ->
    case example(iolist_to_binary(lists:join(<<"\n">>, Lines)), Before) of
        {ok, Formatted} -> Formatted;
        {error, _} -> Lines
    end.

%% Report §11.6: an Ernest example in the layout, as a module where it
%% parses as one, and otherwise as §11.2 reads an example, its `use`s and
%% declarations laid out as a module's and its body as a function's
%% (example/2); the diagnostic where it is neither.
-spec example(unicode:unicode_binary()) ->
          {ok, [unicode:unicode_binary()]} | {error, ern_diagnostic:diagnostic()}.
example(Text) ->
    example(Text, 0).

%% An example's lines in the layout, Before columns standing before each:
%% its declarations' lines, then its body's, with a blank line between
%% them where the example has one, as report §11.6 keeps a blank line.
example(Text, Before) ->
    case format(Text, Before) of
        {ok, Formatted} -> {ok, lines(Formatted)};
        {error, _} = Error ->
            case ern_parser:example_parts(Text) of
                {ok, {Declared, Body}} ->
                    case {string:trim(Declared), body(Body, Before)} of
                        {_, {error, _}} -> Error;
                        {<<>>, {ok, BodyLines}} -> {ok, BodyLines};
                        {_, {ok, BodyLines}} ->
                            case format(Declared, Before) of
                                {ok, Formatted} ->
                                    Blank = [<<>> || has_blank_line(Declared)],
                                    {ok, lines(Formatted) ++ Blank ++ BodyLines};
                                {error, _} -> Error
                            end
                    end;
                {error, _} -> Error
            end
    end.

%% Whether the space that ends a text holds a blank line.
has_blank_line(Text) ->
    Kept = byte_size(string:trim(Text, trailing)),
    length(binary:matches(binary:part(Text, Kept, byte_size(Text) - Kept), <<"\n">>)) >= 2.

%% An example's body laid out as a function's, Before columns standing
%% before each of its lines, in the wrapper whose four columns its lines
%% lose.
body(Text, Before) ->
    Wrapped = <<"fn f() = {\n", Text/binary, "\n}\n">>,
    case format(Wrapped, Before - 4) of
        {ok, Formatted} ->
            Inner = lists:droplast(tl(lines(Formatted))),
            Continued = continued_lines(Formatted),
            {ok, [case lists:member(Number, Continued) of
                      true -> Line;
                      false -> dedent(Line, 4)
                  end
                  || {Number, Line} <- lists:zip(lists:seq(2, length(Inner) + 1), Inner)]};
        {error, _} = Error -> Error
    end.

%% Report §11.6: the lines on which a token goes on, a raw string's or a
%% block comment's, whose text is the token's own and is kept as written,
%% so the wrapper's indentation is not taken from them.
continued_lines(Text) ->
    {ok, Tokens} = ern_lexer:tokenize(Text, [comments]),
    lists:append([lists:seq(Line + 1, EndLine)
                  || Token <- Tokens,
                     {Line, _, {EndLine, _}, _} <- [ern_lexer:position(Token)],
                     EndLine > Line]).

lines(Formatted) ->
    binary:split(string:trim(Formatted, trailing, "\n"), <<"\n">>, [global]).

dedent(Line, Columns) ->
    case Line of
        <<Pad:Columns/binary, Rest/binary>> ->
            case string:trim(Pad, both, " ") of
                <<>> -> Rest;
                _ -> Line
            end;
        _ -> string:trim(Line, leading, " ")
    end.

indent(_Pad, <<>>) -> <<>>;
indent(Pad, Line) -> <<Pad/binary, Line/binary>>.

%%
%% The source: its lines, its code tokens, its comments
%%

%% The source's lines as the lexer counts them, by number, each a tuple
%% of its characters by column, so that a token's text is cut from its
%% line in time that grows with the token and not with the line.
source_lines(Text) ->
    list_to_tuple([list_to_tuple(Line) || Line <- ern_diagnostic:source_lines(Text)]).

%% The code tokens, each told that the code token before it ended where it
%% did, so that the parser's spans end at code; and the comments and doc
%% blocks, as #trivium{}s, Before columns standing before each line.
split(Tokens, SourceLines, Before) ->
    {CodeTokens, Trivia} = lists:partition(fun(Token) -> not is_trivium(Token) end, Tokens),
    {relink(CodeTokens, {1, 1}), trivia(Trivia, SourceLines, Before)}.

is_trivium({comment, _, _}) -> true;
is_trivium({doc, _, _}) -> true;
is_trivium({module_doc, _, _}) -> true;
is_trivium(_) -> false.

%% Report §2.2, §11.6: the trivia, each comment among a doc block's lines,
%% which the lexer gives after the block, written with the block's lines.
trivia([{Kind, {_, _, {EndLine, _}, _}, _} = Doc | Rest], SourceLines, Before)
  when Kind =:= doc; Kind =:= module_doc ->
    {Among, Later} = lists:splitwith(fun({comment, {Line, _, _, _}, _}) -> Line < EndLine;
                                        (_) -> false
                                     end, Rest),
    [doc_trivium(Doc, Among, SourceLines, Before) | trivia(Later, SourceLines, Before)];
trivia([Comment | Rest], SourceLines, Before) ->
    [trivium(Comment, SourceLines, Before) | trivia(Rest, SourceLines, Before)];
trivia([], _SourceLines, _Before) ->
    [].

relink([Token | Tokens], PreviousEnd) ->
    {Line, Column, End, _} = ern_lexer:position(Token),
    [setelement(2, Token, {Line, Column, End, PreviousEnd}) | relink(Tokens, End)];
relink([], _) ->
    [].

trivium({comment, {Line, Column, {EndLine, _}, _}, Text}, _SourceLines, _Before) ->
    Kind = case Text of <<"/*", _/binary>> -> block; _ -> line end,
    #trivium{kind = Kind, line = Line, column = Column, end_line = EndLine, text = Text}.

%% Report §11.6: a doc block is kept as written, but for where its lines
%% begin, which its examples are measured from, and the blank lines among
%% them, which it loses; a comment among them stays where it is.
doc_trivium({Kind, {Line, Column, {EndLine, _}, _}, DocLines}, Among, SourceLines, Before) ->
    Written = [{{DocLine, DocColumn},
                unicode:characters_to_binary(columns(element(DocLine, SourceLines), DocColumn,
                                                     tuple_size(element(DocLine, SourceLines))))}
               || {DocLine, DocColumn, _} <- DocLines],
    Comments = [{{CommentLine, CommentColumn}, Text}
                || {comment, {CommentLine, CommentColumn, _, _}, Text} <- Among],
    LayoutOf = fun(Indent) ->
                       lists:join(hardline, doc_lines(Kind, Written, Comments, Before + Indent))
               end,
    #trivium{kind = Kind, line = Line, column = Column, end_line = EndLine - 1,
             text = {nesting, LayoutOf}}.

%% A doc block's lines, Written, and the comments among them, in source
%% order, each Ernest example in it, a fenced `ernest` block (report
%% §11.2), laid out, each of its lines measured with the Column columns and
%% the `/// ` or the `//! ` before it (report §11.6); a line outside an
%% example, an example that does not change and one a comment stands
%% among the lines of, which the layout could not keep in its place, as
%% written.
doc_lines(Kind, Written, Comments, Column) ->
    IsExample = fun(Language) -> Language =:= <<"ernest">> end,
    Laying = {fun(Line) -> doc_line(Kind, Line) end, IsExample, Column + 4},
    Parts = ern_parser:fenced([doc_content(Text) || {_, Text} <- Written]),
    Placed = placed_doc(Parts, Written, Comments, Laying),
    lists:append([Lines || {_, Lines} <- lists:merge(Placed, [{Key, [Text]}
                                                             || {Key, Text} <- Comments])]).

%% The parts of a doc block, each with where its first line stands.
placed_doc([#fence{} = Fence | Parts], Written, Comments, Laying) ->
    {Own, Rest} = lists:split(ern_parser:line_count(Fence), Written),
    {First, _} = hd(Own),
    {Last, _} = lists:last(Own),
    Laid = case [Key || {Key, _} <- Comments, Key > First, Key < Last] of
               [] -> [{First, laid_fence(Fence, [Text || {_, Text} <- Own], Laying)}];
               _ -> [{Key, [Text]} || {Key, Text} <- Own]
           end,
    Laid ++ placed_doc(Parts, Rest, Comments, Laying);
placed_doc([_Line | Parts], [{Key, Text} | Rest], Comments, Laying) ->
    [{Key, [Text]} | placed_doc(Parts, Rest, Comments, Laying)];
placed_doc([], [], _Comments, _Laying) ->
    [].

doc_content(<<"/// ", Rest/binary>>) -> Rest;
doc_content(<<"///", Rest/binary>>) -> Rest;
doc_content(<<"//! ", Rest/binary>>) -> Rest;
doc_content(<<"//!", Rest/binary>>) -> Rest.

doc_line(doc, <<>>) -> <<"///">>;
doc_line(doc, Line) -> <<"/// ", Line/binary>>;
doc_line(module_doc, <<>>) -> <<"//!">>;
doc_line(module_doc, Line) -> <<"//! ", Line/binary>>.

code(CodeTokens, SourceLines) ->
    Indexed = lists:zip(lists:seq(1, length(CodeTokens)), CodeTokens),
    #code{tokens = list_to_tuple(CodeTokens),
          texts = list_to_tuple([text(Token, SourceLines) || Token <- CodeTokens]),
          starts = maps:from_list([{{Line, Column}, Index}
                                   || {Index, Token} <- Indexed,
                                      {Line, Column, _, _} <- [ern_lexer:position(Token)]]),
          ends = maps:from_list([{End, Index} || {Index, Token} <- Indexed,
                                                 ern_lexer:symbol(Token) =/= eof,
                                                 {_, _, End, _} <- [ern_lexer:position(Token)]]),
          pairs = pairs(Indexed, [], #{})}.

%% A token's text as written.
text({eof, _}, _SourceLines) ->
    <<>>;
text(Token, SourceLines) ->
    {Line, Column, {EndLine, EndColumn}, _} = ern_lexer:position(Token),
    Chars = case Line =:= EndLine of
                true -> columns(element(Line, SourceLines), Column, EndColumn - 1);
                false ->
                    First = element(Line, SourceLines),
                    [columns(First, Column, tuple_size(First)), $\n,
                     [[tuple_to_list(element(Number, SourceLines)), $\n]
                      || Number <- lists:seq(Line + 1, EndLine - 1)],
                     columns(element(EndLine, SourceLines), 1, EndColumn - 1)]
            end,
    unicode:characters_to_binary(Chars).

%% A line's characters from column From to column To.
columns(Line, From, To) ->
    [element(Column, Line) || Column <- lists:seq(From, To)].

%% Each opening bracket's index mapped to its closing one's.
pairs([], _Open, Acc) ->
    Acc;
pairs([{Index, Token} | Rest], Open, Acc) ->
    Symbol = ern_lexer:symbol(Token),
    case {is_opening(Symbol), is_closing(Symbol)} of
        {true, _} ->
            pairs(Rest, [Index | Open], Acc);
        {_, true} ->
            [Opening | Outer] = Open,
            pairs(Rest, Outer, Acc#{Opening => Index});
        _ -> pairs(Rest, Open, Acc)
    end.

%% Report §2.6: the brackets of the language, each opening one closed by
%% one of these.
is_opening(Symbol) -> lists:member(Symbol, ['(', '#(', '[', '{', '<<']).

is_closing(Symbol) -> lists:member(Symbol, [')', ']', '}', '>>']).

%%
%% Nodes and their tokens
%%

%% The code token the cursor stands at.
next_token(#cursor{index = Index}, Code) -> element(Index, Code#code.tokens).

%% Where a node's first token is, where its span begins: a call, an
%% operator and a selection span from what they apply to, or from their own
%% parenthesis where they stand in one (report §11.5), so that a long chain
%% finds each operand's first token without walking down to it.
first_index(Node, Code) ->
    {Line, Column, _} = ern_ast:span(Node),
    maps:get({Line, Column}, Code#code.starts).

last_index(Node, Code) ->
    {_, _, End} = ern_ast:span(Node),
    maps:get(End, Code#code.ends).

%% Whether parentheses stand around a node: its span runs from the opening
%% one to the closing one (report §11.5).
is_parenthesized(Node, Code) ->
    First = first_index(Node, Code),
    ern_lexer:symbol(element(First, Code#code.tokens)) =:= '('
        andalso maps:get(First, Code#code.pairs) =:= last_index(Node, Code).

%% How a node's first line may end: a block's brace; a brace, for what
%% runs over lines inside braces and may stay on the line before them
%% (report §11.6); or neither.
ending(Node, Code) ->
    case is_parenthesized(Node, Code) of
        true -> other;
        false -> bare_ending(Node, Code)
    end.

bare_ending(#e_block{}, _) -> block;
bare_ending(#e_match{}, _) -> brace;
bare_ending(#e_receive{}, _) -> brace;
bare_ending(#e_lambda{body = Body}, Code) -> braced(Body, Code);
bare_ending(#e_call{pipe = false, args = [_ | _] = Args}, Code) -> braced(lists:last(Args), Code);
bare_ending(#e_constructor{args = {positional, Expr}}, Code) -> braced(Expr, Code);
bare_ending(#e_constructor{args = {named, [_ | _] = FieldSets}}, Code) ->
    braced((lists:last(FieldSets))#field_set.expr, Code);
bare_ending(_, _) -> other.

braced(Node, Code) ->
    case ending(Node, Code) of
        other -> other;
        _ -> brace
    end.

%%
%% The first pass: a template of the layout, in source order
%%

%% A token of the kind Symbol; a word read by its position (report §2.4)
%% is an `ident`.
token(Symbol) -> {token, Symbol}.
token() -> {token, any}.
space() -> <<" ">>.

%% Report §11.6: a module's `use`s each on a line of its own, in the order
%% written, with no blank line between two of them or inside one, and one
%% blank line after the last, as between two declarations.
module(Declarations, Code) ->
    {Uses, Rest} = lists:splitwith(fun(Node) -> is_record(Node, use) end, Declarations),
    UsesTemplate = case Uses of
                       [] -> [];
                       [First | Later] ->
                           [lists:join(hardline, [[token(ident), {tight, target(First)}]
                                                  | [{tight, use(Use)} || Use <- Later]])]
                   end,
    lists:join([hardline, force_blank],
               UsesTemplate ++ [declaration(Declaration, Code) || Declaration <- Rest]).

use(Use) ->
    [token(ident), target(Use)].

%% A `use`'s target, its type names joined by `.`, after the space after
%% `use`.
target(#use{target = Target}) ->
    [space(), lists:join(token('.'), [token(typename) || _ <- Target])].

declaration(#fn_declaration{export = Export, member_of = MemberOf, params = Params,
                            result_type = ResultType, effect = Effect, requirement = Requirement,
                            body = Body}, Code) ->
    [export(Export), token(fn), space(), name(MemberOf),
     head(Params, ResultType, Effect, Requirement, Code), space(), token('='),
     case ending(Body, Code) of
         block -> [space(), expr(Body, Code)];
         _ -> {nest, 4, [hardline, expr(Body, Code)]}
     end];
declaration(#let_declaration{export = Export, annotation = Annotation, body = Body}, Code) ->
    [export(Export), token('let'), space(), token(), annotation(Annotation, Code), space(),
     token('='), {body, expr(Body, Code)}];
declaration(#type_declaration{export = Export, params = Params, constructors = Constructors,
                              derives = Derives},
            Code) ->
    [export(Export), type_declaration(Params, Constructors, Code), derives(Derives)];
declaration(#abstract_declaration{export = Export,
                                  declaration = #type_declaration{params = Params,
                                                                  constructors = Constructors,
                                                                  derives = Derives}},
            Code) ->
    [export(Export), token(abstract), space(), type_declaration(Params, Constructors, Code),
     derives(Derives)];
%% Report §11.6: an alias's body after its `=` stays on its line where it
%% fits, as a `let`'s does; `abstract` before one, which the checker
%% refuses, is laid out as written.
declaration(#alias_declaration{export = Export} = Declaration, Code) ->
    [export(Export), alias_declaration(Declaration, Code)];
declaration(#abstract_declaration{export = Export,
                                  declaration = #alias_declaration{} = Declaration},
            Code) ->
    [export(Export), token(abstract), space(), alias_declaration(Declaration, Code)];
declaration(#foreign_type_declaration{export = Export, params = Params, equality = Equality},
            _Code) ->
    ParamsTemplate = case Params of
                         [] -> [];
                         _ -> bracket(token('('),
                                      [[token() | [token('=') || Written]]
                                       || {_, Written} <- lists:zip(Params, Equality)], ')')
                     end,
    [export(Export), token(foreign), space(), token(type), space(), token(), ParamsTemplate];
declaration(#foreign_fn_declaration{export = Export, member_of = MemberOf, params = Params,
                                    result_type = ResultType, effect = Effect}, Code) ->
    [export(Export), token(foreign), space(), token(fn), space(), name(MemberOf),
     head(Params, ResultType, Effect, [], Code), space(), token('='),
     {nest, 4, [hardline, token(string)]}].

alias_declaration(#alias_declaration{params = Params, body = Body}, Code) ->
    [token(type), space(), token(ident), space(), token(), type_params(Params), space(),
     token('='), {body, type(Body, Code)}].

export(true) -> [token(export), space()];
export(false) -> [].

name(undefined) -> token();
name(_MemberOf) -> [token(), token('.'), token()].

%% Report §11.6: a head's parameters and its result type, which stays on
%% the line of the closing parenthesis where that line fits up to the
%% head's `=`, the type whole, and otherwise begins the next line a step
%% in. The result type stands inside the parameters' bracket, so that the
%% bracket's fit reads it on its line and the parameters break first. A
%% requirement follows the result type on its line, and moves with it. A
%% lambda's line fits with its block's brace, which the lambda's body
%% would otherwise put on the next line (resolve/3's lambda_body).
head(Params, ResultType, Effect, Requirement, Code) ->
    head(Params, ResultType, Effect, Requirement, result, Code).

head(Params, undefined, _Effect, Requirement, _Kind, Code) ->
    [params(Params, [], Code), requirement(Requirement)];
head(Params, ResultType, Effect, Requirement, Kind, Code) ->
    Result = [token(':'), space(), type(ResultType, Code), receiving(Effect, Code),
              requirement(Requirement)],
    params(Params, {Kind, Result}, Code).

params(Params, After, Code) ->
    {bracket, token('('), [param(Param, Code) || Param <- Params], ')', none, After}.

param(#param{pattern = Pattern, annotation = undefined}, Code) ->
    pattern(Pattern, Code);
param(#param{pattern = Pattern, annotation = Annotation}, Code) ->
    [pattern(Pattern, Code), space(), token(':'), space(), type(Annotation, Code)].

%% A function type's result after `->` (report §3.4), which is no head's
%% and stays on its line.
result_type(ResultType, Effect, Code) ->
    [space(), token('->'), space(), type(ResultType, Code), receiving(Effect, Code)].

receiving(undefined, _Code) -> [];
receiving(Effect, Code) -> [space(), token(ident), space(), type(Effect, Code)].

annotation(undefined, _) -> [];
annotation(Annotation, Code) -> [space(), token(':'), space(), type(Annotation, Code)].

%% Report §11.6: a requirement follows the result type on its line, its
%% members a comma and a space apart.
requirement([]) ->
    [];
requirement(Members) ->
    [space(), token(ident), space(),
     lists:join([token(','), space()], [[token(), token('.'), token()] || _ <- Members])].

%% Report §11.6: `derives compare` or `derives equality` follows the last
%% constructor on its line.
derives(undefined) -> [];
derives(_) -> [space(), token(ident), space(), token()].

%% Report §3.5: a type with no constructor ends after its parameters.
type_declaration(Params, Constructors, Code) ->
    case Constructors of
        [] -> [token(type), space(), token(), type_params(Params)];
        _ -> [token(type), space(), token(), type_params(Params), space(), token('='),
              alternatives(Constructors, Code)]
    end.

%% A type's parameters after its name, in a type declaration and in an
%% alias alike, none without their parentheses.
type_params([]) -> [];
type_params(Params) -> bracket(token('('), [token() || _ <- Params], ')').

%% A type of one alternative keeps it on its line; alternatives that run
%% past the line break after the `=` and stand one a line, each further
%% line led by its bar, as a `match`'s clauses do (report §11.6).
alternatives([Constructor], Code) ->
    %% a doc block puts the one alternative on a line of its own, a step in;
    %% one that does not fit breaks after the `=`, as several do, rather than
    %% inside the parentheses of the type's parameters or of its fields
    {if_lead, {nest, 4, [space(), constructor(Constructor, Code)]},
     {alternative, constructor(Constructor, Code)}};
alternatives([Constructor | Constructors], Code) ->
    Bar = {nest, -2, [line, token('|'), space()]},
    {group, {nest, 4, [line, constructor(Constructor, Code)
                       | lists:append([[Bar, constructor(Other, Code)]
                                       || Other <- Constructors])]}}.

constructor(#constructor{fields = none}, _) ->
    token();
constructor(#constructor{fields = {positional, Type}}, Code) ->
    [token(), bracket(token('('), [type(Type, Code)], ')')];
%% report §3.5: several positional fields, which the checker refuses, are
%% laid out as written
constructor(#constructor{fields = {positionals, Types, _}}, Code) ->
    [token(), bracket(token('('), [type(Type, Code) || Type <- Types], ')')];
constructor(#constructor{fields = {named, Fields}}, Code) ->
    [token(),
     bracket(token('('), [[token(), space(), token(':'), space(), type(Annotation, Code)]
                          || #field{annotation = Annotation} <- Fields], ')')].

%% A bracket and its items, which the second pass lays out on one line or
%% one a line, aligned; its hug, which of its items may keep the bracket's
%% line with the brace it opens (report §11.6): the last, else the first,
%% else none. First and Last are the nodes of its first item and its last
%% that may open a brace, none where the item can open none.
bracket(Open, Items, Close) ->
    {bracket, Open, Items, Close, none}.

bracket(Open, Items, Close, First, Last, Code) ->
    Hug = case {opens_brace(Last, Code), opens_brace(First, Code)} of
              {true, _} -> last;
              {false, true} -> first;
              {false, false} -> none
          end,
    {bracket, Open, Items, Close, Hug}.

opens_brace(none, _Code) -> false;
opens_brace(Node, Code) -> ending(Node, Code) =/= other.

first([]) -> none;
first([Node | _]) -> Node.

last([]) -> none;
last(Nodes) -> lists:last(Nodes).

%% Types

type(Type, Code) -> {node, Type, bare_type(Type, Code)}.

bare_type(#t_named{namespace = Namespace, args = []}, _) ->
    [namespace(Namespace), token()];
bare_type(#t_named{namespace = Namespace, args = Args}, Code) ->
    [namespace(Namespace), token(), bracket(token('('), [type(Arg, Code) || Arg <- Args], ')')];
bare_type(#t_var{equality = false}, _) ->
    token();
bare_type(#t_var{equality = true}, _) ->
    [token(), token('=')];
bare_type(#t_tuple{elements = Elements}, Code) ->
    bracket(token('#('), [type(Element, Code) || Element <- Elements], ')');
bare_type(#t_fn{params = Params, result_type = ResultType, effect = Effect}, Code) ->
    [bracket(token('('), [type(Param, Code) || Param <- Params], ')'),
     result_type(ResultType, Effect, Code)].

namespace(Namespace) -> [[token(), token('.')] || _ <- Namespace].

%% Expressions

expr(Expr, Code) -> {node, Expr, bare_expr(Expr, Code)}.

bare_expr(#e_literal{}, _) ->
    token();
bare_expr(#e_interpolation{}, _) ->
    %% report §2.5: an interpolation is one token, its holes written as
    %% they stand in it
    token();
bare_expr(#e_var{namespace = Namespace}, _) ->
    [namespace(Namespace), token()];
bare_expr(#e_constructor{namespace = Namespace, args = none}, _) ->
    [namespace(Namespace), token()];
bare_expr(#e_constructor{namespace = Namespace, args = {positional, Expr}}, Code) ->
    [namespace(Namespace), token(),
     bracket(token('('), [expr(Expr, Code)], ')', Expr, Expr, Code)];
bare_expr(#e_constructor{namespace = Namespace, base = Base, args = {named, FieldSets}}, Code) ->
    Items = [[token('..'), expr(Base, Code)] || Base =/= undefined]
        ++ [field_set(FieldSet, Code) || FieldSet <- FieldSets],
    Exprs = [Expr || #field_set{expr = Expr} <- FieldSets],
    First = case Base of
                undefined -> first(Exprs);
                _ -> none
            end,
    [namespace(Namespace), token(), bracket(token('('), Items, ')', First, last(Exprs), Code)];
bare_expr(#e_tuple{elements = Elements}, Code) ->
    bracket(token('#('), [expr(Element, Code) || Element <- Elements], ')', first(Elements),
            last(Elements), Code);
bare_expr(#e_list{elements = Elements}, Code) ->
    bracket(token('['), [expr(Element, Code) || Element <- Elements], ']', first(Elements),
            last(Elements), Code);
bare_expr(#e_bitstring{segments = Segments}, Code) ->
    bracket(token('<<'), [segment(Segment, Code, fun expr/2) || Segment <- Segments], '>>',
            hugging_segment(first(Segments)), hugging_segment(last(Segments)), Code);
bare_expr(#e_block{statements = Statements}, Code) ->
    braces([statements(Statements, Code), lead_trivia]);
bare_expr(#e_call{pipe = false, callee = Callee, args = Args}, Code) ->
    [expr(Callee, Code), args(Args, Code)];
bare_expr(#e_call{pipe = true} = Call, Code) ->
    {Base, Stages} = pipe_chain(Call, Code, []),
    {group, [expr(Base, Code),
             {nest, 4, [[line, token('|>'), space(), lists:duplicate(Parens, token('(')),
                         expr(Callee, Code), Args, lists:duplicate(Parens, token(')'))]
                        || {Callee, Args, Parens} <- Stages]}]};
bare_expr(#e_selection{expr = Expr}, Code) ->
    [expr(Expr, Code), token('.'), token()];
bare_expr(#e_negation{expr = Expr}, Code) ->
    [token('-'), expr(Expr, Code)];
bare_expr(#e_not{expr = Expr}, Code) ->
    [token('!'), expr(Expr, Code)];
bare_expr(#e_binop{} = Binop, Code) ->
    [First | Rest] = operands(Binop, Code),
    {group, [expr(First, Code),
             {nest, 4, [[line, token(Operator), space(), expr(Operand, Code)]
                        || {Operator, Operand} <- Rest]}]};
bare_expr(#e_lambda{params = Params, result_type = ResultType, effect = Effect, body = Body},
          Code) ->
    Kind = case ending(Body, Code) of
               block -> block_result;
               _ -> result
           end,
    [token(fn), head(Params, ResultType, Effect, [], Kind, Code), space(), token('='),
     {lambda_body, expr(Body, Code)}];
bare_expr(#e_if{} = If, Code) ->
    {group, ladder(If, Code)};
bare_expr(#e_match{scrutinee = Scrutinee, clauses = Clauses}, Code) ->
    [token(match), space(), expr(Scrutinee, Code), space(),
     braces([{clauses, [clause(Clause, Code) || Clause <- Clauses]}, lead_trivia])];
bare_expr(#e_receive{clauses = Clauses, 'after' = After}, Code) ->
    %% report §11.6: a receive's `after` clause is a clause
    Templates = [clause(Clause, Code) || Clause <- Clauses]
        ++ [after_clause(After, Code) || After =/= undefined],
    [token('receive'), space(), braces([{clauses, Templates}, lead_trivia])].

args(Args, Code) ->
    bracket(token('('), [expr(Arg, Code) || Arg <- Args], ')', first(Args), last(Args), Code).

%% Report §5.6: a path's segments, each after its dot; a pun, `=seen`, is
%% written tight, as the report writes it, and so is a field given its own
%% name alone (long_pair/3).
field_set(#field_set{name = Name, path = Segments, expr = Expr} = FieldSet, Code) ->
    Pair = [token(), [[token('.'), token()] || _ <- Segments], space(), token('='), space(),
            expr(Expr, Code)],
    case {is_pun(FieldSet, Code), Segments, Expr} of
        {true, _, _} -> [token('='), token()];
        {false, [], #e_var{namespace = [], name = Name}} -> long_pair(FieldSet, Pair, Code);
        _ -> Pair
    end.

%% Whether a field is a pun, `=seen`, which begins at its `=` (report §5.6,
%% §5.10).
is_pun(Field, Code) ->
    ern_lexer:symbol(element(first_index(Field, Code), Code#code.tokens)) =:= '='.

%% Report §11.6: a field given or matched by its own name alone, `seen =
%% seen`, is written as a pun, `=seen`, where its three tokens stand side by
%% side, the value no parenthesis around it, and the second pass finds no
%% comment within them (pun/3). The parser reads both as one field, so the
%% tree stays.
long_pair(Field, Pair, Code) ->
    First = first_index(Field, Code),
    case last_index(Field, Code) =:= First + 2 of
        true -> {pun, Pair};
        false -> Pair
    end.

%% A block's, a match's and a receive's brace runs over lines.
braces(Inside) ->
    [token('{'), {nest, 4, [hardline, Inside]}, hardline, token('}')].

statements(Statements, Code) ->
    lists:join([token(';'), hardline], [statement(Statement, Code) || Statement <- Statements]).

statement(#binding{pattern = Pattern, annotation = Annotation, expr = Expr}, Code) ->
    [token('let'), space(), pattern(Pattern, Code), annotation(Annotation, Code), space(),
     token(), {body, expr(Expr, Code)}];
statement(#fn_declaration{} = Declaration, Code) ->
    declaration(Declaration, Code);
statement(Expr, Code) ->
    expr(Expr, Code).

%% Report §11.6: the value of a bitstring's first or last segment, which
%% may open a brace that keeps the segments on the bracket's line, but
%% where a size or a type follows it, which goes on past the brace.
hugging_segment(#bit_segment{value = Value, specs = []}) -> Value;
hugging_segment(_) -> none.

segment(#bit_segment{value = Value, specs = []}, Code, TemplateOf) ->
    TemplateOf(Value, Code);
segment(#bit_segment{value = Value, specs = Specs}, Code, TemplateOf) ->
    [TemplateOf(Value, Code), token(':'),
     lists:join(token('-'), [spec(Spec, Code) || Spec <- Specs])].

spec({size, Expr}, Code) -> [token(), token('('), expr(Expr, Code), token(')')];
spec(_, _) -> token().

%% `x |> f(a) |> g`: the first operand, then each callee with the
%% arguments after the first, where the call has its parentheses, and the
%% parentheses around the stage, `x |> (f(a))`.
pipe_chain(#e_call{pipe = true, callee = Callee, args = [Piped | Rest]} = Call, Code, Acc) ->
    Args = case bracketed(Call, Callee, Code) of
               true -> args(Rest, Code);
               false -> []
           end,
    Stages = [{Callee, Args, stage_parens(Call, Piped, Code)} | Acc],
    case Piped of
        #e_call{pipe = true} ->
            case is_parenthesized(Piped, Code) of
                false -> pipe_chain(Piped, Code, Stages);
                true -> {Piped, Stages}
            end;
        _ -> {Piped, Stages}
    end.

%% How many parentheses a stage is written in, which make no node: those
%% that open after its `|>` and close where its call ends (report §5.7).
stage_parens(Call, Piped, Code) ->
    stage_parens(last_index(Piped, Code) + 2, last_index(Call, Code), Code, 0).

stage_parens(Index, Close, Code, Count) ->
    IsOwn = ern_lexer:symbol(element(Index, Code#code.tokens)) =:= '('
        andalso maps:get(Index, Code#code.pairs) =:= Close,
    case IsOwn of
        true -> stage_parens(Index + 1, Close - 1, Code, Count + 1);
        false -> Count
    end.

bracketed(Call, Callee, Code) ->
    Next = last_index(Callee, Code) + 1,
    Next =< last_index(Call, Code)
        andalso ern_lexer:symbol(element(Next, Code#code.tokens)) =:= '('.

%% A chain of one operator, written as one: `a <> b <> c` breaks before
%% every `<>` or none. `::` groups to the right, every other to the left,
%% whose chain is gathered from its last operand back to its first.
operands(#e_binop{operator = '::', left = Left, right = Right}, Code) ->
    [Left | right_chain(Right, Code)];
operands(#e_binop{operator = Operator, left = Left, right = Right}, Code) ->
    left_chain(Left, Operator, Code, [{Operator, Right}]).

left_chain(#e_binop{operator = Operator, left = Left, right = Right} = Node, Operator, Code,
           Acc) ->
    case is_parenthesized(Node, Code) of
        false -> left_chain(Left, Operator, Code, [{Operator, Right} | Acc]);
        true -> [Node | Acc]
    end;
left_chain(Node, _, _, Acc) ->
    [Node | Acc].

right_chain(#e_binop{operator = '::', left = Left, right = Right} = Node, Code) ->
    case is_parenthesized(Node, Code) of
        false -> [{'::', Left} | right_chain(Right, Code)];
        true -> [{'::', Node}]
    end;
right_chain(Node, _) ->
    [{'::', Node}].

%% An `if` on one line, or broken at every `then` and `else`, an `else
%% if` continuing the ladder; a block, or a branch whose first line ends
%% in a brace, stays beside its `then` or `else` (report §11.6).
ladder(#e_if{condition = Condition, then_branch = ThenBranch, else_branch = ElseBranch}, Code) ->
    Then = case ending(ThenBranch, Code) of
               block -> [space(), expr(ThenBranch, Code), space()];
               brace -> {hug_then, expr(ThenBranch, Code)};
               other -> [{nest, 4, [line, expr(ThenBranch, Code)]}, line]
           end,
    [token('if'), space(), expr(Condition, Code), space(), token(then), Then, token('else'),
     else_branch(ElseBranch, Code)].

else_branch(#e_if{} = ElseBranch, Code) ->
    case is_parenthesized(ElseBranch, Code) of
        false -> [space(), ladder(ElseBranch, Code)];
        true -> {nest, 4, [line, expr(ElseBranch, Code)]}
    end;
else_branch(ElseBranch, Code) ->
    case ending(ElseBranch, Code) of
        block -> [space(), expr(ElseBranch, Code)];
        brace -> {hug_else, expr(ElseBranch, Code)};
        other -> {nest, 4, [line, expr(ElseBranch, Code)]}
    end.

%% A clause: its head up to its `->`, its body, and whether the body is a
%% block, whose brace stays on the arrow's line (report §11.6).
clause(#clause{pattern = Pattern, guard = Guard, body = Body}, Code) ->
    When = case Guard of
               undefined -> [];
               _ -> [space(), token('when'), space(), expr(Guard, Code)]
           end,
    {[pattern(Pattern, Code), When, space(), token('->')], expr(Body, Code),
     ending(Body, Code) =:= block}.

after_clause(#after_clause{timeout = Timeout, body = Body}, Code) ->
    {[token('after'), space(), expr(Timeout, Code), space(), token('->')], expr(Body, Code),
     ending(Body, Code) =:= block}.

%% Patterns. Report §5.10, §11.6: a pattern's parentheses stay as written,
%% and, as an expression's, make no node, so the second pass finds them.

pattern(Pattern, Code) -> {node, Pattern, bare_pattern(Pattern, Code)}.

bare_pattern(#p_wildcard{}, _) ->
    token();
bare_pattern(#p_var{}, _) ->
    token();
bare_pattern(#p_literal{} = Literal, Code) ->
    case ern_lexer:symbol(element(bare_first_index(Literal, Code), Code#code.tokens)) of
        '-' -> [token('-'), token()];
        _ -> token()
    end;
bare_pattern(#p_constructor{namespace = Namespace, args = none}, _) ->
    [namespace(Namespace), token()];
bare_pattern(#p_constructor{namespace = Namespace, args = {named, []}}, _) ->
    [namespace(Namespace), token(), token('('), token(')')];
bare_pattern(#p_constructor{namespace = Namespace, args = {named, FieldPatterns}}, Code) ->
    [namespace(Namespace), token(),
     bracket(token('('), [field_pattern(FieldPattern, Code) || FieldPattern <- FieldPatterns],
             ')')];
bare_pattern(#p_constructor{namespace = Namespace, args = {positional, Pattern}}, Code) ->
    [namespace(Namespace), token(), bracket(token('('), [pattern(Pattern, Code)], ')')];
%% report §5.10: several patterns naming no field, which the checker
%% refuses, are laid out as written
bare_pattern(#p_constructor{namespace = Namespace, args = {positionals, Patterns}}, Code) ->
    [namespace(Namespace), token(),
     bracket(token('('), [pattern(Pattern, Code) || Pattern <- Patterns], ')')];
bare_pattern(#p_tuple{elements = Elements}, Code) ->
    bracket(token('#('), [pattern(Element, Code) || Element <- Elements], ')');
bare_pattern(#p_list{elements = Elements}, Code) ->
    bracket(token('['), [pattern(Element, Code) || Element <- Elements], ']');
bare_pattern(#p_cons{head = Head, tail = Tail}, Code) ->
    [pattern(Head, Code), space(), token('::'), space(), pattern(Tail, Code)];
bare_pattern(#p_as{pattern = Pattern}, Code) ->
    [pattern(Pattern, Code), space(), token(as), space(), token()];
bare_pattern(#p_or{alternatives = Alternatives}, Code) ->
    lists:join([space(), token('or'), space()],
               [pattern(Alternative, Code) || Alternative <- Alternatives]);
bare_pattern(#p_bitstring{segments = Segments}, Code) ->
    bracket(token('<<'), [segment(Segment, Code, fun pattern/2) || Segment <- Segments], '>>').

%% A node's first token inside the parentheses its span holds.
bare_first_index(Node, Code) ->
    inside(first_index(Node, Code), last_index(Node, Code), Code).

inside(First, Last, Code) ->
    IsOwn = ern_lexer:symbol(element(First, Code#code.tokens)) =:= '('
        andalso maps:get(First, Code#code.pairs) =:= Last,
    case IsOwn of
        true -> inside(First + 1, Last - 1, Code);
        false -> First
    end.

%% Report §5.10: a pun, `=seen`, is written tight, as in a construction,
%% and so is a field that binds a variable of its own name (long_pair/3).
field_pattern(#field_pattern{name = Name, pattern = Pattern} = FieldPattern, Code) ->
    Pair = [token(), space(), token('='), space(), pattern(Pattern, Code)],
    case {is_pun(FieldPattern, Code), Pattern} of
        {true, _} -> [token('='), token()];
        {false, #p_var{name = Name}} -> long_pair(FieldPattern, Pair, Code);
        _ -> Pair
    end.

%%
%% The second pass: the template in source order, with the tokens' text
%%

resolve(Template, _Code, Cursor) when is_binary(Template) ->
    {Template, Cursor};
resolve(Template, Code, Cursor) when is_list(Template) ->
    lists:mapfoldl(fun(Part, PartCursor) -> resolve(Part, Code, PartCursor) end, Cursor,
                   Template);
resolve(Template, _Code, Cursor)
  when Template =:= line; Template =:= hardline; Template =:= blank ->
    {Template, Cursor};
resolve(force_blank, _Code, Cursor) ->
    {[], Cursor#cursor{force_blank = true}};
resolve({tight, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor#cursor{tight = true}),
    {Layout, Cursor1#cursor{tight = false}};
resolve(lead_trivia, Code, Cursor) ->
    lead_trivia(Cursor, Code);
resolve({nest, More, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{nest, More, Layout}, Cursor1};
resolve({group, Template}, Code, Cursor) ->
    %% the comments on lines before a group's first token stand before the
    %% group, which they would otherwise break
    {Lead, Cursor1} = case leading_break(Template) of
                          true -> {[], Cursor};
                          false -> lead_trivia(Cursor, Code)
                      end,
    {Layout, Cursor2} = resolve(Template, Code, Cursor1),
    {[Lead, {group, Layout}], Cursor2};
resolve({token, Expected}, Code, Cursor) ->
    consume(Expected, Code, Cursor);
resolve({if_lead, WithLead, Without}, Code, Cursor) ->
    {NextLine, NextColumn, _, _} = ern_lexer:position(next_token(Cursor, Code)),
    case Cursor#cursor.trivia of
        [#trivium{line = Line, column = Column} | _] when {Line, Column} < {NextLine, NextColumn} ->
            resolve(WithLead, Code, Cursor);
        _ ->
            resolve(Without, Code, Cursor)
    end;
resolve({node, Node, Template}, Code, Cursor) ->
    parens(Node, Template, Code, Cursor);
resolve({bracket, Open, Items, Close, Hug}, Code, Cursor) ->
    items(Open, Items, Close, Hug, [], Code, Cursor);
resolve({bracket, Open, Items, Close, Hug, After}, Code, Cursor) ->
    items(Open, Items, Close, Hug, After, Code, Cursor);
resolve({clauses, [First | Rest]}, Code, Cursor) ->
    {FirstParts, Cursor1} = clause_parts(First, Code, Cursor),
    {Barred, Cursor2} = lists:mapfoldl(fun(Clause, Acc) -> barred_parts(Clause, Code, Acc) end,
                                       Cursor1, Rest),
    {{choice, clauses, clauses_placed(FirstParts, Barred, table),
      clauses_placed(FirstParts, Barred, down)}, Cursor2};
%% Report §11.6: the body after a `let`'s `=` or `<-` stays on its line
%% whole or up to a brace or a `then` that ends its first line, and the
%% body after a lambda's `=` whole or up to a brace alone; otherwise each
%% begins the next line.
resolve({body, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, body, [space(), Layout], {nest, 4, [hardline, Layout]}}, Cursor1};
resolve({lambda_body, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, lambda_body, [space(), Layout], {nest, 4, [hardline, Layout]}}, Cursor1};
%% Report §11.6: a head's result type stays on the line of the closing
%% parenthesis, whole, where that line fits up to the head's `=`, and
%% otherwise begins the next line, a step in, opening with its `:`.
resolve({Kind, Template}, Code, Cursor) when Kind =:= result; Kind =:= block_result ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, Kind, [space(), Layout], {nest, 4, [hardline, Layout]}}, Cursor1};
resolve({alternative, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, alternative, [space(), Layout], {nest, 4, [hardline, Layout]}}, Cursor1};
resolve({hug_then, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, branch, [space(), Layout, space()], [{nest, 4, [line, Layout]}, line]}, Cursor1};
resolve({pun, Pair}, Code, Cursor) ->
    pun(Pair, Code, Cursor);
resolve({hug_else, Template}, Code, Cursor) ->
    {Layout, Cursor1} = resolve(Template, Code, Cursor),
    {{choice, branch, [space(), Layout], {nest, 4, [line, Layout]}}, Cursor1}.

%% Report §11.6: a field given or matched by its own name alone, its name,
%% its `=` and its value, written as a pun, `=seen`, with the comments
%% before its name and those after its value on their line; one with a
%% comment within it is written as it was.
pun(Pair, Code, #cursor{index = Index, trivia = Trivia} = Cursor) ->
    {Line, Column, _, _} = ern_lexer:position(element(Index, Code#code.tokens)),
    {ValueLine, ValueColumn, {EndLine, _}, _} =
        ern_lexer:position(element(Index + 2, Code#code.tokens)),
    Within = [Trivium || #trivium{line = TriviumLine, column = TriviumColumn} = Trivium <- Trivia,
                         {TriviumLine, TriviumColumn} > {Line, Column},
                         {TriviumLine, TriviumColumn} < {ValueLine, ValueColumn}],
    case Within of
        [_ | _] ->
            resolve(Pair, Code, Cursor);
        [] ->
            {Lead, Cursor1} = lead_trivia(Cursor, Code),
            Blank = blank_before(Cursor1, Line, ident),
            Cursor2 = Cursor1#cursor{index = Index + 3, last_line = EndLine, previous = ident,
                                     force_blank = false, after_doc = false,
                                     comment_above = false},
            {Trailing, Cursor3} = trailing(Cursor2, Code, EndLine),
            {[Lead, Blank, <<"=">>, element(Index, Code#code.texts), Trailing], Cursor3}
    end.

%% A clause's head and body resolved, beside whether its body is a block;
%% a further clause's beside the bar that leads it.
clause_parts({Head, Body, IsBlock}, Code, Cursor) ->
    {HeadLayout, Cursor1} = resolve(Head, Code, Cursor),
    {BodyLayout, Cursor2} = resolve(Body, Code, Cursor1),
    {{HeadLayout, BodyLayout, IsBlock}, Cursor2}.

barred_parts(Clause, Code, Cursor) ->
    {Bar, Cursor1} = consume('|', Code, Cursor),
    {Parts, Cursor2} = clause_parts(Clause, Code, Cursor1),
    {{Bar, Parts}, Cursor2}.

%% Report §11.6: each clause on a line of its own, a further one led by its
%% bar two columns to the left; as a table, every body whole on its arrow's
%% line, or every body down, beginning the line after its arrow a step in
%% from the clause's line, a block opening its brace on the arrow's line.
clauses_placed(First, Barred, Placement) ->
    [clause_placed(First, Placement)
     | [{nest, -2, [hardline, Bar, space(), {nest, 2, clause_placed(Parts, Placement)}]}
        || {Bar, Parts} <- Barred]].

clause_placed({Head, Body, _IsBlock}, table) -> [Head, space(), {whole, Body}];
clause_placed({Head, Body, true}, down) -> [Head, space(), Body];
clause_placed({Head, Body, false}, down) -> [Head, {nest, 4, [hardline, Body]}].

%% Whether a template begins with a line break.
leading_break(Template) when Template =:= line; Template =:= hardline ->
    true;
leading_break([Head | _]) -> leading_break(Head);
leading_break({nest, _, Template}) -> leading_break(Template);
leading_break(_) -> false.

%% A node's own parentheses, the outermost closing where its span ends.
parens(Node, Template, Code, Cursor) ->
    {Opens, Cursor1} = opens(last_index(Node, Code), Code, Cursor, []),
    {Layout, Cursor2} = resolve(Template, Code, Cursor1),
    {Closes, Cursor3} = lists:mapfoldl(fun(_, Acc) -> consume(')', Code, Acc) end, Cursor2,
                                       Opens),
    case Opens of
        [] -> {Layout, Cursor2};
        _ -> {[lists:reverse(Opens), {align, Layout}, Closes], Cursor3}
    end.

opens(Last, Code, #cursor{index = Index} = Cursor, Acc) ->
    IsOwn = ern_lexer:symbol(next_token(Cursor, Code)) =:= '('
        andalso maps:get(Index, Code#code.pairs) =:= Last,
    case IsOwn of
        true ->
            {Layout, Cursor1} = consume('(', Code, Cursor),
            opens(Last - 1, Code, Cursor1, [Layout | Acc]);
        false -> {Acc, Cursor}
    end.

%% A bracket on one line when it fits, else its first item on the
%% bracket's line and each further one on a line of its own under it; a
%% last item that opens a brace may keep the items on the bracket's line,
%% and a first one that does, the items after it on the line of its
%% closing brace (report §11.6). What stands After the closing bracket, a
%% head's result type, is laid out inside the bracket, which its fit
%% counts.
items(Open, [], Close, _Hug, After, Code, Cursor) ->
    {OpenLayout, Cursor1} = resolve(Open, Code, Cursor),
    {Lead, Cursor2} = lead_trivia(Cursor1, Code),
    {CloseLayout, Cursor3} = consume(Close, Code, Cursor2),
    {AfterLayout, Cursor4} = resolve(After, Code, Cursor3),
    {[OpenLayout, Lead, CloseLayout, AfterLayout], Cursor4};
items(Open, [First | Rest], Close, Hug, After, Code, Cursor) ->
    {Before, Cursor1} = lead_trivia(Cursor, Code),
    {OpenLayout, Cursor2} = resolve(Open, Code, Cursor1),
    %% a comment the bracket's line ends in, after the bracket, is the
    %% bracket's trailing comment and ends its line, a block comment as a
    %% line comment does
    {NextLine, _, _, _} = ern_lexer:position(next_token(Cursor2, Code)),
    EndsInComment = case Cursor2#cursor.previous of
                        line -> true;
                        block -> NextLine > Cursor2#cursor.last_line;
                        _ -> false
                    end,
    {Above, Cursor3} = lead_trivia(Cursor2, Code),
    {FirstItem, Cursor4} = resolve(First, Code, Cursor3),
    FirstLayout = [Above, FirstItem],
    {Pairs, Cursor5} = lists:mapfoldl(fun(Item, Acc) -> comma_and_item(Item, Code, Acc) end,
                                      Cursor4, Rest),
    {Lead, Cursor6} = lead_trivia(Cursor5, Code),
    {CloseLayout, Cursor7} = consume(Close, Code, Cursor6),
    {AfterLayout, Cursor8} = resolve(After, Code, Cursor7),
    Closed = [CloseLayout, AfterLayout],
    Following = [[[Comma, space(), Layout] || {Comma, Layout} <- Pairs], Lead, Closed],
    Items = [FirstLayout, [[Comma, line, Layout] || {Comma, Layout} <- Pairs], Lead],
    Broken = {bracket, [OpenLayout, {align, Items}, Closed]},
    Laid = case {Pairs, Hug} of
               %% a comment or a doc block before the first item puts it on a
               %% line of its own, and the items a step in
               _ when Above =/= []; EndsInComment ->
                   {bracket, [OpenLayout, {nest, 4, [hardline | Items]}, Closed]};
               {[], none} -> [OpenLayout, {align, [FirstLayout, Lead]}, Closed];
               {[], _} -> [OpenLayout, FirstLayout, Lead, Closed];
               {_, none} -> Broken;
               {_, last} ->
                   {choice, hug, [OpenLayout, FirstLayout, Following], Broken};
               {_, first} ->
                   {hug_first, [OpenLayout, FirstLayout], Following, Broken}
           end,
    {[Before, Laid], Cursor8}.

%% An item after the first, with the comma before it.
comma_and_item(Item, Code, Cursor) ->
    {Comma, Cursor1} = consume(',', Code, Cursor),
    {Layout, Cursor2} = resolve(Item, Code, Cursor1),
    {{Comma, Layout}, Cursor2}.

%% The next code token, with the comments on lines of their own before
%% it and those after it on its line. A blank line in the source before a
%% token or a comment is kept, but not after an opening bracket or before
%% a closing one, and one comes before a declaration after the first.
consume(Expected, Code, Cursor) ->
    Token = next_token(Cursor, Code),
    case {Expected, ern_lexer:symbol(Token)} of
        {any, _} -> ok;
        {Symbol, Symbol} -> ok;
        _ -> error({formatter_expected, Expected, Token})
    end,
    {Lead, Cursor1} = lead_trivia(Cursor, Code),
    {Line, _, {EndLine, _}, _} = ern_lexer:position(Token),
    Blank = blank_before(Cursor1, Line, ern_lexer:symbol(Token)),
    Cursor2 = Cursor1#cursor{index = Cursor1#cursor.index + 1, last_line = EndLine,
                             previous = ern_lexer:symbol(Token), force_blank = false,
                             after_doc = false, comment_above = false},
    {Trailing, Cursor3} = trailing(Cursor2, Code, EndLine),
    {[Lead, Blank, element(Cursor#cursor.index, Code#code.texts), Trailing], Cursor3}.

lead_trivia(#cursor{trivia = [#trivium{kind = Kind, line = Line, column = Column,
                                       end_line = EndLine, text = Text} | Rest]} = Cursor,
            Code) ->
    {NextLine, NextColumn, _, _} = ern_lexer:position(next_token(Cursor, Code)),
    case {Line, Column} < {NextLine, NextColumn} of
        true ->
            %% comments directly under a declaration, with a blank line after
            %% them, are the declaration's, and the blank line between two
            %% declarations comes after them; a doc block is what follows it,
            %% and the module's doc block stands with a blank line after it
            IsDoc = Kind =:= doc orelse Kind =:= module_doc,
            Stays = Cursor#cursor.force_blank andalso not IsDoc
                andalso Cursor#cursor.previous =/= module_doc
                andalso ends_before_gap(Cursor#cursor.last_line, Cursor#cursor.trivia,
                                        {NextLine, NextColumn}, true),
            %% report §11.6: a comment above a doc block stands one blank
            %% line apart from it
            Blank = case {Stays, IsDoc andalso Cursor#cursor.comment_above} of
                        {true, _} -> [];
                        {false, true} -> blank;
                        {false, false} -> blank_before(Cursor, Line, none)
                    end,
            Cursor1 = Cursor#cursor{trivia = Rest, last_line = EndLine, previous = Kind,
                                    force_blank = Stays orelse Kind =:= module_doc,
                                    after_doc = Kind =:= doc
                                                orelse (Cursor#cursor.after_doc
                                                        andalso not IsDoc),
                                    comment_above = not IsDoc},
            {More, Cursor2} = lead_trivia(Cursor1, Code),
            {[hardline, Blank, Text, hardline, More], Cursor2};
        false -> {[], Cursor}
    end;
lead_trivia(Cursor, _Code) ->
    {[], Cursor}.

%% Whether the comments before Next begin on the line after Last, each on
%% the line after the one before, and a blank line follows them.
ends_before_gap(Last, [#trivium{line = Line, column = Column, end_line = EndLine} | Rest], Next,
                IsFirst)
  when {Line, Column} < Next ->
    case Line - Last =< 1 of
        true -> ends_before_gap(EndLine, Rest, Next, false);
        false -> not IsFirst
    end;
ends_before_gap(Last, _, {NextLine, _}, IsFirst) ->
    not IsFirst andalso NextLine - Last >= 2.

%% Comments that begin on the line a token ended on, before the next
%% token: a line comment ends the line, a block comment need not, and is
%% kept apart by a space from a token after it on its line but a closing
%% bracket or a separator, and from the token before it but an opening
%% bracket.
trailing(#cursor{trivia = [#trivium{kind = Kind, line = Line, column = Column,
                                    end_line = EndLine, text = Text} | Rest]} = Cursor,
         Code, TokenLine)
  when Line =:= TokenLine, Kind =/= doc, Kind =/= module_doc ->
    Next = next_token(Cursor, Code),
    {NextLine, NextColumn, _, _} = ern_lexer:position(Next),
    case {Line, Column} < {NextLine, NextColumn} of
        true ->
            NextSymbol = ern_lexer:symbol(Next),
            Apart = NextLine =:= EndLine andalso not is_closing(NextSymbol)
                andalso NextSymbol =/= ',' andalso NextSymbol =/= ';',
            Opened = is_opening(Cursor#cursor.previous),
            %% the space after a block comment is one with a space the
            %% layout puts there (ern_pretty)
            Before = case Opened of
                         true -> [];
                         false -> [space()]
                     end,
            Comment = case {Kind, Apart} of
                          {line, _} -> {suffix, <<" ", Text/binary>>};
                          {block, true} -> [Before, Text, space()];
                          {block, false} -> [Before, Text]
                      end,
            {More, Cursor1} = trailing(Cursor#cursor{trivia = Rest, last_line = EndLine,
                                                     previous = Kind}, Code, EndLine),
            {[Comment, More], Cursor1};
        false -> {[], Cursor}
    end;
trailing(Cursor, _Code, _TokenLine) ->
    {[], Cursor}.

blank_before(#cursor{force_blank = true}, _Line, _Symbol) ->
    blank;
blank_before(#cursor{tight = true}, _Line, _Symbol) ->
    [];
blank_before(#cursor{after_doc = true}, _Line, _Symbol) ->
    %% report §11.6: a doc block stands directly above what it documents,
    %% a comment between them where it stands
    [];
blank_before(#cursor{last_line = Last, previous = Previous}, Line, Symbol) ->
    case Last > 0 andalso Line - Last >= 2 andalso not is_opening(Previous)
        andalso not is_closing(Symbol) of
        true -> blank;
        false -> []
    end.
