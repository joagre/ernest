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

**Ernest 0.13.0 is the last release.** The next is 0.14.0, whose milestone below is built
but for items 250, 252, 254, 257 and 261 to 264 and 266, so its release comes after them. Once it is out, each application's session writes its tree with
items 242 to 244, as item 245 wrote Ernest's, and releases on 0.14.0, the same day as Ernest's
release (the log's *Every Tree Written With Items 242 to 244*). Milestone 0.15.0 follows it. Ernest stays at 0.x, with no promise
of stability, and 1.0 has no date (the log's *Ernest Stays at 0.x*).

---

## Milestone 0.14.0 (the tracker's issues, three changes to types and reserved words, and what a first reader and a first user meet)

The items stand in the order they are taken (the log's *Milestone 0.14.0's Order*), and an
issue ernest-matrix files stands before the next of them (the log's *Three Lines of
ernest-matrix's Design Read*). Items 242 to 244 (the log's *Three Changes to Types in
Milestone 0.14.0*) each open with its proposal under `proposals/`, read against each owner it
touches, and its sentences take a cold reading. Items 228 to 249, 251, 253, 255, 256 and 258 to 260 are built. Items 249 to 252, 254 to 258 and 260 to 264 joined
the milestone on 2026-12-09 (the log's *Milestone 0.14.0's Ten Items in Order*, *Foreign
Code's Promises Counted Whole*, *Which Run Answered*, *`Regex.replace` Takes Its Text as
Written* and *A Callback's Effect in a Signature*), and item 266 on 2026-12-10 (the log's *Plain English
Where a First Reader Reads*).

- **228. The guide's first service on two nodes**, built (the log's *The Guide's First
  Service on Two Nodes, Built*).

- **229. Ask every one, wait for all**, built (the log's *Ask Every One, Wait for All,
  Built*).

- **230. What a test started ends with it**, built (the log's *What a Test Started Ends With
  It, Built*).

- **246. Reserved words by one rule**, built (the log's *Reserved Words by One Rule,
  Built*).

- **247. An archive's dot files, unpacked**, issue 71 of the tracker, built (the log's *An
  Archive's Dot Files, Unpacked, Built*).

- **248. A package the job did not read, named**, issue 72 of the tracker, built (the log's
  *A Package the Job Did Not Read, Named, Built*).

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

- **253. §0 cut to its measure**, built (the log's *§0 Cut to Its Measure*).

- **259. *Why Ernest* and the questions, tightened**, built (the log's *Why Ernest and the
  Questions, Tightened*).

- **256. What the code glossary alone holds, moved to its notes**, built (the log's *What
  the Code Glossary Alone Holds, Moved*).

- **249. The shell's lock taken as it is let go**, built (the log's *The Shell's Lock
  Taken as It Is Let Go, Built*).

- **255. The comments that restate the report, listed**, built (the log's *The Comments
  That Restate the Report, Listed, Built*).

- **260. The module pages read for their voice**, built (the log's *The Module Pages Read
  for Their Voice, Built*).

- **258. The guide, the deployment guide and the tour read for what piles up**, built (the
  log's *The Guide, the Deployment Guide and the Tour, Tightened*).

- **251. The report states what the code does**, built (the log's *The Report States What
  the Code Does, Built*).

- **252. The helps the known issues name** (the log's *What Becomes of a Known Issue*). Each
  line of `docs/known_issues.md` whose help or error's text misleads is mended, the texts
  decided with the user, each with the session's recommendation; each line mended goes.

- **261. Foreign code's promises counted whole** (the log's *Foreign Code's Promises Counted
  Whole*). `docs/soundness.md`'s section 2 counts seven promises of foreign code's and says
  which claims they carry. Two promises the report names stand outside the count: that a zero
  no check reads is `0.0` (§3.1), and that foreign code compares no values at a type variable
  without the `=` mark (§4.7), which the file's 6.10 calls one of its other broken promises.
  The second promise, that foreign code without `receiving` neither receives from the calling
  process's mailbox nor delivers into it, carries no claim section 2 names. Each is read
  against the argument: whether it joins the count, which claim it carries or why it carries
  none, and section 2 says so, the report gaining a sentence where its own text needs one.

- **262. Which run answered** (language feedback 359; the log's *Which Run Answered*). A
  caller that watches a restarting callee cannot tell an answer from the run before a restart
  from one after it: an answer comes outside the mailbox (§6.6), and a `Restarted` stands in it
  before the new run begins (§6.9), so an answer the old run gives just before its fault and
  one the new run gives both find the `Restarted` waiting. `examples/lease_broker.ern`'s client
  meets it, and its read of the mailbox with `after 0` after each answer narrows it. A proposal
  under `proposals/` weighs the ways a caller could know which run answered, read against §6.6,
  §6.9 and `docs/soundness.md`; the user decides, its sentences take a cold reading, and the
  example and its line of `docs/known_issues.md` follow.

- **250. A listener that outlives its run** (the log's *Two Known Issues Taken Up*). A
  listener opened in a function that `restarting` or a supervisor runs again lives on after
  the run's fault, since a restart is no death (§6.9, E.18), so the next run's listen on its
  port answers `Other("address already in use")`, and no process holds the old listener's
  address while the process lives. The guide and the examples open a listener outside the
  function run again, and a first user writing a supervised server meets it.

  To decide with the user, with the session's recommendation once the case is run: whether
  a restart ends what its run opened, or the report states the rule and names the guide's
  form as the way.

- **263. `Regex.replace` takes its text as written** (the log's *`Regex.replace` Takes Its
  Text as Written*). `Regex.replace(text, pattern, to)` takes `to` as written, with no
  template, as `String.replace` takes its own, and today's function of the match is
  `Regex.replaceWith`, named as `Map.mergeWith` is. G.13 gains the sentence, the module its
  function and its page, each call of `replace` in the repository becomes `replaceWith`, and
  a test holds each.

- **264. A callback's effect in a signature** (language feedback 360; the log's *A Callback's
  Effect in a Signature*). An effect variable stands in 78 signatures of the library,
  `Regex.replace`'s and `List.map`'s among them, so that a function receives where its
  callback does (§3.9), and a reader who meets it with no process in sight cannot tell why.
  Leaving it out of one narrows that function. A proposal under `proposals/` weighs the ways,
  a callback's effect left unwritten in a declaration's signature standing for its caller's
  among them, read against §3.4, §3.9 and `docs/soundness.md`; the user decides, and its
  sentences take a cold reading.

- **266. Plain English where a first reader reads** (the log's *Plain English Where a
  First Reader Reads*). An agent briefed as an experienced Erlang programmer who is new
  to Ernest reads `guide/why.md` and `guide/faq.md` first, then the README, `guide/README.md`,
  `tour/README.md`, `guide/language.md`, `guide/deployment.md`, the front page's text in
  `site/templates/home.html`, `site/example.md`, `site/projects.md` and
  `site/unrunnable.md`. It rewrites their sentences and paragraphs by
  [`writing.md`](writing.md), in the voice of the README and the tour. The report stays out
  of the item.

  No heading, section order or fenced block changes, and no text moves between pages. What
  the page rules find is listed, and the user decides it a chapter at a time. A second agent
  then reads each changed sentence beside the one it replaced, against the report, and
  reports only where a claim was added, dropped, widened or narrowed. The session reads its
  findings and a sample of the diff.

  `tools/words.ern` gains a job that lists the sentences past a ceiling, and a test in
  `make test-docs` holds the Markdown files among the pages at 35 words, as
  `paragraph_ceiling_test` holds paragraphs.

  To decide with the user, with the session's recommendation once the pages are rewritten:
  whether the report is read the same way.

- **257. The largest modules read for where they divide** (the log's *Three More Items of
  Milestone 0.14.0*). `ern_typecheck.erl` is 10,709 lines, `ern_rt.erl` 7,352,
  `ern_shell.erl` 6,321, `ern_emitter.erl` 3,914 and `ern_build.erl` 3,418, and two test
  modules are over 13,000. The item opens with a reading of each for the concepts it holds
  and the calls between them, `make sizes` beside it, and builds nothing before the
  decision.

  To decide with the user, with the session's recommendation once they are read: which
  modules are split and along which lines, and which stay whole. A split is taken only
  where each part is read without the other.

- **254. The report in files by concept** (the log's *The Report in Files by Concept*).
  `report/toolchain.md`, 46,000 words, holds three things: what the runtime is and how nodes
  speak (§10, §12, Appendices C and H), the tools (§11), and the shell (most of §11.2's
  parts, from *The shell* to *`ern reload` and `ern stop`*). It becomes a file for each, so that a reader who asks why a language report
  states a shell's keys finds them in the shell's own file. No section's number changes and
  no sentence moves within its section. The item opens with two readings: §11.2's
  subsections, which mix the shell with what a node holds and with `ern reload` and
  `ern stop`, and the 49 places in about 25 tracked files that name the report's files, the
  tests, the site's generator, the installer and the manual pages among them.

  To decide with the user, with the session's recommendation once §11.2 is read: the files'
  names, and where §11.2 is cut.

---

## Milestone 0.15.0 (what a purge needs, `:trace f` and the map's square)

Item 2 is taken first (the log's *Items 1 and 2 Move to Milestone 0.15.0*). Whether and when
item 1 is built is decided after it, since a node that lets go of a version changes what
"every version the node holds" means. Item 167 waits for OTP's answer to report 28, to be
filed on or after 2026-12-28 (`docs/otp_bugs.md`).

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
