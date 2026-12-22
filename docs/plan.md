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

Once items 330 to 349 close, the release review's effort is decided with the user, and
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

- **333. A failed `on_load` is reported once**, built (the log's *A Failed `on_load` Is
  Reported Once, Built*).

- **334. The shell names the floor among its causes**, built (the log's *The Shell Names the
  Floor Among Its Causes, Built*).

- **335. `NotFound` reads `no such file or directory`**, built (the log's *`NotFound` Reads
  `no such file or directory`*).

- **336. An application both an option and a named package hold is refused**, built (the
  log's *An Application Both an Option and a Named Package Hold*).

- **337. A `foreign fn` names a module Erlang quotes**, built (the log's *A `foreign fn`
  Names a Module Erlang Quotes, Built* and *`NotLoaded` Writes a Host Name as the Host Does,
  Built*).

- **338. A session's cost counted in reductions**, built (the log's *A Session's Cost Counted
  in Reductions, Built*).

- **339. Projects becomes Packages**, built (the log's *Projects Becomes Packages, Built*
  and *The Packages Page Says the Steps*).
  The packages' READMEs name their pages at `/packages/<project>/`, and ernest-template's
  `docs/release.md` gives that address, once ernest-lang.org is deployed on 0.16.0, since
  the old addresses then lead nowhere.

- **340. The examples on the site** (the log's *The Examples on the Site* and *The Claims
  and the Examples, Read Again*). A page renders `examples/README.md`, whose programs stand
  in two tables, Bread and butter and What Ernest adds, shortest first, each with its lines
  after the opening comment, which a test holds. What Ernest adds gains `philosophers`, which
  ends in the deadlock's report, `mandelbrot`, rows computed on peers, and `sharded_store`,
  a store whose shards `Peer.spawn` starts on bare peers; `lease_broker` goes, its client's
  restart moving to `services`. Each program's page renders its opening comment as
  Markdown, then its code, and each comment's console shows what its run prints,
  under the integration tests. The homepage's Report door becomes Examples, the footer and the
  tour's end lead there, and each section of *Why Ernest* with a whole program ends with a
  link to it.

  Its proposal, [`proposals/site_examples/`](proposals/site_examples/README.md), is ready,
  each recommendation taken (the log's *The Examples on the Site, Ready*): the addresses
  and the template, `upgrade/`'s two pages, what the Lines column counts, `snake`'s
  picture, and each example's opening comment as its module's `//!` doc block. Its point
  12, `sharded_store`, joined after, its recommendations taken and its run settled by its
  probe (the log's *`Peer.spawn`'s Own Example*). Its *What each owner gains* is the
  build's list, and its probes `philosophers`, `mandelbrot` and `sharded_store` move to
  `examples/`. With item 348 built, `ern_nodes_tests` holds
  `mandelbrot`'s `peers computed 24 of 24 rows`. `make test-full` closes it.

  The examples and their pages are built (the log's *The Examples, Built* and *The Examples
  on the Site, Built*).
  `snake`'s frame moves to 12 rows and 60 columns, and the game cuts its status line to its
  board's width (the log's *`snake`'s Frame at 60 Columns*).

- **341. `ern install` given a URL says to download**, built (the log's *`ern install`
  Given a URL Says to Download, Built*).

- **342. A program in a directory named as a package**, built (the log's *A Program in a
  Directory Named as a Package*).

- **343. The homepage shows a refused send**, built (the log's *The Homepage Shows a Refused
  Send*).

- **344. What the front pages leave out**, built (the log's *What the Front Pages Leave Out*).

- **345. The claims, consistent and strong**, built (the log's *The Claims, Consistent and
  Strong, Built* and *Three Claims Read Again*).

- **346. A TLS listener's refused file is said**, built (the log's *A TLS Listener's Refused
  File Is Said*).

- **347. A file's error in a text reads as words**, built (the log's *A File's Error in a
  Text Reads as Words*).

- **348. A fresh utilization is held**, built (the log's *A Fresh Utilization Is Held*).

- **349. Standard input handed to a mailbox** (the log's *Standard Input Handed to a Mailbox,
  Planned*; language feedback 370). A `main` that waits on its mailbox and reads standard
  input spawns a reader of its own, as `services` and `sharded_store` do. To decide with the
  user, the report first: a function of `Io`'s that hands each line of standard input, and
  then its end, to an address, and its name and shape by Appendix E.0's rules. The design
  also decides whether a line waits for its taker, as `services`' reader waits by
  `Address.callForever`. Once built, the two examples call it, and the feedback's entry
  leaves.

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
