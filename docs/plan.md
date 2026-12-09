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
but for items 251, 252, 254 to 258 and 260, so its release comes after them. Once it is out, each application's session writes its tree with
items 242 to 244, as item 245 wrote Ernest's, and releases on 0.14.0, the same day as Ernest's
release (the log's *Every Tree Written With Items 242 to 244*). Milestone 0.15.0 follows it. Ernest stays at 0.x, with no promise
of stability, and 1.0 has no date (the log's *Ernest Stays at 0.x*).

---

## Milestone 0.14.0 (the tracker's issues, three changes to types and reserved words)

The items stand in the order they are taken (the log's *Milestone 0.14.0's Order*), and an
issue ernest-matrix files stands before the next of them (the log's *Three Lines of
ernest-matrix's Design Read*). Items 242 to 244 (the log's *Three Changes to Types in
Milestone 0.14.0*) each open with its proposal under `proposals/`, read against each owner it
touches, and its sentences take a cold reading. Items 228 to 248, 253 and 259 are built. Items 251, 252, 254 to 258 and 260 joined
the milestone on 2026-12-09 and stand as they were planned; their order is decided when the
first of them opens.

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

- **255. The comments that restate the report, listed** (the log's *The Comments That
  Restate the Report, Measured*). A listing for the release review's readers prints each run
  of 25 words or more that a comment and the report share, with the comment's file and the
  report's section, as `make clones` lists the code repeated; it fails nothing. The item
  first reads whether a test already holds a doc block's sentences level with Appendix E,
  since the standard library's and the libraries' doc blocks hold most such runs.

- **256. What the code glossary alone holds, moved to its notes** (the log's *The Code
  Glossary Back to Its Rule*). The 21 facts that entry lists, each found in no document but
  its glossary entry, move to the page the entry names for it, `docs/architecture.md`, a
  note of `docs/design/` or `docs/development.md`. Each is read against the code as it
  moves, and its glossary entry shrinks to the glossary's rule.

- **257. The largest modules read for where they divide** (the log's *Three More Items of
  Milestone 0.14.0*). `ern_typecheck.erl` is 10,709 lines, `ern_rt.erl` 7,352,
  `ern_shell.erl` 6,321, `ern_emitter.erl` 3,914 and `ern_build.erl` 3,418, and two test
  modules are over 13,000. The item opens with a reading of each for the concepts it holds
  and the calls between them, `make sizes` beside it, and builds nothing before the
  decision.

  To decide with the user, with the session's recommendation once they are read: which
  modules are split and along which lines, and which stay whole. A split is taken only
  where each part is read without the other.

- **258. The guide, the deployment guide and the tour read for what piles up** (the log's
  *Why Ernest and the Questions, Tightened*). `guide/language.md`, 40,000 words,
  `guide/deployment.md`, 11,000, and `tour/README.md`, 6,000, are read as that entry read
  the two pages: for a sentence that only points elsewhere, a qualification its own
  section does not need, a citation beside each sentence, and a sentence past forty words.
  A page is tightened where the reading finds more than the two pages gave, a tenth of the
  questions and a twentieth of *Why Ernest*, and left where it does not.

- **251. The report states what the code does** (the log's *What Becomes of a Known Issue*).
  Each line of `docs/known_issues.md` where the report is silent, or promises more than the
  code does, is answered by a sentence that states what the code does, the narrower promise,
  or by a mend where that promise is not worth making. The sentences take a cold reading,
  and a rule of §3 to §9 rewrites its paragraph of `docs/soundness.md`; each line answered
  goes.

- **252. The helps the known issues name** (the log's *What Becomes of a Known Issue*). Each
  line of `docs/known_issues.md` whose help or error's text misleads is mended, the texts
  decided with the user, each with the session's recommendation; each line mended goes.

- **260. The module pages read for their voice** (the log's *The Known Issues' Items and the
  Module Pages in Milestone 0.14.0*). The doc blocks of the standard library and of the
  libraries, about 57,000 words, are what `man Ernest.List` and the site's library pages
  show, and a user of the library reads them before any guide. They are read as item 259's
  two pages were, for a sentence past forty words, stacked possessives, a qualification its
  declaration does not need and a sentence that only points elsewhere, and a page is
  tightened where the reading finds them. E.0's shape rule 6 stays the rule for what a doc
  block holds, and a sentence that states the contract stays level with Appendix E.

- **259. *Why Ernest* and the questions, tightened**, built (the log's *Why Ernest and the
  Questions, Tightened*).

---

## Milestone 0.15.0 (what a purge needs, `:trace f`, the map's square, the shell's lock and a listener that outlives its run)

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

- **249. The shell's lock taken as it is let go** (the log's *Two Known Issues Taken Up*). A
  shell session that waits for its node's lock, at its start, a load, a reload or a detach,
  takes it up to 8 s after another session lets it go, since the host's `global:trans/3`
  tries a taken lock again after a random sleep that doubles from 0.25 s to 8 s
  (`ern_shell:node_locked/1`): 5.6 s after a lock held 14 s, 2026-11-28. A waiting session
  takes the lock as it is let go, with no sleep.

- **250. A listener that outlives its run** (the log's *Two Known Issues Taken Up*). A
  listener opened in a function that `restarting` or a supervisor runs again lives on after
  the run's fault, since a restart is no death (§6.9, E.18), so the next run's listen on its
  port answers `Other("address already in use")`, and no process holds the old listener's
  address while the process lives. The guide and the examples open a listener outside the
  function run again, and a first user writing a supervised server meets it.

  To decide with the user, with the session's recommendation once the case is run: whether
  a restart ends what its run opened, or the report states the rule and names the guide's
  form as the way.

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
