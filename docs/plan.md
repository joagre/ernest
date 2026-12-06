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

---

## Where we are

**Ernest 0.13.0 is the last release**, of 2026-12-06, and the checkout works toward 0.14.0.
The tag is `v0.13.0` at `9caf203e`, published on GitHub with its archive (the log's *Ernest
0.13.0*). [`history.md`](history.md)'s rows for Ernest 0.13.0 and Ernest 0.12.0 say what each
holds. No promise of stability is made, and a change to the language, the standard library or
the libraries is driven by a need met in use and recorded as `docs/language_feedback.md`
records one. Ernest stays at 0.x until someone outside the project depends on it, so that a
break would cost them something, and 1.0 has no date (the log's *Ernest Stays at 0.x*, which
keeps what 1.0 will promise).

**The launch is done since 2026-11-29**, its milestone MVP 4.18: ernest-lang.org went live,
the announcement is the user's, and the old site's repository is archived (the log's *MVP
4.18 Is Done*). Since 2026-12-06 the site runs ernest-httpd 0.4.0 on Ernest 0.13.0 with the
site of 0.13.0, and the four other repositories have released on 0.13.0 (the log's *The
Site on Ernest 0.13.0*).

**The milestone to come** is Milestone 0.14.0, Milestone 0.13.0 being done on 2026-12-06
(the log's *Milestone 0.13.0 Is Done*). A milestone was called MVP until 2026-12-04:
Milestone 0.13.0 was MVP 4.5 and Milestone 0.14.0 MVP 4.7, the names the log and
[`history.md`](history.md) keep (the log's *Milestones Named by Their Release*).

**A finding an item names** is a line of a findings file that is gone, by its reader's letter
and number. One named as the findings' is `findings.md`'s as it stood at `ab68ef61`, the full
review's and the applications'. One named as the release review's is the file's as it stood
at `3051fbf5`, with the user's verdict beneath a decided line. One named as the review's
before 0.12.0 is the file's as it stood at `75347fe9`, and one named as the review's before
0.13.0 the file's as it stood at `317f9c9a`, the same way.

---

## Milestone 0.14.0 (what a purge needs, the tracker's issues, `:trace f`, the map's square and the shell's cap read)

The order, decided with the user on 2026-12-06 (the log's *Milestone 0.14.0's Order*): item
2 first; then items 231 to 235, each decided and answering an issue an application filed;
then items 228 to 230, each weighed with a recommendation; then item 1, whose build is
decided after item 2, since a node that lets go of a version changes what "every version
the node holds" means. Item 167 waits for OTP's answer to report 28, to be filed on
2026-12-28 (`docs/otp_bugs.md`), and item 185 for its date, around 2027-01-28. Items 236
and 237 are built.

- **2. What a purge needs**, a proposal first, added with the user on 2026-11-16 (the
  log's *A Purge Needs Sight*) and widened on 2026-11-29 (*A Purged Unit Comes Back on Its
  Call*): a way for a node to hold less of the code no one uses (§11.2 *What a node holds*).
  The reading was made on 2026-11-29 (*The Purge's Reading*), and its answers are
  [`proposals/purge/proposal.md`](proposals/purge/proposal.md)'s, with the probes beside it.
  The proposal is written for a reader who knows the BEAM, short and in the host's own
  terms. The forms kept compact are built (*Each Definition Encoded Alone, Built*), and the
  proposal matures (*Item 2 Matures to the Milestone's End*). It is taken first and decided,
  from its *What this proposes* (*The Release's Steps in One Place*).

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

- **231. A package's manual pages, installed**, from issues 56 and 62 of the tracker,
  decided with the user on 2026-12-06 (the log's *A Package's Manual Pages, Installed*):
  `ern install` writes the package's pages into the installation's `share/man/man3/`,
  rendered by `ern doc --man` from the modules it builds, and `ern uninstall` removes
  them, so that `man Ernest.Epx` finds an installed library's page as `man Ernest.List`
  finds Ernest's. §11.9 gains the sentence first.

- **232. A query's pairs in `Uri`**, from issue 53 of the tracker, decided with the user
  on 2026-12-06 (the log's *A Query's Pairs in `Uri`*): a reader of a query's pairs over
  the host's `uri_string:dissect_query/1`, and its writer over `compose_query/1`. What
  G.12 answers for a part with no `=`, a malformed escape and a value that is not UTF-8,
  and where it departs from the URL Standard, is decided with the user before the build.

- **233. A module found nowhere, refused once**, from issue 57 of the tracker, decided
  with the user on 2026-12-06 (the log's *A Module Found Nowhere, Refused Once*): the
  checker refuses a module found nowhere at its first use alone, where it refuses each
  use, and an unknown name of a known module keeps a refusal at each use. §11.5 gains the
  sentence first.

- **234. A node is any running runtime**, from issue 61 of the tracker, decided with the
  user on 2026-12-06 (the log's *A Node Is Any Running Runtime*): §8.3 and the glossary
  make a node any running runtime, and the sentences that leaned on the narrow sense, in
  §8.3, §8.5, §8.6, §11.2, E.27, G.4 and the glossary's *hangup*, say a node started with
  `--config-dir` or without it. The wide sentences, the checker's texts and the doc blocks
  stay. The sentences take one cold reading first, and `docs/soundness.md` follows where a
  rule's words move.

- **235. The floor first, in every job**, from issue 64 of the tracker, decided with the
  user on 2026-12-06 (the log's *The Floor First, in Every Job*): each job that reads the
  root package's manifest, `ern unpack`, `ern doc`, `ern run`, `ern test` and `ern shell`
  with `ern build`, refuses an `ern` below its `ernest` before it reads the entries, in
  `ern build`'s words under its own name. A named package's `ernest` stays `ern build`'s.
  §11.9's rule moves from the build's list to *The root package* first.

- **228. The guide's first service on two nodes**, from the release review before 0.13.0
  (its *N 20*, the log's *The Review's Family of the Guide's First Pages*): the guide's
  §8.2 opens with an offer and a find alone, as `examples/remote_counter.ern` has them,
  and grows the store from it. *The Language Guide's Order* of 2026-11-23 left a new
  first program unwritten before the launch, as text nobody had read; the recut is read
  by a newcomer before it stands.

- **229. Ask every one, wait for all**, from the same review (its *N 32*, *M 18* and
  *N 33*, the log's *The Review's Filed Lines*): a two-phase commit's coordinator took 47
  lines for the gather, a `demonitor` and a drain of the `Down` it left. *Two Messages,
  and the Runtime's Frames Weighed Again* of 2026-10-23 dropped the gather until a
  program showed the idiom cannot be written well, and this is that program. The item
  weighs what answers it, a section of the guide, a function, or the host's `demonitor`
  with its flush, against E.0's rule 4 and §10, with a recommendation for the user.

- **230. What a test started ends with it**, from the same review (its *N 36*): a
  deadlock's report under `ern test` lists what earlier cases left running, and a case
  has no way to end what it started. The runtime knows what each case started, since
  §11.8 counts their faults by case. The item weighs `ern test` ending them as the case
  ends, with a recommendation for the user.

- **1. `:trace f`**: each call of `f` on the node and each return printed at the
  operator's prompt, with a bound a busy node needs, as Erlang's `recon_trace` has one.
  Its proposal is [`proposals/trace/`](proposals/trace/proposal.md), written on
  2026-12-04, its six points decided with the user that day (the log's *The Trace's Six
  Points*). It matures: it is read against each owner it touches before the user calls it
  ready, and the build's five probes come first.

  Feedback 313 is decided with it and left `language_feedback.md` that day: a debugging
  print in a generic function edits every signature above it. No form of print in the
  language asks nothing of a signature (the log's *The First Hour Decided*); the trace
  is the tool, it writes a value at a type variable by its representation, and its design
  has yet to say how the error a print meets, `Io.debug needs a.show, which firstOf does
  not declare`, leads its reader to it.

- **167. The map's square**, found 2026-11-22 by MVP 4.4's item 3 (the log's *The Raise's
  Walk Reported* and *The Sentence Alone for the Square*). A raise reads a recursion
  beneath it whole, OTP's defect (`docs/otp_bugs.md`, report 28), so `List.map` over 80,000
  texts that `String.toInt` refuses takes 2.7 seconds, against 5 milliseconds where each is
  an integer. §10 states the cost. Where a release of OTP that Ernest requires bounds the
  walk, the item closes on a log line. Report 28 is the user's to file, taken up on
  2026-11-23, and the wait for OTP's answer begins with the filing.

  To decide with the user otherwise, between two mechanisms and neither. The primitives
  that answer a refusal the host raises check first, `String.toIntBase`, `Bytes.fromHex`
  and `Float.div`: a refusal then takes no raise, each conversion that succeeds pays a
  scan, and `Json.parse` and a foreign function's raise stay. Or `List`'s recursions
  become loops, which covers every raise in a function `List` calls and leaves a program's
  own recursion. Neither closes the square, and each is weighed against E.0 rule 1 and
  against keeping no code only for speed.

- **185. The shell's cap read**, moved from ernest-httpd's plan (the log's
  *The Site's Deployment Built*, and that repository's log's *The shell's cap at 40*),
  taken around 2027-01-28. The server's journal is read as `httpd` through the rule of
  `sudo`, for the lines of the server's design's *The sessions* that a shell's start or
  refusal writes: the shells turned away at 40, whether 20 would have held, by the starts
  made while 20 or more ran, and the most at once. `shell.most-at-once` in
  `site/deploy/config.json` and the slice's `CPUQuota` are sized again from them, with the
  machine's size, which the user decides that day, 8 GB or 4.

- **236. A handshake the far end closes, for `connectTls`**, issue 54 of the tracker,
  built (the log's *A Handshake the Far End Closes, for `connectTls`*).

- **237. `readForever` among the helper's faults**, issue 65 of the tracker, built (the
  log's *`readForever` Among the Helper's Faults*).
