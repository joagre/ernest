%% The documents held to what they name: every `§x.y`, appendix by its
%% letter, and `E.n` written in a live document or in the code names a
%% heading of the report, and `guide §x.y`, `the guide's §x.y` and the
%% guide's own bare `§x.y` a heading of the guide, docs/log/
%% being history and not checked; the contents lists, the tour's blocks,
%% the paths the documents and the toolchain's comments name, the release's
%% pages, the third parties' licenses, the glossary, the fault causes, the
%% log's index, the runtime's tables and frames as its design note, §12.6 and
%% the map name them, why.md's claims and the README's, why.md's count of
%% the reserved words, the reviews' counts of their readers, the shell's
%% modules and the loads are each current; and the lists
%% docs/development.md's *Lists in two places* names are kept by hand. What
%% a user reads, CHANGES.md among it, names no step of the plan.
-module(ern_docs_tests).

-include_lib("eunit/include/eunit.hrl").

-export([write_contents/0]).

-define(ROOT, "..").

%% The report's five files (report §0), the language's, the runtime's, the
%% toolchain's, the shell's and the standard library's, which are one report.
-define(REPORT, ["report/language.md", "report/runtime.md", "report/toolchain.md",
                 "report/shell.md", "report/library.md"]).

%% The documents with a contents list, and the lines that bound it.
-define(CONTENTS, ?REPORT ++ ["guide/language.md"]).
%% The document the site's generator renders as the guide in its test
%% (ern_site_tests).
-define(SITE_FIXTURE, "test/fixtures/site/tree/guide/language.md").
-define(BEGIN, <<"<!-- contents -->">>).
-define(END, <<"<!-- /contents -->">>).

%% Each frame of the runtime's own (report §12.6) by its body's tag, with the
%% words the runtime's design note and §12.6's *What passes* name it by, a
%% `kill`'s backticks aside.
-define(FRAMES, [{adapted, "a message to an adapted address"}, {spawn, "a spawn"},
                 {answer, "its answer"}, {compute, "a compute"}, {find, "a find"},
                 {utilization, "a utilization"}, {telling, "a node's telling"},
                 {call_waits, "that a call waits"}, {call_over, "that it is over"},
                 {kill, "a kill of a process"}, {node_ends, "that a node ends"},
                 {restarted, "a restart of a process"},
                 {watchers_told, "that its watchers there have been told"},
                 {reach_request, "the request for a reach"}, {reach, "the reach"},
                 {lacks, "the lacks"}, {code_frame, "a code frame"}]).

%% Each process of the runtime's that serves the whole node and sends a peer
%% a signal of its own (report §8.7), by the module and the function that
%% start it, with the words docs/design/nodes.md names it by where it waits
%% on no peer.
-define(UNWAITING, [{{ern_rt, killer}, "the killer"}, {{ern_rt, reaper}, "the reaper"},
                    {{ern_exchange, start}, "the exchange's process"}]).

%% The code that reads a peer's frames: the gateway, which reads some
%% itself and hands the rest on, the worker for the peer, whose reader is
%% ern_peer:frame/2, and the exchange.
-define(FRAME_READERS, ["src/nodes/ern_gateway.erl", "src/runtime/ern_peer.erl",
                        "src/nodes/ern_exchange.erl"]).

%% report §11, docs/development.md "Building": `make test-docs`
%% A regression test for the possessive, `the guide's §x.y`, once read as
%% a bare `§x.y`, the report's, and for `the deployment guide's §x.y`, once
%% read as the language guide's, and for a list after a document's name,
%% `report §4.6, §8.5`, once read with its later sections bare
%% (docs/design/site.md *Links*); it does
%% not read a curly apostrophe, which no document writes before a `§`, nor
%% a citation whose words a line break parts. The site's fixture stands as
%% the guide where the site's generator renders it (ern_site_tests), so its
%% bare citations are its own sections, as the guide's are. The
%% citations are read by tools/citations.ern alone, which the site's links
%% and the documents' listing read them by.
citations_resolve_test_() ->
    {timeout, 60, fun citations_resolve/0}.

citations_resolve() ->
    Guide = ern_repository:read("guide/language.md"),
    Fixture = ern_repository:read(?SITE_FIXTURE),
    Sections = #{report => section_numbers(report()), guide => section_numbers(Guide),
                 deployment => section_numbers(ern_repository:read("guide/deployment.md"))},
    %% a review's findings, beside the plan while they are open, cite each
    %% document as their readers did, the guide's sections bare beside the
    %% report's, and the list goes when its items are decided
    Live = (documents() -- ["docs/findings.md", ?SITE_FIXTURE])
        ++ examples() ++ stdlib() ++ shell() ++ tools() ++ toolchain(),
    %% a console of the guide quotes the toolchain, whose citations are
    %% the report's (report §11.5), held to it by docs/diagnostics.md; the
    %% fixture is read as the guide is, its sections its own
    Dangling =
        [Citation || {_, Document, Section} = Citation <- cited(?ROOT, Live),
                     not lists:member(Section, maps:get(Document, Sections))]
        ++ [{?SITE_FIXTURE, Document, Section}
            || {_, Document, Section} <- cited_as_the_guide(without_consoles(Fixture)),
               not lists:member(Section, maps:get(Document, Sections#{guide =>
                                                                       section_numbers(Fixture)}))]
        ++ [Citation || {_, Document, Section} = Citation
                            <- cited_as_the_guide(without_consoles(Guide)),
                        not lists:member(Section, maps:get(Document, Sections))],
    ?assert(length(Live) > 250),
    ?assertEqual([], Dangling).

%% docs/design/site.md *Anchors*: a part of a section, a heading numbered
%% below its section's, is cited by its name, `§11.2's **What a node
%% holds**`, and never by its number, a `§` before three numbers, which no
%% tool reads: tools/citations.ern reads it as its section and the rest as
%% text. A live document or the code may cite another specification's
%% section so, after its name, `RFC 9110 §6.6.1`. Written with the parts'
%% anchors on the site, a regression test.
no_part_cited_by_number_test_() ->
    {timeout, 60, fun no_part_cited_by_number/0}.

no_part_cited_by_number() ->
    Live = (documents() -- ["docs/findings.md"]) ++ ["guide/language.md"]
        ++ examples() ++ stdlib() ++ shell() ++ tools() ++ toolchain(),
    ?assert(length(Live) > 250),
    ?assertEqual([], [{File, Cited}
                      || File <- Live,
                         {match, Found} <- [re:run(ern_repository:read(File),
                                                   "(?<!RFC [0-9]{4} )§[0-9]+\\.[0-9]+\\.[0-9]+",
                                                   [global, unicode, {capture, first, binary}])],
                         [Cited] <- Found]).

%% Every citation of the files, paths from Dir, as tools/citations.ern reads
%% them: {File, Document, Section}, a bare one the document's that the
%% file's path names, and an appendix's section as section_numbers/1 names
%% it, `Appendix E`.
cited(Dir, Files) ->
    Run = filename:absname("../bin/ern") ++ " run "
        ++ filename:absname("../build/tools/citations.erc"),
    Output = ern_integration_tests:succeed(Run ++ " " ++ lists:join(" ", Files), [{cd, Dir}]),
    [{File, list_to_atom(Document), appendix_section(Section)}
     || Line <- string:lexemes(binary_to_list(Output), "\n"),
        [File, Document, Section] <- [string:split(Line, "\t", all)]].

appendix_section([Letter]) when Letter >= $A, Letter =< $Z -> "Appendix " ++ [Letter];
appendix_section(Section) -> Section.

%% The citations of Text where it stands as the guide, its bare `§` the
%% guide's own.
cited_as_the_guide(Text) ->
    ern_helpers:tmp("ern_docs_cited_",
                    fun(Dir) ->
                        ok = filelib:ensure_path(filename:join(Dir, "guide")),
                        ok = file:write_file(filename:join(Dir, "guide/language.md"), Text),
                        cited(Dir, ["guide/language.md"])
                    end).

%% The document without its fenced console blocks.
without_consoles(Document) ->
    re:replace(Document, "```console\n.*?\n```", "", [global, dotall, {return, binary}]).

%% The blocks of Document, a path from the repository's root, whose fences
%% open on Lines, recorded as blocks this test checks, which
%% tools/documents.ern's listing reads (ern_helpers:record_checked/3).
recorded(Document, Lines) ->
    ok = ern_helpers:record_checked(?MODULE, filename:join(?ROOT, Document), Lines).

%% tour/README.md, report §11.6: each `ernest` block of the
%% tour under a chapter's heading, `## 5. Per key`, is that chapter's
%% program as tour/5/ holds it, so that the tour shows what its tests run.
%% A block is one of the chapter's files, or the file with some of its
%% paragraphs left out, a paragraph being a run of lines between blank
%% ones: the block's paragraphs are the file's, each whole and byte for
%% byte, in the file's order, one blank line between two. A blank line of
%% the block so stands for the file's, or for the paragraphs left out
%% there, and no block shows part of a paragraph. The files are `ern
%% format`'s layout (report §11.6), which writes no two blank lines
%% together.
%%
%% A block that is not so, or stands under no chapter's heading, is named
%% by its chapter and its first line. A regression test, written after the
%% tour's blocks; it does not cover the console blocks, which
%% ern_tour_tests runs, nor which file the prose says a block shows.
tour_blocks_shown_test() ->
    Lines = binary:split(ern_repository:read("tour/README.md"), <<"\n">>, [global]),
    Blocks = tour_blocks(lists:enumerate(Lines)),
    ?assertNotEqual([], Blocks),
    recorded("tour/README.md", [Number || {Number, _, _} <- Blocks]),
    ?assertEqual([], [{Chapter, unicode:characters_to_list(hd(binary:split(Text, <<"\n">>)))}
                      || {_, Chapter, Text} <- Blocks, not shown(Chapter, Text)]).

%% The tour's `ernest` blocks, each with the line its fence opens on, the
%% number of the chapter whose heading it stands under, or none, and its
%% text (ern_helpers:blocks/1).
tour_blocks(Numbered) ->
    [{Number, chapter(Heading), iolist_to_binary(lists:join(<<"\n">>, Code))}
     || {Number, Heading, <<"ernest">>, Code} <- ern_helpers:blocks(Numbered)].

%% "5" for `## 5. Per key`, and none for a heading that is no chapter's.
chapter(none) ->
    none;
chapter(Heading) ->
    case re:run(Heading, "^## ([0-9]+)\\. ", [{capture, all_but_first, list}]) of
        {match, [Number]} -> Number;
        nomatch -> none
    end.

%% Whether Text is one of the chapter's files, or such a file with some of
%% its paragraphs left out.
shown(none, _) ->
    false;
shown(Chapter, Text) ->
    lists:any(fun(File) ->
                  among(paragraphs(Text), paragraphs(string:chomp(ern_repository:read(File))))
              end, ern_repository:files(["tour/" ++ Chapter ++ "/*.ern"])).

paragraphs(Text) ->
    binary:split(Text, <<"\n\n">>, [global]).

%% Whether Shown are among Paragraphs, in their order.
among([], _) -> true;
among(_, []) -> false;
among([Paragraph | Shown], [Paragraph | Rest]) -> among(Shown, Rest);
among(Shown, [_ | Rest]) -> among(Shown, Rest).

%% README.md, tour/2/counter.ern: the README's counter, its one `ernest`
%% block, is the module the tour's chapter 2 spawns on a bare node, byte
%% for byte, so that the front page shows what the tour's test runs. A
%% regression test, written after the README's block; it does not cover the
%% README's console, the transcript of the spawn, which ern_tour_tests runs.
readme_counter_is_the_tours_test() ->
    Lines = lists:enumerate(binary:split(ern_repository:read("README.md"), <<"\n">>, [global])),
    [{Number, Code} | _] = [{Number, Code}
                            || {Number, _, <<"ernest">>, Code} <- ern_helpers:blocks(Lines)],
    recorded("README.md", [Number]),
    ?assertEqual(string:chomp(ern_repository:read("tour/2/counter.ern")),
                 iolist_to_binary(lists:join(<<"\n">>, Code))).

%% examples/README.md: each row of its two tables gives the lines of its
%% program's code, the file's lines after its module doc block and the
%% blank lines after that, as `wc -l` counts them, the sum of its files for
%% a row that names a directory, and each table lists its programs
%% shortest first. Written with the tables.
example_lines_test() ->
    Tables = example_tables(binary:split(ern_repository:read("examples/README.md"), <<"\n">>,
                                         [global]), []),
    ?assertEqual(2, length(Tables)),
    [?assertEqual({Rows, lists:sort(Counts)},
                  {[{Program, code_lines(Program)} || {Program, _} <- Rows], Counts})
     || Rows <- Tables, Counts <- [[Count || {_, Count} <- Rows]]].

%% The README's tables, each its rows' programs as their links name them
%% and their counts of lines, in their order.
example_tables(Lines, Tables) ->
    case lists:dropwhile(fun(Line) -> not is_example_row(Line) end, Lines) of
        [] ->
            lists:reverse(Tables);
        Table ->
            {Rows, Rest} = lists:splitwith(fun is_example_row/1, Table),
            example_tables(Rest, [[example_row(Row) || Row <- Rows] | Tables])
    end.

is_example_row(Line) ->
    re:run(Line, "^\\| \\[`", [{capture, none}]) =:= match.

example_row(Row) ->
    {match, [Program, Count]} = re:run(Row, "^\\| \\[`([^`]+)`\\].* \\| ([0-9]+) \\|$",
                                       [{capture, all_but_first, list}]),
    {Program, list_to_integer(Count)}.

%% The lines of an example's code: a file's after its doc block and the
%% blank lines after that, or the sum of a directory's files.
code_lines(Program) ->
    case lists:last(Program) of
        $/ ->
            lists:sum([code_lines(string:prefix(File, "examples/"))
                       || File <- ern_repository:files(["examples/" ++ Program ++ "**/*.ern"])]);
        _ ->
            code_lines_after_doc(ern_repository:read("examples/" ++ Program))
    end.

%% The lines of a source's code after its module doc block, as the
%% toolchain's lexer reads the block (report §2.2), whatever blank lines and
%% comments stand before and among its lines, and after the blank lines that
%% follow it, as `wc -l` counts them.
code_lines_after_doc(Text) ->
    {ok, [{module_doc, {_, _, {Following, _}, _}, _} | _]} =
        ern_lexer:tokenize(Text, [no_new_names]),
    Code = lists:dropwhile(fun(Line) -> Line =:= <<>> end,
                           lists:nthtail(Following - 1, binary:split(Text, <<"\n">>, [global]))),
    length(Code) - 1.

%% report §2.2, examples/README.md: an example's code is counted after its
%% module doc block as the lexer reads it, a comment before the block and
%% one among its lines no code. A regression test, written after the count.
code_lines_after_doc_test() ->
    ?assertEqual(2, code_lines_after_doc(<<"// lead\n"
                                           "\n"
                                           "//! X: a program\n"
                                           "// a note among\n"
                                           "//! Run it.\n"
                                           "\n"
                                           "export fn main() : Unit =\n"
                                           "    Io.println(\"x\")\n">>)).

%% docs/development.md *Building*, `make unchecked`: a test records a block
%% it checks, its document's path from the repository's root and the line
%% after its fence, its code's first line, beneath the line of the run that
%% wrote the record, and a line that opens no block, a closing fence's among
%% them, fails the test that names it. A regression test, written with the records; the listing
%% that reads them is tested in tools/documents.ern.
records_blocks_test() ->
    Lines = binary:split(ern_repository:read("README.md"), <<"\n">>, [global]),
    [Opening, Closing | _] = [Number || {Number, <<"```", _/binary>>} <- lists:enumerate(Lines)],
    recorded("README.md", [Opening]),
    {ok, Record} = file:read_file(ern_helpers:record_of(?MODULE)),
    [Run | Facts] = binary:split(Record, <<"\n">>, [global, trim_all]),
    ?assertMatch({match, _}, re:run(Run, "^run [0-9]+ [0-9]+$")),
    ?assertEqual([], [<<"checked README.md:", (integer_to_binary(Opening + 1))/binary>>,
                      <<"covers README.md">>] -- Facts),
    ?assertError({opens_no_block, <<"README.md">>, Closing}, recorded("README.md", [Closing])),
    ?assertError({opens_no_block, <<"README.md">>, 1}, recorded("README.md", [1])).

%% report/, guide/language.md, docs/development.md "Building": a document's
%% contents list is its top-level sections, each linked to its heading,
%% which `make contents` writes: its headings of level two, and in
%% report/shell.md, which holds parts of §11.2 and no section, its parts,
%% the headings of level four
contents_test() ->
    [?assertEqual({File, contents(Document)}, {File, listed(Document)})
     || File <- ?CONTENTS, Document <- [ern_repository:read(File)]].

%% Rewrite the contents list of every document that has one.
-spec write_contents() -> ok.
write_contents() ->
    lists:foreach(fun(File) ->
                      Document = ern_repository:read(File),
                      [Before, Rest] = binary:split(Document, ?BEGIN),
                      [_, After] = binary:split(Rest, ?END),
                      ok = file:write_file(filename:join(?ROOT, File),
                                           [Before, ?BEGIN, contents(Document), ?END, After])
                  end, ?CONTENTS).

listed(Document) ->
    [_, Rest] = binary:split(Document, ?BEGIN),
    [List, _] = binary:split(Rest, ?END),
    List.

%% The list: a line per heading of the top level, the least below the
%% title's, linked by the anchor a renderer gives it; the anchors are
%% counted over every heading, since a renderer numbers a repeated one
%% whatever its level.
contents(Document) ->
    Anchored = anchored(heads(Document)),
    Top = lists:min([Level || {Level, _, _} <- Anchored, Level > 1]),
    Entries = [["- [", Text, "](#", Anchor, ")\n"] || {Level, Text, Anchor} <- Anchored,
                                                       Level =:= Top],
    iolist_to_binary(["\n", Entries]).

%% Every heading outside a fenced block, with its level and its text.
heads(Document) ->
    heads(binary:split(Document, <<"\n">>, [global]), false, []).

heads([], _, Acc) ->
    lists:reverse(Acc);
heads([<<"```", _/binary>> | Rest], Fenced, Acc) ->
    heads(Rest, not Fenced, Acc);
heads([Line | Rest], false, Acc) ->
    case re:run(Line, "^(#{1,6}) +(.*?) *$", [{capture, all_but_first, binary}, unicode]) of
        {match, [Hashes, Text]} -> heads(Rest, false, [{byte_size(Hashes), Text} | Acc]);
        nomatch -> heads(Rest, false, Acc)
    end;
heads([_ | Rest], true, Acc) ->
    heads(Rest, true, Acc).

%% GitHub's anchors: lowercase, every character but a letter, a digit, an
%% underscore, a space or a hyphen dropped, spaces as hyphens, and a second
%% heading of the same anchor numbered `-1`, a third `-2`.
anchored(Heads) ->
    {Anchored, _} =
        lists:mapfoldl(
          fun({Level, Text}, Seen) ->
              Lower = string:lowercase(Text),
              Kept = re:replace(Lower, "[^\\p{L}\\p{M}\\p{N}_ \\-]", "",
                                [global, unicode, ucp, {return, binary}]),
              Base = binary:replace(Kept, <<" ">>, <<"-">>, [global]),
              Count = maps:get(Base, Seen, 0),
              Anchor = case Count of
                           0 -> Base;
                           _ -> <<Base/binary, "-", (integer_to_binary(Count))/binary>>
                       end,
              {{Level, Text, Anchor}, Seen#{Base => Count + 1}}
          end, #{}, Heads),
    Anchored.

%% docs/code_style.md, docs/development.md "The layout of the repository": a document that says
%% where things are names things that are there, from the repository's root
%% or, as src/shell/README.md does, from its own directory. The report and the
%% guide name paths a program might have, `net/http.ern`, and so does
%% site/packages.md, whose steps name those of a reader's own program, the
%% plan and a proposal paths not yet written, and the findings' lists the
%% paths of the tree their readers read, so every other document is
%% checked. CHANGES.md is read up to its first released note: a note is
%% the history of its release, read here while it stood unreleased, and
%% names a file the release held, `examples/lease_broker.ern` in 0.14.0's,
%% which a later release may remove. A regression
%% test for the paths a document writes from its own directory, which went
%% unchecked once src/shell/ and docs/proposals/ left the top of the
%% repository
document_paths_test() ->
    Tops = tops(),
    Missing = [{File, Path} || File <- described(), Path <- paths(Tops, File),
                               not exists(Path),
                               not exists(filename:join(filename:dirname(File), Path))],
    ?assertEqual([], Missing).

%% docs/code_style.md "Every language", docs/development.md "The layout of the
%% repository": a path under docs/ or test/ that a comment of the
%% toolchain's code names, a whole line's comment of its Erlang, its C or
%% its Makefiles, is there, but a build's product under test/build/, which a
%% run writes, and a path with a wildcard or a metavariable. A regression
%% test for the comments that cited documents a step had removed, a
%% proposal's outline and a review's findings among them, which no test
%% read; it does not read a comment that
%% follows code on its line, nor a path written from another directory.
comment_paths_test() ->
    Missing = [{File, Path} || File <- toolchain(), Path <- comment_paths(File),
                               not exists(Path)],
    ?assertEqual([], Missing).

%% The paths under docs/ and test/ that a file's whole-line comments name,
%% each without the punctuation that ends its sentence or the slash that
%% ends a directory.
comment_paths(File) ->
    Lines = binary:split(ern_repository:read(File), <<"\n">>, [global]),
    [Path || Line <- Lines, re:run(Line, "^\\s*(%|#|//|/\\*|\\*)") =/= nomatch,
             [Found] <- matches(Line, "(?:^|[\\s(`\"',])((?:docs|test)/[^\\s`\"'(),;:]*)"),
             Path <- [string:trim(string:trim(Found, trailing, "."), trailing, "/")],
             Path =/= "docs", Path =/= "test",
             not lists:prefix("test/build/", Path ++ "/"),
             string:find(Path, "*") =:= nomatch, string:find(Path, "<") =:= nomatch,
             string:find(Path, "$") =:= nomatch].

%% README.md, guide/why.md, tour/README.md, docs/development.md "The layout
%% of the repository": the claims the README lists are the ones why.md
%% argues each under a heading of its own in *The claims, in code*, in one
%% order and one wording, each of the README's linked to its heading; why.md
%% lists them under its opening in that order, with any claim it argues
%% under no heading, and why.md and guide/README.md count the claims listed
%% in words. Each claim the tour names, ``*Why Ernest*'s claim *X*`` or
%% ``*Why Ernest*'s claims *X* and *Y*``, is one of the headings, so that a
%% claim renamed or folded there is not named still. A regression test:
%% docs/development.md said a test held the two lists equal, and none did,
%% and the tour named two claims why.md had folded; it does not read how
%% many of the claims show a program.
claims_test() ->
    Readme = ern_repository:read("README.md"),
    Why = ern_repository:read("guide/why.md"),
    Lead = <<"What Ernest adds is where the parts meet">>,
    Entry = "^- \\[(.+?)\\]\\(guide/why\\.md#([^)]+)\\)",
    Linked = [{Title, Anchor}
              || [Title, Anchor]
                     <- line_matches(list_after(Readme, <<"What Ernest adds, which">>), Entry)],
    Listed = [Title || [Title] <- line_matches(list_after(Why, Lead), "^- \\*\\*(.+?)\\.\\*\\*")],
    [_, AfterClaims] = binary:split(Why, <<"\n## The claims, in code\n">>),
    [Claims | _] = binary:split(AfterClaims, <<"\n## ">>),
    Argued = [binary_to_list(Text) || {3, Text} <- heads(Claims)],
    Anchors = [{binary_to_list(Text), binary_to_list(Anchor)}
               || {3, Text, Anchor} <- anchored(heads(Why))],
    Named = [Claim || Found <- matches(ern_repository:read("tour/README.md"),
                                       "\\*Why Ernest\\*'s claims? \\*([^*]+)\\*"
                                       "(?: and \\*([^*]+)\\*)?"),
                      Claim <- Found, Claim =/= ""],
    ?assert(length(Argued) > 3),
    ?assertNotEqual([], Named),
    ?assertEqual([], [Claim || Claim <- Named, not lists:member(Claim, Argued)]),
    ?assertEqual(Argued, [Title || Title <- Listed, lists:member(Title, Argued)]),
    ?assertEqual(Argued, [Title || {Title, _} <- Linked]),
    ?assertEqual([], Linked -- Anchors),
    Count = number_word(length(Listed)),
    ?assertEqual([{"guide/README.md", Count}, {"guide/why.md", Count}],
                 [{File, string:lowercase(Word)}
                  || File <- ["guide/README.md", "guide/why.md"],
                     [[Word] | _] <- [matches(ern_repository:read(File),
                                              "\\b([A-Za-z-]+) claims\\b")]]).

%% The list that follows the line holding Lead, after the blank line under
%% it, up to the blank line that ends it.
list_after(Document, Lead) ->
    [_, Rest] = binary:split(Document, Lead),
    [_, List] = binary:split(Rest, <<"\n\n">>),
    hd(binary:split(List, <<"\n\n">>)).

%% Every match of a pattern at the start of a line of a text.
line_matches(Text, Pattern) ->
    lists:append([matches(Line, Pattern) || Line <- binary:split(Text, <<"\n">>, [global])]).

%% report §2.4, guide/why.md *Little else*: the reserved words why.md's
%% claim counts in words are the ones §2.4 counts in its opening sentence,
%% and both are as many as the backticked words of the *Reserved* column of
%% §2.4's table. Written with the rule; it does not read the words read by
%% position.
reserved_words_counted_test() ->
    [_, AfterHead] = binary:split(ern_repository:read("report/language.md"),
                                  <<"\n### 2.4 Reserved words\n">>),
    [Section | _] = binary:split(AfterHead, <<"\n### ">>),
    Reserved = lists:append([matches(Cell, "`([^`]+)`")
                             || <<"|", _/binary>> = Row <- binary:split(Section, <<"\n">>,
                                                                        [global]),
                                [_, _, Cell | _] <- [binary:split(Row, <<"|">>, [global])]]),
    ?assert(length(Reserved) > 3),
    Count = number_word(length(Reserved)),
    Why = list_after(ern_repository:read("guide/why.md"),
                     <<"What Ernest adds is where the parts meet">>),
    Claim = "^- \\*\\*Little else\\.\\*\\* .*?\\b([A-Za-z-]+) reserved words\\b",
    ?assertEqual([{"report §2.4's sentence", Count}, {"guide/why.md's *Little else*", Count}],
                 [{Where, string:lowercase(Word)}
                  || {Where, Text, Pattern}
                         <- [{"report §2.4's sentence", Section,
                              "\\b([A-Za-z-]+) words are reserved\\."},
                             {"guide/why.md's *Little else*", Why, Claim}],
                     [[Word] | _] <- [line_matches(Text, Pattern)]]).

%% docs/reviews/full.md, docs/reviews/principles.md, docs/reviews/release.md:
%% each review counts its readers as its *The readers* lists them, a reader
%% being an item named by its letter, and its agents as their parts, a
%% reader read in parts being an agent each; and the readers the release
%% review names are the full review's. A regression test: the full review
%% counted twelve readers and nineteen sessions where it listed fifteen in
%% twenty-two parts.
readers_counted_test() ->
    Reviews = [ern_repository:read(File)
               || File <- ["docs/reviews/full.md", "docs/reviews/principles.md"]],
    ?assertEqual([], [{Readers, Agents}
                      || Review <- Reviews, {Letters, Parts} <- [readers(Review)],
                         Readers <- [number_word(length(Letters))],
                         Agents <- [number_word(lists:sum(Parts))],
                         re:run(Review, ["\\b", Readers, " readers\\b"], [caseless]) =:= nomatch
                             orelse re:run(Review, ["\\b", Agents, " agents\\b"], [caseless])
                                    =:= nomatch]),
    {Full, _} = readers(hd(Reviews)),
    Release = ern_repository:read("docs/reviews/release.md"),
    [_, Step] = binary:split(Release, <<"**The readers**">>),
    [Named | _] = binary:split(Step, <<"**The findings:**">>),
    ?assertEqual([], [Letter || [Letter] <- matches(Named, "(?<![\\w*])([A-Z])(?=, | and | as )"),
                                not lists:member(Letter, Full)]).

%% A review's readers, each by its letter, and the parts each is read in.
readers(Review) ->
    [_, Section] = binary:split(Review, <<"\n## The readers\n">>),
    [Body | _] = binary:split(Section, <<"\n## ">>),
    [_ | Items] = re:split(Body, "\n(?=- \\*\\*[A-Z], )", [{return, binary}]),
    lists:unzip([{Letter, reader_parts(Item)}
                 || Item <- Items, [[Letter] | _] <- [matches(Item, "^- \\*\\*([A-Z]), ")]]).

%% The parts a reader's item says it is read in, one where it says none.
reader_parts(Item) ->
    case matches(Item, "\\bin ([a-z-]+) parts\\b") of
        [[Word] | _] -> length(lists:takewhile(fun(Each) -> Each =/= Word end,
                                               number_words())) + 1;
        [] -> 1
    end.

%% A count as the documents write it, "six", "twenty-two".
number_word(Count) when Count >= 1, Count =< 99 ->
    lists:nth(Count, number_words()).

%% The counts from one to ninety-nine as the documents write them, which
%% number_word/1 and reader_parts/1 read in either direction.
number_words() ->
    Ones = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"],
    Teens = ["ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen",
             "seventeen", "eighteen", "nineteen"],
    Tens = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"],
    Ones ++ Teens ++ lists:append([[Ten | [Ten ++ "-" ++ One || One <- Ones]] || Ten <- Tens]).

%% docs/architecture.md, report §8.6, §8.7: the map's table of the tables
%% names each table `ern_rt:tables/0` makes, `ern_rt` its owner, and no
%% other as `ern_rt`'s, with their count in words; and its row of
%% `ern_launch` names every row the runtime writes there, `#launch{}` and
%% each tuple by its key. A regression test, written after the map had left
%% out the launch's own row; it does not read another table's rows.
architecture_tables_test() ->
    [_, Section] = binary:split(ern_repository:read("docs/architecture.md"),
                                <<"\n### The tables\n">>),
    [Body | _] = binary:split(Section, <<"\n### ">>),
    Rows = [{list_to_atom(Table), Row}
            || Row <- binary:split(Body, <<"\n">>, [global]),
               [[Table, "ern_rt"]] <- [matches(Row, "^\\| `(ern_[a-z_]+)` \\| `([a-z_]+)`")]],
    ?assertEqual(lists:sort(ern_rt:tables()), lists:sort([Table || {Table, _} <- Rows])),
    ?assertNotEqual(nomatch, string:find(Body, ["`ern_rt`'s ", number_word(length(ern_rt:tables())),
                                                " (`tables/0`)"])),
    Source = ern_repository:read("src/runtime/ern_rt.erl"),
    ?assertNotEqual(nomatch, binary:match(Source, <<"ets:insert(?LAUNCH, #launch{">>)),
    Written = "ets:insert(?:_new)?\\(\\?LAUNCH, \\{([a-z_]+)",
    Keys = lists:usort([Key || [Key] <- matches(Source, Written)]),
    ?assert(length(Keys) > 3),
    Launch = proplists:get_value(ern_launch, Rows),
    ?assertEqual([], [Shown || Shown <- ["`#launch{}`" | ["`{" ++ Key || Key <- Keys]],
                               string:find(Launch, Shown) =:= nomatch]).

%% docs/architecture.md "The pipeline": the sentence that states the
%% order the toolchain's applications call one another in names them in
%% the order test/ern_xref_tests.erl holds the calls to.
architecture_order_test() ->
    [[Named]] = matches(ern_repository:read("docs/architecture.md"),
                        "\nThe applications call one another in one order, ([^.]*), each"),
    ?assertEqual([atom_to_list(Application) || Application <- ern_xref_tests:order()],
                 [Name || [Name] <- matches(Named, "`([a-z]+)`")]).

%% src/shell/README.md, report §4.2, §11.1, §11.9: the README's table of
%% the shell's root names each module of it, `ernest/shell.ern`, those
%% under `ernest/shell/`, `ern unpack`'s `ernest/unpack.ern`, the rules it
%% shares under `ernest/unpack/` and the Ernest of `ern install` and `ern
%% uninstall`, `ernest/install.ern`, by the name
%% its path gives it beside a link to its file, and the count of those
%% under `ernest/shell/` in words. A regression test, written after the
%% table; it does not read what a row says its module is.
shell_modules_test() ->
    Readme = ern_repository:read("src/shell/README.md"),
    Named = "\\| `(Ernest\\.[A-Za-z.]*)` \\| "
        "\\[`([a-z_/]+\\.ern)`\\]\\(([a-z_/]+\\.ern)\\)",
    Rows = matches(Readme, Named),
    Under = ern_repository:files(["src/shell/ernest/shell/*.ern"]),
    Files = ern_repository:files(["src/shell/ernest/*.ern", "src/shell/ernest/unpack/*.ern"])
        ++ Under,
    ?assertEqual(lists:sort(Files), lists:sort(["src/shell/" ++ Link || [_, _, Link] <- Rows])),
    ?assertEqual([], [Row || [Module, Shown, Link] = Row <- Rows,
                             Shown =/= Link orelse Module =/= module_named(Link)]),
    ?assertNotEqual(nomatch, string:find(Readme, [number_word(length(Under)),
                                                  " modules under"])).

%% The module a path under a source root names (report §4.2):
%% `ernest/shell/command.ern` is `Ernest.Shell.Command`.
module_named(Path) ->
    ern_namespace:text(ern_namespace:namespace(string:lexemes(filename:rootname(Path), "/"))).

%% docs/memory_checks.md, test/Makefile: the loads the document's table lists are
%% the programs under test/fixtures/load/, which `LOADS` runs, and the
%% shell's, which the Makefile runs by name. A regression test, written
%% after the table; it does not read what a row says its load does.
loads_listed_test() ->
    [_, Section] = binary:split(ern_repository:read("docs/memory_checks.md"),
                                <<"\n## The loads\n">>),
    [Body | _] = binary:split(Section, <<"\n## ">>),
    Listed = [Load || [Load] <- line_matches(Body, "^\\| `([a-z_]+)` \\|")],
    Makefile = ern_repository:read("test/Makefile"),
    {match, [Loads]} = re:run(Makefile, "^LOADS = (.*)$",
                              [multiline, {capture, all_but_first, list}]),
    Programs = [filename:basename(File, ".ern")
                || File <- ern_repository:files(["test/fixtures/load/*.ern"])],
    ?assert(length(Programs) > 3),
    ?assertEqual(lists:sort(Programs), lists:sort(string:lexemes(Loads, " "))),
    ?assertNotEqual(nomatch, binary:match(Makefile, <<"ern_load:main([\"shell\"])">>)),
    ?assertEqual(lists:sort(["shell" | Programs]), lists:sort(Listed)).

%% report §11.2, docs/reviews/release.md: a shell's start line a tracked
%% document shows, `Ernest 0.5.0, session 1. :help for help.`, in every
%% shell (report §11.2 *Startup and history*), names the release VERSION
%% holds, in every document but the log, which is
%% history, and a proposal, so that a release that forgets one is told; the
%% session's number is the one the session had where the document's session
%% ran. The guide's and the catalog's sessions are held to it as they run
%% (ern_guide_tests), and the README's by ern_tour_tests; the tour's two
%% were held by nothing. A regression test, written after the tour; the
%% attached shell's line was added with the guides over the attached shell,
%% the session's number with the log's *Sites, Sessions and Their Names*,
%% and one line for both shells with *One Word to Leave*
start_lines_test() ->
    Expected = start_line(string:trim(ern_repository:read("VERSION"))),
    Found = [{File, Line} || File <- start_line_documents(),
                             Line <- binary:split(ern_repository:read(File), <<"\n">>, [global]),
                             binary:match(Line, <<"Ernest ">>) =:= {0, 7},
                             binary:match(Line, <<". :help for help.">>) =/= nomatch],
    ?assert(length(lists:usort([File || {File, _} <- Found])) >= 3),
    ?assertEqual([], [Each || {_, Line} = Each <- Found, re:run(Line, Expected) =:= nomatch]).

%% Makefile's doc, docs/design/site.md *The generation*: the pages `make
%% doc` writes under build/, which the site is generated from, are those of
%% the build at hand: a page names the version text of the ern that wrote
%% it on its last line, the repository's build's, which marks it as no
%% release (report §11.4, ern_release), and build/man/README.md the
%% release they are written for; and every page and index but
%% build/man/README.md is linked from one of the three indexes the site
%% reads, build/man/README.md, build/stdlib/_index.md and
%% build/man/libs/README.md. A library's own _index.md, which
%% build/man/libs/README.md is assembled from, is no page of the site's.
%% It does not cover a page of a module whose source is gone, which `ern
%% doc` removes (report §11.4).
pages_test() ->
    Version = string:trim(ern_repository:read("VERSION")),
    Top = "build/man/README.md",
    Indexes = [Top, "build/stdlib/_index.md", "build/man/libs/README.md"],
    Built = fun(Patterns) ->
                [File || Pattern <- Patterns, File <- filelib:wildcard(Pattern, ?ROOT)]
            end,
    Pages = Built(["build/stdlib/*.md", "build/libs/*/*.md"])
        -- Built(["build/stdlib/_index.md", "build/libs/*/_index.md"]),
    ?assert(length(Pages) > 25),
    Release = <<"The pages `ern doc` writes for Ernest ", Version/binary, ".">>,
    ?assertNotEqual(nomatch, binary:match(ern_repository:read(Top), Release)),
    Written = iolist_to_binary(["Generated by ern ", ern_release:version_text(), " from "]),
    ?assertEqual([], [Page || Page <- Pages,
                              binary:match(ern_repository:read(Page), Written) =:= nomatch]),
    Linked = [normalized(filename:join(filename:dirname(Index), Link))
              || Index <- Indexes, Link <- page_links(ern_repository:read(Index))],
    ?assertEqual(lists:sort(Pages ++ Indexes -- [Top]), lists:sort(Linked)).

%% docs/reviews/release.md's *The release*, report §11.2: `make version V=x.y.z`'s
%% script, tools/version.sh, run over a copy of the files it rewrites, sets
%% VERSION and the lines the tests hold to it, the documents' start lines
%% (start_lines_test), the report's third lines (report_versions_test) and
%% the session fixtures', each the version text of a build that is no
%% release (ern_release), and the site's expected index page's, inside its
%% span, and changes no other line; run
%% back to VERSION's own, it leaves every file as it was. A regression test,
%% written after the script, which the 0.7.0 release step's lines found by
%% hand asked for; the pages, which the next `make doc` writes with the
%% version, are pages_test's, and the target itself is not run
version_test() ->
    Version = string:trim(ern_repository:read("VERSION")),
    Fixtures = ["test/fixtures/session/basic.out", "test/fixtures/session/attached.out"],
    Documents = start_line_documents(),
    Site = "test/fixtures/site/expected/index.html",
    Files = ["VERSION" | Fixtures ++ [Site | Documents]],
    Dir = filename:join(ern_helpers:run_dir(), "version-" ++ os:getpid() ++ "_"
                        ++ integer_to_list(erlang:unique_integer([positive]))),
    Copy = fun(File) ->
               Path = filename:join(Dir, File),
               ok = filelib:ensure_dir(Path),
               ok = file:write_file(Path, ern_repository:read(File))
           end,
    Script = "sh " ++ ?ROOT ++ "/tools/version.sh ",
    try
        lists:foreach(Copy, Files),
        ?assertEqual({0, <<>>}, ern_pty:sh(Script ++ "9.8.7 " ++ Dir)),
        Changed = [{File, Was, Is}
                   || File <- Files,
                      {Was, Is} <- lists:zip(lines(ern_repository:read(File)),
                                             lines(read_under(Dir, File))),
                      Was =/= Is],
        {Named, Other} = lists:partition(fun({File, _, _}) -> lists:member(File, ?REPORT) end,
                                         Changed),
        ?assertEqual([{File, report_version(Version), report_version("9.8.7")}
                      || File <- lists:sort(?REPORT)],
                     lists:sort(Named)),
        {Held, Moved} = lists:partition(fun({File, _, _}) -> lists:member(File, Documents) end,
                                        Other),
        Fixture = fun(Text) ->
                          iolist_to_binary(["Ernest ", Text, "-dev, session 1. :help for help."])
                  end,
        Span = fun(Text) ->
                       iolist_to_binary(["<span class=\"tok-output\">Ernest ", Text,
                                         ", session 1. :help for help.</span>"])
               end,
        ?assertEqual([{"VERSION", Version, <<"9.8.7">>}
                      | [{File, Fixture(Version), Fixture("9.8.7")} || File <- Fixtures]
                      ++ [{Site, Span(Version), Span("9.8.7")}]],
                     Moved),
        Starts = [Line || File <- Documents, Line <- lines(ern_repository:read(File)),
                          re:run(Line, start_line(Version)) =/= nomatch],
        ?assert(length(lists:usort([File || {File, _, _} <- Held])) >= 3),
        ?assertEqual(Starts, [Was || {_, Was, _} <- Held]),
        ?assertEqual([], [Each || {_, Was, Is} = Each <- Held,
                                  binary:replace(Was, Version, <<"9.8.7">>) =/= Is]),
        ?assertEqual({0, <<>>}, ern_pty:sh(Script ++ binary_to_list(Version) ++ " " ++ Dir)),
        ?assertEqual([], [File || File <- Files,
                                  read_under(Dir, File) =/= ern_repository:read(File)])
    after
        file:del_dir_r(Dir)
    end.

%% report/README.md: each file of the report names, on its third line,
%% the release of Ernest it describes, VERSION's, which `make version`
%% writes (tools/version.sh). Written with the line, which was a date
%% before (the log's *The Release Cleanup*)
report_versions_test() ->
    Version = string:trim(ern_repository:read("VERSION")),
    ?assertEqual([{File, report_version(Version)} || File <- ?REPORT],
                 [{File, lists:nth(3, lines(ern_repository:read(File)))} || File <- ?REPORT]).

%% docs/code_style.md's *Every language*: what a user reads names no step
%% of the plan: the report, the guides and the tour, the doc blocks the
%% manual pages are written from, and the strings of the toolchain's Erlang
%% and the shell's Ernest, which hold what `ern` and the shell print. A
%% date is left to a reader, since the documents' examples hold dates as
%% data. Written with the rule, when none was found (the log's *The Release
%% Cleanup*); a text that names the plan in other words escapes it
user_text_timeline_test() ->
    Timeline = "\\bMVP ?[0-9]|\\b[Mm]ilestones?\\b",
    Documents = [File || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT
                                                       ++ " ls-files report guide tour"), "\n"),
                         filelib:is_regular(filename:join(?ROOT, File))],
    ?assert(length(Documents) > 20),
    Read = fun(Files, Pattern) ->
               [{File, Number}
                || File <- Files,
                   {Number, Line} <- lists:enumerate(lines(ern_repository:read(File))),
                   re:run(Line, Pattern) =/= nomatch]
           end,
    ?assertEqual([], Read(Documents, Timeline)),
    ?assertEqual([], Read(stdlib(), "^\\s*///.*(" ++ Timeline ++ ")")),
    ?assertEqual([], Read(ern_repository:modules() ++ shell(),
                          "\"[^\"]*(" ++ Timeline ++ ")[^\"]*\"")).

%% The log's *Packages and No Manager*: what a user reads says "package
%% manager" only where it says that Ernest has none, which is guide/faq.md
%% alone (docs/code_glossary.md, *names, unpacks, stands*): no
%% tracked file of the report, the guides, the tour or the site, nor
%% README.md or release/README.md, holds the phrase, its first letter in
%% either case and a line break allowed between its words, but
%% guide/faq.md, which does. Written with the rule, when guide/faq.md
%% alone held the phrase; the verbs the entry gives no package,
%% "install", "add", "fetch" and "publish", escape it, since "install"
%% has its rightful use, and so does the phrase in other words
user_text_package_manager_test() ->
    Phrase = "\\b[Pp]ackage\\s+manager",
    Documents = [File || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files report"
                                                       " guide tour site README.md"
                                                       " release/README.md"), "\n"),
                         filelib:is_regular(filename:join(?ROOT, File))],
    ?assert(length(Documents) > 20),
    Held = [{File, Number}
            || File <- Documents,
               Text <- [ern_repository:read(File)],
               {Offset, _} <- case re:run(Text, Phrase, [global]) of
                                  {match, Matches} -> lists:append(Matches);
                                  nomatch -> []
                              end,
               Number <- [length(lines(binary:part(Text, 0, Offset)))]],
    ?assertEqual([], [Place || {File, _} = Place <- Held, File =/= "guide/faq.md"]),
    ?assert(lists:keymember("guide/faq.md", 1, Held)).

%% docs/reviews/release.md, of CHANGES.md: a release's note says what the release
%% is and where each change is read. Below its title it names no date but
%% in a release's heading, no log entry, no review and no step of the plan;
%% each change line ends at a section of the report or a file of the guide.
%% Written with the rule, when it found one line naming neither (the log's
%% *Holding the Release Cleanup*)
changes_note_test() ->
    Lines = tl(lists:enumerate(lines(ern_repository:read("CHANGES.md")))),
    Prose = [{Number, Line} || {Number, Line} <- Lines, not is_release_heading(Line)],
    ?assert(length(Prose) > 100),
    Refused = "\\b20[0-9]{2}-[01][0-9]-[0-3][0-9]\\b|\\bMVP\\b|\\b[Mm]ilestones?\\b"
              "|\\bthe plan\\b|\\bthe log\\b|\\blog's\\b|\\blog entr|docs/log"
              "|\\b[Rr]eview|\\b[Nn]ewcomer|\\b(a|the|cold|code|independent) readers?\\b"
              "|; *\\*|^[^§]*\\*",
    ?assertEqual([], [Number || {Number, Line} <- Prose,
                                re:run(Line, Refused, [unicode]) =/= nomatch]),
    ?assertEqual([], [Number || {Number, <<"- ", _/binary>> = Line} <- Prose,
                                re:run(Line, ": .*(§|Appendix |`guide/)", [unicode]) =:= nomatch]).

%% The third line of a file of the report, naming Version.
report_version(Version) ->
    iolist_to_binary(["For Ernest ", Version, "."]).

%% Whether a line of CHANGES.md is a release's heading, its version and
%% its date.
is_release_heading(Line) ->
    re:run(Line, "^## [0-9]+\\.[0-9]+\\.[0-9]+, 20[0-9]{2}-[01][0-9]-[0-3][0-9]$") =/= nomatch.

%% The tracked documents a shell's start line is held in, the log, which is
%% history, and the proposals aside, as tools/version.sh reads them.
start_line_documents() ->
    [File || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files '*.md'"), "\n"),
             not lists:prefix("docs/log/", File), not lists:prefix("docs/proposals/", File)].

%% A shell's start line naming Version, as a pattern (report §11.2).
start_line(Version) ->
    ["^Ernest \\Q", Version, "\\E, session [1-9][0-9]*\\. :help for help\\.$"].

%% A file's lines, the empty one after its last newline among them.
lines(Text) ->
    binary:split(Text, <<"\n">>, [global]).

%% The file at the repository's path File in the copy under Dir.
read_under(Dir, File) ->
    {ok, Text} = file:read_file(filename:join(Dir, File)),
    Text.

%% An index's links to pages and indexes under build/, a link to the
%% report, two directories up, aside.
page_links(IndexText) ->
    {match, Links} = re:run(IndexText, "\\]\\(([^)]+\\.md)\\)",
                            [global, {capture, all_but_first, list}]),
    [Link || [Link] <- Links, not lists:prefix("../../report/", Link)].

%% A relative path with each `..` taken with the directory before it.
normalized(Path) ->
    filename:join(lists:reverse(
                    lists:foldl(fun("..", [_ | Above]) -> Above;
                                   (Segment, Acc) -> [Segment | Acc]
                                end, [], filename:split(Path)))).

%% Every document the repository tracks, the guide aside, whose citations
%% are its own sections, and the log, whose entries say what was. A
%% regression: the lists were written out, and left out five documents
%% and four directories
documents() ->
    Tracked = string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files '*.md'"), "\n"),
    Found = [File || File <- Tracked,
                     File =/= "guide/language.md", not lists:prefix("docs/log/", File)],
    ?assert(length(Found) > 15),
    Found.

%% The documents that describe the repository as it is.
described() ->
    [File || File <- documents() -- (?REPORT ++ ["docs/plan.md", "docs/history.md",
                                                  "docs/findings.md", "site/packages.md"]),
             not lists:prefix("docs/proposals/", File)].

%% The directories at the repository's top that hold a tracked file, each
%% with its slash. A regression: a list written out by hand left out five
%% of the top directories
tops() ->
    Tracked = string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files"), "\n"),
    lists:usort([Top ++ "/" || Path <- Tracked, [Top, _] <- [string:split(Path, "/")]]).

%% A backticked path a document writes under one of Tops, or under a
%% directory beside the document, as src/shell/README.md writes
%% `ernest/shell/editor.ern`. A metavariable is written `<name>`, as
%% docs/code_style.md writes `ern_<thing>`, and a wildcard stands for a
%% set, so neither names one file; a name, a slash and digits alone,
%% `report/5`, is a function and its arity.
paths(Tops, File) ->
    Beside = [Name ++ "/" || Name <- subdirectories(filename:dirname(File))],
    Pieces = binary:split(described_text(File), <<"`">>, [global]),
    [binary_to_list(Piece) || {Index, Piece} <- lists:zip(lists:seq(1, length(Pieces)), Pieces),
                              Index rem 2 =:= 0,
                              lists:any(fun(Top) -> lists:prefix(Top, binary_to_list(Piece)) end,
                                        Tops ++ Beside),
                              binary:match(Piece, [<<"*">>, <<"<">>]) =:= nomatch,
                              binary:last(Piece) =/= $/,
                              re:run(Piece, "^\\w+/\\d+$") =:= nomatch].

%% A document's text as document_paths_test reads it: CHANGES.md's up to
%% its first release's heading, and every other whole.
described_text("CHANGES.md") ->
    Lines = binary:split(ern_repository:read("CHANGES.md"), <<"\n">>, [global]),
    iolist_to_binary(lists:join(<<"\n">>, lists:takewhile(fun(Line) ->
                                                              not is_release_heading(Line)
                                                          end, Lines)));
described_text(File) ->
    ern_repository:read(File).

%% The directories in a directory of the repository, by their names.
subdirectories(Dir) ->
    {ok, Names} = file:list_dir(filename:join(?ROOT, Dir)),
    [Name || Name <- Names, filelib:is_dir(filename:join([?ROOT, Dir, Name]))].

%% Whether a path is there, or is one git ignores, which a fresh clone does
%% not hold: a user's own file, test/machines/machines.txt, or a build's.
%% The path is one shell word whatever it holds: a `'` left open had the
%% shell os:cmd starts read on past the end it writes, and wait for ever
exists(Relative) ->
    Quoted = "'" ++ lists:flatten(string:replace(Relative, "'", "'\\''", all)) ++ "'",
    filelib:is_file(filename:join(?ROOT, Relative)) orelse
        os:cmd("git -C " ++ ?ROOT ++ " check-ignore -q -- " ++ Quoted ++ " && echo ignored")
            =:= "ignored\n".

%% THIRD_PARTY_LICENSES: every tracked file that
%% carries an upstream author's copyright, and every file that holds a
%% table a tool generated, is an entry's path; and every entry names a
%% file that is there, and its license
third_party_test() ->
    Licenses = ern_repository:read("THIRD_PARTY_LICENSES"),
    Entries = [Entry || Entry <- binary:split(Licenses, <<"\n----">>, [global]),
                        binary:match(Entry, <<"  Path:">>) =/= nomatch],
    Listed = [path(Entry) || Entry <- Entries],
    Tracked = [File || File <- string:lexemes(os:cmd("git -C " ++ ?ROOT ++ " ls-files"), "\n"),
                       not lists:member(File, ["LICENSE", "THIRD_PARTY_LICENSES"])],
    Owed = [File || File <- Tracked, filelib:is_regular(filename:join(?ROOT, File)),
                    Text <- [ern_repository:read(File)], borrowed(Text) orelse generated(Text)],
    ?assert(length(Owed) >= 2),
    ?assertEqual([], Owed -- Listed),
    ?assertEqual([], [Path || Path <- Listed, not filelib:is_regular(filename:join(?ROOT, Path))]),
    ?assertEqual([],
                 [path(Entry) || Entry <- Entries,
                                 binary:match(Entry, <<"  License:">>) =:= nomatch]).

%% An entry's path, the first word after its `Path:`.
path(Entry) ->
    {match, [Path]} = re:run(Entry, "^  Path: +([^ ,\n]+)",
                             [multiline, {capture, all_but_first, list}]),
    Path.

%% report Appendix F: the glossary holds a term a line, in alphabetical
%% order, the backticks of a keyword and the case of a letter aside, and
%% each with a section of the report that defines it, which
%% citations_resolve_test holds to a heading. A regression test, written
%% when the report was split: no test had read the glossary
glossary_test() ->
    Language = ern_repository:read("report/language.md"),
    [_, Rest] = binary:split(Language, <<"## Appendix F. Glossary">>),
    [Glossary | _] = binary:split(Rest, <<"\n## ">>),
    Entries = [Line || Line <- binary:split(Glossary, <<"\n">>, [global]),
                       binary:match(Line, <<"- **">>) =:= {0, 4}],
    ?assert(length(Entries) > 100),
    Terms = [string:lowercase(binary:replace(Term, <<"`">>, <<>>, [global]))
             || Entry <- Entries,
                {match, [Term]} <- [re:run(Entry, "^- \\*\\*(.+?)\\*\\*",
                                           [{capture, all_but_first, binary}])]],
    ?assertEqual(length(Entries), length(Terms)),
    ?assertEqual(lists:sort(Terms), Terms),
    ?assertEqual([], [Entry || Entry <- Entries,
                               re:run(Entry, "§[0-9]|Appendix [A-G]") =:= nomatch]).

%% report §7.3, §7.4: a cause's text stands with its rule, in a section
%% §7.4's sentence "A cause's text stands with its rule" names, and a
%% library function's in its own section (Appendix E.0 shape rule 4). So a
%% cause quoted in sections 0 to 12 outside the sections the sentence
%% names, §7.4 itself among them, is one a named section quotes. The test
%% reads the sections' numbers from the sentence, so that the two cannot
%% part, and a section's text holds its numbered parts, §11.2's, those
%% report/shell.md holds among them. In the causes' texts `...`, `m:f/n`
%% and a placeholder of one letter stand for any text.
fault_causes_test() ->
    [Language, _] = binary:split(ern_repository:read("report/language.md"),
                                 <<"\n## Appendix A">>),
    [Runtime, _] = binary:split(ern_repository:read("report/runtime.md"),
                                <<"\n## Appendix C">>),
    Toolchain = ern_repository:read("report/toolchain.md"),
    %% report/shell.md's parts, from its first, are §11.2's text too
    [_, Shell] = binary:split(ern_repository:read("report/shell.md"), <<"\n#### ">>),
    Sections = report_sections(Language) ++ report_sections(Runtime)
        ++ report_sections(Toolchain) ++ [{"11.2", Shell}],
    {"7.4", Own} = lists:keyfind("7.4", 1, Sections),
    [_, From] = binary:split(Own, <<"A cause's text stands with its rule: ">>),
    [Sentence | _] = binary:split(From, <<". ">>),
    Named = ["7.4" | [Number || [Number] <- matches(Sentence, "§([0-9]+(?:\\.[0-9]+)?)")]],
    ?assert(length(Named) > 5),
    ?assertEqual([], [Number || Number <- Named, not lists:keymember(Number, 1, Sections)]),
    Templates = [template(Cause) || {Number, Text} <- Sections, lists:member(Number, Named),
                                    Cause <- causes(Text)],
    ?assert(length(Templates) > 20),
    ?assertEqual([], [{Number, Cause} || {Number, Text} <- Sections,
                                         not lists:member(Number, Named),
                                         Cause <- causes(Text),
                                         not lists:any(fun(Template) ->
                                                           re:run(Cause, Template) =/= nomatch
                                                       end, Templates)]).

%% A document's sections, each its number, "7" or "7.4", and its text to
%% the next section's heading, the parts under its level-four headings
%% among it; the text before the first is numbered "".
report_sections(Document) ->
    Lines = binary:split(Document, <<"\n">>, [global]),
    report_sections(Lines, "", [], []).

report_sections([], Number, Text, Acc) ->
    lists:reverse([{Number, section_text(Text)} | Acc]);
report_sections([Line | Rest], Number, Text, Acc) ->
    case re:run(Line, "^#{2,3} ([0-9]+(?:\\.[0-9]+)?)[. ]", [{capture, all_but_first, list}]) of
        {match, [Next]} ->
            report_sections(Rest, Next, [Line], [{Number, section_text(Text)} | Acc]);
        nomatch -> report_sections(Rest, Number, [Line | Text], Acc)
    end.

section_text(Lines) ->
    iolist_to_binary(lists:join(<<"\n">>, lists:reverse(Lines))).

causes(Document) ->
    case re:run(Document, "Fault\\(\"([^\"]*)\"\\)", [global, {capture, all_but_first, binary}]) of
        {match, Found} -> [Cause || [Cause] <- Found];
        nomatch -> []
    end.

%% A cause as a pattern: its text, with `...`, `m:f/n` and a word of one
%% letter matching any text.
template(Cause) ->
    Words = [case Word of
                 <<"...">> -> <<".*">>;
                 <<"m:f/n">> -> <<".+">>;
                 <<_>> when Word =/= <<"a">> -> <<".+">>;
                 _ -> re:replace(Word, "[.^$*+?()\\[\\]{}|\\\\]", "\\\\&",
                                 [global, {return, binary}])
             end || Word <- binary:split(Cause, <<" ">>, [global])],
    iolist_to_binary(["^", lists:join(" ", Words), "$"]).

%% docs/design/runtime.md, report §8.6, §6.9, §8.7: the note's list of the
%% shared rows names each table the runtime makes for a launch,
%% `ern_rt:tables/0`, by its Erlang name beside what it holds, each row of
%% the list naming one at least, a table named in more than one where its
%% rows hold more than one item says, and no table the runtime does not
%% make. A regression test, written after the note; it does not read
%% what a row says its table holds, nor a table of the gateway's or the
%% code's.
runtime_tables_test() ->
    Note = ern_repository:read("docs/design/runtime.md"),
    [_, Section] = binary:split(Note, <<"\n## What the runtime keeps, and where\n">>),
    [_, Shared] = binary:split(Section, <<"(`ern_rt:tables/0`):\n\n">>),
    [List | _] = binary:split(Shared, <<"\n\n">>),
    Rows = binary:split(List, <<"\n- ">>, [global]),
    Named = [[list_to_atom(Name) || [Name] <- matches(Row, "`(ern_[a-z_]+)`")] || Row <- Rows],
    ?assertEqual([], [Row || {Row, []} <- lists:zip(Rows, Named)]),
    ?assertEqual(lists:sort(ern_rt:tables()), lists:usort(lists:append(Named))).

%% docs/design/runtime.md, report §8.2, §11.2: the note's list of the
%% host's persistent terms names each key the toolchain's own Erlang puts
%% under its module and a name, `{ern_peer, names}`, and no key the code
%% does not put. A regression test, written after the note, which had
%% fallen behind the code; a key made as the code runs, a system
%% process's or a binding's, is named in words, and not read.
runtime_persistent_terms_test() ->
    Note = ern_repository:read("docs/design/runtime.md"),
    [_, From] = binary:split(Note, <<"\nThe host's persistent terms">>),
    [List | _] = binary:split(From, <<"\n\n## ">>),
    Named = [{Module, Name}
             || [Module, Name] <- matches(List, "`\\{(ern_[a-z_]+), ([a-z_]+)\\}`")],
    Put = [{filename:basename(File, ".erl"), Name}
           || File <- ern_repository:modules(),
              [Name] <- matches(ern_repository:read(File),
                                "persistent_term:put\\(\\{\\?MODULE, ([a-z_]+)\\}")],
    ?assertEqual(lists:usort(Put), lists:usort(Named)).

%% docs/design/runtime.md, report §12.6: the frames the runtime's code reads
%% of a peer are seventeen, and the note's list and §12.6's *What passes*, each
%% of which says so, name every one in the words ?FRAMES gives it. A
%% regression test, written after the note; a frame a list adds in words of
%% its own is found only by the count the list states.
runtime_frames_test() ->
    Read = lists:usort([Tag || File <- ?FRAME_READERS, Tag <- frames_read(File)]),
    ?assertEqual(lists:sort([Tag || {Tag, _} <- ?FRAMES]), Read),
    ?assertEqual(17, length(Read)),
    ?assertEqual([], [{File, Tag} || File <- ["docs/design/runtime.md", "report/runtime.md"],
                                     Sentence <- [frames_sentence(File)],
                                     {Tag, Words} <- ?FRAMES,
                                     binary:match(Sentence, list_to_binary(Words)) =:= nomatch]).

%% The tag of each frame a file's code reads: of a receive's pattern that
%% names it, `{ern_frame, From, {call_waits, Callee, Reply}}`, and of a
%% `frame` function's clause, its second argument.
frames_read(File) ->
    {ok, Forms} = epp_dodger:quick_parse_file(filename:join(?ROOT, File)),
    received_frames(Forms)
        ++ [Tag || {function, _, frame, _, Clauses} <- Forms,
                   {clause, _, [_, Body | _], _, _} <- Clauses, Tag <- body_tag(Body)].

%% Each receive's frames in a module's forms, nested receives among them.
received_frames({'receive', _, Clauses}) ->
    pattern_tags(Clauses) ++ received_frames(Clauses);
received_frames({'receive', _, Clauses, Timeout, After}) ->
    pattern_tags(Clauses) ++ received_frames([Clauses, Timeout, After]);
received_frames(Form) when is_tuple(Form) ->
    received_frames(tuple_to_list(Form));
received_frames(Forms) when is_list(Forms) ->
    lists:append([received_frames(Form) || Form <- Forms]);
received_frames(_) ->
    [].

pattern_tags(Clauses) ->
    [Tag || {clause, _, [Pattern], _, _} <- Clauses, Tag <- frame_tag(Pattern)].

%% A frame's tag where a pattern names it, `{ern_frame, From, Body} = Frame`
%% among them.
frame_tag({match, _, Left, Right}) -> frame_tag(Left) ++ frame_tag(Right);
frame_tag({tuple, _, [{atom, _, ern_frame}, _, Body]}) -> body_tag(Body);
frame_tag(_) -> [].

body_tag({atom, _, Tag}) -> [Tag];
body_tag({tuple, _, [{atom, _, Tag} | _]}) -> [Tag];
body_tag(_) -> [].

%% The sentence of a document that lists the frames, its backticks dropped.
frames_sentence(File) ->
    [_, Rest] = binary:split(ern_repository:read(File), <<"frames are the runtime's own">>),
    [Sentence | _] = binary:split(Rest, <<". ">>),
    binary:replace(Sentence, <<"`">>, <<>>, [global]).

%% docs/design/nodes.md, report §8.7, §6.9, §12.7, §6.5: the processes of
%% the runtime's that serve the whole node and wait on no peer are those
%% the note lists, and they are the processes whose code gives itself the
%% host's `async_dist`; the one send of a peer's worker that sets it too is
%% the function the note's next paragraph names. A regression test, written
%% after the code; a process that sends a peer a signal and sets no flag is
%% found by no test here, but by reading its sends.
unwaiting_processes_test() ->
    Note = ern_repository:read("docs/design/nodes.md"),
    [_, Rest] = binary:split(Note, <<"wait on no peer either: ">>),
    [List | _] = binary:split(Rest, <<" each set the host's">>),
    [_, Around] = binary:split(Note, <<"sets the flag around one send alone: ">>),
    [Sentence | _] = binary:split(Around, <<". ">>),
    {match, Named} = re:run(Sentence, "`([a-z_]+):([a-z_]+)/[0-9]+`",
                            [global, {capture, all_but_first, binary}]),
    Sends = [{binary_to_atom(Module), binary_to_atom(Function)} || [Module, Function] <- Named],
    Starters = lists:usort([Starter || File <- ern_repository:modules(),
                                       Starter <- unwaiting(File)]),
    {Senders, Processes} = lists:partition(fun(Starter) -> lists:member(Starter, Sends) end,
                                           Starters),
    ?assertEqual(lists:usort(Sends), Senders),
    ?assertEqual(lists:sort(named(List)),
                 lists:sort([words(Starter) || Starter <- Processes])).

%% The words the note names a process by, or the process where it has none.
words(Starter) ->
    case lists:keyfind(Starter, 1, ?UNWAITING) of
        {_, Words} -> list_to_binary(Words);
        false -> Starter
    end.

%% The names a list of a sentence holds, `a, b and c`.
named(List) ->
    [Last | Others] = lists:reverse(binary:split(List, <<", ">>, [global])),
    lists:reverse(Others) ++ binary:split(Last, <<" and ">>).

%% Each function of a module whose code names the host's `async_dist`, a
%% process flag it sets or a spawn's option, as {Module, Function}.
unwaiting(File) ->
    {ok, Forms} = epp_dodger:quick_parse_file(filename:join(?ROOT, File)),
    Module = list_to_atom(filename:basename(File, ".erl")),
    lists:usort([{Module, Function} || {function, _, Function, _, Clauses} <- Forms,
                                       names_async_dist(Clauses)]).

names_async_dist({atom, _, async_dist}) -> true;
names_async_dist(Form) when is_tuple(Form) -> names_async_dist(tuple_to_list(Form));
names_async_dist(Forms) when is_list(Forms) -> lists:any(fun names_async_dist/1, Forms);
names_async_dist(_) -> false.

%% docs/log/README.md: its index names every section by its title, the
%% standing ones and the dated entries, and links each by its file and the
%% anchor a renderer gives its heading, which the site's generator links a
%% citation of the log by (tools/site/links.ern). A regression test, written
%% after the index had missed thirty-eight entries (the log's *A Port Lost
%% While It Starts*), and after two of its anchors were found wrong as the
%% generator's third stage was built; it reads the anchors as the contents
%% lists' test does.
log_index_names_every_section_test() ->
    Named = log_index_links(log_index()),
    Sections = [{list_to_binary(filename:basename(File)), Head, Anchor}
                || File <- ern_repository:files(["docs/log/*.md"]),
                   {2, Head, Anchor} <- anchored(heads(ern_repository:read(File))),
                   Head =/= <<"Index">>],
    Titles = [hd(binary:split(Head, <<", 2026-">>)) || {_, Head, _} <- Sections],
    ?assert(length(Titles) > 500),
    ?assertEqual([], Titles -- [Name || [Name, _, _] <- Named]),
    Places = [{File, Anchor} || {File, _, Anchor} <- Sections],
    ?assertEqual([], [Link || [_, File, Anchor] = Link <- Named,
                              not lists:member({File, Anchor}, Places)]).

%% docs/log/README.md: an entry stands in the file of its date, which the
%% index dates it by, and no file of the log passes 256 KB, the ceiling that
%% keeps it under what GitHub renders (the log's *The Log by Day*). A
%% regression test, written with the split, after seventeen of the index's
%% links were found under another day; it does not ask GitHub, whose limit
%% it takes as measured there.
log_files_test() ->
    Files = ern_repository:files(["docs/log/*.md"]),
    Days = Files -- ["docs/log/README.md"],
    ?assert(length(Days) > 50),
    ?assertEqual([], [File || File <- Days,
                              re:run(filename:basename(File),
                                     "^\\d{4}-\\d{2}-\\d{2}\\.md$") =:= nomatch]),
    ?assertEqual([], [{File, Head} || File <- Days,
                                      {2, Head} <- heads(ern_repository:read(File)),
                                      binary:match(Head, day(File)) =:= nomatch]),
    {match, Dated} = re:run(log_index(), "^\\*\\*(\\d{4}-\\d{2}-\\d{2})\\.\\*\\*(.*)$",
                            [global, multiline, {capture, all_but_first, binary}]),
    ?assertEqual([], [{Day, File} || [Day, Line] <- Dated, [_, File, _] <- log_index_links(Line),
                                     File =/= <<Day/binary, ".md">>]),
    ?assertEqual([], [File || File <- Files,
                              byte_size(ern_repository:read(File)) > 256 * 1024]).

%% The date a day's file of the log is named for.
day(File) ->
    list_to_binary(filename:basename(File, ".md")).

%% The log's index, its section of docs/log/README.md.
log_index() ->
    [_, AfterHeading] = binary:split(ern_repository:read("docs/log/README.md"),
                                     <<"\n## Index\n">>),
    [Index, _] = binary:split(AfterHeading, <<"\n## ">>),
    Index.

%% The links of a part of the log's index, each its title, its file and its
%% anchor.
log_index_links(Text) ->
    {match, Links} = re:run(Text, "\\[((?:[^][]|\\[[^]]*\\])+)\\]\\(([^)#]+)#([^)]+)\\)",
                            [global, {capture, all_but_first, binary}]),
    Links.

%% A copyright in the first lines, an upstream author's header.
borrowed(Text) ->
    Head = binary:part(Text, 0, min(byte_size(Text), 2000)),
    re:run(Head, "copyright", [caseless]) =/= nomatch.

%% A table a tool of the repository wrote, by the marker it begins with.
generated(Text) ->
    re:run(Text, "^// Generated by tools/", [multiline]) =/= nomatch.

%% The report, its five files read as one text.
report() ->
    iolist_to_binary([ern_repository:read(File) || File <- ?REPORT]).

%% The examples and the programs kept for the tests, whose comments cite
%% the report.
examples() ->
    ern_repository:files(["examples/**/*.ern", "test/fixtures/programs/**/*.ern"]).

%% The shell's Ernest source, whose comments cite the report as the
%% standard library's do.
shell() ->
    ern_repository:files(["src/shell/**/*.ern"]).

%% The programs of the build written in Ernest, and the site generator's
%% helper in Erlang, whose comments cite the report too.
tools() ->
    ern_repository:files(["tools/**/*.ern", "tools/**/*.erl"]).

%% The toolchain's own code, whose comments cite the report as its rules
%% ask: the Erlang sources, includes and tests, the helper in C, the tests
%% under test/ and the bench's, the tools' scripts and the Makefiles.
toolchain() ->
    ern_repository:files(["src/**/*.erl", "src/**/*.hrl", "src/runtime/c_src/*.c", "test/*.erl",
                          "test/bench/*.erl", "tools/*.sh", "tools/*.escript", "Makefile",
                          "test/Makefile", "test/run.mk", "release/Makefile"]).

stdlib() ->
    ern_repository:files(["src/stdlib/*.ern", "src/libs/*/*.ern"]).

%% "3.9", "3", "Appendix A", "E.12" for the headings of a document.
section_numbers(Document) ->
    Lines = binary:split(Document, <<"\n">>, [global]),
    lists:append([line_section_numbers(Line) || Line <- Lines]).

%% The section numbers a line that is a heading names; none for any other.
line_section_numbers(Line) ->
    case re:run(Line, "^#{1,3} (?:([0-9]+(?:\\.[0-9]+)?)\\.? |Appendix ([A-Z])(?:\\.([0-9]+))?\\.)",
                [{capture, all_but_first, list}]) of
        {match, [Number]} -> [Number];
        {match, [[], Letter]} -> ["Appendix " ++ Letter];
        {match, [[], Letter, Section]} -> ["Appendix " ++ Letter, Letter ++ "." ++ Section];
        nomatch -> []
    end.

%% Every match of a pattern in a document, each its captured groups.
matches(Document, Pattern) ->
    case re:run(Document, Pattern, [global, unicode, {capture, all_but_first, list}]) of
        {match, Found} -> Found;
        nomatch -> []
    end.
