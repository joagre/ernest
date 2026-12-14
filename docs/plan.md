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

## Milestone 0.14.2 (the costs W found after 0.14.1)

A patch changes no library's listing, the form's version or the protocol's (the log's *A Patch
Release, 0.14.1, Planned*). Each item is a cost of Ernest's own that W's run after 0.14.1
measured, judged against the host's best way of doing the same work, and each fix has a
regression test that fails without it, as `memory_checks.md`'s *A job's peak against its
input* asks (the log's *A Patch Release, 0.14.2, Planned* and *Never Better Than the Host*).
The six that a first user or a far end meets come first. W's lists and the probes that
measured them are kept by the session.

- **293. The standard library read once a job**: a build reads the library's 27 compiled files
  and inflates each about five times a module (`ern_prelude:stdlib_interfaces/0`), so a build
  of 100 modules that compiles nothing takes 2 s. Read them once for the job, as the
  compiler's own build is found once, and check each module against one prelude environment,
  as the shell holds it.

- **294. The shell's view of large bytes**: the shell lists every byte of a `Bytes` value
  before it cuts the list to what it shows (`ern_show:bytes/2`), so a file of 10 MB read by
  `Fs.read` peaks at 2.1 GB when it is shown. Take the shown bytes first.

- **295. The guide's line reader**: the reader of guide §8.8 searches the whole buffer for its
  last line feed at each piece, so a line of 10 MB takes 200 s, and one client stalls a server built
  from it. Search the piece just read. `examples/shout.ern` has the same shape.

- **296. A supervisor's group in time linear in its children**: the watcher checks a new child
  against every member and walks the list to append it (`supervisor.ern`, `watching` and
  `inOrder`), so 32,000 children take 12 s, against 0.25 s for the host's supervisor. Keep the
  members newest first, and membership in a map.

- **297. A paste the terminal does not bracket**: the shell's editor edits and repaints the
  whole input at each key of it, so 1,000 characters take 1.8 s and 10,000 take 244 s, where
  the host's `erl` edits one read at once. Edit and repaint once a read.

- **298. `Markdown`'s inline text in linear time**: emphasis or a link that opens and never
  closes is searched again for each opener, so a paragraph of 100 KB takes 17 to 42 s, and a
  long paragraph is held as lists of its characters, 180 to 560 times its text. Take
  CommonMark's own delimiter stack, with its openers' bottom, over the text itself.

- **299. `ern test` of a directory loads each unit once**: for each tested module, the run
  reads, decodes and loads again every module it reaches, so a tree of 497 modules tests in
  75 s, and one of 2,002 did not end in half an hour. Take a unit the run holds as held, and
  read only those new to it.

- **300. A directory build holds what its order needs**: the build holds every module's parse
  to its end, 250 MB more at 497 modules and 1 GB at 2,002, also where nothing compiles, and
  `ern doc` does the same. Keep of each module what finding its dependencies reads, and parse
  it again at its turn.

- **301. `String.words`, `toAsciiLower` and `toAsciiUpper` walk their text**: each builds a list
  of every grapheme or character first, and `words` holds 4.1 GB for 10 MB, where the host's
  `string:lexemes/2` holds 516 MB. Walk the text a grapheme at a time.

- **302. A failing `Test.equal` of large texts**: it builds both texts' graphemes to find where
  they part, 5.9 GB for 10 MB under `ern test`. Find the bytes' common prefix first, as
  `binary:longest_common_prefix/1` does, and count graphemes only up to it.

- **303. `List`'s builders loop as the host's do**: `repeat`, `range`, `tryMap`, `partition` and
  `splitWhile` recurse in the body. At 10 million elements they hold 2.4 to 3.2 times what
  `lists:duplicate/2`, `lists:seq/2` and `lists:partition/2` hold, and `tryMap` 5.4 GB for an
  answer of 160 MB. Rest on the host's functions, or loop and reverse once.

- **304. `Map`'s and `Set`'s searches stop at their answer**: `any`, `all`, `find` and
  `forEach` of both, and `Set.fold`, build the list of every entry before they look. Walk the
  entries with the host's `maps:iterator/1` and `maps:next/1`.

- **305. A long literal of constants as one literal**: past 256 elements the emitter writes a
  list or a tuple literal as a chain of bindings, which the host's compiler folds in time
  that grows with its square, so 10,000 elements take 9 s and 30,000 a minute. Write one
  whose elements are all constants as the one literal the host holds.

- **306. `ern format` in time linear in a line**: it slices each token's text from the start of
  its line (`ern_format:text/2`), so a line of 437 KB formats in 40 s, and a type of 16,000
  constructors, laid out on one line for its page, builds in 23 s. Take each token's text by
  its offset.

- **307. The redundancy check in time linear in a `match`**: each clause is judged against
  every row before it (`ern_exhaust`), so 16,000 clauses take 6.7 s. Judge a clause against
  the rows of its first column's key and the rows that begin with a wildcard.

- **308. A module's private examples compiled once**: each doc example of a private
  declaration compiles the whole module again (`ern_examples`), so 160 of them take 12 s,
  against 2.5 s on exported functions. To decide with the user, the session's recommendation:
  check each example alone against the module's checked environment, so that each failure
  stays its own, and compile those that pass in one copy of the module.

- **309. A chain of one operator in linear time**: a long chain of `<>`, `|>` or `+` is walked
  again at each level in the formatter (`start/1`), the emitter (`binary_append/2`) and the
  build (`references_in/1`), so 32,000 operands of `<>` format in 29 s. Find a chain's
  operands once.

- **310. The host's costs, written down**: a line of `known_issues.md` and a report in
  `otp_bugs.md`'s queue for each cost W showed with OTP alone. `string:lowercase/1`,
  `uppercase/1` and `casefold/1` hold a frame for each character of a binary, about 220 times
  the text. The others are the host's printer behind `Io.show`, a process that spawns while
  its mailbox floods, the compiler's `sys_core_fold` and `v3_core` on a long chain of
  bindings and a deep nesting of calls, and `erl_prettypr` under `--emit-erl`. The two
  reports of 0.14.1's review on a process that holds part of a large binary join them.
  Nothing is written around any of them.

---

## Milestone 0.15.0 (what a purge needs, `:trace f` and the map's square)

Item 2 is taken first (the log's *Items 1 and 2 Move to Milestone 0.15.0*). Whether and when
item 1 is built is decided after it, since a node that lets go of a version changes what
"every version the node holds" means. Item 167 waits for OTP's answer to report 28, to be
filed on or after 2026-12-28 (`docs/otp_bugs.md`).

- **276. `Json.errorText`**, built and held: a `Json.Error` in words, as `Io.errorText` gives
  an `Io.Error`, ernest-http's issue carried as Ernest's 77. It adds to `Json`'s listing, so it
  waited for 0.14.1's tag; its diff, kept by the session, is committed now that 0.14.1 is out
  (the log's *A Patch Release, 0.14.1, Planned*).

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
  own recursion. Neither closes the square, and each is weighed against E.0 rule 1 and
  against keeping no code only for speed.
