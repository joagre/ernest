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
  §11.5's table, §11.6 and the shell's **Inputs** and **Editing**.

  The code is built in three builds, each one agent's from the report's sentences and
  committed on `make test`. They run one after another, since each changes the parser.

  1. **The words and the helps**, built (the log's *No Line Break's Words and Helps,
     Built*).
  2. **Doc blocks**, built (the log's *No Line Break's Doc Blocks, Built*).
  3. **Examples**, built (the log's *An Example's Seam and Its Refusals* and *No Line
     Break's Examples, Built*).

  Then the guide and the documents that name the two rules of a line break or the
  thirteen reserved words, and `CHANGES.md`'s lines for 0.16.0: the four words reserved
  again, a field named `type` among what that refuses, `//!`, an example read by its
  tokens, its case's line writing every help, and the helps of a missing `;`. `make test-full` closes
  the item. The projects adopt `//!` in their own sessions once 0.16.0 is out.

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

- **329. The known issues' report sentences and texts** (the log's *The Known Issues' Batch,
  Item 329*). Twelve lines of `docs/known_issues.md` whose kind has its way out (the log's
  *What Becomes of a Known Issue*). Nine where the report is silent or promises more than
  the code does: which of two declaration errors is reported (§11.5); a library's request
  to the caller's own process (§6.6); `NotLoaded` where a peer lacks several things
  (§8.7); `ern config --peer-dir` on port 0 (§11.3); `Tcp.listenTls` given two bad files
  (E.18); `Fs.close` of an adapted address that is no open file (E.17); the shell's line
  for an owner that bound several names (§11.2); a linked checkout's `build` (§11.9); and
  `ern install` passing over a file whose mode it cannot change (§11.9). Three texts that
  mislead: `ern_parser:describe/1`'s words, the refusal after a downgrade, and
  `Json.errorText` of a byte outside 0 to 255.

  Each line is read against the code first, and one no longer true goes. The report then
  states what the code does, a narrower promise before a fix, read cold once. One agent's
  build mends the texts and makes any fix, committed on `make test`, and each line leaves
  the known issues in the commit that answers it. A new text goes to the user first.
  Waits for nothing.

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
