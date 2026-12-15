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

**Ernest 0.14.1 is the last release**, of 2026-12-14, a patch of 0.14.0, and the checkout
works toward 0.15.0. The tag is `v0.14.1` at `b48d71ef`, published on GitHub with its archive
(the log's *Ernest 0.14.1*). It went out with no post of its own, and each application moves
to it at its own next release. W's run over what the release review of 0.14.1 left unread
found seventeen costs of Ernest's own, and Milestone 0.14.2 builds them before Milestone
0.15.0 (the log's *A Patch Release, 0.14.2, Planned*). Ernest stays at 0.x, with no promise
of stability, and 1.0 has no date (the log's *Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, and before 0.14.1 as it stood at `40e1dfad`.

---

## Milestone 0.14.2 (the costs W found after 0.14.1, and the projects' pages)

A patch changes no library's listing, the form's version or the protocol's (the log's *A Patch
Release, 0.14.1, Planned*). Each item is a cost of Ernest's own that W's run after 0.14.1
measured, judged against the host's best way of doing the same work, and each fix has a
regression test that fails without it, as `memory_checks.md`'s *A job's peak against its
input* asks (the log's *A Patch Release, 0.14.2, Planned* and *Never Better Than the Host*).
W's lists and the probes that measured them are kept by the session. Four items join them,
since none changes a listing: 312, the projects' pages on the site; 313, a cost of the same
kind that item 308's build found; 314, a defect a first user met on 0.14.1; and 315, a cost
of Ernest's own that the plan had counted as the host's.

- **293. The standard library read once a job**, built (the log's *The Standard Library Read
  Once a Job*).

- **294. The shell's view of large bytes**, built (the log's *The Shell's View of Large
  Bytes*).

- **295. The guide's line reader**, built (the log's *The Guide's Line Reader in Linear
  Time*).

- **296. A supervisor's group in time linear in its children**, built (the log's *A
  Supervisor's Group in Linear Time*).

- **297. A paste the terminal does not bracket**, built (the log's *A Paste the Terminal Does
  Not Bracket, Edited Once*).

- **298. `Markdown`'s inline text in linear time**, built (the log's *`Markdown`'s Inline Text
  in Linear Time*).

- **299. `ern test` of a directory loads each unit once**, built (the log's *A Directory's
  Units Loaded Once*).

- **300. A directory build holds what its order needs**, built (the log's *A Directory Build
  Holds What Its Order Needs*).

- **301. `String.words`, `toAsciiLower` and `toAsciiUpper` walk their text**, built (the log's
  *`String.words` and the ASCII Cases Walk Their Text*).

- **302. A failing `Test.equal` of large texts**, built (the log's *A Failing `Test.equal`
  Counts Only the Bytes Alike*).

- **303. `List`'s builders loop as the host's do**, built (the log's *`List`'s Builders Loop
  as the Host's Do*).

- **304. `Map`'s and `Set`'s searches stop at their answer**, built (the log's *`Map`'s and
  `Set`'s Searches Stop at Their Answer*).

- **305. A long literal of constants as one literal**, built (the log's *A Long Literal of
  Constants as One Literal*).

- **306. `ern format` in time linear in a line**, built (the log's *`ern format` in Time
  Linear in a Line*).

- **307. The redundancy check in time linear in a `match`**, built (the log's *The Redundancy
  Check in Time Linear in a `match`*).

- **308. A module's examples checked against one environment**, built (the log's *Every
  Example Checked Against One Environment, Built*).

- **309. A chain of one operator in linear time**, built (the log's *A Chain of One Operator in
  Linear Time*).

- **314. An install refused only over what it changes**, built (the log's *An Install Refused
  Only Over What It Changes, Built*).

- **310. The host's costs, written down**: a line of `known_issues.md` and a report in
  `otp_bugs.md`'s queue for each cost W showed with OTP alone. `string:lowercase/1`,
  `uppercase/1` and `casefold/1` hold a frame for each character of a binary, about 220 times
  the text. The others are the host's writer of a text with its escapes, which `Io.show` of
  a text and a case's line under `ern test` cost as much as, a process that spawns while its
  mailbox floods, the compiler's `sys_core_fold` and `v3_core` on a long chain of bindings
  and a deep nesting of calls, and `erl_prettypr` under `--emit-erl`. The two
  reports of 0.14.1's review on a process that holds part of a large binary join them.
  Nothing is written around any of them.

- **313. The shell's `:load` reads each module once**: the shell's `:load` of a module that
  reaches 1,562 others takes 20.5 s, about 13 ms a module, where a build of 2,002 modules
  that compiles none takes 4.25 s. Over 422 modules it decoded 2,137 interface chunks and 844
  canonical chunks, each walked byte by byte for its atoms (`ern_chunk:term/1`), prepared code
  for loading 956 times, lexed 883 sources from 422 reads, and hashed the standard library's
  27 interfaces once a module (`ern_build:stdlib_hash/0`). Read each once a module and the
  hash once a job (the log's *The Shell's `:load` Reads Each Module Once, Planned*).

- **315. A text shown in memory linear in it**: `Io.show` of a `String`, the shell's print
  of one, a fault's cause and a case's line under `ern test` make a list of every code point
  of the text (`ern_literal:string_text/1`, `ern_show:controls/2`), and `Io.show` of `Bytes`
  lists every byte (`ern_show:bytes/2`). 10 MB of text peaks at 2.1 GB, and 10 MB of bytes at
  4.1 GB. The host's `io_lib:bwrite_string/3` writes the same text with its escapes in
  18 MB over the resting node. Each walks the binary and appends to its answer, the text it
  writes unchanged (the log's *A Text Shown Is Ernest's Own Cost*).

- **312. The projects' pages on the site**: no page of ernest-lang.org holds the manual
  pages of ernest-epx, ernest-http, ernest-httpd or ernest-matrix, which their doc comments
  write. `site/` names each one's release archive by its digest, `make site` unpacks them
  with `ern unpack` and writes their pages with `ern doc` under `/projects/<name>/`, and the
  generator writes a link, Manual pages, on the line of Projects of each project whose
  archive `site/` names. `/man/` holds only what Ernest's archive installs (the log's *The
  Packages' Pages on the Site* and *The Projects' Pages Under Projects*).

---

## Milestone 0.15.0 (what a purge needs, `:trace f` and the map's square)

Item 2 is taken first (the log's *Items 1 and 2 Move to Milestone 0.15.0*). Whether and when
item 1 is built is decided after it, since a node that lets go of a version changes what
"every version the node holds" means. Item 167 waits for OTP's answer to report 28, to be
filed on or after 2026-12-28 (`docs/otp_bugs.md`).

- **276. `Json.errorText`**, built and held: a `Json.Error` in words, as `Io.errorText` gives
  an `Io.Error`, ernest-http's issue carried as Ernest's 77. It adds to `Json`'s listing, which
  a patch may not, so its diff, kept in `~/claude/item276.patch`, is committed once 0.14.2 is
  tagged (the log's *A Patch Release, 0.14.1, Planned*).

- **311. Lines from a socket**: nothing in `Tcp` reads a line, so a program splits lines by
  hand, as guide §8.8 does (feedback 366). The host splits them for a socket, `{packet,
  line}`. To decide with the user from a proposal: a way of `Tcp`'s to read lines. It adds
  to `Tcp`'s listing, so it waits for this milestone.

- **2. What a purge needs**: a way for a node to hold less of the code no one uses (§11.2
  *What a node holds*). It is decided from the *What this proposes* of
  [`proposals/purge/proposal.md`](proposals/purge/proposal.md), which has its probes beside it
  and is written for a reader who knows the BEAM, short and in the host's own terms (the
  log's *The Purge's Reading*).

  To decide with the user, three things that could still be built, each with the
  session's recommendation. The row keeps each definition's form once, which returns 4 to
  5% of what a unit no file holds costs and adds no mechanism: recommended. Forms kept once
  by hash across a module's versions, 15 to 27% for a table and a count: not now. A let-go,
  a unit no process runs deleted and purged and loaded again at its next call, 23 to 29%
  against the machinery the proposal's *What a let-go gives back* names: not recommended.
  None changes what a user meets, a node that grows and is restarted, and none moves the
  host's counts of module names, export entries, function entries and atoms (§11.2).

  Two decisions for the user stand with it: whether the contradiction in the documentation
  of `erlang:check_process_code/3` is filed as a report of `docs/otp_bugs.md`, and whether
  a token of the runtime's own is weighed.

- **270. `Os.run`'s keeper**. To decide with the user: whether the process of the library's
  own that `Os.run` keeps goes. Since item 250 a restart kills each program its run opened,
  and a run without the keeper showed the program killed all the same. Without it `live`
  lists one process fewer, E.23 loses a sentence, the known issues the `Os.run` half of a
  line and `os.ern` about 40 lines; a program that opens as the restart comes is then the
  new run's (§6.9). The session's recommendation is that it goes, its sentences read cold
  first (the release review before 0.14.0, *KI Kept*; the probes' `decide/runtime/keeper`).

- **271. A block's local functions, inferred each after those it names**, as a module's
  definitions are (§3.9). In a block, `fn both() = #(same(1), same("x")); fn same(x) = x`
  is refused as a recursive call, and a starter written above the loop it spawns as
  `a function with mailbox Never cannot receive`, where each builds reordered or at the top
  level (the release review before 0.14.0, *C2 1*; the probes' `decide/checker/l9`). It
  changes §5.4, so its sentences are read cold before the checker changes.

- **1. `:trace f`**: each call of `f` on the node and each return printed at the
  operator's prompt, with a bound a busy node needs, as Erlang's `recon_trace` has one.
  Its proposal is [`proposals/trace/`](proposals/trace/proposal.md), its six points decided
  (the log's *The Trace's Six Points*). It matures: it is read against each owner it touches
  before the user calls it ready, and the build's five probes come first.

- **167. The map's square** (the log's *The Raise's Walk Reported* and *The Sentence Alone
  for the Square*). A raise reads a recursion beneath it whole, OTP's defect
  (`docs/otp_bugs.md`, report 28), so `List.map` over 80,000 texts that `String.toInt`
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
