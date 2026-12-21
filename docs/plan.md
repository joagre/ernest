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

Once items 329 to 335 close, the release review's effort is decided with the user, and
0.16.0 is released. The session then writes a message for each project's session, which the
user carries to it, and ernest-lang.org is deployed on 0.16.0 once every project has released
on it.

- **325. A module named by its last segment**, built (the log's *A Module Named by Its Last
  Segment* and its builds' entries after it, the last *`use` in the Editor, the Site and the
  Guide, Built*); the sweep that gives the repository's Ernest its `use`s is item 328.

- **326. No line break decides what code means**, built (the log's *No Line Break Decides
  What Code Means* and its builds' entries after it, the last *No Line Break's Examples,
  Built*). The projects adopt `//!` in their own sessions once 0.16.0 is out.

- **327. The tracker's open issues, 106 to 117**, read and decided (the log's *`ern format`
  Holds Its Floor, and Its Check Says Why* and the five entries after it). The verdicts
  that build are items 330 to 335. Every issue open on the tracker is answered in 0.16.0,
  the user's word of 2026-12-20.

- **328. The repository's Ernest writes its `use`s**, built (the log's *The Repository's
  `use`s, Built*). The projects adopt it in their own sessions once 0.16.0 is out.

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

- **330. `ern format` holds its floor, and its check says why** (the log's *`ern format`
  Holds Its Floor, and Its Check Says Why*; issues 106 and 107). `ern format`, started in
  a root package, refuses an `ern` earlier than the manifest's `ernest` and reads nothing
  else of it. `--check` writes each module not in the layout on standard error, `ern
  format: src/main.ern: not in the layout; ern format src/main.ern lays it out`, and
  nothing on standard output. §11.6 and §11.9 change first. One agent's build, committed
  on `make test`. Waits for nothing.

- **331. `Json`'s errors name what the text holds** (the log's *`Json`'s Errors Name What
  the Text Holds*; issues 108, 111 and 112). A number the host cannot hold is quoted as
  the text writes it. `UnexpectedCharacter(character : Char, at)` replaces
  `UnexpectedByte`, and `errorText` writes the character by `Io.show`. `RepeatedMember`
  gains the position of the object's `{`, found by decoding the text's prefixes where a
  repeat is refused. A byte-order mark at the text's start is passed over. Appendix G.6
  changes first. One agent's build, committed on `make test`. Waits for nothing.

- **332. A linked checkout, and an option kept from before an install** (the log's *A
  Linked Checkout, and an Option Kept From Before an Install*; issues 109, 110 and 115).
  The guide's §9.6 gains a paragraph on a checkout linked under `lib`, written by the
  session. §11.9's refusal of a link at another version ends `; the entry says 0.3.0 to
  build the link`. The refusal of a module at a package's namespace names leaving out the
  `--load-path` that gave its root, first. §11.9 changes first. One agent's build,
  committed on `make test`. Waits for nothing.

- **333. A failed `on_load` is reported once** (the log's *A Failed `on_load` Is Reported
  Once*; issues 113 and 117). The job's logger filter writes a module's `on_load` warning
  once in a run, and drops the crash report of the process that ran the function. §11 and
  §12.3 change first. One agent's build, committed on `make test`. Waits for nothing.

- **334. The shell names the floor among its causes** (the log's *The Shell Names the
  Floor Among Its Causes*; issue 114). `ern shell: the peer srv is unreachable, or refused
  this node's key or its floor`. §11.2's attached shell changes first, and the deployment
  guide's section 2.2 and its table of messages with it. Waits for nothing.

- **335. `NotFound` reads `no such file or directory`** (the log's *`NotFound` Reads `no
  such file or directory`*; issue 116). Appendix E.1 changes first, then `Io.errorText`
  and every page, example and test that shows the words. Waits for nothing.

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
