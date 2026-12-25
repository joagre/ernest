# Plan

What will be built, and in what order. Why anything is the way it is belongs to
[`log/`](log/README.md), what the language is to the report in [`report/`](../report/), what
is done to [`history.md`](history.md), how the code is arranged to
[`architecture.md`](architecture.md), and the commands to [`development.md`](development.md).

Read "Where we are" first, then the milestones to come, in order. A milestone is named by the
release it ends with. A gap stands in the milestone whose item closes it, a defect of OTP's in
[`otp_bugs.md`](otp_bugs.md), a corner that only a built program meets in
[`known_issues.md`](known_issues.md), and a feature declined in a dated entry of the log; nothing
stands between.

An item stands here while it is to be built or decided. Once built it is one line, which names
its log entry, until its release closes it, and what it changes for a user is a line of
[`CHANGES.md`](../CHANGES.md)'s section for the release, written by its build. A closed item
leaves the plan, and the milestone's row in [`history.md`](history.md) names the log's entries.
An item says what it is, what is left of it and what it waits for, with a pointer to the log
entry that decided it; how it came to be is the log's.

---

## Where we are

**Ernest 0.16.0 is the last release published**, of 2026-12-23. The tag is `v0.16.0` at
`c90eab05`, published on GitHub with its archive (the log's *Ernest 0.16.0*). ernest-lang.org
runs on 0.16.0 with ernest-httpd 0.7.0, its packages' pages those of each project's release on
0.16.0 (the log's *The Site on Ernest 0.16.0*).

Ernest 0.16.1 is tagged, `v0.16.1` at `50d1d28c`, its archive written and tried (the log's
*Ernest 0.16.1 Tagged*), and the checkout works toward 0.17.0. Once it is published, the
milestone's items leave the plan, `history.md` gains its rows, and `docs/findings.md` is
removed. Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the log's
*Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, before 0.14.1 as it stood at `40e1dfad`,
before 0.14.2 as it stood at `06517cf9`, before 0.15.0 as it stood at `4c10fbde`, and
before 0.16.0 as it stood at `dd77f6de`.

---

## Milestone 0.16.1 (a patch of what the first programs on 0.16.0 met)

A patch changes no library's listing, no type of the standard library's, the form's version
or the protocol's, since two patches of one minor connect (§12.5; the log's *A Patch
Release, 0.16.1, Planned*). An item of 0.17.0 that changes one waits for 0.16.1's tag.
`CHANGES.md`'s section for 0.16.1 is held to 35 words a sentence before the tag, as item 373
holds each later one.

- **351. A fault line names its process**, built (the log's *A Fault Line Names Its Process,
  Built*).

- **352. A name too long reads in the host's words**, built (the log's *A Name Too Long
  Reads in the Host's Words, Built*).

- **353. An unknown `X.toT` names `T.fromX`**, built (the log's *A Conversion's Help Both
  Ways, Built*).

- **357. A help that names a `use` that does not hold**, built (the log's *A Help Writes a
  `use` That Holds, Built*).

- **358. A doc example's sites for a `use`**, built (the log's *A Doc Example Counts Its Own
  Sites, Built*).

- **359. A package written for an earlier `ern` names its remedy**, built (the log's *A
  Package Written for an Earlier `ern` Names Its Remedy, Built*).

- **360. A package's manual page names the package**, built (the log's *A Package's Manual
  Page Names the Package, Built*).

- **361. A repeated member's own place**, built (the log's *A Repeated Member's Own Place,
  Built*).

- **362. The help for a type its module's `use` does not reach**, built (the log's *The Help
  for a Type a `use`'s Module Shares, Built*).

- **364. A load path's module that a library hides**, built (the log's *A Load Path's Module
  That a Library Hides, Built*).

- **365. The installed packages, named**, built (the log's *The Installed Packages, Named,
  Built*).

- **368. `Bytes.slice` and the load path's options in the guide**, built (the log's
  *`Bytes.slice` and the Load Path's Options in the Guide, Built*).

- **369. An encrypted key's block that does not decode, in E.18's words**, built (the log's
  *An Encrypted Key's Block That Does Not Decode, Built*).

- **370. A list of lists joined, helped**, built (the log's *A List of Lists Joined, Helped,
  Built*).

- **371. A manifest earlier than a package it names**, built (the log's *A Manifest Earlier
  Than a Package It Names, Built*).

- **372. An installed package a root package does not read, said**, built (the log's *An
  Installed Package a Package Does Not Read, Built*).

- **374. A `foreign fn` whose module's name holds a control character** (issue 141, the log's
  *The Projects' Issues 140 to 145, Planned*). An implementation whose module is written with
  Erlang's escape, `"'a\\nb':module_info/0"`, passes the checker, and `ern build` ends in an
  internal error with status 70, since the host's compiler refuses a control character in a
  module's name, its own or a call's, and so does one above U+00FF. One in the function's name
  builds. Decided with the user (the log's *The Review of 0.16.1's Lines, Decided*): §8.4 names
  the characters a module's name holds, and another is `malformed-implementation`. Built, with
  the name the host refuses as blank (the log's *A Module's Name the Host Takes, Built*).

- **376. A format character that `Io.show` writes bare** (issue 142), built (the log's *A
  Format Character Is Escaped, Built*), but in the shell's Ernest, which waits for item 380.

- **377. A root package's application named by its checkout** (issue 143, the log's *The
  Projects' Issues 140 to 145, Planned*). The host names the root package's `ebin`'s application
  by its directory up to the first `-` (§11.9), so in a checkout named `ernest-matrix`
  `code:priv_dir(matrix)` answers `bad_name` and the package's native code does not load, though
  the `ebin` holds `matrix.app`. Decided with the user (the log's *A Root Package's Application
  Keeps the Host's Name, Decided*): §11.9's rule stands, the host's, and `--libs-dir erl` or a
  clone named for the package mends it. No code changes; the issue is answered at the release.

- **379. A table directly under a paragraph's line** (issue 145, the log's *The Projects' Issues
  140 to 145, Planned*). `Markdown.parse` begins a table only after a blank line or another
  block (G.2), so a table under a paragraph's line is the paragraph's text, where GitHub draws a
  table; a tool written in Ernest that checks documents read on GitHub meets it. Decided with
  the user (the log's *A Table Under a Paragraph's Line, Decided*): a paragraph's line that a
  delimiter row follows begins a table, as in GitHub's (G.2). Built (the log's *A Table Under
  a Paragraph's Line, Built*).

- **The release review** (`docs/reviews/release.md` for a patch, the log's *The Review of 0.16.1's
  Lines, Decided*). K, C, S and W read `19118709`, and their lines stand in `docs/findings.md`,
  each decided. The code's fixes are built (the log's *The Review of 0.16.1's Fixes, Built*),
  and so are the round's and the second round's (the log's *The Second Round of 0.16.1's
  Review, Built*). The checks of step 2 passed over them, and 0.16.1 is tagged. Its
  publication, the issues it answers, the projects' messages and the deploy of the site and
  the image wait for the user's word.

---

## Milestone 0.17.0 (the projects' issues and the developer documents)

- **373. The developer documents' sentences** (the log's *The Developer Documents' Sentences,
  Planned*). Of the tracked documents' sentences, 2,294 pass 35 words, where the test of
  `docs/writing.md`'s ceiling reads only a first reader's pages and the module pages: 976 in
  the report, which keeps its own measure, 264 in `CHANGES.md`, and about 1,050 in the
  developer documents, 439 of them in `docs/design/`. Each tracked Markdown file but the
  report, the log, the proposals and `CHANGES.md`'s released sections is rewritten where a
  sentence breaks *Sentences*, a family of documents to an agent and each diff read back
  against the code it describes, and joins the test's list once it passes. First in 0.17.0.

- **354. A shown constructor's whole name** (issue 121, the log's *The Issues of ernest-httpd's
  0.7.0 Review, Planned* and *A Shown Constructor's Whole Name, Decided*). `Io.show` writes a
  constructor whole, which §4.2 refuses under a `use` of its module or in a module nested under
  its namespace. §4.2 accepts a qualified name in its shortest resolving form or whole from the
  root, and refuses a form between, and E.1 names where a `use` or a namespace gives the whole
  name's first segment to another module. To discuss with the user again before §4.2's
  sentence is written: the rule accepts a module's own names whole, `Geo.Vec` in `geo.ern`,
  and the prelude's, `Prelude.Some`, refused now, and the guide's style then settles which form
  a file writes. The sentence is read cold once, after 0.16.1's tag.

- **356. A TLS listener's own file, told apart** (issue 123, the log's *The Issues of
  ernest-httpd's 0.7.0 Review, Planned*). A refused key or certificate reaches each socket's
  first read as `Other` with the file's words, as a stranger's failed handshake does (item
  346). To decide with the user whether the listener's owner gets a value of its own for it.

- **363. A `use` reaches the type of its target's name** (issue 126, the log's *A `use` Reaches
  the Type of Its Target's Name, Decided*). A `use` whose target shares its namespace with a
  type reaches that type in a type's place, so `use Epx.Window` lets `Window` name `Epx.Window`
  there. §4.2's sentence is written first, with where a type of that name already in scope
  stands, and read cold once. Its build reads the type's module, which closes the known issue
  of item 362's help. It waits for 0.16.1's tag.

- **366. A fault's cause tested, not matched whole** (issue 133, the log's *The Issues of
  ernest-libsodium's 0.2.0 Review, Planned*). `Test.faults` compares the whole cause, and a
  foreign function's fault carries the host's term, a C file and line the binding's next pin
  moves. To decide with the user whether `Test` gains a form that takes a test of the cause.

- **367. A test vector in hexadecimal** (issue 134, the log's *The Issues of ernest-libsodium's
  0.2.0 Review, Planned*). A vector printed in hexadecimal goes through `Bytes.fromHex` and a
  helper that faults on `None`, since no literal of bytes is written so and `Option.expect`
  stays out. To decide with the user between a literal of bytes in hexadecimal, a change of the
  grammar, and a guide's word on the form a vector takes, which 0.16.1 could hold.

- **375. A package's version for a build between releases** (issue 140, the log's *The
  Projects' Issues 140 to 145, Planned*). A package's `VERSION` is three numbers (§11.9), so a
  checkout between releases keeps the last release's number, and an archive or an installation
  made there holds other code under that release's name; only the digest tells the two apart. A
  dependent refuses `0.7.0-dev` in a linked package's `VERSION` and in its entry, where the
  package builds itself with it. `ern` marks its own such builds (§11.7). To decide with the user:
  a form for such a version, which a dependent's entry names or refuses in words, or §11.9's
  sentence that such a build carries the last release's number.

- **380. `Char.isFormat`** (the log's *A Format Character Is Escaped, Built*). §11 escapes a
  format character in each notation a job writes, and the shell's Ernest decides its own two
  escapes, `Refusal.controlFree`'s `\xHH` and `shell.ern`'s escape of a fault's cause and of what
  is typed, by `Char.isControl` and §2.1's bidirectional controls, and the session's Erlang holds
  `shell.ern`'s rule in `ern_shell:escaped/1` for the refusals it writes. So the shell,
  `ern unpack`, `ern install` and `ern uninstall` write a format character as itself. `Char` has a
  test for each major category but Other, and none for Cf: a gap in the library, decided with the
  user. To build after 0.16.1's tag: `Char.isFormat` (E.6), the shell's two escapes take it, and
  `ern_shell:escaped/1` takes `ern_literal:is_escaped/1`.

- **378. A reader of a module's doc blocks** (issue 144, the log's *The Projects' Issues 140 to
  145, Planned*). ernest-template's `tools/docs.ern` checks each doc block's sentences, so it
  reads a module's doc blocks by its lines, with a reader of §2.2 of its own. It parts from the
  lexer at a block comment between two `///` runs, which `ern doc` joins into one block. The
  `.erc` holds the blocks in its `Docs` chunk (§11.1), and no function of the library reads them.
  To decide with the user whether the library gains a function that gives each block with its
  kind, its declaration and its line, and in which module.

---

## Milestone 0.18.0 (the map's square)

- **167. The map's square** (the log's *The Raise's Walk Reported* and *The Sentence Alone
  for the Square*). A raise reads a recursion beneath it whole, OTP's defect
  (`docs/otp_bugs.md`, report 28, not filed), so `List.map` over 80,000 texts that `String.toInt`
  refuses takes 2.7 seconds, against 5 milliseconds where each is an integer. §10 states the
  cost. Where a release of OTP that Ernest requires bounds the walk, the item closes on a
  log line.

  To decide with the user otherwise, between two mechanisms and neither. The primitives
  that answer a refusal the host raises check first, `String.toIntBase`, `Bytes.fromHex`
  and `Float.div`: a refusal then takes no raise, each conversion that succeeds pays a
  scan, and `Json.parse` and a foreign function's raise stay. Or `List`'s recursions
  become loops, which covers every raise in a function `List` calls and leaves a program's
  own recursion; item 303 made `partition`, `splitWhile` and `tryMap` loops. Neither closes
  the square, and each is weighed against E.0 rule 1 and against keeping no code only for
  speed.
