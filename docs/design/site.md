# The site

Status: the site's design note, which changes when the site does. It is not a proposal, and not authoritative.

The website, ernest-lang.org, is a compact language manual with a working terminal. Its homepage answers what Ernest is, why one would use it, and where to start. Every page is generated from this repository at a release's tag by `tools/site.ern`, its modules under `tools/site/` and the tools' one Erlang helper, `tools/ern_lexemes.erl`, from the templates and the assets under `site/`. [`architecture.md`](../architecture.md)'s *The site's generator* says what each module does. [`site/templates/README.md`](../../site/templates/README.md) owns what each template binds, and [`site/packages.md`](../../site/packages.md) the packages' list.

The server is ernest-httpd, a program in a repository of its own. What the server does, the session behind the shell among it, is its own design's, https://github.com/joagre/ernest-httpd/blob/main/docs/design.md, cited below as the server's design. How ernest-lang.org runs it, the machine, the configuration and the container a visitor's shell runs in, is *The deployment*'s, below.

MVP 4.2, [`history.md`](../history.md)'s row, built the site, and each section below names the log entries that argue it. `make test-site` holds the generator and what the deployment's files agree on, `make test-site-shell` the blocks the pages offer the shell, and `make test-browser` the site's script in a browser. A test's comment names the section it holds.

## The root

The site's files as served.

    /                               the homepage
    /404.html                       any unmatched path, served with HTTP 404
    /robots.txt                     for crawlers
    /sitemap.xml                    the pages, for crawlers
    /why/                           guide/why.md
    /faq/                           guide/faq.md
    /tour/                          contents
    /tour/<n>.html                  chapter n, with previous and next
    /guide/                         contents
    /guide/<n>.html                 chapter n
    /deployment/                    guide/deployment.md
    /examples/                      examples/README.md
    /examples/<path>.html           a program, examples/<path>.ern
    /report/                        contents of the report's files
    /report/language.html           §0 to §9, Appendices A, B and F
    /report/runtime.html            §10, §12, Appendices C and H
    /report/toolchain.html          §11 but the shell's parts of §11.2, Appendix I
    /report/shell.html              the shell's parts of §11.2
    /report/library.html            Appendices D, E and G
    /man/                           contents
    /man/stdlib/                    contents
    /man/stdlib/<module>.html
    /man/libs/                      contents
    /man/libs/<name>/               contents, a line per module
    /man/libs/<name>/<module>.html
    /shell/                         the full-page shell
    /shell/client.js                the server's client of the shell, served by the server and no file of the site's
    /install/
    /releases/                      CHANGES.md
    /packages/                      site/packages.md
    /packages/<project>/            contents, a line per module
    /packages/<project>/<path>.html
    /projects/                      one line, which leads to /packages/
    /assets/css/                    site.<digest>.css, xterm's stylesheet
    /assets/js/                     xterm.js, its fit addon, site.<digest>.js
    /assets/img/icons/              the Lucide icons and their LICENSE
    /assets/img/icons.<digest>.svg  the same icons, one symbol each
    /assets/img/packages/           each package's icon, <project>.png
    /assets/<logo>                  the logos the site shows, at their paths in assets/

- The site is ernest-lang.org. Every path on ernest-lang.se redirects to the same path there, which is the server's configuration (*The deployment*). The sitemap names ernest-lang.org alone.
- `/robots.txt` lets every crawler read every path and names the sitemap: `User-agent: *`, `Allow: /`, a blank line, and `Sitemap: https://ernest-lang.org/sitemap.xml`.
- `/sitemap.xml` is the XML declaration and a `urlset` of the sitemaps protocol, with a `<url>` for each page, every `.html` file but `/404.html` and `/projects/`, holding its `<loc>` alone. A `<loc>` is `https://ernest-lang.org` and the page's address as a link names it, each segment percent-encoded by `Uri.percentEncode`. The entries stand in the order of the addresses. The file is written to be read, as a page's HTML is (*The templates*).
- A report page is one of the report's files, whole, each that `report/README.md`'s table names. A citation's first number or letter names its page, the page of the file that holds that chapter.
- A chapter is addressed by its number, as a citation names it.
- Every contents page is generated. A book's is made from its headings. The report's takes its opening from `report/README.md` and its files from that README's table. The library's is made from the indexes of the build's pages, which `make doc` writes: `build/man/README.md`, `build/stdlib/_index.md` and `build/man/libs/README.md`. A package's is generated from the `_index.md` that `ern doc` writes of its release. There is no symlink, and no page at two addresses.
- The `/man/` pages are rendered from the build's pages, the Markdown `make doc` writes under `build/stdlib/` and `build/libs/`. The site calls them Library. A module's page shows its `since` line as its metadata under its heading, as a report file shows its version line.
- `/man/` lists the standard library's modules and the libraries in two groups, a module a line, its name and the purpose its own page opens with, and ends with the toolchain's §11. `/man/stdlib/` and `/man/libs/` hold the same lists' halves, so a page's address trimmed to its directory finds a page.
- `/man/` holds only what Ernest's archive installs. A package whose release `site/package.conf` names has its pages under `/packages/<project>/`. A *project* is a package's repository on GitHub, by its name, `ernest-epx` for the package `epx`. The pages are rendered from the Markdown `ern doc` writes of the release, which `make site` puts under `build/projects/<project>/` (*The generation*).
- A package's contents page is headed by its project's name. A line under the heading names the release the pages are written from, "For ernest-epx 0.5.0.", linked to the release on GitHub. Its modules follow a line each, as `/man/libs/<name>/` lists a library's.
- A list of modules, the library's or a package's, holds a module a line, its name and beside it its purpose. The column of names is as wide as the longest name, from 9rem to 17.5rem. Under 56.25em the purpose stands below the name.
- A module's name breaks after a dot where its line is too short for it, in a list of modules, in its page's title and in its declarations' headings. On a phone such a title is set smaller, at 1.4rem, so that a segment of 24 characters stands whole on a screen of 360 pixels. A segment wider than its line is cut where the line ends.
- A package's module's page stands at the build's path, `/packages/ernest-epx/epx/gc.html` for `build/projects/ernest-epx/epx/gc.md`. It is written as a `/man/` module's page is. Its book link names the project and leads to its contents page, its title is the module's name and the project's, `Epx.Gc · ernest-epx`. It stands in the room Packages, as the package's contents page does.
- `/projects/`, where the packages' page stood until 0.16.0, holds one sentence with a link to `/packages/`. The packages' own pages left nothing behind at their old addresses, `/projects/<project>/`.
- `site/root/` holds the assets, laid out as served, and no page is written by hand. The templates and their README stand beside it, in `site/templates/`.
- A link names a directory by its own form, `/guide/`, never `/guide/index.html`.
- The server serves a directory's `index.html` without a redirect. It redirects only a directory named without its slash, `/report` to `/report/`, and every path on ernest-lang.se.
- No path holds a version: the site shows one version.
- The header and the footer reach every page.

The log's *ehttpd and the Website*, *The Pages Read Against the Principles*, *The Site's Proposal Read* and *The Packages' Pages on the Site* argue the root. So do the log's *The Projects' Pages Under Projects*, *Projects Becomes Packages* and *The Examples on the Site, Ready*.

## Anchors

- An anchor is the citation's own text without its `§`: `#6.5`, `#E.17`, and `#4.2` in the guide. A chapter's is its number or letter: `#6`, `#E`.
- A declaration's anchor is its qualified name as its module's page's heading writes it: `#List.removeAt`, `#Address.call`, `#spawn`. An operator stays as written.
- A link's fragment is its anchor's octets percent-encoded by `Uri.percentEncode`, each but an unreserved character's: `#Int.%25` reaches `Int.%`, `#Int.%2B` reaches `Int.+`, and `#List.%3C%3E` reaches `List.<>`. The generator's check reads a fragment decoded, and refuses one that is no percent-encoding.
- In a document that numbers its headings, only numbered headings and declarations have anchors, and no anchor is made from a heading's words but a part's.
- A part of a section, a heading numbered below its section's, `#### 11.2.8 Loading and reloading`, is cited by its name and never by its number. Its anchor is its section's number and its name's GitHub slug, `#11.2-loading-and-reloading`, so that a part keeps its anchor when it is renumbered. No section's number holds a `-`, and the generator refuses two parts of one section whose names give one slug.
- A part's heading has the link to itself that a section's has. It has a line in the sidebar only in a file that holds no section, `shell.md`, whose sidebar lists its parts. In the report, the citation in `§11.2's **What a node holds**` links to the part, on the page of the file that holds the part. So does a bare `**Loading and reloading**` under the section that holds the part, or under another part of that section. A citation by a part's number is read as its section's, and a test holds that no document writes one.
- In a document that numbers no heading, a heading's anchor is its GitHub slug. Why, the questions, Install, Releases and Packages are such documents. The generator computes the slug as the documents test does. It takes the heading in lower case and keeps a letter, a mark, a number, `_` and `-`. It writes a space as `-`, and drops every other character. The second heading of one slug is numbered `-1`. A link written for GitHub then holds on the site: `#a-deadlock-of-the-whole-program-is-found`. A reworded heading breaks a link from outside, and the generator's check catches every link inside.
- The questions' questions are `###` headings, so each has an anchor and the page a sidebar.
- A citation becomes a link to its anchor, its page found as the documents test finds it: "§6.5" is `/report/language.html#6.5`, "Appendix E.17" `/report/library.html#E.17`, "guide §4.2" `/guide/4.html#4.2`, "deployment guide §6" `/deployment/#6`, `List.sort` `/man/stdlib/list.html#List.sort`.

The log's *The Generator's First Stage*, *The Generator's Second Stage* and *The Site's Proposal Read* argue the anchors.

## The homepage

- It is `home.html`, its text the site's own. The README is the repository's, and the homepage takes nothing from it.
- In order: an opening under its heading with Try it under its text, Why's list beside it, and a small example with its output.
- The example has no heading and no sentence of its own. Its two blocks take the columns above them, the counter the opening's and the session the list's, and a sentence on the tour stands under the counter. In a window under 73em, 1168 px, the page's 70rem with its margin of 1.5rem on each side, the counter, the session and the tour's sentence stand one under the other.
- The session shows a send that works, one that the compiler refuses, `send(far, "five")`, with the refusal as the shell prints it, and a call whose answer shows that the refused send reached nothing. A line longer than the session's block wraps, as a terminal wraps it, so that this block never scrolls sideways.
- A small line above the heading says what kind of language it is: "Ernest · a functional language for concurrent programs, on the Erlang runtime".
- The heading and the opening lead with what Ernest adds that no reader expects, a process started on another node bringing its code along. The opening's second paragraph says what the example shows, what Try it gives and that `foo` runs a counter the visitor changes. They state what Ernest does and never what another language lacks.
- Each thing is said once on the page: the opening says the effect, and the list beside it the means.
- The list, "What Ernest adds", is the first four claims of `guide/why.md`, the ones a newcomer reads at once. They are that code travels, that the mailbox is in the function's type, that distribution needs no trusted network, and that a deadlock of the whole program is found. Each is shown as its bold name and its first sentence alone, word for word, linking to its heading in Why. A claim's inline code stays on one line. The rest is Why's.
- A test runs the example, so the example's button runs what the page shows: a process started on the container's second node, its code typed into the shell and sent there.
- The first screen is held at three sizes of the page, each the page's own after the browser's and the system's bars. At 1366 × 650 it holds the heading, the opening, Try it and the list. At 1536 × 730 it holds the message of the session's refusal as well, and neither block whole: the counter's last two braces and the call's answer, `Some(5)`, are below it. At 1920 × 950 it holds both blocks and the tour's sentence. Where a first screen does not hold its parts, the page is cut, not the rule.
- Under the opening's text, at its left edge, stands the example's button, "Try it", alone, the page's one action and its one strong color. It is the counter's Paste made prominent, and its label never changes. The counter's block shows Copy alone. The button puts the example's code into the shell, opening the panel and starting a session where needed, and the code waits there for Enter.
- On a phone the button stands above the list. It opens `/shell/` with the code waiting, and without the script it is a link to `/shell/`.
- After the example stand four doors of one weight, each with its request. In this order they are Tour, "Show me the language."; Guide, "Help me write programs."; Examples, "Show me programs."; and Install, "Put it on my machine." The first three are ways to read of Ernest, and Install is the step after them. It shows no command to copy, since Ernest needs OTP 29 first, which the Install page says. On a phone a door's sentence stands under its name, its arrow at the right.
- Why is the link in the sentence that ends the opening's first paragraph, "Why Ernest".
- Deployment is reached from Install, the guide, the tour, Why, the questions and the footer, never from the homepage's body.

The log's *The Site's Look, by Hand*, *The README Recut*, *The Site's Proposal Read*, *The Homepage and the Shell's Editing Planned* and *The Homepage Built* argue the homepage. So do the log's *A Line Above the Homepage's Heading*, *The Homepage's Proposal Read*, *An Install Row on the Homepage*, *The Homepage Shows a Refused Send* and *The Claims and the Examples, Read Again*.

## Every page

- The header holds Why, Tour, Guide, Report, Library, Packages, Shell, Install, and Source, the GitHub link. Library is what comes with Ernest, and Packages what a program takes besides. The terminal is labeled Shell, as `ern shell` names it. Under 56.25em, 900 px, the gaps between them close up, so that the links and the panel's button stand on one line down to the width where the menu folds.
- There is one footer, the homepage's too, in two lines. The first holds the rooms the header leaves out: Examples, the questions, Deployment and Releases.
- The second holds the page: "This page:" and its source file's path in the repository, with its last commit date at the tag, which the checkout's `git log` gives, since an export has no history. Then come the version the site is built from, "0BSD license", "Report a defect" for the issues, and "Built and served by Ernest programs". In that last text "Built" links to the generator and "served" to ernest-httpd.
- A package's module's page names its source in the package's repository, at the release's tag. The path is the one in the last line of the page `ern doc` wrote, linked to the file on GitHub, then "of" and the project and the tag: "src/epx/gc.ern of ernest-epx v0.5.0". It gives no date, since the export holds no history of the package. "Report a defect" stays Ernest's.
- Previous and next stand above the footer on a tour, guide or report page, and not at its top. At the top, the book's title above the chapter's heading links to its contents page.
- On a narrow screen the header is the stoat with "Ernest" and a `<details>` menu holding its links, folded as the contents list is, by the browser and no script.
- Each page has a title, a one-line description and `ernest-social-light.png` as the image a shared link shows. The description is the page's first sentence. A label that opens its paragraph, `**Note.**`, is passed over. Three kinds of page take their description elsewhere. A tour chapter takes its line from the book's opening. A library's contents page and a package's take their heading. For the homepage and the shell's page the generator states the sentence.

The log's *The Pages Read Against the Principles*, *The Site's Proposal Read*, *Projects Becomes Packages* and *The Claims and the Examples, Read Again* argue it.

## The other pages

- Install is the README's *Installing* section, which holds the supported platforms, the installation, its verification and the first command.
- Releases is `CHANGES.md` rendered as it stands, newest first, each release's note as the release step writes it there.
- Packages is `site/packages.md`: an opening that links to the last two of its three parts, and the parts. *The packages* is the list, first, since it is what a visitor came to see. *Use a package* is written for a newcomer: three numbered steps, from the entry to a call of the package, and after them the few things to watch for. *Write a package* is how one is made, begun from ernest-template and listed. The parts have anchors and a sidebar, as any document of one page has.
- The packages' list is the one right under the heading *The packages*, and the other parts may hold lists of their own. The file owns the list and its form, `[project](its repository), license: purpose`, or `license, platform: purpose` for a package whose archive holds compiled C, and a test holds each line to that form. The license and the platform are written there by hand, since a manifest has no field for either.
- A line opens with the package's icon, copied byte for byte into `/assets/img/packages/<project>.png` and shown at 40 × 40 with the site's rounded corners. The project's name is in the text's face and links to its repository. The purpose follows.
- Under the purpose one line says what a program needs to know to take the package. It holds, in this order:
  - the package's version;
  - the least release of Ernest it is written for;
  - each package it needs, with its least version;
  - the platform its archive serves, where it holds compiled C;
  - its license.
- Such a line is `0.6.0 · Ernest 0.15.0 or later · needs http 0.3.0 or later · 0BSD`, or `0.6.0 · Ernest 0.15.0 or later · Linux on x86-64 · 0BSD`. Two links end the line, "Manual pages" to `/packages/<project>/` and "Download" to the release's archive, the entry's url. The version is `site/package.conf`'s, and the least release and the needs are the manifest's of the package's own archive, `site/lib/<name>/package.conf` once unpacked.
- The line ends in a button that copies the package's entry of `package.conf`, its name, its version, its url and its digest, as the guide's §9.6 lays one out. The line's HTML holds the entry, and the script makes the button (*The templates*).
- A package whose release `site/package.conf` does not name has under its purpose a line of its platform, where it has one, and its license, `Linux on x86-64 · 0BSD`, with no links. A test holds that every package listed has a release there, and the generator refuses an entry whose repository `site/packages.md` does not link.
- The list is edited by hand, and `ern` never reads it: the page is no registry. A package's listing is asked for by an issue, and the page links to the issue's form, `.github/ISSUE_TEMPLATE/package.yml`.
- The examples' list is `examples/README.md`, a document of one page in no room of the header. Its tables, *Bread and butter* and *What Ernest adds*, link each program to its page.
- A program's page is its module's doc block and then its code, in one column, since a doc block holds no heading for a sidebar. The toolchain's lexer reads the doc block, through `ern_lexemes`, as report §2.2 reads one. Its first line is the page's heading, with Examples above it, linked to the list, and the rest is the page's text, each indented block of it a run, shown as a console. The code runs from the first line after the doc block that is not blank to the file's end, one `ernest` block. There is no previous and next: the list is the way between programs. `upgrade/`'s two builds are two pages, which link each other.
- The shell page is the heading, one line, and the panel in the page's frame, with no hide and no header buttons. The terminal takes most of the space, with the panel's controls above it and the warning banner when it comes (*The live shell*). There is no Examples control: the pages' blocks are the examples.
- Beneath the frame stand two short columns, the session's limits as a list and the privacy line: no accounts, one cookie, the layout kept in the browser, what the server logs, nothing kept. Without the script the frame says to install Ernest and run `ern shell`.
- The limits' numbers are the running server's, which the script writes from the server's client: a time in its largest whole unit, `5 minutes`, and a count in digits. Without the script each sentence of the list reads whole, a word in its number's place. The list's other sentences and the privacy line are true of ernest-lang.org's server as *The deployment* runs it, which the page is written for.
- On the shell page a dropped connection and an expired session are told apart, nothing is erased silently on a reconnect, and nothing runs but by the visitor's act. Nothing starts until the visitor presses Start or a Paste brings an input.

The log's *Projects, a Page of Their Own*, *Projects Becomes Packages*, *A Form for a Package's Listing* and *The Packages Page Says the Steps* argue these pages. So do the log's *A Module's Name Is Not Cut Inside a Word*, *The Contents List Is Folded on a Phone* and *The Release's Note, Written Once*. The log's *The Site's Proposal Read*, *The Examples on the Site* and *The Examples on the Site, Ready* argue them as well.

## The look

- Semantic HTML and one shared stylesheet. No framework, font download or icon runtime.
- No inline script, since the server's `Content-Security-Policy` allows only its own scripts (*The deployment*). No inline style in the site's own pages; the policy allows inline style, which xterm.js sets.
- System sans-serif for prose, system monospace for code and the terminal.
- The browser's light or dark preference. Neutral backgrounds, dark text, and one accent color for links, active navigation and focus. The logo's brown and cream are for warmth, not on every control.
- Thin rules between sections. No cards, shadows, oversized panels or decorative illustration.
- Prose is 70 to 80 characters wide, code and the terminal wider. A block of code scrolls sideways, but for the homepage's session, which wraps. A long word or run of inline code breaks where it would leave its line. So no page scrolls sideways on a phone. A narrow contents sidebar stands on a desktop. On a phone it is a list folded under the label "On this page", above the page's title, which one tap opens. The stylesheet alone folds it, so no script moves the page as it loads; a browser without `::details-content` folds it on a desktop too, under its label.
- Keyboard focus is visible.
- The page follows the reader's font size: the root's size is the browser's, and the page's widths and the widths at which its layout changes are in `rem` and `em`. A line, an outline, a corner, a button's dot and the panel's handle stay in pixels. A size this note gives in pixels is at the browser's default font size, 16 pixels.
- The logos are the repository's `assets/`, of which the generator copies the three the site shows to `/assets/`, each at its path in the repository. `site/root/` holds no copy. A file the site takes from the repository keeps the repository's hierarchy, as `/man/` keeps the build's pages' under `build/`, `/man/stdlib/list.html` for `build/stdlib/list.md`.
- The site shows no full logo. Every page's header, the homepage's too, links home with the stoat, `ernest-mark.svg`, beside "Ernest" in text, and the homepage opens with its paragraph under a heading in text. The full logo stays where no header stands: the READMEs and the image a shared link shows.
- The favicon is `ernest-avatar-64.png`, which every page names, and the root serves no `/favicon.ico`.

The log's *The Site's Look, by Hand* and *The Site's Proposal Read* argue the look.

## Links

- A source's own link is written for GitHub and is relative: one that begins with `/` is refused.
- The generator maps a source's own link in one of four ways.
  - A link to a document the site shows leads to its page, `library.md` to `/report/library.html`.
  - A link to a numbered heading leads to the heading's number anchor, found by the digits the link's fragment begins with. The whole slug decides only where two headings' numbers give the same digits. A second heading of one text is numbered `-1`, as GitHub numbers it.
  - A link to a directory is read as one to its `README.md`, by which GitHub shows it, `report/` to `/report/`.
  - A link whose target the site does not show leads to the target on GitHub, at the tag the site is built from. The target is a file, `LICENSE`, or a directory, which the link names by its own form, `tools/`. A directory named without its `/` gets GitHub's address of a file, which GitHub redirects to the directory.
- A static page or a template links by hand, to a page's directory form.
- A citation is a form the documents test reads, the log's *Title* or a qualified name. The forms the test reads are:
  - `§x.y`, alone or after "report", "guide" or "deployment guide";
  - an appendix, `Appendix E`, or one of its sections, `Appendix E.17`;
  - `E.n`.
- In a list of sections after a document's name, each joined to the one before by `, ` or ` and `, every section is that document's: "report §4.6, §8.5" names two of the report's. Any other bare `§` is the guide's own in `guide/language.md`, and the report's in every other document. A reference finer than a section is written with its section, "E.0 shape rule 10", whose `E.0` links.
- A link into the guide holds while the guide's numbers hold. A link from outside, made before a renumbering, may land on the section that took its number, and nothing redirects it, since a fragment never reaches the server.
- A report section carries a computed margin line naming the guide's sections that cite it, each once and each a link: "Taught in guide §2.5, §3.6". What else cites it is not listed.
- A citation of the log links to the log on GitHub, by the file and the anchor the log's own index gives the entry, which the documents test holds equal to the heading's. The form is the log's *Title*, and in `CHANGES.md` an entry's title alone, as the release step writes a change's line. A title that no entry or two entries hold is refused.
- On a module's page a declaration's own name links nowhere within its own section. The code that declares a type is a program's, and a signature and a prelude block show the library's own.
- Ernest code is colored when the site is generated, by `ern`'s own lexer. The generator reaches it by a `foreign` declaration over the tools' helper, `ern_lexemes`, which calls the toolchain's lexer module.
- A console block that is no transcript is plain monospace: `ern build` colors nothing (report §11.2), and only the live shell shows the shell's colors. A transcript's inputs, their prompts and what the shell printed are marked, the prompt and the output muted. In either, the site paints one thing of its own, the carets under what a diagnostic refuses (report §11.5), in the logo's brown.
- A qualified name in code, or in backticks in prose, `List.sort` or `Markdown.Block`, links to its declaration in `/man/`. It does so where the declaration is a heading of a module's page, a type or a function. It does not where code on the page that holds the name declares a type of its qualifier's name, `List`. Any other name is text, never an error: a bare name, and a member of a type the page declares (report §4.2).
- In an Ernest block a qualified name is read through the block's own `use`s first, as report §4.2 reads it. Where the name's first segment is the last segment of a `use`'s target, the name links as the target's whole name followed by the name's later segments. Under `use Libsodium.SecretBox`, `SecretBox.seal` links as `Libsodium.SecretBox.seal`. Under `use Libsodium.Box`, `Box.open` never links as the root's `Box.open`. A `use`'s target links as its own whole name. A block's `use`s reach no other block.
- On a package's page a qualified name links to the library's declarations and to every package's. On Ernest's own pages it links to the library's alone, since the report names a package's module only as an example, `Epx.Window`. The generator refuses a qualified name that two packages declare.
- On a package's page a bare `§` names a section of the package's own document or of another, an RFC's, and stays text. A citation that names the report, "report §7.4", links as on any page.
- A link leaves the site only where it begins `https://`, `http://` or `mailto:`, and one with another scheme is refused on every page, naming the page and the link.
- On a package's page a link with no scheme is refused, naming the page and the link, since the site cannot tell what a package's own link is relative to. Of the links with no scheme, only one to an anchor of the page itself, `#…`, is taken. An HTML block is refused too, naming the page and the block's first line, since the site writes one into its page as it is.
- Once every page is written, the generator checks every internal link and anchor of the directory it wrote, made or written, and fails on one that does not resolve. It writes the sitemap last, from the pages the check read. So every run is checked, a test's as `make site`'s.

The log's *The Generator's First Stage*, *The Generator's Third Stage*, *The Start Line's Length*, *The Rationale Is a Synthesis* and *The Site's Proposal Read* argue the links.

## The templates

[`site/templates/README.md`](../../site/templates/README.md) lists each template with its tokens, and a test holds each template to its list. The rules they are written by:

- The HTML is written to be read, by hand in a template and by the generator in a page alike, so that a page's source reads as its template does. Each block element stands on a line of its own, indented four spaces a level, as `docs/code_style.md`'s *Every language* says of every file. Inline content stays on its block's line, a paragraph one line however long. A `<pre>` begins at its line's indentation and holds its body as shown, from the line's start.
- HTML5 as written today: lower case, every attribute quoted with `"`, no `/>` on a void element, and every end tag written, `</p>` and `</li>` among them. A plain token's escape leaves `'`, which an attribute quoted so holds.
- An icon is one line, a `<use>` of its symbol in the icons' file, `{{icons}}#name` in a template, which the generator gathers from the icon files as it writes the site. `site/root/` holds the icon files alone.
- The stylesheet lays out with flex and grid and their gaps, so the whitespace between elements never shows.
- No control the script works stands in the HTML. The script makes Copy, Paste and Load, a transcript's Paste for each input, a package's Copy, the example's button and the panel's toggle, and a page without the script shows none. The HTML holds what the generator decided, and the script reads it: a block's `data-shell="paste"` or `"load"`, a signature's `data-tools="none"`, a package's entry, `data-entry`, and `home.html`'s own `data-shell="start"` for the example's button.
- A template is a flat token file, cut at its tokens once and joined with the values. There is no templating language.
- A plain token is escaped. A `*_html` token takes only HTML the generator makes from the repository: rendered Markdown or code, navigation or a template's fragment. An HTML block that a document of the repository writes is written into its page as it is. An icon's `viewBox`, its `fill` and its children are written into the icons' file the same way. The generator leaves out seven other attributes of an icon, and refuses any attribute besides. A package's page holds no HTML block (*Links*).
- A list in a page, `contents_html`, `navigation_html` or `entries_html`, takes its item's look from a fragment file beside the page's.

The log's *The Site's Look, by Hand*, *The Client's Questions* and *The Site's Proposal Read* argue the templates.

## The generation

- One generator, `tools/site.ern`, written in Ernest. It reads the repository, writes static files, and ends. It refuses an output directory that is there already and a template given the wrong tokens.
- `site/` holds `templates/`, `root/`, `deploy/` and `README.md`, the homepage's example, `example.md`, the packages' list, `packages.md`, `unrunnable.md` (*The live shell*), and `package.conf`.
- `package.conf` is a package manifest (report §11.9) that names each package's release archive by its digest. An entry's url is the release's asset on GitHub, `https://github.com/<owner>/<project>/releases/download/<tag>/<name>-<version>.tar.gz`, and the generator refuses one of any other form. The tag is the one its pages' sources are linked at. `make site` reads the manifest of the checkout's `HEAD`, which is `main`, and not the tag's, so that a package's release reaches the site without a release of Ernest.
- The site is this repository's whole, its shell page among its pages. The generator reads this repository's documents at a tag. A test holds it to the pages written from a fixture, `test/fixtures/site/`: a tree with each document at the path of the one it plays, and the expected pages.
- Every page is generated from what the repository owns: two templates and two pages of their own, all four standing on `base.html` with its header and footer.
- `page.html` is a Markdown document with a sidebar of its headings and a footer naming its source. It serves:
  - every chapter of the tour and the guide, and each file of the report;
  - every `/man/` page and every package's module's page;
  - Why, the questions, the deployment guide, Install, Releases and Packages;
  - the examples' list, and each program's page, which `Site.Examples` writes;
  - the 404 page and `/projects/`, each with its fixed body.
- What differs between the pages `page.html` serves, a previous and a next, and what the footer names, is data the generator passes. A slot without it is empty.
- `toc.html` is a contents page, a book's or a directory's opening and its list of links: `/tour/`, `/guide/`, `/report/`, `/man/`, `/man/stdlib/`, `/man/libs/`, `/man/libs/<name>/` and `/packages/<project>/`. `home.html` is the homepage and `shell.html` the full-page shell; each is one page, not a template.
- A template is named for what it is, and what it is written as is the root's. A directory's page is its `index.html`, the homepage's, a contents page's, Why's and the shell's alike, and a chapter is its number, `/guide/3.html`.
- A book's opening, its title and its paragraphs before its first chapter, heads its contents page.
- A page's footer names the file it renders:
  - `site/templates/home.html` for the homepage and `site/templates/shell.html` for the shell's page;
  - the README for Install, and `CHANGES.md` for Releases;
  - a document's Markdown for its page;
  - a module's `.ern` for a `/man/` page, since the page is itself the build's;
  - a package's `.ern`, in its repository, for a package's module's page;
  - a program's `.ern` for its page.
- The footer names no file on the prelude's page, whose source is no file, on a contents page, on `/projects/` and on the 404 page.
- A page's sidebar lists its anchored headings, two levels deep. A module's page lists its declarations instead, by their short names, and a document of one page has a sidebar only where it has two headings for it. The sidebar stays in view, scrolling on its own where it is longer than the window, and the script marks the section being read and keeps it in the sidebar's view. Its label shows on a phone alone, where it opens the fold.
- The sources stay Markdown: the report, the guide, the build's pages, and the tour's document, `tour/README.md`. A source's opening logo and its contents block are dropped, since the site has its own.
- A chapter of the guide or the tour is a second-level heading. Previous and next follow their order, and the report's pages run in the order `report/README.md`'s table names the files.
- The library's pages are written first, and then the packages', each read as it is written. The modules' pages they read are held no longer than that, so that no later collection of the run copies them (the log's *Lean at the Limits*).
- `make site` builds the site from a release's tag without a worktree. It exports the tag with `git archive` into `build/site-source/`, builds the toolchain there, the checkout untouched, and runs `make doc` there, which writes the pages. It wipes `build/site/`, copies the root and the logos there, and writes every generated page, the robots' file and the sitemap beside them, so a page whose source is gone goes. `build/site/` is never edited in place, and its copy to the host is the operator's step (*The deployment*).
- `ern unpack` reads no network (report §11.9), so `make site` downloads the packages' archives itself, and reads the network. After `make doc`, `make site` writes `HEAD`'s `site/package.conf` over the export's, and the export's `tools/downloads.ern` reads it, which `Site.Manifest` parses for it and for the generator alike. `curl` downloads each archive into the export's `site/lib/`, where the export's `ern unpack` unpacks it.
- In each package `make site` then runs `ern build src` and `ern doc src --doc-root` into `build/projects/<project>/`. The directory keeps its name so that `make site` still builds a tag whose generator reads the pages there, such as 0.15.0's. `ern build` comes first because `ern doc` reads a named package's build as it stands, and an archive may carry one an earlier `ern` compiled. Any failure stops `make site` with the tool's own message.
- `make site` takes any revision as its tag, a release's for the site and `HEAD` for a look at the work in hand. A revision whose tree holds no `site/templates/` is refused, since the generator comes from it. One that holds no `site/package.conf` is built without the packages, whose pages its generator does not read.
- The documents and the site's own files, its templates, its root and its generator, come from the tag. Only two things do not: the server's client, and the packages' manifest, which is `HEAD`'s, with the archives it names by their digests. So the site is a release exactly but for the packages' pages and what the Packages page says of each release. Those follow each package's release, built with the tag's `ern`. A fix to the site's look or its generator goes live with the next release, and so do a package's line and its icon, which `site/packages.md` and the root hold.
- A page's text, links and navigation are complete in its HTML, and read without a script, but the shell page's numbers. A script adds to a page, the shell panel, the navigation that keeps it and the code blocks' buttons, and never holds what the page says.
- A stylesheet, a script or the icons' file is written under a name that holds a digest of its content, the first eight hexadecimal digits of its SHA-1, `site.3f9a2c1e.js`. Every page names it so. The server's client keeps its path instead, and is served under `no-store` (the server's design, *The client*). The server sends no `Cache-Control` for the site's files. The vendored files keep their own names.
- The site runs on ernest-httpd (*The deployment*).
- `make install` ships no page of the site: the pages are the server's, their links absolute and the shell panel on each. An installation's documents stay each in the form its reader uses (the log's *Every User's Document Installed*).

The log's *The Generator Before MVP 4.15*, *The Generator's First Stage*, *The Generator's Second Stage* and *The Generator's Third Stage* argue the generation. So do the log's *The Site's Proposal Read*, *The Projects' Pages Under Projects* and *Projects Becomes Packages*.

## The live shell

The server side of the shell is the server's: the pseudo-terminal, the session's timeouts and a second tab's takeover. It stands in the server's design, from *The WebSocket* to *The sessions*. The container per visitor and its image are *The deployment*'s. The page reaches a session through the server's client alone, whose interface is the server's design's *The client*. A change to that interface is offered by the server beside the old, and the site follows in its next release. What follows is the page's side.

**The container's two nodes.** The visitor's container runs two nodes, so that a visitor tries the homepage's claim: `foo`, started with no program, and the shell, started with `--config-dir a`. The two list each other's keys, made when the image is built. Each node's `ernest.conf` states `"limits": {"processes": 65536, "ports": 4096}` (report §12.5). The image, the container's memory and its numbers are *The deployment*'s.

**The terminal.**

- xterm.js, its stylesheet and a fit addon, self-hosted, each vendored file with its row in `THIRD_PARTY_LICENSES`. The session is the server's client's, an ES module the script imports from `/shell/client.js`, a path it names once, and imports once for a document. xterm.js, its stylesheet and the client load only when a session first starts, and the shell's page imports the client at its load, for its numbers. The terminal opens once its stylesheet has loaded as well as its scripts, since one opened before it is drawn unstyled, taller than its panel, until the stylesheet comes. A terminal, a stylesheet or a client that does not load is *disconnected*, and a second Start while they load starts no second session. A session runs `ern shell` unchanged behind a pseudo-terminal (the server's design, *The shell*).
- xterm.js keeps a scrollback, a scrollbar, the wheel and Shift+PageUp, in the browser alone. The shell writes above its live region on the ordinary screen, and a program on the alternate screen has no scrollback while it runs.
- A session starts at the panel's size, and each resize is given to the client. A session the client says this browser joined is asked to draw its line again, and a paste into it is bracketed by the page itself.
- xterm.js takes Alt, and Option on a Mac, as Meta, so the shell's M-Enter works in the panel.
- Everything is reachable by keyboard. Focus lands in the shell after a Paste, and xterm.js's screen-reader mode is on. The shell takes Tab, Shift-Tab and Escape, so F6 in the terminal moves the focus to the panel's controls. It is the page's own key, since §11.2's editor binds no function key, and `/shell/`'s notes name it once.

**The session's states.**

- Seven states, each announced once: connecting, running and the five ends the client names. A session is connecting from its start, and running from the client's word that it is attached. The ends are expired, taken over, unavailable, stopped, and lost, which the page words *disconnected*.
- A session's warning is a banner with Extend, shown when the client's warning comes, and the banner is no dialog. It says once the seconds the warning carries, as "ends in" and the seconds, and nothing counts down. A key or Extend keeps the session, by the lifetime the server's design owns, *The sessions*.
- A session that expires closes its panel and gives the page back its width. A short line says that the shell ended after the lifetime the client's limits give without a key, and that opening it starts a new one. The layout kept in local storage is unchanged, so the next Paste or Open shell opens the panel as the visitor last had it. A takeover and *unavailable* show in the panel.
- The line is a snackbar, a slim notice at the window's bottom edge, whatever the layout was: the sentence, an icon that opens the shell and one that closes the notice. It stays until the visitor clicks one of them or anywhere on the page, or presses Escape outside the terminal, and no timer removes it. It is announced as a polite live region; the warning alone is an alert. Its open icon opens the panel and starts a session. `/shell/` shows no notice, its frame holding the end's mark.
- Stop ends the session, and Restart is a deliberate act that ends the old one. What they end is the server's session (the server's design, *The sessions*), and with it its container (*The deployment*).
- A session's end is marked in the terminal, dim, after its last output, in the bar's word for it. The screen stays to be read, and the terminal takes no keys until a new session starts. A Start after an end begins below the ended screen, and a Restart begins on a clear one.

**The panel.**

- The script makes the panel and its toggle on every page, and no template holds them. Its layout is kept in the browser's local storage and never sent to the server. No panel opens until the visitor asks, and a page loaded whole opens it where the visitor left it open.
- Its toggle is two buttons in the header, beside and below. The open layout's is pressed, pressing it again closes the panel, and pressing the other moves it. The header spans the window, and beside the panel its content runs from the window's left edge to its right.
- Beside, the panel fills the window's right side below the header, at 45% of the width, and the page scrolls in the rest. Below, it takes 40% of the height and the page scrolls above it. A handle on its inner edge resizes it, by the pointer or the arrow keys, within 25 to 70% of the width and 20 to 75% of the height, the size kept with the layout. Below 62.5em, 1000 px, only below is offered. On a phone, a window of 47.5em or less, 760 px, no panel is offered, and `/shell/` still serves.
- The panel's bar holds the session's state, Start where no session runs and Restart while one does, Stop, and Hide. Where its buttons do not fit, they wrap onto a second row at its right. Hide is the icon of the header button that opened the panel; it hides the panel and keeps the session, and Stop alone ends one. A session that runs while the panel is hidden marks that header button with a dot.
- Opening moves focus into the terminal. Closing returns it to what opened the panel, a block's Paste among them, and to the header's button where that is gone. Escape is the terminal's.
- The session's limits and the privacy line stay on `/shell/`. Beside them stands a note on how the shell is written: an Ernest program, with a link to its code at the site's tag, which travels as any program's does.
- Copy, Paste, Load, Hide and the header's two buttons are small icons, each with a tooltip and an accessible name, `Paste into the shell`. Start, Restart and Stop are an icon with its word, and Extend its word alone.

**A page kept under the panel.** While the panel is open, or its session runs hidden, a link to another page of the site fetches that page. The script puts the page's `<main>`, its title, its footer and the header's links in place of the old, and the history moves the address. The panel, its session and its screen stay, and no page counts as shown while one is on its way. Back, forward, the scroll, an anchor and focus behave as on a page loaded whole, which the browser test checks.

With the panel closed a link loads its page whole, and on a phone always. So does a page that names another script or stylesheet, a newer site's. Every page stays a whole file.

**Which block has which button.**

- Copy is on every block but a declaration's signature on a module's page, which has no tool.
- Only an `ernest` block that runs alone in a bare shell has Paste or Load: one the guide tests take as a module of its own. One joined with the other blocks that name its file is a piece of a program and has Copy alone. The generator decides it by the guide tests' own grouping, for the guide, Why and the questions alike, and no mark is written by hand.
- A block of the guide, Why or the questions with `export fn main` is Loaded: pasted as one declaring input and entered (report §11.2). Then `main()` is typed and not entered, so that it is one Enter away. Any other is Pasted. No file is written, and nothing reaches the session but the terminal's bytes.
- Every block of the tour has Copy alone, as have the README's, the release notes', the deployment guide's, the report's and the examples'.
- Three more kinds of `ernest` block have Copy alone.
  - One is a block the shell cannot take as one input, a top-level `let` beside another declaration, or declarations followed by an expression. The generator reads it from the block's tokens, as `ern test` reads an example (report §11.2). A part ends at its `;`, or where a token outside every bracket begins a declaration or cannot continue the expression before it. Having no parser, the generator reads a `(` or a `-` after a type or a foreign declaration as continuing it, where the parser begins the body.
  - One is an example on the page of a library outside the standard library, or of a package, which the panel's shell reaches only by `:load` or not at all.
  - One is a block the bare-shell test finds it cannot run, a program that needs its own terminal or arguments.
- `site/unrunnable.md` lists each block of that last kind by its page and its first line. The generator reads it, and the test holds it equal to what it finds, so no source is marked.
- `ernest-fragment`, `ernest-rejected`, `ernest-prelude`, a console that is not a transcript, and another language's block have Copy alone.
- A transcript is a console whose inputs are `> ` lines. Each input ends in its own Paste, which puts that input into the shell without its prompt, as one input. No button pastes them all. The shell's output has no button, and the `>` stays text.
- A transcript whose session a bare shell cannot hold has Copy alone. The generator reads this from the command that begins the session and from the session's inputs. Such a session is begun with a module loaded, `ern shell words.erc`, or loads a module by `:load`. Or it is begun with `ern shell --config-dir`, a node's, or with `--attach`, an operator's (§11.2 *The attached shell*). The homepage's example alone is a node's session with Paste on each input, since the container's shell is that node, and `ern_tour_tests` runs it on two nodes.
- A test runs every block given Paste or Load, and every transcript input given Paste, in a bare shell, the homepage's aside. The guide's transcripts are tested as transcripts, so every input offered is one the tests have run.

**A Paste.**

- A Paste arrives as one input, as bracketed paste does, and nothing of it runs until Enter.
- A Paste or a Load is the visitor asking for the shell. Where no panel is open, the click opens it in the layout kept in local storage, which is beside at first, and below where the window is under 62.5em. Where no session runs, the click starts one, and the input arrives once the prompt does. On a phone the click opens `/shell/` with the input waiting there.
- A paste for a session that is starting waits for the session's first output.
- A block's tools are always shown, as small buttons. Each is the page's own color with a line around it, its icon in the accent's color. When it is pointed at or focused, its icon and its line are in the text's color. An input's Paste is the same small button, in the line it follows. It is held at the block's visible right edge where the input is longer than the block is wide.
- A block's tools stand over its upper right corner where its first line leaves them room, and on a row of their own above it where it does not, so they never cover that line. The script measures the first line when it makes the tools and again when the block's width changes. The rule is one under a mouse and on a touch screen, and names no width. Without the script a block has no tools.

**The browser test.** `make test-browser` stands outside `make test` and is a step of the release review. Erlang under `test/` drives a headless Chrome over its DevTools protocol, Chrome the one dependency it adds. It serves the fixture's pages by OTP's `httpd`, with a stub client at `/shell/client.js` that has the client's interface and whose states the test sets, and holds the shell page's numbers. Beside them it serves the repository's own site, written from the working tree and the pages `make doc` writes, and measures the homepage there. A real shell behind the server's client stays the check by hand on a server before a release ([`reviews/release.md`](../reviews/release.md)). No test names the running server, by its address or its host: a test starts the server it needs or stubs it.

The log's *The Site's Look, by Hand*, *The Generator's First Stage*, *The Generator's Second Stage*, *The Client's Questions* and *A Node's Limits* argue the live shell. So do the log's *A Node's Schedulers*, *The Browser Test's Flake*, *The Site's Proposal Read*, *The Homepage and the Shell's Editing Planned* and *The Homepage Built*. The log's *The Client's Interface Agreed*, *The Server's Client in the Site*, *The Server's Client, Its Proposal Read* and *The Homepage's Proposal Read* argue it as well.

## The deployment

The server runs on one machine as a node under systemd, as its own user, `httpd`, and is installed under that user's prefix, `/home/httpd/opt/local`, where Ernest is installed the same way, from the release archive. `site/deploy/` holds the files below, each as it is installed, and `site/deploy/README.md` the operator's steps in their order, with what each says when it fails. The generator reads nothing under it.

**The directory.** Everything the server's but the prefix stands under `/home/httpd/ernest-httpd`:

- `node/`, the configuration directory, made by `ern config --listen 127.0.0.1:` and a port. Beside the node's files it holds the server's `config.json`, the certificate as `fullchain.pem` and the key as `privkey.pem`. The key is readable by `httpd` alone, as the server requires (the server's design, *The configuration*).
- `site/`, the root.
- `acme/`, the redirect listener's challenge directory.
- `log/`, the access log's.

The node lists one peer, the operator's directory, which `ern config` makes with no listen under the operator's own home. That directory lists the server with its address, and `ern config --peer-dir` lists each directory in the other. Where the two users cannot read each other's directories, the superuser makes both and gives each to its user. The operator's shell is `ern shell --config-dir <dir> --attach node`, the server listed by its directory's name, and nothing else connects.

**The unit**, `site/deploy/ernest-httpd.service`, is installed as `/etc/systemd/system/ernest-httpd.service`. It holds:

- `Type=exec`.
- `ExecStartPre=/usr/bin/podman system migrate`, which ends the pause process that rootless podman keeps in the user's own scope. That process holds the mount namespace of the instance that started it. A container with a terminal needs that instance's private `/tmp`, which a restart has deleted.
- `ExecStart`, the launcher with `--config-dir` and the configuration's path, both under `node/`.
- `ExecStopPost=/usr/bin/podman rm --all --force --time 0`, which removes every container of the user's once the server has stopped. It is there since a container whose wrapper was killed before it removed the container runs on outside the unit.
- `Environment=PATH=` with the prefix's `bin` first, so that the launcher finds `ern` and the shell's wrapper finds `podman`.
- `WorkingDirectory=/home/httpd`, `User=httpd` and `Restart=on-failure`.

For the unit's stop:

- `TimeoutStopSec` is above the sum of `timeouts.write`, `timeouts.file` and `shell.hangup` of `config.json` and 85 seconds. A peer that has fallen silent was measured to hold the node's end for those 85 seconds where output waits for it (the log's *A Connection That Cannot Drain*). Where no output waits, the peer is found silent within 75 seconds (report §12.6). The times are added since the sessions end before the listeners, and the node tells its peers after them.
- `KillMode=mixed` sends the stop's signal to the server alone, which hangs up each session's program itself.

The unit also has:

- `AmbientCapabilities=CAP_NET_BIND_SERVICE`, so that 80 and 443 are bound as no root. Without systemd, `setcap cap_net_bind_service=+ep` on the BEAM binary `erl` runs does the same, redone at each install of OTP.
- `ProtectSystem=strict` and `PrivateTmp=yes`.
- `ReadWritePaths`, which names `log/`, `node/` for `ernest.pid`, podman's storage under `/home/httpd/.local/share/containers`, and `/run/user`. The unit names `/run/user` whole, since it cannot name the directory there of the user's number.
- No `NoNewPrivileges`, which breaks rootless podman's `newuidmap`. A comment in the unit says so.

The server ends by the termination, exit status 143 (the server's design, *Processes*), which systemd counts as a clean stop. `systemctl reload` runs `ern reload`, which reads the node's peers again and nothing of the configuration (the server's design, *The configuration*).

**The certificate.** One certificate names the canonical host and the redirect hosts. certbot issues it in webroot mode against `acme/`, and the server serves the challenge (the server's design, *The hosts*). Before it, the operator makes a first certificate by hand, so that the server listens on 443 at all. The deploy hook, `site/deploy/certbot-deploy.sh`, is installed under `/etc/letsencrypt/renewal-hooks/deploy/`. It copies the lineage's `fullchain.pem` and `privkey.pem` into `node/`, owned by `httpd`, the key's mode `0600`, and does nothing else. The host reads the two files again within 2 minutes (report Appendix E.18), so a renewal restarts nothing and ends no shell.

**The log.** The access log is `log/access.log`. `site/deploy/logrotate`, installed under `/etc/logrotate.d/`, rotates it by rename, daily, as `httpd`. It sends no signal and has no `postrotate`, since the server appends by the path (the server's design, *The access log*). It compresses a file a rotation after its rename, so that an append that opened the file as it was renamed is kept.

**The shell's image**, `site/deploy/Containerfile`, builds `ernest-shell`. It is built from the Erlang image of the OTP release Ernest runs on, pinned to its full tag. That is the release `site/deploy/README.md`'s step 3 builds, and the test below holds the one against the other. The image adds:

- Ernest, installed from its release archive, which is given to the build as `ern.tar.gz` beside the file and kept in no layer. The installation is `ern` on `PATH`, the standard library, Ernest's libraries and `share/doc/ernest`, its examples among it.
- A user `shell`, whose home is `/home/shell`.
- Its command, which is the shell's start, `site/deploy/shell-start.sh`, installed in the image as `/usr/local/bin/shell-start`.

The image holds nothing secret and no network.

**The shell's nodes.** The image carries two configuration directories under `/usr/local/share/ernest-shell/`, which `ern config` makes as `shell` when the image is built. `a` only dials, and `foo` listens on `127.0.0.1:8655`. Each lists the other with `--peer-dir`. Each `ernest.conf` holds `"limits": {"processes": 65536, "ports": 4096}`, so that the two nodes fit the container's memory. Their keys are the image's, the same in every container, which grants nothing where the container has no network.

The start copies both directories into the home, since the container is read-only and a node writes `ernest.pid` in its directory. It then starts `foo` as a bare node, `ern run --config-dir foo`, and reads its standard output and its standard error together until its line `listening on`. It reads on after that line, and drops what it reads. Then it runs `ern shell --config-dir a` in its own place, so that the container ends with the shell. `foo` ends with the container, whose end ends every process in it, and the start does not end `foo` itself. A `foo` that ends before its line `listening on` is said on standard error as `foo did not start`, and the start exits with 1.

**The shell's wrapper**, `site/deploy/shell.sh`, is installed as `/home/httpd/ernest-httpd/shell.sh`. It is a script of dash, Debian's `/bin/sh`, since it reads dash's `jobs`. It runs a container that ends with its terminal, since `podman run` leaves running a container whose terminal hangs up. It runs `podman run --cidfile` with the arguments it is given, in the background with the terminal as its standard input, and waits. The id's file stands in a directory of its own under `/run/user/` and the user's number, which podman's namespaces share, where `/tmp` differs between them.

At `HUP` and at `TERM` the wrapper ignores both from then on. Where podman's job still runs, the wrapper kills it, `kill -KILL`, and waits for it, so that the id stands whole wherever podman wrote one. Then, and at podman's own end, the wrapper removes the container by its id, `podman rm -f -t 0 --cidfile`, and the id's directory. The removal runs in a session of its own, `setsid -w`, so that a kill of the wrapper's process group (Appendix E.23) leaves it running. The wrapper waits for the removal and exits with podman's status, or with 129 at `HUP` and 143 at `TERM`.

**The shell's slice**, `site/deploy/ernest-shell.slice`, is installed as `/home/httpd/.config/systemd/user/ernest-shell.slice`. It is a slice of the user's systemd instance with `CPUQuota=300%`, so that every visitor's container together takes three of the machine's four cores and leaves the server the fourth.

**The shell's command**, `shell.command`, is the wrapper's path followed by `-it --rm --network none --read-only --cap-drop=ALL --security-opt=no-new-privileges --userns=nomap --log-driver=none --memory 128m --memory-swap 128m --pids-limit 128 --cgroup-parent=ernest-shell.slice --mount type=tmpfs,destination=/home/shell,tmpfs-size=64m,U=true ernest-shell`. By these arguments:

- The container's users are mapped to the user's subordinate numbers alone, so that its root is not `httpd`.
- There is no log, so that conmon, which stands outside every cap, keeps nothing the program writes.
- The container has 128 MiB of memory and no swap. Its scratch directory is a tmpfs the memory cap counts, owned by the container's user, so that a program that writes without end ends its own session.
- The container stands in the shell's slice.

**The configuration**, `site/deploy/config.json`, is installed as `node/config.json`. It holds:

- A `tls` listener on 443 and a `redirect` listener on 80, on each of `0.0.0.0` and `::`, since a listener takes its address's family alone (E.18). The two `tls` listeners name one certificate and key.
- The hosts (the server's design, *The hosts*).
- The headers `Strict-Transport-Security: max-age=31536000`, `X-Content-Type-Options: nosniff` and `Content-Security-Policy: default-src 'self'; style-src 'self' 'unsafe-inline'; connect-src 'self' wss://` and the canonical host.
- The log above.
- `limits.connections`, which the server counts by listener (the server's design, *The listener*), and `limits.connections-per-address`. They are sized so that what the two `tls` listeners' connections hold together stays under 256 MiB. A connection that has served the site's largest file holds five times the file over TLS.
- `timeouts.idle`, 15000, so that an idle connection soon gives back what it holds.
- The member `shell`, below.

The test below holds what the configuration shares with the site's other files.

**The shell's member.** The configuration holds the member `shell`:

- `path` is `/shell/session`, and `client` is `/shell/client.js`, the path the site imports the client from (the server's design, *The client*).
- `origins` is `["https://ernest-lang.org"]`, and the command is the one above.
- `most-at-once` is 40, sized to the machine's 8 GB of memory, and `per-address` is 2.
- `starts` is 10 within 3600000.
- `lifetime` is 300000, `warning` 60000, `message-limit` 65536 and `hangup` 5000.

**Who runs what.** Ernest's session operates the machine as `httpd`, over `ssh` from the development machine, and a deploy waits for the user's word; a read needs none. `site/deploy/sudoers`, installed by the superuser as `/etc/sudoers.d/ernest-httpd`, mode 0440, gives `httpd` the unit's stop, start and restart and its journal with no pager, each command written whole, and nothing else. `httpd` is not made a member of the group `sudo`, since it runs the public server and every visitor's container. What writes under `/etc` or `/usr/local`, the unit, the hook, the rotation, the rule and OTP, stays the superuser's, installed from the operator's own copy of `site/deploy/`.

**The test.** `make test-site` holds what two files of this repository must agree on:

- The configuration's `canonical-host`, its `shell.origins` and its policy's `wss://` host agree with the origin the generator writes into the sitemap, `siteOrigin` of `tools/site/run.ern`.
- Its `shell.client` is the path `site/root/assets/js/site.js` imports the client from.
- The unit's `TimeoutStopSec` is above `timeouts.write`, `timeouts.file`, `shell.hangup` and those 85 seconds together.
- The OTP release the `Containerfile` names is the one the steps fetch and build.

The server refuses a configuration at its start and says the field, and the smoke test checks the rest from outside.

The log's *The Site's Deployment Comes to Ernest*, *The Site's Deployment, Proposed* and *Ernest's Session Operates the Web Machine* argue the deployment. So do the log's *The Split's One Line in the Server*, *The Site's Deployment, Ready* and *The Site's Deployment Built*.

## The documents

The site shows one document for each question a reader brings.

| The question | The document | Its page |
|---|---|---|
| Should I care? | `guide/why.md` | `/why/` |
| Show me, in order | the tour, `tour/README.md` | `/tour/` |
| How do I write it? | the guide, `guide/language.md` | `/guide/` |
| Show me programs | `examples/README.md` | `/examples/` |
| What exactly is the rule? | the report | `/report/` |
| What does this function do? | the library's pages, which `make doc` writes under `build/` | `/man/` |
| How do I run it? | `guide/deployment.md` | `/deployment/` |
| What does this command do? | the report's §11, and `man ern` at a terminal | `/report/toolchain.html` |
| Let me try it | the shell | `/shell/` |
| What is in each release? | `CHANGES.md` | `/releases/` |

The questions, `guide/faq.md`, stand at `/faq/`. `src/shell/README.md` is for a reader of the code, and `CONTRIBUTING.md` for one who would take part; neither is on the site.
