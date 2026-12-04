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

**Ernest 0.12.0 is the last release**, of 2026-11-29, and the checkout works toward 0.13.0.
The tag is `v0.12.0` at `71d86e35`, published on GitHub with its archive (the log's *Ernest
0.12.0*). [`history.md`](history.md)'s rows for Ernest 0.12.0 and Ernest 0.11.0 say what each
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

**A line stood before the launch**, drawn on 2026-11-19 (the log's *The Line Before the
Launch*): a sentence of the report that a program showed false was mended before it, by a
narrower sentence first, and a reading not yet made, a cost, a question where the report is
true and a report against OTP went to Milestone 0.13.0, where they stand. Since 2026-11-21 a
find that only a built corner shows gets its line in [`known_issues.md`](known_issues.md), and
becomes an item when the user takes it up (the log's *The Short Rules Stay*).

**A finding an item names** is a line of a findings file that is gone, by its reader's letter
and number. One named as the findings' is `findings.md`'s as it stood at `ab68ef61`, the full
review's and the applications'. One named as the release review's is the file's as it stood
at `3051fbf5`, with the user's verdict beneath a decided line. One named as the review's
before 0.12.0 is the file's as it stood at `75347fe9`, the same way.

---

## Milestone 0.13.0 (`Http` a package, a decision on a listener, the round, and what the line left), after the launch

The shell's second round, decided with the user on 2026-09-30, took what the line left after
the launch on 2026-11-19, each item under the number it had in MVP 4.16, and others found
later (the log's *The Shell's Second Round*, *The Line Before the Launch*).

**The milestone ends with its release, 0.13.0, and the deploy after it**, their steps in
order under *The release*, after the items.

**The order, and what each item waits for**, decided with the user on 2026-11-28 (the log's
*MVP 4.5's Order*) and changed since, each change in the log. The item taken next is the
first below that waits for nothing. One that waits is passed, and is taken when what it
waits for comes, before whatever is in hand then.

| | Item | Where it stands | What it waits for |
|---|---|---|---|
| 1 | 179, `Http` becomes a package | Ernest's side built, and the package built in ernest-http, its head unpushed | the milestone's release, for step 4 of the item and the check of the package's archive |
| 2 | 199, 198, 183, 182 and 186 | built | the milestone's release, which closes them |
| 3 | 4, whether `Tcp` hands a listener over | not begun | ernest-httpd's proposal for new code while it serves |
| 4 | the round, items 176 and 177, an area at a time, each with the items under it in the order they stand | open since 2026-12-03, in its toolchain area | |
| 4a | Processes, with item 174 | its families decided; item 174 built | |
| 4b | The language's rules, with items 200, 169, 170, 171 and 201 | its families and principle 2's text decided; the five items built | |
| 4c | The library, with items 175, 202, 205, 213, 214, 206, 207, 210, 204, 215, 216 and 217 | its families decided; the twelve items built | |
| 4d | The toolchain, the shell and the documents, with items 208, 209, 211, 218, 219, 220, 172, 173 and 203 | its families of an error's help and of item 176's toolchain entries decided; items 208, 209 and 211 built, and items 218, 219 and 220 to build in turn, one agent each | |
| 5 | the release | | *The release*'s step 1 |

### First, `Http` as a package

- **179. `Http` becomes a package**, decided with the user on 2026-11-28 (the log's *The
  Host Does the Work*, *Http Is a Package After the Launch*). Its home is ernest-http, made
  from ernest-template and developed by its own session, its version its own. Ernest's side
  is built (*`Http` Leaves the Toolchain, Built*), and the package at ernest-http's
  `61bf645`, whose head since waits unpushed for 0.13.0.
  What is left is its step 4, the release's: ernest-http releases on it, before
  ernest-httpd.

  **Once 0.13.0 is published**, ernest-http's session makes its archive on it, since
  ernest-template's `make release` refuses an `ern` made before the tag, and says so by
  message, decided with the user on 2026-12-03 (the log's *ernest-http's Archive Is Tried
  After the Release*): Ernest's session installs the archive by `ern install` into a
  scratch installation of the release, and builds and runs its two examples there as its
  README says, each in both its ways. What Ernest's session meets is a line of the log or an
  issue on that tracker.

### Built, waiting on the release

- **199. A foreign value's text**, issue 14, its reader of a tuple not taken (the log's *A
  Foreign Value Is Written as the Host Writes It*).
- **198. A log line captured with no time**, issue 43 (*A Log Line Captured With No Time,
  Built*).
- **183. `ern doc --man` writes its pages under `man3/`**, issue 18 (*The Manual Pages
  Under `man3`, Built*).
- **182. A type's example and its module's told apart by `ern test`**, issue 17 (*A
  Module's Own Example Is Named `module`*).
- **186. A file read through one open**, issue 30 (*The Open File, Built*); ernest-httpd's
  session is told of the release's archive, `readRange` gone.

### Then whether `Tcp` hands a listener over

- **4. Whether `Tcp` hands a listener over**, feedback 261, added with the user on 2026-11-17
  (the log's *The Server's Answers*, its paragraph *A listener handed over*): a listener
  given to another process, or a listen beside a live one, so that a program takes new code
  with no connection refused between. A decision, and nothing is built: it is read against
  E.0's admission rules first, and then against ernest-httpd's proposal for new code while
  it serves, where that session writes one. Where neither comes, the item closes on a log
  line that drops the entry and says why. It is decided before the release, against E.0
  alone where ernest-httpd has written no proposal by then. A certificate read again without
  a restart, where the site's hook, `site/deploy/certbot-deploy.sh`, restarts the server at
  each renewal, is weighed with it, the findings' *PL2 L17* (the log's *The Runtime at the
  Host's Limits*).

### Then the questions where the report is true, in one round

Items 176 and 177 are one round, decided by area, each area with the numbered items that
write its sentences, which stand under it below. A line whose verdict writes another area's
sentences moves there as its area opens. The round was placed after the launch, since
a name, a help's text or a second way is decided better with a stranger's first hours as
evidence (the log's *The First Hour Before the Tag*). It opened on the user's word of
2026-12-03 (*The Round Opens, and Its Processes Family*).

- **176. The full review's feedback, decided**, placed 2026-11-26 (the log's *The Feedback
  Held by an Item*): the entries of [`language_feedback.md`](language_feedback.md) that the
  reviews and the builds around them left, each a question where the report is true.
  Nothing is built before its verdict.

  They are decided by family, as the review's `decide` round was. The session searches the
  log for each entry and runs its program, and writes a verdict for each line against §0
  and E.0. The user answers once a family, taking a line out to decide it alone. A verdict
  is a change to the report, built as an item of this milestone; a line of
  [`known_issues.md`](known_issues.md); or a line of the log that drops the entry.

  Every family is decided: processes and calls (*The Round Opens, and Its Processes
  Family*), the language's rules (*The Round's Language Rules Family*), the library's
  functions (*The Round's Library Functions Family*), the system's modules (*The Round's
  System Modules Family*), the library area's last two entries (*The Inlines' Text, and
  No `flatten`*) and the toolchain (*The Round's Toolchain Family*). A line that a later
  release review files as `felt` while the round runs joins its family.
- **177. The release review's questions, decided**, placed 2026-11-26 (the log's *The
  Release Review Before 0.11.0, Decided*): the `decide` lines of the review before 0.11.0
  that are questions where the report is true, a recut, a name, a second way, a help's text
  or a rule a program does not show false. A line is `findings.md`'s as it stood at
  `3051fbf5`, the last commit that holds it, with the user's verdict beneath it.

  They are decided by family as item 176's entries are, in one round with them, the names each
  after its word is searched across the report, the code and the shell
  (`docs/reviews/release.md`). The families left:
  - a job's says and refusals, *P3 5*, *P3 8*, *P3 9*, *P3 15*, *P3 10*, *E2 3*, *P3 16*,
    *C5 clarity 12*, and from the known issues since 2026-12-03 the release review's *P 2*:
    a foreign call into a module whose file the host refuses faults with `the host cannot
    load m.beam`, and the host's reason, which the job has, is written nowhere, the
    emulator's report left out by `ern_cli`'s `said_otherwise/2` (§12.3, §11);
  - the report's recuts, *P1 20*, *P1 14*, *P1 18*, *P3 14*, *P2 21*, *P2 22*, *P2 23*,
    *P2 35*, *P3 Rules that buy little*, *P1 16, K 9, K Kept*;
  - which page owns a fact, *U1 12*, *N 18*, *U1 20, N Leftovers*, *N 23, M27, M28, M29,
    L26, U2 18, N Leftovers*, *U2 17*, *U2 15*, *M12*;
  - what the guides show, *N 17*, *L27*, *L6*;
  - Appendix H, *P3 12*;
  - a second way, *P1 4*, *U1 17*, *P3 11*;
  - alone, *E3 C7*, *N 7*.

  With them, the parts that ten lines made for 0.11.0 left open: the text of `ern test`'s
  refusal of a copy (*P3 1*) and of the advice to compile a module first (*N 6*); the message
  that names `Foreign.Term` for an alarm (*K 6*); whether `Markdown.render` escapes a control
  character (*S 2*); whether `Fs.makeTempDir` removes a directory another wrote into (*S 4*) and
  the two checks become one (*S 5*); and whether an interface's values are checked as it is read
  (*C2 D4*).

  And the lines the review before 0.12.0 filed, decided with the user on 2026-11-29 (the log's
  entries of that day, from *The Release Review Before 0.12.0, Its Readers* to *The Round Read
  Cold*), each named as that review's:
  - an error's help and what a job says, *N Mistakes A*, *L 12*, *M 14*, *N 17* twice, *M 20*,
    *N Mistakes C*;
  - the report's recuts, *P 11, K 14, K Kept*, *P Copies, K 19, K Kept*, *P 8, P Copies*, *P
    Copies* on §4.8's help, "operator" in two senses, and the round's *4*, "form" and
    "primitive" for one thing;
  - which page owns a fact, *N Kept, M Things kept, N 6*;
  - the guides' recuts, *M 8*, *N 10*, *N 12*, *N 15*, *N Kept*;
  - what the guides show, *M 10*, *L 6*;
  - alone, the round's *6*, whether a host's text of digits and `.` alone is looked up as a
    name.

  Decided: processes, monitors and waits (*The Round Opens, and Its Processes Family*); the
  type rules, with *K 3* and *K 5* (*The Round's Language Rules Family*); an error's help,
  with issues 16 and 19 (*The Round's Error Help Family*); principle 2's standing text
  (*Principle 2 in Three Cases*); and the library's names and promises, the two reviews'
  lines both (*The Round's Library Names Family*).

#### Processes

Item 176's *processes and calls* and item 177's *processes, monitors and waits* are
decided. Nothing is left of the area.

- **174. A call's wait is marked** (the log's *A Call's Wait Is Marked, Built*).

#### The language's rules

Item 176's *the language's rules* and item 177's *the type rules* are decided. Nothing
is left of the area.

- **200. A pattern in parentheses** (the log's *A Pattern in Parentheses*).
- **169. A block's `let` keeps one type** (the log's *A Block's `let` Keeps One Type* to
  *The Help Names the Parameter to Annotate*).
- **170. A prelude type's members written with their prefix** (the log's *A Prelude Type's
  Members Written With Their Prefix*).
- **171. A member's heading in `ern doc`** (the log's *A Member Headed by Its Form, Built*).
- **201. A field selected of a type another module keeps private** (the log's *A Private
  Type's Fields Outside Its Module, Built*).

#### The library

Item 176's *the library's functions* and *the system's modules and the terminal* and item
177's *the library's names* and *the library's promises* are decided. Nothing is left of
the area.

- **175. What `Markdown` gives a tool that reports a line**, issue 20 (the log's *What
  `Markdown` Gives a Tool That Reports a Line, Built*).
- **202. A `Forever` form answers as its twin**, issue 46 (the log's *A `Forever` Form
  Answers as Its Twin, Built*).
- **205. A read or an accept its caller left** (the log's *A Wait a Restart Left Is
  Dropped, Built*).
- **213. A line read for no one** (the log's *A Line Read for No One, Built*).
- **214. `Os.run` whose caller restarts leaves its program** (the log's *`Os.run` Kills
  Its Program at a Restart, Built*).
- **206. Three functions of the library's, and an example**, issue 7 (the log's *Three
  Functions of the Library's, and an Example, Built*).
- **207. A handshake's text on one line**, issue 51 (the log's *A Handshake's Text on One
  Line, Built*).
- **210. A pattern matches code points**, issue 52 (the log's *A Pattern Matches Code
  Points, Built*).
- **204. Whether a socket's buffer grows as it is read** (the log's *A Socket's Buffer
  Grows With the Rate It Is Read, Built*).
- **215. The inlines' text**, feedback 356 (the log's *The Inlines' Text, Built*).
- **216. The library's names** (the log's *The Library's Names, Built*).
- **217. The helps of the library's names** (the log's *The Helps of the Library's Names,
  Built*).

#### The toolchain, the shell and the documents

Item 176's *the toolchain* is decided. Item 177's other families and the parts 0.11.0
left open are decided once items 218 to 220 are built, and then items 172, 173 and 203.

- **208. A help for a first slip**, issues 16 and 19 (the log's *A Help for a First Slip,
  Built*).
- **209. A call that never returns, given as an argument** (the log's *A Call That Never
  Returns, Given as an Argument, Built*).
- **211. The lambda help wherever the lambda fits** (the log's *The Lambda Help Wherever
  the Lambda Fits, Built*).
- **218. A head's result type on a line of its own**, feedback 286 (the log's *The
  Round's Toolchain Family*). §11.6 has a head's result type begin the next line, a step
  in, opening with its `:`, where it does not fit whole on the closing parenthesis's line
  once the parameters stand one a line. One agent builds it in `ern_format` and
  `ern_pretty` and in the Emacs mode's indentation, which `reindent` holds to every
  source, and lays the tree out again, the nine heads the entry names among what
  changes: `leftAssociative` and `joined` of `examples/interpreter.ern` and of the
  bench's copy, the shell's `reload`, and the site tools' `claimsOf`, `chapterWritten`,
  `sectionOf` and `titleOf`. Its report names every head that changed. A formatter's
  test of each case cites §11.6, and `make test-full` closes it.
- **219. `Test.equal`'s failure where the two texts are the same**, feedback 344 (the
  log's *The Round's Toolchain Family*). E.24 has the failure say `expected <abstract>,
  got another value written the same`, which two values of an abstract type outside its
  module give. One agent builds it in `test.ern`, with its doc block, a case that cites
  E.24 and the guide's §7.2, which names the text.
- **220. A parameter's `as` name in its signature**, feedback 358 (the log's *The
  Round's Toolchain Family*). §11.4 writes a parameter written as a pattern by the name
  its `as` gives the whole, and §11.5's help of a call short of arguments names it so.
  One agent builds it in the two `param_names/1`, the checker's and `ern_docs`'s, so
  that `ern doc`, `:browse`, `:doc`, a signature at the cursor and the help agree.
  `:doc` writes a parameter written as a pattern with no `as` as its page does, `_ :
  Bag.Bag`, where it writes the type alone, `Bag.holds(Bag.Bag, number : Int)`, against
  §11.2's "as the page shows it". `OrderedMap`'s and
  `OrderedSet`'s 44 functions that open a block with `let Set(list) = set;` return to
  their heads, `size(Set(list) as set : Set(a))`.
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
the user's word. The milestone closes once the site is deployed.

**1. What it waits for.** The review starts once item 179 and the round are built and
item 4 is decided, against E.0 alone where ernest-httpd has written no proposal by then.
The tag waits besides for two things:
- every issue of Ernest's tracker answered, the user's word of 2026-12-03 (the log's *The
  Release's Ask, Five Issues Read*): built for the release, or closed with its verdict.
  Each built item names its issue above, and issue 48 is closed with its verdict (*The
  Round's System Modules Family*). Issues 22 and 38 are `Http`'s, built in ernest-http.
  Every other open issue is built;
- [`language_feedback.md`](language_feedback.md) empty at the tag, the user's word of
  2026-12-04 (*The Release With No Feedback Left*): each entry decided as a report
  change, an item, a line of the known issues or a drop. Of its eight entries, seven are
  the toolchain area's family and 261 is item 4's. An entry a build of the round adds is decided in its area, and
  the release review's in a family of their own between the review and the tag.

**2. Before the tag.** The review, `docs/reviews/release.md`'s steps 1 to 4 and 6, and
beside it, the user's word of 2026-12-03 (the log's *What the Release Waits For Beside Its
Review*):
- nodes of the release's commit exchange code and calls across a network, on the two
  machines kept for that, since the form's version and a call's wait changed and no step
  of the review runs two machines;
- the fresh clone's `make test-full` passes with no test run again: the terminal's test
  that failed once (the known issues) is read where it fails in the clone;
- the site's largest file is measured with `make site` once the round's last sentence is
  in, against its bound of 419,430 bytes: the two `tls` listeners take 64 connections each
  where they took 80, so that 128 connections of five times the file stay within 256 MiB
  (`site/deploy/README.md`). `report/language.html` was 325,177 bytes at 0.12.0 against
  the 335,544 the 80 allowed, and about 334,700 by the report's growth since;
- the release's note is `CHANGES.md`'s section for 0.13.0, whose lines each item's build
  writes: the release writes what the release is, that until 1.0 a release may refuse a
  program the previous one accepted, and the report's diff, and reads the section against
  `git diff v0.12.0 -- report/` for a change no line names.

The four sessions beside Ernest's try no candidate before the tag: each runs its own tests
on the published release, at step 5.

**3. The tag**, by `docs/reviews/release.md`'s step 5: the `since` of each new export, the
section's heading dated, the signed tag, the archive and its checksum, and `make version
V=0.14.0`. The push of `main` and the tag, the release on GitHub, and the About text wait
for the user's word.

**4. Once it is published.** Each built issue of Ernest's tracker is closed by a comment
that names the release, issues 22 and 38 with a comment that the library and the fix are
ernest-http's. *Where we are* names Ernest 0.13.0, and [`history.md`](history.md) gains the
release's row.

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
   manifest names `http` (*ernest-http Before ernest-httpd*). Its head waits unpushed
   until then. Its session is told that `Uri.decode` is `Uri.percentDecode` (item 216).
4. ernest-httpd and ernest-epx release. ernest-httpd's session is told of the release's
   archive, `readRange` gone (item 186) and `Os.getEnv` and `Uri.percentDecode` in place of
   `Os.environment` and `Uri.decode` (item 216); ernest-epx's was told on 2026-12-02 that it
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

**7. Its row.** [`history.md`](history.md) gains the milestone's row, naming its log's
entries, and its section leaves the plan.

---

## Milestone 0.14.0 (`:trace f`, what a purge needs, the map's square and the shell's cap read), after Milestone 0.13.0

Items 1, 2, 167 and 185 moved here with the user on 2026-12-04 (the log's *The Trace After
MVP 4.5*, *The Release's Steps in One Place*): none is tied to Milestone 0.13.0's release.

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

- **185. The shell's cap read**, moved from ernest-httpd's plan by item 184 (the log's
  *The Site's Deployment Built*, and that repository's log's *The shell's cap at 40*),
  taken around 2027-01-28. The server's journal is read as `httpd` through the rule of
  `sudo`, for the lines of the server's design's *The sessions* that a shell's start or
  refusal writes: the shells turned away at 40, whether 20 would have held, by the starts
  made while 20 or more ran, and the most at once. `shell.most-at-once` in
  `site/deploy/config.json` and the slice's `CPUQuota` are sized again from them, with the
  machine's size, which the user decides that day, 8 GB or 4.
