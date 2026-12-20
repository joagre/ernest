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

**Ernest 0.14.2 is the last release**, of 2026-12-15, a patch of 0.14.0 after 0.14.1, and the
checkout works toward 0.15.0. The tag is `v0.14.2` at `a3b6cb1a`, published on GitHub with
its archive (the log's *Ernest 0.14.2*). It went out with no post of its own.
ernest-lang.org runs on it, with ernest-httpd 0.5.1 (the log's *The Site on Ernest
0.14.2*). Milestone 0.15.0 follows. Ernest stays at 0.x, with no promise of stability, and
1.0 has no date (the log's *Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, before 0.14.1 as it stood at `40e1dfad`, and
before 0.14.2 as it stood at `06517cf9`.

---

## Milestone 0.15.0 (a block's functions, lines from a socket and error codes)

0.15.0 is released when ernest-libsodium is ready for its first release, which builds on it
for its examples that expect a refusal (the log's *0.15.0 Waits for ernest-libsodium*).

- **276. `Json.errorText`**, built (the log's *`Json.errorText`*); issue 77 closes with
  0.15.0.

- **318. A build of nothing says so**, built (the log's *A Build of Nothing Says So*); issue 95
  closes with 0.15.0.

- **311. Lines from a socket**, built (the log's *A Socket Reads Lines*).

- **270. `Os.run`'s keeper goes**, built (the log's *`Os.run`'s Keeper Goes*).

- **271. A block's local functions, inferred as a module's**, built (the log's *A Block's
  Functions Inferred as a Module's*).

- **319. A call to oneself faults**, built (the log's *A Call to Oneself Faults*).

- **320. Error codes, and an example that expects a refusal**, built (the log's *Error Codes,
  Decided*); issue 96 closes with 0.15.0.

- **321. A package's native code serves the machine that built it**, built (the log's *A
  Package's Native Code Serves the Machine That Built It*); issue 97 closes with 0.15.0.

- **322. A dependency that another build wrote is refused at the build**, built (the log's
  *A Dependency That Another Build Wrote Is Refused at the Build, Built*); issue 101 closes
  with 0.15.0.

- **323. Two refusals gain their help** (the log's *Two Refusals Gain Their Help*), issue
  104. §11.5 states both; the code is left.

- **324. An install of a directory keeps the package's notices** (the log's *An Install of
  a Directory Keeps the Package's Notices*), issue 103. §11.9 states it; the code is left.

- **Issues 98, 99, 100, 102 and 105, answered.** ernest-libsodium's review filed them with
  101, 103 and 104. 100 is answered in §12 (the log's *A Kill Waits for Native Code*), and
  98, 99, 102 and 105 are dropped (the log's *Modules Are Not Written Over Their
  Variants*, *`Option.expect` Stays Out*, *A Foreign Raise Keeps the Host's Words* and *A
  Return's Cause Keeps the Host's Term*). The four dropped close with a comment once their
  entries are pushed, and 100 closes with 0.15.0.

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
