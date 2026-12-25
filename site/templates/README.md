# The site's templates

The token files the generator, [`tools/site.ern`](../../tools/site.ern), fills. Each is HTML written to be read, as the site's [design note](../../docs/design/site.md) says in *The templates*, with tokens `{{name}}` where the generator puts its values. The pages it writes stand under `build/site/`, which `make site` writes from a release's tag. To see them, serve that directory, by `python3 -m http.server 8080 --directory build/site` or by ernest-httpd, since a page opened as a file finds neither its stylesheet nor its icons.

## The templates

| File | What it is | Its tokens |
|---|---|---|
| `base.html` | every page's head, header and footer, the page's own part in `main` | `title`, `description`, `stylesheet`, `script`, `icons`, `navigation_html`, `main_html`, `source_html`, `version`, `tag`, `origin` |
| `page.html` | a chapter of the tour or the guide, a file of the report, a module's page, the library's or a package's, Why, the questions, the deployment guide, Install, Releases, Packages, the examples' list and each program's page, the 404 page and the page at `/projects/` | `layout`, `contents_html`, `book_html`, `heading_html`, `body_html`, `page_nav_html` |
| `toc.html` | a contents page: the tour's, the guide's, the report's, the library's and a package's | `heading_html`, `opening_html`, `entries_html` |
| `home.html` | the homepage, its text the site's own | `claims_html`, `counter_html`, `session_html`, `icons` |
| `shell.html` | the shell's page, its numbers the running server's, which the script writes | `tag` |

## The fragments

A list's item takes its look from a fragment under `fragments/`, one file an item, and a list's own element where the page's template does not hold it.

| Fragment | What it is | Its tokens |
|---|---|---|
| `navigation.html`, `navigation-current.html` | a header's link, and the link to the room the page is in, marked current | `href`, `name` |
| `source.html` | the footer's part that names the page's source; a contents page, the 404 page and the page at `/projects/` take none | `tag`, `path`, `date` |
| `package-source.html` | the footer's part that names the source of a package's module's page, in the package's repository at its release's tag, with no date | `repository`, `project`, `tag`, `path` |
| `claim.html` | a homepage's claim, from Why | `anchor`, `name`, `sentence_html` |
| `book.html` | the book's title above a chapter's heading, linking to its contents, and Examples above a program's page, linking to the examples' list | `href`, `book` |
| `contents.html` | a page's sidebar, its headings two levels deep | `entries_html` |
| `declarations.html` | a module's page's sidebar, its declarations by their short names | `entries_html` |
| `contents-entry.html` | a sidebar's heading | `anchor`, `label_html` |
| `contents-group.html` | a sidebar's heading with the headings under it | `anchor`, `label_html`, `entries_html` |
| `page-nav.html` | previous and next at a chapter's end | `label`, `previous_html`, `next_html` |
| `previous.html`, `next.html` | the chapter before, and the chapter after | `href`, `label_html`, `icons` |
| `chapters.html` | a contents page's list of chapters | `entries_html` |
| `chapter.html` | a contents page's chapter with its sections | `href`, `label_html`, `sections_html` |
| `sections.html` | a chapter's sections, which a chapter without any leaves out | `entries_html` |
| `section.html` | a section a line | `href`, `label_html` |
| `chapter-line.html` | a contents page's chapter with its own line, the tour's | `href`, `label_html`, `line_html` |
| `modules.html` | the library's group of modules under its name | `id`, `group_html`, `list_html` |
| `module-list.html` | a list of modules, a group's or a library's | `rows_html` |
| `module.html` | a module of a list, with the purpose its page opens with | `href`, `name_html`, `purpose_html` |
| `toolchain.html` | the library's line naming the toolchain's section | `line_html` |
| `version.html` | a report file's version line, a module's `since` line, or the line under a package's heading naming its release, above its text | `version_html` |
| `margin-line.html` | the guide's sections that cite a report section, under its heading | `links_html` |
| `package-list.html` | Packages' list of packages | `rows_html` |
| `package.html` | a package of the list: its icon, its project's name, in the text's face since it names a repository and no module, linked to its repository, its purpose, and the line of its release, or of its platform and its license where it has none | `icon`, `href`, `name`, `purpose_html`, `release_html` |
| `package-release.html` | the line under the purpose of a package whose release `site/package.conf` names: its version, the least release of Ernest, the packages it needs, its platform where it has one and its license, then the links "Manual pages", to its contents page, and "Download", to its release's archive; it holds the package's entry of `package.conf`, JSON on one line, which the script's button copies | `manifest_entry`, `release_line`, `pages`, `archive` |
| `package-unreleased.html` | the line under the purpose of a package whose release `site/package.conf` does not name: its platform where it has one and its license | `license_line` |

A test, `test/ern_site_tests.erl`, holds each file here to the tokens its row lists, and the generator refuses to fill a template given a token it does not hold or not given one it does.

## How they are filled

- A file is cut at its tokens once and joined with the values; there is no templating language. A token that holds no value is written as nothing, and a line that holds only such a token is left out.
- A plain token is escaped. A `*_html` token takes only HTML the generator makes, as the design note says. `layout` takes one of three: `doc-layout`, `doc-single`, where the page has no heading for a sidebar, and `fixed-page`, for the 404 page and the page at `/projects/`.
- `heading_html` is the page's `h1` whole, its anchor its number where it has one.
- A value of several lines stands alone on its token's line, and is indented as that line is, so that the page reads as its template does; a fragment's last line feed is dropped. A `<pre>`'s body is written as it is, from the line's start.
- A module's name, in a list, in its page's `h1` and in its declarations' headings, takes a `<wbr>` after each dot, so that it breaks there first.
- A link names a directory by its own form, `/guide/`. `stylesheet`, `script` and `icons` are the files' names with their digests, `/assets/js/site.3f9a2c1e.js`, and the script finds the icons' name on its own element, `data-icons`.
- `origin` is the site's, `https://ernest-lang.org`, under which the head names the image a shared link shows.
- An icon is a `<use>` of its symbol in the icons' file, `{{icons}}#copy`. The generator gathers the file from `site/root/assets/img/icons/`, a symbol for each icon by its file's name, with the icon's `viewBox` and `fill` and its children as they are. The stylesheet's `.icon` gives the icon its line and its size.
- A package's icon is its image under `site/root/assets/img/packages/`, named by its project, `ernest-epx.png`, which the root copies as it stands; `package.html` shows it at 2.5rem square, 40 pixels at the browser's default font size.
- Every internal link of a page, a template's among them, leads to a page, an anchor, an asset or an icon the site holds. Otherwise the generator refuses the site, naming the link and its page.
- `shell.html` holds the server's five limits, each in a span whose `data-limit` names it as the server's client answers it: `lifetime`, `warning`, `mostAtOnce`, `starts.count` or `starts.within`. The span holds a word that reads without a number, `a while`. The script writes the number in its place, a time spoken and a count in digits.
- No control the script works stands in a template: the panel, its buttons, a block's tools and a package's Copy are the script's, and `data-shell` and `data-entry` mark what the generator decided. A block that `site/unrunnable.md` lists, by its page's address and its first line, a bare shell cannot run, and has none.
