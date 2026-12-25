# Working on Ernest

For those who work on the language and its toolchain: where things are, and how to build and test them. A reader who wants to learn Ernest starts with the [guide](../guide/language.md) instead.

The report, in five files under [`report/`](../report/), is the one normative document. How work proceeds, and which document owns which fact, is in [`CLAUDE.md`](../CLAUDE.md).

## The documents

What each document is, those under `docs/` and the READMEs that stand beside the code, is listed in [`README.md`](README.md), the index of this directory.

## The layout of the repository

`src/` holds what a release ships, each directory named by its role, in Ernest or in Erlang; a part's host half stands beside its Ernest.

```
VERSION            the release the checkout works toward, read at build time, which
                   make version sets
README.md          what Ernest is and where to begin
CLAUDE.md          the working rules
Makefile           the build and the tests' targets
LICENSE, THIRD_PARTY_LICENSES  the license, and the third-party code's
ACKNOWLEDGMENTS.md the people Ernest stands on
CHANGES.md         each release's note, newest first
CONTRIBUTING.md    that Ernest takes no contributions before 1.0
SECURITY.md        how to report a security hole
report/            the report (normative), in five files: language.md, §0 to §9 and
                   Appendices A, B and F; runtime.md, §10, §12 and Appendices C and H;
                   toolchain.md, §11 but the shell's parts of §11.2; shell.md, those
                   parts; library.md, Appendices D, E and G
guide/             the guides: language.md, the language guide; deployment.md,
                   Running Ernest, the operator's; style.md, the rules a program
                   is written by; why.md, the argument for the design, its list
                   held equal to the README's; and faq.md
tour/              the tour, README.md, one program grown through eight chapters, and
                   1/ to 8/, the program as it stands at each chapter's end, which a
                   test holds equal to the document's blocks
site/              the website's own files, which tools/site.ern reads, with README.md,
                   which says what they are: templates/,
                   each page's template and its fragments, with README.md, the tokens
                   each binds; root/, the assets laid out as served, but the icons'
                   file, which the generator gathers from the icons; example.md,
                   the homepage's example, which ern_tour_tests runs on two nodes;
                   packages.md, the Packages page, its list a package a line, each
                   with its icon under root/assets/img/packages/, which a test holds
                   to its form; unrunnable.md, the blocks a bare shell cannot
                   run, which a test holds equal to what it finds; and deploy/,
                   ernest-lang.org's deployment, its files as they are installed,
                   with README.md, the operator's steps, of which the generator reads nothing
assets/            the logos, which assets/README.md lists with where each is used
docs/              every other document, which docs/README.md lists, this one and the
                   catalog of diagnostics among them
docs/proposals/    what is designed, a directory for each proposal: the proposal, the
                   reasons for it, what other systems do, and its experiments or
                   programs; never authoritative; one refused or not taken up stays
                   as a record, and a built one goes
examples/          Ernest programs written for a reader of the language, which
                   examples/README.md lists in two groups
test/              what spans the roots of src/: the integration, nodes, deployment guide,
                   tour, installation, manual pages', document, style, guide, site,
                   grammar, generated-program, shell and terminal tests; ern_harness.erl,
                   the harness of those that run nodes, shells and programs, with its
                   own tests, ern_harness_tests; the harness
                   of the loads; bench/, the benchmark's harnesses and its memory of its runs,
                   ern_last_run; the tests of the measuring machine and of that
                   memory, ern_measure_tests and ern_last_run_tests; the service
                   manager's checks; the pseudo-terminal's harness, ern_pty, which
                   runs the Ernest program of fixtures/pty/ that make builds, and the
                   watcher of a directory's changes, ern_changes.py; ern_grammar.erl, which
                   reads Appendix A; ern_repository.erl, which the document and style
                   tests read the repository through; ern_machine, ern_machine_node
                   and ern_machines, which run nodes on the machines of test/machines/,
                   with their tests, ern_machine_tests; ern_xref_tests, the host's xref
                   over the toolchain's calls; ern_browser_tests, the site's client in a
                   headless browser; and run.mk, the run's directory
                   and its home, which test/Makefile and the repository's Makefile
                   include
test/fixtures/     what the tests read: target/, the hand-written target modules;
                   programs/, the programs the tests keep: the first test programs, a
                   two-module tree, the module of docs/module_doc_template.md, the echo
                   measurement and, under private_mailbox/, the modules of a mailbox
                   type kept private; refused/, the README's refused program; outputs/
                   and emitted/, what programs of programs/ and of examples/ print, the
                   interpreter's session among it, and the Erlang they compile to;
                   site/, under tree/ the
                   documents the site's generator renders and the log it links to, each
                   at the path of the one it plays, client.js, the stub of the
                   server's client the browser test serves, and under expected/ the
                   pages it writes;
                   and bench/, input/, layout/,
                   load/, peers/, pty/, service/,
                   session/, stdin/ and terminal/, the programs and inputs tests run
test/machines/     machines.example.txt, the form of machines.txt, which is each user's
                   own and untracked: the machines that make bench-machines, make
                   bench-pick and nodes.sh start nodes on, a line each, as its comment
                   says; and nodes.sh, whose comment says its steps: check, pull, start,
                   stop and status
bin/               ern, the launcher, a POSIX sh script
src/toolchain/     the compiler, the build and the command line, a directory for each:
                   lexer, parser, formatter, checker, emitter, builder and cli, which
                   holds the vendored getopt; each its modules beside test/, and include/
                   where it has headers
src/shared/        the six modules beneath every stage and the runtime
src/nodes/         a node's configuration, carrier, gateway, exchange and arrivals, and
                   Code.load, its modules beside include/ and test/
src/runtime/       the runtime, its modules beside include/ and test/, and c_src/, the
                   helper ern_exec's C source
src/stdlib/        the standard library as Ernest source
src/libs/          the first-party libraries, each a source root whose build ends
                   every job's load path, so that a program names none: ansi, base64,
                   crypto, ets, json, markdown, which needs ansi, proxy, regex,
                   time, uri and utilization; json, uri and regex each hold their
                   shim beside their Ernest, ern_json.erl, ern_uri.erl and
                   ern_regex.erl, regex with its tests under test/
src/shell/         the shell as Ernest source under ernest/, its host half
                   ern_shell.erl, whose tests stand under test/, and README.md, which
                   guides a reader through the code; beside the shell, ern unpack's
                   Ernest, ernest/unpack.ern, over its host half ern_unpack.erl, and
                   ern install's and ern uninstall's, ernest/install.ern, over
                   ern_installation.erl
editors/emacs/     ernest-mode.el, the Emacs major mode, and its tests under test/
release/           the release archive's own files, Makefile and README.md, which
                   tools/install.sh fills with the version
.github/           ISSUE_TEMPLATE/, the three forms an issue is opened by, a defect's,
                   a feedback line's and a package's, which asks for its listing on
                   the site, and the chooser that sends a security hole to private
                   reporting, as SECURITY.md does
tools/             the programs of the build: manual.ern writes ern(1) from the
                   report's §11, for make; site.ern, with its modules in site/ beside
                   it, the website's generator, and downloads.ern, which lists the
                   packages' archives it downloads, for make site;
                   repository.ern, the tools' shared module, holds the time a file's
                   request is given, the report's files, git's output, a file's text,
                   the borrowed files and a tool's end; ern_lexemes.erl, the tools' one
                   Erlang helper, gives the site and the clones' and the words' listings
                   the tokens of the toolchain's lexer and of the host's scanner;
                   unicode_width.ern, for make unicode;
                   install.sh, with strip.escript, stages,
                   installs and archives, for make install, uninstall and release;
                   words.ern, for make paragraphs, make sentences, make comments, make
                   restated and make test-docs;
                   sizes.ern, for make sizes; clones.ern, for make clones;
                   citations.ern reads a text's citations and keys the report's
                   sections, for the site's links, documents.ern, words.ern and the
                   documents test alike;
                   documents.ern, for make lengths, citations, terms, unchecked and edits;
                   slowest.ern, for make slowest; flakes.ern, for make flakes;
                   code_path.sh writes the toolchain's code path for a tree, which
                   the Makefiles and the machines' tools take, as bin/ern gives it;
                   and version.sh, for make version
build/             build products, not in git, an installation holding what it ships:
                   toolchain/<app>/ebin/, shared/ebin/, nodes/ebin/, runtime/ebin/ and
                   shell/ebin/, the toolchain's Erlang, on the host's code path;
                   runtime/priv/, the helper; stdlib/, libs/, shell/, tools/ and man/
                   from make, with the manual pages, each library's shim beside its .erc;
                   the pages as CommonMark from make doc, each beside its .erc, and
                   their indexes in man/; each root's test/ from the tests that compile it,
                   on no job's code path; release/ from make
                   release; units/ from make units; dialyzer.plt from make dialyzer;
                   sanitize/ from make sanitize; flakes/ from make flakes; site/ and
                   site-source/ from make site; cover/ and
                   slowest/ from make cover and make slowest; checked/ from the tests
                   that record the documents' blocks they check, for make unchecked.
                   The tests under
                   test/ build beside themselves, in test/ebin/ and test/build/, as an
                   application's do
```

A module's path follows report §11.1. A file that is not a module is named with underscores, but for the Emacs mode's, which follow Emacs's convention, the logos', which `assets/README.md` lists, and the site's under `site/`, which follow the web's.

## Lists in two places

A list that lives in two places is held equal by a test where one is cheap, whose comment names both places. These are kept equal by hand, and a change to one place changes the other in its commit:

- the logo's `<picture>` block, in `assets/README.md`, the README, the release's README, the tour and the two guides that show the logo;
- the Emacs mode's tests, in `docs/design/emacs_mode.md`'s table, `editors/emacs/test/` and the Makefile's `EMACS_TESTS`;
- the stages' modules, the runtime's shims, the processes and the code table's keys in `docs/architecture.md`, against the code;
- the rows of the runtime's tables in `docs/architecture.md` and `docs/design/runtime.md`, but the names of `ern_rt`'s tables and the map's row of `ern_launch`, which a test holds;
- the frames' count in `docs/design/nodes.md`, and the frames `docs/code_glossary.md` names;
- the shell's foreign functions, in `docs/design/shell.md`'s *The foreign interface* and the shell's `foreign fn`s;
- the memory's regression tests, in `docs/memory_checks.md`;
- the first-party libraries, in this document's layout, Appendix G and the libraries' directory;
- the documents, in `docs/README.md` and this document's layout;
- this document's layout of `test/` and of `tools/`, against their files;
- the launcher's flags, in `docs/design/install.md` and `bin/ern`;
- the release review's checks, in `docs/reviews/release.md` and the Makefile's targets.

## Building

Beyond what the README's *Installing* needs, the tests need python3 and Linux: `make test` reads `/proc` and watches a pidfd, and `make test-full` watches files through inotify besides. The tests run where SIGHUP is not ignored: under `nohup`, the program a test sends it to by `ern reload` inherits the ignore, never ends, and the test times out.

`make site` needs curl and the network, which it downloads the packages' archives over. `make sanitize` needs clang, and `make test-browser` Chrome or Chromium, which it says it lacks, with the status 2, where none is found. Emacs, man, and groff or mandoc are optional: where one is missing, the tests that need it say so and are skipped. So are the Emacs mode's tests under an Emacs older than 29, since the mode needs 29.

```
make            # build the helper, with the C library's checks of its buffers and
                # descriptor sets (-D_FORTIFY_SOURCE=2), compile the toolchain's Erlang
                # into build/, each function a module or a shim exports given a spec
                # (+warn_missing_spec), then src/stdlib/, src/libs/, src/shell/ and tools/,
                # and write each manual page that is missing or older than what it is
                # made from
make beams      # the toolchain's Erlang alone
make stdlib     # the standard library alone, into build/stdlib
make libs       # each library under src/libs/, into build/libs
make shell      # the shell, against the four libraries it is compiled against
make tools      # the tools, into build/tools
make runtime-test-beams # the runtime's test modules, which other roots' tests call
make test       # build, then the unit tests of every root, the library's doc
                # examples, the document and style tests, the site's generator over
                # its fixture and over an export of HEAD, and make xref, side by side:
                # the light run, about a minute
make test-full  # build, then two phases: first the guide's tests, the Emacs mode's, the unit
                # tests, the library's, the documents', the site's, the grammar's, the typed
                # programs', the dialyzer's, which builds its PLT once, and make xref,
                # side by side;
                # then the shell's, the site's blocks in a bare shell and the six program
                # parts, one after another,
                # each running its own tests as many at once as the host has schedulers: the
                # whole suite
make test-erl   # the unit tests of every root under src/, side by side, each run from
                # the repository's root; APP=checker for one, a shim's by its library's
                # name
make test-library # the doc examples of the standard library and the libraries, with the
                # libraries' own tests and the tools', run by ern test over build/stdlib,
                # build/libs and build/tools,
                # each example a program of its own, one line where all pass, and the
                # shims' tests beside them
make test-programs # the six parts below, one after another
make test-integration # the programs compiled and run as a user runs them, the
                # signals, the streams, Os and the libraries' builds, that the
                # measuring machine reaches every function of the library, and the
                # bench's comparison of a run with the last and the release's
make test-nodes # nodes on one machine
make test-deployment # the deployment guide's commands and its deployment end to end
                # run on nodes, and the lines it quotes held to a node's
make test-tour  # the tour's programs, tour/1/ to tour/8/, and its sessions run on nodes
make test-manual # the manual pages against §11, each rendered
make test-install # the installation and the release archive, installed and run
                # where they are put; after test-manual, which it runs first,
                # since both write the manual pages
make test-docs  # the document tests, the style tests and the harness's own, after make
                # doc, whose pages they read
make paragraphs # list every prose paragraph past about a hundred words, a list item among
                # them, for its writer to read again for a turn it may hide
make comments   # list every comment block of the Erlang and the Ernest past about a hundred
                # words the same way; the style tests hold both at 150 words
make sentences  # list every sentence of the tracked documents and of the module pages past
                # 35 words, for its writer to read again, but the report's, the log's, the
                # proposals' and those of CHANGES.md's released notes; the style tests hold
                # them at 45 words
make restated   # list every run of 25 words or more that a comment block shares with a
                # section of the report, longest first, with its path, line and section;
                # for both reviews
make test-guide # the guide's examples, the report's, the README's, and the catalog of
                # diagnostics
make test-site  # the site's generator, tools/site.ern, run over its fixture, the pages it
                # writes held to test/fixtures/site/expected/, every template held to the
                # tokens site/templates/README.md lists, its check of the site's links
                # refusing one that leads nowhere, each line of site/packages.md held to
                # its form, what the files of site/deploy/ agree on with the site's, and
                # the generator run over an export of HEAD, the repository's own
                # documents with the site's files as they stand and the pages make doc
                # writes
make test-site-shell # every block the site's pages offer the shell, and every one
                # site/unrunnable.md lists, pasted into a bare ern shell under the
                # pseudo-terminal, and the file held to those that do not run; part of
                # make test-full, about 45 seconds
make test-browser # the site's client in a headless Chrome over its DevTools protocol, the
                # fixture's pages served by OTP's httpd with a stub of the server's
                # client at /shell/client.js, and the homepage
                # measured on the repository's own site; not part of make
                # test-full, a step of docs/reviews/release.md
make test-grammar # Appendix A and the lexical blocks of §2.3 and §2.5 read as data, a
                # thousand programs generated from Appendix A, parsed, laid out and given
                # as near misses, and a thousand texts of each token lexed alone;
                # ERN_SEED=n runs a failing seed again
make test-typed # well-typed programs generated, checked, compiled and run in one host,
                # each printing what an interpreter of it computes, and 400 near misses
                # of them, each refused with diagnostics of §11.5's form or run to an
                # end §7.4 names, never a raise of the toolchain or a step past its time;
                # ERN_SEED=n runs a failing seed again; a fault of the host names no
                # seed and leaves its core in test/, which gives the function it
                # faulted in through OTP's etp-commands and the generated module by
                # its FOR1 header (the log's *A Literal Binary Grown in Place*)
make test-shell # the shell's sessions and the terminal
make test-emacs # the Emacs mode's tests (docs/design/emacs_mode.md)
make load       # the loads of docs/memory_checks.md; not part of make test-full, whose
                # test-integration builds their programs and the benchmark's
make service    # a program run by the host's service manager, a user's systemd or
                # launchd: started, stopped, started again after Os.exit(1); not
                # part of make test-full
make flakes MINUTES=n
                # the flake hunt, tools/flakes.ern: build, then the nine parts make test
                # runs the emitter's, the runtime's and the command line's tests in,
                # emitter-0 to cli-2, make's FLAKE_PARTS, side by side beside LOOPS=n
                # busy loops, each part's tests round after round in one host until
                # MINUTES have passed, each round in a directory of its own under the
                # rounds' directory; each host is told its part, the records' directory,
                # the moment no round begins and the rounds' directory as
                # ERN_FLAKES_PART, ERN_FLAKES_RECORDS, ERN_FLAKES_UNTIL and
                # ERN_FLAKES_ROUNDS; each test that does not pass is named on the
                # terminal and recorded in build/flakes/<part>.txt, each round's seconds
                # in <part>.rounds, its host's standard error in <part>.err and its
                # crash dump in <part>.dump there, which the hunt removes before it
                # starts, and nothing else there; an interrupt leaves the rounds'
                # directory under TMPDIR; the program's header, the Makefile's comment
                # and src/runtime/test/ern_flakes.erl say the rest; run by hand, and
                # part of neither make test-full nor a review
make bench      # the benchmark: test/Makefile's parts in order, each a harness under
                # test/bench/ whose header says what it measures and how, its tables in
                # test/build/bench/: core, a few operations in Ernest beside the same in
                # Erlang (ern_bench, bench.txt); library, every function of the library
                # beside the host's (ern_measure, library.txt); nodes, the costs between
                # two nodes on this machine (ern_nodes_costs, nodes.txt); code, those of
                # code that crosses, on nodes it starts (ern_code_costs, code.txt);
                # spawn, Ernest's spawn, spawnMonitored and monitor beside the host's
                # (ern_spawn_costs, spawn.txt, spawn_monitored.txt and monitor.txt);
                # restarting, entering restarting beside the host's try
                # (ern_restarting_costs, restarting.txt); burst, four bursts against
                # their size (ern_burst_costs, burst.txt); foreign, the pieces of a
                # foreign call (ern_foreign_costs, foreign.txt); call, the pieces of
                # Address.call (ern_call_costs, call.txt); rules, the rows the cost
                # rules ask for that no other part has (ern_rules_costs, rules.txt);
                # language, each construct the compiler writes code for beside the plain
                # Erlang a programmer writes (ern_language_costs, language.txt); and
                # programs, three programs written twice, examples/interpreter.ern's
                # lexer, parser and evaluator among them, the twins under
                # test/fixtures/bench/ (ern_programs_costs, programs.txt); and last,
                # every row that moved by more than a fifth against the last run and
                # against the release's, in moved.txt, the library's table left out, as
                # test/Makefile's comment and ern_last_run's header say; about ten and
                # a half minutes; not part of make test-full. A row is for a number a
                # later change could move, a cost that CLAUDE.md's *What the user wants
                # of Ernest* bounds or a construct the emitter writes code for; a number
                # measured once to settle a design is the log's
make bench-<part> # one part of make bench alone, its tables alone kept and compared:
                # bench-core, bench-library, bench-nodes, bench-code, bench-spawn,
                # bench-restarting, bench-burst, bench-foreign, bench-call, bench-rules,
                # bench-language and bench-programs, bench-library comparing nothing
make bench-release # keep the tables the last runs of make bench and its parts wrote, a
                # table at a time, in test/build/bench/release/ as the release's run,
                # which every later run is compared with too, and name them; the release
                # review runs it, and so does the first run on a new machine, which is a
                # new reference and not a move; make clean removes it with the rest of
                # test/build/
make bench-machines # make bench's two node parts, nodes and code, across the machines of
                # test/machines/machines.txt, as test/Makefile's comment says; their
                # tables in test/build/bench/, nodes-machines.txt and code-machines.txt;
                # run by hand, on the user's machines alone, and not part of make test-full
make bench-pick # the push's experiment, the log's *The Numbers Across Machines*, across
                # the machines of test/machines/machines.txt, as ern_pick_costs's header
                # says; MEASURING, PEERS, INTERVALS and RUNS as test/Makefile's comment
                # says; its table in test/build/bench/pick-machines.txt, each run's lines
                # in test/build/bench/pick-machines-raw/; about 32 minutes by default; run
                # by hand, on the user's machines alone, and not part of make test-full
make doc        # write every page as CommonMark: the standard library's and the
                # prelude's to build/stdlib/ and each library's to build/libs/<name>/,
                # each with _index.md, and the indexes over them, build/man/README.md
                # and build/man/libs/README.md, which the site is generated from
make manual     # the Ernest trees and the manual pages, which make also writes: each module's in its
                # build root's man3, as build/stdlib/man3/Ernest.List.3ern, which
                # man -M build/stdlib shows, and ern(1) as build/man/ern.1, which
                # man -l shows
make install    # install under PREFIX, /usr/local by default, within DESTDIR if one
                # is given (docs/design/install.md)
make uninstall  # remove the installation under the same PREFIX and DESTDIR
make release    # write the release archive, build/release/ern-VERSION.tar.gz, which says its
                # commit after the version where the checkout is not at the release's tag
make site TAG=v0.x.y
                # write the website into build/site/ from the release TAG names: the tag
                # exported into build/site-source/, the toolchain and its pages built
                # there by make doc, the packages' archives HEAD's site/package.conf names
                # downloaded by curl, which reads the network, and unpacked, built and
                # documented there, then the tag's generator run over it, every link of
                # the site checked; it refuses a tag that holds no site/, and builds one
                # that holds no site/package.conf without the packages; TAG=HEAD, or any
                # commit, builds a site whose links to GitHub name the commit; about 30 seconds, nearly all of them
                # the export's build
make version V=x.y.z
                # set VERSION, the release the checkout works toward, and every line the
                # tests hold to it, which tools/version.sh's header lists; the next make doc writes the pages again with
                # the version (docs/reviews/release.md's *The release*)
make units      # link each unit of src/stdlib/, src/shell/ and src/libs/, its .erc,
                # into build/units/ under its module's name, which make dialyzer and
                # make xref read
make dialyzer   # Dialyzer over the toolchain and the units, with its warnings of a spec that
                # admits a return the code never gives and of a function that only
                # raises without a spec that says so; its first run builds
                # build/dialyzer.plt; part of make test-full
make xref       # the host's xref over what make dialyzer reads: every call names a
                # function this code or the host's own applications define, every call
                # between two of the toolchain's applications goes down their order,
                # and every export of the toolchain's own is called, the tests read
                # among the callers; about four seconds; part of make test
make sanitize   # the helper in C under Clang's analyzer, and the runtime's and the
                # programs' tests with it built under the sanitizers
make sections   # list the report sections no test cites: it prints only a section of a
                # milestone not yet built, which that milestone's plan item names
make coverage   # every section with how many tests cite it and its length, thinnest first
make cover      # the lines of the toolchain's own Erlang no test runs: make test-full with
                # each host's EUnit run through ern_recorder (src/runtime/test), whose
                # header and the Makefile's comment say what is recorded and listed; what
                # make test-full printed in build/cover/test-full.txt; for the full review
make slowest    # the 30 slowest tests of make test-full, by EUnit's own times, which
                # ern_recorder records the same way, each named by its function and its
                # description, a generator's tests without one summed under its function;
                # what make test-full printed in build/slowest/test-full.txt; for the
                # release review
make sizes      # each module of the Erlang under src/ and test/ and the Ernest under src/,
                # tools/, examples/ and tour/, largest first, by its lines now and at the
                # last two releases' tags, with its growth since each; for both reviews
make clones     # the code repeated, the Ernest of make sizes compared with itself and the
                # Erlang with itself, each by its lexer's tokens, a name of any name and a
                # literal of any literal, comments and Erlang's attributes left out: each
                # clone of 100 Ernest tokens or 150 Erlang ones, the longest first, with
                # its two stretches' paths and lines; for both reviews
make lengths    # each section of the guide and the tour with its words, those of its
                # blocks' text as libs/markdown reads it, a heading of the first or second
                # level with the sections under it too; for the full review
make citations  # each section of the report with the blocks of the guide and the tour
                # that cite it, each at its first line, then the sections none cites;
                # for the full review
make terms      # each term of the report's glossary, Appendix F, with its count in the
                # rest of the report, in the guide and in the tour; for the full review
make unchecked  # each code block of the report, the guide and the tour that no test's
                # record names, by its mark and its place, with the counts by mark, and
                # each test that records the blocks it checks with its count; a test
                # that checks a block records it as it runs, in build/checked/<test>.txt,
                # and tools/documents.ern's *The blocks* says when a record is read, so
                # the tests run first, each whole: a run of some of a test's cases
                # records those alone and is not found stale; for the full review
make edits      # each section of the report, the guide and the tour by the commits that
                # changed a line inside it, most first; for the full review
make golden     # rewrite test/fixtures/emitted/, the Erlang the compiler emits for each
                # program `golden_names/0` lists
make diagnostics # rewrite the outputs of docs/diagnostics.md, the errors the lexer, the
                # parser, the checker and the build give, from what ern build prints
make contents   # rewrite the contents lists of the report and the guide from their headings
make site-expected # rewrite test/fixtures/site/expected/, the pages the site's generator
                # writes from its fixture, after a change to the look or the generation
                # that is meant
make site-unrunnable # rewrite site/unrunnable.md, the blocks the site's pages offer the
                # shell that a bare shell cannot run, which the generator gives Copy
                # alone, saying what the shell answered each; test-site-shell holds it
make format     # lay out every Ernest module, and the Ernest blocks of the report and the
                # guide, as ern format does (report §11.6)
make unicode UC_SPEC=dir
                # write Terminal.width's table from Unicode's data in dir, OTP's
                # lib/stdlib/uc_spec of the host's version
make clean      # remove every build product: build/, the tests' test/build/ and test/ebin/,
                # every compiled module beside its source and every crash dump; a node's
                # .ernest/ directory, which holds a key, is left
make clean-emacs # remove Emacs backup, auto-save, and lock files
```

While a change is worked on, it runs the targets of its kind; which run a commit needs is CLAUDE.md's *The work*.

| A change to | Runs |
|---|---|
| the Erlang of one root | `make test-erl APP=<root>`, then `make test`; the parser and the formatter `make test-grammar` too, the checker and the emitter `make test-typed` |
| the runtime | `make test`, `make test-integration` |
| nodes, or the deployment guide | `make test`, `make test-nodes`, `make test-deployment` |
| the standard library, or a library under `src/libs/` | `make test-library`, then `make test`, `make test-integration` |
| the shell | `make test`, `make test-shell`, and `make test-nodes`, which runs the attached shell |
| the installation, the release, or the manual pages | `make test-install`, which runs `test-manual` first; the pages alone `make test-manual` |
| the Emacs mode | `make test-emacs` |
| the language guide, the report, the README, `docs/diagnostics.md` or `docs/module_doc_template.md` | `make test`, `make test-guide`; report Appendix A `make test-grammar` too, report §11 `make test-manual` and `make test-shell` |
| the tour, its document or a chapter's program | `make test`, which holds its blocks to its files, and `make test-tour`, which runs its sessions |
| the site's templates, its assets or its generator | `make test-site`, then `make test`; which blocks get Paste and Load `make test-site-shell` too, and the client in `site/root/assets/js/` `make test-browser` |
| a document's blocks that the site offers the shell, the guide's, Why's and the library's pages | `make test-site-shell`, and `make site-unrunnable` where a block a bare shell cannot run is meant |
| the site's build, `make site` | `make test-site`, then `make site TAG=HEAD` |
| a proposal, or any other document | `make test-docs` |
| a path `make bench` measures | the part of `make bench` that measures it, `make bench-<part>`, beside the targets of its kind |

Which programs the tests compile and run is [`architecture.md`](architecture.md)'s *Tests*.

A source whose page the site holds and that no commit holds yet, such as a new library or a new module of the standard library, fails `make test`. It fails at `ern_site_tests`' `head`, `site: git knows no commit of src/libs/regex/regex.ern`, since a page's date is its source's last commit. Such a source is committed first, every other check having passed, and the full run follows with the rest.

One root's test module runs alone as the suite runs it, each test in a process of its own, begun in the run's directory (`ern_eunit`). First its test beam and `ern_eunit`'s are built, by `make -s build/shared/test/ern_chunk_tests.beam build/runtime/test/ern_eunit.beam`. Then it runs from the repository's root: `ERN_TEST_DIR=$(mktemp -d) eval "erl -noshell $(sh tools/code_path.sh $PWD) -pa build/runtime/test -pa build/shared -pa build/shared/test -eval 'eunit:test(ern_eunit:alone([ern_chunk_tests]), [])' -s init stop"`. The code path is the one make gives a root's tests (the Makefile's `UNIT_HOST`), the root's own directory and its tests' beside it. For the shell's root, `build/shell` and `build/shell/test` stand in place of `build/shared` and `build/shared/test`.

A whole `make test-full` takes about ten minutes, so run it with its output in a file. Read the file for "timed out", for EUnit's word for a canceled test, which it spells the British way, and for "failed". The word "failed" alone is not enough, since EUnit prints `Failed: 0` beside a canceled test.

A test module under `test/` runs alone from `test/`, once `make -s -C test beams` has built it. The command is `ERN_TEST_DIR=$(mktemp -d) eval "erl -noshell $(sh ../tools/code_path.sh ..) -pa ../build/runtime/test -pa ebin -eval 'eunit:test(ern_eunit:alone([ern_measure_tests]), [])' -s init stop"`. The code path is the one `tools/code_path.sh` writes, which quotes the tree and so goes through `eval`. A module of the integration area wants `make -s -C test measured named` first, for the programs its tests run.

## Using

`bin/ern` is the toolchain, its first word the job, with long options only (report §11). Where the guide writes `ern`, this repository's `bin/` is on the `PATH`.

```
bin/ern build examples/hello.ern                  # writes examples/hello.erc
bin/ern run examples/hello.erc                    # hello, world
bin/ern build --build-root build/modules test/fixtures/programs/modules  # a tree, in dependency order
bin/ern run build/modules/main.erc                # loads net/http.erc by namespace
bin/ern build --emit-erl examples/hello.ern       # the Erlang source, for reading
bin/ern doc src/stdlib/list.ern                   # the module's documentation as CommonMark
bin/ern config --config-dir a                     # a/ with a key pair, which only dials, its key printed
bin/ern config --config-dir b --listen 127.0.0.1:8655  # b/, which listens there
bin/ern config --config-dir a --peer-dir b        # a's ernest.conf lists the node of b/
bin/ern reload --config-dir node                  # the node running from node/ reads its ernest.conf again
bin/ern stop --config-dir node                    # and ends, in order
bin/ern shell                                     # a shell over the standard library
bin/ern shell build/modules/main.erc              # a shell beside a running program
bin/ern test build/shell/ernest/shell/editor.erc  # the module's tests
bin/ern test build/libs                           # the tests of every module under it
```

A program whose source tree `app` uses a library of the toolchain's own, `Ets` or `Markdown`, names no flag for it. The build of each library under `build/libs` ends every job's load path (report §11.1, §11.2). A library of one's own is added with `--load-path`, both to build and to run:

```
bin/ern build --load-path ../mylib/build --build-root build/app app
bin/ern run --load-path ../mylib/build build/app/main.erc
```

The shell's `:help` lists its commands; the language guide §9.3 teaches the shell, report §11.2 defines it, and [`design/shell.md`](design/shell.md) says how it is built.
