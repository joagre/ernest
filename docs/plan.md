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

**Ernest 0.13.0 is the last release.** The next is 0.14.0, its milestone below, and its next
item is 246, reserved words by one rule. Milestone 0.15.0 follows it.
Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the log's *Ernest
Stays at 0.x*).

---

## Milestone 0.14.0 (the tracker's issues, three changes to types, reserved words, the map's square and the shell's cap read)

The items stand in the order they are taken (the log's *Milestone 0.14.0's Order*), and an
issue ernest-matrix files stands before the next of them (the log's *Three Lines of
ernest-matrix's Design Read*). Items 242 to 244 (the log's *Three Changes to Types in
Milestone 0.14.0*) each open with its proposal under `proposals/`, read against each owner it
touches, and its sentences take a cold reading. Item 167 waits for OTP's answer to report 28,
to be filed on 2026-12-28 (`docs/otp_bugs.md`), and item 185 for its date, around
2027-01-28. Items 228 to 245 are built.

- **228. The guide's first service on two nodes**, built (the log's *The Guide's First
  Service on Two Nodes, Built*).

- **229. Ask every one, wait for all**, built (the log's *Ask Every One, Wait for All,
  Built*).

- **230. What a test started ends with it**, built (the log's *What a Test Started Ends With
  It, Built*).

- **246. Reserved words by one rule** (the log's *Reserved Words by One Rule*). `type`,
  `export`, `abstract`, `foreign` and `receiving` are read by position, as `alias`, `needs`
  and `derives` are, and §2.4 shows its thirteen reserved words and its eight read by position
  side by side. §2.4 is written first, and the cold reading of its sentences has a veto: where
  the reader, given §2.4 alone, finds the rule harder to apply to a word than a list, the item
  comes back to the user. Then the lexer, the parser, the formatter, the Emacs mode, the
  site's highlighter and their tests take the five as they take `alias`, `needs` and
  `derives`, and the prompt reads the token after `type`, `export`, `abstract` or `foreign` at
  an input's start; no tool is rewritten (the log entry's *What it costs*).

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
  own recursion. Neither closes the square, and each is weighed against E.0 rule 1 and
  against keeping no code only for speed.

- **185. The shell's cap read** (the log's *The Site's Deployment Built*, and ernest-httpd's
  log's *The shell's cap at 40*). The server's journal is read as `httpd` through the rule
  of `sudo`, for the lines of the server's design's *The sessions* that a shell's start or
  refusal writes: the shells turned away at 40, whether 20 would have held, by the starts
  made while 20 or more ran, and the most at once. `shell.most-at-once` in
  `site/deploy/config.json` and the slice's `CPUQuota` are sized again from them, with the
  machine's size, which the user decides that day, 8 GB or 4.

- **231. A package's manual pages, installed**, issues 56 and 62 of the tracker, built (the
  log's *A Package's Manual Pages, Installed, Built*).

- **232. A query's pairs in `Uri`**, issue 53 of the tracker, built (the log's *A Query's
  Pairs Read by Ernest, Built*).

- **233. A module found nowhere, refused once**, issue 57 of the tracker, built (the log's
  *A Module Found Nowhere, Refused Once, Built*).

- **234. A node is any running runtime**, issue 61 of the tracker, built (the log's *A Node
  Is Any Running Runtime, Built*).

- **235. The floor first, in every job**, issue 64 of the tracker, built (the log's *The
  Floor First, in Every Job, Built*).

- **236. A handshake the far end closes, for `connectTls`**, issue 54 of the tracker,
  built (the log's *A Handshake the Far End Closes, for `connectTls`*).

- **237. `readForever` among the helper's faults**, issue 65 of the tracker, built (the
  log's *`readForever` Among the Helper's Faults*).

- **238. Another module's abstract type is not read through**, issue 66 of the tracker,
  built (the log's *Another Module's Abstract Type Is Not Read Through, Built*).

- **239. A zero from foreign code is `0.0` where a check reads it**, issue 67 of the
  tracker, built (the log's *Three Lines of ernest-matrix's Design Read, Built*).

- **240. What follows `raised`**, issue 68 of the tracker, built (the same entry).

- **241. A bound type holds what §3.10 holds**, issue 69 of the tracker, built (the same
  entry).

- **242. Equality stops at another module's abstract type**, built (the log's *Equality
  Stops at Another Module's Abstract Type, Built*).

- **243. A type with no constructor**, built (the log's *A Type With No Constructor,
  Built*).

- **244. A type alias**, built (the log's *A Type Alias, Built*).

- **245. The tree written with items 242 to 244**, built (the log's *The Tree Written With
  Items 242 to 244, Built*).

---

## Milestone 0.15.0 (what a purge needs and `:trace f`)

Item 2 is taken first (the log's *Items 1 and 2 Move to Milestone 0.15.0*). Whether and when
item 1 is built is decided after it, since a node that lets go of a version changes what
"every version the node holds" means.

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

- **1. `:trace f`**: each call of `f` on the node and each return printed at the
  operator's prompt, with a bound a busy node needs, as Erlang's `recon_trace` has one.
  Its proposal is [`proposals/trace/`](proposals/trace/proposal.md), its six points decided
  (the log's *The Trace's Six Points*). It matures: it is read against each owner it touches
  before the user calls it ready, and the build's five probes come first.
