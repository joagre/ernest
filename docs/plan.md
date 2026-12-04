# Plan

The roadmap: what will be built, in what order, and what is built already. Why anything is the
way it is belongs to [`log/`](log/README.md), what the language is to
the report in [`report/`](../report/), how the code is arranged to
[`architecture.md`](architecture.md), and the commands to
[`development.md`](development.md).

Read "Where we are" first, then the milestones to come, in order; the table of every milestone
ends the file. A gap stands in the milestone whose item closes it, a defect of OTP's in
[`otp_bugs.md`](otp_bugs.md), a corner that only a built program meets in
[`known_issues.md`](known_issues.md), and a feature declined in a dated entry of the log; nothing
stands between.

---

## Where we are

**Ernest 0.12.0 is the last release**, of 2026-11-29, and the checkout works toward 0.13.0.
The tag is `v0.12.0` at `71d86e35`, published on GitHub with its archive (the log's *Ernest
0.12.0*). The table's rows for Ernest 0.12.0 and Ernest 0.11.0 say what each holds. No
promise of stability is made, and a change to the language, the standard library or the
libraries is driven by a need met in use and recorded as `docs/language_feedback.md` records
one. Ernest stays at 0.x until someone outside the project depends on it, so that a break
would cost them something, and 1.0 has no date (the log's *Ernest Stays at 0.x*, which keeps
what 1.0 will promise).

**MVP 4.18 is done since 2026-11-29**: the launch. ernest-lang.org is live on ernest-httpd
0.2.0 with the site of 0.12.0, the three applications have released on 0.12.0, the
announcement is the user's, and the old site's repository is archived (the log's *MVP 4.18
Is Done*, which holds its items as the plan last had them).

**The milestone to come** is MVP 4.5. Its section's opening says what it is and names the
log entry that placed it.

**A line stood before the launch**, drawn on 2026-11-19 (the log's *The Line Before the
Launch*): a sentence of the report that a program showed false was mended before it, by a
narrower sentence first, and a reading not yet made, a cost, a question where the report is
true and a report against OTP went to MVP 4.5, where they stand. Since 2026-11-21 a find
that only a built corner shows gets its line in [`known_issues.md`](known_issues.md), and
becomes an item when the user takes it up (the log's *The Short Rules Stay*).

**A finding an item names** is a line of a findings file that is gone, by its reader's letter
and number. One named as the findings' is `findings.md`'s as it stood at `ab68ef61`, the full
review's and the applications'. One named as the release review's is the file's as it stood
at `3051fbf5`, with the user's verdict beneath a decided line. One named as the review's
before 0.12.0 is the file's as it stood at `75347fe9`, the same way.

---

## MVP 4.5 (a request to OTP, a decision on a listener, and what the line left), after the launch

The shell's second round, decided with the user on 2026-09-30 (the log's *The Shell's Second
Round*) and decided again on 2026-10-30 against the attached shell (the log's *The Shell's Second
Round, Decided Again*), and following the launch since 2026-11-05 (the log's *MVP 4.3 Becomes
MVP 4.5*): of its eight items one remained, item 1, which moved to MVP 4.7 on 2026-12-04
(the log's *The Trace After MVP 4.5*), three moved into MVP 4.0's shell, where the
operator's prompt is, and four were dropped with their verdicts in the log.

On 2026-11-19 the milestone took what the line left after the launch (the log's *The Line
Before the Launch*), each item under the number it had in MVP 4.16, and others were found
later. On 2026-11-21 those that only a built corner, a test or the host alone shows became
lines of [`known_issues.md`](known_issues.md), each naming the item it was (the log's *The
Plan Sorted Against the Known Issues*).

**The milestone ends with its release, 0.13.0, and the deploy after it**, their steps in
order under *The release*, after the items.

**The items stand in the order they are taken**, decided with the user on 2026-11-28 (the
log's *MVP 4.5's Order*), each pair of items read for whether one needs what the other
shows, builds or decides, and whether both write one sentence. Item 2 moved to the top on
2026-11-29 (*Item 2 First*), item 197 above it on 2026-12-02 (*A Package Installed
Once* and *Item 197 First*), items 183 and 182 out of the round that day (*Items 183 and
182 Before the Round*), item 2 to the milestone's end that day (*Item 2 Matures to the
Milestone's End*), item 198 after item 197 that day (*A Log Line Captured With No
Time*), item 179 out of the round to between them that day (*Item 179 Before the
Round*), and item 199, made from the round's entry 329, after item 179 on 2026-12-03 (*A
Foreign Value's Text Before the Round*).

**The order, and what each item waits for.** The item taken next is the first below that
waits for nothing. One that waits is passed, and is taken when what it waits for comes,
before whatever is in hand then. An item that closes moves to *Closed*.

| | Item | Where it stands | What it waits for |
|---|---|---|---|
| 1 | 179, `Http` becomes a package | Ernest's side built, and the package built in ernest-http, at its `f951160`, unpushed | the milestone's release, for step 4 of the item and the check of the package's archive |
| 2 | 199, a foreign value's text | built | the milestone's release, which closes it |
| 3 | 198, a log line captured with no time | built | the milestone's release, which closes it |
| 4 | 183, `ern doc --man` writes its pages under `man3/` | built | the milestone's release, which closes it |
| 5 | 182, a type's example and its module's told apart by `ern test` | built | the milestone's release, which closes it |
| 6 | 186, a file read through one open | built | the milestone's release, which closes it |
| 7 | 4, whether `Tcp` hands a listener over | not begun | ernest-httpd's proposal for new code while it serves |
| 8 | the round, items 176 and 177, an area at a time, each with the items under it in the order they stand | open since 2026-12-03, in its first area | |
| 8a | Processes, with item 174 | its families decided; item 174 built, waiting on the release; item 113 closed | |
| 8b | The language's rules, with items 200, 169, 170, 171 and 201 | its families and principle 2's text decided; items 200, 169, 170 and 171 built, waiting on the release; item 181 closed; item 201 built, waiting on the release | |
| 8c | The library, with items 175, 202, 204, 205, 206, 207, 210, 212, 213 and 214 | its families decided; items 175, 202, 205, 206, 207, 210 and 213 built, waiting on the release; item 212 closed; item 214 next, to decide with the user | |
| 8d | The toolchain, the shell and the documents, with items 208, 209, 211, 172, 173 and 203 | its family of an error's help decided, before the library's area closed, for issues 16 and 19; items 208, 209 and 211 built, waiting on the release | |
| 9 | the release | | *The release*'s step 1 |

**The round is in hand**, opened on the user's word of 2026-12-03 (the log's *The Round
Opens, and Its Processes Family*). Its Processes area and the language's rules are done:
their families and principle 2's text are decided (*The Round's Language Rules Family*,
*Principle 2 in Three Cases*), items 200, 169, 170, 171 and 201 are built, and item 181
is closed (*Two Visibilities Stand*). The library's area is in hand: its two families are
decided (*The Round's Library Functions Family*, *The Round's System Modules Family*),
items 175, 202, 205, 206, 207, 210 and 213 are built (*A Line Read for No One, Built*
the last), and item 214 is next, to decide with the user. The toolchain's family of an error's help is
decided (*The Round's Error Help Family*), and items 208, 209 and 211 are built.

### First, `Http` as a package

Item 179 left the round on 2026-12-02 for the place after item 197, closed that day (the
log's *Item 179 Before the Round*): it is decided, its work is mostly a session of its own
beside Ernest's, and it is the release's longest way.

- **179. `Http` becomes a package**, decided with the user on 2026-11-28 with MVP 4.18's
  item 6 (the log's *The Host Does the Work*, *Http Is a Package After the Launch*), and
  taken out of the round on 2026-12-02 (*Item 179 Before the Round*).
  Appendix G's rule does not admit it: the host reads a head's lines and the rest is
  Ernest's own writing of two RFCs. It is listed by name until it moves. `Time` and `Uri`
  ship, so a program over `Http` names one package. A package cannot be named `http`
  while a library of the toolchain's provides `Http` (§11.9), so the release that drops
  the library is the package's floor.

  Its home is a repository of its own, ernest-http, made from ernest-template and
  developed by its own session, as ernest-epx is, decided with the user that day. Its
  version is its own.

  Read against its owners on 2026-12-03 (the log's *Item 179 Read Against Its Owners*),
  four questions decided with the user that day: one session moves the library (*`Http`
  Moved by One Session*), `guide/why.md` names it the exception to the projects' clean
  room (*ernest-http's Library Is the Exception*), E.0's shape rule 11 keeps its example
  with no section (*Shape Rule 11 Keeps Its Example*), and Ernest's documents name the
  package where a reader looks for HTTP (*A Reader Finds HTTP at the Package*).

  What the move changes:
  - G.11 becomes `Unused` and Appendix G's opening loses `Http`; §4.2, §11.1, §11.2 and the
    guide's §7.1 hold a library over another as `Markdown` over `Ansi`, E.0's shape rule 11
    a library that speaks HTTP over `Tcp`, G.10 RFC 3339's date alone, and G.12 the path
    `parse` answers;
  - `web_server.ern` and `fetch.ern` go to the package's repository as its examples, one
    file each over the installed package (item 197); `examples/README.md` and the guide's
    `Tcp` section name the package `http`, one of the projects, with no version, and the
    step that installs it is ernest-http's README's;
  - `/man/libs/` and the installed pages lose `Http`'s, and the site's Projects page lists
    the package with its icon;
  - the tests that hold a library over another hold `Ansi` under `Markdown`, and the tests
    of `Http`, of its two examples and of its bench go;
  - ernest-httpd's manifest names `http`, and the site's deployment,
    `site/deploy/README.md`, still fetches one archive of the server's, which holds the
    packages under its `lib/`;
  - a node that runs a spawned function over `Http` holds the package, by its
    installation or by its own manifest, since a package's shim is each node's to hold
    (§8.7).

  Its steps:
  1. Ernest's side, one commit: the report, the guide, the documents and the code. Built
     on 2026-12-03 (*`Http` Leaves the Toolchain, Built*).
  2. ernest-http made from the template on GitHub, by the user or on the user's word, and
     one commit there by Ernest's session: `http.ern`, its shim and its EUnit test as they
     stood before step 1, G.11's text, the two examples and the pictures, unchanged, at
     the template's layout. It is pushed on the user's word. Made and pushed on
     2026-12-03, ernest-http's `a05f183` (*The Library Moved Into ernest-http*).
  3. An archive of Ernest that holds step 1, `build/archives/ern-0.13.0+4164329d.tar.gz`
     since 2026-12-03, and ernest-http's session started on it on the user's word: it
     takes the template's first step and makes the library a package, the three EUnit
     tests over Ernest's own test helpers, the doc block's paragraph on the load path and
     the citations of G.11 and of Ernest's log written again. Built on 2026-12-03, at its
     `61bf645`: a clone's `make test` passes against that archive's installation. Its
     head since is `f951160`, the examples', which waits unpushed for 0.13.0.
  4. The release's: its note says that `Http` became the package `http` and what a
     program writes, and ernest-http releases on it, before ernest-httpd.

  **Once 0.13.0 is published**, ernest-http's session makes its archive on it, since
  ernest-template's `make release` refuses an `ern` made before the tag, and says so
  by message, decided with the user on 2026-12-03 (the log's *ernest-http's
  Archive Is Tried After the Release*): Ernest's session installs the archive by `ern
  install` into a scratch installation of the release, and builds and runs its two
  examples there as its README says, each in both its ways.

  With the one path argument an example runs itself, as `make test` runs it, and called
  as before the server serves on port 8080 until stopped and the fetch takes a URL and
  a file of certificates, over TLS for an `https://` one. Its session was asked for the
  second way on 2026-12-03, the user's word (*ernest-http's Examples Asked to Keep Their
  First Way*), and took it that day at its `f951160` (*ernest-http's Examples Keep Both
  Ways*), so `examples/README.md`'s "a web server and a fetch over HTTPS" stands.
  What Ernest's session meets is a line of the log or an issue on that tracker.

  What ernest-http's session met of Ernest: issue 45, a reader over `Tcp` tested one piece
  to each read, dropped on 2026-12-03 (*A Reader Over Tcp Is Tested Through Its Read*).

### Then a foreign value's text

Item 199 left the round on 2026-12-03 for the place after item 179 (the log's *A Foreign
Value's Text Before the Round*): a first user meets it in the first minute with a library
of the host's.

- **199. A foreign value's text**, feedback 329 and issue 14 of Ernest's tracker,
  ernest-epx's, taken out of item 176's round with the user on 2026-12-03 (*A Foreign
  Value's Text Before the Round*). `Io.show` wrote a value of a foreign type as
  `<foreign>`, so a value that a library of the host's answers showed nothing at a
  prompt: the release review's Erlang programmer met it at `erlang:memory/0`, ernest-epx
  at a pixmap, and the first user at a matrix of his own package.

  Decided with the user that day and built (*A Foreign Value Is Written as the Host
  Writes It*): the value is written as the host writes its term, on one line, and at the
  prompt the host cuts it at the session's `length` (E.1, §11.2). Issue 14's other half,
  a reader of a tuple, stays not taken (*The Applications' Eighteen Issues, Read*).

  What is left is the release's: its note says that a foreign value is written as its
  term, and issue 14 is answered when the release is out.

### Then what asks little of the user

- **198. A log line captured with no time**, issue 43 of Ernest's tracker, ernest-httpd's,
  taken with the user on 2026-12-02 (the log's *A Log Line Captured With No Time*).
  `Io.log` wrote the time first where the job's lines carry one (E.1, §11.2), and
  `Test.capture` answers what was written (E.24), so a test of a log line passed at a
  terminal and failed where `ern test`'s standard error is a file or a pipe, as in CI.
  Built on 2026-12-03 (*A Log Line Captured With No Time, Built*): under `Test.capture`,
  `Io.log` writes no time (E.1), and ernest-httpd's session was told that day. What is
  left is the release's: its note says that a captured log line has no time, and issue 43
  is answered when the release is out.
- **183. `ern doc --man` writes its pages under `man3/`**, issue 18 of Ernest's tracker,
  ernest-epx's, taken with the user on 2026-11-29 (the log's *The Applications' Eighteen
  Issues, Read*). A page stood in the directory its module's `.erc` has, where `man -M`
  found none, and Ernest's installation, the template and ernest-epx each copied the
  pages into one `man3/`. Built on 2026-12-03 (*The Manual Pages Under `man3`,
  Built*): every page stands in `doc-root`'s `man3` (§11.4), and the template's session
  was told that day. What is left is the release's: its note says where the pages stand,
  and issue 18 is answered when the release is out.
- **182. A type's example and its module's told apart by `ern test`**, issue 17 of
  Ernest's tracker, ernest-epx's, taken with the user on 2026-11-29 (the log's *The
  Applications' Eighteen Issues, Read*). Where a module declares a type and a module of
  the type's name stands beside it, each with an example, both cases were
  `Shapes.Circle example 1`, and a failure's line read alone named either. Decided with
  the user and built on 2026-12-03 (*A Module's Own Example Is Named `module`*): a
  module's own example is `module Shapes.Circle example 1` (§11.2). What is left is the
  release's: its note says that a module's own example is named `module`, and issue 17
  is answered when the release is out.

### Then what a running program meets

- **186. A file read through one open**, issue 30 of Ernest's tracker, found 2026-11-30
  by ernest-httpd's session (the log's *A File Read in Ranges Is Read by Its Path*). Each
  call of `Fs` opens its path anew, which E.17 states, so a file read in ranges while
  another is renamed over it is the old file's first ranges and the new one's later: a
  server that sends a large file a piece at a time sends a body of mixed bytes at a deploy.

  Its proposal was written on 2026-12-02 from probes of the host (the log's *A File Kept
  Open, Probed and Proposed*), and swept that day once built (*The Open File's Proposal
  Swept*): an open file is a process, as a socket and a running program are, opened for
  reading by `Fs.open`, read by `Fs.readAt` and `Fs.statOpen`, and ended by `Fs.close`
  or with its owner. It sets aside a fold over a file's pieces, a read that refuses a file
  that changed, and a hard link of the program's own.

  Decided with the user that day, each in its entry of the log: the mechanism (*An Open
  File Is a Process*), read and not written (*An Open File Is Read*), no `give` (*An Open
  File Has No Give*), `readRange` gone in the release that brings `open` (*`readRange`
  Goes With the Open File*), the names (*The Open File's Names, and the Whole Read Cold*),
  and nothing that asks whether a path still names the open file (*The Open File, Read
  Against Its Owners*). It was read cold by one reader with no sight of the reasoning and
  mended by what the reading found (*The Open File, Read Cold*), and read against its
  owners.

  **Ready**, the user's word of 2026-12-02 (*The Open File's Proposal Is Ready*). The
  report holds it since that day (*The Open File in the Report*): E.17, E.1, E.0's shape
  rule 2, §3.11, §6.9, §7, §8.6, §10, §11.2, §12.3, §12.4, E.21, E.28 and the glossary,
  with `docs/soundness.md`'s *What crosses*. One reader read the sentences cold, and they
  are mended by what it found (*The Open File's Sentences, Read Cold*). It is built
  since that day, `readRange` removed with it (*The Open File, Built*).

  What is left is the release's: its note says that `readRange` went and what to write,
  issue 30 is answered when the release is out, and ernest-httpd's session is told of the
  archive.
- **4. Whether `Tcp` hands a listener over**, feedback 261, added with the user on 2026-11-17
  (the log's *The Server's Answers*, its paragraph *A listener handed over*): a listener
  given to another process, or a listen beside a live one, so that a program takes new code
  with no connection refused between. A decision, and nothing is built: it is read against
  E.0's admission rules first, and then against ernest-httpd's proposal for new code while
  it serves, where that session writes one. Where neither comes, the item closes on a log
  line that drops the entry and says why. It is decided before the release, against E.0
  alone where ernest-httpd has written no proposal by then. A certificate read again without a restart, where
  the site's hook, `site/deploy/certbot-deploy.sh`, restarts the server at each renewal, is
  weighed with it, the findings' *PL2 L17* (the log's *The Runtime at the Host's Limits*).

### Then the questions where the report is true, in one round

Items 176 and 177 are one round, decided by area, each area with the numbered items that
write its sentences, which stand under it below. A line whose verdict writes another area's
sentences moves there as its area opens. The round was placed after the launch, since
a name, a help's text or a second way is decided better with a stranger's first hours as
evidence (the log's *The First Hour Before the Tag*).

- **176. The full review's feedback, decided**, from MVP 4.4's item 5, placed 2026-11-26
  (the log's *The Feedback Held by an Item*): the 36 entries of
  [`language_feedback.md`](language_feedback.md) that the full review and the builds
  around it left once MVP 4.18's item 10 had decided six, 20 of the 21 the release review before 0.11.0 added, entries 321 to 341 but 329, which item 199 took,
  entries 342 and 343, which a build of 2026-11-28 added, entries 344 to 346, which
  the release review before 0.12.0 added, entries 347 to 350, which the build of
  `libs/regex` added, entries 351 and 352, which item 189 added, entry 353, which
  item 194 added, entry 354, which item 186's build added, and entry 355, which item
  197's build added, each a question where the report is true. Nothing is built before
  its verdict.

  They are decided by family, as the review's `decide` round was. The session searches the
  log for each entry and runs its program, and writes a verdict for each line against §0
  and E.0. The user answers once a family, taking a line out to decide it alone. A verdict
  is a change to the report, built as an item of this milestone; a line of
  [`known_issues.md`](known_issues.md); or a line of the log that drops the entry.

  The family left, which the round's toolchain area takes: the toolchain, entries 284,
  286, 302, 315, 316 and 344.

  Decided on 2026-12-03 (the log's *The Round Opens, and Its Processes Family*):
  processes and calls, entries 287, 296, 300, 303, 318, 322, 323 and 325 to 328, nine
  dropped and two written into the guide, and entry 334 moved to the language's rules.

  Decided on 2026-12-03 (the log's *The Round's Language Rules Family*): the language's
  rules, entries 278, 283, 292, 295, 304, 314, 317, 324, 330, 332, 333, 334, 337, 345,
  348, 350, 353 and 354, and 282 of the toolchain's with 348. Sixteen are dropped, 283
  with a line of the known issues; 314 is item 200; 278 is a comment in `io.ern`; and 354
  is a block before the close, which `fs.ern`'s examples take. Entry 286 keeps its number
  for the layout of a long function type and joins the toolchain's, and 308 was item
  181's and is dropped with it (*Two Visibilities Stand*).

  Decided on 2026-12-03 (the log's *The Round's Library Functions Family*): the library's
  functions, entries 275, 277, 279, 280, 288, 298, 306, 307, 310, 321, 331, 336, 338 to
  343, 347, 349, 351 and 352. Entries 275, 288 and 341 are item 206, entry 351 is a
  sentence of G.13, and 18 are dropped.

  Decided on 2026-12-03 (the log's *The Round's System Modules Family*): the system's
  modules and the terminal, entries 271, 285, 290, 291, 293, 299, 311, 319, 335, 346 and
  355. None is built: entries 285 and 311 are lines of the known issues, nine are
  dropped, and issue 48 of the tracker closes with entry 285's verdict.

  A line that a later release review files as `felt` while the round runs joins its
  family.
- **177. The release review's questions, decided**, from MVP 4.4's item 5, placed
  2026-11-26 (the log's *The Release Review Before 0.11.0, Decided*): the 54 `decide`
  lines of the review before 0.11.0 that are questions where the report is true, a recut,
  a name, a second way, a help's text or a rule a program does not show false. A line is
  `findings.md`'s as it stood at `3051fbf5`, the last commit that holds it, with the
  user's verdict beneath it.

  They are decided by family as item 176's entries are, in one round with them, the names each
  after its word is searched across the report, the code and the shell
  (`docs/reviews/release.md`):
  - a job's says and refusals, *P3 5*, *P3 8*, *P3 9*, *P3 15*, *P3 10*, *E2 3*, *P3 16*,
    *C5 clarity 12*, and from the known issues since 2026-12-03 the release review's *P 2*:
    a foreign call into a module whose file the host refuses faults with `the host cannot
    load m.beam`, and the host's reason, which the job has, is written nowhere, the
    emulator's report left out by `ern_cli`'s `said_otherwise/2` (§12.3, §11);
  - the report's recuts, *P1 20*, *P1 14*, *P1 18*, *P3 14*, *P2 21*, *P2 22*, *P2 23*,
    *P2 35*, *P3 Rules that buy little*, *P1 16, K 9, K Kept*;
  - which page owns a fact, *U1 12*, *N 18*, *U1 20, N Leftovers*, *N 23, M27, M28, M29,
    L26, U2 18, N Leftovers*, *U2 17*, *U2 15*, *M12*;
  - the library's names, *P2 31*, *P2 33*, *P2 32*, *U1 15*, *N Names*, *N Names*, *N
    Names, E3 L1*, *N 29*;
  - what the guides show, *N 17*, *L27*, *L6*;
  - the library's promises, *P2 27*, *E1 C3*;
  - Appendix H, *P3 12*;
  - a second way, *P1 4*, *U1 17*, *P3 11*;
  - alone, *E3 C7*, *N 7*.

  Decided on 2026-12-03 (the log's *The Round Opens, and Its Processes Family*):
  processes, monitors and waits, *P1 8*, *P1 9*, *P2 30* and *P2 34*, each dropped.

  Decided on 2026-12-03 (the log's *The Round's Language Rules Family*): the type rules,
  *P1 11* and *P1 12*, each dropped, and two of the parts 0.11.0 left open, *K 3*, a
  sentence of §4.8, and *K 5*, item 170's.

  Decided on 2026-12-03 (the log's *The Round's Error Help Family*): an error's help,
  *C1 3*, *P1 21*, *P1 3*, *K 2*, issues 16 and 19 of Ernest's tracker, the help of
  `compare` on a type of another module, and the two helps of a private member, with the
  review before 0.12.0's *U 9*, *M 15*, *N 9, M 13, L 3*, *P 10*, *C1 6* and the round's
  *18*: item 208, but *M 15*, a line of the known issues, and `pub` and `Nil`, dropped.

  With them, the parts that ten lines made for 0.11.0 left open: the text of `ern test`'s
  refusal of a copy (*P3 1*) and of the advice to compile a module first (*N 6*); the message
  that names `Foreign.Term` for an alarm (*K 6*); whether `Markdown.render` escapes a control
  character (*S 2*); whether `Fs.makeTempDir` removes a directory another wrote into (*S 4*) and
  the two checks become one (*S 5*); and whether an interface's values are checked as it is read
  (*C2 D4*).

  Principle 2's standing text, which four readers found unclear on 2026-12-01, was decided
  with the user on 2026-12-03 (the log's *Principle 2 in Three Cases*): §0 states three
  cases, the first a list of five things with the forms each has admitted.

  And the lines the review before 0.12.0 filed, decided with the user on 2026-11-29 (the log's
  entries of that day, from *The Release Review Before 0.12.0, Its Readers* to *The Round Read
  Cold*), each named as that review's:
  - an error's help and what a job says, *N Mistakes A*, *L 12*, *M 14*, *N 17* twice, *M 20*,
    *N Mistakes C*;
  - the report's recuts, *P 11, K 14, K Kept*, *P Copies, K 19, K Kept*, *P 8, P Copies*, *P
    Copies* on §4.8's help, "operator" in two senses, and the round's *4*, "form" and
    "primitive" for one thing;
  - the library's names, the ten *N Names* and *N 19*;
  - which page owns a fact, *N Kept, M Things kept, N 6*;
  - the guides' recuts, *M 8*, *N 10*, *N 12*, *N 15*, *N Kept*;
  - what the guides show, *M 10*, *L 6*;
  - alone, the round's *6*, whether a host's text of digits and `.` alone is looked up as a
    name.

#### Processes

Item 176's *processes and calls* and item 177's *processes, monitors and waits* are
decided, and item 113 is closed. What is left:

- **174. A call's wait is marked**, from the findings' *H54*, decided with the user and
  built on 2026-12-03 (the log's *A Call's Wait Is Marked, Decided*, *A Waiting Fault's
  Sentences, Read Cold* and *A Call's Wait Is Marked, Built*). A fault that stands in a
  mailbox is met at the `receive` that reaches it and at no other wait (§6.3), and a
  call's wait and a sleep's cost the same whatever waits in the mailbox (§10, §12.9).

  What is left is the release's, three lines of its note. Among what a program changes:
  a fault that stood in a mailbox was met at a sleep, a call's wait or a load's and is
  met at a `receive` alone, so a process that comes to no `receive` meets none, a
  `monitor` whose wrap faults among its uses. Among the changes: a call's wait and a
  sleep's no longer grow with the messages waiting; and a supervised child whose function
  runs a `restarting` of its own no longer loses its supervisor's ask at that function's
  fault, which hung its group.

#### The language's rules

Item 176's *the language's rules* and item 177's *the type rules* are decided. Nothing
is left of the area. Items 201, 200, 169, 170 and 171 wait on the release.

- **200. A pattern in parentheses**, feedback 314, decided with the user and built on
  2026-12-03 (the log's *The Round's Language Rules Family* and *A Pattern in
  Parentheses*). Appendix A's `AtomPat` has `"(" Pattern ")"`, and a pattern in
  parentheses is that pattern (§5.10): `(Some(v) as head) :: rest` names a cons's head.
  With it, §4.8 and §4.9 say what a member whose declaration writes arguments of its own
  is used at, the release review's *K 3*.

  What is left is the release's, two lines of its note among the changes: a pattern may
  stand in parentheses; and `()` where a pattern stands and a `,` after an expression or
  a pattern in parentheses, `(a, b)`, have a help that writes `Unit` and the tuple.
- **169. A block's `let` keeps one type**, from MVP 4.4's item 4, the findings' *W23*,
  decided with the user and built on 2026-12-03 (the log's *A Block's `let` Keeps One
  Type*, *A Negated Number Literal Is a Value* and *The Help Names the Parameter to
  Annotate*). The rule of §3.9 and §4.6 stays: neither one list of generalized values
  for a top-level `let` and a block's is taken, nor the release review's *P1 10*, no
  block `let` generalized. A negated number literal is a value (§4.6), and the help of a
  requirement that no signature can name (§4.9) names the lambda's parameter to
  annotate, a parameter that is a pattern written as its pattern there and in §4.8's
  help.

  What is left is the release's, two lines of its note among the changes: a top-level
  `let` that holds a negated number literal beside a function is generalized, `let t =
  #(fn(x) = x, -1)`, where it was refused or had its function's effect written as none;
  and a help that names a parameter writes one that is a pattern whole,
  `` `#(a, b) : ...` ``, where it wrote a name inside it, which no program can annotate.
- **170. A prelude type's members written with their prefix**, from the findings' *P1 18,
  K 27*, with the release review's *K 5* and feedback 312, built on 2026-12-03 (the log's
  *A Prelude Type's Members Written With Their Prefix*). The standard library module of a
  prelude type declares each member with the type's name, `export fn Int.compare` (§4.8),
  and the exception's sentences go, two of §4.2 and one of §4.8. A fill takes no field
  from a member (§5.6), and both refusals have one text. Feedback 312 is dropped: the five
  bodies of `compare` stay.

  What is left is the release's, one line of its note among the changes: a fill of a
  field named as a member, `Ops(..Int)` or `Ops(..Coin)` with a field `compare`, is
  refused with one text whose help adds `=compare` beside the namespace, where it was told
  to write `compare` or that the type had no `compare`.
- **171. A member's heading in `ern doc`**, from the findings' *P1 17, PL1 L21* and *C3
  Clarity 3*, decided with the user and built on 2026-12-03 (the log's *A Member Headed by
  Its Form* and *A Member Headed by Its Form, Built*). §4.2's rule against a member and a
  value of the module of the type's name sharing a name goes with its error. A member is
  headed by the form a program writes at its type, `Geo.Vec(Int) + Geo.Vec(Int)` (§11.4),
  which names its example's case, its `:doc` and its `:browse` line (§11.2). A member's
  qualified name in a form is no value's (Appendix H). The defect item 170's build found
  is fixed with it.

  What is left is the release's, three lines of its note. Among what a program changes: a
  `compare` that the module of a type's name exports is no longer taken as the order of a
  type that declares none, so `compare` and `<` on that type are refused where they ran
  that function. Among the changes: the module of a type's name may declare a `compare` or
  a `negate` beside the type's member, which was refused; and a member's page, its doc
  example's case and `:doc` name it by its form, `compare(Int, Int)`, where they named
  `Int.compare`, `:browse` names each run of members by their operands' type, and the
  form's version is 4.
- **201. A field selected of a type another module keeps private**, found 2026-12-03 by
  the cold reading of item 181's proposal, decided with the user and built that day (the
  log's *A Module Private to Its Namespace, Proposed*, *A Private Type's Fields Outside
  Its Module* and *A Private Type's Fields Outside Its Module, Built*). An exported
  function may receive its module's private message type (§4.2), so a module that calls
  it receives such a value, and `m.count` on it, and a record update's path through it,
  each ended the compiler with an internal error. Outside the module that keeps a type
  private, its fields have no selectors (§3.5), and a path reaches neither such a type
  nor an abstract one (§5.6); both are refused with one text (§11.5).

  What is left is the release's, two lines of its note among the changes: a field
  selected of a value whose type another module keeps private, and a record update's
  path through one, are refused, `Epx.Msg is a type Epx keeps private, and its fields
  are its module's alone`, where each ended the compiler; and a path through another
  module's abstract type says `Random.Seed is abstract, and its fields are its module's
  alone`, where it named the type's constructor or counted its constructors.

#### The library

Item 176's *the library's functions* and *the system's modules and the terminal*, item 177's
*the library's names* and *the library's promises*, and:

- **175. What `Markdown` gives a tool that reports a line**, feedback 320, from the
  findings' *T8*, and issue 20 of Ernest's tracker, ernest-template's, a design first
  (the log's *The Applications' Lines Decided* and *Issue 20, the Template's Markdown
  Line*), decided with the user and built on 2026-12-04 (*What `Markdown` Gives a Tool
  That Reports a Line* and *What `Markdown` Gives a Tool That Reports a Line, Built*). No
  block of `Markdown.parse` carried its line, so each reader that reports a line read
  Markdown itself, and they differed over a fence. `Markdown.located` answers each
  heading, paragraph, code block, thematic break, HTML block and table, those in a quote
  or a list among them, in order, each with the number of its first line, a code block's
  being its code's (G.2). `tools/words.ern` and `tools/documents.ern` read by it; the
  template reads by it in its own session once the release is out.

  What is left is the release's, one line of its note among the additions:
  `Markdown.located` answers a document's blocks with the number of each one's first
  line, for a program that reports a line; and issue 20 is answered when it is out.
- **202. A `Forever` form answers as its twin**, issue 46 of Ernest's tracker,
  ernest-http's, decided with the user and built on 2026-12-03 (the log's *The Release's
  Ask, Five Issues Read*, *A `Forever` Form Answers as Its Twin, Read Cold* and *A
  `Forever` Form Answers as Its Twin, Built*). `Tcp.acceptForever`, `Tcp.readForever` and
  `Os.readForever` answer as `accept` and `read` do, but for `Left(Timeout)`:
  `Left(Closed)` on a listener, a socket or a program that has ended or ends, where each
  faulted its caller unless its callee held the call (E.18, E.23). The cause `callee was
  closed` is gone from §6.6 and from the runtime, §7.4 loses its example, and §8.6 says
  that a process runs on until the end ends it. It reverses one clause of *What a Library
  Function Answers* of 2026-11-23.

  What is left is the release's, three lines of its note. Among what a program written
  for the last release changes: the three functions answer `Left(Closed)` on a listener,
  a socket or a program that had ended or ends while they wait, however it ended, where
  they faulted with `callee was killed`, `callee had ended`, `callee was closed` or the
  callee's fault (E.18, E.23), so a loop that calls one again at each `Left` now spins
  where the fault ended it. Among the changes: a process waiting in one of them when the
  entry process returns is answered and runs on until the program's end ends it (§8.6);
  and a caller of `Address.callForever` on a socket, a listener or an open file that the
  program closes while it waits faults with `callee returned without answering` (§6.6).
- **205. A read or an accept its caller left**, found 2026-12-03 by the cold reading of
  item 202's sentences, decided with the user on 2026-12-04 (the log's *A Wait a Restart
  Left Is Dropped*). A supervisor's child that waited in `Tcp.acceptForever` and was
  restarted with a sibling left its accept at the listener, which took the next
  connection for the old run, and a read left at a socket or at a program lost the next
  piece the same way.

  A read or an accept whose caller has ended or restarted before it
  is answered is dropped as one that timed out, having taken nothing, an accept whose
  caller has ended among them, and a restart drops the one its process waits in before
  the new run begins (E.18, E.23). A connect whose caller restarts runs on, and a socket
  opened for a caller that has restarted lives on with no address held (E.18).

  Built on 2026-12-04 (*A Wait a Restart Left Is Dropped, Built*): the wait of a read's
  or an accept's call that takes a restart tells its callee, a socket and a program drop
  the read it names, and a listener, which watches each accept's caller, ends the
  accept's worker. Found and fixed with it: `Process.owned` listed a resource that only
  watched a process for its read or its accept, and listed one twice for its owner
  waiting in its own read (E.21).

  What is left is the release's, three lines of its note. Among what a program changes:
  an accept whose caller has ended takes no connection, where it took the next one and
  closed it. Among the changes: a read or an accept whose caller restarted while it
  waited, a supervisor's child restarted with a sibling among them, is dropped, where it
  took the next piece or the next connection for no one; and `Process.owned` lists each
  resource once, and none that the process only reads or accepts on.
- **213. A line read for no one**, found 2026-12-04 by item 205's reading and decided
  with it (the log's *A Wait a Restart Left Is Dropped*). Standard input reads the next
  line for a reader that has ended or restarted before the line comes, and the line is
  lost: a reader killed in `Io.readLine`, and one restarted with a sibling, each lost
  the first of three lines. §12.1 gains E.18's rule: a read of standard input whose
  caller has ended or restarted before it is answered is dropped, and its line or its
  bytes wait for the next read.

  It is an item of its own since `Io.readLine` reaches
  standard input by `Address.callForever`, which tells its callee nothing, and since an
  ended reader loses the line too. Its sentences are E.23's three for a running
  program's read (*A Line Read for No One*).

  Built on 2026-12-04 (*A Line Read for No One, Built*): `Io`'s reads stay
  `callForever`, whose wait tells standard input's process alone of a restart, and
  standard input watches each read's caller while its input is open and keeps what
  arrived for the next read. Found and fixed with it: an end of input that came with
  bytes in one opening stayed in standard input's mailbox, and on a terminal the next
  read waited past it.

  What is left is the release's, two lines of its note among the changes: a read of
  standard input whose caller ended or restarted while it waited, a supervisor's child
  restarted with a sibling among them, is dropped, where it took the next line or bytes
  for no one; and an end of input that comes with the bytes before it is the next
  read's, where on a terminal that read waited for more.
- **214. `Os.run` whose caller restarts leaves its program**, found 2026-12-04 by the
  cold reading of item 205's sentences and run that day. E.23 has `run` leave no process
  behind. A supervisor's child restarted with a sibling while it waits in `Os.run` keeps
  the program it ran, which runs on with no address held: the child owned two processes
  before the restart and four after it, the old run's among them. It is older than item
  205. To decide with the user: E.23's sentence, or the program killed where the caller
  restarts, as `Process.run`'s process is (E.21). The program is `run1.ern` of the kept
  probe `mvp45_item205/`.
- **206. Three functions of the library's, and an example**, entries 275, 288 and 341 of
  item 176 and issue 7 of Ernest's tracker, ernest-httpd's, decided with the user and
  built on 2026-12-03 (the log's *The Round's Library Functions Family* and *Three
  Functions of the Library's, and an Example, Built*). `String.lines` splits by the
  bytes, over a function of the host's (E.5). `Char.isAsciiLetter` is the letters `A` to
  `Z` and `a` to `z` alone (E.6), and a tag's and a declaration's first letter in
  `libs/markdown` and an Ernest name's in the shell's completion take it.
  `String.endsWith` and `String.stripSuffix` count the suffix back from the text's end.
  `examples/wc.ern` counts a line that ends with a carriage return and a line feed.

  What is left is the release's, three lines of its note, and issue 7 is answered when
  it is out. Among what a program changes: `Markdown.parse` reads a tag's and a
  declaration's first letter as an ASCII letter, as CommonMark does, so `<Ωx>` alone on
  its line is a paragraph where it was a `Raw` block. Among the changes: `Char.isAsciiLetter`;
  and `String.lines`, `endsWith` and `stripSuffix` cost a fraction of what they did,
  `lines` about the host's split, and `examples/wc.ern` counts a line that ends with a
  carriage return and a line feed.
- **207. A handshake's text on one line**, issue 51 of Ernest's tracker, ernest-httpd's,
  decided with the user and built on 2026-12-03 (the log's *A Handshake's Text on One
  Line* and *A Handshake's Text on One Line, Built*). A handshake that fails answered
  `Other(text)` with the host's description and a line feed inside it, so `Io.errorText`
  after a program's own words wrote two lines. A line feed in the host's description,
  with the white space around it, is one space (E.1).

  What is left is the release's, one line of its note among the changes: an
  `Other(text)` that holds the host's description stands on one line, so a handshake
  that fails reads `...Fatal - Bad Certificate selfsigned_peer` where the reason stood
  on a second line; and issue 51 is answered when it is out.
- **210. A pattern matches code points**, issue 52 of Ernest's tracker, ernest-template's,
  decided with the user and built on 2026-12-04 (the log's *A Pattern Matches Code
  Points* and *A Pattern Matches Code Points, Built*). `Regex.contains` found `e` in
  `"e\u{301}"`, where `String.contains` does not, and G.13 said only that a pattern
  matches characters. G.13 says that a pattern matches code points, and a match may
  begin or end inside a grapheme; a case of the library's holds it, and the library's
  page says it.

  What is left is the release's, one line of its note among the changes: G.13 and
  `Regex`'s page say that a pattern matches code points, so a match may begin or end
  inside a grapheme, where `String`'s searches match whole graphemes; and issue 52 is
  answered when it is out.
- **204. Whether a socket's buffer grows as it is read**, from the known issues, taken up
  on 2026-12-03 (the log's *The Known Issues Read Before the Release*).
  `ern_tcp_tests:buffers_as_read_test` holds E.18's sentence that a socket's buffer for
  receiving grows as it is read. It failed under `make test`'s load on 2026-12-02 and
  under `make test-full` at a load of 30 on 2026-12-03, the run after passing each time:
  after 32 MB were read the host's `recbuf` still held `net.ipv4.tcp_rmem`'s second
  number, 131,072. One diagnosis, before the release: either the kernel grows the buffer
  only at some rate of reading and the sentence promises more than the host gives, or
  the test fails under load alone.

#### The toolchain, the shell and the documents

Item 176's *the toolchain*, item 177's other families and the parts 0.11.0 left open, and:

- **208. A help for a first slip**, item 177's family of an error's help with issues 16
  and 19 of Ernest's tracker, ernest-epx's, decided with the user on 2026-12-03 (the log's
  *The Round's Error Help Family*), and built on 2026-12-04 (*A Help for a First Slip,
  Built*). A help is given where the refused token, where it
  stands, means one thing that Ernest writes otherwise, or two that one text names, and a
  reader met it. §11.5's helps of a token stand in one table, first row that fits, which
  gains Erlang's spellings, the words that got ``a call is written `f(x)` ``, `open`, a
  default parameter, an `=` after a selection, and issue 16's `..`, `_` and `|` in a
  pattern, with the parser's helps the report held nowhere.

  The checker's and the shell's helps gain a capital variable, a module in lowercase, `Ok`
  and `Error`, `Int.toString`, a request without its `Reply`, a call of a `Reply`, a call
  short of arguments, a misspelled namespace, `spawn(loop(0))` where the call answers
  `Unit`, `quit` at the prompt, a lone `#` before `{`, issue 19's names that begin with
  the one written, and the three member helps. §3.9 gains a recursive group's help at
  another count of parameters, §11.5 the help of a function's effect inside another type,
  §2.1 the error of a character that begins no token, and E.28 a result that is a
  variable standing nowhere else. The equality mark is refused at the mark in the four
  places §4.7 already names. At the prompt, an input that ends with a `.` runs at once.

  What is left is the release's, two lines of its note among the changes: about thirty
  slips of another language's spelling, Erlang's first, have a help that names Ernest's,
  and a name that begins one to three names a module exports is told of them; and an
  interface is at format 14, so a unit compiled before is compiled again. Issues 16 and
  19 are answered when it is out.

- **209. A call that never returns, given as an argument**, found beside item 208,
  decided with the user and built on 2026-12-04 (the log's *A Call That Never Returns,
  Given as an Argument* and *A Call That Never Returns, Given as an Argument, Built*).
  `spawn(tick(0))`, where `tick` neither returns nor receives, built and ran `tick` in
  the caller, and so did `Process.run(tick(0))` and `Upgrade(next = loud(0))`. §5.2
  refuses a call of a generalized name whose result is `Never` or a variable of its own
  standing nowhere else, given as an argument, a callee, an operand, an element, a
  field's value or a base, with §11.5's place, message and helps.

  What is left is the release's, one line of its note among the changes: a call that
  never returns is refused where it is given as an argument, an operand, an element or a
  field's value, so `spawn(tick(0))` is told to write `spawn(fn() = tick(0))`, and
  `Optional.withDefault(o, fault("none"))`, which faulted whatever `o` held, is refused.

- **211. The lambda help wherever the lambda fits**, found by item 209's last cold
  reading, decided with the user and built on 2026-12-04 (the log's *The Lambda Help
  Wherever the Lambda Fits* and *The Lambda Help Wherever the Lambda Fits, Built*). `let served = Process.run(serve(0))`, `serve` receiving, was told
  ``run serve in a process of its own with `Process.run` ``, which it did, and in `main`
  to give `main` a mailbox type. §11.5 has one rule: a call given in one of §5.2's places
  where a function of no parameter is expected and the lambda fits has the help that
  writes the lambda, for §5.2's refusal, and, where the call answers no function, for a
  mismatch at the call and for the call's effect error.

  What is left is the release's, one line of its note among the changes: a call given
  where its lambda was meant is told to write the lambda wherever the lambda fits, for
  its effect error and for a mismatch too, so `Process.run(serve(0))` reads
  ``write `Process.run(fn() = serve(0))` ``.

- **172. Whether a definition is still "lacked"**, from the findings' *PL1 L16, PL1 L24*.
  §12.7 has a unit export what its module exports, and a definition held in no exporting
  unit lacked, on one bench row of 19.5% from 2026-10-11, before the emitter's calls
  changed on 2026-10-27. The row is read again; where it is gone, a unit exports all and
  "lacked" goes, decided with the user.
- **173. Where a private format stands**, from the findings' *P3 11* (the log's *The
  Report Recut*). A floor is one release of `ern` on one major release of OTP, so every
  reader of a definition's form, and of §12.6's frames, is the toolchain that wrote it,
  and Appendix H's 140 lines bind no second builder. To decide with the user: the layout
  in the report, or in the design notes with the report keeping what a program sees, what
  a form holds and what makes two definitions one. `docs/soundness.md` cites the layout
  and follows.

  Item 177's *P3 12*, a binding's form holding its name, changes the same layout and is
  decided with it.
  Decided with it, from the known issues since 2026-12-03: the form's version and the
  protocol's version in the cookie decide nothing that `ern`'s major and minor do not,
  since a patch moves neither and a release that changes a frame or the form is a minor
  (§8.7, §12.5, Appendix H), read 2026-11-23 by the full review (the log's *The
  Toolchain's Jobs*, *The Ten of the Cold Reading*).
- **203. A doc root that two source roots share**, from the known issues, taken up on
  2026-12-03 (the log's *The Known Issues Read Before the Release*). A run of `ern doc`
  removes each document and page of a module under the directory documented whose source
  is gone (§11.4), and for the manual pages that is every `Ernest.*` page of `man3` whose
  module the run did not take: a run over one project removes another's pages from a
  directory of `man`'s path that both were given as their doc root. Read from
  `ern_build:sweep_pages/5` by item 183's build. To decide with the user: §11.4 says that
  a doc root is one source root's, or the sweep takes a project's own pages alone.

### The release

The milestone has one release, 0.13.0, a minor, decided with the user on 2026-11-28 so
that there is one release review and what breaks a program breaks it once. It is item
179's "release that drops the library". `docs/reviews/release.md` owns how each of its
steps is run; what stands here is this release's own, in the order it is taken. A push, a
publication, a message that asks another session for work, and the deploy each wait for
the user's word. The milestone closes once the site is deployed: items 2, 167 and 185,
which no step waits for, went to MVP 4.7 on 2026-12-04 (the log's *The Release's Steps in
One Place*).

**1. What it waits for.** The review starts once item 179 and the round are built and
item 4 is decided, against E.0 alone where ernest-httpd has written no proposal by then.
The tag waits besides for two things:
- every issue of Ernest's tracker answered, the user's word of 2026-12-03 (the log's *The
  Release's Ask, Five Issues Read*): built for the release, or closed with its verdict.
  Issue 20 is item 175's (*What `Markdown` Gives a Tool That Reports a Line, Built*),
  issue 52 is item 210's (*A Pattern Matches Code Points*),
  issues 16 and 19 are item 208's, decided with their family (*The Round's Error Help
  Family*), and issue 48 is closed with its verdict (*The Round's System Modules
  Family*). Issues 22 and 38 are `Http`'s, built in ernest-http. Every other open issue
  is built;
- [`language_feedback.md`](language_feedback.md) empty at the tag, the user's word of
  2026-12-04 (*The Release With No Feedback Left*): each entry decided as a report
  change, an item, a line of the known issues or a drop. Of its nine entries, six are
  the toolchain area's family, 261 is item 4's, and 356 and 357, found by item 175's build,
  are the library area's; entries 313 and 320 left the file on
  2026-12-04, decided as MVP 4.7's item 1 and as item 175. An entry a build of the round
  adds is decided in its area, and the release review's in a family of their own between
  the review and the tag.

**2. Before the tag.** The review, `docs/reviews/release.md`'s steps 1 to 4 and 6, and
beside it, the user's word of 2026-12-03 (the log's *What the Release Waits For Beside Its
Review*):
- nodes of the release's commit exchange code and calls across a network, on the two
  machines kept for that, since the form's version and a call's wait changed and no step
  of the review runs two machines;
- the fresh clone's `make test-full` passes with no test run again: item 204 reads the
  socket buffer's test, and the terminal's test that failed once (the known issues) is
  read where it fails in the clone;
- the site's largest file is measured with `make site` once the round's last sentence is
  in, against its bound of 419,430 bytes: the two `tls` listeners take 64 connections each
  where they took 80, so that 128 connections of five times the file stay within 256 MiB
  (`site/deploy/README.md`). `report/language.html` was 325,177 bytes at 0.12.0 against
  the 335,544 the 80 allowed, and about 334,700 by the report's growth since;
- the release's note, `CHANGES.md`'s section, is gathered from the lines each item holds
  for it under *What is left is the release's*: items 179 (its step 4), 199, 198, 183,
  182, 186, 174, 200, 169, 170, 171, 201, 202, 206, 207, 210, 175, 208, 209 and 211, and
  any item the round builds after them.

The four sessions beside Ernest's try no candidate before the tag: each runs its own tests
on the published release, at step 5.

**3. The tag**, by `docs/reviews/release.md`'s step 5: the `since` of each new export, the
signed tag, the archive and its checksum, and `make version V=0.14.0`. The push of `main`
and the tag, the release on GitHub, and the About text wait for the user's word.

**4. Once it is published.** Each built issue of Ernest's tracker is closed by a comment
that names the release, issues 22 and 38 with a comment that the library and the fix are
ernest-http's. *Where we are* and the table of milestones name Ernest 0.13.0.

**5. The other repositories, in turn**, the user's word of 2026-12-04 (the log's *The
Sessions Try the Release, Not a Candidate*), each session started by the user, its own
tests run on the published release:
1. ernest-template's session is told that 0.13.0 is out and pointed at an installation,
   and makes a release of its own, pushed: the tag item 197 asks for, since ernest-epx's
   first user types `make install` there (*The Template and ernest-epx on the Release's
   Day*).
2. ernest-http, ernest-httpd and ernest-epx are asked to take the files the template
   gives them at that tag, as a copy takes any tag.
3. ernest-http, which item 179 makes, readies its release on its floor, its archive first
   tried by Ernest's session as item 179 says, and releases before ernest-httpd, whose
   manifest names `http` (*ernest-http Before ernest-httpd*). Its head, `f951160`, waits
   unpushed until then.
4. ernest-httpd and ernest-epx release. ernest-httpd's session is told of the release's
   archive, `readRange` gone (item 186); ernest-epx's was told on 2026-12-02 that it
   releases on 0.13.0 (*ernest-epx Told of Its Release*).

**6. The deploy**, the first from `site/deploy/` (the log's *The Site's Deployment
Built*), once ernest-httpd has released on 0.13.0: the site built from the tag, the new
Ernest, the server and the image together, by `site/deploy/README.md`'s *A new Ernest*,
*A new server*, *A new site* and *A changed configuration*. Until then the site stays as
it runs, Ernest 0.12.0 under ernest-httpd 0.2.0, the user's word of 2026-12-01:
ernest-httpd 0.3.0 is not deployed on its own.
- The machine's `node/config.json` takes `limits.connections` at 64 where it holds 80,
  so that the largest file measured at step 2 stays within its bound.
- Ernest's session installs the server from its release archive as the server's README
  tells a stranger, its first outside user (*The Site's Deployment Comes to Ernest*), and
  files what it meets on ernest-httpd's tracker. The smoke test is tried from the
  installation, with no unpacked archive, a gap there the first issue filed.
- `site/deploy/README.md` is written to the releases installed: step 5's quote of `ern
  config`'s refusal of `--listen`, issue 3's text, built after 0.12.0; step 6's sentence
  on a key that is not the certificate's, item 180, with the server's words for the
  refusal; step 8's `listening on` lines, which say the listener's kind after the port
  from ernest-httpd 0.3.0, out since 2026-11-30; and step 8's `Io.Denied` at a port below
  1024 and step 11's `make smoke` `failed:` lines, which ernest-httpd writes as an
  `Io.Error` by `Io.errorText` from its release after 0.3.0.

### Closed

- **212. Whether a key's answer races the entry process's end**, from the known issues,
  diagnosed and closed 2026-12-04 (the log's *Whether a Key's Answer Races the Entry
  Process's End, Diagnosed*). `ern_tty_tests:key_after_subscription_unreadable_test`
  failed now and then, its `wait(answer)` finding nothing. The entry process can be ended
  by its fault before it has run on from the subscription's answer, an order the host
  allows and no load is needed for, and §12.1 and §12.5 promise no other. The test
  assumed the order; it holds now the fault and that the terminal's process answered the
  subscription. The runtime is unchanged.
- **181. A declaration that a package's modules see and its users do not**, issue 13 of
  Ernest's tracker, ernest-epx's, and feedback 308, closed 2026-12-03 (the log's *A Module
  Private to Its Namespace, Proposed* and *Two Visibilities Stand*). Not built: a
  declaration stays exported to every program or private to its module (§4.2). A package
  of several modules copies what its modules share, or exports it from a module of its
  own, which it keeps from 1.0.0 (§11.9). The proposal that weighed five forms was swept
  that day and stands at `5c5f20ed` (*The Private Modules Proposal Swept*).
- **113. A process for each address that crossed**, feedback 265, closed 2026-12-03 (the
  log's *A Check Lasts as Long as Its Target*). A check of what foreign code sends lasts
  until the process its address names ends, as §8.4 has it, and nothing ends it sooner.
  The guide's §8.5 says what an address given to foreign code costs and the two ways to
  give one that ends: one address with what tells the requests apart in the message, or
  a process of the request's own.
- **197. A package installed once**, closed 2026-12-02 (the log's entries of that day from
  *A Package Installed Once* to *The Documents of a Package Installed Once*). A package
  installed once by `ern install` is used in any directory with no manifest, no `lib` and
  no flag. The installation holds a package of its own, `build/package`, which a job with
  no manifest takes as its root package and `ern install` and `ern uninstall` alone write,
  and `make install` of a new Ernest keeps it but each package's build. Report §11 holds
  it, the guide's 9.6 opens with it, and ernest-template's issue 20 gives a library its
  `make install` by it. Its proposal stays until its first user has read it, the user's
  word (*The Proposal Kept for Its First User*).
- **165. A test of the node's file that fails where `TMPDIR` is long**, closed 2026-11-29
  (the log's *A Socket Bound by Its Name*). Three tests bound a Unix socket at a path under
  the run's directory, which passed the 108 bytes the host holds where `TMPDIR` is long, as
  a session's scratch directory is; each binds it by its name from its own directory now.
- **184. ernest-httpd a server for anyone, and ernest-lang.org's deployment Ernest's**,
  closed 2026-11-30 (the log's *The Site's Deployment Built*). ernest-httpd's `deploy/`
  and its design's paragraphs on the site's machine moved to `site/deploy/` and
  `docs/design/site.md`'s *The deployment*, one commit in each repository, the server's
  configuration with its `shell` and a rule of `sudo` among them, and `make test-site`
  holds what the configuration, the unit, the image and the steps must agree on with the
  site. The user installs the rule by step 8 of `site/deploy/README.md`, and the
  release's deploy is the first from here (MVP 4.5's *The release*).
- **3. A request to OTP that `os:set_signal/2` take `sigint`**, closed 2026-11-30 (the
  log's *The Interrupt Was Asked of OTP in 2021* and *The Interrupt's Request Is Left With
  OTP*). The request stands at OTP as
  [erlang/otp#4583](https://github.com/erlang/otp/issues/4583), open since 2021-03-05, and
  Ernest adds no comment and no pull request to it, decided with the user. §8.6 stands:
  the interrupt ends a program at once and tells no subscriber, and `ern test` names no
  case that runs at one, the findings' *B5*. `docs/otp_bugs.md`'s opening names the issue,
  so that the release review reads its state. Were it granted, a first interrupt would be
  a termination and a second would end the program at once, decided then.
- **118. What a listed peer's dial meets while a node ends**, closed 2026-11-30 (the log's
  *A Node Whose Program Has Ended Answers at Once*). A node whose end waited on a stalled
  standard output answered a peer's find, spawn and compute only at the flush's end, and
  told and answered how busy it was meanwhile. From its processes' deaths it now answers
  `Unreachable` at once and tells no peer, which §8.7 states, and a node tells none between
  two runs of `ern test`. The mechanism the item named, a dial refused once the node stops,
  is dropped, decided with the user: §8.7's sentence on a peer that connects then stands.
- **180. A key that is not the certificate's, refused by `listenTls`**, closed 2026-11-30
  (the log's *A Key That Is Not the Certificate's, Refused*), issue 2 of Ernest's tracker.
  `listenTls` answers `key.pem: not the certificate's key` where a signature made with the
  key does not verify under the certificate's, before a port is opened, and E.18 states the
  check and its cost. `site/deploy/README.md`'s step 6 follows at the release's deploy
  (MVP 4.5's *The release*).
- **178. An abandoned line's end drawn in its order**, closed 2026-11-30 (the log's *An
  Abandoned Line's End Drawn by the Reader*), the release review's *E2 1*. The reader has
  the screen end a line `C-c` abandons, by a call, before it tells the session, and the
  screen keeps the line's prompt for the next, so the keys typed after `C-c` stand on the
  new prompt, at the prompt as during a `:load` or a `:reload`. §11.2 says what an
  abandoned line shows, and the known issues' line went.
- **68. A job that ends at once, and its other stream**, closed 2026-11-30 with nothing
  built (the log's *A Job That Ends at Once Has Lost No Line*). The loss the item read
  from the code did not show: a job outside a run is held at a write its stream does not
  take, so what it said on the other stream is written before it finds one gone. §11 stays.
- **96. A write that reaches the disk**, closed 2026-11-30 (the log's *A Sync Over a
  Path*), feedback 260. `Fs.sync(path, ms)` has the host sync a regular file or a
  directory, opened anew, and answers `Left(NotAFile)` for anything else; `Fs.write` is as
  it was, and the guide shows the replaced file that survives a power loss.
- **187. `libs/regex`, a library over the host's `re`**, closed 2026-12-01 (the log's
  *`libs/regex` Built* and *`libs/regex` Ships at Its Cost*). `Regex` compiles a pattern,
  finds its matches as strings, replaces by a function and splits, over four primitives
  of its shim, as Appendix G.13 states it. It ships at 1.2 to 2.2 times the host's `re`,
  the user's word; the boundary's check, the largest part of what is added, is feedback
  350, item 176's.
- **122. A socket's end, built**, closed 2026-12-01 (the log's *The Socket's End,
  Decided*, *The Transport Module and What Has Arrived* and *A Socket's End, Built*), and
  with it the two halves of issue 23 of the tracker left open. As a socket ends, what arrived unread
  is dropped before the host's socket closes, bounded by the kernel's buffer for receiving,
  over TLS by `ern_tls_transport`, a transport under the host's `ssl`; the reset at the bound
  over TLS comes up to 5 seconds late where it came up to 10. The writer is collected once
  it has answered a write and finds no other. A reset reads as `Closed`, and no function
  ends a socket at once, which the known issues hold.
- **188. The fourteen characters in every escape**, closed 2026-12-01 (the log's *The
  Fourteen in Every Escape*, *The Fourteen in Every Escape, Built* and *A Peer's Name Holds
  None of the Fourteen*), issue 31 of the tracker. A fault's cause, what is typed at the
  prompt and a value quoted from `ernest.conf` or a manifest escape the fourteen characters
  a refusal escapes, each in its own escape, as §11 states. A peer's name holds none of
  them (§12.5).
- **190. A source holds none of the fourteen**, closed 2026-12-01 (the log's *A Source
  Holds None of the Fourteen*). §2.1 refuses them wherever they stand, as it refuses a
  control character, as `bidirectional control U+202E`, `line separator U+2028` or
  `paragraph separator U+2029`, and a literal as Ernest writes it, `Io.show`'s and a
  help's, writes each as `\u{...}`. A diagnostic's source and the shell's input draw each
  as U+FFFD.
- **189. The repository's tools take `Regex`**, closed 2026-12-01 (the log's *The Tools
  Take `Regex` First* and *The Tools Take `Regex`, Built*). `tools/citations.ern` reads a
  text's citations with one pattern, and `documents.ern`, `site/links.ern`, `words.ern`
  and `site/code_block.ern` read a heading, a part, an anchor, a list item's start and a
  file's line by patterns, every listing and the site the same byte for byte. What the
  writing showed is feedback 351 and 352, item 176's, and new sites of 347.
- **191. A hole in the ordinary string**, closed 2026-12-01 (the log's *String
  Interpolation, Admitted* and *String Interpolation, Built*). `"count is \{count}"` holds
  the name of a value, qualified or not, or a field selected from one, of a `String`, a
  `Char`, an `Int`, a `Float`, a `Bool` or a `Path`, and is the `<>` chain the checker
  makes of it, which hashes as the chain written. Principle 2's sentence, §2.1, §2.5,
  §3.9, §4.8, §5 and Appendix A, §11.2, §11.5, Appendix H, E.6, E.8, E.14 and the glossary
  state it, with the guide's passage on strings, and `docs/diagnostics.md` holds its five
  errors.
- **192. One site, one spelling**, closed 2026-12-01 (the log's *A Hole in the Library,
  and a Function's Kind, Built* and *One Site, One Spelling, Built*). The style guide
  writes a name or a field joined to a string literal in a hole, and an interpolation
  holds text beside its holes, which the style test holds over every text the pun rule
  reads. The sweep rewrote 86 files, and a hole takes its type's `toString` by its
  qualified name in every build, the library's own among them.
- **194. Never a mixed line**, closed 2026-12-01 (the log's *Never a Mixed Line* and
  *Never a Mixed Line, Built*). A chain of `<>` that joins a string literal to a name or a
  field is one interpolation, any other value in it bound first and held, which the style
  test holds; the sweep bound 118 values in 42 files.
- **193. The other repositories rewritten**, closed 2026-12-01 (the log's *The Rewrite
  Waits for the Release* and *The Other Repositories Asked*). The archive of `534071b4`
  was made. ernest-template's issue 19 asks the rewrite of `tools/docs.ern`, and a message
  to each application's session asks the rewrite of its own sources, each ask with the
  style guide's paragraph, the lines Ernest's style test reports there, and that a
  release that carries the rewrite waits for Ernest's release that carries the form.
- **195. The pun written by the formatter, and a long string's split**, closed 2026-12-01
  (the log's *The Formatter Writes the Pun Alone*, *The Pun's and the Split's Sentences,
  Read Cold* and *The Pun and the Split, Built*). `ern format` writes a field, not a path,
  given or matched by its own name alone as a pun, and `--check` names a module that holds
  one. The style test's `split_test_` holds the guide's split over Ernest's texts after a
  sweep of 40 runs in 22 files, and `pun_test_` reads only what the formatter does not lay
  out. The archive and the messages come with item 196.
- **196. Http's errors in words**, closed 2026-12-01 (the log's *Http's Errors in Words*,
  *Http's Errors in Words, Built* and *The Archive of Items 195 and 196*).
  `Http.errorText` writes the four errors in words, G.11's sentence, and
  `examples/fetch.ern` words a refused head by it. The archive of `afc9f833` was made, the
  comment on issue 38 written, and a message to each application's session sent; `ern
  format --check` names one module of ernest-httpd's, which was asked to run `ern format`.
- **168. A row of the library's bench in a process of its own**, closed 2026-11-30 (the
  log's *A Timing in a Process of Its Own*). `ern_measure` makes each time and each count
  in a process of its own, a side's count before its time, and every host function is a
  compiled call, which `ern_measure_tests` holds. `Bytes.toList` at 10,000 bytes read 2.4 to
  3.7 times for its host's side, an export applied, and reads the host's own within a third.
  `Os.closeInput` read 2.3 to 2.6 times for its scenario, `cat` beside the host's `true`,
  and reads as `Os.start` does.

---

## MVP 4.7 (`:trace f`, what a purge needs, the map's square and the shell's cap read), after MVP 4.5

Item 1 moved out of MVP 4.5 with the user on 2026-12-04 (the log's *The Trace After MVP
4.5*): nothing waits for it, no one has asked for it, and it is the one new mechanism the
round held, before a release that already changes much. Items 2, 167 and 185 followed it
that day, since none is tied to MVP 4.5's release (*The Release's Steps in One Place*).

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
  terms.

  The forms kept compact are built, decided with the user that day (*The Forms Kept
  Compact*, *Each Definition Encoded Alone*, *Each Definition Encoded Alone, Built*): a
  unit no file holds keeps each definition's forms encoded, a definition decoded when a
  peer's request or an arrival's link reads it, which returned 70 to 80% of such a unit's
  memory, and the proposal's numbers are written for it.

  The proposal matures, decided with the user on 2026-12-02 (*Item 2 Matures to the
  Milestone's End*): nothing more is built now. It moved to this milestone on 2026-12-04
  (*The Release's Steps in One Place*), and is taken first and decided, from the
  proposal's *What this proposes*. It stood first from 2026-11-29 (*Item 2 First*), its
  let-go waiting from that day (*A Let-Go Waits*).

  To decide with the user, three things that could still be built, each with the
  session's recommendation. The row keeps each definition's form once, which returns 4 to
  5% of what a unit no file holds costs and adds no mechanism: recommended. Forms kept once
  by hash across a module's versions, 15 to 27% for a table and a count: not now. A let-go,
  a unit no process runs deleted and purged and loaded again at its next call, 23 to 29%
  against the machinery the proposal's *What a let-go gives back* names: not recommended.
  None changes what a user meets, a node that grows and is restarted, and none moves the
  host's counts of module names, export entries, function entries and atoms (§11.2).

  The proposal gained on 2026-12-02 how long a node lasts, when old content gets a new
  name, an arrival named by its content being not proposed (*No Name Made From an Arrival's
  Content*), what a version shares with the one before, measured (*Forms Kept Once Return a
  Let-Go's Worth*), and why a remake has another md5 than the build's (*A Remake's md5
  Follows the Locals' Names*).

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

- **185. The shell's cap read**, moved from ernest-httpd's plan by item 184 (the log's
  *The Site's Deployment Built*, and that repository's log's *The shell's cap at 40*),
  taken around 2027-01-28. The server's journal is read as `httpd` through the rule of
  `sudo`, for the lines of the server's design's *The sessions* that a shell's start or
  refusal writes: the shells turned away at 40, whether 20 would have held, by the starts
  made while 20 or more ran, and the most at once. `shell.most-at-once` in
  `site/deploy/config.json` and the slice's `CPUQuota` are sized again from them, with the
  machine's size, which the user decides that day, 8 GB or 4.

---

## Milestones

| | What | Done | Release | Where its reasons are |
|---|---|---|---|---|
| MVP 1 | the chain: parser, types, BEAM | 2026-09-18 | commit `7913df85` | the log's entries of 2026-09-17 and 2026-09-18; [`architecture.md`](architecture.md) |
| MVP 2 | the rest of the report on one node | 2026-09-19 | | the log's entries of 2026-09-19 |
| MVP 2.5 | a complete standard library | 2026-09-20 | | the log's entries from 2026-09-18 to 2026-09-20 |
| MVP 2.9 | an Emacs major mode | 2026-09-23, out of order | | [`emacs_mode.md`](design/emacs_mode.md) |
| The report read as a Wirth report | the report read against Wirth's register and §0, about thirty issues decided one at a time | 2026-09-23 and 2026-09-24 | | the log's entries of those two days, one an issue |
| MVP 2.61 | the guide as the user's document | 2026-09-24, out of order | | the log's entries of 2026-09-24 |
| MVP 2.6 | the shell | 2026-09-25 | | [`design/shell.md`](design/shell.md); the log's entries from 2026-09-20 to 2026-09-25 |
| `libs/markdown` | a CommonMark renderer, now under MVP 4.1 | 2026-09-25 | | Appendix G.2 |
| The code read back after the shell | every line of Ernest and Erlang read for the principles, clumsiness and defects | 2026-09-25 | | *The Code Read Back* |
| MVP 2.65 | the language and the toolchain read back | 2026-09-26 | | the log's entries from 2026-09-25 to 2026-09-26 |
| MVP 2.66 | the standard library's `Supervisor` | 2026-09-27 | | the log's entries of 2026-09-27 |
| MVP 2.8 | the formatter | 2026-09-28, out of order | | the log's entries from 2026-09-27 to 2026-09-28 |
| MVP 2.7 | a program started from a command line, and the appendix of libraries | 2026-09-28 | | the log's entries from 2026-09-27 to 2026-09-28 |
| MVP 2.95 | manual pages, an installation, the review | 2026-09-28 | | the log's entries of 2026-09-28 |
| MVP 2.96 | a result annotation written with `:`, and a process's addresses taught | 2026-09-29 | | the log's entries of 2026-09-28 |
| MVP 2.98 | what the first review left | 2026-09-30 | | `findings.md` as it stood at `b7d34c0`, its readers' lists in its history to `08edfda`; the log's entries from 2026-09-29 to 2026-09-30 |
| MVP 2.99 | a restart begins afresh, and the first release | 2026-09-30 | tag `v0.1.0` | the log's entries from 2026-09-27 to 2026-09-30 |
| The principles review | the report and the guide against §0, and §0 against what it decided | 2026-10-01, and again 2026-10-09 before MVP 3.1 | | the log's entries from 2026-09-30 to 2026-10-01 |
| Ernest 0.2.0 | the review's rules shipped as one, after the release review | 2026-10-01 | tag `v0.2.0` | the log's entries of 2026-10-01 |
| MVP 2.99b | what the release review left, names that read among it; operations records: the requirement `needs a.compare`, a record filled from a namespace, an ordered set and an ordered map; running as a service | 2026-10-03 | | `findings.md` as it stood at `d6996f1`; `docs/proposals/operations/` as it stood at `42a51d22`; the log's entries from 2026-10-02 to 2026-10-03 |
| The full review's findings | the 570 findings of MVP 2.99c's item 6, worked before its release | 2026-10-05 | | `findings.md` as it stood at `0d2de61`; the log's entries from 2026-10-04 to 2026-10-05 |
| MVP 2.99c | the language argued: the type system's argument, generated programs, the grammar and the library's laws as machines; then a release, Ernest 0.3.0 | 2026-10-05 | tag `v0.3.0` | [`soundness.md`](soundness.md); the log's entries from 2026-10-01 to 2026-10-05 |
| Ernest 0.3.1 | the documentation rewritten: the manual pages, the examples, the guide and the report's precision, from MVP 2.99d's items 4, 5, 7 and 8 | 2026-10-05 | tag `v0.3.1` | MVP 2.99d's entries |
| MVP 2.99d | the library stands on the host, measured with the prelude and the emitted code, and the report's and the guide's feedback | 2026-10-06 | | [`otp_bugs.md`](otp_bugs.md); the log's entries from 2026-10-05 to 2026-10-06 |
| The shell shows a bracket's match | a closing bracket stands the cursor on its match, ahead of the shell's second round | 2026-10-06 | | *The Shell Shows a Bracket's Match* |
| MVP 3.0 | peers: one program on several nodes, by its proposal | 2026-10-09 | | `docs/proposals/nodes_and_code/` as it stood at `42a51d22`; the log's entries from 2026-10-08 to 2026-10-09 |
| MVP 3.1 | code by its hash: a hash for each definition, nodes of different builds on one floor, the shell's reload by hash, termination told, and `Standing`; then a read of what it built | 2026-10-10 | | `docs/proposals/nodes_and_code/` as it stood at `42a51d22`; the log's entries from 2026-10-09 to 2026-10-10 |
| MVP 3.25 | placing work by name: `Peer.compute` on a named peer, `Peer.utilization` with the node's measure its maintainer's, and `Placement` in `Balancer`'s place | 2026-10-11 | | the log's entries from 2026-10-11 to 2026-10-24 |
| MVP 3.26 | kill darlings: the reply's obligation and `!` gone, `receiving M` in place of `with M` on a function that receives alone, the value restriction relaxed for data, the held replies gone, and the guide's *A library that waits* | 2026-10-16 | | `docs/proposals/kill_darlings/` as it stood at `42a51d22`; the log's entries from 2026-10-14 to 2026-10-16 |
| MVP 3.2 | code with a spawn: the exchange, the bare node, every unit held for the node's life, and `Code`; then a release, Ernest 0.4.0, the first with nodes | the code by 2026-10-15; the release 2026-10-18 | tag `v0.4.0` | `docs/proposals/nodes_and_code/` as it stood at `42a51d22`; the log's entries from 2026-10-10 to 2026-10-18 |
| MVP 3.27 | measured across machines: the exchange's numbers of 2026-10-13 again between three machines on one LAN, the push against the pull across them, the spawn's end at the reaper and the bench's three other rows that grew measured piece by piece, every fault with a trace, the programs tests' limits derived, and the annotation out of the hash | 2026-10-21 | | the log's entries from 2026-10-20 to 2026-10-21 |
| MVP 3.28 | what stands before the tour: a clause's body all or none, which §11.6 states and `ern format` writes; `--libs-dir dir`; `--verbose`; and seven items the feedback left: four messages that name the form, the rules of an Ernest program installed, the libraries on the default load path, `ok` as `Unit`, `Test.faults`, the foreign call measured, and doc examples run by `ern test`; with what the builds found: a type and the module of its name share a namespace, a module under a taken namespace refused, `List.mapFold`, a mailbox type ending in `Msg`, the prelude's `Unit` as a descriptor word, a `make` with nothing to do measured, and each doc example a program of its own in a directory of its own | 2026-10-22 | | the log's entries from 2026-09-20 to 2026-10-24 |
| MVP 3.29 | the bookkeeping behind §8.6 on one rule, the look reads what a process marks and no operation writes a shared row: the foreign call's count gone for a read of the waiting process, the timed receive's and the call's marks in the process's own dictionary, every slow wait of the runtime's own marked and held by a test, the callees' row kept on a write-concurrent table and measured against two other kinds, a kill one function and a frame from another node; a ground `let` compiled to its term; the foreign cause naming the function; one checker of the library's examples; a launch a row of its own table, halved; the runtime's fixed waits and the tests' sleeps, polls and limits gone for waits on what each means; `make bench` with a memory of its last run and of the release's, by ratio; the language measured against the host's own Erlang, construct by construct and in three programs written twice; the runtime's design note; and a deadlock found among *Why Ernest*'s claims | 2026-10-22 | | the log's entries from 2026-09-19 to 2026-10-22 |
| MVP 3.295 | what the language measurement found: a `Float` operation the host's own with no `try`, the runtime reading a `badarith`'s frame, a chain of five from 1.65 to 1.23 times the host's and the ray tracer from 1.95 to 1.70; `Map.get`'s number closed as the type's; and the bench's parts as targets, its memory kept a table at a time | 2026-10-22 | | the log's entries of 2026-10-22 |
| MVP 3.296 | what the tour's outline asked: a restart runs the function it was given, stated in §6.9 and the deployment guide, with the guide's sentence that a binding is its node's own; `ern config --listen` and `--peer-dir dir`; the Erlang and the Gleam programmer reading `why.md` and `faq.md`, and every guide read for a word used before it is said; two messages the tour's spike found wanting; and the runtime's own frames out of a designed fault's trace | 2026-10-23 | | `findings.md` as it stood at `fd5b361c`; the log's entries of 2026-10-23 |
| The full review's findings before 0.5.0 | the 218 lines of the review run over `1329d1d2`: 159 `fix` made in ten batches by area and an integration pass, 52 `decide` taken one at a time, 9 dropped; the service monitor and `demonitor` added to the language, `Reply.process` and `compare` over tuples, lists, `Optional` and `Either` to the library, each with its page and its test | 2026-10-24 | | `findings.md` as it stood at `08997105`; the log's entries of 2026-10-24 |
| MVP 3.3 | the tour, `tour/`: a third way into Ernest beside the report and the guide, one program, the counter, grown through eight chapters from a process with a typed mailbox, through the same counter on a peer that holds none of its code, to its move to new code there, where the deployment guide takes over; with it a README for `report/` and for `guide/`, the README's three ways in, the guide's taste of the rest, and the path read by a fresh reader and the two skeptics | 2026-10-24 | | the outline, `docs/proposals/tour/` as it stood at `688ffa03`; the log's entries from 2026-10-10 to 2026-10-24 |
| MVP 3.9 | the review, and Ernest 0.5.0: the nodes' and the code's design notes, the proposals built by then swept, the full review and its findings, the process-only mark narrowed and a wrap's `self` its recipient's, what the lease broker found, the release review and Ernest 0.5.0, a release with no promise of stability | 2026-10-25 | tag `v0.5.0` | `findings.md` as it stood at `105fb3fc`; the log's entries from 2026-10-16 to 2026-10-25 |
| MVP 3.95 | what the review and 0.5.0 left: the release review read back, a restart told across nodes by the runtime's own frames, the harness counting a test's steps, the review round's method with an owner, the site proposal's sitting, the first fault's cost measured, the member regime's missing test, the teller's late delivery closed, dialyzer in the full run, and Ernest 0.6.0, the protocol's version moved | 2026-10-25 | tag `v0.6.0` | `findings.md` as it stood at `c6eab569`; the log's entries from 2026-10-24 to 2026-10-25 |
| MVP 3.96 | the report pared to the language, `language.md` holding what decides what a program means and the runtime's mechanism chapter 12 of `toolchain.md`, and what the paring found: the build's cost per function linear, one function per initializer, the nested group's third restart, the newcomer's feedback decided, the second cut to E.27, the comments' paragraphs, the emitter's calls as the host's, `<-` at the prompt and `Test.until` | 2026-10-30 | | the log's entries from 2026-10-25 to 2026-10-30 |
| MVP 4.0 | a shell attached to a running node: each input run on the node, its processes listed and its code loaded and reloaded from the prompt, as `erl -remsh` attaches, its proposal `docs/proposals/shell/attached.md` as it stood at `facbd285`; and the release review before 0.7.0, eight readers over what changed since 0.6.0, its fix lines and its eight batches decided and built | 2026-10-31 | tag `v0.7.0` | the log's entries from 2026-10-30 to 2026-10-31 |
| The pun | a field given or matched by the variable of its own name written once, `Desk(=local)`, swept over 874 sites with the style test holding it; the round that opened it, ten feedback lines decided and three rules built, a guard's field read, the shell's line by site, and the timed wait's effect, superseded the same day by a `receive` that always receives and `Clock.sleep`; an alarm that can be canceled; `make version`, Appendix D whole, the settler's restart tested, the guide's lines after the release review read; the three outside programs on floor 0.8 | 2026-11-01 | the release after 0.7.0 | the log's entries from 2026-10-30 to 2026-11-01 |
| Ernest 0.8.0 | a small release, the pun's: a doc example run at its own mailbox type, a census of forms over the repository's Ernest, a one-field request's reply declared positional and passed bare, and the release review before it, 92 findings | 2026-11-01 | tag `v0.8.0` | the log's entries of 2026-11-01 |
| MVP 4.1 | ernest-httpd, an HTTP/1.1 server in Ernest in a repository of its own, which serves ernest-lang.org since 2026-11-02, and what it asked of Ernest: TLS in `Tcp`, a program under a pseudo-terminal in `Os`, the libraries `base64`, `crypto`, `time` and `http`, seventeen lines of feedback decided the days they came, the terminal tests' harness in Ernest, and the release | 2026-11-03 | ernest-httpd 0.1.0, tag `v0.1.0` in its repository; Ernest 0.9.0 | the proposal `docs/proposals/httpd/`, gone with this row, the server's own at https://github.com/joagre/ernest-httpd/blob/v0.1.0/docs/proposals/basic/proposal.md; the log's entries from 2026-11-01 to 2026-11-02 |
| Ernest 0.9.0 | the server's release: what ernest-httpd asked of Ernest, and the release review before it, 112 lines fixed and 23 decided | 2026-11-03 | tag `v0.9.0` | the log's *The Release Review Before 0.9.0* |
| MVP 4.2 | the website, built and live with MVP 4.18's item 4: what Ernest is, its characteristics, the three doors, the tour, the guide, the report and the library's pages, generated from a tag by `make site`, the projects' page, the live shell's page side, and the browser test that holds it | 2026-11-06 | | the design note `docs/design/site.md`; the log's entries from 2026-10-05 to 2026-11-06 |
| MVP 4.15 | what the server taught: a node at the host's limits, of processes, of ports and of open files; nothing at the wait and memory shown; `kill` on a `Process`; text from bytes that are not all UTF-8; a worker's value or its end; a program's environment and a signal named; `libs/http`'s values and `libs/uri`; an error across a library; the libraries' shims read against E.0 rule 1; what a lambda's reach finds on a peer; relative names; a terminal that is gone and the host's warnings on standard error; the compiled modules the host cannot read or load, and a load past its limits; four refusals before the review; a listener's backlog; 48 items, the repository's layout between the first two, and the release review before 0.10.0 | 2026-11-10 | Ernest 0.10.0, tag `v0.10.0` | the proposals `docs/proposals/relative_names/` and `docs/proposals/errors_across_libraries/`, gone with item 15 (the log's *A Built Proposal's Sweep Is an Item*); the log's entries from 2026-11-02 to 2026-11-10 |
| Ernest 0.10.0 | the release of what the server taught, and the release review before it, which read the milestone's diff, 126 lines fixed and 25 decided in eighteen decisions | 2026-11-10 | tag `v0.10.0` | the log's *The Release Review Before 0.10.0* |
| MVP 4.16 | a deadlock's scope and its report, a package's manifest and build, the flake hunt, and what its builds and the outside reviews found; `Tcp.close` answers once its bytes are sent; the short rules stay and the known issues' list begins | 2026-11-21 | | the log's entries from 2026-11-11 to 2026-11-21 |
| MVP 4.17 | the shell's editing, what a job trusts, and the rest of packages: archives and the guide; `:keys`, the known issues sorted, and the OTP defects read against their issues | 2026-11-21 | | the log's entries from 2026-11-14 to 2026-11-21 |
| MVP 4.6 | the server owning both ends of its socket: the site's script imports the client the server ships, the generator takes no configuration and the browser test serves a stub client; the homepage and the blocks' tools; the stylesheet in the reader's font size; `Bytes.toHex` in lower case | 2026-11-22 | | the proposals `docs/proposals/ernest_httpd/` and `docs/proposals/homepage/`, gone with item 5; the log's entries from 2026-11-09 to 2026-11-22 |
| The full review's findings before 0.11.0 | the 929 lines of the review run over `93a13b13`, the principles review inside it: 446 made as plain fixes or as defects a report sentence states, 431 decided with the user, 52 filed; and the 51 lines the three applications' reviews found of Ernest's, 9 fixed, 20 decided, 4 felt, 6 an item's and 12 dropped | 2026-11-26 | | `findings.md` as it stood at `ab68ef61`; the log's entries from 2026-11-23 to 2026-11-26 |
| MVP 4.4 | the road's last milestone before a program: the promise of stability dropped, Ernest staying at 0.x; what each row of the bench may pay, read and decided, with §10 stating it; what a raise reads, the depth staying 64; the full review, the principles review inside it, with the three applications' lines; the mechanisms read against what they force, every row staying; a result that is never empty, the type staying `List`; and the release review and the release of 0.11.0, on Linux; its item 6, the site live, moved to MVP 4.18, and the two releases that follow 0.11.0 with it | 2026-11-26 | Ernest 0.11.0, tag `v0.11.0` | the log's *MVP 4.4, the Road's End*, *The Cost Read*, *What a Raise Reads*, *The Full Review Closed*, *A Result Never Empty, Built* and its entries of 2026-11-26 |
| The release review's findings before 0.11.0 | the 382 lines of the review run over `6c6b8ef1`: 198 `fix`, made by two writers and eleven builders; 123 decided with the user in eleven families, 47 made, 54 MVP 4.5's item 177, 3 MVP 4.18's item 8, 7 lines of the known issues, 10 dropped, one item 169's and one done; 39 filed; 22 matters of clarity dropped; and the round's cold reading of the review's own diff, 18 defects and 6 matters of clarity, four decided sentences among them read otherwise | 2026-11-26 | | `findings.md` as it stood at `3051fbf5`; the log's entries of 2026-11-26 from *The Release Review Before 0.11.0, Its Readers* |
| The release review's findings before 0.12.0 | the 211 lines of the review run over `35a12236`: 16 made by the session in the documents and the report, 60 built by seven builders, 88 decided with the user in 21 families, each made, filed for MVP 4.5's item 177 or dropped, 29 filed, 18 matters of clarity dropped; and the round's cold reading of the review's own diff, 11 defects and 12 matters of clarity, one defect a confounded program's | 2026-11-29 | | `findings.md` as it stood at `75347fe9`; the log's entries of 2026-11-29 from *The Release Review Before 0.12.0, Its Readers* |
| Ernest 0.11.0 | the release of packages, and of the language, the library and the toolchain held against each other, with the release review before it | 2026-11-26 | tag `v0.11.0` | the log's *Ernest 0.11.0* |
| Ernest 0.12.0 | the release of what a first program meets, and of a server's edges, with the release review before it | 2026-11-29 | tag `v0.12.0` | the log's *Ernest 0.12.0* |
| MVP 4.18 | what ernest-httpd's review found of security, the release of 0.12.0, the three applications' releases on it, the site live at ernest-lang.org and the announcement: the launch; a decision on which libraries become packages; three faults that vanish, from the known issues; three lines of the release review before 0.11.0 that a first reader meets; the site's `/robots.txt` and `/sitemap.xml`; the six entries of the feedback that a first hour meets, decided; a test of the nodes' that fails about one full run in four, diagnosed; the applications' eighteen issues, read; and the old site's repository archived | 2026-11-29 | Ernest 0.12.0, tag `v0.12.0` | the log's *MVP 4.18 Is Done* and its entries from 2026-11-23 to 2026-11-29 |
| MVP 4.5 | the shell's second round, a request to OTP for the interrupt, a decision on a listener handed over, and what the line of 2026-11-19 left after the launch: six items of MVP 4.16, a test from the known issues' sort, the library bench's rows each in a process of its own from MVP 4.4's item 2, five decisions from its item 4, a call's wait under a backlog, what `Markdown` gives a tool that reports a line, the 36 entries of the feedback file that the full review left, the 21 of the release review before 0.11.0, two a build added and three of the release review before 0.12.0, decided in one round with the review before 0.11.0's 54 questions where the report is true and the lines the review before 0.12.0 filed, an abandoned line's end in the shell, `Http` as a package and a package installed once, and five of the applications' issues: a key that is not the certificate's refused by `listenTls`, a declaration that a package's modules alone see, `ern test`'s names for a type's example and its module's, `ern doc --man`'s `man3/`, and a log line captured with no time; ernest-httpd a server for anyone, with ernest-lang.org's deployment moved to Ernest; and string interpolation, with the repositories rewritten by it | | | above |
| MVP 4.7 | `:trace f`, and from MVP 4.5 what a purge needs, the map's square and the shell's cap read | | | above |
