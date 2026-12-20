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

The tracker's issues 106 to 117, filed 2026-12-20, are read once item 325 closes, the user's
word, as `docs/clean_room.md`'s *The reading here* says.

---

## Milestone 0.16.0 (the map's square)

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

- **325. A module named by its last segment** (the log's *A Module Named by Its Last
  Segment* and *The Report's Sentences for `use`*). `use Libsodium.SecretBox` at the head of
  a file makes `SecretBox.seal` name `Libsodium.SecretBox.seal`. The report states it, read
  cold: §2.2, §2.4, §4.2's **`use`**, §5.6, Appendices A and F, §11.1, §11.2, §11.5, §11.6
  and the shell's parts. What each owner gains stands in
  `docs/proposals/module_use/proposal.md`, under *What changes*. The parser and the
  formatter are built (the log's *`use` in the Parser and the Formatter, Built*). Left are
  five builds, an agent each, in this order, each committed on `make test`:

  1. The resolver, the checker and the build: §4.2's **`use`**, §5.6's fill, §11.1's
     dependency, what the `.erc` records and when a module is recompiled, and §11.5's
     refusals. The build writes Appendix I's rows `duplicate-use`, `use-of-declaration` and
     `use-shortens-nothing`, each with its entry of `docs/diagnostics.md`. The fixture
     `test/fixtures/programs/modules/main.ern` writes `use Net.Http`, and
     `ern_parser_tests:ast_coverage_test` no longer leaves `use` out.
  2. The examples of `ern test` and `ern doc`: §11.2.
  3. The shell: **Inputs**, **Commands**, **Printing**, **Scope**, **Loading and
     reloading** and **Completion**.
  4. The Emacs mode, the site's highlighter, the guide and the documents that *What
     changes* names, and `CHANGES.md`'s line.
  5. The sweep, on the user's word: every Ernest file of the repository, and every Ernest
     example in a document, writes a `use` for a nested module that it names at more than
     one site, as `guide/style.md` then says.

  The item closes on `make test-full`. Waits for nothing.
