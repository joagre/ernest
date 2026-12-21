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

Once items 330 to 339 close, the release review's effort is decided with the user, and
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

- **329. The known issues' report sentences and texts**, built (the log's *The Known
  Issues' Batch, Built*).

- **330. `ern format` holds its floor, and its check says why**, built (the log's *`ern
  format` Holds Its Floor, and Its Check Says Why, Built*). The projects' `make test` drop
  the line they add after `--check`'s once 0.16.0 is out.

- **331. `Json`'s errors name what the text holds**, built (the log's *`Json`'s Errors
  Name What the Text Holds, Built*). ernest-httpd's tests of its configuration build
  `Json.RepeatedMember` without its position, and change once 0.16.0 is out.

- **332. A linked checkout, and an option kept from before an install**, built (the log's
  *A Linked Checkout, and an Option Kept From Before an Install, Built*).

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

- **336. An application both an option and a named package hold is refused** (the log's
  *An Application Both an Option and a Named Package Hold*; issue 118). `ern run`, `ern
  test` and `ern shell` refuse an application that `--libs-dir` or a `--load-path`
  directory named `ebin` adds, where a named package provides it too: `ern run: erl/epx,
  under --libs-dir, and the named package lib/epx both hold the application epx, and the
  host loads one`. §11.2 and §11.9 change first, read cold once. One agent's build,
  committed on `make test`. Waits for nothing.

- **337. A `foreign fn` names a module Erlang quotes**, built (the log's *A `foreign fn`
  Names a Module Erlang Quotes, Built* and *`NotLoaded` Writes a Host Name as the Host Does,
  Built*).

- **338. A session's cost counted in reductions** (the log's *A Session's Cost Counted in
  Reductions*). `ern_shell_tests:input_cost_flat_test_` compares the host's count of
  reductions over the two halves in place of their times, which the load moves. Its bound is
  set by the build, near the 1.03 measured, and the build shows it red with a walk of the
  session's units put back at each input. Where reductions do not show that walk, the item
  returns to the session. One agent's build, committed on `make test-full`, which runs the
  shell's tests. Waits for nothing.

- **339. Projects becomes Packages** (the log's *Projects Becomes Packages*). The site's page
  is `site/packages.md`, at `/packages/`, in the header and its menu after Library, and no
  longer in the footer. ernest-template leaves the list, and one page at `/projects/` leads to
  the new one. A line gains the package's version, its least Ernest, the packages it needs and
  its license, and a button that copies its entry of `package.conf`. Two sentences below the
  list say how to write a package and how to have it listed. `site/package.conf` names epx
  0.6.0 and matrix 0.3.0. `docs/design/site.md` changes first, with every document that links
  the page. One agent's build, committed on `make test`.

  To decide with the user before the build, each on its own:
  - **An Install row on the homepage**, since only the header leads to Install today.
    Recommended: last, after Report, with the text "Put it on my machine.", and no command to
    copy, since Ernest needs OTP 29 first.
  - **From a finished package to a release others can take**, the steps in the guide's §9.6:
    the archive, its digest, the entry a reader copies, and what an archive with native code
    serves. The page will invite packages, and §9.6 says what one is and not how one is
    released. Recommended.
  - **A cookbook**, short complete programs named by their task. The site shows none of
    `examples/`, whose README lists larger programs. Recommended for after 0.16.0, as an item
    of its own.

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
