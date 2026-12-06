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

**The launch is done since 2026-11-29**, its milestone MVP 4.18: ernest-lang.org is live on
ernest-httpd 0.2.0 with the site of 0.12.0, the three applications have released on 0.12.0,
the announcement is the user's, and the old site's repository is archived (the log's *MVP
4.18 Is Done*).

**The milestone to come** is Milestone 0.13.0. A milestone was called MVP until 2026-12-04:
Milestone 0.13.0 was MVP 4.5 and Milestone 0.14.0 MVP 4.7, the names the log and
[`history.md`](history.md) keep (the log's *Milestones Named by Their Release*).

**A finding an item names** is a line of a findings file that is gone, by its reader's letter
and number. One named as the findings' is `findings.md`'s as it stood at `ab68ef61`, the full
review's and the applications'. One named as the release review's is the file's as it stood
at `3051fbf5`, with the user's verdict beneath a decided line. One named as the review's
before 0.12.0 is the file's as it stood at `75347fe9`, and one named as the review's before
0.13.0 the file's as it stood at `317f9c9a`, the same way.

---

## Milestone 0.13.0 (`Http` a package, a decision on a listener, and the round), after the launch

**The milestone ends with its release, 0.13.0, and the deploy after it**, their steps in
order under *The release*, after the items.

**The order**, decided with the user on 2026-11-28 (the log's *MVP 4.5's Order*) and changed
since, each change in the log. Ernest 0.13.0 is published and closes every item but 179, the
milestone's row in [`history.md`](history.md) naming their entries at its close (the log's
*Ernest 0.13.0*).

| | Item | Where it stands | What it waits for |
|---|---|---|---|
| 1 | 179, `Http` becomes a package | Ernest's side built, and ernest-http's archive of 0.1.0 tried and passed on 2026-12-06 | ernest-http's push and release, on the user's word, *The release*'s step 5 |
| 2 | the release | published, `v0.13.0` at `9caf203e` | the other repositories' releases, each session started by the user, then the deploy |

### First, `Http` as a package

- **179. `Http` becomes a package**, decided with the user on 2026-11-28 (the log's *The
  Host Does the Work*, *Http Is a Package After the Launch*). Its home is ernest-http, made
  from ernest-template and developed by its own session, its version its own. Ernest's side
  is built (*`Http` Leaves the Toolchain, Built*), and the package at ernest-http's
  `61bf645`, whose head since waits unpushed for 0.13.0.
  What is left is the release's: ernest-http releases on it, before ernest-httpd.

  **Once 0.13.0 is published**, ernest-http's session makes its archive on it, since
  ernest-template's `make release` refuses an `ern` made before the tag, and says so by
  message, decided with the user on 2026-12-03 (the log's *ernest-http's Archive Is Tried
  After the Release*): Ernest's session installs the archive by `ern install` into a
  scratch installation of the release, and builds and runs its two examples there as its
  README says, each in both its ways. What Ernest's session meets is a line of the log or an
  issue on that tracker. The archive of `v0.1.0`, at `3796574`, passed on 2026-12-06, and
  nothing was met (the log's *ernest-http's Archive, Tried*).

### The release

The milestone has one release, 0.13.0, a minor, decided with the user on 2026-11-28 so
that there is one release review and what breaks a program breaks it once.
`docs/reviews/release.md` owns how each of its
steps is run; what stands here is this release's own, in the order it is taken. A push, a
publication, a message that asks another session for work, and the deploy each wait for
the user's word. The milestone closes once the site is deployed.

**1 to 4. The review, the tag and the publication**, done. The review ran over `b650ea2d` on
2026-12-05, every line of it made or decided and built (the log's entries of 2026-12-05 from
*The Release Review Before 0.13.0, Its Readers and Its Plain Lines* to *The Review's Round
Read Cold*); what it leaves is items 228 to 230 of Milestone 0.14.0 and lines of the known
issues. The checks over the release's commit followed (*The Release's Note, and Nodes Across
a Network* to *The Checks Before 0.13.0's Tag*): the site's largest file,
`report/toolchain.html`, is 347,393 bytes against its bound of 419,430, which the two `tls`
listeners at 64 connections each keep within 256 MiB (`site/deploy/README.md`). The release
is tagged and published with [`language_feedback.md`](language_feedback.md) empty, and every
issue of Ernest's tracker is closed by a comment that names the release (*Ernest 0.13.0
Tagged* and *Ernest 0.13.0*).

**5. The other repositories, in turn**, the user's word of 2026-12-04 (the log's *The
Sessions Try the Release, Not a Candidate*), each session started by the user, its own
tests run on the published release:
1. ernest-template released on 0.13.0 on 2026-12-06, `v0.13.0` at `b6901ae`, signed and
   pushed, since ernest-epx's first user types `make install` there (*The Template and
   ernest-epx on the Release's Day*). The tag's message says what a copy changes in its own
   files.
2. ernest-http and ernest-epx take the files the template gives them at its newest tag,
   `v0.13.4` at `8de75e8` since 2026-12-06. They were told on 2026-12-06, once its
   checker read by `Markdown.located` (the log's *What `Markdown` Makes of a Line's End*),
   and the template's session tells them of each tag after. ernest-httpd is told once
   ernest-http has released.
3. ernest-http, which item 179 makes, readied its release on 0.13.0 and the template's
   `v0.13.4`, `v0.1.0` at `3796574`, and its archive passed Ernest's session's check on
   2026-12-06. Its push and its release on GitHub wait for the user's word, and come before
   ernest-httpd's, whose manifest names `http` (*ernest-http Before ernest-httpd*).
4. ernest-epx released 0.4.0 on 2026-12-06, `v0.4.0` at `924a13b`, on Ernest 0.13.0 and the
   template's `v0.13.4`. ernest-httpd releases, its session told of the release's archive,
   `readRange` gone (*The Open File, Built*) and `Os.getEnv` and `Uri.percentDecode` in place
   of `Os.environment` and `Uri.decode`.

**6. The deploy**, the first from `site/deploy/` (the log's *The Site's Deployment
Built*), once ernest-httpd has released on 0.13.0: the site built from the tag, the new
Ernest, the server and the image together, by `site/deploy/README.md`'s *A new Ernest*,
*A new server*, *A new site* and *A changed configuration*. Until then the site stays as
it runs, Ernest 0.12.0 under ernest-httpd 0.2.0, the user's word of 2026-12-01:
ernest-httpd 0.3.0 is not deployed on its own.
- The machine's `node/config.json` takes `limits.connections` at 64 where it holds 80,
  so that the largest file measured before the tag stays within its bound.
- The deploy hook is installed again by `site/deploy/README.md`'s step 9, its first
  command: it restarts the server no more, since the listeners read a renewed
  certificate within 2 minutes (*The Listener Stays With Its Process, and the Host Reads a
  Renewed Certificate*).
- Ernest's session installs the server from its release archive as the server's README
  tells a stranger, its first outside user (*The Site's Deployment Comes to Ernest*), and
  files what it meets on ernest-httpd's tracker. The smoke test is tried from the
  installation, with no unpacked archive, a gap there the first issue filed.
- `site/deploy/README.md` is written to the releases installed: step 5's quote of `ern
  config`'s refusal of `--listen`, issue 3's text and the advice after it (*The Command Line's Texts, Built*), built
  after 0.12.0; step 6's sentence on a key that is not the certificate's, with the server's words for
  the refusal; step 8's `listening on` lines, which say the listener's kind after the port
  from ernest-httpd 0.3.0, out since 2026-11-30; and step 8's `Io.Denied` at a port below
  1024 and step 11's `make smoke` `failed:` lines, which ernest-httpd writes as an
  `Io.Error` by `Io.errorText` from its release after 0.3.0.

**7. Its row.** [`history.md`](history.md) gains the milestone's row, naming its log's
entries, and its section leaves the plan.

---

## Milestone 0.14.0 (`:trace f`, what a purge needs, the map's square and the shell's cap read), after Milestone 0.13.0

Item 2 is taken first. Whether and when item 1 is built is decided after it, since a node
that lets go of a version changes what "every version the node holds" means. Item 167
waits for OTP's answer to report 28, to be filed on 2026-12-28 (`docs/otp_bugs.md`), and item
185 for its date, around 2027-01-28.

- **2. What a purge needs**, a proposal first, added with the user on 2026-11-16 (the
  log's *A Purge Needs Sight*) and widened on 2026-11-29 (*A Purged Unit Comes Back on Its
  Call*): a way for a node to hold less of the code no one uses (§11.2 *What a node holds*).
  The reading was made on 2026-11-29 (*The Purge's Reading*), and its answers are
  [`proposals/purge/proposal.md`](proposals/purge/proposal.md)'s, with the probes beside it.
  The proposal is written for a reader who knows the BEAM, short and in the host's own
  terms. The forms kept compact are built (*Each Definition Encoded Alone, Built*), and the
  proposal matures (*Item 2 Matures to the Milestone's End*): it is taken first and
  decided, from its *What this proposes*.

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
