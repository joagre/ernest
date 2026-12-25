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

**Ernest 0.16.1 is the last release**, of 2026-12-25, a patch of 0.16.0, and the checkout works
toward 0.17.0. The tag is `v0.16.1` at `50d1d28c`, published on GitHub with its archive (the
log's *Ernest 0.16.1*). ernest-lang.org shows 0.16.1's site and runs 0.16.1 in the visitor's
shell, its server ernest-httpd 0.7.0 on Ernest 0.16.0, as a patch's deploy leaves it. Ernest
stays at 0.x, with no promise of stability, and 1.0 has no date (the log's *Ernest Stays at
0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, before 0.14.1 as it stood at `40e1dfad`,
before 0.14.2 as it stood at `06517cf9`, before 0.15.0 as it stood at `4c10fbde`, and
before 0.16.0 as it stood at `dd77f6de`, and before 0.16.1 as it stood at `09233b93`.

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
  a file writes. The sentence is read cold once.

- **356. A TLS listener's own file, told apart** (issue 123, the log's *The Issues of
  ernest-httpd's 0.7.0 Review, Planned*). A refused key or certificate reaches each socket's
  first read as `Other` with the file's words, as a stranger's failed handshake does (item
  346). To decide with the user whether the listener's owner gets a value of its own for it.

- **363. A `use` reaches the type of its target's name** (issue 126, the log's *A `use` Reaches
  the Type of Its Target's Name, Decided*). A `use` whose target shares its namespace with a
  type reaches that type in a type's place, so `use Epx.Window` lets `Window` name `Epx.Window`
  there. §4.2's sentence is written first, with where a type of that name already in scope
  stands, and read cold once. Its build reads the type's module, which closes the known issue
  of item 362's help.

- **366. A fault's cause tested, not matched whole** (issue 133, the log's *The Issues of
  ernest-libsodium's 0.2.0 Review, Planned*). `Test.faults` compares the whole cause, and a
  foreign function's fault carries the host's term, a C file and line the binding's next pin
  moves. To decide with the user whether `Test` gains a form that takes a test of the cause.

- **367. A test vector in hexadecimal** (issue 134, the log's *The Issues of ernest-libsodium's
  0.2.0 Review, Planned*). A vector printed in hexadecimal goes through `Bytes.fromHex` and a
  helper that faults on `None`, since no literal of bytes is written so and `Option.expect`
  stays out. To decide with the user between a literal of bytes in hexadecimal, a change of the
  grammar, and a guide's word on the form a vector takes.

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
  user. To build: `Char.isFormat` (E.6), the shell's two escapes take it, and
  `ern_shell:escaped/1` takes `ern_literal:is_escaped/1`.

- **378. A reader of a module's doc blocks** (issue 144, the log's *The Projects' Issues 140 to
  145, Planned*). ernest-template's `tools/docs.ern` checks each doc block's sentences, so it
  reads a module's doc blocks by its lines, with a reader of §2.2 of its own. It parts from the
  lexer at a block comment between two `///` runs, which `ern doc` joins into one block. The
  `.erc` holds the blocks in its `Docs` chunk (§11.1), and no function of the library reads them.
  To decide with the user whether the library gains a function that gives each block with its
  kind, its declaration and its line, and in which module.

- **381. A name too long matched by its type** (issue 146, the log's *A Name Too Long Matched
  by Its Type, Decided*). 0.16.1 answers a name longer than the host holds with
  `Other("file name too long")`, so a program that tells it apart matches the host's words,
  and ernest-httpd 0.7.0 answers 500 where it answered 404. E.1's `Io.Error` gains
  `NameTooLong`, whose `Io.errorText` is `file name too long`, and E.17 says `Fs` answers it;
  `Code.load` and `Os.start` answer it through the same mapping. The report's sentences are
  written first.

- **382. A failed build's release line across a minor** (the log's *A Failed Build's Release
  Line Across a Minor, Decided*). §11.9 writes a line where a module does not compile and its
  package's `ernest` names a release earlier than the running `ern`'s. So under 0.16.1 every
  failed build of a project whose manifest names 0.16.0, the template's among them, ends
  `ern build: package.conf: written for ern 0.16.0, and this is ern 0.16.1`, an unlikely cause.
  The line, the root package's and a named or an installed package's, is written only where
  the `ernest` names an earlier minor, by its first two numbers. §11.9's sentence is written
  first.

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
