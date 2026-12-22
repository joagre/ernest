%% Report §4.2, §11.1: the one mapping between a path's components and a
%% namespace's segments, both ways, which the build, the emitter and the
%% shell share. A component is words joined by single `_`, a word a
%% lowercase letter then lowercase letters and digits; its segment is each
%% word with its first letter uppercased and the `_` dropped. A word begins
%% with a letter, so a segment's words begin at its uppercase letters and
%% the mapping is one-to-one: `ordered_set` is `OrderedSet` and nothing else.
%% Also a qualified name as the source writes it, which every stage prints,
%% and a name of the host's as the host writes it.
-module(ern_namespace).

-export([is_component/1, segment/1, component/1, namespace/1, module_path/1, path/1,
         erlang_module/1, erlang_module_text/1, host_name_limit/0, host_name_text/2,
         host_function_text/3, atom_text/1, unquoted_atom/1, text/1, printed_segment_text/1,
         printed_segments/1, site_text/2, text_segments/1, text_segment/1]).

%% Whether a path component has the shape §11.1 asks of a module's file.
-spec is_component(string()) -> boolean().
is_component(Component) ->
    lists:all(fun is_word/1, string:split(Component, "_", all)).

is_word([First | Rest]) when First >= $a, First =< $z ->
    lists:all(fun is_lower_or_digit/1, Rest);
is_word(_) ->
    false.

is_lower_or_digit(Char) ->
    (Char >= $a andalso Char =< $z) orelse (Char >= $0 andalso Char =< $9).

%% The namespace segment a component names, or error where it is no
%% component.
-spec segment(string()) -> {ok, string()} | error.
segment(Component) ->
    case is_component(Component) of
        true -> {ok, lists:append([string:titlecase(Word)
                                   || Word <- string:split(Component, "_", all)])};
        false -> error
    end.

%% The component a namespace segment names, or error where the segment is
%% not words each beginning with an uppercase letter, the image of a
%% component.
-spec component(string()) -> {ok, string()} | error.
component(Segment) ->
    case words(Segment) of
        error -> error;
        Words -> {ok, lists:flatten(lists:join("_", [string:lowercase(Word) || Word <- Words]))}
    end.

%% A segment's words, each begun by an uppercase letter and continued by
%% lowercase letters and digits; error where a character is anything else
%% or the segment does not begin with an uppercase letter.
words([First | Rest]) when First >= $A, First =< $Z ->
    words(Rest, [First], []);
words(_) ->
    error.

words([], Word, Acc) ->
    lists:reverse([lists:reverse(Word) | Acc]);
words([Char | Rest], Word, Acc) when Char >= $A, Char =< $Z ->
    words(Rest, [Char], [lists:reverse(Word) | Acc]);
words([Char | Rest], Word, Acc) when Char >= $a, Char =< $z; Char >= $0, Char =< $9 ->
    words(Rest, [Char | Word], Acc);
words(_, _, _) ->
    error.

%% Report §4.2: the namespace a path's components name. A component that is
%% no module's, as the shell's own `$input` is, keeps its spelling but for
%% its first letter.
-spec namespace([string()]) -> [atom()].
namespace(Components) ->
    [list_to_atom(segment_or_titled(Component)) || Component <- Components].

segment_or_titled(Component) ->
    case segment(Component) of
        {ok, Segment} -> Segment;
        error -> string:titlecase(Component)
    end.

%% Report §11.2: a namespace as its module's relative path, without
%% extension, each segment written as its file's name is.
-spec module_path([atom()]) -> string().
module_path(Namespace) ->
    path([atom_to_list(Segment) || Segment <- Namespace]).

%% The same from segments as text, for a name read from a page's title,
%% which may be no module's and is never made an atom.
-spec path([string()]) -> string().
path(Segments) ->
    filename:join([component_or_lowered(Segment) || Segment <- Segments]).

%% The Erlang module a namespace compiles to, `ern@` and the path with `@`
%% for `/`, `ern@ordered_set` and `ern@net@http_client`, as report §11.1
%% names it (the log's *One Token for the Project*).
-spec erlang_module([atom()]) -> atom().
erlang_module(Namespace) ->
    list_to_atom(erlang_module_text(Namespace)).

%% The same as text, which makes no atom: the build measures it against
%% the host's limit before any atom is made of it (report §11.1), and the
%% shell seeks a module's file by it. A segment may be given as its text.
-spec erlang_module_text([atom() | string()]) -> string().
erlang_module_text(Namespace) ->
    lists:flatten(["ern" | ["@" ++ component_or_lowered(printed_segment_text(Segment))
                            || Segment <- Namespace]]).

%% Report §11.1: the most characters the host holds in a name.
-spec host_name_limit() -> pos_integer().
host_name_limit() -> 255.

%% Report §11.1: the refusal of Name, which the host does not hold, as
%% What: its length and the host's limit.
-spec host_name_text(string(), string()) -> string().
host_name_text(What, Name) ->
    lists:flatten(io_lib:format("~s is ~B characters long, and the host's names are at most ~B",
                                [What, length(Name), host_name_limit()])).

%% Report §4.7, §12.3, Appendix E.21: a function of the host's as the host
%% writes it, each atom quoted where the host quotes it, `erlang:abs/1`,
%% `erlang:'div'/2`, `ern@main:'-main/0-fun-0-'/1`, by which a cause of
%% §12.3 names a foreign function, a declared one or a function value
%% foreign code gave, and a trace a frame of the host's. A fun whose code
%% the host no longer holds has no name, `[]`, which the text leaves out.
-spec host_function_text(atom(), atom() | [], arity()) -> string().
host_function_text(Module, [], Arity) ->
    lists:flatten(io_lib:format("~tw:/~B", [Module, Arity]));
host_function_text(Module, Function, Arity) ->
    lists:flatten(io_lib:format("~tw:~tw/~B", [Module, Function, Arity])).

component_or_lowered(Segment) ->
    case component(Segment) of
        {ok, Component} -> Component;
        error -> string:lowercase(Segment)
    end.

%% Report §12.3, Appendix E.27: a name as the host writes the atom of that
%% name, as io_lib:write_atom/1 does, made without the atom, since a
%% peer's name makes none here (§12.7): bare where the whole name is an
%% unquoted atom's (unquoted_atom/1) and no reserved word, and else between
%% single quotes, a quote and a backslash escaped and a control below
%% U+00A0 written as the host writes it, `\n` or three octal digits,
%% `\001`, every other character as itself.
-spec atom_text(unicode:chardata()) -> unicode:unicode_binary().
atom_text(Name) ->
    Characters = unicode:characters_to_list(Name),
    Bare = unquoted_atom(Characters) =:= {ok, Characters, []}
        andalso not lists:member(Characters, reserved_words()),
    case Bare of
        true -> unicode:characters_to_binary(Characters);
        false -> unicode:characters_to_binary([$', [atom_char(Char) || Char <- Characters], $'])
    end.

%% Erlang's reserved words, which the host quotes as atoms, the words of
%% the features it enables by default among them, `maybe` and `else`; a
%% test holds the list to the host's (erl_scan:reserved_word/1).
reserved_words() ->
    ["after", "and", "andalso", "band", "begin", "bnot", "bor", "bsl", "bsr", "bxor", "case",
     "catch", "cond", "div", "else", "end", "fun", "if", "let", "maybe", "not", "of", "or",
     "orelse", "receive", "rem", "try", "when", "xor"].

%% A character of a quoted atom as io_lib:write_atom/1 writes it.
atom_char($') -> "\\'";
atom_char($\\) -> "\\\\";
atom_char(Char) when Char >= $\s, Char =< $~; Char >= 16#A0 -> [Char];
atom_char($\n) -> "\\n";
atom_char($\r) -> "\\r";
atom_char($\t) -> "\\t";
atom_char($\v) -> "\\v";
atom_char($\b) -> "\\b";
atom_char($\f) -> "\\f";
atom_char($\e) -> "\\e";
atom_char($\d) -> "\\d";
atom_char(Char) -> [$\\ | io_lib:format("~3.8.0B", [Char])].

%% Report §8.4: the name of the unquoted atom Text begins with, as erl_scan
%% reads one, and the text after it: a lowercase letter, Latin-1's but `÷`
%% among them, then letters, digits, `_` and `@`, Latin-1's letters but `×`
%% and `÷` among them, a reserved word too; or error where Text begins
%% with no such letter. The checker reads an implementation's names by it
%% (ern_typecheck), and atom_text/1 writes a name bare by it.
-spec unquoted_atom(string()) -> {ok, string(), string()} | error.
unquoted_atom([First | _] = Text) when First >= $a, First =< $z;
                                       First >= 16#DF, First =< 16#FF, First =/= 16#F7 ->
    {Name, Rest} = lists:splitwith(fun is_atom_char/1, Text),
    {ok, Name, Rest};
unquoted_atom(_) ->
    error.

is_atom_char(Char) ->
    Char >= $a andalso Char =< $z orelse Char >= $A andalso Char =< $Z
        orelse Char >= $0 andalso Char =< $9 orelse Char =:= $_ orelse Char =:= $@
        orelse Char >= 16#C0 andalso Char =< 16#FF andalso Char =/= 16#D7 andalso Char =/= 16#F7.

%% Report §4.2: a namespace or a qualified name as the source writes it,
%% its segments joined by `.`, `Net.Http.get`. Report §12.7: a definition
%% that arrived from a peer is named by its segments as text, which make
%% no atom on the node, and is written the same way.
-spec text([atom() | binary() | string()]) -> string().
text(QualifiedName) ->
    lists:flatten(lists:join(".", [printed_segment_text(Part) || Part <- QualifiedName])).

%% A segment of a qualified name as the source writes it, as text: an
%% atom's or a peer's printed (printed_segment/1), or the text a caller
%% gives, as it is.
-spec printed_segment_text(atom() | binary() | string()) -> string().
printed_segment_text(Segment) when is_atom(Segment); is_binary(Segment) ->
    unicode:characters_to_list(printed_segment(text_segment(Segment)));
printed_segment_text(Segment) ->
    Segment.

%% Report §12.6, Appendix H: a qualified name's segments as text, which
%% makes no atom where a peer sent them, each printed (printed_segment/1).
-spec printed_segments([atom() | binary()]) -> [binary()].
printed_segments(QualifiedName) ->
    [printed_segment(text_segment(Segment)) || Segment <- QualifiedName].

%% Report Appendix H: a segment as a name prints it, a shell session's
%% namespace without the node's key its form carries, `$Session3` for
%% `$Session3@` and the key's base64.
printed_segment(<<"$Session", _/binary>> = Segment) -> hd(binary:split(Segment, <<"@">>));
printed_segment(Segment) -> Segment.

%% Report §6.9, Appendix E.21: a name and the line of the source it stands
%% at, as a spawn site and a fault's frame write them, `Counter.worker:23`,
%% and the name alone where no line is known.
-spec site_text([atom() | binary() | string()], pos_integer() | none) -> binary().
site_text(QualifiedName, none) ->
    unicode:characters_to_binary(text(QualifiedName));
site_text(QualifiedName, Line) ->
    unicode:characters_to_binary([text(QualifiedName), $:, integer_to_list(Line)]).

%% Report §12.6: a qualified name as a peer's frame writes it, each segment
%% as text, which makes no atom where a peer sends it (text_segment/1).
-spec text_segments([atom() | binary()]) -> [binary()].
text_segments(QualifiedName) ->
    [text_segment(Segment) || Segment <- QualifiedName].

%% A segment or a name as text: an atom's of this node's, or a peer's text
%% already, which may be any bytes.
-spec text_segment(atom() | binary()) -> binary().
text_segment(Segment) when is_atom(Segment) -> atom_to_binary(Segment);
text_segment(Segment) when is_binary(Segment) -> Segment.
