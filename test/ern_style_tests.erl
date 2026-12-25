%% The style guides, docs/code_style.md and guide/style.md, where a machine can check them.
-module(ern_style_tests).

-include_lib("eunit/include/eunit.hrl").

-export([write_formatted/0]).

-define(ROOT, "..").

%% The documents whose ```ernest fences the Ernest style guide governs.
-define(DOCUMENTS, ["guide/language.md", "guide/style.md", "report/language.md",
                    "report/runtime.md", "report/toolchain.md", "report/shell.md",
                    "report/library.md"]).

%% The British spellings the American rule refuses, each with the
%% inflections the repository has written or a writer would.
-define(BRITISH,
        ["colour", "colours", "coloured", "colouring", "behaviour", "behaviours",
         "utilisation", "utilisations", "utilise", "utilises", "utilised",
         "initialise", "initialises", "initialised", "initialiser", "initialisers",
         "normalise", "normalises", "normalised", "catalogue", "catalogues", "catalogued",
         "labelled", "labelling", "unlabelled", "judgement", "judgements", "licence", "licences",
         "favour", "favours", "favoured", "favourite", "favourable", "grey", "greys",
         "centre", "centres", "centred", "serialise", "serialises", "serialised", "serialiser",
         "serialising", "recognise", "recognises", "recognised", "organise", "organises",
         "organised", "synchronise", "synchronises", "synchronised", "optimise", "optimises",
         "optimised", "minimise", "minimises", "minimised", "realise", "realises", "realised",
         "analyse", "analysed", "modelling", "modelled", "signalling", "signalled",
         "travelling", "cancelled", "cancelling", "dialled", "dialling", "equalled",
         "totalling", "artefact", "artefacts", "defence", "offence", "pretence", "fulfil",
         "programme", "programmes", "whilst", "amongst", "learnt", "spelt", "metre", "metres",
         "litre", "litres", "fibre", "theatre", "sceptical", "ageing", "tyre", "tyres", "mould",
         "cheque", "cheques", "draught", "aluminium", "sulphur", "maths", "honour", "honouring",
         "humour", "armour", "flavour", "harbour", "labour", "neighbour", "neighbours",
         "neighbouring", "rumour", "savour", "vapour", "enrol", "instalment", "skilful", "storey",
         "practise", "enquire", "acknowledgement", "acknowledgements", "characterise",
         "criticised", "specialisation"]).

%% A command in a document's block of commands: make and its words, or ern
%% or a launcher under bin/ with one at least, each after an optional sudo
%% and the variables it sets.
-define(COMMAND, "(?:sudo )?(?:[A-Z_]+=\\S+ )*(?:make(?: \\S+)*|(?:ern|bin/\\S+)(?: \\S+)+)").

%% The host's names that keep the host's spelling.
-define(HOST_NAMES, "(?<![A-Za-z])-behaviour|behaviour_info|erl_parse:normalise"
                    "|digraph_utils:reachable_neighbours|digraph:in_neighbours"
                    "|digraph:out_neighbours").

%% docs/code_style.md: code lines are at most 100 characters, in the compiler's
%% Erlang, its C, its Makefiles and its scripts, and in Ernest alike; a
%% borrowed file keeps its upstream form (borrowed/0). A line a command
%% wrote, quoted under the command in a block of an Ernest comment, is the
%% tool's and no line of code, so it may be as long as the command wrote it
%% (quoted/2); the command's own line is held. A regression test for the
%% Makefiles, scripts and headers, the fixtures' Erlang and the machines'
%% script it once left unread; written with the rule for a quoted line
line_length_test() ->
    Patterns = ["src/**/*.erl", "src/runtime/c_src/*.c", "test/*.erl", "test/bench/*.erl",
                "test/fixtures/**/*.erl", "src/stdlib/**/*.ern", "examples/**/*.ern",
                "src/shell/**/*.ern", "test/**/*.ern", "test/*.py", "editors/emacs/*.el",
                "editors/emacs/test/*.el", "src/libs/**/*.ern", "tools/**/*.ern",
                "tools/**/*.erl", "tour/*/*.ern", "tools/*.sh", "test/machines/*.sh",
                "tools/*.escript", "bin/ern", "src/**/*.hrl", "Makefile", "test/Makefile",
                "test/run.mk", "release/Makefile"],
    Files = ern_repository:files(Patterns) -- borrowed(),
    ?assert(length(Files) > 20),
    Long = [{File, Number} || File <- Files, Number <- long_lines(File)],
    ?assertEqual([], Long).

%% The numbers of File's lines past 100 characters, but those of an Ernest
%% file a command wrote (quoted/2).
long_lines(File) ->
    Numbered = numbered(File),
    Quoted = case filename:extension(File) of
                 ".ern" -> quoted(Numbered, false);
                 _ -> []
             end,
    [Number || {Number, Line} <- Numbered, string:length(Line) > 100,
               not lists:member(Number, Quoted)].

%% The numbers of a module doc block's lines that quote what a command
%% wrote: each line of a code block, `//!     `, under a command of the
%% block, `//!     $ ern run philosophers.erc`, up to the next command or
%% the block's end, as ern_integration_tests:shown/2 reads an example's
%% block.
quoted([], _) ->
    [];
quoted([{Number, Line} | Rest], Under) ->
    case {string:prefix(Line, "//!     $ "), string:prefix(Line, "//!     ")} of
        {nomatch, nomatch} -> quoted(Rest, false);
        {nomatch, _} when Under -> [Number | quoted(Rest, true)];
        {nomatch, _} -> quoted(Rest, false);
        _ -> quoted(Rest, true)
    end.

%% docs/code_style.md, guide/style.md: no variable's name ends in a number in
%% Ernest, since a value changing through a function is bound again under
%% its name (report §4.6), and no function's, a loop's successor named for
%% what changed, `countGuarded` beside `count`; but for a name the host
%% writes, `utf8`, `sha1`, and one whose number is the thing named,
%% `year10000`, the low 64 bits, `low64`, an RFC's format, `rfc3339`. A
%% regression test for the function's name, which it once did not read,
%% when `count2` stood in the tour's upgrade
numbered_name_test() ->
    ?assertEqual([], lists:append([numbered_names(File) || File <- modules()])).

numbered_names(File) ->
    Text = ern_repository:read(File),
    %% A character, a string, a raw string and a comment are no code
    %% (report §2.5), so a pattern's `[a-z0-9]` names nothing.
    Code = re:replace(Text, "'(?:[^'\\\\]|\\\\.)'|\"(?:[^\"\\\\]|\\\\.)*\"|`[^`]*`|//[^\n]*", "",
                      [global, {return, binary}]),
    Host = ["utf8", "utf16", "sha1", "sha256", "base64", "atan2", "crc32", "md5", "int64"],
    Meant = [<<"year10000">>, <<"yearMinus9999">>, <<"rfc3339">>, <<"low64">>],
    [{File, Name} || Name <- matches("\\b([a-z][A-Za-z]*[0-9]+)\\b", Code),
                     not lists:member(Name, Meant),
                     not lists:any(fun(Word) -> lists:suffix(Word, lowercase(Name)) end, Host)].

lowercase(Name) ->
    string:lowercase(binary_to_list(Name)).

matches(Pattern, Text) ->
    case re:run(Text, Pattern, [global, {capture, all_but_first, binary}]) of
        {match, Found} -> [Name || [Name] <- Found];
        nomatch -> []
    end.

%% docs/code_style.md "Ernest": every private top-level function of a
%% tracked module under src/, tools/, examples/ and tour/ is named
%% elsewhere in its file, a call of its own among the names, the file read
%% as the lexer's tokens, so that a name in a comment or a string is none.
%% The checker says nothing of a function no code calls (report §0's
%% principle 3), and a compiled unit exports every function, so neither
%% the host's compiler nor xref sees one. A regression test, written where
%% the tree held none
uncalled_function_test() ->
    Tracked = string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files -- 'src/*.ern'"
                                    " 'tools/*.ern' 'examples/*.ern' 'tour/*.ern'"),
                             "\n"),
    Files = [File || File <- Tracked, filelib:is_regular(filename:join(?ROOT, File))],
    ?assert(length(Files) > 50),
    Private = [{File, Token, Uses} || File <- Files, {Token, Uses} <- private_functions(File)],
    ?assert(length(Private) > 500),
    ?assertEqual([], [{File, line(Token), element(3, Token)}
                      || {File, Token, Uses} <- Private, Uses =:= 0]).

%% Each private top-level function of a module, its name's token with how
%% many times the name stands elsewhere in the file.
private_functions(File) ->
    {ok, Tokens} = ern_lexer:tokenize(unicode:characters_to_list(ern_repository:read(File))),
    Names = [Name || {ident, _, Name} <- Tokens],
    [{Token, length([Name || Name <- Names, Name =:= element(3, Token)]) - 1}
     || Token <- declared_private(Tokens, 0, [])].

%% The name tokens of the functions declared at the top level, outside
%% every bracket, by a `fn` or a `foreign fn` that no `export` begins; a
%% member's, `fn Stack.push`, which no expression names, is none.
declared_private([{fn, _}, {ident, _, _} = Name | Rest], 0, Before) ->
    case Before of
        [export | _] -> declared_private(Rest, 0, []);
        [foreign, export | _] -> declared_private(Rest, 0, []);
        _ -> [Name | declared_private(Rest, 0, [])]
    end;
declared_private([Token | Rest], Depth, Before) ->
    %% report §2.4: `export` and `foreign` are identifiers to the lexer
    Kind = case Token of
               {ident, _, Word} when Word =:= export; Word =:= foreign -> Word;
               _ -> element(1, Token)
           end,
    Opens = lists:member(Kind, ['(', '[', '{', '#(', '<<']),
    Closes = lists:member(Kind, [')', ']', '}', '>>']),
    Nested = Depth + if Opens -> 1; Closes -> -1; true -> 0 end,
    declared_private(Rest, Nested, [Kind | lists:sublist(Before, 1)]);
declared_private([], _, _) ->
    [].

%% docs/development.md, `make bench`: the programs part's parser,
%% test/fixtures/bench/parser.ern, is examples/interpreter.ern's lexer, parser and
%% evaluator, from `fn tokenize` on, its comments aside, and each of its
%% types is the example's, so that the bench measures the example. A
%% regression test, written after the copy, which nothing held to the
%% example, and its types to nothing until the release review
parser_fixture_test() ->
    ?assertEqual(code_from("examples/interpreter.ern"),
                 code_from("test/fixtures/bench/parser.ern")),
    Copied = types("test/fixtures/bench/parser.ern"),
    ?assertNotEqual([], Copied),
    ?assertEqual([], Copied -- types("examples/interpreter.ern")).

%% An Ernest module's type declarations, each its lines from the one that
%% begins `type`, a line that begins with a space continuing it.
types(Path) ->
    declarations(string:split(binary_to_list(ern_repository:read(Path)), "\n", all)).

declarations(["type " ++ _ = Line | Rest]) ->
    {Continued, Next} = lists:splitwith(fun(Text) -> lists:prefix(" ", Text) end, Rest),
    [[Line | Continued] | declarations(Next)];
declarations([_ | Rest]) ->
    declarations(Rest);
declarations([]) ->
    [].

%% An Ernest module's lines from `fn tokenize` on, each without its comment
%% and the blanks before it, a line that holds nothing else left out.
code_from(Path) ->
    Lines = string:split(binary_to_list(ern_repository:read(Path)), "\n", all),
    [Code || Line <- lists:dropwhile(fun(Line) -> not lists:prefix("fn tokenize", Line) end,
                                     Lines),
             Code <- [string:trim(uncommented(Line, false), trailing)], Code =/= ""].

%% A line cut at a comment's `//`, one outside a string literal.
uncommented("//" ++ _, false) -> [];
uncommented([$\\, Char | Rest], true) -> [$\\, Char | uncommented(Rest, true)];
uncommented([$" | Rest], InString) -> [$" | uncommented(Rest, not InString)];
uncommented([Char | Rest], InString) -> [Char | uncommented(Rest, InString)];
uncommented([], _) -> [].

%% docs/code_style.md: no tracked file of text holds a tab but a Makefile; a
%% borrowed file keeps its upstream form (borrowed/0), and the plain
%% shell's golden session types one at its prompt (report §11.2). A
%% regression test for the report, the guide, the design notes, the site
%% and the scripts, which its list of patterns once left unread
no_tab_test() ->
    Typed = ["test/fixtures/session/basic.in"],
    Files = [File || File <- ern_repository:files(["**"]) -- (borrowed() ++ Typed),
                     filename:basename(File) =/= "Makefile",
                     filename:extension(File) =/= ".mk"],
    ?assert(length(Files) > 300),
    ?assertEqual([], [{File, Number} || File <- Files, {Number, Line} <- text_lines(File),
                                        binary:match(Line, <<"\t">>) =/= nomatch]).

%% docs/code_style.md *Every language*: a paragraph of a tracked document
%% is at most 150 words, a list item among them, since a block past it no
%% reader takes in whole; the listing is tools/words.ern's, which
%% `make paragraphs` runs at a hundred for the writer to read and this
%% test at the ceiling, from the build `make` leaves in build/tools. The log
%% and the proposals are left out, as the listing leaves them. A regression
%% test, written after
%% the release review found Appendix A's lexical-decision
%% paragraph at 399 words, listed at every run and read by no one
paragraph_ceiling_test() ->
    ?assertEqual([], words_listed("paragraphs", 150)).

%% docs/writing.md *One idea to a sentence*: a sentence of a tracked document
%% or of a module page's doc blocks is at most 45 words; the listing is
%% tools/words.ern's, which `make sentences` runs at 35 for the writer to
%% read again and this test at the ceiling. The report, the log, the
%% proposals, the tests' fixtures and the released notes of CHANGES.md are
%% left out, as the listing leaves them. A regression test, written after a
%% first reader's pages were found to hold 142 sentences past 35 words
sentence_ceiling_test() ->
    ?assertEqual([], words_listed("sentences", 45)).

%% docs/code_style.md *Every language*: a comment is paragraphs as a document
%% is, a blank comment line between them and none past 150 words, in the
%% Erlang and the Ernest alike; tools/words.ern lists the blocks at a
%% hundred for `make comments` and this test holds them at the ceiling. A
%% regression test, written after the night the documents got their
%% ceiling found 166 comment blocks past it, a module header at 569 words
comment_ceiling_test_() ->
    {timeout, 60, fun() -> ?assertEqual([], words_listed("comments", 150)) end}.

%% The lines tools/words.ern writes for the job at the count, run from the
%% repository's root, with what it writes on standard error, so that a
%% program that could not run is a line too.
words_listed(Job, Count) ->
    string:lexemes(os:cmd("cd " ++ ?ROOT ++ " && bin/ern run build/tools/words.erc "
                          ++ Job ++ " " ++ integer_to_list(Count) ++ " 2>&1"), "\n").

%% docs/code_style.md *Every language*: a block of commands in a document is
%% shell a reader can paste, so a comment beside a command begins with `#`,
%% and so does each indented line under it, which carries the comment on.
%% A command is make with its words, or ern or a launcher under bin/ with
%% one at least, and a line is read to its first ` #`, its comment's start;
%% a tree of files, `bin/ern` and what it is, is no command and is annotated
%% bare. The log and the proposals are left out, as the paragraph
%% listing leaves them. Written with the rule, after docs/development.md's
%% list of make targets was found bare beside the README's commands
shell_comment_test() ->
    Files = string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files -- '*.md'"
                                  " ':!docs/log/' ':!docs/proposals/'"), "\n"),
    ?assert(length(Files) > 50),
    ?assertEqual([], [{File, Number, Line} || File <- Files,
                                              {Number, Line} <- bare_comments(File)]).

%% The lines of a file's fenced blocks, but its Ernest's, that comment on a
%% command without `#`.
bare_comments(File) ->
    bare_comments(text_lines(File), outside).

bare_comments([], _) ->
    [];
bare_comments([{Number, Line} | Rest], State) ->
    case {holds(Line, "^\\s*```"), State} of
        {true, outside} ->
            bare_comments(Rest, case holds(Line, "^\\s*```ernest") of
                                    true -> ernest;
                                    false -> {shell, false}
                                end);
        {true, _} ->
            bare_comments(Rest, outside);
        {false, {shell, AfterCommand}} ->
            Bare = holds(hd(string:split(Line, " #")), "^" ?COMMAND " {2,}[^#\\s]")
                orelse (AfterCommand andalso holds(Line, "^\\s+[^#\\s]")),
            Follows = holds(Line, "^" ?COMMAND "( |$)(?!.*\\\\$)")
                orelse (AfterCommand andalso holds(Line, "^\\s+\\S")),
            [{Number, Line} || Bare] ++ bare_comments(Rest, {shell, Follows});
        {false, _} ->
            bare_comments(Rest, State)
    end.

holds(Line, Pattern) ->
    re:run(Line, Pattern, [{capture, none}]) =:= match.

%% docs/code_style.md's *Every language*: a comment cites no step or item
%% of the plan and no finding of a review or probe of a reading, no
%% release and no date, in every tracked file of code but a borrowed one
%% and a fixture, which is data. A comment is what follows the marker its
%% language writes. A log entry's title is a citation the rule asks for, and
%% a date with a time after it is a value, as in a doc block's example.
%% Written with the sweep that made it hold (the log's *The Release Cleanup
%% Built*); a comment that names the plan in other words escapes it
timeline_comment_test() ->
    Kinds = [{[".erl", ".hrl", ".escript"], "%+"},
             {[".ern", ".c", ".h", ".js"], "//+|/\\*|^\\s*\\*"},
             {[".sh", ".py", ".mk", ""], "#+"}, {[".el"], ";+"}],
    Borrowed = borrowed(),
    Files = [{File, Marker}
             || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files"), "\n"),
                not lists:prefix("test/fixtures/", File),
                not lists:member(File, Borrowed),
                filelib:is_regular(filename:join(?ROOT, File)),
                {Extensions, Marker} <- Kinds,
                lists:member(filename:extension(File), Extensions),
                filename:extension(File) =/= "" orelse is_script(File)],
    ?assert(length(Files) > 250),
    Timeline = "\\bMVP\\b|\\b[Mm]ilestones?\\b|\\bplan item|\\(plan\\b|\\bplan, |plan's item"
               "|docs/plan\\.md|review's [A-Z]+(-[A-Z]+)?-?[0-9]|\\bfindings? [A-Z]{1,2}-?[0-9]"
               "|\\(([A-Z]{1,2}[0-9]+(, | and |\\)))+|findings\\.md|\\bfeedback (line )?[0-9]"
               "|\\b20[0-9]{2}-[01][0-9]-[0-3][0-9]\\b(?!T)|\\(finding\\b"
               "|\\([A-Z]{1,2}[0-9]+(-[0-9]+\\)|;)|\\breview before\\b"
               "|\\bbefore [0-9]+\\.[0-9]+\\.[0-9]+|\\b(review|release) of [0-9]+\\.[0-9]+"
               "|\\bcold read|\\bcold[0-9]+\\b|\\bfinding \\("
               "|\\bfix of the (full|release) review\\b|\\breading(s'|'s) programs?\\b",
    ?assertEqual([], [{File, Number}
                      || {File, Marker} <- Files,
                         {Number, Line} <- text_lines(File),
                         {match, [Comment]} <- [re:run(Line, "(?:" ++ Marker ++ ")(.*)$",
                                                       [{capture, all_but_first, binary}])],
                         re:run(re:replace(Comment, "the log's \\*[^*]*(\\*|$)", "", [global]),
                                Timeline) =/= nomatch]).

%% Whether a file of no extension is a script or a Makefile, which writes
%% its comments after `#`.
is_script(File) ->
    filename:basename(File) =:= "Makefile" orelse
        binary:longest_common_prefix([ern_repository:read(File), <<"#!">>]) =:= 2.

%% docs/code_style.md: the spelling is American English, in every tracked file
%% of text but a proposal, the licenses and a borrowed file. A word is
%% matched whole, whatever its case, and a name is read as the words it
%% joins at `_` or a capital, `ern_utilizations` and `setUtilization`
%% alike; a name of the host's keeps the host's spelling, and this module's
%% list is the one place the British spellings are written. A word is a
%% run of lowercase letters after at most one capital, or a run of
%% capitals, so a British spelling stands in a line as one of three texts,
%% in lowercase, capitalized or in capitals, and a line is read for its
%% words only where it holds one of them. A regression test, written after
%% the sweep that made it hold: it refuses the spellings its list holds and
%% no other
american_spelling_test_() ->
    {timeout, 60, fun american_spelling/0}.

american_spelling() ->
    Unread = ["LICENSE", "THIRD_PARTY_LICENSES" | borrowed()],
    ?assert(length(Unread) > 2),
    Files = [File || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files"), "\n"),
                     not lists:prefix("docs/proposals/", File),
                     not lists:member(File, Unread),
                     filelib:is_regular(filename:join(?ROOT, File))],
    ?assert(length(Files) > 300),
    Spellings = [list_to_binary(Spelling) || Spelling <- ?BRITISH],
    British = sets:from_list(Spellings, [{version, 2}]),
    Written = binary:compile_pattern(
                lists:append([[Spelling, string:titlecase(Spelling), string:uppercase(Spelling)]
                              || Spelling <- Spellings])),
    {ok, HostNames} = re:compile(?HOST_NAMES),
    {ok, Word} = re:compile("[A-Z]?[a-z]+|[A-Z]+(?![a-z])"),
    ?assertEqual([], [{File, Number, Found} || File <- Files,
                                               {Number, Line} <- spelled_lines(File),
                                               binary:match(Line, Written) =/= nomatch,
                                               Found <- words(Line, HostNames, Word),
                                               sets:is_element(string:lowercase(Found), British)]).

%% The files THIRD_PARTY_LICENSES says were copied from upstream; a table
%% derived from upstream's data is in a file of ours.
borrowed() ->
    Pattern = "  Path: +([^ ,\n]+)\n(?:  [A-Z][a-z]+: [^\n]*\n)*  Copied:",
    {match, Paths} = re:run(ern_repository:read("THIRD_PARTY_LICENSES"), Pattern,
                            [global, {capture, all_but_first, list}]),
    [Path || [Path] <- Paths].

%% The numbered lines of a file the spelling rule reads, but this module's
%% list of the British spellings, from its `-define` to the line that
%% closes it.
spelled_lines(File) ->
    Lines = text_lines(File),
    case File =:= "test/" ++ atom_to_list(?MODULE) ++ ".erl" of
        true ->
            {Before, Listed} = lists:splitwith(fun({_, Line}) -> not opens_list(Line) end, Lines),
            {_, [_ | After]} = lists:splitwith(fun({_, Line}) -> not closes_list(Line) end,
                                               Listed),
            Before ++ After;
        false ->
            Lines
    end.

opens_list(Line) ->
    Line =:= <<"-define(BRITISH,">>.

closes_list(Line) ->
    binary:longest_common_suffix([Line, <<"]).">>]) =:= 3.

%% A file's numbered lines, or none where it holds a zero byte and is not text.
text_lines(File) ->
    Bytes = ern_repository:read(File),
    case binary:match(Bytes, <<0>>) of
        nomatch -> lists:enumerate(binary:split(Bytes, <<"\n">>, [global]));
        _ -> []
    end.

%% A line's words, but in the host's names.
words(Line, HostNames, Word) ->
    Ours = re:replace(Line, HostNames, " ", [global, {return, binary}]),
    case re:run(Ours, Word, [global, {capture, first, binary}]) of
        {match, Words} -> [Found || [Found] <- Words];
        nomatch -> []
    end.

%% docs/code_style.md: one `-export` list, in the order the functions appear,
%% in the toolchain's modules and in the tests' and their harnesses', under
%% test/ and in each root's test/ under src/; a borrowed file keeps its
%% upstream form (borrowed/0). A `-spec` on every exported function is
%% held here in the tests' modules, since EUnit exports each of a test
%% module's tests; erlc's +warn_missing_spec holds it in the rest (the
%% Makefile). Written after the rule, when six modules had fallen out of
%% order and one had lost its specs; the tests' modules under test/ were
%% read once the nodes harness's exports were found to have none, and the
%% roots' once five of theirs were found out of order and two without specs
exports_test() ->
    Files = (ern_repository:modules()
             ++ ern_repository:files(["src/**/test/*.erl", "test/*.erl", "test/bench/*.erl",
                                      "tools/**/*.erl"]))
        -- borrowed(),
    ?assert(length(Files) > 20),
    ?assertEqual([], [{File, Fault} || File <- Files, Fault <- export_faults(File)]).

export_faults(File) ->
    {ok, Forms} = epp_dodger:quick_parse_file(filename:join(?ROOT, File)),
    Lists = [Exported || {attribute, _, export, Exported} <- Forms],
    Exports = lists:append(Lists),
    Specs = [FunctionArity || {attribute, _, spec, {FunctionArity, _}} <- Forms],
    Appear = [{Name, Arity} || {function, _, Name, Arity, _} <- Forms,
                               lists:member({Name, Arity}, Exports)],
    [lists_of_exports || length(Lists) > 1]
        ++ [out_of_order
            || Appear =/= [FunctionArity || FunctionArity <- Exports,
                                            lists:member(FunctionArity, Appear)]]
        ++ [{no_spec, FunctionArity} || lists:member("test", filename:split(File)),
                                        FunctionArity <- Exports,
                                        not lists:member(FunctionArity, Specs)].

%% report §8.6, docs/code_style.md: the look reads a process that waits in a
%% module of the toolchain's own Erlang as one that waits as Ernest waits
%% (ern_rt:is_ernest/1), so every `receive` there that can wait, which is
%% every one but a `receive` with `after 0`, is named by its function under
%% its kind in its module's `-receives` attributes, and the forms are held
%% to the kind where they can show it.
%%
%% The kinds: a `foreign_wait` waits on what the look cannot see deliver,
%% under the FOREIGN key (ern_rt:entered_foreign/0), which the function, or
%% every function of its module that calls it, puts and takes away; a
%% receive only a signal ends needs no taking away. An `ernest_wait` waits
%% on what the look reads, one with a deadline under the TIMED key so
%% (ern_rt:timed/0). An `own_process` waits in a process that is no
%% program's, which the look does not read. An `answered_at_once` waits on
%% an answer that comes before the look can find it waiting.
%%
%% A receive of no kind, a key its forms do not show, a kind of another
%% name, and a function named twice or with no receive that can wait fail
%% the test, each by its file, line and function. A regression test,
%% written after the code it reads: the reading of every receive by hand
%% that it stands for found two waits unmarked, and its own reading a
%% third. It holds a tag to the forms, and not the kinds the forms cannot
%% show, `own_process`, `answered_at_once` and an `ernest_wait` with no
%% deadline, which are the writer's word; it reads no receive a macro
%% writes, and fails a wait whose key a caller in another module puts.
receives_test() ->
    Files = ern_repository:modules(),
    ?assert(length(Files) > 20),
    ?assertEqual([], [Fault || File <- Files, Fault <- receive_faults(File)]).

receive_faults(File) ->
    {ok, Forms} = epp_dodger:quick_parse_file(filename:join(?ROOT, File)),
    ErlangModule = list_to_atom(filename:basename(File, ".erl")),
    Tags = [{Line, Value} || {attribute, Line, receives, Value} <- Forms],
    Kinds = [{FunctionArity, Kind} || {_, {Kind, Functions}} <- Tags, is_list(Functions),
                                      FunctionArity <- Functions],
    Waits = [{{Name, Arity}, Wait} || {function, _, Name, Arity, Clauses} <- Forms,
                                      Wait <- waits(Clauses)],
    Calls = #{{Name, Arity} => called(ErlangModule, Clauses)
              || {function, _, Name, Arity, Clauses} <- Forms},
    Exports = lists:append([Exported || {attribute, _, export, Exported} <- Forms]),
    [fault_line(File, Line, FunctionArity, Fault)
     || {FunctionArity, {Line, _, _} = Wait} <- Waits,
        Fault <- wait_faults(proplists:get_all_values(FunctionArity, Kinds), FunctionArity, Wait,
                             Calls, Exports)]
        ++ [fault_line(File, Line, Named, Fault)
            || {Line, Value} <- Tags, {Named, Fault} <- tag_faults(Value, Kinds, Waits)].

%% A fault as its line, `file:line: function/arity: what`, which the
%% test's failure prints whole.
fault_line(File, Line, {Name, Arity}, Fault) when is_atom(Name), is_integer(Arity) ->
    lists:flatten(io_lib:format("~s:~B: ~s/~B: ~s", [File, Line, Name, Arity, Fault]));
fault_line(File, Line, Named, Fault) ->
    lists:flatten(io_lib:format("~s:~B: ~0p: ~s", [File, Line, Named, Fault])).

%% What a wait lacks: a kind, or the key its kind's forms show. A kind of
%% another name, and a function named twice, are its tag's faults.
wait_faults([], _, _, _, _) ->
    ["a receive that can wait, of no kind"];
wait_faults([foreign_wait], FunctionArity, {_, _, Endless}, Calls, Exports) ->
    ["a foreign wait not under the FOREIGN key"
     || not keyed(FunctionArity, {entered_foreign, left_foreign}, Endless, Calls, Exports)];
wait_faults([ernest_wait], FunctionArity, {_, Deadline, _}, Calls, Exports) ->
    ["a deadline not under the TIMED key"
     || Deadline, not keyed(FunctionArity, {timed, untimed}, false, Calls, Exports)];
wait_faults(_, _, _, _, _) ->
    [].

tag_faults({Kind, Functions}, Kinds, Waits) when is_list(Functions) ->
    [{Kind, "no kind of receive"}
     || not lists:member(Kind, [foreign_wait, ernest_wait, own_process, answered_at_once])]
        ++ [{FunctionArity, "named, with no receive that can wait"}
            || FunctionArity <- Functions, not lists:keymember(FunctionArity, 1, Waits)]
        ++ [{FunctionArity, "named under two kinds"}
            || FunctionArity <- Functions,
               length(proplists:get_all_values(FunctionArity, Kinds)) > 1];
tag_faults(Value, _, _) ->
    [{Value, "not {Kind, [Function/Arity]}"}].

%% Each receive in a function's forms that can wait, nested ones among
%% them: its line, whether it has a deadline, and whether only a signal
%% ends it, `receive after infinity -> ok end`.
waits({'receive', Line, Clauses}) ->
    [{Line, false, false} | waits(Clauses)];
waits({'receive', _, Clauses, {integer, _, 0}, After}) ->
    waits([Clauses, After]);
waits({'receive', Line, Clauses, Timeout, After}) ->
    Untimed = case Timeout of
                  {atom, _, infinity} -> true;
                  _ -> false
              end,
    [{Line, not Untimed, Untimed andalso Clauses =:= []} | waits([Clauses, Timeout, After])];
waits(Form) when is_tuple(Form) ->
    waits(tuple_to_list(Form));
waits(Forms) when is_list(Forms) ->
    lists:append([waits(Form) || Form <- Forms]);
waits(_) ->
    [].

%% The functions of its module a function's forms call or name, `fun f/1`
%% among them, and the look's marks they call, which ern_rt calls
%% locally: `{ern_rt, entered_foreign}`.
called(ErlangModule, {call, _, {atom, _, Name}, Arguments}) ->
    [{Name, length(Arguments)}]
        ++ [{ern_rt, Name} || ErlangModule =:= ern_rt, Arguments =:= []]
        ++ called(ErlangModule, Arguments);
called(ErlangModule, {call, _, {remote, _, {atom, _, ern_rt}, {atom, _, Name}}, Arguments}) ->
    [{ern_rt, Name} || Arguments =:= []] ++ called(ErlangModule, Arguments);
called(_, {'fun', _, {function, Name, Arity}}) when is_atom(Name) ->
    [{Name, Arity}];
called(ErlangModule, Form) when is_tuple(Form) ->
    called(ErlangModule, tuple_to_list(Form));
called(ErlangModule, Forms) when is_list(Forms) ->
    lists:append([called(ErlangModule, Form) || Form <- Forms]);
called(_, _) ->
    [].

%% Whether a function's waits are under the look's key that Put puts and
%% Take takes away: the function calls both, or Put alone where only a
%% signal ends the wait, or it is called only by functions of its module
%% that are so, never from outside, which an export allows and the forms
%% cannot show. A caller already asked of is the question's own.
keyed(FunctionArity, Keys, Endless, Calls, Exports) ->
    keyed(FunctionArity, Keys, Endless, Calls, Exports, []).

keyed(FunctionArity, {Put, Take} = Keys, Endless, Calls, Exports, Asked) ->
    #{FunctionArity := Called} = Calls,
    Puts = lists:member({ern_rt, Put}, Called)
        andalso (Endless orelse lists:member({ern_rt, Take}, Called)),
    Callers = [Caller || Caller := CallerCalled <- Calls, Caller =/= FunctionArity,
                         lists:member(FunctionArity, CallerCalled)],
    Puts orelse (not lists:member(FunctionArity, Exports) andalso Callers =/= []
                 andalso lists:all(fun(Caller) ->
                                       lists:member(Caller, Asked)
                                           orelse keyed(Caller, Keys, Endless, Calls, Exports,
                                                        [FunctionArity | Asked])
                                   end, Callers)).

%% guide/style.md: a block holds more than one statement, in every module,
%% every example in a module's doc blocks, and every Ernest block of the
%% guide and the report. A brace after an expression or after `receive`
%% holds clauses and is not a block. Written with the rule.
block_of_one_test() ->
    ?assertEqual([],
                 [{File, Number} || {File, Tokens} <- ernest_tokens(),
                                    Number <- blocks_of_one(Tokens)]).

%% report §11.6: every module is in the layout `ern format`
%% writes, the examples of its doc blocks with it, and so is every Ernest
%% block of the guide and the report that parses; `make format` lays out
%% what is not. Written with the formatter, as the style guide's hand-made
%% checks of a statement a line, a function's head and the blank line
%% between declarations, which it holds, went.
formatted_test_() ->
    {timeout, 120,
     fun() ->
         ?assertEqual([], [File || File <- modules(), not formatted(File)]),
         ?assertEqual([], [File || File <- ?DOCUMENTS, not document_formatted(File)])
     end}.

formatted(File) ->
    Bytes = ern_repository:read(File),
    ern_format:format(Bytes) =:= {ok, Bytes}.

document_formatted(File) ->
    Bytes = ern_repository:read(File),
    ern_format:markdown(Bytes) =:= Bytes.

%% The Ernest blocks of the documents laid out, for `make format`.
-spec write_formatted() -> ok.
write_formatted() ->
    lists:foreach(fun(Document) ->
                      Path = filename:join(?ROOT, Document),
                      Bytes = ern_repository:read(Document),
                      case ern_format:markdown(Bytes) of
                          Bytes -> ok;
                          Formatted -> ok = file:write_file(Path, Formatted)
                      end
                  end, ?DOCUMENTS).

%% The modules the Ernest style guide governs.
modules() ->
    Patterns = ["src/stdlib/**/*.ern", "examples/**/*.ern", "src/shell/**/*.ern",
                "src/libs/**/*.ern", "tools/**/*.ern", "tour/*/*.ern", "test/**/*.ern"],
    Modules = ern_repository:files(Patterns),
    ?assert(length(Modules) > 20),
    Modules.

%% A module's doc blocks' lines, numbered, each without its `///` or its
%% `//!` (report §2.2).
doc_block_lines(File) ->
    doc_lines([{Number, Line} || {Number, Line} <- numbered(File),
                                 Trimmed <- [string:trim(Line)],
                                 lists:prefix("///", Trimmed) orelse lists:prefix("//!", Trimmed)]).

doc_lines(Docs) ->
    [{Number, lists:nthtail(3, string:trim(Line, leading))} || {Number, Line} <- Docs].

%% The ```ernest fences, each its lines, an example that must not compile
%% among them.
fences(Lines) ->
    [Fence || {_, Fence} <- languaged_fences(Lines)].

%% The ```ernest fences, each its language, the info string's first word,
%% `ernest` or `ernest-rejected`, and its lines.
languaged_fences(Lines) ->
    languaged_fences(Lines, none).

languaged_fences([], _) -> [];
languaged_fences([{Number, Line} | Rest], Inside) ->
    Trimmed = string:trim(Line),
    case {lists:prefix("```", Trimmed), Inside} of
        {true, none} ->
            case lists:prefix("```ernest", Trimmed) of
                true -> languaged_fences(Rest, {info_word(Trimmed), []});
                false -> languaged_fences(Rest, other)
            end;
        {true, other} -> languaged_fences(Rest, none);
        {true, {Language, Fence}} ->
            [{Language, lists:reverse(Fence)} | languaged_fences(Rest, none)];
        {false, other} -> languaged_fences(Rest, other);
        {false, none} -> languaged_fences(Rest, none);
        {false, {Language, Fence}} ->
            languaged_fences(Rest, {Language, [{Number, Line} | Fence]})
    end.

info_word("```" ++ Info) ->
    case string:lexemes(Info, " ") of
        [Word | _] -> Word;
        [] -> ""
    end.

%% Each text of Ernest as the lexer's tokens, their lines the file's: a
%% module whole, each example of its doc blocks, and each fence of the
%% documents. A text the lexer refuses fails the test with its file.
ernest_tokens() ->
    [{File, tokens(File, Lines)} || {File, Lines} <- ernest_texts()].

%% Each text of Ernest as its numbered lines.
ernest_texts() ->
    Texts = [{File, numbered(File)} || File <- modules()]
        ++ [{File, Fence} || File <- modules(), Fence <- fences(doc_block_lines(File))]
        ++ [{File, Fence} || File <- ?DOCUMENTS, Fence <- fences(numbered(File))],
    [{File, Lines} || {File, Lines} <- Texts, Lines =/= []].

tokens(File, [{First, _} | _] = Lines) ->
    case ern_lexer:tokenize(lists:join("\n", [Line || {_, Line} <- Lines])) of
        {ok, Tokens} ->
            [moved(Token, First - 1) || Token <- Tokens];
        {error, _} ->
            error({not_lexed, File, First})
    end.

%% The lines of the blocks of one statement. A brace is a block's unless
%% it follows an expression or `receive`, where it holds clauses.
blocks_of_one(Tokens) ->
    blocks_of_one(Tokens, none).

blocks_of_one([], _) -> [];
blocks_of_one([{'{', _} = Brace | Rest], Before) ->
    [line(Brace) || not ends_expression(Before), statements(Rest, 0) =:= 1]
        ++ blocks_of_one(Rest, Brace);
blocks_of_one([Token | Rest], _) ->
    blocks_of_one(Rest, Token).

statements([{'}', _} | _], 0) -> 1;
statements([{';', _} | Rest], 0) -> 1 + statements(Rest, 0);
statements([Token | Rest], Depth) -> statements(Rest, Depth + depth(Token)).

%% A name or a literal, a token of three, ends an expression, as a
%% closing bracket does.
ends_expression({_, _, _}) -> true;
ends_expression({Kind, _}) -> lists:member(Kind, [')', ']', '}', '>>', 'receive']);
ends_expression(none) -> false.

depth({Kind, _}) ->
    case Kind of
        _ when Kind =:= '('; Kind =:= '#('; Kind =:= '['; Kind =:= '{'; Kind =:= '<<' -> 1;
        _ when Kind =:= ')'; Kind =:= ']'; Kind =:= '}'; Kind =:= '>>' -> -1;
        _ -> 0
    end;
depth(_) -> 0.

%% guide/style.md, report §5.6, §5.10: a field given or matched by the
%% variable of its own name is written as a pun, `Desk(=local)`, in every
%% text of Ernest that `ern format` does not lay out, and so does not write
%% so (report §11.6): an example of a module's doc block or an Ernest block
%% of the guide and the report that does not parse, or whose language the
%% formatter passes over, every Ernest block and shell input of every other
%% tracked document the paragraph listing reads, and every input of a
%% session's fixture. A module, and every example and block the formatter
%% lays out, are formatted_test_'s.
%%
%% A text the lexer refuses, a shell input or the catalog's example of the
%% lexer's own errors, holds no field and is passed over. No text is
%% excepted: the long pairs a test must show, the parser's and the
%% formatter's and the checker's `Some(x = x)`, are in the Erlang tests'
%% strings, which the rule does not read. Written with the rule, after the
%% sweep that made it hold
pun_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual([], [{File, line(First)} || {File, Tokens} <- unlaid_tokens(),
                                                  {First, _} <- long_pairs(Tokens)])
     end}.

%% Each text the pun rule reads that `ern format` does not lay out, as the
%% lexer's tokens: the examples of the modules' doc blocks and the Ernest
%% blocks of the guide and the report that the formatter leaves as they are
%% (ern_format:markdown/1), and the other documents' texts and the
%% sessions' inputs that pun_texts/0 reads.
unlaid_tokens() ->
    Examples = [{File, Fence} || File <- modules(),
                                 {Language, Fence} <- languaged_fences(doc_block_lines(File)),
                                 not laid_out(Language =:= "ernest", Fence)],
    Blocks = [{File, Fence}
              || File <- ?DOCUMENTS, {Language, Fence} <- languaged_fences(numbered(File)),
                 not laid_out(Language =:= "ernest" orelse lists:prefix("ernest-", Language),
                              Fence)],
    Others = [{File, Lines} || {File, Lines} <- Examples ++ Blocks, Lines =/= []],
    ?assert(length(Others) > 0),
    [{File, tokens(File, Lines)} || {File, Lines} <- Others] ++ document_tokens().

%% Report §11.6: whether `ern format` lays out an Ernest block of the
%% language it lays out, one that parses as a module or that §11.2 reads
%% as an example, as ern_format:example/1 asks.
laid_out(false, _Lines) ->
    false;
laid_out(true, Lines) ->
    Text = unicode:characters_to_binary(lists:join("\n", [Line || {_, Line} <- Lines])),
    element(1, ern_format:example(Text)) =:= ok.

%% Each text the pun rule reads, as the lexer's tokens.
pun_tokens() ->
    [{File, Tokens} || {File, _, Tokens} <- pun_texts()].

%% Each text the pun rule reads, as its numbered lines and the lexer's
%% tokens: the style's texts of Ernest, and those of every other tracked
%% document that lex, its fences and its console's inputs, and a session's
%% fixture's inputs.
pun_texts() ->
    written_texts() ++ input_texts().

%% Each text of Ernest a program is written in, as pun_texts/0 gives it:
%% the style's texts and the other documents' fences.
written_texts() ->
    [{File, Lines, tokens(File, Lines)} || {File, Lines} <- ernest_texts()]
        ++ document_fences().

%% Each input a user types, as pun_texts/0 gives it: a document's console
%% inputs and a session's fixture's inputs, each a line.
input_texts() ->
    Inputs = [{File, [{Number, Input}]}
              || File <- tracked_documents(), {Number, Input} <- inputs(numbered(File))]
        ++ [{File, [{Number, Input}]}
            || File <- ern_repository:files(["test/fixtures/session/*.in"]),
               {Number, Input} <- numbered(File)],
    ?assert(length(Inputs) > 100),
    lexed_texts(Inputs).

%% The tracked documents the paragraph listing reads.
tracked_documents() ->
    Documents = string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files -- '*.md'"
                                      " ':!docs/log/' ':!docs/proposals/'"),
                               "\n"),
    ?assert(length(Documents) > 20),
    Documents.

%% Texts that lex, each its file, its numbered lines and the lexer's tokens.
lexed_texts(Texts) ->
    [{File, Lines, Tokens} || {File, Lines} <- Texts, {ok, Tokens} <- [lexed(Lines)]].

%% The texts of the tracked documents but the style's own that lex, their
%% fences and their console's inputs, and a session's fixture's inputs.
document_texts() ->
    document_fences() ++ input_texts().

%% The fences of the tracked documents but the style's own that lex, as
%% lexed_texts/1 gives them.
document_fences() ->
    lexed_texts([{File, Fence} || File <- tracked_documents() -- ?DOCUMENTS,
                                  Fence <- fences(numbered(File)), Fence =/= []]).

document_tokens() ->
    [{File, Tokens} || {File, _, Tokens} <- document_texts()].

%% A text's tokens, their lines the file's, or `error` where the lexer
%% refuses it.
lexed([{First, _} | _] = Lines) ->
    case ern_lexer:tokenize(lists:join("\n", [Line || {_, Line} <- Lines])) of
        {ok, Tokens} -> {ok, [moved(Token, First - 1) || Token <- Tokens]};
        {error, _} -> error
    end.

%% The inputs of a document's ```console sessions, each a `> ` line's text
%% after the prompt.
inputs(Lines) ->
    inputs(Lines, false).

inputs([], _) -> [];
inputs([{Number, Line} | Rest], Inside) ->
    Trimmed = string:trim(Line, leading),
    case {lists:prefix("```", Trimmed), Inside} of
        {true, false} -> inputs(Rest, lists:prefix("```console", Trimmed));
        {true, true} -> inputs(Rest, false);
        {false, true} ->
            case Trimmed of
                "> " ++ Input -> [{Number, Input} | inputs(Rest, true)];
                _ -> inputs(Rest, true)
            end;
        {false, false} -> inputs(Rest, false)
    end.

%% The long pairs among a text's tokens, each a field given or matched by
%% the variable of its own name, `local = local`, as its two names' tokens:
%% a name, `=` and the same name alone, after a constructor's `(` or a `,`
%% within its parentheses, and before the next `,` or the `)`. A text that
%% is a fragment, an Erlang string of a test's program, may begin inside
%% the parentheses, so where no bracket stands open, a `,` before the pair
%% or none is enough: Appendix A has a name and `=` follow a `,` in a field
%% alone.
-spec long_pairs([ern_lexer:token()]) -> [{ern_lexer:token(), ern_lexer:token()}].
long_pairs(Tokens) ->
    long_pairs(Tokens, none, []).

%% Open is the brackets open, the innermost first, each `constructor` where
%% a type name stands before its `(`, and `other` otherwise.
long_pairs([{ident, _, Name} = First | [{'=', _}, {ident, _, Name} = Second, Next | _] = Rest],
           Before, Open) ->
    [{First, Second} || begins_field(Before, Open), ends_field(Next)]
        ++ long_pairs(Rest, First, Open);
long_pairs([Token | Rest], Before, Open) ->
    long_pairs(Rest, Token, opened(Token, Before, Open));
long_pairs([], _, _) ->
    [].

begins_field({'(', _}, [constructor | _]) -> true;
begins_field({',', _}, [constructor | _]) -> true;
begins_field({',', _}, []) -> true;
begins_field(none, []) -> true;
begins_field(_, _) -> false.

ends_field({Kind, _}) -> lists:member(Kind, [',', ')', eof]);
ends_field(_) -> false.

opened({'(', _}, {typename, _, _}, Open) -> [constructor | Open];
opened({Kind, _}, _, Open) when Kind =:= '('; Kind =:= '#('; Kind =:= '['; Kind =:= '{';
                                Kind =:= '<<' ->
    [other | Open];
opened({Kind, _}, _, [_ | Open]) when Kind =:= ')'; Kind =:= ']'; Kind =:= '}'; Kind =:= '>>' ->
    Open;
opened(_, _, Open) ->
    Open.

%% guide/style.md: a request whose only field is its reply declares it
%% positional, `Get(Reply(Int))`, and is passed to `Address.call` bare, in
%% every text the pun rule reads; a request of more fields names its reply.
%% The Erlang tests' strings are excepted, as the pun rule's are: they test
%% the language, where the named form is legal, and the rule does not read
%% them. Written with the rule, after the sweep that made it hold
positional_reply_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual([], [{File, line(Name)} || {File, Tokens} <- pun_tokens(),
                                                 Name <- named_replies(Tokens)])
     end}.

%% The constructors among a text's tokens declared with one field, a named
%% `Reply`, `Get(reply : Reply(Int))`, each as its name's token: a type's
%% name, `(`, a name, `:` and `Reply` with its arguments, and the `)` that
%% closes the constructor. Appendix A has a name and `:` follow a type's
%% name and its `(` in a constructor's field alone.
named_replies([{typename, _, _} = Name | [{'(', _}, {ident, _, _}, {':', _},
                                          {typename, _, 'Reply'}, {'(', _} | Arguments] = Rest]) ->
    [Name || closed(Arguments, 1)] ++ named_replies(Rest);
named_replies([_ | Rest]) ->
    named_replies(Rest);
named_replies([]) ->
    [].

%% Whether the constructor closes where the reply's arguments do, its one
%% field being the reply.
closed([{')', _} | _], 0) -> true;
closed(_, 0) -> false;
closed([Token | Rest], Depth) -> closed(Rest, Depth + depth(Token));
closed([], _) -> false.

%% guide/style.md, report §2.5: a chain of `<>` that joins a string
%% literal to a name or a field, bare or through the `toString` of a
%% `Char`, an `Int`, a `Float`, a `Bool` or a `Path`, is one
%% interpolation, any other value in it bound first and held, and an
%% interpolation holds text beside its holes, in every text the pun rule
%% reads. Both operands of `<>` have one type (§4.8), so the tokens decide.
%%
%% A chain that holds a string between double quotes, and a hole or what a
%% hole holds, has each operand but its literals reported, wherever it
%% stands; literals joined to literals, a long interpolation split, are
%% not. No text is excepted: the long forms a test must show are in the
%% Erlang tests' strings, which the rule does not read. Written with the
%% rule, after the sweep that made it hold
interpolation_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual([], [{File, line(Token)} || {File, Lines, Tokens} <- pun_texts(),
                                                  Token <- unwritten_holes(Lines, Tokens)])
     end}.

%% guide/style.md: the strings between double quotes side by side in a
%% chain of `<>`, whatever stands before or after them, are one text; a text
%% too long for its line is split into strings joined by `<>`, after each
%% run of line ends, `\n` or `\r\n`, that more text follows and, where a
%% line of its text still does not fit, after the last space that fits, the
%% space ending its string; a word too long for its line stands alone on it;
%% no string holds holes alone, a line end beside a hole being text; and a
%% text that fits its line is one string; in every text the pun rule reads
%% but the inputs a user types, a console's and a session fixture's, which
%% test what is typed, `<>` among it.
%%
%% A run is the strings between double quotes that stand side by side in
%% one chain of `<>`, a raw string never among them. Its line is
%% line_length_test's 100 columns, the run laid out as `ern format` lays
%% it: the first string where it stands, each further one on a line of its
%% own after `<> `, a step in from the chain's first operand, and the last
%% carrying what followed it. A word that fits no line stands alone on its
%% line, whose length is line_length_test's to report, and so is a string
%% alone too long for its line, which a pattern, a `foreign fn`'s
%% implementation and a `receive` guard cannot split. Written with the
%% rule, after the sweep that made it hold
split_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual([], [{File, line(First), Expected}
                           || {File, Lines, Tokens} <- written_texts(),
                              {First, Expected} <- unsplit(File, Lines, Tokens)])
     end}.

%% Each run of a text laid out otherwise than the rule lays it out, as its
%% first token and the strings the rule gives, each its text between its
%% quotes.
unsplit(File, Lines, Tokens) ->
    Original = maps:from_list(numbered(File)),
    Width = fun(Line, Column) ->
                {Line, Text} = lists:keyfind(Line, 1, Lines),
                Offset = case maps:find(Line, Original) of
                             {ok, Whole} -> string:length(Whole) - string:length(Text);
                             error -> 0
                         end,
                Offset + string:length(lists:sublist(Text, Column - 1))
            end,
    [{First, Expected}
     || {Operands, Operators} <- string_chains(items([raw_marked(Token, Lines)
                                                     || Token <- Tokens])),
        [First | _] = Run <- runs(Operands),
        Expected <- [run_laid(Run, Operands, Operators, Lines, Width)],
        Expected =/= [string_text(Token, Lines) || Token <- Run]].

%% Report §2.6: the chains of `<>` among items, at each level, each its
%% operands as {Kind, First} in order and its operators' tokens.
string_chains(Items) ->
    level_chains(Items) ++ lists:append([string_chains(Inner) || {group, _, Inner} <- Items]).

%% Report §2.6, Appendix A: the chains of `<>` at one level, each operand
%% a `Unary` and the operators of level 1 that bind tighter. `+` and `-`
%% share `<>`'s level and associate left, so an operand of either ends the
%% chain before it, and the whole is an operand of the next.
level_chains([]) ->
    [];
level_chains(Items) ->
    case operand(Items) of
        {Operand, Rest} -> level_chain(Rest, [Operand], []);
        none -> level_chains(tl(Items))
    end.

level_chain([{Operator, _} = Token | Rest], Operands, Operators)
  when Operator =:= '<>'; Operator =:= '+'; Operator =:= '-' ->
    case operand(Rest) of
        {Operand, After} when Operator =:= '<>' ->
            level_chain(After, [Operand | Operands], [Token | Operators]);
        {_, After} ->
            {_, First} = lists:last(Operands),
            [{lists:reverse(Operands), lists:reverse(Operators)}
             | level_chain(After, [{other, First}], [])];
        none ->
            [{lists:reverse(Operands), lists:reverse(Operators)} | level_chains(Rest)]
    end;
level_chain(Rest, Operands, Operators) ->
    [{lists:reverse(Operands), lists:reverse(Operators)} | level_chains(Rest)].

%% The runs of a chain's operands, each the tokens of strings between
%% double quotes side by side; a string alone in its chain is no run, and
%% one alone between other operands is a run of one.
runs([{_, _}]) ->
    [];
runs(Operands) ->
    quoted_runs(Operands, []).

quoted_runs([{Kind, Token} | Rest], Run) when Kind =:= string; Kind =:= interpolation ->
    quoted_runs(Rest, [Token | Run]);
quoted_runs([_ | Rest], Run) ->
    [lists:reverse(Run) || Run =/= []] ++ quoted_runs(Rest, []);
quoted_runs([], Run) ->
    [lists:reverse(Run) || Run =/= []].

%% A string token's text between its quotes, as written, which a line
%% break never stands in (report §2.5); moved/2 moved its line alone.
string_text(Token, Lines) ->
    {Line, Column, {_, EndColumn}, _} = element(2, Token),
    {Line, Text} = lists:keyfind(Line, 1, Lines),
    lists:sublist(Text, Column + 1, EndColumn - Column - 2).

%% The strings the rule lays a run out as: its text whole where it fits its
%% line, and otherwise split after each run of line ends and at the last space
%% that fits. The first stands where the run's first string stands, a
%% further one after the `<> ` of a line a step in from the chain's first
%% operand, where the chain breaks already its operators' column, and the
%% last carries what follows the run on its line.
run_laid([First | _] = Run, Operands, Operators, Lines, Width) ->
    Text = lists:append([string_text(Token, Lines) || Token <- Run]),
    Last = lists:last(Run),
    {LastLine, _, {_, LastEnd}, _} = element(2, Last),
    {LastLine, LastText} = lists:keyfind(LastLine, 1, Lines),
    After = string:length(string:trim(lists:nthtail(LastEnd - 1, LastText), trailing)),
    Start = token_width(First, Width),
    Step = case [Operator || Operator <- Operators, begins_line(Operator, Lines)] of
               [Broken | _] -> token_width(Broken, Width) + 3;
               [] -> token_width(element(2, hd(Operands)), Width) + 4 + 3
           end,
    case Start + string:length(Text) + 2 + After =< 100 of
        true -> [Text];
        false -> split_lines(units(Text), Start, Step, After)
    end.

token_width(Token, Width) ->
    {Line, Column, _, _} = element(2, Token),
    Width(Line, Column).

begins_line(Token, Lines) ->
    {Line, Column, _, _} = element(2, Token),
    {Line, Text} = lists:keyfind(Line, 1, Lines),
    string:trim(lists:sublist(Text, Column - 1)) =:= "".

%% Report §2.5: a string's text as its units, each a character, an escape
%% or a hole, as written: {line_end, Text} for `\n` and `\r\n`, {hole,
%% Text} for a hole, and {text, Text} for the rest.
units([]) ->
    [];
units("\\r\\n" ++ Rest) ->
    [{line_end, "\\r\\n"} | units(Rest)];
units("\\n" ++ Rest) ->
    [{line_end, "\\n"} | units(Rest)];
units("\\{" ++ Rest) ->
    {Inside, [$} | After]} = lists:splitwith(fun(Char) -> Char =/= $} end, Rest),
    [{hole, "\\{" ++ Inside ++ "}"} | units(After)];
units("\\u{" ++ Rest) ->
    {Inside, [$} | After]} = lists:splitwith(fun(Char) -> Char =/= $} end, Rest),
    [{text, "\\u{" ++ Inside ++ "}"} | units(After)];
units([$\\, Char | Rest]) ->
    [{text, [$\\, Char]} | units(Rest)];
units([Char | Rest]) ->
    [{text, [Char]} | units(Rest)].

unit_text({_, Text}) -> Text.

text_of(Units) ->
    lists:append([unit_text(Unit) || Unit <- Units]).

%% The lines of a text, each after a run of line ends that more text follows,
%% a line of holes alone kept with the one before it, each line split at
%% its spaces; the first line starts at Start, the others at Step, and the
%% last carries After.
split_lines(Units, Start, Step, After) ->
    Pieces = newline_lines(Units),
    Count = length(Pieces),
    lists:append([spaced(Piece, case Index of 1 -> Start; _ -> Step end,
                         Step, case Index of Count -> After; _ -> 0 end)
                  || {Index, Piece} <- lists:enumerate(Pieces)]).

newline_lines(Units) ->
    joined_holes(cut_newlines(Units, [])).

cut_newlines([{line_end, _} = LineEnd | Rest], Acc) ->
    {LineEnds, More} = lists:splitwith(fun(Unit) -> element(1, Unit) =:= line_end end, Rest),
    Line = lists:reverse(Acc, [LineEnd | LineEnds]),
    case More of
        [] -> [Line];
        _ -> [Line | cut_newlines(More, [])]
    end;
cut_newlines([Unit | Rest], Acc) ->
    cut_newlines(Rest, [Unit | Acc]);
cut_newlines([], []) ->
    [];
cut_newlines([], Acc) ->
    [lists:reverse(Acc)].

joined_holes([Line, Next | Rest]) ->
    case holes_alone(Next) of
        true -> joined_holes([Line ++ Next | Rest]);
        false -> [Line | joined_holes([Next | Rest])]
    end;
joined_holes(Lines) ->
    Lines.

%% Whether units are holes alone, a line end being text.
holes_alone(Units) ->
    Units =/= [] andalso lists:all(fun({hole, _}) -> true; (_) -> false end, Units).

%% A line of a text as strings, split after the last space that fits each,
%% `"` and `"` around it from At, the last carrying After; a word that fits
%% no line stands alone on its line, and no string holds holes alone.
spaced(Units, At, Step, After) ->
    case At + string:length(text_of(Units)) + 2 + After =< 100 of
        true ->
            [text_of(Units)];
        false ->
            case cut(Units, At) of
                none -> [text_of(Units)];
                {Before, Rest} -> [text_of(Before) | spaced(Rest, Step, Step, After)]
            end
    end.

%% Units cut after the last space that fits from At, or the first where
%% none fits, leaving no string of holes alone on either side.
cut(Units, At) ->
    Cuts = [Index || {Index, {text, " "}} <- lists:enumerate(Units), Index < length(Units),
                     not holes_alone(lists:sublist(Units, Index)),
                     not holes_alone(lists:nthtail(Index, Units))],
    Fitting = [Index || Index <- Cuts,
                        At + string:length(text_of(lists:sublist(Units, Index))) + 2 =< 100],
    case {Fitting, Cuts} of
        {[_ | _], _} -> lists:split(lists:last(Fitting), Units);
        {[], [Index | _]} -> lists:split(Index, Units);
        {[], []} -> none
    end.

%% The first token of each operand that should be a hole or bound and
%% held, and each interpolation of holes alone.
unwritten_holes(Lines, Tokens) ->
    joined(items([raw_marked(Token, Lines) || Token <- Tokens]))
        ++ [Token || {interpolation, _, Parts} = Token <- Tokens,
                     lists:all(fun is_tuple/1, Parts)].

%% Report §2.5: a raw string, between backticks, holds no hole; its first
%% character tells it.
raw_marked({string, {Line, Column, _, _} = Position, Text} = Token, Lines) ->
    {Line, Source} = lists:keyfind(Line, 1, Lines),
    case lists:nth(Column, Source) of
        $` -> {raw, Position, Text};
        _ -> Token
    end;
raw_marked(Token, _) ->
    Token.

%% Tokens as items, each a token or a bracket with the items it holds,
%% {group, Open, Items}. A closing bracket ends the group open, whichever
%% it is; one with none open, in a fragment, is an item.
items(Tokens) ->
    case grouped(Tokens) of
        {Items, []} -> Items;
        {Items, [Close | Rest]} -> Items ++ [Close | items(Rest)]
    end.

%% The items up to the closing bracket that ends them, and the rest from
%% that bracket on.
grouped([]) ->
    {[], []};
grouped([Token | Rest] = Tokens) ->
    case depth(Token) of
        -1 ->
            {[], Tokens};
        1 ->
            {Inner, After} = grouped(Rest),
            {Items, Remaining} = grouped(after_close(After)),
            {[{group, Token, Inner} | Items], Remaining};
        0 ->
            {Items, Remaining} = grouped(Rest),
            {[Token | Items], Remaining}
    end.

after_close([]) -> [];
after_close([_ | Rest]) -> Rest.

%% The operands to report among items and within each of their groups.
joined(Items) ->
    lists:append([reported(Operands) || {Operands, _} <- string_chains(Items)]).

%% Each operand but a literal, where the chain holds a string between
%% double quotes and a hole or what a hole holds.
reported(Operands) ->
    Kinds = [Kind || {Kind, _} <- Operands],
    Quoted = lists:member(string, Kinds) orelse lists:member(interpolation, Kinds),
    Holed = lists:member(interpolation, Kinds) orelse lists:member(held, Kinds),
    case Quoted andalso Holed of
        true -> [First || {Kind, First} <- Operands,
                          Kind =:= held orelse Kind =:= other];
        false -> []
    end.

%% An operand as {Kind, First}, its first token and its kind: `string`,
%% `interpolation` or `raw` for a literal, `held` where a hole holds it,
%% and `other`; and the items after it. None where no operand begins.
operand(Items) ->
    case unary(Items) of
        {Operand, Rest} -> factors(Rest, Operand);
        none -> none
    end.

factors([{Operator, _} | Rest] = Items, {_, First} = Operand)
  when Operator =:= '*'; Operator =:= '/'; Operator =:= '%' ->
    case unary(Rest) of
        {_, After} -> factors(After, {other, First});
        none -> {Operand, Items}
    end;
factors(Rest, Operand) ->
    {Operand, Rest}.

unary([{Prefix, _} = First | Rest]) when Prefix =:= '-'; Prefix =:= '!' ->
    case primary(Rest) of
        {_, After} -> {{other, First}, After};
        none -> none
    end;
unary(Items) ->
    primary(Items).

%% A `Primary` with its calls and selections. `match` and `receive` begin
%% none here: the expression after `match` is read as any other, and the
%% braces of clauses are a group.
primary([{Kind, _, _} = First | Rest]) when Kind =:= string; Kind =:= interpolation;
                                            Kind =:= raw ->
    case postfix(Rest) of
        {[], After} -> {{Kind, First}, After};
        {_, After} -> {{other, First}, After}
    end;
primary([{Kind, _, _} = First | _] = Items) when Kind =:= typename; Kind =:= ident ->
    {Name, AfterName} = qualified(Items),
    {Postfix, After} = postfix(AfterName),
    {{held(Name, Postfix), First}, After};
primary([{group, Open, _} | Rest]) ->
    {_, After} = postfix(Rest),
    {{other, Open}, After};
primary([{Kind, _, _} = First | Rest]) when Kind =:= int; Kind =:= float; Kind =:= char;
                                            Kind =:= bool ->
    {_, After} = postfix(Rest),
    {{other, First}, After};
primary(_) ->
    none.

%% The calls and selections after a primary, and the items after them.
postfix([{'.', _} = Dot, {ident, _, _} = Name | Rest]) ->
    {Postfix, After} = postfix(Rest),
    {[Dot, Name | Postfix], After};
postfix([{group, {'(', _}, _} = Call | Rest]) ->
    {Postfix, After} = postfix(Rest),
    {[Call | Postfix], After};
postfix(Rest) ->
    {[], Rest}.

%% A qualified name's tokens, its type names each with its `.`, and the
%% items after it.
qualified([{typename, _, _} = Type, {'.', _} = Dot, {Kind, _, _} = Next | Rest])
  when Kind =:= typename; Kind =:= ident ->
    {Name, After} = qualified([Next | Rest]),
    {[Type, Dot | Name], After};
qualified([Token | Rest]) ->
    {[Token], Rest};
qualified([]) ->
    {[], []}.

%% A name or a field, or the `toString` of one of the five types called on
%% one, is held; anything else, a constructor among it, is no hole's.
held([{typename, _, Type}, {'.', _}, {ident, _, toString}],
     [{group, {'(', _}, Argument}]) ->
    case lists:member(Type, ['Char', 'Int', 'Float', 'Bool', 'Path']) andalso named(Argument) of
        true -> held;
        false -> other
    end;
held(Name, Postfix) ->
    case named(Name ++ Postfix) of
        true -> held;
        false -> other
    end.

%% Whether items are a name, qualified or not, or a field selected from
%% one, at any depth.
named(Items) ->
    case qualified(Items) of
        {[], _} -> false;
        {Name, Rest} -> element(1, lists:last(Name)) =:= ident andalso selections(Rest)
    end.

selections([{'.', _}, {ident, _, _} | Rest]) -> selections(Rest);
selections(Rest) -> Rest =:= [].

%% guide/style.md's glossary, *errorText*: an `Io.Error` or a `Json.Error`
%% in words, `Io.errorText(error)` or `Json.errorText(error)`, is bound as
%% `errorText`, not as `reason`, which names a `Reason`, in every text the
%% pun rule reads. A regression test, written after the sweep that renamed
%% every `reason` bound to one
error_text_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual([], [{File, line(Name)} || {File, _, Tokens} <- pun_texts(),
                                                 Name <- misnamed_error_texts(Tokens)])
     end}.

%% The name token of each `let` that binds `Io.errorText(...)` or
%% `Json.errorText(...)` to a name other than `errorText`.
misnamed_error_texts([{'let', _}, {ident, _, Name} = Token, {'=', _}, {typename, _, Module},
                      {'.', _}, {ident, _, errorText}, {'(', _} | Rest])
  when Name =/= errorText, Module =:= 'Io' orelse Module =:= 'Json' ->
    [Token | misnamed_error_texts(Rest)];
misnamed_error_texts([_ | Rest]) ->
    misnamed_error_texts(Rest);
misnamed_error_texts([]) ->
    [].

%% A token's line, the first of its position, which ern_parser reads so too.
line(Token) ->
    {Line, _, _, _} = element(2, Token),
    Line.

%% A token whose line is a number of lines further down; only its line is
%% read here.
moved(Token, Offset) ->
    {Line, Column, End, Previous} = element(2, Token),
    setelement(2, Token, {Line + Offset, Column, End, Previous}).

%% docs/code_style.md: every Erlang module is ern_<thing>, unique across the
%% repository, and a module compiled from an Ernest source is ern@<namespace>;
%% the one exception is a vendored file, which THIRD_PARTY_LICENSES names
module_name_test() ->
    ErlangFiles = ern_repository:files(["src/**/*.erl", "test/*.erl", "test/bench/*.erl",
                                         "tools/**/*.erl"]),
    ?assert(length(ErlangFiles) > 20),
    Names = [filename:basename(File, ".erl") || File <- ErlangFiles],
    ?assertEqual([], [Name || Name <- Names, string:prefix(Name, "ern_") =:= nomatch,
                              not vendored(Name)]),
    %% the module attribute agrees with the file name, so a grep finds both
    ?assertEqual([], [File || File <- ErlangFiles,
                              not has_line(File, "-module(" ++ filename:basename(File, ".erl")
                                                 ++ ").")]),
    %% unique across the repository, which the directory no longer disambiguates
    ?assertEqual([], Names -- lists:usort(Names)),
    Sources = lists:usort(ern_repository:files(["src/stdlib/**/*.ern"])),
    ?assert(length(Sources) > 10),
    ?assertEqual([], [File || File <- Sources, not compiled_as(File)]).

%% editors/emacs/README.md: the lines an init file needs are in the README
%% and in the header of editors/emacs/ernest-mode.el, which is installed
%% alone, and the two give the same lines in the same order
emacs_installation_test() ->
    Readme = ern_repository:read("editors/emacs/README.md"),
    Mode = ern_repository:read("editors/emacs/ernest-mode.el"),
    Blocks = tl(binary:split(Readme, <<"```elisp\n">>, [global])),
    FromReadme = lists:append([lines(hd(binary:split(Block, <<"```">>))) || Block <- Blocks]),
    [_, AfterHead] = binary:split(Mode, <<";;; Installation:\n">>),
    [Installation, _] = binary:split(AfterHead, <<";;; Code:\n">>),
    FromHeader = [Line
                  || <<";;     ", Line/binary>> <- binary:split(Installation, <<"\n">>, [global])],
    ?assert(length(FromReadme) >= 5),
    ?assertEqual(FromReadme, FromHeader).

lines(Text) ->
    [Line || Line <- binary:split(Text, <<"\n">>, [global]), Line =/= <<>>].

%% docs/design/emacs_mode.md: the Emacs mode restates §2.4's reserved words, but
%% true and false, which it paints as constants, and a subset of §2.6's
%% symbols, so a test keeps the two equal. It found `=>`
%% and `do`, which the mode painted and the language does not have.
%% report §2.4, Appendix A
emacs_mode_mirrors_the_lexer_test() ->
    Lexer = unicode:characters_to_list(ern_repository:read("src/toolchain/lexer/ern_lexer.erl")),
    Mode = unicode:characters_to_list(ern_repository:read("editors/emacs/ernest-mode.el")),
    ?assertEqual(lists:sort(atoms_of(Lexer, "-define(RESERVED,")),
                 lists:sort(strings_of(Mode, "(defconst ernest-reserved-words"))),
    Symbols = strings_of(Lexer, "-define(SYMBOLS,"),
    ?assert(length(Symbols) > 20),
    Painted = strings_of(Mode, "(defconst ernest-operators"),
    ?assert(length(Painted) > 5),
    ?assertEqual([], Painted -- Symbols).

%% docs/design/emacs_mode.md: the Emacs mode restates how tightly each binary
%% operator binds, which places a line an operator opens, so a test keeps
%% its table equal to the parser's. Written with the table.
%% report §2.6
emacs_mode_mirrors_the_parser_test() ->
    Parser = unicode:characters_to_list(
               ern_repository:read("src/toolchain/parser/ern_parser.erl")),
    Mode = unicode:characters_to_list(ern_repository:read("editors/emacs/ernest-mode.el")),
    {match, InParser} = re:run(Parser, "^precedence\\('([^']+)'\\) -> \\{([0-9]+),",
                               [global, multiline, {capture, all_but_first, list}]),
    {match, InMode} = re:run(body(Mode, "(defconst ernest--precedence"),
                             "\\(\"([^\"]+)\" \\. ([0-9]+)\\)",
                             [global, {capture, all_but_first, list}]),
    ?assert(length(InParser) > 10),
    ?assertEqual(lists:sort(InParser), lists:sort(InMode)).

%% The strings, or the atoms, of the list that opens at Marker: the same
%% two shapes in Erlang and in Elisp.
strings_of(Text, Marker) ->
    case re:run(body(Text, Marker), "\"([^\"]*)\"", [global, {capture, all_but_first, list}]) of
        {match, Found} -> [String || [String] <- Found];
        nomatch -> []
    end.

atoms_of(Text, Marker) ->
    [string:trim(Piece, both, "' \n\t") || Piece <- string:split(body(Text, Marker), ",", all)].

%% From the list that opens after Marker to the bracket that closes it. A
%% bracket inside a string is not one: the symbol table lists "(" and ")".
body(Text, Marker) ->
    Rest = string:find(Text, Marker),
    ?assertNotEqual(nomatch, Rest),
    {_, [Open | Body]} = string:take(string:slice(Rest, length(Marker)), "[(", true),
    Close = case Open of $[ -> $]; $( -> $) end,
    scan(Body, Open, Close, 0, []).

scan([], _, _, _, Acc) -> lists:reverse(Acc);
scan([$" | Rest], Open, Close, Depth, Acc) -> in_string(Rest, Open, Close, Depth, [$" | Acc]);
scan([Char | Rest], Open, Close, Depth, Acc) when Char =:= Open ->
    scan(Rest, Open, Close, Depth + 1, [Char | Acc]);
scan([Char | _], _, Close, 0, Acc) when Char =:= Close -> lists:reverse(Acc);
scan([Char | Rest], Open, Close, Depth, Acc) when Char =:= Close ->
    scan(Rest, Open, Close, Depth - 1, [Char | Acc]);
scan([Char | Rest], Open, Close, Depth, Acc) -> scan(Rest, Open, Close, Depth, [Char | Acc]).

in_string([$\\, Char | Rest], Open, Close, Depth, Acc) ->
    in_string(Rest, Open, Close, Depth, [Char, $\\ | Acc]);
in_string([$" | Rest], Open, Close, Depth, Acc) -> scan(Rest, Open, Close, Depth, [$" | Acc]);
in_string([Char | Rest], Open, Close, Depth, Acc) ->
    in_string(Rest, Open, Close, Depth, [Char | Acc]);
in_string([], _, _, _, Acc) -> lists:reverse(Acc).

%% THIRD_PARTY_LICENSES names every borrowed file, so the exception is checked
%% rather than listed twice.
vendored(Name) ->
    string:find(ern_repository:read("THIRD_PARTY_LICENSES"), Name ++ ".erl") =/= nomatch.

%% build/stdlib holds the standard library, each module in the .erc of its
%% path, under the Erlang name erlang_module/1 gives it.
compiled_as(Relative) ->
    Component = filename:rootname(filename:basename(Relative)),
    Erc = filename:join([?ROOT, "build", "stdlib", Component ++ ".erc"]),
    case file:read_file(Erc) of
        {ok, Beam} ->
            {ok, {Module, _}} = beam_lib:chunks(Beam, []),
            Module =:= ern_namespace:erlang_module(ern_namespace:namespace([Component]));
        {error, _} ->
            false
    end.

has_line(Relative, Line) ->
    lists:member(Line, [Text || {_, Text} <- numbered(Relative)]).

%% A file's numbered lines as text_lines/1 reads them, each a string.
numbered(Relative) ->
    [{Number, unicode:characters_to_list(Line)} || {Number, Line} <- text_lines(Relative)].
