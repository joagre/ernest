%% The tools' one helper, the lexemes of source text as the tools written in
%% Ernest read them: Ernest's by the toolchain's own lexer (report §2), for
%% tools/site/code_block.ern, which colors code as `ern` reads it, and for
%% tools/clones.ern; a module's doc block as the lexer reads it, for
%% tools/site/examples.ern, and a source's doc blocks, for tools/words.ern;
%% and Erlang's by the host's erl_scan, for tools/clones.ern. A token is a
%% host term no Ernest type describes, a tuple of two or of three by the
%% token, so each is given as an Ernest value (report §12.2), `Some` of the
%% tokens, or `None` where the lexer refuses the text. A name is read with
%% `no_new_names`, since no tool reads a token's name.
-module(ern_lexemes).

-export([lexed/1, module_doc/1, doc_blocks/1, ernest_tokens/1, erlang_tokens/1]).

%% A lexeme as tools/site/code_block.ern declares it: Lexeme(kind, at, end),
%% at and end each Position(line, column), the end the column after the
%% token's last character, both counted as report §11.5 counts them.
-type position() :: {'Position', pos_integer(), pos_integer()}.
-type lexeme() :: {'Lexeme', atom(), position(), position()}.

%% A token as tools/clones.ern declares it: Token(category, line), the
%% category the lexer's own, `ident` or `(`, and the line its first
%% character stands on.
-type token() :: {'Token', binary(), pos_integer()}.

%% Ernest's lexemes with their comments, for the site, in the order they
%% stand: a doc block's are its lines, each to its line's end, since
%% blank lines and comments may stand among them (report §2.2).
-spec lexed(unicode:unicode_binary()) -> {'Some', [lexeme()]} | 'None'.
lexed(Code) ->
    case ern_lexer:tokenize(Code, [comments, no_new_names]) of
        {ok, Tokens} -> {'Some', lists:keysort(3, [Lexeme || Token <- Tokens,
                                                         element(1, Token) =/= eof,
                                                         Lexeme <- lexemes(Token)])};
        {error, _} -> 'None'
    end.

lexemes({Kind, _, DocLines}) when Kind =:= doc; Kind =:= module_doc ->
    [{'Lexeme', 'DocBlock', {'Position', Line, Column}, {'Position', Line + 1, 1}}
     || {Line, Column, _} <- DocLines];
lexemes(Token) ->
    [lexeme(Token)].

lexeme(Token) ->
    {Line, Column, {EndLine, EndColumn}, _} = element(2, Token),
    {'Lexeme', kind(Token), {'Position', Line, Column}, {'Position', EndLine, EndColumn}}.

%% The lexer's category, a constructor of the site's Kind, an
%% interpolation a string whole, holes and all, as the editor colors it
%% (report §2.5); a symbol spelled with letters is a reserved word (report
%% §2.4), any other an operator or a delimiter (report §2.6).
kind({int, _, _}) -> 'IntLiteral';
kind({float, _, _}) -> 'FloatLiteral';
kind({char, _, _}) -> 'CharLiteral';
kind({string, _, _}) -> 'StringLiteral';
kind({interpolation, _, _}) -> 'StringLiteral';
kind({bool, _, _}) -> 'BoolLiteral';
kind({ident, _, _}) -> 'Name';
kind({typename, _, _}) -> 'TypeName';
kind({comment, _, _}) -> 'Comment';
kind({Symbol, _}) ->
    case atom_to_list(Symbol) of
        [First | _] when First >= $a, First =< $z -> 'Reserved';
        _ -> 'Symbol'
    end.

%% A module's doc block as tools/site/examples.ern declares it:
%% ModuleDoc(text, following), its text as report §2.2 reads it, its lines
%% joined by line feeds, and the line after its last. `None` where the
%% code's first token is no module's doc block, or the lexer refuses the
%% code.
-spec module_doc(unicode:unicode_binary()) ->
          {'Some', {'ModuleDoc', unicode:unicode_binary(), pos_integer()}} | 'None'.
module_doc(Code) ->
    case ern_lexer:tokenize(Code, [no_new_names]) of
        {ok, [{module_doc, {_, _, {Following, _}, _}, DocLines} | _]} ->
            {'Some', {'ModuleDoc', ern_lexer:doc_text(DocLines), Following}};
        _ -> 'None'
    end.

%% A source's doc blocks as tools/words.ern declares them, its `///`
%% blocks and its `//!` block in the order they stand, each its lines as
%% report §2.2 reads them, whatever blank lines and comments stand among
%% them: each line's number in the source and its text, without its `///`
%% or its `//!` and the one space after it. `None` where the lexer refuses
%% the code.
-spec doc_blocks(unicode:unicode_binary()) ->
          {'Some', [[{pos_integer(), unicode:unicode_binary()}]]} | 'None'.
doc_blocks(Code) ->
    case ern_lexer:tokenize(Code, [no_new_names]) of
        {ok, Tokens} -> {'Some', [[{Line, Text} || {Line, _, Text} <- DocLines]
                                  || {Kind, _, DocLines} <- Tokens,
                                     Kind =:= doc orelse Kind =:= module_doc]};
        {error, _} -> 'None'
    end.

%% Ernest's tokens, a doc block's among them and no comment's.
-spec ernest_tokens(unicode:unicode_binary()) -> {'Some', [token()]} | 'None'.
ernest_tokens(Code) ->
    case ern_lexer:tokenize(Code, [no_new_names]) of
        {ok, Tokens} -> {'Some', [token(element(1, Token), element(1, element(2, Token)))
                                  || Token <- Tokens, element(1, Token) =/= eof]};
        {error, _} -> 'None'
    end.

%% Erlang's tokens as the host's scanner reads them, with no comment's.
-spec erlang_tokens(unicode:unicode_binary()) -> {'Some', [token()]} | 'None'.
erlang_tokens(Code) ->
    try erl_scan:string(unicode:characters_to_list(Code)) of
        {ok, Tokens, _} -> {'Some', [token(element(1, Token), erl_anno:line(element(2, Token)))
                                     || Token <- Tokens]};
        {error, _, _} -> 'None'
    catch
        error:badarg -> 'None'
    end.

token(Category, Line) ->
    {'Token', atom_to_binary(Category), Line}.
