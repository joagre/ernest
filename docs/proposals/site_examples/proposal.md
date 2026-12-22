# The examples on the site

Status: a proposal for item 340, written 2026-12-22 and called ready by the user the same day, each recommendation taken (the log's *The Examples on the Site, Ready*). Point 10's race is item 348, built first. Point 12, `sharded_store`, joined on the user's word the same day, and its recommendations were taken (the log's *`Peer.spawn`'s Own Example*). The log's *The Examples on the Site* and *The Claims and the Examples, Read Again* decided what the item builds. This page settles what the plan left open: the addresses and the template, `upgrade/`'s pages, what the Lines column counts and how `snake`'s picture is made. It also recommends one change to the decision, the opening comment written as the module's doc block. The probes are in [`probes/`](probes/), and the directory's README says what each shows.

## What is decided

The log owns it, and this is the short of it. One page lists the examples, from `examples/README.md`, in two tables, *Bread and butter* and *What Ernest adds*, each shortest first with a Lines column. Each program has a page: its opening comment as text, then its code. Each comment shows what its run prints, and a test holds it. `philosophers`, `mandelbrot` and `sharded_store` join *What Ernest adds*, and `lease_broker` goes. The homepage's Report door becomes Examples, "Show me programs." The footer, the tour's end, the guide's links and each section of *Why Ernest* with a whole program lead there too, and the header gets no link.

## What a reader sees

The list, at `/examples/`:

```
Examples

Complete Ernest programs, each read in one sitting. Bread and butter is
work you know, written in Ernest; What Ernest adds shows what a program
on the Erlang runtime gains from it. Each group begins with its shortest.

Bread and butter

  Program             What it is                         What it shows     Lines
  hello.ern           the smallest program               main, and a ...       2
  shout.ern           a TCP server that answers each ... a socket as a ...    58
  ...

What Ernest adds

  remote_counter.ern  a counter on a node of its own ... a service that ...   42
  ...

Run one
  ...
```

A program, at `/examples/wc.html`:

```
Examples                                       the book line, to /examples/
wc: lines, words and bytes of the files named

A command-line tool in the manner of `wc`. For each file named on the
command line it prints its lines, its words and its bytes, ...

What to look at:
- `Os.arguments` is the command line after the program's own name, ...

Run it from `examples/`, on a file of two lines:

    $ printf 'one two\nthree\n' > words.txt
    $ ern build wc.ern
    $ ern run wc.erc words.txt
    2 3 14 words.txt
    2 3 14 total

type Counts = Counts(lines : Int, words : Int, bytes : Int)    the code, Copy
...
```

## The design

1. **The addresses.** `examples/README.md` is `/examples/`, and each program's file is a page at its path, `.html` for `.ern`: `/examples/wc.html`, `/examples/upgrade/v1/counter.html`. A file the site takes from the repository keeps the repository's hierarchy, as `/man/` keeps the build's (site.md *The look*). The generator's table of the files the site shows gains both, so that a link written for GitHub leads to the page: `../examples/file_sync.ern` in the guide to `/examples/file_sync.html`, and `../examples/` to the list. The sitemap names every page.

2. **The list's page** is a document of one page, as Packages is: `page.html`, each heading anchored by its GitHub anchor. Its sidebar holds its three headings, *Bread and butter*, *What Ernest adds* and *Run one*. It stands in no room of the header. The footer's first line gains Examples, first: Examples · Questions · Deployment · Releases. Its blocks have Copy alone. Each table has four columns, Program, What it is, What it shows and Lines. Today's Guide column goes: each program's doc block cites its report sections, each a link, and a fifth column would scroll sideways on a phone.

3. **A program's page** is `page.html` laid out `doc-single`, since a doc block holds no heading for a sidebar. The book line above the heading reads Examples and leads to `/examples/`, as a package's module's page leads to its project's contents. The heading is the doc block's first line. The description is its first paragraph's first sentence, as any page's is. The body is the rest of the doc block, then the code as one `ernest` block, painted and linked as every block of the site, with Copy alone. The code runs from the first line after the doc block that is not blank to the file's end. The footer names the file and its last commit's date. There is no previous and next: the list is the way between programs.

4. **The opening comment becomes the module's doc block.** The decision read the comment as Markdown once each line's `// ` is taken off, a rule of the site's own. Written `//!`, the same lines are the module's doc block, which report §2.2 already reads as CommonMark. Since item 326 the repository's 51 module docs are written so. So the site reads the text as the language reads it, and `ern format` lays it out as a doc block. The style guide's rule that a module with a doc block has no banner for the file then holds for the examples too. A program is no library, so Appendix E.0's shape rule 6 does not bind its doc block, and §2.2 alone does; no example holds a heading, which §11.4 would limit. An indented block is no example that `ern test` runs, since only a fenced `ernest` block is. The cost is a prefix changed on each comment's lines, which the sweep below makes anyway.

   The sweep writes each doc block for both its readers, the editor's and the page's. A name or a form stands in backticks, so that a qualified one links. "Run it from `examples/`" replaces "this directory", which a page does not have. A file named in the text is a link, `[the second build](../v2/counter.ern)`, which leads to its page. Each run is an indented block, each command after `$ ` and what it prints below it, as `lease_broker`'s comment writes its runs today.

5. **What a run shows, and the test that holds it.** Each doc block shows at least one run. `ern_integration_tests:shown/2` reads a block's lines under one of its commands today, and reads `//!` lines after the build. A run that reads input takes it in its command, by a pipe or a file the block makes, so that the test runs the block's own commands. A run that counts a file never counts its own file, which changes whenever its comment does: `wc` counts a file the block writes. What differs between runs, the port the system gives `shout`, is written as the doc block names it, `PORT`, and the test reads it so. Which tests hold which runs:

   | Tests | Programs |
   |---|---|
   | `ern_integration_tests`, each from its doc block's commands | `hello`, `wc`, `word_frequency`, `interpreter`, `services`, `philosophers`, `mandelbrot` alone |
   | `ern_integration_tests`, the tests that already connect and write | `shout`, `file_sync` |
   | `ern_nodes_tests` | `remote_counter`, `upgrade/`, `mandelbrot` on two nodes, `sharded_store` on three |
   | `ern_terminal_tests` | `snake`, point 8 |

6. **`upgrade/` has two pages,** a build each: `/examples/upgrade/v1/counter.html` and `/examples/upgrade/v2/counter.html`. Each build is a program the reader builds on its own, `ern build upgrade/v1`, and each doc block links to the other. The list's row links to the first build, whose doc block says to read it first and the second after it. One page for the directory would need a heading that neither file has, and a case in the generator for a program that is a directory.

7. **The Lines column** counts the lines of the program's code block on its page, as `wc -l` counts them. They are the file's lines after its doc block and the blank lines after it, with the code's own blank lines and comments. That is what the reader scrolls through, and what a reader can check. `upgrade/` counts both files, since its row is one program, read in one sitting. A test of `ern_docs_tests` holds each number to its files, and each table's rows to rising numbers. Today's counts, which the sweep changes little:

   | *Bread and butter* | Lines | *What Ernest adds* | Lines |
   |---|---|---|---|
   | `hello.ern` | 2 | `remote_counter.ern` | 42 |
   | `shout.ern` | 58 | `mandelbrot.ern` | 53 |
   | `word_frequency.ern` | 68 | `philosophers.ern` | 76 |
   | `wc.ern` | 70 | `upgrade/`, 18 and 77 | 95 |
   | `file_sync.ern` | 188 | `sharded_store.ern` | 123 |
   | `snake.ern` | 321 | `services.ern`, before its restart monitor | 148 |
   | `interpreter.ern` | 344 | | |

8. **`snake`'s picture** is a frame the game draws, under `$ ern run snake.erc` in its doc block: a terminal of 12 rows and 40 columns, after 20 ticks, with no key pressed. The seed is fixed, `Random.seed(42)`, and the board is the window, so the frame is the same on every run. `ern_terminal_tests` holds the doc block's frame to the one the game draws under a pseudo-terminal of that size. The site shows it as it shows any run, in a console block, its frame of a terminal.

   The cost: with no key the snake runs straight, so the frame shows the game at its start, a snake of two cells, one apple and the status line. At no size from 10 to 14 rows and 40 to 72 columns does it eat within 46 ticks. A frame after a turn would show more, but a pseudo-terminal cannot fix the tick a key lands on, so no test could hold it.

9. **`philosophers`**, the dining philosophers, is [`examples/philosophers.ern`](../../../examples/philosophers.ern), 76 lines. Each fork is a process that takes no `PickUp` while it is held, since its `receive` leaves an unmatched message in the mailbox. A philosopher takes its left fork by `Address.callForever`, tells the table, and waits for the table's word before it reaches for its right. The table is `main`, which gives the word once all five hold their left fork. So every run meets the order the problem warns of, with no sleep: each right fork is held as a neighbor's left. The run, five times alike, status 1:

   ```
   $ ern run philosophers.erc
   each philosopher holds the fork on their left
   Philosophers.main faulted: deadlock
       Philosophers.eating:70
       5 processes of Philosophers.layFork:78 wait in Philosophers.held:91
       5 processes of Philosophers.seatPhilosopher:99 wait in Philosophers.dine:111 on Philosophers.layFork:78
   ```

   The table's last wait is a named loop, `eating`, and no lambda in `List.forEach`. So the trace names no line of the standard library, which would change the doc block at each change of `List`. The spawn sites are verbs, `layFork` and `seatPhilosopher`, as the style guide names a function that acts.

10. **`mandelbrot`**, rows computed on peers, is [`examples/mandelbrot.ern`](../../../examples/mandelbrot.ern), 53 lines. It prints the set as 24 rows of 72 characters. `Process.runEach` runs each row in a process of its own, all at once, and each row is a `Peer.computeAnywhere` of `row(index)`, computed here where the compute answers a `Left`. The last line says how many rows peers computed. The doc block says that each compute starts a process on the peer as `Peer.spawn` does, the row's code crossing as a spawn's does (§12.6), and links `sharded_store` for the spawn itself. Without `--config-dir` it prints the picture and `peers computed 0 of 24 rows`, twice alike. As two nodes, `a` lists `b`, which runs no program and has never seen the module. Then `a` prints `the peer b connected`, the same picture, and `peers computed 24 of 24 rows`, in 24 runs of 24.

    `main` first asks each peer how busy it is, since a telling opens no connection (the log's *Leg 4's Answers*). Guide §8.1 gives these two lines to a program that picks a peer as soon as it starts. Without them, a fresh `a` computed every row itself. The run alone is a `$` block that `ern_integration_tests` holds. The two nodes' steps stay a block of commands without `$`, since `ern config` prints a key that differs on every machine, and `ern_nodes_tests` holds what `a` prints.

    **The two lines leave a race, which no run has met.** On `b` the gateway sends its telling as `a` connects, and then answers the ask through the asker's alias. On `a` the telling goes to the gateway, which holds it when it next runs, while the answer wakes the caller. No rule orders that hold before the caller's first compute, so a compute made at once may find no utilization and run here. Forty-five runs never met it, twenty of them with every core busy, since the hold is one write and the caller first spawns 24 processes. The recommendation is that `Peer.utilization`'s answer, a fresh reading, is held as a telling is, the answer carrying the peer's interval. Then the guide's two lines hold by rule, and `ern_nodes_tests` may hold `24 of 24`. That changes Appendix E.27 and the runtime, so it is an item of its own, built before this one, once the user decides it.

11. **`lease_broker` goes.** Its client that notices a restart moves to `services`, whose `main` watches the store by `monitorRestarts` and says when it restarts. The guide's three links to it move. Guide §5.4's deadlock listing links to `philosophers`. Guide §6.5's watcher that asks the new run links to `services`. Guide §8.2's restart monitor across nodes keeps its rule and loses its program, since none of the dozen runs a monitor across nodes, and `test/fixtures/peers/desk.ern` holds the rule. `ern_guide_tests` runs `philosophers` for guide §5.4's listing, and `ern_nodes_tests`' `lease_broker_test_` goes, the desk's tests holding a restart monitor across nodes.

12. **`sharded_store`**, a store spread over bare peers by `Peer.spawn`, is [`examples/sharded_store.ern`](../../../examples/sharded_store.ern), 123 lines. It is the whole program behind *Why Ernest*'s first fragment, `Peer.spawn("foo", fn() = count(0), 5000)`. It shows what a compute cannot: a process that lives on a peer that never saw its code, keeps state there, and takes many messages after one spawn.

    `main` starts one shard on each peer that `Peer.peers()` names, by `Peer.spawnMonitored`. A shard is a `receive` loop over a `Map(String, String)`. It monitors the store and ends with it, since a process spawned on a peer belongs to no one: without the monitor, each run left a shard on each bare node (guide §8.2). A key's shard is the sum of the key's UTF-8 bytes, modulo the count of shards: the program's own rule, one line, since the library hashes no value and a key's placement is the program's to choose. The commands are `put KEY VALUE` and `get KEY`, on standard input as `services` takes its own. Each is an `Address.call` to the key's shard, which crosses to the peer as any call does, and `put` says which peer the key went to.

    A peer that cannot be reached at the start is said, `no shard on c: unreachable`, and the store runs on the shards it has. A node that lists no peer, or reaches none, says so on standard error and ends with status 1, as `wc` ends for a file it cannot read. `main`'s mailbox takes both the commands, from a process that reads standard input, and the shards' `Down`s, so the program says a loss as it comes, with the `Down`'s reason. A later `put` or `get` of a key on that shard says the key went with its peer.

    The run is three nodes. `a` runs the program and lists `b` and `c`, which run no program and have never seen the module. As for `mandelbrot`'s two nodes, the steps are a block of commands without `$`, since `ern config` prints a key that differs on every machine. `ern_nodes_tests` holds what `a` prints: where each key went, a `get` from each peer, and, once the test stops `c`, the loss and a `get` of a key that was on `c`. The rule fixes each key's shard: `apple` and `pear` fall to `b`, `lime` and `grape` to `c`.

    The doc block stops `c` by `C-c` in its terminal, the host's interrupt, which ends a program at once (§8.6). So `a` finds a loss: the program prints `the shard on c is lost: Unreachable`, and the node writes `the peer c was lost: it closed`. `ern stop` ends a node in order and would give `ProgramEnd`; the doc block names both. Ten runs of each printed the same standard output. The loss's two lines, one on each stream, came in either order, so the block shows standard output and names the node's line in its text.

## What was weighed and not taken

- **The comment kept as `//`**, read by the site's own rule. The language already has a block of CommonMark at a module's head, and a second reading would differ from it at the first edge case.
- **One page for `upgrade/`**, point 6.
- **Lines without the blank lines, or without the comments.** The page shows both, and the reader reads both.
- **An image of `snake`.** A screenshot is a binary file that no test holds, and it would show a terminal's font and colors that are not the site's.
- **A Load on a program's page.** Most programs take arguments, input, a terminal or a second node, which the panel's shell does not give. A program's run is its doc block's to show.
- **Previous and next between programs.** The two tables are the order, and a reader chooses from them.

## What a first user meets

- On GitHub the list and the files read as before: the README's links lead to the files, and each file opens with its doc block.
- On the site a program's page is reached from the homepage's door, the footer, the guide, *Why Ernest* and the tour's end. Its names link to the library, its citations to the report, and its runs show what it prints.
- An installation's `share/doc/ernest/examples/` holds `philosophers.ern`, `mandelbrot.ern` and `sharded_store.ern`, and no `lease_broker.ern`.

## What each owner gains

| Owner | What it gains |
|---|---|
| `docs/design/site.md` | *The root*'s two rows; *The homepage*'s Examples door; *Every page*'s footer; *Links*, where `examples/` is shown, so its example of a directory on GitHub changes; *The generation*, where `page.html` serves the examples' pages; *The documents*' row "Show me programs" |
| `site/templates/` | `home.html`'s door, `base.html`'s footer, and the README's rows for `page.html` and `book.html` |
| `tools/site/` | a module for the examples' pages, and two rows of the links' table of shown files |
| `test/fixtures/site/` | a tree's `examples/` with its README, a program and a directory of two builds, and their expected pages |
| `examples/` | the README's two tables; each file's head as `//!`, swept, with its runs; `services`' restart monitor; `philosophers`, `mandelbrot` and `sharded_store`; no `lease_broker` |
| `guide/language.md`, `guide/why.md`, `tour/README.md` | §5.4's, §6.5's and §8.2's links; *Why Ernest*'s "A whole program:" links, as *The Claims and the Examples, Read Again* names them, and `sharded_store` for code that travels; the tour's last sentence |
| the tests | `shown/2` and `ern_style_tests:quoted/2` read `//!` lines; the runs of point 5; the Lines of point 7; the guide's deadlock text from `philosophers`; `lease_broker`'s tests gone |
| `docs/architecture.md` | *The site's generator*'s line for the examples' module |
| `CHANGES.md` | the site's examples, the three programs, and `lease_broker` gone |

The report is untouched by this item, since it names no example. Point 10's recommendation, if taken, changes Appendix E.27 in an item of its own.
