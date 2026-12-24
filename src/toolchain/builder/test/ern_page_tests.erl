%% Report §11.4: the renderer of the documentation a compiled module
%% carries. `ern doc` writes the whole page, which ern_cli_tests covers;
%% this is the one declaration the shell's `:doc` prints (§11.2).
-module(ern_page_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.4, §11.2: one declaration's entry, its heading, its signature,
%% and its text, and none where the module declares no such name
declaration_test() ->
    Beam = beam(),
    {ok, Page} = ern_page:declaration(Beam, <<"trim">>, entry),
    Text = unicode:characters_to_binary(Page),
    ?assertMatch({0, _}, binary:match(Text, <<"## String.trim">>)),
    %% report §11.4: a function's declaration, its parameters named
    ?assertMatch({_, _}, binary:match(Text, <<"String.trim(text : String) : String">>)),
    ?assertEqual(none, ern_page:declaration(Beam, <<"nosuchname">>, entry)).

%% report §11.4, §3.5: a type with no constructor's code block is its
%% declaration whole, with its parameters and without; and the prelude's
%% page writes a built-in type as §9.1 and §9.2 list it, `Int`,
%% `Address(m)` and `Map(k=, v)`, and its declared Never whole
no_constructor_page_test() ->
    Source = "/// A tag.\nexport type Meters\n\n/// Two tags.\nexport type Void(a, b)\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Meters">>, <<"```ernest\ntype Meters\n```">>},
                              {<<"Void">>, <<"```ernest\ntype Void(a, b)\n```">>}]],
    Prelude = unicode:characters_to_binary(ern_page:prelude_page()),
    [?assertMatch({_, _}, binary:match(Prelude, Block))
     || Block <- [<<"```ernest\nInt\n```">>, <<"```ernest\nAddress(m)\n```">>,
                  <<"```ernest\nMap(k=, v)\n```">>, <<"```ernest\ntype Never\n```">>]],
    ?assertEqual(nomatch, binary:match(Prelude, <<"type Int">>)).

%% report §11.4, §2.4: a function, a binding and a field named by a word
%% read by its position have their entries as any other name has, the
%% words at their places in each signature
words_read_by_position_page_test() ->
    Source = "/// An event.\nexport type Event = Event(alias : String)\n\n"
             "/// Its alias.\nexport fn alias(needs : Event) : String = needs.alias\n\n"
             "/// Applies.\nexport fn receiving(f : (Int) -> Int receiving m, derives : Int) : Int"
             " receiving m = f(derives)\n\n"
             "/// A value.\nexport let needs = 3\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Event">>, <<"type Event = Event(alias : String)">>},
                              {<<"alias">>, <<"M.alias(needs : Event) : String">>},
                              {<<"receiving">>,
                               <<"M.receiving(f : (Int) -> Int receiving m, derives : Int) : Int"
                                 " receiving m">>},
                              {<<"needs">>, <<"M.needs : Int">>}]].

%% report §11.4, §3.12: an alias's code block is the alias whole, an alias
%% its body names written as its expansion
alias_page_test() ->
    Source = "/// A pair.\nexport type alias Pair(a) = #(a, a)\n\n"
             "/// Pairs.\nexport type alias Pairs = List(Pair(Int))\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Pair">>, <<"```ernest\ntype alias Pair(a) = #(a, a)\n```">>},
                              {<<"Pairs">>,
                               <<"```ernest\ntype alias Pairs = List(#(Int, Int))\n```">>}]].

%% Appendix E.0 shape rule 6, report §11.4: a doc block's `since` line is
%% its whole last line, and a sentence that ends in "since" and a number
%% is text. A regression test: "The seconds elapsed since 1970" was read
%% as a `since` line, rendered *Since 1970.*, and cut
since_line_test() ->
    Source = "/// The seconds elapsed since 1970\n"
             "export fn elapsed() : Int = 0\n\n"
             "/// The minutes.\n///\n/// since 0.3.0\n"
             "export fn minutes() : Int = 0\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    {ok, Elapsed} = ern_page:declaration(Beam, <<"elapsed">>, entry),
    ElapsedText = unicode:characters_to_binary(Elapsed),
    ?assertMatch({_, _}, binary:match(ElapsedText, <<"The seconds elapsed since 1970">>)),
    ?assertEqual(nomatch, binary:match(ElapsedText, <<"*Since">>)),
    {ok, Minutes} = ern_page:declaration(Beam, <<"minutes">>, entry),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Minutes),
                                      <<"*Since m 0.3.0.*">>)).

%% report §11.4: a package's module writes each `since` line, the module's
%% and a declaration's own, with the package's name before the version, the
%% first segment of the module's path, in the page, in its head and in one
%% declaration as `:doc` shows them (§11.2), and in the manual page. A
%% regression test: a package's release was written as Ernest's is,
%% *Since 0.1.0.*
package_since_test() ->
    Source = "//! Requests.\n//!\n//! since 0.1.0\n\n"
             "/// Gets.\n///\n/// since 0.2.0\nexport fn get() : Int = 1\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['Http'], Source),
    {ok, _, Beam} = ern_compile:compile(['Http'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "http.ern")),
    [?assertMatch({_, _}, binary:match(Page, Line))
     || Line <- [<<"# Ernest module Http\n\n*Since http 0.1.0.*\n\nRequests.">>,
                 <<"```\n\n*Since http 0.2.0.*\n\nGets.">>]],
    ?assertEqual(nomatch, binary:match(Page, <<"*Since 0.">>)),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(ern_page:module_head(Beam)),
                                      <<"*Since http 0.1.0.*">>)),
    {ok, Get} = ern_page:declaration(Beam, <<"get">>, entry),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Get),
                                      <<"*Since http 0.2.0.*">>)),
    Manual = manual(Beam),
    [?assertMatch({_, _}, binary:match(Manual, Line))
     || Line <- [<<"\\fISince http 0.1.0.\\fR">>, <<"\\fISince http 0.2.0.\\fR">>]].

%% report §11.4: a manual page's footer names the module's package, as its
%% `since` lines name it, and the version its package's `VERSION` holds,
%% and the toolchain's version text where the job read no version or the
%% module stands at a namespace no package's name may take. Written with
%% the code, which named Ernest's release on every page
package_footer_test() ->
    Http = compiled(['Http'], "//! Requests.\n\nexport fn get() : Int = 1\n"),
    %% roff writes a hyphen-minus in the version text as `\-`
    Ernest = iolist_to_binary(["\"Ernest ",
                               string:replace(ern_release:version_text(), "-", "\\-", all),
                               "\" \"Ernest Manual\""]),
    ?assertMatch({_, _}, binary:match(manual(Http, "0.7.0"),
                                      <<".TH \"Ernest.Http\" \"3ern\" \"\" \"http 0.7.0\" "
                                        "\"Ernest Manual\"\n">>)),
    ?assertMatch({_, _}, binary:match(manual(Http, none), Ernest)),
    Taken = compiled(['Markdown'], "//! Taken.\n\nexport fn one() : Int = 1\n"),
    ?assertMatch({_, _}, binary:match(manual(Taken, "0.7.0"), Ernest)).

%% report §11.4, §2.2: a module's page holds its doc block, its `//!` lines,
%% and a declaration's section the text of its `///` lines, whatever blank
%% lines and comments stand among them, which add nothing to the text
page_of_doc_blocks_test() ->
    Source = "// A header.\n\n//! Requests.\n\n// a note\n//! More.\n\n"
             "/// Gets.\n\n/// Once.\nexport fn get() : Int = 1\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['Http'], Source),
    {ok, _, Beam} = ern_compile:compile(['Http'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "http.ern")),
    [?assertMatch({_, _}, binary:match(Page, Text))
     || Text <- [<<"# Ernest module Http\n\nRequests.\nMore.\n">>, <<"\n\nGets.\nOnce.\n">>]],
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(ern_page:module_head(Beam)),
                                      <<"Requests.\nMore.">>)).

%% report §11.4, §11.9: a module under a package's top writes the package's
%% name, the first segment of its path, `net` of `Net.Http`
package_since_under_test() ->
    Source = "//! Requests.\n//!\n//! since 0.1.0\n\nexport fn get() : Int = 1\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['Net', 'Http'], Source),
    {ok, _, Beam} = ern_compile:compile(['Net', 'Http'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "net/http.ern")),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module Net.Http\n\n"
                                              "*Since net 0.1.0.*\n\n">>)).

%% report §11.4, Appendix G: a module of the standard library's, and one of
%% a library of the toolchain's own, writes its `since` line as Ernest's
%% release, with no package's name
own_since_test() ->
    [Markdown] = [filename:join(Library, "markdown.erc")
                  || Library <- ern_tree:libraries(), filename:basename(Library) =:= "markdown"],
    [begin
         {ok, Beam} = file:read_file(File),
         Page = unicode:characters_to_binary(ern_page:page(Beam, "own.ern")),
         ?assertMatch({_, _}, binary:match(Page, Title)),
         ?assertEqual(nomatch, binary:match(Page, Named))
     end || {File, Title, Named} <- [{filename:join(ern_prelude:stdlib_directory(), "list.erc"),
                                      <<"# Ernest module List\n\n*Since 0.1.0.*\n\n">>,
                                      <<"*Since list">>},
                                     {Markdown, <<"# Ernest module Markdown\n\n*Since 0.">>,
                                      <<"*Since markdown">>}]].

%% report §11.4, §4.5: a member is headed by the form a program writes at
%% its type, each operand written as its type as a caller writes it, from
%% the root, and its code block's line is the form with its parameters
%% named without their types, its result and its requirement after them;
%% the members follow the module's other declarations, each type's
%% together, the types in the order of their first members, a type's
%% `compare` first, then its infix operators by their text, then its
%% `negate`; and `:doc` shows a member alone in the same form. Written with
%% the layout, and the heading with the form
member_page_test() ->
    Source = "export type Stack(a) = Stack(items : List(a))\n\n"
             "export fn Stack.<>(stack : Stack(a), other : Stack(a)) : Stack(a) =\n"
             "    Stack(items = stack.items <> other.items)\n\n"
             "/// Orders stacks.\n"
             "export fn Stack.compare(left : Stack(a), right : Stack(a)) : Ordering"
             " needs a.compare =\n"
             "    compare(left.items, right.items)\n\n"
             "export type Point = Point(x : Int)\n\n"
             "export fn Point.negate(point : Point) : Point = Point(x = -point.x)\n\n"
             "export fn Point.compare(left : Point, right : Point) : Ordering =\n"
             "    compare(left.x, right.x)\n\n"
             "export fn size(stack : Stack(a)) : Int = List.size(stack.items)\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "m.ern")),
    ?assertEqual([<<"## M.Stack">>, <<"## M.Point">>, <<"## M.size">>,
                  <<"## compare(M.Stack(a), M.Stack(a))">>, <<"## M.Stack(a) <> M.Stack(a)">>,
                  <<"## compare(M.Point, M.Point)">>, <<"## -M.Point">>], headings(Page)),
    [?assertMatch({_, _}, binary:match(Page, Form))
     || Form <- [<<"## compare(M.Stack(a), M.Stack(a))\n\n```ernest\ncompare(left, right) :"
                   " Ordering needs a.compare\n```\n\nOrders stacks.">>,
                 <<"```ernest\nstack <> other : Stack(a)\n```">>,
                 <<"```ernest\ncompare(left, right) : Ordering\n```">>,
                 <<"```ernest\n-point : Point\n```">>,
                 <<"```ernest\nM.size(stack : Stack(a)) : Int\n```">>]],
    {ok, Alone} = ern_page:declaration(Beam, <<"Point.negate">>, entry),
    ?assertEqual(<<"## -M.Point\n\n```ernest\n-point : Point\n```\n\n">>,
                 unicode:characters_to_binary(Alone)).

%% report §11.4: a member of a type at an instance of it, a `+` that
%% `geo.ern` declares on `Vec(Int)`, is headed by its operands' own type,
%% the module's name before it, and its code block's line keeps the
%% module's names. Written with the heading
member_at_instance_test() ->
    Source = "export type Vec(a) = Vec(x : a, y : a)\n\n"
             "export fn Vec.+(left : Vec(Int), right : Vec(Int)) : Vec(Int) =\n"
             "    Vec(x = left.x + right.x, y = left.y + right.y)\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['Geo'], Source),
    {ok, _, Beam} = ern_compile:compile(['Geo'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "geo.ern")),
    ?assertEqual([<<"## Geo.Vec">>, <<"## Geo.Vec(Int) + Geo.Vec(Int)">>], headings(Page)),
    ?assertMatch({_, _}, binary:match(Page, <<"## Geo.Vec(Int) + Geo.Vec(Int)\n\n```ernest\n"
                                              "left + right : Vec(Int)\n```">>)).

%% report §11.4, §4.8: a prelude type's module declares the type's members
%% under the type's name, `Int.compare` and `Int.+`, and its page heads
%% each by its form at the type, the prelude's type written plain, and
%% lists them after its functions in their order, each in its form; the
%% documentation keys each by the type's name and its own, `Int.compare`,
%% as every module keys a member (Appendix H). Written with the layout
prelude_type_members_test() ->
    {ok, Beam} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "int.erc")),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "int.ern")),
    Headings = headings(Page),
    ?assertEqual([<<"## compare(Int, Int)">>, <<"## Int % Int">>, <<"## Int * Int">>,
                  <<"## Int + Int">>, <<"## Int - Int">>, <<"## Int / Int">>, <<"## -Int">>],
                 lists:nthtail(length(Headings) - 7, Headings)),
    [?assertMatch({_, _}, binary:match(Page, Form))
     || Form <- [<<"```ernest\ncompare(left, right) : Ordering\n```">>,
                 <<"```ernest\nleft + right : Int\n```">>,
                 <<"```ernest\ndividend / divisor : Int\n```">>,
                 <<"```ernest\n-int : Int\n```">>]],
    {ok, {docs_v1, _, _, _, _, _, Entries}} = ern_docs:read(Beam),
    Keys = [Key || {{function, Key, _}, _, _, _, _} <- Entries],
    ?assert(lists:member('Int.compare', Keys)),
    ?assert(lists:member('Int.+', Keys)),
    ?assertNot(lists:member(compare, Keys)).

%% report §11.4: a constructor's or a field's doc block is whole within its
%% item, each line after its first at the item's content column, a blank
%% line empty, so that a list, a code block and a second paragraph stay in
%% the item, in the page and in the manual page under the item's `.RS`;
%% and a doc block of one line writes its item as before. A regression
%% test: they were written at the item's margin, a list as items of the
%% constructors' list and the rest at the page's top
item_blocks_test() ->
    Source = "/// A shape.\nexport type Shape =\n"
             "    /// A circle.\n    ///\n    /// - one item\n    /// - another item\n"
             "    Circle(Int)\n"
             "    /// A square.\n    ///\n    /// ```ernest\n    /// Shape.Square(2)\n"
             "    /// ```\n"
             "  | Square(Int)\n\n"
             "/// A point.\nexport type Point = Point(\n"
             "    /// Across.\n    ///\n    /// Second paragraph.\n    x : Int,\n"
             "    /// Down.\n    y : Int)\n",
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(['M'], Source),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "m.ern")),
    [?assertMatch({_, _}, binary:match(Page, Item))
     || Item <- [<<"- `Circle`: A circle.\n\n  - one item\n  - another item\n">>,
                 <<"- `Square`: A square.\n\n  ```ernest\n  Shape.Square(2)\n  ```\n">>,
                 <<"- `Point`\n  - `x : Int`: Across.\n\n    Second paragraph.\n"
                   "  - `y : Int`: Down.\n">>]],
    Manual = manual(Beam),
    [?assertMatch({_, _}, binary:match(Manual, Item))
     || Item <- [<<"\\fBCircle\\fR: A circle.\n.RS 2\n.IP \\(bu 2\none item\n"
                   ".IP \\(bu 2\nanother item\n.RE\n.IP \\(bu 2\n\\fBSquare\\fR">>,
                 <<"\\fBSquare\\fR: A square.\n.RS 2\n.PP\n.RS 4\n.nf\nShape.Square(2)\n"
                   ".fi\n.RE\n.RE\n">>,
                 <<"\\fBx : Int\\fR: Across.\n.RS 2\n.PP\nSecond paragraph.\n.RE\n"
                   ".IP \\(bu 2\n\\fBy : Int\\fR: Down.\n.RE\n">>]].

%% Report §11.4: a module's manual page, made in a run as `ern doc --man`
%% makes it, libs/markdown's bindings evaluated first, its footer naming
%% the package's Version or, with none, the toolchain's version text.
manual(Beam) ->
    manual(Beam, none).

manual(Beam, Version) ->
    Self = self(),
    Options = ern_helpers:quiet(#{init => fun() -> ern_rt:init_modules(['ern@markdown']) end}),
    ok = ern_rt:run_main(fun() -> Self ! {manual, ern_page:manual(Beam, "m.ern", Version)} end,
                         <<"main">>, Options),
    unicode:characters_to_binary(ern_waits:wait(manual)).

%% The module at Namespace compiled from Source.
compiled(Namespace, Source) ->
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(Namespace, Source),
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env),
    Beam.

%% report Appendix G.2, and CLAUDE.md's *What the user wants of Ernest*: the
%% work of `Markdown.parse`, which every page is read with, grows with a
%% list's items and not with their square. The work is the host's count of
%% the reductions of the parse, for a list of 1,000 items and for eight
%% times as many. Work that grows with the items grows eight times. The host
%% charges an append a reduction for some twenty elements it copies, so a
%% square of copies is a small part of the reductions at these sizes, and
%% grew them near ten times; the bound is a tenth over eight. A regression
%% test, seen to fail without the mend: each item was appended to the items
%% read and its leaves to theirs
list_parse_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      One = list_reductions(1000),
                      ?assert(list_reductions(8000) < 8.8 * One)
                  end}.

%% The reductions of `Markdown.parse` over a list of Count items, `- a`
%% each, which it reads as one list of them, in a run's process of its own,
%% whose error handler loads the units the parse calls at their first call
%% (report §11.2); a list of one item makes those calls before the count
%% begins.
list_reductions(Count) ->
    Self = self(),
    Text = binary:copy(<<"- a\n">>, Count),
    ok = ern_rt:run_main(
           fun() ->
               {Parse, 1} = ern_code:function('ern@markdown', ['Markdown', parse]),
               [{'Items', 'None', [_]}] = apply('ern@markdown', Parse, [<<"- a\n">>]),
               {reductions, Before} = erlang:process_info(self(), reductions),
               [{'Items', 'None', Items}] = apply('ern@markdown', Parse, [Text]),
               {reductions, After} = erlang:process_info(self(), reductions),
               Count = length(Items),
               Self ! {reductions, After - Before}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

%% report Appendix G.2, §10: `Markdown.parse` reads a paragraph's inlines
%% in one pass over its bytes, so that its work grows with the text and not
%% with its square: four times at four times the text. Each shape is read
%% at 2,000 bytes and at 8,000, and the host's count of the reductions of
%% the parse grows under eight times. A regression test, seen to fail
%% without the mend: each run of marks, bracket and backtick run that
%% nothing closed, and each `](` whose destination did not end, was searched
%% to the text's end, and a link's text found was read a second time; the
%% work grew 13 to 16 times, and 7.9 for backtick runs of growing size.
inlines_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Shapes = inline_shapes(),
                      Small = parse_reductions([Shape(2000) || {_, Shape} <- Shapes]),
                      Large = parse_reductions([Shape(8000) || {_, Shape} <- Shapes]),
                      Over = [{Name, One, Four}
                              || {{Name, _}, One, Four} <- lists:zip3(Shapes, Small, Large),
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% Each shape the inline reader once read in time that grew with the
%% square of its text, as a paragraph of about Size bytes: runs of marks
%% that open emphasis nothing closes, brackets and images that open no
%% link, brackets nested, destinations that do not end, links nested in a
%% link's text, and backtick runs that nothing closes, of one size after a
%% backslash and of growing sizes.
inline_shapes() ->
    Repeated = fun(Unit) -> fun(Size) -> binary:copy(Unit, Size div byte_size(Unit)) end end,
    [{marks, Repeated(<<"*a ">>)},
     {underscores, Repeated(<<"_a ">>)},
     {strong_marks, Repeated(<<"**a ">>)},
     {alternating_marks, Repeated(<<"*a _a ">>)},
     {brackets, Repeated(<<"[a ">>)},
     {images, Repeated(<<"![a ">>)},
     {nested_brackets,
      fun(Size) -> iolist_to_binary([binary:copy(<<"[">>, Size div 2), "a",
                                     binary:copy(<<"]">>, Size div 2)]) end},
     {open_destinations, Repeated(<<"[a](">>)},
     {destinations, Repeated(<<"[a](b">>)},
     {nested_links,
      fun(Size) -> iolist_to_binary([binary:copy(<<"[">>, Size div 5), "a",
                                     binary:copy(<<"](u)">>, Size div 5)]) end},
     {escaped_ticks, Repeated(<<"\\``a">>)},
     {growing_ticks, fun(Size) -> growing_ticks(1, Size, []) end}].

%% Runs of backticks of sizes 1, 2, 3 and on, an `a` after each, to about
%% Size bytes.
growing_ticks(Run, Size, Acc) when Size =< Run ->
    iolist_to_binary(lists:reverse(Acc));
growing_ticks(Run, Size, Acc) ->
    growing_ticks(Run + 1, Size - Run - 1, [[binary:copy(<<"`">>, Run), "a"] | Acc]).

%% The reductions of `Markdown.parse` over each text, each read as one
%% paragraph, in a run's process as list_reductions/1 counts them, which a
%% text of each kind of inline makes the first calls in.
parse_reductions(Texts) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {Parse, 1} = ern_code:function('ern@markdown', ['Markdown', parse]),
               First = <<"*a* **b** `c` [d](e \"f\") ![g](<h>) <i:j>">>,
               [{'Paragraph', _}] = apply('ern@markdown', Parse, [First]),
               Self ! {reductions, [paragraph_reductions(Parse, Text) || Text <- Texts]}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

paragraph_reductions(Parse, Text) ->
    {reductions, Before} = erlang:process_info(self(), reductions),
    [{'Paragraph', _}] = apply('ern@markdown', Parse, [Text]),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% report Appendix G.2, §10: `Markdown.parse` and `Markdown.located` hold, as
%% they read, what they have read for their answer and the lines still to
%% read, and let a line go once its block is read. Each reads 2,000
%% sections, a heading, a paragraph, a list and a code block each, whose
%% lines take under half the words of what is read from them, so a reading
%% holds about its answer at most; the bound, a quarter over the answer's
%% words with the stack counted, leaves room for the block being read. A
%% regression test, seen to fail without the mend: each recursed once per
%% block, held the lines after every block until the text ended and
%% gathered both answers, 1.7 times its own.
parse_holds_what_it_reads_test_() ->
    Section = <<"## Section\n\nA paragraph with *emphasis*, **strong** words, `code` and a\n"
                "[link](https://example.org/), which runs over a second line.\n\n"
                "- one item\n- another item with `code`\n- the last item\n\n"
                "```ernest\nlet x = 1\n```\n\n">>,
    {timeout, 60, fun() ->
                      Over = [{Function, Held, Words} || Function <- [parse, located],
                                                         {Held, Words} <- [held(Function, Section)],
                                                         Held > Words * 5 div 4],
                      ?assertEqual([], Over)
                  end}.

%% report Appendix G.2, §10: `Markdown.parse` reads a paragraph's inlines
%% from the paragraph's bytes, and holds as it reads them its answer and
%% what it has read for it, which is under half its answer's words. It
%% reads one paragraph of 2,000 pieces, each with emphasis, strong
%% emphasis, a code span and a link, and the bound is twice the answer's
%% words. A regression test, seen to fail without the mend: the reader held
%% the paragraph as lists of its characters, and copies of them, near three
%% times its answer here.
paragraph_held_test_() ->
    Piece = <<"A paragraph with *emphasis*, **strong** words, `code` and a\n"
              "[link](https://example.org/), which runs over a second line.\n">>,
    {timeout, 60, fun() ->
                      {Held, Words} = held(parse, Piece),
                      ?assert(Held < 2 * Words)
                  end}.

%% The most words `Markdown.Function` holds at a collection, its stack among
%% them, and its answer's words, as it reads 2,000 copies of Piece in a
%% process whose every collection is a full one (`fullsweep_after` 0), so
%% that each counts all the process holds, which the host's trace of its
%% collections reads. A run's process makes the calls that load the units
%% first, reading one copy (report §11.2), as list_reductions/1 has it, and
%% is the trace's receiver.
held(Function, Piece) ->
    Self = self(),
    Text = binary:copy(Piece, 2000),
    ok = ern_rt:run_main(
           fun() ->
               {Name, 1} = ern_code:function('ern@markdown', ['Markdown', Function]),
               _ = apply('ern@markdown', Name, [Piece]),
               Main = self(),
               Reader = spawn_opt(fun() ->
                                          receive read -> ok end,
                                          Answer = apply('ern@markdown', Name, [Text]),
                                          Main ! {answer, self(), erts_debug:flat_size(Answer)}
                                  end, [{fullsweep_after, 0}]),
               1 = erlang:trace(Reader, true, [garbage_collection]),
               Reader ! read,
               Self ! {held, most_held(Reader, 0)}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(held).

%% The most words the reader held after a collection, its stack among them,
%% and then its answer's words; a wait in a test's code, the host's to the
%% deadlock detector.
most_held(Reader, Most) ->
    receive
        {trace, Reader, gc_major_end, Info} ->
            {heap_size, Heap} = lists:keyfind(heap_size, 1, Info),
            {stack_size, Stack} = lists:keyfind(stack_size, 1, Info),
            most_held(Reader, max(Most, Heap + Stack));
        {trace, Reader, _, _} ->
            most_held(Reader, Most);
        {answer, Reader, Words} ->
            {Most, Words}
    end.

%% A page's headings of level two, in order.
headings(Page) ->
    [Line || Line <- binary:split(Page, <<"\n">>, [global]),
             binary:match(Line, <<"## ">>) =:= {0, 3}].

beam() ->
    {ok, Beam} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "string.erc")),
    Beam.
