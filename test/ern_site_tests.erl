%% The site's generator, tools/site.ern, run over a tree of its own: the
%% documents under fixtures/site/tree/, each standing at the path of the
%% document it plays, the guide, the tour, the report, the library's pages,
%% Why, the questions, the deployment guide, the README, the release notes,
%% the log, the projects' list and the manifest of the projects' releases,
%% with a project's pages as `make site` writes them, beside the site's
%% files, ../site/, and the logos.
%%
%% The pages it writes are held to the expected ones under fixtures/site/expected/,
%% their assets' digests aside, so that the look and the generation never
%% drift; the assets, the gathered icons, the qualified names' and the log's
%% links, the descriptions of the site's own pages, the robots' file, the
%% sitemap and its percent-encoding of a segment, the refusals, the build's
%% check of its links, the templates' tokens and their limits' spans are
%% held each by a test of its own, and the generator is run over the
%% repository's own documents, an export of HEAD. `make site-expected` writes the expected
%% pages again after a change to the look that is meant (write_expected/0).
%% Run from this directory by its Makefile, after `make`, which builds the
%% generator into ../build/tools. Every test here but robots/0 and
%% sitemap/0 was written after the generator, a regression test.
%%
%% Beside the generator, deployment_test/0 holds what the files of the
%% site's deployment, ../site/deploy/, must agree on with the site's own.
%%
%% The tests need the repository's history: the pages' dates are read at
%% ?TAG, and head/0 exports HEAD, so they run in a clone that holds both,
%% and not in a shallow clone or an export.
-module(ern_site_tests).

-include_lib("eunit/include/eunit.hrl").

-export([fixture_site/1, repository_site/1, write_expected/0]).

-define(TREE, "fixtures/site/tree").
-define(EXPECTED, "fixtures/site/expected").
-define(SOURCE, "build/site/source").
-define(OUT, "build/site/out").
%% The release the pages name, and the revision their links to GitHub and
%% their dates name: a source's last commit at a commit stays as it is, and
%% this one, the commit that cut the report's toolchain into three files,
%% holds every source the pages name, site/templates/, report/runtime.md and
%% report/shell.md among them.
-define(VERSION, "9.9.9").
-define(TAG, "a09c566328efb4496d470782ce95ae96fea97a72").
%% The root's files whose names hold a digest of their content
%% (docs/design/site.md *The generation*); the icons' file,
%% which the generator gathers, is named so too.
-define(DIGESTED, ["assets/css/site.css", "assets/js/site.js"]).
-define(ICONS, "../site/root/assets/img/icons").
-define(LOGOS, ["ernest-mark.svg", "ernest-avatar-64.png", "ernest-social-light.png"]).
%% The site's deployment, its files as they are installed (docs/design/site.md
%% *The deployment*).
-define(DEPLOY, "../site/deploy").

%% docs/design/site.md *The generation*, *Anchors* and *Links*: the generator
%% run once over the fixture's tree, and each part of what it wrote held by
%% a test below.
generated_test_() ->
    {setup, fun generated/0, fun(_) -> ok end,
     [{"pages", fun pages/0}, {"assets", fun assets/0}, {"icons", fun icons/0},
      {"qualified", fun qualified/0}, {"projected", fun projected/0},
      {"logged", fun logged/0}, {"parts", fun parts/0},
      {"described", fun described/0}, {"robots", fun robots/0}, {"sitemap", fun sitemap/0},
      {"encoded", {timeout, 30, fun encoded/0}},
      {"refused", {timeout, 30, fun refused/0}},
      {"collided", {timeout, 30, fun collided/0}},
      {"declared twice", {timeout, 30, fun declared_twice/0}},
      {"project link", {timeout, 30, fun project_link/0}},
      {"project html", {timeout, 30, fun project_html/0}},
      {"schemes", {timeout, 30, fun schemes/0}},
      {"unlisted", {timeout, 30, fun unlisted/0}},
      {"unprojected", {timeout, 30, fun unprojected/0}},
      {"unlogged", {timeout, 30, fun unlogged/0}},
      {"absolute", {timeout, 30, fun absolute/0}},
      {"additions", {timeout, 30, fun additions/0}},
      {"operator", {timeout, 30, fun operator/0}},
      {"dangling", {timeout, 30, fun dangling/0}},
      {"head", {timeout, 60, fun head/0}}]}.

%% docs/design/site.md *The root*,
%% *Anchors*, *The homepage*, *Every page*, *The other pages*, *Links*, *The
%% templates*, *The generation* and *The live shell*: every page the site
%% has, as the expected pages show them.
%%
%% The books' contents pages and
%% chapters, the guide's with its sections, the tour's with each chapter's
%% line; the report's five files whole, with their version lines, their
%% sections' margin lines and their contents page; each module's page with
%% its declarations anchored by name, its signatures and its examples, and
%% the library's contents pages; Why, the questions, Install, Releases and
%% the deployment guide, a heading anchored by its GitHub anchor or its
%% number, a GitHub anchor of a heading holding `§` or sharing its digits
%% with another's led to its number; Projects, a project a line with its
%% icon, its name linked and its purpose, and a link to its manual pages
%% where the manifest names its release; the homepage, its claims and its
%% example; the shell's page, each of its numbers a span holding the words
%% it reads without the script; and the 404 page.
%%
%% A project's contents page, its release linked under its heading, and its
%% modules' pages, one at a nested path, each written as a library's is,
%% its book its project, its footer naming its source in the project's
%% repository at the release's tag with no date, and a bare `§` of its text
%% left as text.
%%
%% Each with its citations made links, its links written for GitHub
%% led to the site's pages, its code colored by the toolchain's lexer, each
%% block's buttons as its document's tests give them, its sidebar, its
%% previous and next, and its footer naming its source with its date, all in
%% the readable form; a block a bare shell cannot run, which the fixture's
%% site/unrunnable.md lists, has Copy alone. It does not cover the
%% browser's reading of a page, which test/ern_browser_tests.erl drives.
pages() ->
    Expected = files(?EXPECTED),
    ?assertEqual(["404.html", "deployment/index.html", "faq/index.html", "guide/0.html",
                  "guide/1.html", "guide/2.html", "guide/index.html", "index.html",
                  "install/index.html", "man/index.html", "man/libs/index.html",
                  "man/libs/markdown/index.html", "man/libs/markdown/markdown.html",
                  "man/stdlib/index.html", "man/stdlib/list.html", "man/stdlib/prelude.html",
                  "projects/ernest-epx/epx.html", "projects/ernest-epx/epx/gc.html",
                  "projects/ernest-epx/index.html", "projects/index.html", "releases/index.html",
                  "report/index.html",
                  "report/language.html", "report/library.html", "report/runtime.html",
                  "report/shell.html", "report/toolchain.html",
                  "shell/index.html", "tour/1.html", "tour/2.html", "tour/index.html",
                  "why/index.html"], Expected),
    ?assertEqual(Expected, [File || File <- files(?OUT), filename:extension(File) =:= ".html"]),
    ?assertEqual([], [File || File <- Expected,
                              undigested(read(?EXPECTED, File)) =/= undigested(read(?OUT, File))]).

%% docs/design/site.md *The look* and *The generation*: the
%% root copied, laid out as served, the stylesheet, the script and the
%% icons' file each under a name holding the first eight hexadecimal digits
%% of its SHA-1 digest, and named so by every page; the vendored files and
%% the rest under their own names; the three logos at their paths in the
%% repository's assets/; and beside them the robots' file and the sitemap,
%% which robots/0 and sitemap/0 hold.
assets() ->
    Root = files("../site/root"),
    Named = maps:from_list([{File, digested(read("../site/root", File), File)}
                            || File <- ?DIGESTED]),
    Icons = gathered(),
    ?assertEqual(lists:sort([maps:get(File, Named, File) || File <- Root]
                            ++ [Icons] ++ ["assets/" ++ Logo || Logo <- ?LOGOS]
                            ++ ["robots.txt", "sitemap.xml"]),
                 [File || File <- files(?OUT), filename:extension(File) =/= ".html"]),
    ?assertEqual([], [File || File <- Root,
                              read("../site/root", File)
                                  =/= read(?OUT, maps:get(File, Named, File))]),
    Page = read(?OUT, "guide/1.html"),
    ?assertEqual([], [Name || Name <- [Icons | maps:values(Named)],
                              binary:match(Page, list_to_binary("\"/" ++ Name)) =:= nomatch]).

%% docs/design/site.md *The templates*, site/templates/README.md:
%% the icons' file the generator gathers, a symbol for each icon of
%% site/root/assets/img/icons/, by its file's name and in their order, each
%% with its icon's viewBox and fill and its children as they are, and no
%% stroke of its own, which the stylesheet's .icon gives.
icons() ->
    Names = [filename:basename(File, ".svg") || File <- files(?ICONS),
                                                filename:extension(File) =:= ".svg"],
    Sprite = read(?OUT, gathered()),
    ?assertEqual([list_to_binary(Name) || Name <- Names],
                 [Name || [Name] <- matches(Sprite, "<symbol id=\"([^\"]+)\"")]),
    ?assertEqual(nomatch, binary:match(Sprite, <<"stroke">>)),
    ?assertEqual([], [Name || Name <- Names,
                              binary:match(Sprite, symbol(read(?ICONS, Name ++ ".svg"), Name))
                                  =:= nomatch]).

%% An icon's symbol as the sprite holds it, from the icon's file: its
%% viewBox and fill, and each child a level in.
symbol(Icon, Name) ->
    [[ViewBox]] = matches(Icon, "\n  viewBox=\"([^\"]+)\""),
    [[Fill]] = matches(Icon, "\n  fill=\"([^\"]+)\""),
    [_, Children] = binary:split(Icon, <<"\n>\n">>),
    Lines = [<<"  ", Line/binary>> || Line <- binary:split(Children, <<"\n">>, [global]),
                                      Line =/= <<>>, Line =/= <<"</svg>">>],
    iolist_to_binary(["\n  <symbol id=\"", Name, "\" viewBox=\"", ViewBox, "\" fill=\"", Fill,
                      "\">\n", [[Line, "\n"] || Line <- Lines], "  </symbol>\n"]).

%% docs/design/site.md *Links*: a qualified name in code or in
%% backticks links to its declaration in /man/ where a module's page
%% heads it, an operator among them, its fragment percent-encoded
%% (*Anchors*), and on the declaration's own page to its anchor alone; a
%% bare name is text, and so is a name the library does not declare, a code
%% span that is more than a name, and a member of a type the page's own
%% code declares (report §4.2).
qualified() ->
    Guide = read(?OUT, "guide/1.html"),
    List = <<"<a href=\"/man/stdlib/list.html#List.">>,
    Parse = <<"<a href=\"/man/libs/markdown/markdown.html#Markdown.parse\">">>,
    [?assertMatch({_, _}, binary:match(Guide, Linked))
     || Linked <- [<<List/binary, "size\"><code>List.size</code></a>">>,
                   <<Parse/binary, "<code>Markdown.parse</code></a>">>,
                   <<List/binary, "%3C%3E\"><code>List.&lt;&gt;</code></a>">>,
                   <<List/binary, "size\"><span class=\"tok-type\">List</span>.size</a>(list)">>]],
    [?assertMatch({_, _}, binary:match(Guide, <<" <code>", Text/binary, "</code>">>))
     || Text <- [<<"spawn">>, <<"List.map">>, <<"List.size(list)">>]],
    ?assertMatch({_, _}, binary:match(Guide, <<"<span class=\"tok-type\">Markdown</span>.size">>)),
    ?assertMatch({_, _}, binary:match(read(?OUT, "guide/2.html"),
                                      <<" <code>Markdown.parse</code>">>)),
    ?assertMatch({_, _}, binary:match(read(?OUT, "man/stdlib/list.html"),
                                      <<"<a href=\"#List.size\"><code>List.size</code></a>">>)).

%% docs/design/site.md *Links*: on a project's page a qualified name links
%% to the project's declarations and the library's, a signature's among
%% them, and a citation of the report to its section, while a bare `§`
%% names the project's own document's section and stays text.
projected() ->
    Gc = read(?OUT, "projects/ernest-epx/epx/gc.html"),
    Epx = read(?OUT, "projects/ernest-epx/epx.html"),
    [?assertMatch({_, _}, binary:match(Page, Linked))
     || {Page, Linked}
            <- [{Gc, <<"<a href=\"/man/stdlib/list.html#List.size\">">>},
                {Gc, <<"<a href=\"/projects/ernest-epx/epx.html#Epx.create\">">>},
                {Gc, <<"<a href=\"/projects/ernest-epx/epx.html#Epx.Pixmap\">">>},
                {Epx, <<"<a href=\"/projects/ernest-epx/epx/gc.html#Epx.Gc.create\">"
                        "<code>Epx.Gc.create</code></a>">>},
                {Epx, <<"(<a href=\"/report/language.html#5.4\">report §5.4</a>)"/utf8>>},
                {Epx, <<"Its design §2 names"/utf8>>}]].

%% docs/design/site.md *Links*: a qualified name a project declares is
%% text on Ernest's own pages, which link to the library's declarations
%% alone, since the report names a project's module only as an example.
unprojected() ->
    {Status, Output} =
        varied("build/site/unprojected",
               [{"guide/faq.md", appending("\nA project's function, `Epx.create`.\n")}]),
    ?assertEqual({0, <<>>}, {Status, Output}),
    ?assertMatch({_, _}, binary:match(read("build/site/unprojected-out", "faq/index.html"),
                                      <<"function, <code>Epx.create</code>.">>)).

%% docs/design/site.md *Links*: a qualified name two projects declare is
%% refused, naming it and the two projects, since a link leads to one
%% declaration.
declared_twice() ->
    Entry = <<"        },\n        {\n            \"name\": \"ernest_httpd\",\n"
              "            \"version\": \"0.5.0\",\n            \"url\": \"https://github.com/"
              "joagre/ernest-httpd/releases/download/v0.5.0/ernest_httpd-0.5.0.tar.gz\"\n"
              "        }\n    ]">>,
    Named = fun(Bytes) -> binary:replace(Bytes, <<"        }\n    ]">>, Entry) end,
    Page = <<"# Ernest module ErnestHttpd\n\nThe fixture's second project.\n\n"
             "## Epx.create\n\n```ernest\nEpx.create(width : Int) : Int\n```\n\nTwice.\n">>,
    {Status, Output} =
        varied("build/site/twice", [{"site/package.conf", Named}],
               [{"build/projects/ernest-httpd/_index.md",
                 <<"# Modules\n\n- [ErnestHttpd](ernest_httpd.md)\n">>},
                {"build/projects/ernest-httpd/ernest_httpd.md", Page}]),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"Epx.create is declared by ernest-epx and by "
                                                "ernest-httpd">>)).

%% docs/design/site.md *Links*: a link with no scheme on a project's page,
%% which the site cannot tell what it is relative to, is refused, naming
%% the page and the link.
project_link() ->
    Linked = fun(Bytes) ->
                     binary:replace(Bytes, <<"A pixmap of the size.">>,
                                    <<"A pixmap of the size, as [the guide](../docs/guide.md) "
                                      "says.">>)
             end,
    {Status, Output} =
        varied("build/site/project-link", [{"build/projects/ernest-epx/epx.md", Linked}]),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"/projects/ernest-epx/epx.html links to "
                                                "../docs/guide.md: a link on a project's page">>)).

%% docs/design/site.md *Links*: an HTML block on a project's page, at the
%% top or in a list, is refused, naming the page and the block's first
%% line, since the site writes an HTML block into its page as it is and a
%% project's release is no text of the repository's. A regression test: a
%% module's doc comment put a redirect and a form into its page.
project_html() ->
    [begin
         Held = fun(Bytes) ->
                        binary:replace(Bytes, <<"A pixmap of the size.">>,
                                       <<"A pixmap of the size.\n\n", Block/binary>>)
                end,
         {Status, Output} =
             varied("build/site/project-html", [{"build/projects/ernest-epx/epx.md", Held}]),
         ?assertEqual(1, Status),
         ?assertMatch({_, _}, binary:match(Output, <<"/projects/ernest-epx/epx.html holds an HTML "
                                                     "block, ", First/binary, ": a project's page "
                                                     "holds none">>))
     end || {Block, First}
                <- [{<<"<!-- note --><meta http-equiv=\"refresh\" content=\"0;url=https://"
                       "example.org/\">\n">>,
                     <<"<!-- note --><meta http-equiv=\"refresh\" content=\"0;url=https://"
                       "example.org/\">">>},
                    {<<"- An item.\n\n  <form action=\"//example.org/login\" method=\"post\">\n"
                       "  <input name=\"password\" type=\"password\">\n  </form>\n">>,
                     <<"<form action=\"//example.org/login\" method=\"post\">">>}]].

%% docs/design/site.md *Links*: a link leaves the site only where it
%% begins `https://`, `http://` or `mailto:`, and one with another scheme
%% is refused on every page, naming the page and the link. A regression
%% test: a scheme was read from `://` anywhere in the link, so that
%% `javascript:` reached a project's page as a link.
schemes() ->
    [begin
         {Status, Output} = varied("build/site/schemes", [{File, Linked}]),
         ?assertEqual(1, Status),
         ?assertMatch({_, _}, binary:match(Output, Said))
     end || {File, Linked, Said}
                <- [{"build/projects/ernest-epx/epx.md",
                     fun(Bytes) ->
                             binary:replace(Bytes, <<"A pixmap of the size.">>,
                                            <<"A pixmap, [the docs](javascript:alert(1)//://).">>)
                     end,
                     <<"/projects/ernest-epx/epx.html links to javascript:alert(1)//://: a link "
                       "with a scheme leaves the site only by https://, http:// or mailto:">>},
                    {"build/projects/ernest-epx/epx.md",
                     fun(Bytes) ->
                             binary:replace(Bytes, <<"A pixmap of the size.">>,
                                            <<"A pixmap, <javascript:alert(1)//://>.">>)
                     end,
                     <<"/projects/ernest-epx/epx.html links to javascript:alert(1)//://: a link">>},
                    {"guide/faq.md", appending("\nSee [the mirror](ftp://example.org/ernest/).\n"),
                     <<"guide/faq.md links to ftp://example.org/ernest/: a link with a scheme">>}]].

%% docs/design/site.md *The generation* and *The other pages*: an entry of
%% site/package.conf whose url is no release's archive on GitHub, or whose
%% repository site/projects.md does not link, is refused, naming the entry.
unlisted() ->
    Url = <<"https://github.com/joagre/ernest-epx/releases/download/v0.5.0/epx-0.5.0.tar.gz">>,
    [begin
         Named = fun(Bytes) -> binary:replace(Bytes, Url, Other) end,
         {Status, Output} = varied("build/site/unlisted", [{"site/package.conf", Named}]),
         ?assertEqual(1, Status),
         ?assertMatch({_, _}, binary:match(Output, Said))
     end || {Other, Said}
                <- [{<<"https://example.org/epx-0.5.0.tar.gz">>,
                     <<"site/package.conf: the entry for epx names "
                       "https://example.org/epx-0.5.0.tar.gz, and the site reads">>},
                    {<<"https://github.com/joagre/ernest-epx2/releases/download/v0.5.0/"
                       "epx-0.5.0.tar.gz">>,
                     <<"the entry for epx names the repository ernest-epx2, which "
                       "site/projects.md does not link">>}]].

%% docs/design/site.md *Links*: a citation of the log, the
%% log's *Title*, links to its entry in the log on GitHub at the tag, by the
%% file and the anchor the log's index gives it, and so does an entry the release notes
%% name by its title alone, as docs/reviews/release.md has them name it;
%% another emphasis of the notes is text.
logged() ->
    Log = "<a href=\"https://github.com/ernest-language/ernest/blob/" ++ ?TAG
        ++ "/docs/log/2026-11-03.md#",
    Entry = list_to_binary(Log ++ "the-fixtures-entry-2026-11-03\"><em>The Fixture's Entry</em>"
                           "</a>"),
    ?assertMatch({_, _}, binary:match(read(?OUT, "guide/1.html"), <<"log's ", Entry/binary>>)),
    Releases = read(?OUT, "releases/index.html"),
    ?assertMatch({_, _}, binary:match(Releases, <<"; ", Entry/binary, ", ">>)),
    ?assertMatch({_, _}, binary:match(Releases, list_to_binary(
                                                  Log ++ "--at-the-prompt-2026-11-03\"><em><code>"
                                                  "&lt;-</code> at the Prompt</em></a>"))),
    ?assertMatch({_, _}, binary:match(Releases, <<" <em>Faults</em>;">>)),
    ?assertMatch({_, _}, binary:match(Releases, <<"the log's ", Entry/binary>>)).

%% docs/design/site.md *Anchors*: a part of a section, `#### 11.2.1 The
%% shell`, is anchored by its section's number and its name and not by its
%% own number, with the link to itself a section's heading has; a citation
%% of the part by its name, `§11.2's **The shell**`, links to the part on
%% the page of the file that holds it, shell.md's from toolchain.md and
%% toolchain.md's from shell.md, and so does a bare `**The shell**` under
%% another part of §11.2, while the same bold text under another section
%% stays text. shell.md, which holds parts and no section, lists its parts
%% in its sidebar. A regression test: a part's heading had no anchor, and a
%% citation of it led to its section.
parts() ->
    Toolchain = read(?OUT, "report/toolchain.html"),
    Shell = read(?OUT, "report/shell.html"),
    [?assertMatch({_, _}, binary:match(Page, Shown))
     || {Page, Shown}
            <- [{Shell, <<"<h4 id=\"11.2-the-shell\">11.2.1 The shell<a class=\"anchor\" "
                          "href=\"#11.2-the-shell\" aria-label=\"Link to The shell\">#</a></h4>">>},
                {Toolchain, <<"<h4 id=\"11.2-ern-reload-and-ern-stop\">11.2.2 "
                              "<code>ern reload</code> and <code>ern stop</code>"
                              "<a class=\"anchor\"">>},
                {Shell, <<"(<a href=\"#11.2-the-shell\"><strong>The shell</strong></a>)">>},
                {Shell, <<"<li><a href=\"#11.2-the-attached-shell\">11.2.3 The attached shell</a>"
                          "</li>">>},
                {Shell, <<"from which "
                          "<a href=\"/report/toolchain.html#11.2-ern-reload-and-ern-stop\">"
                          "§11.2</a>'s <strong><code>ern reload</code> and <code>ern stop</code>"
                          "</strong> leads"/utf8>>},
                {Toolchain, <<"which <a href=\"/report/shell.html#11.2-the-shell\">§11.2</a>'s "
                              "<strong>The shell</strong> shows, a part on the shell's page. Here "
                              "<strong>The shell</strong> is bold text"/utf8>>}]].

%% docs/design/site.md *Anchors*: two parts of one section whose names
%% give one anchor are refused, naming the anchor, so that no two headings
%% of a page share one, here a part of toolchain.md and one of shell.md,
%% the file read second named.
collided() ->
    Twice = fun(Text) ->
                    binary:replace(Text, <<"#### 11.2.2 `ern reload` and `ern stop`">>,
                                   <<"#### 11.2.2 The Shell">>)
            end,
    {Status, Output} = varied("build/site/collided", [{"report/toolchain.md", Twice}]),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"report/shell.md: two parts of section 11.2 "
                                                "are anchored 11.2-the-shell">>)).

%% docs/design/site.md *Every page*: the site's own pages, the
%% homepage, the shell's and the 404 page, are each described by the first
%% sentence of their text, which the generator states for the two whose
%% text a template holds, home.html's heading and shell.html's opening.
described() ->
    ?assertEqual([], [Page || Page <- ["index.html", "shell/index.html", "404.html"],
                              not is_described(read(?OUT, Page))]).

is_described(Page) ->
    {match, [Description]} = re:run(Page, "<meta name=\"description\" content=\"([^\"]*)\">",
                                     [{capture, all_but_first, binary}]),
    [_, Main] = binary:split(Page, <<"<main">>),
    Text = re:replace(Main, "<[^>]*>", "", [global, {return, binary}]),
    binary:match(Text, string:trim(Description, trailing, ".")) =/= nomatch.

%% docs/design/site.md *The root*: /robots.txt lets every crawler read
%% every path and names the sitemap at ernest-lang.org.
robots() ->
    ?assertEqual(<<"User-agent: *\nAllow: /\n\nSitemap: https://ernest-lang.org/sitemap.xml\n">>,
                 read(?OUT, "robots.txt")).

%% docs/design/site.md *The root* and *The templates*: /sitemap.xml names
%% every page the generator wrote but the 404 page, each once, by
%% https://ernest-lang.org and its address as a link names it, a directory
%% by its own form, in the order of the addresses, and nothing else, each
%% element on a line of its own.
sitemap() ->
    Pages = [File || File <- files(?OUT), filename:extension(File) =:= ".html",
                     File =/= "404.html"],
    ?assertEqual(length(files(?EXPECTED)) - 1, length(Pages)),
    Located = lists:sort(["https://ernest-lang.org" ++ address(File) || File <- Pages]),
    Expected = iolist_to_binary(["<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n",
                                 "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n",
                                 [["    <url>\n        <loc>", Loc, "</loc>\n    </url>\n"]
                                  || Loc <- Located],
                                 "</urlset>\n"]),
    ?assertEqual(Expected, read(?OUT, "sitemap.xml")).

%% A page's address as a link names it, `/guide/` for guide/index.html and
%% `/` for the homepage.
address("index.html") ->
    "/";
address(File) ->
    case lists:suffix("/index.html", File) of
        true -> "/" ++ lists:sublist(File, length(File) - length("index.html"));
        false -> "/" ++ File
    end.

%% docs/design/site.md *The root*: a `<loc>` is the page's address with
%% each segment percent-encoded by `Uri.percentEncode`, here a library's
%% page and its contents page under a name beyond ASCII, while the pages'
%% links name the address as it stands, which the build's check finds.
encoded() ->
    Library = <<"build/libs/ångström/ångström.md"/utf8>>,
    Page = <<"# Ernest module Angstrom\n\nThe fixture's library of a name beyond ASCII.\n">>,
    Listed = <<"- [Angstrom](../../libs/ångström/ångström.md), `libs/ångström`\n"/utf8>>,
    {Status, Output} =
        varied("build/site/encoded", [{"build/man/libs/README.md", appending(Listed)}],
               [{Library, Page}]),
    ?assertEqual({0, <<>>}, {Status, Output}),
    Sitemap = read("build/site/encoded-out", "sitemap.xml"),
    [?assertMatch({_, _}, binary:match(Sitemap, Loc))
     || Loc <- [<<"<loc>https://ernest-lang.org/man/libs/%C3%A5ngstr%C3%B6m/</loc>">>,
                <<"<loc>https://ernest-lang.org/man/libs/%C3%A5ngstr%C3%B6m/"
                  "%C3%A5ngstr%C3%B6m.html</loc>">>]],
    ?assertMatch({_, _}, binary:match(read("build/site/encoded-out", "man/libs/index.html"),
                                      <<"href=\"/man/libs/ångström/ångström.html\""/utf8>>)).

%% The generator writes the site into a directory of its own, so that no
%% page whose source is gone stays, and refuses one that is there already.
refused() ->
    {Status, Output} = ern_integration_tests:sh(generate(?OUT)),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"build/site/out is there already">>)).

%% docs/design/site.md *Links*: a citation of the log that
%% names no entry of the log's index, or a title two entries hold, is
%% refused, since its link would lead to neither.
unlogged() ->
    [begin
         Cited = appending(["\nThe reasons are the log's *", Title, "*.\n"]),
         {Status, Output} = varied("build/site/unlogged", [{"guide/faq.md", Cited}]),
         ?assertEqual(1, Status),
         ?assertMatch({_, _}, binary:match(Output, list_to_binary(
                                                     "guide/faq.md cites the log's *" ++ Title
                                                     ++ "*, " ++ Why)))
     end || {Title, Why} <- [{"No Such Entry", "which no entry is titled"},
                             {"Two of a Title", "a title several entries hold"}]].

%% docs/design/site.md *Links*: a link written for GitHub that begins
%% with `/`, a site's address and no path of the repository's, is refused,
%% naming the link, and not led to a file of the repository that is not
%% there. A regression test, written after the generator; it does not
%% cover a raw HTML block's link, which the build's check reads
%% (dangling/0).
absolute() ->
    {Status, Output} =
        varied("build/site/absolute", [{"guide/faq.md", appending("\nSee [Why](/why/).\n")}]),
    ?assertEqual(1, Status),
    ?assertMatch({_, _}, binary:match(Output, <<"guide/faq.md links to /why/, an absolute path; a"
                                                " link written for GitHub is relative">>)).

%% docs/design/site.md *Every page*, *Links* and *The live shell*, over
%% the fixture's tree with four things added: a page whose first paragraph
%% opens with a label, a bold text ending in `.`, is described by the
%% sentence after the label; a link to a directory the site does not show,
%% written in its own form, leads to the directory on GitHub; the GitHub
%% anchor two numbered headings of one text share leads to the first's
%% number, and the second's, numbered `-1`, to its own; a heading of the
%% questions holding a letter beyond ASCII, a combining mark, a number
%% that is no digit and punctuation is anchored as GitHub anchors it, the
%% letter, the mark and the number kept and the punctuation dropped
%% (docs/design/site.md *Anchors*); and a block of one function whose body
%% holds a blank line is offered to the shell, since the shell takes the
%% paste whole (report §11.2).
%%
%% A regression test, written after the generator. It does not cover a
%% module's page opening with a label, nor a link to a directory written
%% without its `/`, which leads to GitHub's address of a file, and GitHub
%% from there to the directory.
additions() ->
    Label = "# Frequently asked questions\n\n**A label.** The sentence after the label. Another.\n",
    Block = "\n```ernest\nfn pair(value : Int) : #(Int, Int) = {\n    let doubled = value * 2;\n\n"
        "    #(value, doubled)\n}\n```\n",
    Links = unicode:characters_to_binary(
              "\nThe [examples](../examples/) stay on GitHub, [one](deployment.md#111-again) and"
              " [the other](deployment.md#111-again-1) each have a heading, and so does"
              " [the unit](#ångströms-½--cafe\x{301}).\n\n"
              "### Ångström\x{2019}s ½ \x{2014} cafe\x{301}\n\n"
              "A heading with a letter beyond ASCII, a mark, a number and punctuation.\n"),
    Headings = "\n### 11.1 Again\n\nOnce.\n\n## 111. Again\n\nTwice.\n",
    Titled = fun(Text) -> binary:replace(Text, <<"# Frequently asked questions\n">>,
                                         list_to_binary(Label)) end,
    {Status, Output} =
        varied("build/site/varied",
               [{"guide/faq.md", fun(Text) -> (appending([Block, Links]))(Titled(Text)) end},
                {"guide/deployment.md", appending(Headings)}]),
    ?assertEqual({0, <<>>}, {Status, Output}),
    Faq = read("build/site/varied-out", "faq/index.html"),
    [?assertMatch({_, _}, binary:match(Faq, Shown))
     || Shown <- [<<"<meta name=\"description\" content=\"The sentence after the label.\">">>,
                  list_to_binary("<a href=\"https://github.com/ernest-language/ernest/tree/" ++ ?TAG
                                 ++ "/examples\">examples</a>"),
                  <<"<a href=\"/deployment/#11.1\">one</a>">>,
                  <<"<a href=\"/deployment/#111\">the other</a>">>,
                  <<"<a href=\"#ångströms-½--cafe\x{301}\">the unit</a>"/utf8>>,
                  <<"id=\"ångströms-½--cafe\x{301}\""/utf8>>,
                  <<"data-shell=\"paste\"><code><span class=\"tok-keyword\">fn</span> pair(">>]].

%% docs/design/site.md *Anchors*: a link's fragment is its anchor
%% percent-encoded, so that an operator's, `List.%`, is `#List.%25` in its
%% heading's link to itself, in its page's sidebar and in a link to it from
%% another page, while its heading's `id` stays the name, which the build's
%% check reads each fragment back to. A regression test, written after the
%% generator.
operator() ->
    Declared = fun(Bytes) ->
                       binary:replace(Bytes, <<"\n---\n">>,
                                      <<"\n## List.%\n\n```ernest\nlist % count : List(a)\n```\n\n"
                                        "The fixture's operator.\n\n---\n">>)
               end,
    {Status, Output} =
        varied("build/site/operator",
               [{"build/stdlib/list.md", Declared},
                {"guide/faq.md", appending("\nAn operator, `List.%`, links to it.\n")}]),
    ?assertEqual({0, <<>>}, {Status, Output}),
    Page = read("build/site/operator-out", "man/stdlib/list.html"),
    [?assertMatch({_, _}, binary:match(Page, Shown))
     || Shown <- [<<"<h2 id=\"List.%\" class=\"declaration\">">>,
                  <<"<a class=\"anchor\" href=\"#List.%25\" aria-label=\"Link to List.%\">">>,
                  <<"<li><a href=\"#List.%25\"><code>%</code></a></li>">>]],
    ?assertMatch({_, _}, binary:match(read("build/site/operator-out", "faq/index.html"),
                                      <<"<a href=\"/man/stdlib/list.html#List.%25\">"
                                        "<code>List.%</code></a>">>)).

%% docs/design/site.md *Links*: the
%% build's check of every internal link and anchor of the site it wrote,
%% made or written by hand, refuses a site with one that leads nowhere,
%% naming each with its page: here a raw block's link to a page that is not
%% there, to an anchor another page does not hold and to one its own page
%% does not, one whose fragment is no percent-encoding (*Anchors*), and
%% every page's link to an icon whose file is gone, which the
%% icons' file then holds no symbol of.
dangling() ->
    Source = "build/site/dangling",
    _ = file:del_dir_r(Source),
    _ = file:del_dir_r("build/site/dangling-out"),
    [copied(filename:join(?SOURCE, File), filename:join(Source, File))
     || File <- files(?SOURCE), File =/= "site/root/assets/img/icons/arrow-right.svg"],
    appended(Source ++ "/guide/faq.md",
             ["\n<p>\n<a href=\"/nowhere/\">a page</a>, <a href=\"/guide/1.html#nowhere\">",
              "another's anchor</a>, <a href=\"#nowhere\">its own</a> and <a href=\"#100%\">",
              "a fragment no browser decodes</a>\n</p>\n"]),
    {Status, Output} =
        ern_integration_tests:sh(generate(Source, "build/site/dangling-out")),
    ?assertEqual(1, Status),
    [?assertMatch({_, _}, binary:match(Output, Line))
     || Line <- [<<"build/site/dangling-out holds links that lead nowhere:\n">>,
                 <<"\n  /faq/ links to /nowhere/, which is no file of the site\n">>,
                 <<"\n  /faq/ links to /guide/1.html#nowhere, an anchor /guide/1.html does not",
                   " hold\n">>,
                 <<"\n  /faq/ links to #nowhere, an anchor /faq/ does not hold\n">>,
                 <<"\n  /faq/ links to #100%, whose fragment is no percent-encoding\n">>,
                 <<"\n  /guide/0.html links to /assets/img/icons.">>]],
    Icons = "icons\\.[0-9a-f]{8}\\.svg",
    ?assertMatch({match, [_]},
                 re:run(Output, "/guide/0.html links to /assets/img/" ++ Icons ++ "#arrow-right, an"
                                " anchor /assets/img/" ++ Icons ++ " does not hold\n",
                        [global])).

%% docs/design/site.md *The generation*:
%% the generator run as `make site` runs it, over an export of the
%% repository by git archive, here HEAD's, its documents and its log, with
%% the site's own tracked files as they stand, the generator's here, and
%% the library's pages as the checkout's `make doc` wrote them, which an
%% export holds none of; every page written and every link of the site
%% resolved. It does not cover `make site`'s build of the toolchain in the
%% export, nor its `make doc`, nor a document of the working tree that HEAD
%% does not hold yet, nor the projects' pages, which `make site` writes from
%% archives it downloads: the manifest names no release (unreleased/1).
head() ->
    Source = "build/site/head",
    _ = file:del_dir_r("build/site/head-out"),
    _ = file:del_dir_r(Source),
    ok = filelib:ensure_dir(Source ++ "/"),
    ern_integration_tests:succeed("sh -c 'git -C .. archive HEAD | tar -x -C " ++ Source ++ "'"),
    ok = file:del_dir_r(Source ++ "/site"),
    Tracked = string:lexemes(ern_integration_tests:succeed("git -C .. ls-files site"), "\n"),
    [copied(filename:join("..", File), filename:join(Source, File))
     || File <- Tracked ++ built_pages()],
    unreleased(Source),
    ern_integration_tests:succeed(generate(Source, "build/site/head-out", head_commit())),
    ?assert(length([File || File <- files("build/site/head-out"),
                            filename:extension(File) =:= ".html"]) > 80).

%% The site's manifest under Source written again to name no release, since
%% the projects' pages a release gives are written by `make site` alone,
%% from the archives it downloads (docs/design/site.md *The generation*).
unreleased(Source) ->
    ok = file:write_file(filename:join(Source, "site/package.conf"),
                         <<"{\"ernest\": \"0.14.0\", \"packages\": []}\n">>).

%% The library's pages as the checkout's `make doc` wrote them, by their
%% paths in the repository, which an export holds none of.
built_pages() ->
    Pages = [File || Pattern <- ["build/stdlib/*.md", "build/libs/*/*.md",
                                 "build/man/README.md", "build/man/libs/README.md"],
                     File <- filelib:wildcard(Pattern, "..")],
    ?assert(length(Pages) > 25),
    Pages.

%% The commit HEAD names, which a site of the repository's own documents
%% reads its pages' dates at.
head_commit() ->
    binary_to_list(string:trim(ern_integration_tests:succeed("git rev-parse HEAD"))).

%% docs/development.md *Building*: `make site` refuses to run without the tag
%% it builds from, saying how it is called, and refuses a tag that holds no
%% site/, every tag before the generator's, since the site's generator and
%% its templates come from the tag. The refusals are run; the export and
%% the build they guard are not.
site_refusals_test() ->
    Make = "env -u MAKEFLAGS -u MFLAGS -u MAKELEVEL make -s -C .. site",
    {Usage, Said} = ern_integration_tests:sh(Make),
    ?assertEqual(2, Usage),
    ?assertMatch({_, _}, binary:match(Said, <<"make site TAG=v0.x.y: TAG names the release">>)),
    {Before, Refused} = ern_integration_tests:sh(Make ++ " TAG=v0.9.0"),
    ?assertEqual(2, Before),
    ?assertMatch({_, _}, binary:match(Refused, <<"v0.9.0 holds no site/">>)).

%% docs/design/site.md *The other pages*: each line of
%% site/projects.md is a project's name linked to its repository, whose
%% name it is, `: ` and its purpose in one sentence, and the project's icon
%% stands under site/root/assets/img/projects/ by its name, a PNG of 128 by
%% 128. It holds the lines' form, and not that a purpose says what its
%% project's README does, which a reader judges.
projects_test() ->
    Lines = [Line || Line <- binary:split(read("../site", "projects.md"), <<"\n">>, [global]),
                     binary:match(Line, <<"- ">>) =:= {0, 2}],
    ?assert(length(Lines) >= 2),
    ?assertEqual([], [Line || Line <- Lines, not is_project(Line)]).

is_project(Line) ->
    Form = "^- \\[([^]]+)\\]\\((https://github\\.com/[^/)]+/([^/)]+))\\): ([A-Z].*)$",
    case re:run(Line, Form, [unicode, {capture, all_but_first, binary}]) of
        {match, [Name, _, Name, Purpose]} -> is_sentence(Purpose) andalso is_icon(Name);
        _ -> false
    end.

is_sentence(Text) ->
    binary:last(Text) =:= $. andalso re:run(Text, "[.?!] ", [unicode]) =:= nomatch.

is_icon(Name) ->
    case file:read_file("../site/root/assets/img/projects/" ++ binary_to_list(Name) ++ ".png") of
        {ok, <<16#89, "PNG\r\n", 16#1a, "\n", _:4/binary, "IHDR", 128:32, 128:32, _/binary>>} ->
            true;
        _ ->
            false
    end.

%% docs/design/site.md *The generation*: site/package.conf names each
%% project's release by its archive, a release's asset on GitHub under a
%% repository site/projects.md links, its file the entry's name and version,
%% `<name>-<version>.tar.gz`, and its digest 64 lowercase hexadecimal
%% digits; no project has two entries.
manifest_test() ->
    #{<<"packages">> := Entries} = json:decode(read("../site", "package.conf")),
    Listed = read("../site", "projects.md"),
    Linked = [Repository
              || [Repository] <- matches(Listed, "\\]\\(https://github\\.com/joagre/([^/)]+)\\)")],
    Form = "^https://github\\.com/joagre/([^/]+)/releases/download/([^/]+)/([^/]+)$",
    Read = [{Name, Version, re:run(Url, Form, [{capture, all_but_first, binary}]), Sha256}
            || #{<<"name">> := Name, <<"version">> := Version, <<"url">> := Url,
                 <<"sha256">> := Sha256} <- Entries],
    ?assertEqual(length(Entries), length(Read)),
    ?assert(length(Read) >= 1),
    Projects = [Project || {_, _, {match, [Project, _, _]}, _} <- Read],
    ?assertEqual([], [Name || {Name, Version, Found, Sha256} <- Read,
                              not is_release(Name, Version, Found, Linked)
                                  orelse re:run(Sha256, "^[0-9a-f]{64}$") =:= nomatch]),
    ?assertEqual(lists:usort(Projects), lists:sort(Projects)).

%% Whether an entry's url, as read, is a release's asset under a repository
%% the projects' list links, its file the entry's archive.
is_release(Name, Version, {match, [Project, _, File]}, Linked) ->
    lists:member(Project, Linked)
        andalso File =:= <<Name/binary, "-", Version/binary, ".tar.gz">>;
is_release(_, _, nomatch, _) ->
    false.

%% docs/design/site.md *The deployment*: what two files of this repository
%% must agree on, which no step of a deploy would catch before a visitor
%% did. The configuration's canonical host, its shell's origin and the
%% wss:// host of its policy are the origin the generator writes into the
%% sitemap; its shell's client is the path the site's script imports the
%% client from; the unit's TimeoutStopSec is above the configuration's
%% write and file deadlines, its shell's hangup and the 85 seconds a
%% silent peer holds the node's end (docs/design/site.md) together; and
%% the OTP release the Containerfile's image is tagged with is the one the
%% steps' step 3 fetches and builds. Each disagreement names its two files
%% and their two values.
deployment_test() ->
    Config = json:decode(read(?DEPLOY, "config.json")),
    #{<<"canonical-host">> := Host, <<"headers">> := Headers, <<"shell">> := Shell,
      <<"timeouts">> := #{<<"write">> := Write, <<"file">> := File}} = Config,
    #{<<"origins">> := Origins, <<"client">> := Client, <<"hangup">> := Hangup} = Shell,
    Origin = site_origin(),
    #{host := OriginHost} = uri_string:parse(Origin),
    Policy = maps:get(<<"Content-Security-Policy">>, Headers),
    Sockets = [Socket || [Socket] <- matches(Policy, "wss://([^ ;]+)")],
    [ClientPath] = [Path || [Path] <- matches(read("../site/root/assets/js", "site.js"),
                                              "\\nconst clientPath = \"([^\"]*)\";")],
    Stop = stop_seconds(),
    Deadlines = Write + File + Hangup + 85000,
    Image = image_release(),
    Built = built_releases(),
    Run = "tools/site/run.ern's siteOrigin",
    Disagreements =
        [said("site/deploy/config.json's canonical-host", Host, Run, Origin)
         || <<"https://", Host/binary>> =/= Origin]
        ++ [said("site/deploy/config.json's shell.origins", Origins, Run, Origin)
            || Origins =/= [Origin]]
        ++ [said("site/deploy/config.json's Content-Security-Policy's wss:// hosts", Sockets,
                 Run, Origin)
            || Sockets =/= [OriginHost]]
        ++ [said("site/deploy/config.json's shell.client", Client,
                 "site/root/assets/js/site.js's clientPath", ClientPath)
            || Client =/= ClientPath]
        ++ [lists:flatten(io_lib:format("site/deploy/ernest-httpd.service's TimeoutStopSec is"
                                        " ~b s, and site/deploy/config.json's timeouts.write,"
                                        " timeouts.file and shell.hangup and a silent peer's 85 s"
                                        " together are ~b ms, which it must be above",
                                        [Stop, Deadlines]))
            || Stop * 1000 =< Deadlines]
        ++ [said("site/deploy/Containerfile's FROM, as an OTP release", Image,
                 "site/deploy/README.md's step 3's OTP releases", Built)
            || Built =/= [Image]],
    ?assertEqual([], Disagreements).

%% The origin the generator writes into the sitemap, as tools/site/run.ern
%% states it.
site_origin() ->
    [[Origin]] = matches(read("../tools/site", "run.ern"),
                         "\\nexport let siteOrigin : String = \"([^\"]*)\""),
    Origin.

%% The seconds of the unit's TimeoutStopSec.
stop_seconds() ->
    [[Seconds]] = matches(read(?DEPLOY, "ernest-httpd.service"), "\\nTimeoutStopSec=([0-9]+)\\n"),
    binary_to_integer(Seconds).

%% The OTP release the Containerfile's FROM names: the Erlang image's tag
%% before `-slim`, its trailing zero parts dropped down to its major and
%% minor, as OTP's own version drops them, so that the image's 29.1.2.0 is
%% OTP's 29.1.2.
image_release() ->
    [[Tag]] = matches(read(?DEPLOY, "Containerfile"),
                      "\\nFROM docker\\.io/library/erlang:([0-9.]+)-slim\\n"),
    Parts = lists:reverse(without_zeros(lists:reverse(binary:split(Tag, <<".">>, [global])))),
    iolist_to_binary(lists:join(".", Parts)).

%% A version's parts, last first, without the zeros that end it, two parts
%% kept.
without_zeros([<<"0">> | Rest]) when length(Rest) >= 2 -> without_zeros(Rest);
without_zeros(Parts) -> Parts.

%% The OTP releases step 3 of the steps names, each once: the release whose
%% source it fetches, and the source it unpacks and enters.
built_releases() ->
    [_, Rest] = binary:split(read(?DEPLOY, "README.md"), <<"\n## 3. ">>),
    [Step, _] = binary:split(Rest, <<"\n## 4. ">>),
    lists:usort([Release || [Release] <- matches(Step, "(?:OTP-|otp_src_)([0-9]+(?:\\.[0-9]+)*)")]).

%% A disagreement between two files, each value as Erlang writes it.
said(One, OneValue, Other, OtherValue) ->
    lists:flatten(io_lib:format("~ts is ~tp, and ~ts is ~tp",
                                [One, OneValue, Other, OtherValue])).

appended(File, Text) ->
    {ok, Device} = file:open(File, [append]),
    ok = file:write(Device, Text),
    ok = file:close(Device).

%% The fixture's tree copied to Source, each file of Changes changed by
%% its function of the file's bytes and each of Added written with its
%% bytes, and the generator run over it into Source ++ "-out": its status
%% and its output.
varied(Source, Changes) ->
    varied(Source, Changes, []).

varied(Source, Changes, Added) ->
    _ = file:del_dir_r(Source),
    _ = file:del_dir_r(Source ++ "-out"),
    [copied(filename:join(?SOURCE, File), filename:join(Source, File)) || File <- files(?SOURCE)],
    [ok = file:write_file(filename:join(Source, File), Change(read(Source, File)))
     || {File, Change} <- Changes],
    [ok = filelib:ensure_dir(filename:join(Source, File)) || {File, _} <- Added],
    [ok = file:write_file(filename:join(Source, File), Bytes) || {File, Bytes} <- Added],
    ern_integration_tests:sh(generate(Source, Source ++ "-out")).

%% A change that appends Text to a file's bytes.
appending(Text) ->
    fun(Bytes) -> iolist_to_binary([Bytes, Text]) end.

%% docs/design/site.md *The templates*, site/templates/README.md:
%% every template and fragment holds the tokens its row of the README lists,
%% and every file has a row.
templates_test() ->
    Rows = readme_rows(),
    Files = [File || File <- files("../site/templates"), filename:extension(File) =:= ".html"],
    ?assert(length(Files) > 20),
    ?assertEqual(Files, lists:sort([File || {File, _} <- Rows])),
    ?assertEqual([], [{File, Listed, Held} || {File, Listed} <- Rows,
                                              Held <- [tokens(read("../site/templates", File))],
                                              Held =/= Listed]).

%% docs/design/site.md *The other pages*, site/templates/README.md: every
%% span a template holds for a limit names one the script writes, a key of
%% its limitsSaid, since a span the script does not know keeps its word.
limits_test() ->
    Script = read("../site/root/assets/js", "site.js"),
    [[Said]] = matches(Script, "(?s)\\nconst limitsSaid = \\{\\n(.*?)\\n\\};"),
    Keys = [Key || [Key] <- matches(Said, "(?m)^    \"([^\"]+)\": ")],
    Named = lists:usort([Name || File <- files("../site/templates"),
                                 [Name] <- matches(read("../site/templates", File),
                                                   "data-limit=\"([^\"]*)\"")]),
    ?assertEqual(5, length(Keys)),
    ?assertNotEqual([], Named),
    ?assertEqual([], Named -- Keys).

%% The site generated from the fixture's tree, the tree made afresh: the
%% fixture's documents at their paths, the site's tracked files as the
%% working tree holds them, and the logos; the blocks a bare shell cannot
%% run are the fixture's own list, which names the fixture's pages, rather
%% than the site's, and the projects' list is the fixture's own too.
generated() ->
    _ = file:del_dir_r("build/site"),
    fixture_site("build/site").

%% The fixture's site written under Base, its tree made afresh at
%% Base/source and the pages at Base/out, which the browser's test serves
%% too (ern_browser_tests): the pages' directory.
-spec fixture_site(file:filename()) -> file:filename().
fixture_site(Base) ->
    Source = filename:join(Base, "source"),
    Out = filename:join(Base, "out"),
    [copied(filename:join(?TREE, File), filename:join(Source, File)) || File <- files(?TREE)],
    Tracked = string:lexemes(ern_integration_tests:succeed("git -C .. ls-files site"), "\n"),
    Own = [<<"site/unrunnable.md">>, <<"site/projects.md">>, <<"site/package.conf">>],
    [copied(filename:join("..", File), filename:join(Source, File))
     || File <- Tracked, not lists:member(File, Own)],
    [copied("../assets/" ++ Logo, Source ++ "/assets/" ++ Logo) || Logo <- ?LOGOS],
    ern_integration_tests:succeed(generate(Source, Out)),
    Out.

%% The repository's own site written under Base, from its tracked files as
%% the working tree holds them and the library's pages as the checkout's
%% `make doc` wrote them, its pages' dates read at HEAD, so that the browser's
%% test measures the pages as they ship (ern_browser_tests): the pages'
%% directory. A tracked file the working tree has deleted is left out, and
%% the manifest names no release (unreleased/1).
-spec repository_site(file:filename()) -> file:filename().
repository_site(Base) ->
    Source = filename:join(Base, "source"),
    Out = filename:join(Base, "out"),
    Tracked = string:lexemes(ern_integration_tests:succeed("git -C .. ls-files"), "\n"),
    [copied(filename:join("..", File), filename:join(Source, File))
     || File <- Tracked ++ built_pages(), filelib:is_regular(filename:join("..", File))],
    unreleased(Source),
    ern_integration_tests:succeed(generate(Source, Out, head_commit())),
    Out.

copied(From, To) ->
    ok = filelib:ensure_dir(To),
    {ok, _} = file:copy(From, To).

generate(Out) ->
    generate(?SOURCE, Out).

generate(Source, Out) ->
    generate(Source, Out, ?TAG).

generate(Source, Out, Tag) ->
    "../bin/ern run ../build/tools/site.erc " ++ Source ++ " " ++ Out ++ " " ++ ?VERSION ++ " "
        ++ Tag.

%% make site-expected: the expected pages written again from the fixture,
%% after a change to the look or the generation that is meant.
-spec write_expected() -> ok.
write_expected() ->
    _ = generated(),
    _ = file:del_dir_r(?EXPECTED),
    lists:foreach(fun(File) ->
                      Path = filename:join(?EXPECTED, File),
                      ok = filelib:ensure_dir(Path),
                      ok = file:write_file(Path, read(?OUT, File))
                  end, [File || File <- files(?OUT), filename:extension(File) =:= ".html"]).

%% A digested file's name, as the generator writes it, from its content.
digested(Content, File) ->
    Digest = string:lowercase(binary:encode_hex(crypto:hash(sha, Content))),
    filename:rootname(File) ++ "." ++ binary_to_list(binary:part(Digest, 0, 8))
        ++ filename:extension(File).

%% The icons' file the generator wrote, named by its own content's digest.
gathered() ->
    [Icons] = [File || File <- files(?OUT), lists:prefix("assets/img/icons.", File)],
    ?assertEqual(digested(read(?OUT, Icons), "assets/img/icons.svg"), Icons),
    Icons.

%% A page with each digest in an asset's name masked, so that a change to
%% the stylesheet or the script alone changes no expected page.
undigested(Page) ->
    re:replace(Page, "\\.[0-9a-f]{8}\\.(css|js|svg)", ".DIGEST.\\1", [global, {return, binary}]).

matches(Text, Pattern) ->
    case re:run(Text, Pattern, [global, {capture, all_but_first, binary}]) of
        {match, Found} -> Found;
        nomatch -> []
    end.

%% Each file under a directory, by its path there, in order.
files(Directory) ->
    lists:sort([File || File <- filelib:wildcard("**", Directory),
                        filelib:is_regular(filename:join(Directory, File))]).

read(Directory, File) ->
    {ok, Bytes} = file:read_file(filename:join(Directory, File)),
    Bytes.

%% The README's rows, each file it names, under fragments/ for the
%% fragments' table, with the tokens its last column lists.
readme_rows() ->
    Lines = binary:split(read("../site/templates", "README.md"), <<"\n">>, [global]),
    {Rows, _} = lists:mapfoldl(
                  fun(<<"## The fragments", _/binary>> = Line, _) -> {[], {Line, "fragments/"}};
                     (<<"| `", _/binary>> = Line, {_, Prefix} = State) ->
                          Cells = binary:split(Line, <<" | ">>, [global]),
                          Named = [Prefix ++ Name || Name <- quoted(hd(Cells))],
                          Tokens = lists:usort(quoted(lists:last(Cells))),
                          {[{File, Tokens} || File <- Named], State};
                     (_, State) -> {[], State}
                  end, {none, ""}, Lines),
    lists:append(Rows).

quoted(Cell) ->
    case re:run(Cell, "`([^`]+)`", [global, {capture, all_but_first, list}]) of
        {match, Found} -> [Text || [Text] <- Found];
        nomatch -> []
    end.

tokens(Template) ->
    case re:run(Template, "\\{\\{([a-z_]+)\\}\\}", [global, {capture, all_but_first, list}]) of
        {match, Found} -> lists:usort([Token || [Token] <- Found]);
        nomatch -> []
    end.
