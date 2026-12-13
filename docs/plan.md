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

**Ernest 0.14.0 is the last release**, of 2026-12-13, and the checkout works toward 0.14.1,
a patch, and then 0.15.0. The tag is `v0.14.0` at `840454e7`, published on GitHub with its
archive (the log's *Ernest 0.14.0*). Milestone 0.14.0 is done: the applications are
released on 0.14.0, ernest-lang.org runs ernest-httpd 0.5.0 on it, and the release is
announced (the log's *Milestone 0.14.0 Is Done*). Milestone 0.14.1 is next, and then
Milestone 0.15.0. Ernest stays at 0.x, with no promise of stability, and 1.0 has no date
(the log's *Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`.

---

## Milestone 0.14.1 (a patch of what the applications met moving to 0.14.0)

A patch changes no library's listing, the form's version or the protocol's, since two
patches of one minor connect and a shell of one runs on a node of the other (§12.5; the
log's *A Patch Release, 0.14.1, Planned*).

- **272. A doc line's text**, built: §2.2 states that a doc block's text is each line after its
  `///` less one space, as the lexer reads it, the template's issue carried as Ernest's 73 (the
  log's *A Doc Line's Text, Stated*).

- **273. A constructor's doc block within its item**, built: `ern doc` writes a constructor's
  or a field's doc block whole within its item, ernest-http's issue carried as Ernest's 74 (the
  log's *A Constructor's Doc Block Within Its Item*).

- **274. The release of a package that fails**, built: a job names the release a failing
  package is written for where it is earlier than the running `ern`'s, and `ern install` says
  which version stays, ernest-http's issue carried as Ernest's 78 (the log's *A Failing
  Package's Release, Named*).

- **275. A help that names what finds the module**, built: a job started outside any package
  names `--load-path` with the package's own build where the module stands there, and
  `--package-dir` only where a package its manifest names holds it, ernest-http's issue
  carried as Ernest's 76 (the log's *The Help That Finds the Module*).

- **277. A package's *Since***, built: `ern doc` writes a `since` line of a module that is
  not Ernest's own with its package's name, *Since http 0.1.0.*, and the shell's brief
  follows, ernest-http's issue carried as Ernest's 75 (the log's *A Package's Since,
  Named*).

- **278. A path that begins with `-`**, built: a path a help writes into a command is written
  `./-work/app`, and `--package-dir`'s clause names *the package* a file stands in, ernest-httpd's
  issue carried as Ernest's 79 (the log's *A Path That Begins With `-`*).

- **279. `ern unpack` makes `lib`**, built: where the manifest names a package and there is
  no `lib`, so that the download its refusal names runs, ernest-httpd's issue carried as
  Ernest's 80 (the log's *`ern unpack` Makes `lib`*).

- **280. A wait for a process not yet spawned**, built: no new form; `Test.reaches`'s page
  shows the wait for the spawner to take its message, then names what it spawned,
  ernest-httpd's issue carried as Ernest's 81 (the log's *A Wait for a Process Not Yet Spawned*).

- **281. Two sentences that read twice**, built: `reaches`'s held process named as E.21's
  `Suspended`, and 0.14.0's line on an accept worded as E.18's, ernest-httpd's issue carried as
  Ernest's 82 (the log's *Two Sentences That Read Twice*).

- **282. A wait leaves nothing behind**, decided, to build: the runtime keeps one trace
  session for the node, owned by a process of its own started at the first wait, and a
  wait monitors no process it watches, since the trace gives a process's end; E.24's
  sentence on the wait's own reads narrows to what E.21 allows, and `Test`'s page follows.
  ernest-httpd's issues carried as Ernest's 84 and 85 (the log's *A Wait Leaves Nothing
  Behind, Decided*). The build starts from the reader's prototype, kept with its probes
  outside the tree, and changes `docs/design/runtime.md`'s session for each wait and the
  tracer's tests in `ern_rt_tests`.

- **283. The build that wrote a compiled form, named**, decided, to build: `ern run` and
  `ern test` refusing another build's compiled form name the version it records, `compiled by
  ern 0.14.0, and this is ern 0.14.1; ern build compiles it again`, `another build of ern
  0.14.0` where the two versions' texts agree, and today's words with the advice where it
  records none; a form of another format is read for its version as data alone. §11.2's
  example follows. ernest-httpd's issue carried as Ernest's 86 (the log's *The Build That
  Wrote a Compiled Form*).

- **284. When a type alias is taken**, written: `guide/style.md`'s *What the standard library
  does* states when a module takes an alias, where it stands and what its comment says,
  ernest-epx's issue carried as Ernest's 87 (the log's *When a Type Alias Is Taken*).

- **285. A near name for a bare type**, decided, to build: an unqualified unknown type or
  constructor gets §11.5's near name among the module's own and the prelude's, `unknown type
  Optional` with ``help: the nearest name is `Option` ``; a bare value name still gets none.
  ernest-epx's issue carried as Ernest's 88, whose other half item 274 answers (the log's
  *A Near Name for a Bare Type*).

- **286. A `--libs-dir` that adds nothing**, decided, to build: `ern run`, `ern test` and
  `ern shell` refuse a `--libs-dir` under which no directory holds `ebin`, `no directory
  under erl/epx holds ebin, which --libs-dir names`, and where the directory holds `ebin`
  itself, with ``help: --libs-dir takes the directory that holds the application: --libs-dir
  erl``; §11.2 gains the sentence. ernest-epx's issue carried as Ernest's 89 (the log's *A
  `--libs-dir` That Adds Nothing*).

- **287. Negation named in its refusal**, decided, to build: prefix `-` on a type with no
  `negate` is refused as `negation is not defined on Distance`, with ``help: `fn
  Distance.negate` declares it`` where the module declares the type; a binary operator's
  refusal stays. §11.5 gains the sentence, where the report gives no operator's refusal.
  ernest-matrix's issue carried as Ernest's 90 (the log's *Negation Named in Its
  Refusal*).

- **288. A private type that binds, named as private**, decided, to build: a refusal of a
  bound type that names a foreign type another module keeps private adds `which Matrix keeps
  private`, as §11.5's private names are worded; §11.5 gains the sentence. ernest-matrix's
  issue carried as Ernest's 91 (the log's *A Private Type That Binds, Named as Private*).

- **289. A package's page through `man`**, made: guide §9.6 says `man Ernest.Leaf` finds the
  page where the installation's `bin` is on `PATH`, and `man -M` otherwise, ernest-matrix's
  issue carried as Ernest's 93 (the log's *A Package's Page Through `man`*).

- **290. What a foreign function's native code holds**, made: §10's promise that no process
  prevents others excepts a foreign function's native code, §12 says that it holds its caller's
  scheduler unless its library marks it as a long native call, and guide §9.2's signal names
  it, ernest-matrix's issue carried as Ernest's 92 (the log's *What a Foreign Function's Native
  Code Holds*).

- **291. A type whose field's type has an error, kept**, decided, to build: the field's type is
  left open and the type keeps its constructors and their fields, so a use draws no error of
  its own from that field and a mistake at a use is named truly, `Kind has no field nmae`,
  where the type was dropped and each use refused as `Kind has no field name`. §11.5's
  sentence on a failed definition's use gains the type. ernest-matrix's issue carried as
  Ernest's 94 (the log's *A Type Whose Field Has an Error, Kept*).

- **The release**, a patch, as [`reviews/release.md`](reviews/release.md) says of one, this
  week on the user's word. Issues 73 to 76, 78 to 82 and 84 to 94 close with it. It goes
  out with no post of its own, and an application moves to it at its own next release.

---

## Milestone 0.15.0 (what a purge needs, `:trace f` and the map's square)

Item 2 is taken first (the log's *Items 1 and 2 Move to Milestone 0.15.0*). Whether and when
item 1 is built is decided after it, since a node that lets go of a version changes what
"every version the node holds" means. Item 167 waits for OTP's answer to report 28, to be
filed on or after 2026-12-28 (`docs/otp_bugs.md`).

- **276. `Json.errorText`**, built and held: a `Json.Error` in words, as `Io.errorText` gives
  an `Io.Error`, ernest-http's issue carried as Ernest's 77. It adds to `Json`'s listing, so it
  waits for 0.14.1's tag; its diff is kept by the session and committed once the tag stands
  (the log's *A Patch Release, 0.14.1, Planned*).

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
  own recursion. Neither closes the square, and each is weighed against E.0 rule 1 and
  against keeping no code only for speed.
