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

**Ernest 0.15.0 is the last release**, of 2026-12-20, and the checkout works toward 0.16.0.
The tag is `v0.15.0` at `0871f5c1`, published on GitHub with its archive (the log's *Ernest
0.15.0*). ernest-lang.org runs on it, with ernest-httpd 0.6.0 (the log's *The Site on Ernest
0.15.0*). Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the log's
*Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, before 0.14.1 as it stood at `40e1dfad`,
before 0.14.2 as it stood at `06517cf9`, and before 0.15.0 as it stood at `4c10fbde`.

---

## Milestone 0.16.0 (`use`, no line break in code, and the tracker's open issues)

- **325. A module named by its last segment**, built (the log's *A Module Named by Its Last
  Segment* and its builds' entries after it, the last *`use` in the Editor, the Site and the
  Guide, Built*); the sweep that gives the repository's Ernest its `use`s is item 328.

- **326. No line break decides what code means** (the log's *No Line Break Decides What Code
  Means* and *No Line Break's Sentences, Read Cold*). The report states it, read cold once:
  §2.1, §2.2, §2.4, Appendix A, §11.2's paragraphs on an example, §11.4, four rows of
  §11.5's table, §11.6 and the shell's **Inputs** and **Editing**. Since that commit
  `make test` fails in `test-grammar`, which holds the code to §2.4 and Appendix A, until the
  first build is in.

  The code is left, in three builds, each one agent's from the report's sentences and
  committed on `make test`. They run one after another, since each changes the parser.

  1. **The words and the helps.** The lexer reserves `type`, `export`, `abstract` and
     `foreign` again. The parser loses the two rules of a line break and chooses the four
     helps of §11.5 by the tokens. The formatter, the shell's reading of an input's first
     token, the Emacs mode, the site's highlighter, the grammar test and the program
     generator follow, and the catalog of diagnostics shows the refusals as they read then.
     `Enter` at the prompt still runs an input whose last token is a `.`.
  2. **Doc blocks.** A module's documentation is its `//!` lines, and `///` lines with no
     token between them are one doc block whatever blank lines stand among them (§2.2):
     the lexer, the parser, `ern doc`, the shell's `:doc`, the Emacs mode and the site's
     highlighter. `ern format` lays a doc block out as §11.6 says, a comment above it one
     blank line apart, and `make format` then moves the repository's Ernest. The build
     writes the repository's 51 module docs again, which no formatter does, with
     `docs/module_doc_template.md` and the guide's and the style guide's sentences on a
     module's doc block.
  3. **Examples.** `ern test` reads an example as §11.2 says, its `use`s and declarations
     and then its body, by its tokens. A `use` that an exported declaration's example
     writes after its first declaration has the parser's help on its case's line. At the
     prompt, the refusal of what follows an input's `use`s lists no `let`.

  Then the guide and the documents that name the two rules of a line break or the
  thirteen reserved words, and `CHANGES.md`'s lines for 0.16.0: the four words reserved
  again, a field named `type` among what that refuses, and `//!`. `make test-full` closes
  the item. The projects adopt `//!` in their own sessions once 0.16.0 is out.

  To decide with the user: whether the parser's refusal at a module's head and at the start
  of an input, where a `use` may stand, names it, ``expected a `use` or a declaration
  (`export`, ...)``, where it lists the declarations alone (the log's *`use` in the Editor,
  the Site and the Guide, Built*). Built with the first build where it is taken.

- **327. The tracker's open issues**, 106 to 117, filed 2026-12-20. Every issue open on the
  tracker is answered in 0.16.0, the user's word of 2026-12-20. Each is read as
  `docs/clean_room.md`'s *The reading here* says, and each verdict that builds becomes an
  item of this milestone. A verdict that drops an issue goes to the user first. Waits for
  nothing.

- **328. The repository's Ernest writes its `use`s** (the log's *A Module Named by Its Last
  Segment*). Every Ernest file of the repository, and every Ernest example in a document,
  writes a `use` for a nested module that it names at more than one site, as
  `guide/style.md` says, the user's word of 2026-12-20. One agent's build, committed on
  `make test`. The projects adopt it in their own sessions once 0.16.0 is out. Waits for
  item 326, which rewrites the heads and the examples this item writes in, so that each is
  written once.

---

## Milestone 0.17.0 (the map's square)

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
  own recursion; item 303 made `partition`, `splitWhile` and `tryMap` loops. Neither closes the square, and each is weighed against E.0 rule 1 and
  against keeping no code only for speed.
