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

**Ernest 0.16.0 is the last release**, of 2026-12-23, and the checkout works toward 0.16.1, a
patch, and then 0.17.0. The tag is `v0.16.0` at `c90eab05`, published on GitHub with its
archive (the log's *Ernest 0.16.0*). ernest-lang.org runs on 0.16.0 with ernest-httpd 0.7.0,
its packages' pages those of each project's release on 0.16.0 (the log's *The Site on Ernest
0.16.0*). Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the log's
*Ernest Stays at 0.x*).

A finding that an item names as the release review's before 0.14.0 is a line of
`docs/findings.md` as it stood at `530da03b`, before 0.14.1 as it stood at `40e1dfad`,
before 0.14.2 as it stood at `06517cf9`, before 0.15.0 as it stood at `4c10fbde`, and
before 0.16.0 as it stood at `dd77f6de`.

---

## Milestone 0.16.1 (a patch of what the first programs on 0.16.0 met)

A patch changes no library's listing, no type of the standard library's, the form's version
or the protocol's, since two patches of one minor connect (§12.5; the log's *A Patch
Release, 0.16.1, Planned*). An item of 0.17.0 that changes one waits for 0.16.1's tag.

- **351. A fault line names its process** (the log's *The Review's Asks, Answered* and *A
  Fault Line Names Its Process, Decided*). §11.2's fault line names the process as `Io.show`
  writes it, `the process <process.84> of League.play:18 faulted, restarted: …`, so the
  processes of one spawn site are told apart and two faults of one restarting process show one
  number (N21). §11.2 is written; the code is left, and about 50 lines quoted in the tests, the
  guides and an example change with it.

- **352. A name too long reads in the host's words** (the log's *The Review's Asks,
  Answered*). `enametoolong` leaves `Invalid` and answers `Other` with the host's words
  (`ern_io.erl`), so `Io.errorText(Invalid)`, `invalid argument`, is true of every case it
  holds; E.1 and E.17 lose the long name. The shell drops its own words for `Invalid` and
  `Timeout` and writes `Io.errorText`, as every job writes one cause one way (E2.1, language
  feedback 371). The report's and the error's words are the user's, in the item.

- **353. An unknown `X.toT` names `T.fromX`** (the log's *A Conversion's Help Both Ways,
  Planned*). §11.5 helps an unknown `T.fromX` toward `X.toT`, and not the mirror, where shape
  rule 3 puts the conversion in the type built: `Option.toEither` is refused with no help,
  where the conversion is `Either.fromOption` (issue 120, ernest-http's). An unknown `X.toT`,
  where `T` exports `fromX`, gets the help in the nearest name's place,
  ``help: the conversion from Option to Either is `Either.fromOption` ``. §11.5's sentence
  is written first.

- **354. A shown constructor the module cannot write back** (issue 121, the log's *The Issues
  of ernest-httpd's 0.7.0 Review, Planned*). E.1 says `Io.show` writes a constructor in the
  one form that reads back from any module, and §4.2 refuses that form under a `use` of its
  module or in a module nested under its namespace. The prompt prints such a value with its
  type in the session's names. To decide with the user: a narrower E.1, or the prompt writing
  a value in the session's names as D3 has it write a type.

- **357. A help that names a `use` that does not hold** (issues 124 and 125, the log's *The
  Issues of ernest-httpd's 0.7.0 Review, Planned* and *The Issues of ernest-epx's 0.7.0 Review,
  Planned*). At the prompt, where no `:load` is answered, §11.5's help writes the `use` all the
  same, and the prompt refuses it with the module's `:load`. In a build, `Order.None` gets
  ``write `use Shop.Order` `` where `Shop.Order` exports no `None`, and under that `use` the
  name is refused again. To decide with the user whether the help names a `use` only where the
  name stands under its target, and names the `:load` first at the prompt.

- **358. A doc example's sites for a `use`** (issue 127, the log's *The Issues of ernest-epx's
  0.7.0 Review, Planned*). `guide/style.md` has a file write a `use` for a nested module it
  names at more than one site, and does not say that an exported declaration's example, a
  module of its own (§11.2), counts its own sites, as epx and libsodium read it. To decide with
  the user, after item 355's verdict, which bears on it.

- **359. A package written for an earlier `ern`, said first** (issue 128, the log's *The Issues
  of ernest-epx's 0.7.0 Review, Planned*). The line that names the release a failing package is
  written for stands after the package's errors (§11.9), which only the package's writer can
  mend, and names no remedy. To decide with the user whether it comes first, with what the
  program can do, and the package's errors after it or not at all.

- **360. A package's pages name the package** (issue 129, the log's *The Issues of ernest-epx's
  0.7.0 Review, Planned*). `ern doc` heads a package's manual page `"Ernest 0.16.0" "Ernest
  Manual"` and its listing `# Modules`, where §11.4 says nothing of either. To decide with the
  user how a package's pages name the package and its release.

- **361. A repeated member's own place** (issue 130, the log's *A Repeated Member's Own Place,
  Planned*). `Json.RepeatedMember`'s `at` is its object's `{` (G.6), which for a member of a
  configuration's top level is line 1, column 1 wherever the repeat stands. To decide with the
  user whether `at` is the repeated name's own place, or the error names both.

- **362. The help for a type its module's `use` does not reach** (issue 126, the log's *A `use`
  Reaches the Type of Its Target's Name, Decided*). Under `use Epx.Window`, `Window` in a
  type's place is refused as `unknown type Window` with no help, and under `use Shop.Order`
  with `the nearest name is Ordering`. The refusal names the type whole in place of the nearest
  name, ``write `Epx.Window`; the `use` names the module``. Item 363 of 0.17.0 then makes the
  `use` reach the type.

- **364. A load path's module that a library hides** (issue 131, the log's *The Issues of
  ernest-libsodium's 0.2.0 Review, Planned* and *Issue 131's Further Cases*). A program's
  `crypto.ern` that names a module on the load path, which names Ernest's `Crypto`, is refused
  as `module cycle: Crypto, Leaf`, where §11.1 words its refusal only for a library or a named
  package that depends on the hidden library. Where the program's `crypto.ern` names nothing
  of the library, the build passes, and the run refuses with §11.3's `Libsodium.Sha256 was
  compiled against another Crypto; build Libsodium.Sha256 again`, which no build mends. In
  §11.1's own refusal, `give crypto another name` can be read as the module's name or the
  file's stem. To decide with the user the refusal's words for a module the load path gives,
  at the build and at the run, and whether the refusal names the file, `give crypto.ern
  another name`.

- **365. The installed packages, listed** (issue 132, the log's *The Issues of
  ernest-libsodium's 0.2.0 Review, Planned*). No job or help says which packages are installed,
  or at which version, which the installation's manifest holds (§11.9). To decide with the user
  between an option of `ern install` that lists them and a help that names the manifest.

- **368. `Bytes.slice` and the load path's options in the guide** (issue 135, the log's *The
  Issues of ernest-libsodium's 0.2.0 Review, Planned*). The guide's §8.7 names `Bytes.slice`
  without its arguments, whose second is an end index, and §9.2 lists `--load-path` and
  `--libs-dir` under `ern run` alone, where `ern test` and `ern shell` take them too.

- **369. An encrypted key's block that does not decode, in E.18's words** (issue 136, the
  log's *An Encrypted Key's Block That Does Not Decode, Planned*). `listenTls` given a key's
  file whose `ENCRYPTED PRIVATE KEY` block holds no encrypted key answers the host's raise,
  which a crafted block makes hold the key, where E.18 answers `key.pem: not a key`. Only the
  full table's two raises go to `failed/2` (`docs/otp_bugs.md`, 15), and every other raise of
  `ssl:listen` answers in `undecoded/1`'s words. Each kind of such block is tested, at the
  listen and reread at a handshake.

- **370. A list of lists joined, helped** (issue 137, the log's *The Issues of ernest-matrix's
  0.4.0 Review, Planned*). `List.flatten` and `List.concat` are refused as unknown names with
  no help, where §11.5 helps other languages' habits, and `List`'s page does not say that
  `List.flatMap(xs, fn(x) = x)` joins a list of lists. To decide with the user between the
  help and a sentence on `List`'s page.

- **371. A manifest earlier than a package it names** (issue 138, the log's *The Issues of
  ernest-matrix's 0.4.0 Review, Planned*). A root manifest whose `ernest` is 0.15.0 and that
  names matrix 0.4.0, written for 0.16.0, passes `ern unpack` and `ern build` under 0.16.0 with
  no word. To decide with the user whether §11.9 refuses it, naming both releases, as it refuses
  a running `ern` too early.

- **372. An installed package a root package does not read, said** (issue 139, the log's *The
  Issues of ernest-matrix's 0.4.0 Review, Planned*). With matrix installed, a project whose
  manifest names no package refuses `Matrix` as `no module Matrix under the source root or on
  the load path`, and the same module builds where no manifest stands. §11.2 says what the job
  read only where it read no root package. To decide with the user the refusal's words.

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

- **355. An exported example and its own module** (issue 122, the log's *The Issues of
  ernest-httpd's 0.7.0 Review, Planned*). 25 of ernest-httpd's 35 examples write a `use` of the
  module they document, since an exported declaration's example is a module of its own at the
  root (§11.2). In ernest-libsodium at `ebc1b0c`, 386 of the 402 `use` lines its doc blocks
  hold name the module they document. To decide with the user whether such an example names its
  module by its last segment with no `use`, against an example that pastes as it stands into a
  reader's module.

- **356. A TLS listener's own file, told apart** (issue 123, the log's *The Issues of
  ernest-httpd's 0.7.0 Review, Planned*). A refused key or certificate reaches each socket's
  first read as `Other` with the file's words, as a stranger's failed handshake does (item
  346). To decide with the user whether the listener's owner gets a value of its own for it.

- **363. A `use` reaches the type of its target's name** (issue 126, the log's *A `use` Reaches
  the Type of Its Target's Name, Decided*). A `use` whose target shares its namespace with a
  type reaches that type in a type's place, so `use Epx.Window` lets `Window` name `Epx.Window`
  there. §4.2's sentence is written first, with where a type of that name already in scope
  stands, and read cold once. It waits for 0.16.1's tag.

- **366. A fault's cause tested, not matched whole** (issue 133, the log's *The Issues of
  ernest-libsodium's 0.2.0 Review, Planned*). `Test.faults` compares the whole cause, and a
  foreign function's fault carries the host's term, a C file and line the binding's next pin
  moves. To decide with the user whether `Test` gains a form that takes a test of the cause.

- **367. A test vector in hexadecimal** (issue 134, the log's *The Issues of ernest-libsodium's
  0.2.0 Review, Planned*). A vector printed in hexadecimal goes through `Bytes.fromHex` and a
  helper that faults on `None`, since no literal of bytes is written so and `Option.expect`
  stays out. To decide with the user between a literal of bytes in hexadecimal, a change of the
  grammar, and a guide's word on the form a vector takes, which 0.16.1 could hold.
