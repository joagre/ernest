%% The error codes of ern_error_code are report Appendix I as data. A list
%% that lives in the code and in a document has a test keeping them equal
%% (docs/development.md, *Lists in two places*); these read the appendix,
%% the toolchain's sources and the catalog of diagnostics, and are that
%% test.
-module(ern_error_code_tests).

-include_lib("eunit/include/eunit.hrl").

-define(APPENDIX, "report/toolchain.md").
-define(CATALOG, "docs/diagnostics.md").
%% report §11.5: a diagnostic's first line, `file:line:column: [code] message`
-define(FIRST_LINE, "^[^:]+:[0-9]+:[0-9]+: \\[([a-z0-9-]+)\\] ").

%% report Appendix I: the list is the appendix's table, row by row
appendix_test() ->
    ?assertEqual(appendix(), ern_error_code:all()).

%% report §11.5, Appendix I: each error code a place of the toolchain's
%% Erlang names is one of the appendix's. A code is a quoted atom of
%% lowercase words joined by `-`, which no other atom of the sources is, so
%% the sources are read for every such atom, a place no test reaches among
%% them; ern_error_code, which lists the codes, is left out
named_codes_test() ->
    Sources = [File || File <- filelib:wildcard("src/**/*.erl"),
                       not lists:member("test", filename:split(File)),
                       filename:basename(File) =/= "ern_error_code.erl"],
    Named = lists:usort(lists:append([named_codes(File) || File <- Sources])),
    ?assertNotEqual([], Named),
    ?assertEqual([], Named -- ern_error_code:all()).

%% report Appendix I, §11.5: each entry of the catalog of diagnostics names
%% its error code first in its heading, the code its first diagnostic
%% shows, which test/ern_guide_tests.erl holds to the compiler's; and an
%% entry gives each row of the appendix
catalog_test() ->
    Entries = catalog_entries(),
    ?assertNotEqual([], Entries),
    ?assertEqual([], [Heading || {Heading, Named, Shown} <- Entries, Named =/= Shown]),
    Given = lists:usort([Shown || {_, _, Shown} <- Entries]),
    ?assertEqual([], Given -- ern_error_code:all()),
    ?assertEqual([], ern_error_code:all() -- Given).

%% The appendix's codes, in its table's order: Appendix I is the last
%% section of its file, so its rows run to the file's end.
appendix() ->
    Lines = lines(?APPENDIX),
    [_ | Section] = lists:dropwhile(fun(Line) -> not lists:prefix("## Appendix I. ", Line) end,
                                    Lines),
    [list_to_atom(ErrorCode)
     || Line <- Section,
        {match, [ErrorCode]} <- [re:run(Line, "^\\| `([a-z0-9-]+)` \\|",
                                        [unicode, {capture, all_but_first, list}])]].

%% Every atom of words joined by `-` that File's tokens hold.
named_codes(File) ->
    {ok, Tokens, _} = erl_scan:string(unicode:characters_to_list(read(File))),
    [Atom || {atom, _, Atom} <- Tokens,
             re:run(atom_to_list(Atom), "^[a-z0-9]+(-[a-z0-9]+)+$") =/= nomatch].

%% The catalog's entries, each as its heading, the code the heading names
%% and the code its first diagnostic shows, `[code]` after the place
%% (report §11.5); an entry shows a build's console or a session's.
catalog_entries() ->
    entries(lines(?CATALOG)).

entries([]) ->
    [];
entries(["### " ++ Heading | Lines]) ->
    {Body, Rest} = lists:splitwith(fun(Line) -> not lists:prefix("## ", Line)
                                                andalso not lists:prefix("### ", Line)
                                   end, Lines),
    Named = case re:run(Heading, "^`([a-z0-9-]+)`: ", [unicode, {capture, all_but_first, list}]) of
                {match, [ErrorCode]} -> list_to_atom(ErrorCode);
                nomatch -> none
            end,
    Shown = case [ErrorCode || Line <- Body, ErrorCode <- first_line_code(Line)] of
                [First | _] -> list_to_atom(First);
                [] -> none
            end,
    [{Heading, Named, Shown} | entries(Rest)];
entries([_ | Lines]) ->
    entries(Lines).

%% The error code of Line where it is a diagnostic's first line.
first_line_code(Line) ->
    case re:run(Line, ?FIRST_LINE, [unicode, {capture, all_but_first, list}]) of
        {match, [ErrorCode]} -> [ErrorCode];
        nomatch -> []
    end.

lines(File) ->
    string:split(unicode:characters_to_list(read(File)), "\n", all).

read(File) ->
    {ok, Text} = file:read_file(File),
    Text.
