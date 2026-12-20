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

- **325. A module named by its last segment** (the log's *A Module Named by Its Last
  Segment* and *The Report's Sentences for `use`*). `use Libsodium.SecretBox` at the head of
  a file makes `SecretBox.seal` name `Libsodium.SecretBox.seal`. The report states it, read
  cold: §2.2, §2.4, §4.2's **`use`**, §5.6, Appendices A and F, §11.1, §11.2, §11.5, §11.6
  and the shell's parts. What each owner gains stands in
  `docs/proposals/module_use/proposal.md`, under *What changes*. The parser and the
  formatter are built, then the resolver, the checker and the build, then the doc examples
  of §11.2, then the shell, and then the Emacs mode, the site's highlighter, the guide and
  the documents (the log's *`use` in the Parser and the Formatter, Built*, *`use` in the
  Resolver, the Checker and the Build, Built*, *`use` in the Examples, Built*, *`use` in the
  Shell, Built* and *`use` in the Editor, the Site and the Guide, Built*).

  Left is the sweep, the user's word of 2026-12-20, an agent's build committed on `make
  test`: every Ernest file of the repository, and every Ernest example in a document, writes
  a `use` for a nested module that it names at more than one site, as `guide/style.md` says.
  The projects adopt it in their own sessions once 0.16.0 is out.

  To decide with the user: whether the parser's refusal at a module's head, where a `use`
  may stand, names it, ``expected a `use` or a declaration (`export`, ...)``, where it lists
  the declarations alone.

  The item closes on `make test-full`. Waits for nothing.

- **326. No line break decides what code means** (the log's *No Line Break Decides What Code
  Means*). Ernest reads no whitespace and no line break in code, the user's word of
  2026-12-20. `type`, `export`, `abstract` and `foreign` are reserved again, by §2.4's rule
  that a word that may stand straight after an expression is reserved. Appendix A and §2.1
  lose the two rules of a line break: the token after a `.` on the `.`'s line, and a
  declaration word after an expression only as the first token of its line. `Enter` at the
  prompt still runs an input whose last token is a `.`.

  §11.2 reads an example as a module's `use`s and declarations followed by its body, which
  begins at the first statement no declaration begins, where it read the example's
  paragraphs. A `use` that an example writes after its declarations has the parser's help on
  its case's line. The helps that §11.5's table chooses by a later line read the tokens
  instead: a `use` before a type name after an expression has the help of a misplaced `use`,
  and a pattern and its `->` after a clause's body the help of a missing `|`. At the prompt,
  the refusal of what follows an input's `use`s lists no `let`, which such an input refuses,
  where `use Lib.Box 1 + 1` lists one today.

  A module's documentation is written `//!`, its lines before the module's first `use` and
  declaration, and the `///` lines before a declaration, a constructor or a field are its
  documentation whatever blank lines stand among them, so no blank line decides what a doc
  block documents. The repository's 51 module docs are written again; the projects adopt
  it in their own sessions once 0.16.0 is out.

  The report first: §2.1, §2.2, §2.4, Appendix A, §11.2's paragraphs on an example, §11.5's
  table of helps where a row reads a later line, and the shell's **Inputs** and **Editing**,
  read cold once, since the grammar changes. Then the code: the lexer's reserved words, the
  parser, the formatter, the shell's reading of an input, `ern test`'s reading of an
  example, `ern doc`, the Emacs mode and the site's highlighter, and the module docs; then
  the guide, the documents that name the two rules, and `CHANGES.md`'s line. Waits for item
  325, whose shell build changes the same reading of an input.

- **327. The tracker's open issues**, 106 to 117, filed 2026-12-20. Every issue open on the
  tracker is answered in 0.16.0, the user's word of 2026-12-20. Each is read once item 325
  closes, as `docs/clean_room.md`'s *The reading here* says, and each verdict that builds
  becomes an item of this milestone. A verdict that drops an issue goes to the user first.
  Waits for item 325.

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
