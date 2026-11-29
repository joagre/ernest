# The findings of the release review before 0.12.0

Found on 2026-11-29 over commit `35a12236`, by the release review of [`reviews/release.md`](reviews/release.md). It is MVP 4.18's item 2. The lines sorted from the readers' lists come first, and the lists stand whole below them.

A finding is named by its list's heading and its number, `M 1` or `C4 clarity 2`, since the lists number alike. Where a list numbers each group afresh, the group's first word stands between.

The readers' programs, their briefs, the listings and the checks' outputs are kept outside the repository, in the session's probes directory, `release_0120/`. A path below written `scratch/X/…`, `listings/…`, `diffs/…`, `checks/…` or `bench/…` is under it. `clone/`, or `CLONE`, is the clone the readers read, which a fresh clone of `35a12236` makes again, and a path of the repository is the clone's at that commit.

## The readers

Thirteen readers, each an agent of its own with the brief `briefs/X.md`. The readers of the report, the guides and the documents ran on the stronger model at the session's effort, and the readers of the code on the coding model at the stronger effort, as [`agents.md`](agents.md) has them.

The review before 0.11.0 read the report whole, so the report's readers read its diff since `v0.11.0`, 58 changed lines, each in its section read whole. The code's readers read their parts' diff since `v0.11.0`. The emitter's own modules, the nodes', the shell's Ernest, the lexer, the formatter and the Emacs mode did not change, and have no reader.

| Reader | What it read | Its counts |
|---|---|---|
| P | the report's diff against §0 | 6 defects, 10 clarity, 3 language; no count moved |
| K | the report's diff and the argument, cold | 10 defects, 11 clarity, 3 language, 6 kept |
| U | the guides' and the tour's sections that teach what changed | 4 defects, 5 clarity, 1 language |
| N | the newcomer, with the program `bank` | 2 defects, 20 clarity, 11 language, 10 names |
| L | the Erlang programmer, the tour typed whole | 2 defects, 11 clarity |
| M | the Gleam programmer, the tour typed whole | 3 defects, 17 clarity, 4 language |
| C1 | the parser and its tests | 6 defects, 7 clarity |
| C2 | the checker, and the emitter's tests | 9 defects, 10 clarity |
| C4 | the runtime | no defect, 13 clarity |
| C5 | the shell's Erlang, the builder, the command line's tests | 5 defects, 7 clarity |
| C7 | the tests under `test/`, and the site's template | 4 defects, 9 clarity |
| E | the Ernest that changed, `tcp.ern`, `http.ern` and the site's generator | 1 defect, 9 clarity, 3 language |
| S | security, over what changed in what it reads | 1 exposure, 2 clarity |

## What was read in part

Each list says at its end what its reader read and how. Where a finding may be missing:

- K, P and C4 ran no TLS program for E.18's sentences on a close; C4 did, for `alert_timeout` alone.
- C4 ran nothing on two nodes: the process kept for an adapted address and an `Os.exit` after the end's wait are read by it and not run. K, P and C7 ran both on two nodes.
- No reader ran a foreign process as a fault's target.
- S did not read the shell's code for its history and its startup files, nor `Http`'s parsers, which did not change.
- The diff the session gave C7 left out `tools/site.ern`, `tools/site/check.ern` and `test/ern_shell_tests.erl`, which went to E and C5. C7 read them from git.
- N tried no package, no foreign code, no socket and no shell at a real terminal. L and M ran no `make install` and no release archive.

## The lines

Sorted on 2026-11-29 by three sorters and a joiner that decide nothing, into the buckets of the log's *The Findings Pre-Sorted*, and read by the session: 211 lines. A finding that several readers met stands in one line that names each.

- `1`, `1r`, `2a` and `2b` are `fix`: 14 lines in a document, 2 in the report with every rule keeping its meaning, 56 in code where nothing a program, a user or a test's outcome sees changes, and 4 defects in code that a report sentence covers, each with a test.
- `3` is `decide`: 88 lines in 21 families, taken with the user a family at a time.
- `4` is filed, 29 lines: an item of the plan, `felt` with its entry of `language_feedback.md` or `new`, `known` with its line of `known_issues.md`, or `dropped` with the reason.
- `5` is a matter of clarity whose fix is not plain, 18 lines, which `reviews/release.md`'s fourth step drops. The session read each, and none shows a sentence false.

The mark `false` stands where a program shows a sentence of the report false, on 13 lines, and `user` where a first user meets the finding, on 35. An owner is the part of the repository a brief is cut by.

The session moved two lines: *C7 3*, which its sorter sent to `3` for its two fixes, is `2a`, test code alone, by its reader's first fix; and *P 15* is dropped, where its sorter had it `1r`.

The `1` and `1r` lines are made, on 2026-11-29 by the session, but *E 5*, whose examples are the libraries' builder's: *L 8* reads "of arbitrary precision, to the limit Erlang's have", since a result past the host's integers faults (§10), and *U 2* lists rules 6 and 8 with the nine.

### `1`, fix: a document

#### guide

- **N 2 (the guide)** `1` user — `guide/language.md:124`: "`Io.show(x)` is ... any value as its source would write it", where §4.4 (`language.md:479`) and E.1 have `<abstract>` outside the type's module; the guide never names `<abstract>`. Fix: line 124 says "any value its module can see into", and the guide's §7.2 says once that an abstract value shows as `<abstract>` outside its module. Owner: guide.
- **U 3 (line 592)** `1` user — `guide/language.md:592`: "report Appendix G lists the libraries there are" reads as if no other library exists, where Appendix G now says any other is a package (§11.9). Fix: "report Appendix G lists those of the toolchain's, and any other is a package (§9.6)". Owner: guide.
- **N 21** `1` — `guide/language.md:594` says two prelude functions stand under `Address`, and leaves out `Io.show`, which §9.4 puts in the prelude, so `:browse Prelude` lists it. Fix: line 594 names `Io.show` too, standing under `Io`. Owner: guide.
- **U 4** `1` user — `guide/language.md:957`: the rule on a field read or an operator on a message whose type nothing fixes is cited as report §11.5; it is §4.8's (`language.md:543`). Fix: cite report §4.8. Owner: guide.
- **N 13** `1` — `guide/language.md:1419`: "Beneath the trace the report lists", 60 lines after "the report" meant the language report (line 1361). Fix: "Beneath the trace the fault lists", as `why.md` line 246 says. Owner: guide.
- **N 14** `1` — `guide/language.md:2905` calls `Code.running` "a *form*", the guide's one italic use of the word; `language.md:366` calls it one of five primitives, and `:type` says "a primitive". Fix: "a *primitive*, a call the compiler reads by a rule of its own". Owner: guide.
- **L 8** `1` — `guide/language.md:3447`: "Integers are exact, and bounded as Erlang's are", where §2.1 says arbitrary precision, and `9223372036854775807 + 1` answers `9223372036854775808`. Fix: "Integers are of arbitrary precision, as Erlang's are." Owner: guide.

#### guide-other

- **U 7** `1` — `guide/deployment.md:115`: standard error is said to hold faults and section 7's lines alone, where §11 (`toolchain.md:90`) now writes the host's reports of a failed `on_load`. Fix: add "and the host's reports of a module's `on_load` that failed, in the host's words (report §11)". Owner: guide-other.
- **U 2** `1` — `guide/style.md:13`: "Nine of the shape rules bind a library outside the standard library too" is the count before 9f014258; E.0 (`library.md:186`) now has all eleven hold in every library. Fix: "The eleven shape rules bind ...", rules 6 and 8 added to the list. Owner: guide-other.
- **L 13, M 19** `1` — `guide/why.md:190-202`: the sample `ernest.conf` lists a peer's `name`, `public-key`, `network-address`, where `ern config` and tour:103 write `name`, `network-address`, `public-key`; listed in `unchecked.txt`. Fix: write the block in the order `ern config` writes. Owner: guide-other.

#### tour

- **L 2** `1` user — `tour/README.md:72`: "(§4.4)" for `Address.call`'s `Some`/`None`; the guide's §4.4 is *Selective receive and `after`*, and the rule is §4.5's (`guide/language.md:959`, 971). Fix: "(the guide's §4.5)". Owner: tour.
- **M 5** `1` user — `tour/README.md:476`: "this spawn would have to carry a function as a message's value", where the spawn carries no message; the sentence before states the rule rightly. Fix: "and a message to this process could carry a function, which nothing carries across". Owner: tour.

#### readme

- **L 10** `1` user — `README.md:51`: "chapter 2 makes the two directories and starts `foo`"; tour chapter 2 makes three (`a`, `foo`, `bar`) and starts two nodes. Fix: "chapter 2 makes the directories and starts `foo` and `bar`", or "makes the directories and starts `foo`". Owner: readme.

#### stdlib+libs

- **E 5** `1` — `tcp.ern` `ipAddress`, `http.ern` `target` and `filePath` pages: no example line shows an edge the new sentences state (a leading zero, userinfo or an empty host, an absolute form), and `target`'s `Host` paragraph names no `Uri.parseAuthority`. Fix: one example line each, `Tcp.ipAddress("192.0.2.07")` waiting on E 1's verdict, and a *See also* naming `Uri.parseAuthority`. Owner: stdlib+libs.
  - `Http.target` and `Http.filePath` have their examples. A *See also* may name another library's module and none of its declarations (`ern_doc_tests:see_also/2`), so `target`'s paragraph on the `Host` header names `Uri.parseAuthority` in its prose. `Tcp.ipAddress`'s example waits on *E 1*.

### `1r`, fix: the report

#### report

- **K 21** `1r` — `language.md:684` (§5.7, a fragment): `let words = input |> String.trim |> String.toLower |> String.toList` binds a `List(Char)` to `words`, beside `String.words`. Fix: name the local `chars`. Owner: report.
- **K 13 (chain)** `1r` — `language.md:825` (§6.5): "a process it spawns heads a chain of its own" uses "chain", explained only in E.24 (`library.md:983`). Fix: cite Appendix E.24 there. Owner: report.

### `2a`, fix: code where nothing seen changes

The runtime's lines, the command line's, the libraries', the site generator's and the tests' are built, on 2026-11-29, by five builders, each in a clone of its own, and applied and read by the session (the log's *The Review's First Round Built*). A part that is not built is noted beneath its line. The parser's lines are built on 2026-11-29 with its three decided families (the log's *The Parser's Three Families Built*), *C1 Kept (`expect_after_items/2`)* differently: the families gave `/2` callers again, so it stays. The checker's lines are built on 2026-11-29 with its four decided families, and *C2 8*, *C2 2, C5 2*, *C2 5* and *N 22* with them (the log's *The Checker's Families Built*): *C2 14*'s `FoundResult` is not made, the value being used once, and *C2 15*'s `IsExported` is a function, `is_exported/3`.

#### front

- **C1 10** `2a` — `ern_parser.erl:1882-1886` against 1900-1907: `delimiter_instead/3` builds `expected_instead/2`'s text a second time. Fix: `expected_instead/3`, with `/2` passing `undefined`. Owner: front.
- **C1 11** `2a` — `ern_parser.erl`: `expect_delimiter` and `delimiter_instead` are named for the token's role, `Help` in five functions holds only an `=`'s help, and `import_test` names a word. Fix: `expect_after_expression`, `EqualsHelp`, and a test name that states the behavior. Owner: front.
- **C1 12** `2a` — `ern_parser.erl` line 1880, header lines 4-5, lines 646-650, and the test comment at 282-285: stale comments ("after an expression", "no backtracking", `->` "is refused with the form to write" unqualified). Fix: mend each, and merge 646-650 with the paragraph at 652. Owner: front.
- **C1 Kept (`expect_after_items/2`)** `2a` — `ern_parser.erl:1864-1865`: `/2` has no caller but `/1`. Fix: `/1` calls `/3`, and `/2` goes. Owner: front.
- **C1 13, C1 Kept (duplicated assertions)** `2a` — `ern_parser_tests` `result_annotation_test` 294-295 and `an_arrow_before_a_body_test` 1753-1754: both tests assert the same two inputs. Fix: drop them from one test. Owner: front.
- **C1 The tests** `2a` — `ern_parser_tests`: no test holds six helps (the match's `{` after the scrutinee, the receive's `}`, the `after` clause's `->`, the `)` of `size(...)`/`unit(...)`, the tuple's `)`, the bitstring's `>>`), or `needs` after a result type. Fix: one assertion each, citing §11.5. Owner: front.

#### checker

- **C2 11** `2a` — `ern_typecheck.erl:197-199`, a record comment: names `annotatable/1`, where `annotatable` takes two arguments and an operator's local is `operands_local/2`'s. Fix: "(annotatable/2; an operator's, operands_local/2)". Owner: checker.
- **C2 17, C2 Kept (`set_forms`)** `2a` — `ern_typecheck.erl:329-332`: the outer `set_forms` is redundant since line 313 puts the forms on the env; a mutant without it passes all tests. Fix: drop it. Owner: checker.
- **C2 14** `2a` — `ern_typecheck.erl:5513-5535`: `discarded_rule`, `Value` and `Discarded` do not say what they hold. Fix: `discard_helped/4`, `FoundResult`, `IsResultAlone`. Owner: checker.
- **C2 12** `2a` — `ern_typecheck.erl:6083-6084`, `call_needs_mailbox`'s comment: names a top-level `let`, which never reaches it (its mailbox is `Never`, refused as a mismatch). Fix: drop the top-level `let` from the comment. Owner: checker.
- **C2 13** `2a` — `ern_typecheck.erl:6097-6108`, `run_needs_mailbox`: copies `needs_mailbox/5`'s `Need` and `needs_mailbox/4`'s message; the text stands three times. Fix: one `call_needs_mailbox` that picks the case and passes `needs_mailbox` the help with the clause appended. Owner: checker.
- **C2 10** `2a` — `ern_typecheck.erl:8332-8337`, `nearest/4`'s comment: cites *The First Hour Decided* for the bar, which is *The Nine Helps Built*'s 0.85, and one line breaks the wrap. Fix: cite *The Nine Helps Built*, and rewrap. Owner: checker.
- **C2 15 (`Written`)** `2a` — `ern_typecheck.erl:8344-8387`: `Written`, `IsWritten` and `written_form/3` mean three things. Fix: `IsExported`, and `code_name/3` beside `ern_types:code_namespace/2`; `nearest/4` becomes `nearest_help`. Owner: checker.
- **C2 16** `2a` — `ern_typecheck.erl`, `nearest/4`: `lists:last(lists:sort(...))` is `lists:max(...)`, the bar can filter in the comprehension, and `nearest_candidates/3` exists for the `$` test alone. Fix: shorten as the reader writes it. Owner: checker.
- **C2 9** `2a` — `ern_typecheck_tests`: mutants pass all 315 tests for the forms set at 312-313, `written_form`'s local branch, the member exclusion (8372), the rigid check in `discarded_rule` (5521), the `$` exclusion, and the guard's right operand (5722). Fix: one assertion each in the test of its section. Owner: checker+cli.
- **C2 15 (`nearest` field), C5 7** `2a` — `ern_diagnostic.hrl:7` and `:28`: the field `nearest` holds the help's text, not a name. Fix: rename it `nearest_help`. Owner: checker+cli.
- **C5 6** `2a` — `ern_diagnostic.hrl:21-23`: says `unknown_namespace` is for the shell's `:load` alone, where four other functions now read it. Fix: name what each reads it for. Owner: checker+cli.
- **C2 18** `2a` — `nearest_name_test` (7207): a claimed member case is absent, two funs named `Near` and `Nearest`, a comment's figures mixed, `nested_check/2` used once; `discarded_lambda_value_test`'s two `assertNotEqual` pin nothing; the emitter tests' `Seven` (2946). Fix: a member case, renamed funs, drop `nested_check`, `assertEqual` on the help, rename `Seven`. Owner: checker+emitter.

#### runtime

- **C4 clarity 9** `2a` — `ern_rt.erl:445-455`, `faulted/3`'s comment: "one with a row" then excepts a resource's process, which has a row; line 451 breaks short. Fix: "one the program spawned, with a row, and one kept…", and reflow. Owner: runtime.
- **C4 clarity 7** `2a` — `ern_rt.erl:4767`: `Exited` holds the run's outcome, an exit only sometimes. Fix: `Ended1`. Owner: runtime.
- **C4 clarity 8** `2a` — `ern_boundary:unloaded/1` (beside `ern_code:unloaded/1`) answers text; `ern_os:ended_with/2` stops the program, beside `ern_rt:ended_with/2`, which answers a term. Fix: `unloaded_text/1` and `die_with/2`. Owner: runtime.
- **C4 clarity 2** `2a` — `ern_os.erl:14-18`, the header: omits a fault from how a program and its process end (E.23). Fix: add "or a fault ends it (§6.5)" to both lists. Owner: runtime.
- **C4 clarity 11** `2a` — `ern_os.erl:85-94`: a new paragraph is joined to the one before with no blank `%%` line. Fix: add it. Owner: runtime.
- **C4 clarity 3** `2a` — `ern_os.erl:418-419`: the `'$ern_fault'` clause in `starting/3` can never run, since nothing knows the process before the `<<"s">>` answer. Fix: drop the clause. Owner: runtime.
- **C4 clarity 13** `2a` — `ern_os_tests:1680` copies `ern_tcp_tests:2559`, and one `Reporter` line stands at 13 sites in four runtime test modules. Fix: one pair in `ern_helpers`, the faults option and the collector. Owner: runtime.
- **C4 clarity 12** `2a` — `ern_tcp.erl:34-36`, the `-dialyzer` comment: says the loops end only at a close or the owner's death. Fix: "end only in an exit, however they end". Owner: runtime.
- **C4 clarity 10** `2a` — `ern_tcp.erl:147`: the comment's subject is unclear. Fix: "Unset, it has the host's process of the connection read 5,000 ms in its `terminate`". Owner: runtime.
- **C4 clarity 4** `2a` — `ern_tcp.erl:784-793`, `accept_closed/2`'s comment: omits a fault from the ways the socket closed. Fix: add "a fault sent it (ern_rt:fault_ended/1)". Owner: runtime.
- **C4 clarity 5** `2a` — `ern_tcp.erl:937-940`, `971-974` and `977-981`: one form three times (stop the writer, close, exit), whose copies must agree. Fix: one helper, `ended(Connection, ExitReason)`. Owner: runtime.
  - Built as `die_with/2`, the name `ern_os`'s own takes by *C4 clarity 8*: the function gives no value, and `ended/2` would be a participle (`docs/code_style.md`).
- **C4 clarity 6** `2a` — `ern_tcp.erl:978`: `Ended` names an exit reason, where elsewhere in the module it is the socket's end's moment. Fix: `ExitReason`. Owner: runtime.
- **C4 Changed behaviors no test** `2a` — runtime tests: no test holds `ern_os:over/2`'s fault clause on an exited program, `listener_closed/1`'s fault clause, a fault on a TLS socket, `fault_ended/1`'s `program_end` branch, a bad message to a socket or a program, or a `readForever` a fault ends. Fix: one test each, citing §6.5, §8.4, E.18, E.23. Owner: runtime.

#### cli

- **C5 9** `2a` — `ern_build.erl:1798-1803`, `checked/4`'s comment: omits `library_hidden/2`. Fix: add it. Owner: cli.
- **C5 10** `2a` — `ern_build.erl:1810-1812`: `DependencyRoots` is a `load_path()`. Fix: call it `LoadPath`. Owner: cli.
- **C5 11** `2a` — `ern_cli_tests.erl:2441`: comment says "a library's and a program's module's alike", but the test uses `List`. Fix: "the standard library's". Owner: cli.
- **C5 4** `2a` — `ern_cli_tests.erl:2484-2489`, `nearest_name_help_test`: the `gg` fixture scores 0.833, below the 0.85 bar, so it cannot test the out-of-reach help's precedence over the nearest name. Fix: use `total` and `totals`. Owner: cli.
- **C5 8** `2a` — `ern_shell.erl:3046-3050` and `ern_build.erl:1821-1826`: one chain of helps (`library_hidden`, `found_nowhere`, `nearest_hinted`), written twice and deeply nested, whose copies must agree. Fix: bind `IsFound` first, and give both callers one `ern_build` helper. Owner: cli+shell-erl.
- **C5 The new tests** `2a` — the build's and the shell's tests: no test holds the help in `:reload`'s path (`compiled_again/2`, 4512-4516), a type's nearest name in `ern build` or a type's help at the prompt, the absence of `:browse` in a `:load`ed module's source, or a startup file's input. Fix: one case each, citing §11.5. Owner: cli+tests.
  - Built but the `:browse Prelude` case, which waits on *C5 3*.

#### stdlib

- **E 6** `2a` — `tcp.ern:629-639`, `ipAddress`: searches the text's bytes for `%`, `+`, `-`, a second way beside E.5's `toList` form; a probe shows both agree. Fix: `List.any(String.toList(text), fn(char) = List.contains(['%', '+', '-'], char))`, and drop the comment's second sentence. Owner: stdlib.

#### libs

- **E 3 (`get`), E 7** `2a` — `http.ern:4174-4212`: `absoluteAuthority` copies `filePathLeft`'s `get` and `placed` lambdas, reads `target(get(text))` beside the module's `targetOf`, and `get` builds a request under the container verb; the placing lambda stands in 3 tests and a doc example. Fix: a top-level `placedOf(method, text)` beside `targetOf`, and `targetOf("GET", text)` in the new test. Owner: libs.

#### tests

- **C7 7** `2a` — `ern_docs_tests:790-791`: "left out five" has no noun. Fix: "A regression: a list written out by hand left out five of the top directories". Owner: tests.
- **C7 13** `2a` — `ern_docs_tests:793`: `Tops` runs `git ls-files` once per document for one answer. Fix: compute it once in `document_paths_test`. Owner: tests.
- **C7 10** `2a` — `ern_nodes_tests:3866`, `:8679`: `writeMegabyte`, `ern_kept_held:held/0` and `Firer` do not say their work. Fix: `started`/`spawnedAndWritten`, `until_delivered/0`, `FireSocket`. Owner: tests.
  - `Firer` and `held/0` are renamed. `writeMegabyte` stays, dropped: `started` names another function of the program, `spawnedAndWritten` is no verb, and an older test's program has the same name for the same work.
- **C7 5** `2a` — `ern_nodes_tests:8504-8517`, `:8602-8616`, `:8728-8742` and four older tests: one six-line two-node setup repeated; `kept_wrap_fault` and `kept_wrap_fault_after_return` share their ending. Fix: one helper that starts the program on a beside a bare b, and one test over a table of {program, printed, said}. Owner: tests.
- **C7 8** `2a` — `ern_site_tests:8-14`: the header's list of what each test holds omits robots and the sitemap. Fix: add both. Owner: tests.
- **C7 9** `2a` — `ern_site_tests:257`, `:259`: `Written` holds the expected text, and `26` restates `pages/0`'s count. Fix: `Expected`, and `length(files(?EXPECTED)) - 1`. Owner: tests.
- **C5 5** `2a` — `test/ern_shell_tests.erl:6014-6041`: the prompt test cannot fail if the `:load` moved after the other two helps in `load_hinted/2`. Fix: add C5 1's `Greet.Extra` case, expecting the nearest name, once C5 1 is decided. Owner: tests.
- **C7 12** `2a` — `test/ern_shell_tests.erl:6014-6018`: comment hard to parse. Fix: "where no name is above the bar (`foldl`, 0.767 to `foldLeft`) and `:browse` takes the namespace, with the `:browse` that lists its names". Owner: tests.
- **C7 Changed behaviors no test** `2a` — site and nodes tests: no test holds the sitemap's percent-encoding of a segment, or two `Os.exit`s after the wait (the first gives the status); the `:browse Prelude` help waits on C5 3. Fix: one case each. Owner: tests.
  - The sitemap's encoding of a segment has its test. The two `Os.exit`s after the wait have none: each caller blocks once its exit is sent, so no test orders the two, and what one would assert is *C7 1*'s to decide.
- **E 3 (`siteAddress`, `urls`, `located`)** `2a` — `tools/site.ern:47`, `:258`, `:274`: `siteAddress` is an origin where an address is a page's path, `urls` holds lines, `located` answers a URL. Fix: `siteOrigin`, a name for the lines, `urlOf`. Owner: tests.
- **E 9** `2a` — `tools/site.ern:271-278`, `located`: percent-encodes characters a path segment may hold raw, so a page named with `@` would be listed under another URL; no page today has one. Fix: say in the comment that every name is unreserved (or encode only what a segment cannot hold). Owner: tests.
  - The comment's fix is taken. A page's name that held `@`, `:` or a sub-delimiter would be listed encoded where its links name it raw; no page of the repository has one.
- **E 8** `2a` — `tools/site.ern:282-283`: robots.txt is written through `Template.Line`, a line a template's indentation reaches. Fix: join the lines with a line feed after each (see E 11). Owner: tests.
- **E 4** `2a` — `tools/site/check.ern:9`, `:53-56`: `pages` gives the link check a second job, answers in `Fs.list`'s unspecified order, and walks the site a second time. Fix: `checked` answers the sorted addresses it walked, and the sitemap is written from them after the check. Owner: tests.
- **C7 6, E 3 (`Check.pages`)** `2a` — `tools/site/check.ern:55` beside `:30`: the export `pages` answers addresses, while the local `pages` holds `Read` records. Fix: rename the export `addresses`. Owner: tests.
- **C7 11, C7 Kept (10000 ms)** `2a` — `ern_integration_tests:1861-1902` and `ern_tcp_tests:3856`: fixed 10 s bounds where the harness's rule gives `wait_ms`, and a `DOWN` receive with no bound. Fix: `ern_harness:wait_ms()`, the `waitMs()` declaration, and an `after` on the `DOWN`. Owner: tests+runtime.
  - Built in `ern_integration_tests`, whose test counts eight steps. `ern_tcp_tests:tls_taken/2` keeps its 10 s, dropped: the runtime's unit tests do not load the harness, and bound each wait by a figure of their own at 83 sites.
- **E 2** `2a` — `tools/site.ern:47` and `site/templates/base.html:10`: the site's origin written twice; robots.txt builds its URL by hand, and `sitemap.xml` stands twice (:248, :264). Fix: a token in base.html filled from `siteAddress`, and `"Sitemap: " <> located("/sitemap.xml")`. Owner: tests+site.
- **C7 3, C7 Kept (`build/`)** `2a` — `ern_docs_tests.erl:784-795`, `exists/1` at :813: the paths test claims to check `build/`, but `exists/1` passes every path git ignores, so a `build/` path never fails, at one `git check-ignore` each. Fix: drop `"build/"` from `Tops` and from the comment. Owner: tests.

### `2b`, fix: a defect a report sentence covers

#### checker

- **C2 8** `2b` false — `ern_resolve`: `type Pair = Pair(left : M12.Shap)` gives "App.M12.Shap is the module's own Shap" with ``help: write `Shap` ``, a type nothing declares, then `unknown type` at the same span; §4.2's rule is for a module's own type. Fix: give the too-long-name error only for a name the module declares. Owner: checker.
- **C2 2, C5 2** `2b` false — `ern_typecheck.erl:8360-8372`, `candidates("name", ...)` reads `#env.globals`: an export of the module's own namespace declared after the use is never offered (`m6.ern` against `m7.ern`; `Main.mian` with `main` last), against §11.5's "the nearest name … that the namespace exports". Fix: take the own namespace's names from the env's exported set, with a test of a later declaration. Owner: checker.
- **C2 5** `2b` false — `ern_typecheck.erl:8395-8401`, `is_value_name`: an exported name beginning with `_` (§2.3's `ident`) is never offered; `Util._scael` beside `_scale` gets no help. Fix: remove `is_value_name`, with a test. Owner: checker.

#### emitter+shell-ern

- **N 22** `2b` false — `:browse` writes a parameter given as a pattern bare, `Bank.Money.toCents(Bank.Money.Money) : Int`, where §11.2 (`toolchain.md:292`) has `:browse` write a function as its page's code block writes it, and §11.4 (line 528) writes `_ : Plan` for such a parameter, as `ern doc` does (`toCents(_ : Money)`). Fix: `:browse` writes `_ : T` for a pattern parameter, with a test that cites §11.2. Owner: emitter+shell-ern.

### `3`, decide

#### The sentences

- **P 11, K 14, K Kept (E.0's by-name exceptions)** `3` — `library.md:175` (E.0 rule 3): "E.13's generator and E.27's draw, each of which stands with its module by name" leans on `Random` entering by name, where `Peer` does not, and E.0's by-name exceptions grow sentence by sentence. Fix: "E.27's draw is kept by name", as `Io.debug` is. Owner: report. Decide: the sentence's wording, and whether the exceptions are read as a rule that grows exceptions.
  - Filed, decided with the user on 2026-11-29: item 177, the report's recuts. The sentence is 2026-11-28's (*The Draw Named in Rule 3*), and whether E.0's exceptions are recut is not a release's question.

#### The library's names: does a name move to the one a reader expected?

Filed whole, decided with the user on 2026-11-29: item 177, *the library's names*, each name after its word is searched in the log.

- **N Names (`Io.show`, `Io.debug`)** `3` — `show` does no I/O; the reader expected `show(x)` in the prelude beside `compare`, as the requirement is `needs a.show`. Fix: none. Owner: report+stdlib. Decide: the name, with item 177's *the library's names*.
- **N Names (`monitorService`)** `3` — it watches any process restarted in place, §6.5's own example a local `spawn`; "service" has four senses in the guide (line 3329 disclaims one). Fix: `monitorRestarts` expected. Owner: report+stdlib. Decide: the name.
- **N Names (`Process.fromAddress`, `Process.fromReply`)** `3` — by the guide's §2.9 rule ("its argument's module's `toX`") the reader expected `Address.toProcess`. Fix: none. Owner: report+stdlib. Decide: the name against E.0's rule.
- **N Names (`Address.call`, `adapted`)** `3` — `Address.call` stands beside bare `send`, `self` and `adapted`; expected `call` or `Address.send`, and `Address.adapt`. Fix: none. Owner: report+stdlib. Decide: the names.
- **N Names (`Process.run`)** `3` — it runs in a new process and waits, while `Os.run` runs a host program; expected `Process.await`. Fix: none. Owner: report+stdlib. Decide: the name.
- **N Names (`Test.faults`, `Test.until`)** `3` — `faults` reads as a noun, as `:faults` and `subscribeFaults` use it; expected `Test.expectFault` and `Test.eventually`. Fix: none. Owner: report+stdlib. Decide: the names.
- **N Names (`Either`)** `3` — expected `Result`, `Ok`, `Error`; `Left` is a word the reader wanted for a message. Fix: none. Owner: report+stdlib. Decide: the names.
- **N Names (`Map.update`)** `3` — it always stores; from `update` the reader expected "change where present", and `Map.upsert` for this. Fix: none. Owner: report+stdlib. Decide: the name.
- **N Names (`Supervisor.group`, `Supervisor.child`)** `3` — each answers a function to spawn; expected `Supervisor.start` answering an address. Fix: none. Owner: report+stdlib. Decide: the names.
- **N Names (`Down`)** `3` — expected `Ended`. Fix: none. Owner: report. Decide: the name.
- **N 19** `3` — the guide names `adapted`'s function `convert` (line 1434) and sets "a wrap" apart from it (line 1513), where `:doc adapted` prints `wrap : (a) -> b`; the report writes `f` (§6.5). Fix: one name. Owner: guide+stdlib. Decide: whether the library's parameter or the guide's word moves.

#### The README's lines: which of its sentences change, move or go?

- **N 4** `3` user — `README.md:51`: the first transcript prints `Some(5)` and the paragraph then says the `Get` may reach `foo` first and answer `Some(0)`; it put the reader off most. Fix: send and call in one input, or a call for the `Inc`, so the first result is one the language promises. Owner: readme. Decide: whether the README's session changes.
  - Decided with the user on 2026-11-29, and made (the log's *Five Sentences of the README*): the sentence on the `Get` reaching `foo` first is cut. The session stays, being the homepage's too, and the tour's chapter 2 and the guide's §1.4 keep the caveat, as 2026-11-21 had it.
- **N 7, M 12** `3` user — `README.md:67`: "The counter is not one that restarts at a fault ..." before anything has named a restart; both readers were lost. Fix: drop the sentence here, which `why.md:49` and tour chapters 6 and 8 carry. Owner: readme. Decide: the cut.
  - Decided with the user on 2026-11-29, and made (the log's *Five Sentences of the README*): the sentence is cut.
- **N 5** `3` user — `README.md:123`: "Two nodes on one machine take four more commands" counts four forms; the reader needed six lines, taken from guide §8.1, and the README does not say the counter is saved as `counter.ern`. Fix: print the six lines. Owner: readme. Decide: whether the README prints them.
  - Decided with the user on 2026-11-29, and made (the log's *Five Sentences of the README*): "four more forms of `ern`". The six lines are the tour's chapter 2.
- **L 5** `3` user — `README.md:16`: "The price is that every version is kept for the node's life", with no size and no pointer; the answer is the deployment guide's §4.2. Fix: end the bullet with "(the deployment guide's §4.2 says what that costs and when a node is restarted)". Owner: readme. Decide: the clause.
  - Decided with the user on 2026-11-29, and made (the log's *Five Sentences of the README*): the clause, with its link.
- **L 9** `3` user — the README's install path is the clone, which names itself `0.12.0-dev` and, by the deployment guide's §2.2, connects only to the same build, so two machines cloned a day apart refuse each other; `README.md:99-106` says nothing. Fix: a sentence under *Installing*: a clone is a development build, and nodes on several machines take a release archive. Owner: readme. Decide: the sentence.
  - Decided with the user on 2026-11-29, and made (the log's *Five Sentences of the README*): the sentence, after the paragraph on a release.
- **N 18 (the claims)** `3` — `guide/why.md:3` says seven claims and `README.md:69-76` lists six under "What Ernest adds"; the seventh is *Little else* (why.md:15). Fix: add *Little else* to the README's list, or leave it, being no addition. Owner: readme. Decide: whether the README lists the seventh.
  - Dropped, decided with the user on 2026-11-29: *Little else* is no addition, and the list's heading is "What Ernest adds".
- **N Kept (README and why.md), M Things kept, N 6 (the move)** `3` — `README.md:55-65` and `why.md:141-165` hold the same Gleam sentence, word for word, and the same `other.ern` block. Fix: move the Gleam paragraph wholly to why.md, or keep both. Owner: readme+guide-other. Decide: which page owns it.
  - Filed, decided with the user on 2026-11-29: item 177, which page owns a fact.
- **M 8** `3` — `guide/why.md:308` opens "No program declares a type class, an interface or a trait", and only at line 399 grants a requirement is a type class's constraint; `README.md:76` bills it as an addition; the abstract type and operations record are Gleam's opaque type and record of functions, which faq.md:17 says and why.md does not. Fix: move line 399's first sentence to the section's top and name what Gleam has. Owner: guide-other+readme. Decide: the recut, and whether the README lists the claim.
  - Filed, decided with the user on 2026-11-29: item 177, the guides' recuts.

#### Where an `=` gets the assignment help, and what the sentence on it says

- **P 4, K 5, C1 6, C1 4** `3` false — `toolchain.md:586` (§11.5), `ern_parser.erl:2005-2009`: "An `=` where the parser expects a delimiter" gets a help, but `P(x + 1 = 2)`, `match x { y = 1 -> y }`, `Some(f(x) = 1)` and a field's `Point(x = a = 1)` get none, and `#(x = 1, y = 2)` gets the false `a tuple has two components or more`. Fix: name the sentence's places, or give the cases the help; the tuple's error only at a `)` after one element. Owner: report+front. Decide: narrow the sentence, widen the help, or both.
  - Decided with the user on 2026-11-29: an `=` after an expression gets the assignment help, but after a function call's argument, which has its own, and after a constructor's argument and where a clause's `->` is expected, which have none. §11.5 says so (the log's *An Equals Sign After an Expression*). `#(x = 1, y = 2)` gets it, and the tuple's own message stands only at a `)` after one component. It is built for 0.12.0.
- **U 9** `3` user — `toolchain.md:586` (§11.5), against `guide/language.md:363`: `p.age = 2;` gets the no-assignment help, which does not name the `..` update the guide's §2.4 teaches, `P(..p, age = 2)`. Fix: after a selection, the help names the `..` update. Owner: report+front. Decide: whether the `=` help after a field names the update.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help. A help that names the `..` update needs a text of its own, and the parser does not know the constructor.
- **C1 2** `3` — `ern_parser.erl:375-389`, `declaration_help(_) -> undefined`: `fn isZero(x : Int) : Bool = x = 0` and `let flag : Bool = 1 = 1` get no help; a declaration's start is no delimiter, so §11.5 is silent. Fix: `declaration_help({'=', _}) -> assignment_help()`, and a sentence in §11.5. Owner: report+front. Decide: does an `=` where a declaration is expected get the assignment help?
  - Answered by *P 4*'s verdict: an `=` where a declaration is expected follows an expression, and gets the assignment help.
- **C1 3** `3` — `ern_parser.erl:1010-1017`: `if ready then count = count + 1 else count` says "`if` needs an `else`", which is false. The build treats `then` as a delimiter and not `else`, and §2.6 lists neither as one. Fix: send `{'=', _}` there to ``delimiter_instead("`else`", Next, assignment_help())``. Owner: front+report. Decide: does §11.5:586's "delimiter" cover `then` and `else`, and does the sentence say so?
  - Answered by *P 4*'s verdict: `if c then x = 1 else y` gets the assignment help, on a first line that names what was expected.
- **C1 7** `3` — `ern_parser.erl:1040`: `after 1000 = 0` is told "there is no assignment", where the `=` stands for `->`, and `match x { Some(y) = y }` gets no help; the code follows §11.5:586. Fix: use `expect` there, as after a pattern. Owner: report+front. Decide: does an `=` in a clause's `->` place get the assignment help or none?
  - Answered by *P 4*'s verdict: an `=` where a clause's `->` is expected has no help, after an `after`'s time as after a pattern.

#### The tour's chapter 8: what its program and its page say

- **L 1** `3` user — `tour/8/counter.ern:13`: after `move`, `start` still spawns `count`, the unfixed loop, so a counter started after the fix runs the bug (`inc apples -1` faults it), and the page (lines 546, 634) does not say so; an Erlang reader checks this first. Fix: `start` spawns `countGuarded`, with a sentence in chapter 8. Owner: tour. Decide: the program's change, which may move the chapter's printed names and hashes.
  - Decided with the user on 2026-11-29, and made: `start` spawns `countGuarded` in `tour/8/counter.ern`, the page's block shows it, and the paragraph on why `count` stays says so (the log's *The Tour's Last Chapter Starts the Fixed Loop*). No session's printed line moved, and `make test-tour` passes.
- **M 4** `3` user — `tour/README.md:634` calls chapter 8 "*Code travels* at its peak", where line 616 says the fix went to `foo` as text and nothing compiled crossed. Fix: say the chapter shows a process moved to new code with its state kept, and leave the claim's name to chapters 2, 6 and 7. Owner: tour. Decide: the sentence.
  - Decided with the user on 2026-11-29, and made: the sentence no longer names the claim *Code travels*, the chapter's fix having crossed as text.
- **M 15** `3` user — attaching before `ern reload --config-dir foo`, tour:597's easily skipped fourth command, answers `the peer foo is unreachable`, status 1, while `foo` writes `a node with the key ... was refused: no peer has its key`. Fix: the refusal said on the dialing side, or a sentence in chapter 8. Owner: nodes+tour. Decide: which.
  - Decided with the user on 2026-11-29: a sentence in chapter 8, made. The refusal's text on the dialing side is filed for item 177, an error's help.
- **L 7** `3` user — `tour/README.md:638`: "`ern stop` ends a node in order", and `foo`'s terminal says `Terminated`, status 143, which reads as a kill; the deployment guide's §1.4 explains, and the tour does not point there. Fix: "`foo`'s own terminal says `Terminated`, ... (the deployment guide's §1.4)". Owner: tour. Decide: the clause.
  - Decided with the user on 2026-11-29, and made: the sentence on `Terminated`, with the deployment guide's §1.4.
- **L Kept for a reason (tour)** `3` — `watch` and `WatchMsg` in `tour/5` to `tour/8` are used by chapter 4 alone, and `schedulers`, `primes` and their helpers stay in `tour/8/counter.ern` after chapter 7. Fix: none proposed; candidates for a cut. Owner: tour. Decide: whether the later chapters keep them.
  - Dropped, decided with the user on 2026-11-29: each chapter's directory is the program whole, so a reader starts at any chapter.

#### How a fault reaches its target, and which section lists where it waits

- **K 4 (the report)** `3` — `language.md:898` (§6.9), with `:974` (§7.4) and `:825` (§6.5): a wrap's fault, or §7.4's, given to a resource's process is in no sentence; `n1/kept3.ern` shows the listener ends at once, not at `f`'s sleep. Fix: §6.9's sentence gains "a recipient with no wait of Ernest's takes it as §6.5 says". Owner: report. Decide: the sentence, where the report is silent on this case.
  - Made by the session, 2026-11-29: §6.9 and §7.4 say that a recipient with no wait of Ernest's takes the fault as §6.5 says a target does (the log's *A Fault's Way in the Report and the Argument*).
- **P Copies (what reaches a wait), K 19, K Kept (`library.md:615`, `language.md:998`, `:837`)** `3` — E.15's `sleep`, §8.4's first paragraph, §7.4 and §6.5 each enumerate the faults that wait in a mailbox, and differ: E.15 lacks §7.4's and the kept process's; §8.4's "with two exceptions" and §6.5's "with one exception (below)" are counts outgrown. Fix: one owner and three citations. Owner: report. Decide: the recut, and which section owns the list.
  - Filed, decided with the user on 2026-11-29: item 177, the report's recuts.
- **K 15, K Kept (`language.md:958`)** `3` — Appendix F's **fault** ("the end of a process ... or its restart") and §7.3's first sentence ("the process the message is for"): §6.5 has a fault the kept process meets and goes on, and a foreign target that takes a fault as a message; §7.3's sentence copies §6.5's cases and grew a third "or". Fix: the gloss "of the process it is for", §7.3 citing §6.5. Owner: report. Decide: the gloss and §7.3's sentence.
  - Made by the session, 2026-11-29: Appendix F's gloss names the process the fault is for, and §7.3's first sentence cites §6.5 and §6.9 where it copied their cases.
- **P 8, P Copies (how a resource ends)** `3` — `language.md:837`, `:958`, `:1018`; `library.md:715` to `733`, `925`, `929`: a resource's process as a fault's target is a third way to end a socket beside `close` and `kill`, in about twelve sentences, with E.18's four lists and E.23's two of how a resource ends each grown "a fault" by hand (principle 2). Fix: E.18 says "however it ends" once and drops its lists. Owner: report. Decide: whether the lists collapse to E.23's "however it ended" form.
  - Filed, decided with the user on 2026-11-29: item 177, the report's recuts.
- **P 16** `3` — `library.md:929` (E.23) against `:733` (E.18): E.23 has `readForever` fault "as `Address.callForever` does on an ended process", where a fault that ends the program while the call waits gives the fault's cause (`d7/prog.ern`: `boom 7`), as E.18 states for a socket. Fix: drop "on an ended process". Owner: report. Decide: whether E.23 states the waiting case as E.18 does.
  - Made by the session, 2026-11-29: E.23 drops "on an ended process", so the waiting call's fault carries the cause as E.18's does.

#### The unknown-name refusal: its texts, the nearest name's measure and bar, and Prelude's names

- **C5 3, C7 4** `3` false — `ern_typecheck.erl:7573` (also 1004, 7829), §11.5 (`toolchain.md:564-566`): `Prelude.lenght` at the prompt and `Prelude.zz` in `ern build` print "the prelude declares no …" and no help, where §11.5 has `unknown name …` with the nearest name or `:browse Prelude`. Fix: `Prelude` names go through `unknown/4`, or the report states the text and its help. Owner: report+checker. Decide: which moves, the code or the report?
  - Decided with the user on 2026-11-29: the code moves. A name under `Prelude` that names nothing is `unknown name Prelude.zz`, with §11.5's helps, the nearest name and `:browse Prelude` (the log's *The Unknown Name's Refusal, Whole*). It is built for 0.12.0.
- **C5 1** `3` false — `ern_shell.erl:2391-2407`, `load_help/2`, and §11.2: for `Greet.Extra.helo`, with `Greet.Extra` loaded and `Greet` not, the shell offers `:load Greet`, which puts nothing in scope, and hides the nearest name and `:browse`; §11.2's "or else the longest module whose name begins it" supports the code. Fix: the walk stops at the first loaded module, and §11.2 reads "…, where no longer one is loaded". Owner: report+shell-erl. Decide: §11.2's sentence as the reader proposes it?
  - Decided with the user on 2026-11-29: §11.2 offers the `:load` of the longest module that the name names or whose name begins it, where the session has not loaded that module, so a loaded one ends the search. It is built for 0.12.0.
- **P 6 (the bar), K 18, U 5, M 1, M 24** `3` user — `toolchain.md:566` (§11.5): "above 0.85" misses `List.fold` for `List.foldLeft` (0.833), `Io.Eror` (0.85 exactly) and `String.to_int` for `toInt` (0.82), and gives `List.sort` for `List.sort_by`; a case slip gets nothing, a tie is "the nearest", and the guide's verb rule leads to the slip (`guide/language.md:596`). Fix: fold case and drop `_` before comparing, a prefix near, or "at or above". Owner: report+checker. Decide: the measure and the bar, now or in item 176.
  - Decided with the user on 2026-11-29: the two names are compared in lower case with each `_` left out, and the bar is 0.85 or above. Over 171 guessed names 53 get a near name where 43 did and none is lost; `String.from_int` gets `fromList`, the one new wrong answer. `List.fold` stays without, at 0.833: a lower bar brings five wrong answers. It is built for 0.12.0.
- **P 6 (its kind), K 7, C5 12** `3` — `toolchain.md:564`, `:566` (§11.5): the report states `unknown name` and `unknown type`; the checker also writes `unknown constructor Geo.Circl`, which the nearest-name help covers and the build test checks, and "the nearest name of its kind" rests on kinds never named. Fix: "and a constructor `unknown constructor`", the kinds named. Owner: report. Decide: whether §11.5 states the third text and its kinds.
  - Decided with the user on 2026-11-29: §11.5 states `unknown constructor` and names the kinds, a function or a binding, a type, a constructor. With it, a line of the tests' builder: §11.5 says that the `:browse` help is an input's, and that a refusal in a file `:load` compiles has none, as the code has it.

#### Helps for the habits of other languages, and whom the parser's helps serve

- **N 9, M 13, L 3 (the helps), L Where the language (braces, `Io.println`)** `3` user — about 30 first slips, Gleam's and Erlang's habits among them (`made : 0`, `(1, "a")`, `reply(n)`, `return`, `Ok`, `case`, `!`, `{a, b}`, `quit`, a two-statement clause without braces, `Io.println` of an `Int`), get no help, or "a call is written `f(x)`", given misleadingly for `case`, `not`, `andalso`, `div`, `rem`, `catch`, `try`. Fix: a help for each, as the three tables list. Owner: front+checker+report. Decide: which are built before the tag, and which wait for item 177's *an error's help*.
  - Decided with the user on 2026-11-29: item 177, an error's help, each help decided there with the readers' three tables as its evidence. The guide's §10 gains Erlang's spellings now, a table of seventeen rows, made (the log's *Erlang's Spellings in the Guide, and Import at the Prompt*).
- **M 2** `3` user — at the prompt, `import counter` and `import gleam/io` get "a call is written `f(x)`"; only `import Counter` gets the `import` help, which a file gives at a declaration's place. §11.5 (`toolchain.md:587`) gives it "where the parser expects a declaration, or before a type name", and the prompt's input start reads either way. Fix: the help after the name `import` at the prompt, whatever follows. Owner: front+report. Decide: whether a prompt input's start is a declaration's place for this help.
  - Decided with the user on 2026-11-29: the name `import` at the start of an input at the prompt gets the help, whatever follows it, and §11.5 says so. It is built for 0.12.0.
- **P 10** `3` — `toolchain.md:587` (§11.5): the `import` help serves a reader of other languages, where principle 1's reader knows SML, OCaml and Erlang; `open List` and `-import(lists, [map/2]).` get nothing, and the parser knows one word outside Appendix A. Fix: give `open` the same help, or say the list's helps are for readers of other languages. Owner: report+front. Decide: whom §11.5's parser helps serve.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help, with `open`.
- **C1 6 (default parameter)** `3` — `fn f(x = 1)` and `fn f(x : Int = 1)` print "expected `,` or `)` instead of `=`"; a default parameter, which Python and Kotlin users write, is a place the report is silent on. Fix: a help and its sentence in §11.5. Owner: report+front. Decide: does a default parameter get a help of its own, and what text?
  - Filed, decided with the user on 2026-11-29: item 177, an error's help.

#### The guide's recuts: what moves, and what is cut

Filed whole, decided with the user on 2026-11-29: item 177, the guides' recuts.

- **N 10** `3` user — guide §1.3 (lines 157 to 220) uses `match`, blocks, lambdas, `<>`, `Optional`, `Either`, field reads, `..` update and tuples, which §2 and §3 teach; the first place the reader was lost. Fix: keep `Os.arguments`, `Io.readLine`, `Os.exit` there and move `Os.run` and `Os.Command(..)` after §2. Owner: guide. Decide: the recut.
- **N 12** `3` — the guide points into the report 228 times on 186 lines, some sentences only a pointer (line 586, 1413), though line 11 says the report need not be read. Fix: drop the pointers a first reading does not need, or gather them at each section's end. Owner: guide. Decide: the recut.
- **N 15 (lines 860, 1737)** `3` — line 860's exception for `fn stop() = kill(Process.fromAddress(self()))` uses `kill` and `Process.fromAddress` before §5; line 1737 describes the report. Fix: move line 860's to §5.3; delete line 1737's sentence. Owner: guide. Decide: the move and the cut.
- **N Kept (guide sections)** `3` — guide §1.4 (50 words), §9.4 (39), §9.5 (67) and §11 (37) each only point elsewhere; the reader could not show their history. Fix: none proposed; the candidates are a cut. Owner: guide. Decide: whether the four sections stay.

#### The `Process.run` help: where it is given, and what stands in its place

- **P 3, K 17, C2 1** `3` false — `toolchain.md:582` (§11.5), `ern_typecheck.erl:6095-6108`: the help names a fix that deadlocks (`faulted: deadlock`) for a callee that receives what others send to the caller, and for `fn me() … = self()` gives an ended process's address; at a top-level `let`, where it is the one fix, no help comes. Fix: give it at a top-level `let`; in a body, name it only for a callee that makes its own senders, or drop it. Owner: report+checker. Decide: whether the help stays, narrowed, or goes.
  - Decided with the user on 2026-11-29: the help leaves a function's body, where giving the caller its mailbox type is always a fix, and stands at a top-level `let`, where it is the one fix. §11.5 says so (the log's *The Process.run Help Stands at a Top-Level Let*). It is built for 0.12.0.
- **U 6** `3` user — `toolchain.md:582` (§11.5), met at `tour/README.md:65-69` and `guide/why.md:157-165`: a caller with another mailbox, `fn other() : Unit receiving String = Counter.count(0)`, gets no `Process.run` help, where a caller that receives nothing does, though `why.md:171` names the same remedy. Fix: the mismatch names `Process.run` too. Owner: report+checker. Decide: whether a mailbox mismatch at a call gets the `Process.run` help.
  - Dropped, decided with the user on 2026-11-29: the help was taken back from the refusal of two mailbox types on 2026-11-28, since the refusal means a loop to start as well as a wait to run (the log's *Six Helps for a First Reader*), and that stands.
- **C2 7** `3` — `use_effect` 5998-6003, `spawn_help`: `spawn(loop(0))` in a function's body gets "write `spawn(fn() = loop(0))`" in place of the `Process.run` help; no report sentence states the spawn help. Fix: §11.5 gains its sentence, stating that it stands in the `Process.run` help's place. Owner: report+checker. Decide: the sentence, and its text.
  - Made on 2026-11-29: §11.5 states the help that writes the lambda, for any effect error of a call written as a `spawn`'s whole argument. It no longer stands in another help's place.

#### What `docs/soundness.md` argues, after §6.5, §7.3 and §8.4 changed

- **K 2, K 3, K 4 (the argument), Z1** `3` — `docs/soundness.md:42` to `:318`: unchanged since v0.11.0 while §6.5, §7.3 and §8.4 changed; the fault-at-a-wait paragraph names two sources of five, `(fault)` lacks §7.3's other outcomes, `(send)` its faulting case, three steps put every fault in a mailbox against §6.5's and §8.4's receivers with no wait, and a wrap delivering to a resource's process has no case. Fix: rewrite the paragraph over the five sources and those receivers. Owner: docs. Decide: the paragraph's shape, with K 4's report sentence.
  - Made by the session, 2026-11-29: the steps `(send)` and `(fault)`, section 2's sentence on a failed check, section 4's on a resource's process, and section 5's paragraph on a fault met at a wait, over the four sources and the receivers with no wait (the log's *A Fault's Way in the Report and the Argument*). A cold reader reads them with the round.
- **K 20, K Kept (soundness.md:372)** `3` — `docs/soundness.md:26` against `:372`: section 1 says the shell's sessions are not argued, section 8's *Sessions* bullet says section 7 answers them by the hash. Fix: keep one, section 7's *Across a reload* owning it. Owner: docs. Decide: whether sessions are argued, and which sentence goes.
  - Made by the session, 2026-11-29: section 1's line excepts what section 7 says of a reload, and section 8's bullet stays.
- **K Kept (soundness.md:247)** `3` — `docs/soundness.md:247`: "What a discipline would have added, that a reply bound is answered on every path ..." argues against a rule the report no longer has. Fix: cut the sentence. Owner: docs. Decide: whether the cut stands.
  - Made by the session, 2026-11-29: the sentence on a discipline the report no longer has is cut.

#### The tour's other chapters: which sentences and blocks it gains

- **L 4, M 7** `3` user — tour chapter 1 (lines 65 to 76) does not say that an input that waits, `Counter.count(0)` at the prompt, says nothing and holds later lines, nor that `C-c` ends it (`Killed, waiting in Counter.count:4`); only `:keys` says so. Fix: one sentence in chapter 1. Owner: tour. Decide: the sentence.
  - Made, decided with the user on 2026-11-29: one sentence in chapter 1 (the log's *The Last Batch of the Decide Lines*).
- **M 16** `3` user — a shell started again without `--config-dir a` answers `Left(Io.NotListed)` to `Peer.spawn("foo", ...)`, and the reader finds `foo` listed in `a/ernest.conf`. Fix: a clause at tour line 144: a shell started without `--config-dir` lists no peer. Owner: tour. Decide: the clause.
  - Made, decided with the user on 2026-11-29: the clause in chapter 2.
- **M 10** `3` — the foreign return's check is quoted in prose at `guide/why.md:182` and tour:523, never shown; it runs as said (`erlang:system_info/1` answering `24` at `String`). Fix: those two inputs as a console block in tour chapter 7. Owner: tour. Decide: the block.
  - Filed, decided with the user on 2026-11-29: item 177, what the guides show.

#### The `->` refusal: one message, or a lookahead that names `needs`, `{` and the end

- **P 9, K 6, C1 1** `3` — `toolchain.md:588` (§11.5), `ern_parser.erl:687`: the `->` refusal picks its message by a type of any length and the token after it, a lookahead the prose does not name (principle 4); it reads only `=` or `receiving`, so `-> Bool needs a.compare = …` gets the body's help, a regression from v0.11.0. Fix: one message naming `: T` and `=`, or "`=`, `receiving` or `needs`". Owner: report+front. Decide: one message, or the lookahead with `needs`.
  - Decided with the user on 2026-11-29: one message for every `->` after a function's parameters, with no reading ahead, ``a function's result type follows `:` and its body `=`, not `->` ``, and the help ``write `fn(x) : Int = x + 1` `` (the log's *One Refusal for an Arrow After the Parameters*). It is built for 0.12.0.
- **C1 5** `3` — `ern_parser.erl:685-691`, §11.5 (`toolchain.md:588`): `fn answer() -> Int { 42 }` and a trailing `fn inc(x : Int) -> Int` are refused as a body, and following the help leads to a second refusal; a regression from v0.11.0. Fix: a type followed by `{` or the input's end is read as an annotation. Owner: report+front. Decide: does §11.5:588 widen its lookahead to `{` and the end of input?
  - Answered by *P 9*'s verdict: the one message is true of `-> Int {` and of a `->` the input ends after.
- **C1 9** `3` — `foreign_declaration`: `foreign fn g() -> "m:g/0"` is told "a function's body follows `=`" with a lambda for its example, as §11.5:588 has it; a foreign function always declares a result type. Fix: refuse every `->` there as an annotation. Owner: report+front. Decide: does §11.5:588 give a foreign declaration's `->` the annotation refusal always?
  - Answered by *P 9*'s verdict: a foreign declaration's `->` gets the one message, whose example is no lambda's alone.

#### §4.8's help for an operand whose type nothing fixes

- **K 10** `3` — `language.md:541` (§4.8): a local bound by a pattern, `match fault("q") { #(a, b) -> a + b }`, gets ``help: annotate the local, `let a : ... = ...` ``, a `let` that does not exist; a pattern takes no annotation. Fix: a local bound by a pattern gets the plain request to annotate the value matched. Owner: report+checker. Decide: the help for a pattern's variable.
  - Decided with the user on 2026-11-29: §4.8 gives the `let` form to a local that a `let` binds, and a local a pattern binds gets the plain request, `annotate the value where it is bound`. It is built for 0.12.0.
- **C2 4, C2 Kept (`deferred_guard_order`)** `3` — `ern_typecheck.erl:3361-3368`, `solve_one(#deferred_guard_order)`, and `receive_guard`'s new right operand (5722): a guard's `<` at a signature variable under `needs a.compare` is told "the operand type of `<` is not determined" with a help to annotate an annotated parameter or to add a `receiving` already declared; §6.3 makes it a type error. Fix: `solve_one` refuses it through `guard_order/3`, and the guard deferral's `local` goes. Owner: checker. Decide: the error's text for a guard ordering a type variable.
  - Made, 2026-11-29: §6.3 makes a guard's ordering of another type a type error, and the checker has its refusal, `` a `receive` guard orders only Int, Float, String, Char, and Bool, not a ``. A guard that orders a signature's variable gets it, and the guard deferral's `local` goes. It is built for 0.12.0.
- **P Copies (§4.8's help wording)** `3` — `language.md:541` (§4.8): a diagnostic's help texts stand in a language section, where every other help of the diff is §11.5's. Fix: move the texts to §11.5, §4.8 keeping the rule. Owner: report. Decide: whether the recut is made.
  - Filed, 2026-11-29: item 177, the report's recuts.

#### The process kept for an adapted address across nodes: what ends with it, and what a `monitor` in its function does

- **P 7** `3` — `language.md:825`, `:827` (§6.5): a `monitor` in an adapted address's function, across nodes, can only fault someone when a process dies, whom depending on where sender, maker and target stand; two paragraphs exist for it (principle 3). Fix: such a `monitor` faults as `restarting` does there (§6.9), and the two sentences go. Owner: report+runtime. Decide: whether `monitor` in a function the runtime applies is refused with a fault.
  - Dropped: set aside with the user on 2026-11-28 (the log's *A Wrap's Fault After the Function Is the Target's*, *Two ways set aside*).
- **K 11** `3` — `language.md:827` (§6.5): "The process goes on" does not say that `f`'s application ends at the wait, which `n1/kept.ern` shows and only the last clause implies. Fix: "the application ends there, and the process goes on to the next message". Owner: report. Decide: whether §6.5 states the end of the application.
  - Made by the session, 2026-11-29: §6.5 says that the application of `f` ends at the wait and the process goes on to its next message.
- **K 13 (what ends with the kept process)** `3` — `language.md:825` (§6.5): what ends with the process kept for the address names a resource and a monitor `f` makes, and not an alarm's wrap or a subscription `f` makes. Fix: name each, or say what `f` asks of the runtime ends with it. Owner: report. Decide: what an alarm and a subscription made in `f` across nodes do, where the report is silent.
  - Filed, 2026-11-29: known, the line on the process kept for an adapted address widened by an alarm and a subscription the function makes.

#### Where an `after` gets its help

- **P 5, K 8, U 1** `3` false — `toolchain.md:587` (§11.5) against `language.md:813` (§6.3): every refused `after` is said to get the clause's place, but a lone `after` gets §6.3's `Clock.sleep` help, one before a pattern clause gets `move it after the pattern clauses`, stated nowhere, and a second `after` is told the same where it stands last. Fix: "Any other `after` ...", that help stated, a second `after` told a `receive` has one. Owner: report+front. Decide: the sentence and the two unstated helps.
  - Decided with the user on 2026-11-29: §11.5 gives the clause's place to an `after` refused where an expression has ended, states `move it after the pattern clauses` for an `after` clause that a pattern clause follows, and gives a second `after` clause no help, its message staying §6.3's (the log's *An After's Help Where a Clause Was Meant*). §6.3's lone `after` is its own. It is built for 0.12.0.
- **C1 8** `3` — `ern_parser.erl:37-48`, §11.5:587: `let after = 1`, `fn after() : Int = 1` and `timer.after` get the help naming a `receive`'s `after` clause, where the user meant a name; deliberate, tested, and the catalog's example. Feedback 292 asks whether `after` may name a field. Fix: no `after` help where a name, a field or a pattern is expected. Owner: report+front. Decide: does §11.5:587 narrow the `after` help to where a clause could stand?
  - Decided with the user on 2026-11-29: an `after` refused where a name or a pattern is expected has no help, its first line saying that the word is reserved. It is built for 0.12.0.

#### The discard help for a lambda: where its result is a variable, and where it writes a result type

- **K 16, C2 3** `3` false — `toolchain.md:576` (§11.5), `ern_typecheck.erl:5518`: `List.forEach([1, 2], fn(x) = x)` and `fn(x) = { Io.println(Io.show(x)); x }` get no discard help, though the types differ at the result alone; the `tvar` test skips a result that is the parameter's variable. Fix: drop the `tvar` test, the unify after it deciding (all 315 tests pass), or the sentence names the case. Owner: report+checker. Decide: what the help says for a lambda whose result is its parameter's variable.
  - Made, 2026-11-29: the code follows §11.5, whose condition is that the types differ at the result alone. A lambda whose result is its parameter's variable gets the help. It is built for 0.12.0.
- **C2 6** `3` — `discarded_rule/4`, §11.5: `fn(x) : Int = x + 1` gets the discard help, and following it is refused ("expected Int, found Unit"); the report is silent. Fix: §11.5 gives the help only to a lambda that writes no result type, and the code follows. Owner: report+checker. Decide: is the discard help withheld from a lambda with a written result type?
  - Decided with the user on 2026-11-29: §11.5 gives the discard help to a lambda that writes no result type, and none to one that does (the log's *Two Helps of the Checker Narrowed*). It is built for 0.12.0.

#### The end of a run (§8.6): a late `Os.exit`, and a node's work after the wait

- **C7 1** `3` false — §11.8 (`toolchain.md:682`), §8.6 (`language.md:1054`), `ern_rt:exit_read/2`: after main's return begins the end, a later `Os.exit(7)` then a termination ends with 7, where both sentences give the return's 0; `termination_after_a_late_exit` asserts 7 citing §11.8. Fix: §8.6 gains "An `Os.exit` once the end has begun gives its status in place of what began the end, and a termination after it keeps it", and §11.8 follows. Owner: report+runtime. Decide: the reader's sentence for §8.6?
  - Made, 2026-11-29: the behavior was decided with the user on 2026-11-28 (the log's *An Os.exit After the Wait Gives Its Status*), and its entry left §8.6 as it was. §8.6 and §11.8 now give a termination the status of an `Os.exit` since the end began (the log's *The End's Status in Its Sentences*).
- **C7 2** `3` — §8.6, §8.7 *Its start and its end*: after the wait, a node still starts a process kept for an adapted address and runs its function for a peer's message, which may give the node its status; no sentence says so, and `exit_after_the_wait` relies on it. The known issue "On a node, a `Tcp.connect` in an adapted address's function" is a neighbor. Fix: one sentence in §8.6. Owner: report. Decide: the sentence, and whether the known issue's line joins it.
  - Filed, 2026-11-29: known, the line on a `Tcp.connect` in an adapted address's function widened. A peer's message applied during the end's flush is a corner built on purpose.

#### How `Tcp` reads a host text beside `Tcp.ipAddress`

- **P 1, S 1, S 2** `3` — E.18 (`library.md:711`), `ern_tcp.erl:337`, `named/1`: `Tcp.connect`, `listen` and the TLS forms read a host text by the host's lax `inet:parse_address` (`0177.0.0.1`, `127.1`, `127.0.0.010` reaching `127.0.0.8`), where `Tcp.ipAddress` answers `None`: one text read two ways, a parser-differential SSRF for a program that admits a host by `ipAddress`. Fix: `Left(Invalid)` where `ipAddress` refuses, E.18 saying so; or E.18 states the host's reading. Owner: report+stdlib+runtime. Decide: refuse such a host, or state the host's reading.
  - Decided with the user on 2026-11-29: the four functions answer `Left(Invalid)` for a text that `ipAddress` does not read and the host's reader takes for an address, and look up no such text. E.18 says so (the log's *A Host Text Has One Reading*). It is built for 0.12.0.
  - Built on 2026-11-29 (the log's *A Host Text Has One Reading, Built*), with *E 1*, *E 6* and *E 5*'s example. Found by the builder: an IPv6 address with a zone that the host's reader refuses, `::1%1`, is looked up, and the system's resolver reads it as `::1`. Decided with the user on 2026-11-29, and made by the session: a text that `ipAddress` does not read and that holds `:` or `%` answers `Left(Invalid)` too (the log's *No Name Holds a Colon*).
- **E 1** `3` — `tcp.ern:604-605`, E.18 (`library.md:711`), `ern_tcp.erl:1334`: the leading-zero refusal is the host's, but no host documentation states it, only a source comment of `inet_parse`, so E.0 rule 1 and *Shims* make the shim not exact, though its comment says "exactly"; only one test holds it. It sharpens MVP 4.18 item 1's verdict. Fix: refuse a leading zero in `ipAddress`'s own check, or stop calling the shim exact and say the test holds the host. Owner: report+stdlib+runtime. Decide: which?
  - Decided with the user on 2026-11-29: `ipAddress` refuses a decimal number with a leading zero by its own check, so the rule rests on nothing the host leaves unstated. It is built for 0.12.0, with *E 6* and *E 5*'s example.

#### What `why.md` shows of its claims

- **L 6** `3` — `guide/why.md:304` says `make bench` measures a counted spawn and a monitor against the host's, with no figure; the reader's shared machine showed no visible multiple. Fix: state the measured ratio with its machine and date, as the deployment guide's §4.1 does. Owner: guide-other. Decide: whether why.md states a figure.
  - Filed, decided with the user on 2026-11-29: item 177, what the guides show.
- **M 9** `3` — `guide/why.md:169` asserts selective receive, and none of the README, why.md, the tour or the questions shows it. Fix: a `receive` in the tour that leaves a message waiting, or a pointer to the guide's §4.4 listing. Owner: guide-other+tour. Decide: which.
  - Dropped, 2026-11-29: *Why Ernest*'s sentence already cites the guide's §4.4, which shows a message left waiting.

#### A module's `on_load`: when it loads, and when its failure is reported

- **P 2, K 9, P 14, P Copies (a further load), C4 clarity 1** `3` — §11 (`toolchain.md:90`), §12.3 (`:893`), §12 (`:807`); `ern_code.erl:114-119`, `ern_rt.erl:3714-3718`: a failed `on_load` is reported at the run's start with no call (status 0), and at each call, which loads again, where the comments say it runs once; `the host cannot load m.beam` drops the host's reason. Fix: §12.3 says when the module loads, and the refused file's reason is written or said not to be; the comments follow. Owner: report+runtime. Decide: when reports come, whether a call loads again, §12.3's two sentences.
  - Made, 2026-11-29: the behavior was decided with the user on 2026-11-28, the unit's load staying on purpose and a failing `on_load` function running at the unit's load and at the call (the log's entry on the tracker's issue 1, *No further load*). §12.3 says so, and that wording a cause loads nothing (the log's *When an on_load Function Runs, in §12.3*). The refused file's reason is a new line of the known issues. *C4 clarity 1*'s comments follow with the runtime's next diff.

#### Alone

- **P 12** `3` — `library.md:1170`, `1172` (Appendix G): `Http` is listed by name while G.11 reads a head over the host's `erlang:decode_packet`, as `Uri` stands on one primitive by rule; G.7 names nothing of the runtime's that `Proxy` stands on; "Any other library is a package" and "A package ... is not listed here" say one thing twice. Fix: say what `Proxy` stands on, drop the second sentence. Owner: report. Decide: those two changes, and `Http`'s ground.
  - Made, decided with the user on 2026-11-29: Appendix G's doubled half sentence is cut. `Proxy`'s and `Http`'s ground stay as *Appendix G States Its Rule* of 2026-11-28 decided them.
- **P 13** `3` — `library.md:727` (E.18): the TLS close's cadence takes three readings and does not say that nothing signals, against §0's **Time**. Not run. Fix: "It looks as it ends, and again after 1 ms, 2 ms, 4 ms and so on, each wait twice the last and at most a second; the host signals nothing here." Owner: report. Decide: the proposed sentence, and its claim that the host signals nothing.
  - Made, decided with the user on 2026-11-29: E.18's sentence says that after each look the socket waits as long as has passed since its end, the rule of *The Closer Looks Sooner*. That nothing signals is a reason, and stays the log's.
- **C5 Seen in passing** `3` false — the shell's prompt and `:load`: a diagnostic is not followed by an empty line, so two errors of a loaded module print back to back, where §11.5 says "Each error is followed by an empty line"; the reader did not check whether it is meant. Fix: the shell writes the empty line, or §11.5 excepts the prompt. Owner: report+shell-erl. Decide: which moves?
  - Decided with the user on 2026-11-29: the shell writes the empty line between two errors of one input, and §11.5 excepts an input's last error at the prompt. It is built for 0.12.0.
- **U 3 (line 3269)** `3` user — `guide/language.md:3269`: `--load-path` is taught for "a library the program uses", beside §9.6's package and line 2065's "the program's own compiled modules". Fix: "such as a build of the program's own modules made elsewhere; a library is a package (§9.6)". Owner: guide. Decide: whether a compiled library on the load path is a way the guide teaches, or a second way it drops.
  - Made, decided with the user on 2026-11-29: the guide's sentence on `--load-path`.
- **N 1, N 17 (the operator member)** `3` false user — a member without `export`, `fn Money.+`, is answered from another module "`+` is not defined on Money.Money", help "hold it in a type of your own", where a private function gets "keeps private" and `export fn`. §4.2 (`language.md:430`), "an operator reaches a member of an exported type from every module", reads false by this program. The guide never shows `export fn T.+`. Fix: §11.5's private-name refusal for a member; a §7.2 sentence. Owner: checker+guide+report. Decide: whether a member needs `export`, and §4.2's sentence and the refusal's text.
  - Decided with the user on 2026-11-29: a member is exported as a function is. §4.2 says so, an operator on a type whose member its module keeps private is refused as `Money.Money.+ is a member Money keeps private` with the help that names `export fn Money.+` (§11.5), and the guide's §7.2 shows the exported form (the log's *A Member Is Exported as a Function Is*). The refusal is built for 0.12.0. Read cold the same day, the sentences name what resolves to a member and a requirement that names one, a derived member exported with its type, and `Bank.Money.+` as the example (the log's *The Member's Sentence Read Cold*).
- **N Mistakes A** `3` — a module's `Left(customer, tally)` hides the prelude's, and at a use the help is ``write `Left(customer = ..., tally = ...)` ``; the label says the cause, and the reader wanted the prelude's. Fix: the help also names `Prelude.Left`. Owner: checker. Decide: whether the help of a hidden prelude constructor names the prelude's.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **L 12** `3` — a fault at the prompt, `Peer.compute("foo", fn() = 1 / 0, 5000)`, prints a host frame `erlang:'div'/2` and `$Session1.input 66:1` twice; the reader could not judge it and proposed nothing. Fix: none proposed. Owner: runtime+shell-ern. Decide: whether a trace shows host frames and a repeated frame, against §12.6.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **M 14** `3` user — a port taken in tour chapter 2: `the node's carrier did not start: its listen address 127.0.0.1:8655 is in use`, "carrier" defined nowhere a first reader reads; `ern config --listen` on an existing directory says `--listen is not given for a directory that exists`, which reads as "none given", and neither names the fix, editing `listen`. Fix: "--listen may not be given for a directory that exists; edit `listen` in foo/ernest.conf". Owner: cli+nodes. Decide: both messages' text, and whether `ern config` may change a listen address.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **N 17 (processes at one site)** `3` — `:processes` printed `Bank.Branch.open:26 receiving 4152 bytes` twice for two accounts, and every account's fault names the same site, as §11.2 (`toolchain.md:300`) has it. Fix: none proposed. Owner: shell-ern. Decide: whether processes spawned at one site can be told apart.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **M 20** `3` — `:browse Counter` lists `type Counter.CounterMsg` without `Inc`, `Get`, `Reset`, while the unknown-name help sends to `:browse`; §11.2 (`toolchain.md:292`) names functions and members, and no constructor. Fix: list an exported type's constructors. Owner: shell-ern+report. Decide: whether `:browse` lists constructors.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **N 17 (one test)** `3` — `ern test --help` has no way to run one case, and the guide says nothing of it. Fix: an option, or a guide sentence that there is none. Owner: cli. Decide: whether `ern test` runs a named case.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.
- **N Mistakes C** `3` — `ern build --build-root X examples/hello.ern` writes `X/examples/hello.erc`, and `ern run X/hello.erc` answers `no such file or directory`, correct and with no hint. Fix: a hint naming the build root's layout. Owner: cli. Decide: whether the refusal names where the build put the file.
  - Filed, decided with the user on 2026-11-29: item 177, an error's help and what a job says.

### `4`, filed

- **P 19** `4` — `ern build m2.ern` builds no module it uses, `compile Geo first` with `geo.ern` beside it. Filed: item 177 (*N 6*, the advice to compile a module first, in MVP 4.5).
- **L 3 (guide §10)** `4` user — guide §10 maps Erlang's meanings and gives no spelling (`!`, `M:f`, `{a, b}`, `case`, `%`, `/=`). Filed: item 177 (its *L3*, whether the guide's §10 grows).
  - Made on 2026-11-29, decided with the user: the guide's §10 has the table, *How it is written*. Item 177's *L3* is answered by it.
- **N 29** `4` — no type alias: `Address(Ledger.Msg)` 8 times, `Either(Ledger.Refusal, ...)` 6. Filed: felt 286.
- **N 27** `4` — an answer that is an `Optional` arrives as `Optional(Optional(a))`, with no flatten and no identity. Filed: felt 287.
- **M 21** `4` — `export let empty = Tally(Map.empty)` is no constant and answers `Left(Io.NotLoaded(...))` from a peer, found at run time, while why.md's `Stack([])` crosses; nothing at the build tells them apart. Filed: felt 295.
- **N 17 (an expected fault)** `4` — `Test.faults` covers a function, not a spawned process, so each expected restart in a test writes two lines among its output. Filed: felt 296.
- **E 13** `4` — `tcp.ern:191-211` and `os.ern:180-200` hold identical `callLimited`, `callUnlimited`, `closed` and `timed`: two standard-library modules cannot share a private helper. Filed: felt 308.
- **N 25** `4` — "run this in a process and send me how it ended" written three times, an eleven-line staircase formatted; the guide writes it three times. Filed: felt 318.
- **K 22** `4` — a value on standard output is `Io.println(Io.show(v))` at every site, about forty times. Filed: felt 321.
- **N 32** `4` — `spawn(fn() = work(self()))` builds and deadlocks; the guide warns in one clause (line 856). Filed: felt 323.
- **N 24** `4` — `Address.call(a, fn(reply) = Ctor(x = ..., =reply), ms)` at 16 of 26 call sites. Filed: felt 326.
- **U 8** `4` user — `guide/language.md:805`, `:807`: descending order taught three ways, a negated key, a reversed sort and a wrapper type. Filed: felt 331.
- **E 11** `4` — `tools/site.ern:283` and 6 other sites in two spellings: no inverse of `String.lines`; `String.join(xs, "\n") <> "\n"` is wrong for an empty list (`shell.ern:1159` guards it by hand). Filed: felt 342.
- **N 2 (the test), N 28** `4` user — outside its module an abstract value is `<abstract>` in `Test.equal`, so a failure reads `expected <abstract>, got <abstract>`; the reader gave `Bank.Branch` an API in cents so its tests would read. Filed: felt 344, written 2026-11-29.
- **N 30** `4` — a module's constructor `Left` silently hides the prelude's: accepted at its declaration, refused at two uses. Filed: felt 345, written 2026-11-29.
- **E 12** `4` — 8 sites take `Path.name(entry.path)`, 4 of them fault on a `None` that cannot come (`check.ern:159`, `site.ern:348`, `:398`, `unpack.ern:496`): `Fs.Entry` has a path and no name. Filed: felt 346, written 2026-11-29.
- **K 1** `4` — `language.md:825` (§6.5): a `kill` of the process kept for an adapted address drops the message being applied and the one waiting, with no fault (`n1/kept4.ern`). Filed: known "Where an adapted address's target is on another node, `Process.current()` in its function on arrival is the process kept".
- **K 12** `4` — `language.md:837` (§6.5): neither the exit signal's reason nor the message's term that a foreign target is sent is stated in §12.2. Not run. Filed: known "A foreign process on another node than a fault's sender takes the fault as a message" (the exit signal's reason widens the line).
- **S 3** `4` — `ern_tcp.erl:156`, E.18:713: `alert_timeout` 0 is set for the whole host from the run's first TLS call, so a node's carrier closes after its own alert at once only after that. Filed: known "`ssl`'s `internal_active_n` is set to 1".
- **N 23** `4` — no text formatting: nine `<>` and four `Int.toString` in one line, eleven lines formatted; expected interpolation or `String.format`. Filed: dropped: the same as feedback 180 and 240, dropped 2026-10-31 and 2026-11-11 (principle 2; a format is a library's engine), and 309, dropped 2026-11-28.
- **N 33** `4` — a one-armed `if`, `if ... then corrupt(...) else Unit;`. Filed: dropped: the same as feedback 212, dropped 2026-11-03 (principle 2), and 246, 2026-11-11.
- **U 10** `4` user — names guessed from other languages, `List.first`, `List.length`, `Map.insert`, `String.concat`, get no near name in a build and `:browse` at the prompt. Filed: dropped: the same as entry 289, decided in MVP 4.18's item 10 (`:browse` at the prompt alone); evidence for the line of **P 6 (the bar)**.
- **P 17, N 26, M 23** `4` — `toolchain.md:576`: the discard block `{ let _ = ...; Unit }` at site after site; a dropped address needs `let _ =` and a `Unit` line after it (14 in 805 lines), and `Peer.spawn` takes only a function answering `Unit`, the help telling the fix. Filed: dropped: the same as feedback 294, decided in MVP 4.18's item 10 (*The First Hour Decided*: the form stays, its help built).
- **M 22** `4` — `twice` calling `sorted` restates `needs a.compare`, and an unannotated `fn sorted(list) = List.sort(list)` is refused; the helps told the fix. Filed: dropped: the same as feedback 313's verdict, the requirement stays written by principle 3 (*The First Hour Decided*, §4.9).
- **P 18, K 23** `4` — a block stops at its first failing binding, so a file of probes needs one `fn` per case (§11.5, `toolchain.md:570`). Filed: dropped: the same as the log's 2026-09-29 decision, that a block stops after an error in a binding whose type the error left unknown.
- **K 24** `4` — a lambda after `|>` needs parentheses (§5.7), and the help said so. Filed: dropped: the same as the log's 2026-09-15 decision, *Require the lambda to be parenthesized* (`language.md:691`).
- **N 31** `4` — `Shop.Order.parse` inside `shop/cart.ern` is refused as longer than its shortest resolving form; code moved between modules is requalified, the help giving the fix. Filed: dropped: the same as §4.2's shortest resolving form, decided 2026-11-10 (the log's fix lines of that day).
- **M 3, N 8 (the version), Z2** `4` — the clone and its shell print `0.12.0-dev` where every page prints `0.12.0`; a release's build prints `0.12.0`. Filed: dropped: a development build says -dev, and the release's step checks the archive's first line before the tag.
- **P 15** `4` — `toolchain.md:662` (§11.7) and `language.md:1633` (Appendix F): the version examples read `0.11.0` under "For Ernest 0.12.0". Filed: dropped: an example names a release, and `make version` leaves a sentence that names one by design (`tools/version.sh`).

### `5`, a matter of clarity, dropped

#### guide

- **N 15 (the rest)** `5` — places the reader was lost: line 686 (a `{` that opens no part of the body), 719 (`fresh` described, not shown), 780 (an effect that is none or `Never`), 1513-1528 (an adapted address's `self()`), 1776 (a callee's clause), 592 ("a published specification a library's"). Asked: an example at 686, the three lines at 719, a corner's mark at 780 and 1513, output at 1776, "JSON, HTTP and regular expressions are libraries" at 592. Owner: guide.
- **N 20** `5` — guide line 2044 teaches `--build-root build .`, and line 2481's clause, that a node refuses a module run from above that `build`, is buried; the message itself is good. Asked: line 2481's clause in a sentence of its own with the message. Owner: guide.
- **N 17 (the libraries, a first reading)** `5` — no list of the toolchain's libraries (`:browse` lists modules in scope only), and no path for a first reading of 36,940 words, §8.2 alone saying what may wait. Asked: a sentence for each in §7.1 or §9. Owner: guide.
- **N 11** `5` — "principle 3", "admission rule 2", "shape rule 8", "shape rule 6", "principle 5" are cited from lists the reader never sees (guide lines 93, 592, 1530, 2081, 3481; why.md:399; faq.md:75). Asked: name each in words where cited, and list the five principles once in §11. Owner: guide+guide-other.
- **N 16** `5` — words and code used before the text says what they are: lines 157, 149, 1041-1073 (`gather.ern` with `Process.run`, `Reason`, `fault`), 1470, 2612, 2065, 3268 (an interface), 1974; `why.md:17` (`sys`), `faq.md:107` (the cookie). Asked: a pointer or a three-word gloss at each. Owner: guide+guide-other.
- **N 18 (three forms)** `5` — "three forms" is an abstract type, a requirement and an operations record at `guide/why.md:308`, and a requirement, an operations record and a record of closures at guide line 2180. Asked: one of the two said otherwise. Owner: guide+guide-other.
- **L account (§10's "is"), M brief (faq.md:9)** `5` — guide §10's "`Address.call` is `gen_server:call` with a timeout, which answers `None`", where the call it names exits; and faq.md:9's "is" of `process.call`, whose arguments run in another order. Asked: "is" said as a likeness. Owner: guide+guide-other.

#### guide-other

- **M 6** `5` — `guide/why.md:36` and tour:476 say a function in a message cannot cross while a spawned lambda crosses with its captures, and give no reason; the sentence the reader believed least. Asked: one clause of the reason where the rule is first stated. Owner: guide-other+tour.
- **M 17** `5` — sentences tripped on: why.md:9, 25 ("floor"), 300 ("may be late"), 401 (`show` and `needs a.show`); faq.md:7, 9, 51, 107 ("carrier"), 121 ("three answers exist"); tour:232, 371 (`Counter$3.CounterMsg`), 482 ("no constant"). Asked: each read on a second pass; plainer wording. Owner: guide-other+tour.
- **M 18** `5` — too long for what it shows: why.md's *Abstract types and requirements* (903 words) and lines 296-304, why.md:49, faq.md's *gen_server* answer (608 words), tour chapter 5 (1022 words). Asked: shorter; tour chapter 5's version-naming paragraph to the guide. Owner: guide-other+tour.

#### tour

- **L 11** `5` user — `tour/README.md:15`: "An hour to read, and about three to do along" is where a hurried reader closes the page; with the files copied the chapters took far less. Asked: say that the sessions alone are short, or name chapters 1, 2 and 8 as the short path. Owner: tour.
- **L account (the tour against Erlang)** `5` — the tour never sets its move of code against `nl(counter)` or `code:load_binary`; the answer (by hash, automatic, several versions) is spread over three documents. Asked: the comparison with the Erlang call. Owner: tour.

#### readme

- **N 3** `5` user — `README.md:13-18` opens Ernest's purpose on what Erlang lacks ("Not held to two versions"), so a reader who does not know Erlang learns it by subtraction. Asked: each of the three stated as what Ernest does, Erlang's contrast after it. Owner: readme.
- **M 11** `5` user — `README.md:51` is one paragraph of nine sentences on six subjects, the caveat on `Some(0)` mid-paragraph. Asked: split it in two, what the session did and how the two nodes are made. Owner: readme.
- **N 6 (the glosses)** `5` user — `README.md:51, 55, 78` use `epmd`, a Gleam `Subject`, OTP's behaviors, `Right` and "node" with no gloss. Asked: a three-word gloss at each. Owner: readme.
- **N 8 (where it stands)** `5` user — `README.md:93`: "Young: the releases page names the latest" tells no version, nothing missing and who it is for. Asked: the release named and two lines of what a user should not yet expect. Owner: readme.

#### checker

- **C2 19** `5` — the checker computes the nearest name at every unknown qualified name, where `fill_field/5` and `declared_value/3` throw it away (32.4 µs against 0.5 µs for a found name). Asked: nothing; the reader calls it harmless. Owner: checker.

#### tests

- **E 10** `5` — `ern doc tools/site.ern` writes `Site.main` alone with no text, the `//` header not reaching the page, and `Site.Check`'s page has no description. Asked: that the tool modules' pages carry their description; the reader calls it minor. Owner: tests.

## The round

Reader K read the round's diff cold on 2026-11-29, `git diff 35a12236..c92834c0` of the report, the guide, the tour, `README.md` and `docs/soundness.md`, with the brief `round/K.md`; its list is `lists/Kround.md`, and its programs are under `scratch/Kround/`. The log's *The Round Read Cold* has the verdicts' reasons.

- *1*, §8.6 against §11.8 on the interrupt's status: mended, §8.6 saying that the interrupt ends the program by its signal.
- *2*, where a fault in a mailbox is met: §6.5 is true. The reader's program wrote a line before its first `receive`, and a call's wait meets a fault ahead of the messages before it (the log's *A Check Stands Through a Loss*, 2026-11-19). With no call between, `scratch/session/order/plain.ern` and `wrap.ern` take the earlier message first, three runs of three and two of two. §6.9, §7.4 and the argument said "next wait" and now say "the wait that reaches it", as §6.5 does.
- *3*, an `after` alone: mended, §11.5 naming §6.3's help.
- *4*, the tour's "form" beside the guide's "primitive": the tour says *primitive*. The report's two words for one thing, "forms" whose listing lines say `a primitive`, are filed for item 177.
- *5*, a private member beside an exported value of its type's name: filed for item 177 already, as §4.2's clash.
- *6*, E.18's list: mended. The list names octal as what a leading zero writes and `+` for the sign, and a sentence says that `192.0.2.08` is looked up as a name. Whether a text of digits and `.` alone is refused is filed for item 177.
- *7*, a `let` with `<-`: mended, §4.8 saying "with `=`".
- *8*, a top-level `let`'s other effect errors: mended, §11.5 stating the `receive`'s help and that a call that takes a wrap has none, each shown by `scratch/session/top/`.
- *9*, E.21's frame of a fault taken at a wait: dropped. The sentence is of a fault that has no trace of where it was met (`ern_emitter:receive_clauses/3`'s comment), and the reader's fault had one.
- *10*, the empty line and a `:load`: built, a command's errors parted as an input's are, and §11.5 saying "the last that an input or a command writes at the prompt".
- *11*, the host's report and its time: mended in the deployment guide.
- *12*, what the nearest name measures: mended, "each without its namespace", and the example pairs `List.foldl` with `List.foldLeft`.
- *13*, *14*, *15*, *16*, *18*, *20*, *21*, *22*: mended as the reader worded them or nearly.
- *17*, a `derives` over a private member: built, §4.2 and §11.5 gaining the clause.
- *18*'s second half, `spawn(loop(0))` where no effect error stands, at the prompt among them, which has no help: filed for item 177 with the helps.
- *19*, how a termination follows an `Os.exit` since the end began: dropped, a matter of clarity.
- *23*: the guide's two sentences and the tour's citation are mended; the help for a foreign member is a known issue; §9.6's and the guide's `fn Int.+` stand, the form declared.
- *Seen in passing*, the host's `erl_child_setup` line: a known issue, shown again by `scratch/session/child/`, 3 runs of 30.

## The lists

### Z

- **Z1.** `docs/soundness.md` did not change since `v0.11.0`, and rules it covers did, §6.5, §7.3 and §8.4, where `CLAUDE.md`'s *Who decides* has a changed rule of §3 to §9 rewrite its paragraph in the same commit. K's defects 2, 3 and 4 are what the argument now lacks.
- **Z2.** M 3 and L 9: the clone's shell says `0.12.0-dev` where every page prints `0.12.0`. A release's build prints `0.12.0`; the release's step checks the archive's first line against the pages before the tag.
- **Z3.** The diff the session gave C7 left out `tools/site.ern`, `tools/site/check.ern` and `test/ern_shell_tests.erl`, which went to E and C5. C7 read them from git. The session's slip, and no finding of the code's.
- **Z4.** P's pattern counts 372 declarations of the standard library and 64 of the libraries at both commits, where the last review has 377 and 69. Nothing moved; the two counts differ in how they count.

### Reader P, the principles: the report's diff since v0.11.0, read against §0

Commit `35a12236`, in the clone. Programs are under `scratch/P/` (`d1` to `d8`), run one after another with `CLONE/bin/ern` (`ern 0.12.0-dev`). Nothing of mine is left running: node `a` of `d8` was stopped by its pid (status 143).

Paths below are under `CLONE/report/`.

#### Defects

**1. `Tcp.ipAddress` refuses a leading zero, and `Tcp.connect` and `Tcp.listen` read the same text as octal.**
- Place: `library.md:711` (E.18), against the listing lines `library.md:756` and `760`.
- Quote: "It answers `None` for another text, a host's name, a number with a sign, a decimal number with a leading zero, `192.0.2.07`".
- Wrong: the diff narrowed `ipAddress` alone. `connect` and `listen` still take the texts it refuses, by the host's lookup. `127.0.0.010` is 127.0.0.8 there. This is §0's silent coerced value, and one module reads one text two ways.
- Prediction (1): a reader who knows `ipAddress("127.0.0.010")` is `None` predicts that `connect` looks it up as a name and fails, or answers `Left(Invalid)`.
- Program: `d4/ip.ern`. It printed:
  ```
  192.0.2.07 -> None
  010.0.0.1 -> None
  127.1 -> None
  0x7f.0.0.1 -> None

  listen 127.0.0.01 -> ok, port Right(33245)
  listen 127.0.0.010 -> ok, port Right(32945)
  listen 0127.0.0.1 -> Io.Other("can't assign requested address")
  listen 127.1 -> ok, port Right(34851)
  listen 0x7f.0.0.1 -> ok, port Right(34271)
  listening on 127.0.0.8:41231
  connect 127.0.0.010 -> ok, remote Right(Tcp.Endpoint(host = "127.0.0.8", port = 41231))
  connect 127.0.0.08 -> Io.Other("non-existing domain")
  ```
- Fix: `listen`, `listenTls`, `connect` and `connectTls` answer `Left(Invalid)` for a host of digits, dots and `0x` that `ipAddress` does not read; or E.18 states the host's reading there.

**2. A failed `on_load` is reported at the program's start for a module never called, and once more at every call; the sibling cause's reason is written nowhere.**
- Place: `toolchain.md:90` (§11) and `toolchain.md:893` (§12.3); the load at start is `toolchain.md:807` (§12).
- Quote: "One whose `on_load` function fails faults the call with ..., and the host's reports of the failure, where it writes any, hold its reason (§11)." and "A cause is worded without a further load of the module."
- Wrong, three things:
  - The sentences tie the reports to the faulting call. They come when the unit loads, with no call and no fault, and the run exits 0 (principle 3; §0's "says what it did ... and nothing else").
  - Each call loads the module again and runs `on_load` again. Two calls gave three runs of `on_load` and three reports. The report says only that the wording loads nothing further.
  - The other new cause, `the host cannot load m.beam`, gets no reason at all. The host has one, and `ern run` drops it.
- Prediction (1): one report, at the fault; and the same treatment for both new causes.
- Programs: `d6/nocall.ern` declares `foreign fn j() : Int = "p_crash:f/0"` and calls nothing. `ern run --load-path ebin nocall.erc` printed:
  ```

  p_crash: on_load runs
  ... =ERROR REPORT==== ... Error in process <0.138.0> with exit value: {boom,[{p_crash,init,0,...
  ... =WARNING REPORT==== ... The on_load function for module p_crash returned: {boom,...
  main runs, and calls nothing foreign
  status 0
  ```
  `d6/ol.ern` calls `p_onload:f/0` twice: `p_onload: on_load runs` and its WARNING REPORT came three times, once before `main`. For `p_other.beam`, a copy of another module's code, it printed only `foreign function p_other:f/0: the host cannot load p_other.beam`. Plain `erl` says `Error loading module p_other: module name in object code is p_onload`, and `corrupt file header` for a file of garbage.
- Fix: §12.3 says that the unit's load (§12) runs `on_load` and writes its reports with no call, and that each call loads again; and the host's report of a refused file is written as `on_load`'s is, or §12.3 says it is not.

**3. The `Process.run` help is given where following it deadlocks, and withheld where it is the only fix.**
- Place: `toolchain.md:582` (§11.5).
- Quote: "Where what needs the mailbox is the call of a function that receives, the callee's mailbox type is known and the call stands in a function's body, the help names `Process.run` as well".
- Wrong: on the smallest case the second fix compiles into a deadlock, since nobody holds the new process's address. In a top-level `let`, where `receiving` cannot be written and `Process.run` is the one fix, there is no help line at all. The same bullet says an effect error's "help names the mailbox type where one is known"; the `let`'s error has none.
- Programs (`d3`):
  ```

  fn wait() : Int receiving Msg = receive { Go(n) -> n }
  export fn main() : Unit = { let n = wait(); ... }
    = help: give main its mailbox type, `receiving Msg`, or run wait in a process of its own with `Process.run`
  ```
  `d3/run.ern`, with `let n = Process.run(wait)` as advised: `Run.main faulted: deadlock`, status 1.
  `let n = wait()` at top level: `wait needs mailbox Msg, and the mailbox here is Never`, no help. `d3/runlet.ern`, `let n = Process.run(wait)` at top level, builds and prints `Right(0)`.
- Fix: give the `Process.run` help at a top-level `let`; in a function's body, name it only as "where wait needs no message from outside", or drop it.

**4. §11.5 states the `=` help wider than the parser gives it.**
- Place: `toolchain.md:586`.
- Quote: "An `=` where the parser expects a delimiter has a help line that says there is no assignment".
- Wrong: two refusals of `=` at a delimiter of §2.6 have no help.
- Programs (`d3`):
  ```
  let _ = P(x + 1 = 2)           expected `,` or `)` instead of `=`     (no help)
  match 1 { 1 = Io.println("a")  expected `->` instead of `=`           (no help)
  ```
  `x = 2;`, `if x = 1 then` and `f(a = 1)` get the helps as stated.
- Fix: the sentence names the places, "after a statement's or a condition's expression", or the two cases gain the help.

**5. §11.5 says every refused `after` gets the clause's place; two get another help, and one of those is wrong for its case.**
- Place: `toolchain.md:587`.
- Quote: "An `after` that the parser refuses has a help line that gives the place of a `receive`'s `after` clause (§6.3)."
- Programs (`d3`):
  - `receive { after 1000 -> Unit }` has `help: to wait a time, write Clock.sleep(1000)` (§6.3's).
  - `receive { after 1000 -> Unit | A -> Unit }` has `help: move it after the pattern clauses`, which no section states.
  - `receive { A -> Unit | after 1 -> Unit | after 2 -> Unit }` flags the first `after` with `move it after the pattern clauses`, where it already stands.
- Fix: "Any other `after` that the parser refuses ..."; and a second `after` clause is told that a `receive` has one.

**6. The nearest-name help: the bar misses what Ernest's own vocabulary leads to, a tie is called "the nearest", and "its kind" has a kind the report does not name.**
- Place: `toolchain.md:566`, with `toolchain.md:564`.
- Quote: "the name most similar to the one written, by the host's `string:jaro_similarity/2`, and of two as similar the later by code point, where its similarity is above 0.85".
- Wrong:
  - `List.fold` is not near `List.foldLeft` (0.833), though `Map.fold` exists and `List.foldLeft` is the sentence's own example. `Io.Eror` is not near `Io.Error`: 0.85 exactly, which the host computes as 0.84999999999999998.
  - A case slip across kinds gets nothing: `Geo.circle(1)` for `Geo.Circle(1)`, `List.Map` for `List.map`.
  - On a tie the help says "the nearest name" of one of two equally near.
  - `toolchain.md:564` names two texts, `unknown name` and `unknown type`. The tool has a third, `unknown constructor Geo.Circl`, which the report states nowhere and on which "of its kind" rests.
- Prediction (1): a reader who knows `Map.fold` writes `List.fold`, and gets no help in a file.
- Programs (`d1/near.ern`, `d2/m2.ern`, `d2/m3.ern`):
  ```

  List.fold      -> no help         List.foldleft -> List.foldLeft
  Io.Eror (type) -> no help         Tcp.Endpont   -> Tcp.Endpoint
  Geo.value3, Geo.valu -> `Geo.value2` (value1 as near)
  Geo.circle(1), List.Map -> no help
  ```
  At the prompt `List.fold` gets `:browse List lists List's names`, as stated.
- Fix: also near is an exported name that the written one begins, or equals but for case, of any kind; §11.5 names the third text.

#### Clarity, and rules that buy little

**7. `monitor` in an adapted address's function: three paragraphs that exist only for another rule.**
- Place: `language.md:825` and `827` (§6.5).
- Quote: "a resource `f` opens and a monitor `f` makes end with the process kept for the address" and "A fault that §6.9 or §7.4 gives the process kept for the address ... is met at that process's next wait in `f`, or once `f` has returned".
- What is wrong: the wrap of such a monitor "faults or does not finish" (§6.9), so all it can do is fault somebody when a process dies. Whom depends on where sender, maker and target stand: the sender, the target, or the kept process, whose monitor lives only while messages happen to wait. The text of `f` shows none of it (principle 3).
- Prediction (1): §6.9 already refuses `restarting` in a function the runtime applies, with a fault. A reader who knows that predicts the same of `monitor` there.
- Program: `d8/kept.ern`, two nodes. Node `a` makes `adapted(home, f)` of `main` on node `b`; `f` monitors a process of `a` and sleeps. Node `b` printed:
  ```

  sent 1 and 2
  Kept.main faulted: the wrap of the monitor f made
      Kept.onPeer:7
  ```
  The rule holds as written.
- Fix: a `monitor` in a function the runtime applies faults as `restarting` does there, and the two new sentences go.

**8. A resource's process as a fault's target: a third way to end a socket, promised in about twelve sentences.**
- Place: `language.md:837`, `958`, `1018`; `library.md:715` to `733` (E.18) and `925`, `929` (E.23).
- Quote: "a resource's process (§6.9) ends at the fault as at a `kill`, but with the reason `Fault(cause)`".
- What is wrong: `Tcp.ListenerMsg`, `Tcp.SocketMsg` and `Os.ProgramMsg` are abstract. An `adapted` over a resource can only hold a function that never answers, so all it can do is end the resource (principle 2: beside `close` and `kill`). The rule buys a program nothing it would write. It exists for `adapted` and for §8.4's bad message.
- Program: `d7/res.ern`, `send(adapted(listener, fn(n : Int) = fault("boom " <> Int.toString(n))), 7)`:
  ```
  the process of Tcp.listen faulted: boom 7

  listener: Down(process = <process.149>, reason = Fault("boom 7"), site = "Tcp.listen")
  waiter: Down(..., reason = Fault("boom 7"), site = "Res.main:13")
  accept: Left(Io.Closed)
  ```
  `d7/prog.ern` shows the same for `Os.start`, the program killed. The rule holds as written, and a reader would predict it.
- Fix: none needed for soundness. E.18 could say "however it ends" once and drop its lists (see the copies below).

**9. The `->` refusal chooses its message by a type of any length and the token after it (principle 4).**
- Place: `toolchain.md:588`.
- Quote: "refused as a result annotation where a type and then `=` or `receiving` follow it".
- What is wrong: this is unbounded lookahead, or a trial parse, which the prose does not name as lookahead. It is on the refusal's path only, and Appendix A is untouched.
- Program: `fn f(x : Int) -> Map(String, List(#(Int, (Int) -> Optional(Either(String, Int))))) = Map.empty` is reported at `->` as `a function's result is annotated with ":", not "->"`; `fn f(x : Int) -> x + 1` as `a function's body follows "=", not "->"`.
- Fix: one message for both, naming `: T` and `=`, which needs no lookahead.

**10. The `import` help serves a reader §0 says is not the reader.**
- Place: `toolchain.md:587`.
- Quote: "The name `import` where the parser expects a declaration, or before a type name".
- What is wrong: principle 1's reader knows Standard ML, OCaml and Erlang "and no other language". Their forms get nothing. The parser now knows one word that is neither reserved nor in Appendix A.
- Program: `import List` has `help: there is no import: a module is named where it is used, as List.map`. `open List` and `-import(lists, [map/2]).` have no help. `let import = 1` still compiles.
- Fix: give `open` the same help, or say in §11.5 that the helps of this list are for readers of other languages.

**11. E.0 borrows `Random`'s ground for `Peer`.**
- Place: `library.md:175`.
- Quote: "but for E.13's generator and E.27's draw, each of which stands with its module by name".
- What is wrong: E.0 opens with "`OrderedSet`, `OrderedMap` and `Random` enter by name". `Peer` does not enter by name, so its draw has no ground but the exception itself. The draw is a policy, which E.0 gives to a library.
- Fix: "E.27's draw is kept by name", as `Io.debug` is.

**12. Appendix G's listing rule fits its list after the fact.**
- Place: `library.md:1170` and `1172`.
- Quote: "where the host does its work and it gives the host's module its types ... `Http` is listed by name."
- What is wrong:
  - G.11 says `Http` reads a head by a primitive over the host's `erlang:decode_packet`, as `Uri` has one primitive of five. A reader cannot tell why one is listed by rule and the other by name.
  - G.7 names nothing of the runtime's own that `Proxy` stands on.
  - "Any other library is a package" and "A package ... is not listed here" say one thing twice.
- Fix: say what `Proxy` stands on, and drop the second sentence.

**13. The TLS close's cadence takes three readings.**
- Place: `library.md:727`.
- Quote: "The socket looks as it ends, and then each time after as long as has passed since its end, a millisecond at least and a second at most."
- What is wrong: it describes a doubling poll, and §0's **Time** asks for a signal "or such a time"; the sentence does not say that nothing signals. Not shown: I ran no TLS program.
- Fix: "It looks as it ends, and again after 1 ms, 2 ms, 4 ms and so on, each wait twice the last and at most a second; the host signals nothing here."

**14. §12.3's two connecting sentences.**
- Place: `toolchain.md:893`.
- Quote: "A module the load path holds and the host cannot load is lacked too." and "A cause is worded without a further load of the module."
- What is wrong: "lacked too" reads as the cause `no module m on the load path`, and two other causes follow. The last sentence states what the runtime does not do, which is no rule for a program (see finding 2).
- Fix: "... is not lacked: it has a cause of its own." Replace the last sentence by what a call does.

**15. The version examples trail the report.**
- Place: `toolchain.md:662`, `language.md:1633`.
- Quote: "`ern 0.11.0` for a release; `ern 0.11.0-dev` for the repository's own build", under "For Ernest 0.12.0".
- Fix: move the examples with the heading, or use a version that is no release's.

**16. E.23 does not say what E.18 gained.**
- Place: `library.md:929` against `733`.
- What is wrong: E.18 says a `Forever` call faults "with the fault's cause where a fault ends it while the call waits". E.23 says only "as `Address.callForever` does on an ended process". `d7/prog.ern` shows the `readForever` waiter faulting with `boom 7`.
- Fix: E.23's sentence drops "on an ended process".

#### Where the language made the work harder

**17. The discard block.** `fn() = { let _ = Os.readForever(program); Unit }` and its like stand in three of my twelve programs. The diff's new help (`toolchain.md:576`) writes the same form out. It is a form repeated at site after site.

**18. One error for a block.** My first probe of the nearest-name help put fifteen unknown names in one block as `let`s, and got one error. Each needed a function of its own.

**19. `ern build m2.ern` does not build what it uses.** It answered `no module Geo, which M2 uses: geo.erc: no such file or directory; compile Geo first`, with `geo.ern` beside it. This is the toolchain's, not the language's.

#### Copies, and what an earlier form may have left

I read no log and no code, so I cannot say which milestone a thing was for. What the diff's own text shows:

- **The lists of how a resource ends.** E.18 has four (`library.md:715`, `717`, `723`, `725`) and its `Forever` list (`733`). E.23 has two (`925`). The diff added "a fault" to each by hand. One begins "However a socket ends" and then lists. E.23's last (`929`) was rewritten to "however it ended", and needs no list.
- **The lists of what reaches a wait.** E.15's `sleep` (`library.md:615`) lists the faults that can wait in a mailbox, and the diff had to add "or a wrap". §8.4 (`language.md:998`) lists the waits. Both copy §6.5 and §6.9.
- **"A cause is worded without a further load of the module"** (`toolchain.md:893`) reads as the trace of an implementation that once loaded again.
- **The help wording in §4.8** (`language.md:541`) is a diagnostic's text in a language section. Every other help of the diff is in §11.5.

#### The counts

Each was counted with one pattern on `git show v0.11.0:report/...` and on `35a12236`. No hunk of the diff touches §2.4, §9, Appendix A, Appendix F, a listing block, §11's first paragraph, §11.2.3, §11.7 or §12.6.

| Count | Last review | v0.11.0, my pattern | 35a12236 | Moved |
|---|---|---|---|---|
| Reserved words (§2.4's table) | not moved | 18 | 18 | no |
| Words read by position (§2.4's paragraph) | not moved | untouched | untouched | no |
| Productions of Appendix A (`^Name =`) | 54 | 54 | 54 | no |
| Glossary terms (`^- **`) | 195 | 195 | 195 | no |
| Prelude functions (§9.4, §9.5, `fault`, `compare`) | 16 | 16 | 16 | no |
| Prelude members (§9.6), by hand | 23 | 23 | 23 | no |
| Standard library declarations (`^Name.x : ` in E) | 377 | 372 | 372 | no |
| Standard library types | 30 | 30 | 30 | no |
| Libraries' declarations (`^Name.x : ` in G) | 69 | 64 | 64 | no |
| Jobs | 10 | 10 | 10 | no |
| Options (§11.7) | 17 | 17 | 17 | no |
| Shell commands (§11.2.3) | 14 | 14 | 14 | no |
| Frames ("seventeen", §8.7) | 17 | 17 | 17 | no |
| The form's version | 3 | 3 | 3 | no |
| Taken top-level namespaces | 30 | not recounted | §4.2 untouched | no |

My pattern gives 372 and 64 where the last review has 377 and 69. I did not find the five; the pattern gives the same at both commits, which is what the question asks. The two prelude rows are §9 as it stands, which the diff does not touch: I counted the functions by hand, since my pattern caught only 14 of them at both commits.

What the diff did move, none of it in the brief's list:

- Fault cause texts in the three files: 49 to 51 (§12.3's two).
- Help texts stated in §11.5: ten more (nearest name, `:browse`, the discard block, `Process.run`, two for `=`, `after`, `import`, two for `->`), and §4.8's right operand.
- Words the parser knows outside Appendix A and §2.4: one more, `import`.
- Host functions and settings the report states as Ernest's rule: three more, `string:jaro_similarity/2` with 0.85, `alert_timeout`, `on_load`.
- Exceptions kept by name: two more, E.27's draw and `Http`.
- Ways a resource's process ends: one more, a fault.

#### Each rule the diff wrote or changed

| Rule | What it buys a program | Lost without it | Verdict |
|---|---|---|---|
| §4.8, the help reads the right operand | a named parameter in the help for `f() + b` | "annotate the value where it is bound" | little; a diagnostic's |
| §6.5, a monitor `f` makes ends with the kept process | nothing a program writes for | a hole | exists only for another (7) |
| §6.5, a fault given to the kept process is the target's | a fault that is not lost | the kept process's fault, unstated | exists only for another (7) |
| §6.5, §7.3, §8.4, E.18, E.23, a resource's process ends at a fault | a stated end for foreign code's bad message to a socket | a hole | exists only for another (8) |
| E.0, E.27's draw by name | nothing | an unstated breach of rule 3 | bookkeeping (11) |
| E.15, a wrap's fault reaches `sleep` | nothing new: §6.9 says it | nothing | a copy |
| E.18, `ipAddress` and a leading zero | one reading of an address | an octal ambiguity | worth it, and half done (1) |
| E.18, `alert_timeout` 0 | a close at once after the host's fatal alert | the host's own wait | fine |
| E.18, the look's cadence | when a far end reads the close over TLS | "up to a second" | fine; the sentence is hard (13) |
| E.23, "however it ended" | one sentence for every end | a list | good |
| G, the listing rule | nothing | nothing; the list is what is normative | little (12) |
| G.11, the authority read as written; `filePath` whatever the scheme | a server's author knows what `target` does not check | a silent departure from RFC 9110 | worth it; shown as stated (`d5`) |
| §11 and §12.3, the two load causes | a fault that names the failure in place of `raised error:undef` | a misleading cause | worth it; its reports are off (2) |
| §11.5, the nearest name and `:browse` | a typo's fix | nothing in most first-hour cases | little at 0.85 (6) |
| §11.5, the discard block's help | the first hour | a bare mismatch | worth it; shown as stated |
| §11.5, `Process.run` in the effect help | a second fix | nothing where it is given | misplaced (3) |
| §11.5, `=`, `after`, `import`, `->` | the first hour, for readers of other languages | bare parse errors | worth it; stated loosely (4, 5, 9, 10) |

The operator help (§4.8) and the discard help I ran over nine cases each, and both behave as written.

#### What I read, and what I did not

**Read:** both briefs; `listings/terms.txt` and `listings/citations.txt`; `diffs/report.diff` whole. Of the report, whole: §0, §1, §2.3 to §2.6, §3.11, §4.2 to §4.9, §5 to §5.5, §6, §7, §8.1 to §8.7, §9; §11's opening, §11.2.3, §11.3, §11.5, §11.7, §12's opening, §12.2, §12.3, Appendix C; E.0, E.15, E.18, E.23, E.27, E.28, Appendix D's opening, G's opening, G.7, G.11, G.12, and the openings of the other G sections. Single sentences of §11.2 and E.21 by search.

**Not read:** the log, the plan, the code, the guide, the tour, any other diff or listing, and the rest of the report. So I could not hold the counts against the log's own record, only against the brief's figures.

**Not shown by a program:** the TLS cadence and `alert_timeout` (13); a monitor's fault met once `f` has returned (7); the `system_limit` path of §7.4; §8.4's bad message to a resource from foreign code; `:browse`'s help where a §4.2 help would stand.

### Reader K, the cold reader: report on `35a12236`

Paths are under `CLONE` = `clone`. My programs are under `scratch/K/` (directory named per finding). Every program was run with `CLONE/bin/ern`.

Most of what the diff added holds when run: §4.8's right-operand help, the nearest-name and `:browse` helps, the `import` and `->` helps, `Tcp.ipAddress`'s leading zero, §12.3's two new causes, G.11's `target` and `filePath`, a listener and a started program ended by a fault, and §6.5's new paragraph on two nodes (both the wait case and the returned case). The findings below are what did not hold or is left open.

#### Defects

**1. A `kill` of the process kept for an adapted address drops messages silently.**
- Place: `report/language.md:825` (§6.5), against `:1126` (§8.7 **Messages**) and `:793` (§6.2).
- Quote: "`Process.current()` in `f` is that process"; "Between nodes a message is never dropped alone"; "The one silence in the language is an act on what has ended".
- Wrong: §6.5 hands a program the identity of the kept process, `kill` takes it, and no rule says what follows. The message being applied and the one waiting behind it vanish, with no fault and no loss of the connection. The new paragraph covers a fault given to the kept process, not a kill.
- Shown: `n1/kept4.ern`, two nodes. `f` does `if x == 7 then kill(Process.current())`; the sender on `b` sends 7, 8, then 9 after 1.5 s. Node `a` printed `f runs for 7`, `f runs for 9`, `f returns for 9`, `no Down in 4 s`; node `b` printed only `target took 9`.
- Fix: §6.5 gains a sentence, either that a killed kept process gives its target a fault in the message's place, or that this `Process` is one no `kill` ends.

**2. The argument's fault-at-a-wait paragraph no longer follows from §6.5 and §7.3.**
- Place: `docs/soundness.md:187`, and the `(fault)` step at `:136`.
- Quote: "are met at the process's next wait, a `receive`, a sleep, a call's or a load's, and are the running process's own"; "a ends with Fault(cause), or runs its restarting function again".
- Wrong, three ways:
  - §6.5 now has a fault that the kept process meets at its wait in `f`, or once `f` has returned, which is not its own: "The process goes on, and the fault is then the target's".
  - The paragraph lists two sources of a waiting fault. The report has five: `f`'s, a foreign message's, a wrap's (§6.9, which the argument's own 6.4 leans on "(section 5)" for), the no-room fault of §7.4, and the kept process's.
  - `(fault)` has no step for §7.3's other two outcomes. A sender whose `send` applies a faulting `f` goes on.
- Shown: `n1/kept.ern`. `f` monitors a victim with a faulting wrap and sleeps 1500 ms; the target on `b` faulted about 0.4 s in (`the process of Kept.main:14 faulted: wrapfault, spawned by the peer a`) and `target took 7` never printed. `n1/kept2.ern`, no wait in `f`: `target took 7`, then the same fault. `t2/res.ern`: `main` goes on after its `send` faulted in `f`.
- Fix: rewrite the paragraph over the five sources and the three outcomes of §7.3, and give `(send)` its faulting case.

**3. Three sentences of the argument say a check's or `f`'s fault waits in a mailbox; §6.5 and §8.4 now name receivers with no wait.**
- Place: `docs/soundness.md:42`, `:183`, `:318`.
- Quote: "its fault stands in the mailbox in its stead, and the wait that reaches it faults the receiver"; "A fault in the function is the target's, met at a wait (section 5), and puts no value in a mailbox".
- Wrong: a resource's process "ends at the fault as at a `kill`"; a foreign process is sent an exit signal, or on another node "takes it as a message", which is a value in a mailbox. The conclusion (I1 of the program's processes) survives, but these steps do not follow.
- Shown: `t2/res.ern` printed `the process of Tcp.listen faulted: boom`, `Fault("boom") Tcp.listen`, then `Left(Io.Closed)` twice. `t2/prog.ern` shows the same for `Os.start`. The foreign-process cases I did not run.
- Fix: say "for a process of the program's" in each, and add one sentence on receivers with no wait.

**4. A wrap that delivers to a resource's process: the report is silent and the argument has no case.**
- Place: `report/language.md:898` (§6.9), `:974` (§7.4), `:825` (§6.5); `docs/soundness.md:119`.
- Quote: "A fault in it is the fault of the process it delivers to, which meets it at its next wait (§6.5)"; argument: "In a process of the program's of mailbox type `M` ... In the process a node keeps ... whose target is on another node".
- Wrong: §6.5 makes `f`'s monitor the target's "where the target is on that node", and the target may be a listener. §6.5 and §8.4 say what a target with no wait does with a fault in `f` or a bad message, but nothing says it of a wrap's fault or of §7.4's. The argument names two cases for `self` at the variable and omits this third.
- Shown: `n1/kept3.ern`. `adapted(listener, f)` made on `a`, sent to from `b`. Output: `current is the listener: true`, `current's status: Some(Process.Status(site = "Tcp.listen", ...))`, `the process of Tcp.listen faulted: wrapfault`, `listener's Down: Fault("wrapfault")`. The listener ended at once, not at `f`'s sleep.
- Fix: §6.9's sentence gains "a recipient with no wait of Ernest's takes it as §6.5 says"; the argument's paragraph gains the third case, which the lemma already carries.

**5. An `=` after a tuple's first component gets a false message and no `=` help.**
- Place: `report/toolchain.md:586` (§11.5).
- Quote: "An `=` where the parser expects a delimiter has a help line that says there is no assignment".
- Shown: `t5/e1.ern`, `fn f(x : Int) : #(Bool, Int) = #(x = 5, 1)` gives `a tuple has two components or more` with `help: write the component itself, or add another`. Two components are written. `#(1, x = 5)`, `[x = 5]`, `(x = 2)` and `<<x = 2>>` all get the right help; `#(x; 1)` gets the same false message.
- Fix: the tuple's one-component error is given only at `)`.

**6. The `->` rule leaves out a requirement, so a signature with `needs` gets the body's help.**
- Place: `report/toolchain.md:588`, against Appendix A's `FnDecl = ... [ Return ] [ Requirement ] "=" Expr`.
- Quote: "refused as a result annotation where a type and then `=` or `receiving` follow it".
- Shown: `t5/d14.ern`, `fn f(x : Int) -> Ordering needs a.compare = Less` gives `a function's body follows =, not ->` with ``help: write `=` before the body``.
- Fix: "`=`, `receiving` or `needs`".

**7. §11.5 states two texts for an unknown qualified name; the toolchain has a third.**
- Place: `report/toolchain.md:564` and `:566`.
- Quote: "Any other qualified name that names nothing is `unknown name List.foo`, and a type `unknown type`"; "the nearest name of its kind".
- Shown: `t3/near2.ern` printed `unknown constructor Optional.Sme`, and `unknown constructor Io.Close` with ``help: the nearest name Io exports is `Io.Closed` ``. "Unknown constructor" is nowhere in the report, and "its kind" is not said to be three.
- Fix: "and a constructor `unknown constructor`", with the kinds named.

**8. §6.3 and §11.5 disagree on the help of a refused `after`.**
- Place: `report/toolchain.md:587` against `report/language.md:813`.
- Quote: "An `after` that the parser refuses has a help line that gives the place of a `receive`'s `after` clause".
- Shown: `t5/b9.ern`, `receive { after 10 -> 0 }`, gives ``help: to wait a time, write `Clock.sleep(10)` `` as §6.3 says; `t5/b11.ern` gives `help: move it after the pattern clauses`.
- Fix: "Any other `after` that the parser refuses".

**9. When a foreign module is loaded is unstated, and a run that calls nothing writes its `on_load` reports.**
- Place: `report/toolchain.md:893` (§12.3) and `:90` (§11).
- Quote: "One whose `on_load` function fails faults the call"; "Its reports of a module's `on_load` function that failed are written".
- Wrong: the rules speak of "the call". The module is in fact loaded at the run's start, and again at each call.
- Shown: `t8/fl2.ern` declares `foreign fn bad() : Int = "kbad:one/0"` and never calls it. `ern run --load-path lp fl2.erc` printed `=WARNING REPORT==== ... The on_load function for module kbad returned: {error,nope}` before `main`'s line. In `t8/fl.ern` the report came once at start and once more for each call.
- Fix: one sentence in §11.2 or §12.3 on when a module that a `foreign fn` names is loaded.

**10. The local's help writes a `let` that does not exist for a pattern's variable.**
- Place: `report/language.md:541` (§4.8).
- Quote: "``help: annotate the local, `let line : ... = ...` `` where the operand is read from a local".
- Shown: `t1/opr2.ern`, `match fault("q") { #(a, b) -> a + b }` gives ``help: annotate the local, `let a : ... = ...` ``. No `let a` exists, and a clause's pattern takes no annotation (Appendix A).
- Fix: a local bound by a pattern gets the plain request to annotate the value matched.

#### Matters of clarity

**11.** `language.md:827`, "The process goes on". It does not say that `f`'s application ends at the wait. Only the last clause ("one met once `f` has returned takes no message's place") implies it. `n1/kept.ern` shows it ends there. Fix: "the application ends there, the process goes on to the next message".

**12.** `language.md:837`, "is sent the fault as an exit signal, or, where it is on another node, takes it as a message". §12.2 states the term a process ends with, but neither the exit signal's reason nor the message's term. A writer of foreign code must guess. Not run. Fix: a line in §12.2.

**13.** `language.md:825`, "a process it spawns heads a chain of its own". "Chain" is explained only in Appendix E.24 (`library.md:983`). The same sentence names a resource and a monitor but not an alarm's wrap or a subscription `f` makes. Fix: cite E.24, or say "belongs to no one (§6.9)".

**14.** `library.md:175`, "E.13's generator and E.27's draw, each of which stands with its module by name". E.0's opening names `OrderedSet`, `OrderedMap` and `Random` as entering by name; `Peer` is not among them. Fix: say the draw is kept by name, as `Io.debug` is.

**15.** `language.md` Appendix F, "**fault** — the end of a process ... or its restart". §6.5 now has a fault whose meeting process neither ends nor restarts. §7.3's "A fault ends ... the process the message is for" is likewise not true of a foreign target that "takes it as a message". Fix: the gloss says "of the process it is for".

**16.** `toolchain.md:576`, "the types differ at the result alone". This is undecidable where the lambda's result is its parameter's own variable. `t4/unit2.ern`, `List.forEach([1, 2], fn(x) = x)`, reports `expected (Int) -> Unit, found (a) -> a` with no help line at all, though "The help line names the part in which the types differ". With `fn(x : Int) = x` the discard help comes.

**17.** `toolchain.md:582`, the `Process.run` help. Followed on the plainest callee it turns a compile error into a deadlock and changes the result type. `t6/run.ern`, `Process.run(wait)` with `wait` a bare `receive`, printed `Run.main faulted: deadlock`. The help could name it only for a callee that gives out its address.

**18.** `toolchain.md:566`, "above 0.85". One letter dropped from a five-letter name scores exactly 0.85 by Jaro: `Io.Eror` gets no nearest name. `List.fold` scores 0.833 against `foldLeft` and gets none either. The example does not say what was written to earn `List.foldLeft` (`List.foldleft` earns it). Fix: give the example its input.

**19.** The faults that wait in a mailbox are enumerated in four places that differ: §8.4's first paragraph, E.15 (`library.md:615`, which gained "or a wrap" and still lacks §7.4's and the kept process's), §7.4 and §6.5. One owner and three citations would stop the drift.

**20.** `docs/soundness.md:26` against `:372`. Section 1 says the shell's sessions are not argued; section 8 says section 7 answers them by the hash.

**21.** `language.md:684` (§5.7, an unchecked fragment). `let words = input |> String.trim |> String.toLower |> String.toList` binds a `List(Char)` to `words`, while `String.words` exists. It compiles (`t10/frag.ern`); the name misleads.

#### Where the language made the work harder

**22.** Showing a value on standard output is `Io.println(Io.show(v))` at every site; I wrote it about forty times. `Io.debug` goes to standard error and returns the value, so it needs a `let _ =`.

**23.** A block stops at its first failing binding (§11.5), so a file of probes had to be one `fn` per case to see each diagnostic. `t3/near.ern` gave one error of twelve.

**24.** `"label: " <> Io.show(x) |> fn(s) = ...` is refused; a lambda after `|>` needs parentheses (§5.7). The help said so.

#### Kept for a reason a later rule removed

- `docs/soundness.md:247`, "What a discipline would have added, that a reply bound is answered on every path ...". It argues against a rule the report no longer has.
- `docs/soundness.md:372`, the "Sessions" bullet. Section 7's "Across a reload" owns it (and see 20).
- `language.md:958`, §7.3's first sentence. It copies §6.5's cases and had to grow a third "or" in this diff.
- `language.md:998` "with two exceptions" and `:837` "with one exception (below)". These are counts that the sentences beneath them have outgrown: §6.5 now also has the three targets with no wait and a fault that "takes no message's place".
- `library.md:615`, E.15's list of faults that reach a sleep (see 19).
- E.0's by-name exceptions (`Random`, `Io.debug`, now E.27's draw): a rule gaining exceptions sentence by sentence.

#### What I read, and what I did not

**Read:** `diffs/report.diff` whole; `listings/unchecked.txt` and `edits.txt`; `language.md` §0 to §9 and Appendix A whole, Appendix F by search; `toolchain.md` §10, §11's opening, §11.3, §11.5, §12.2, §12.3, §12.6 to §12.9, Appendix C, and single paragraphs of §11.2 and §11.9; `library.md` Appendix D's head, E.0, E.13 to E.15, E.18, E.21, E.23, E.27 and Appendix G whole; `docs/soundness.md` whole.

**Not read:** Appendix B; §11.1, §11.2 and §11.4 whole; §11.6 to §11.8; §12.1, §12.4, §12.5; Appendix H; E.1 to E.12, E.16, E.17, E.20, E.22, E.24 to E.26, E.28.

**Not run:**
- §8.4's check process standing in for the kept process.
- A foreign process as target or receiver.
- The TLS sentences of E.18 (`alert_timeout`, the looks at close).
- A peer's `NotLoaded` for a module whose `on_load` fails.
- The two JSON blocks of `unchecked.txt`.

**Processes:** I started the bare node `n1/b` twice (pids 2502225 and 2534647) and stopped each with `ern stop --config-dir b`; each pid was checked gone, and no process of mine is left.

### Reader U, the guides: report on 35a12236

The guides came through the release's report changes almost untouched. No block and no quoted message in a guide or the tour shows a help line or a text that the diff changed, and everything I ran printed what the page says. The findings below are four stale or false statements, one of them in the report itself, and five matters of clarity.

All paths are under `clone/`.

#### Defects

**1. `report/toolchain.md` §11.5, the new sentence on `after` (line 598).** This is the report's, met while running the guide's `guide/language.md:943`.
- Quote: "An `after` that the parser refuses has a help line that gives the place of a `receive`'s `after` clause (§6.3)."
- Wrong: a `receive` with an `after` clause alone is refused by the parser at the `after`, and its help names `Clock.sleep`, as §6.3 says it does. The new sentence covers that case and is false for it. The guide's line 943 ("refused, naming `Clock.sleep`") holds.
- Shown by `receive { after 1000 -> None }` in a function `receiving Inbox`:
  ```
  aft1.ern:5:9: a `receive` takes a message
    | = help: to wait a time, write `Clock.sleep(1000)`
  ```
  The other refusals do give the place:
  - `} after 1000 -> None`, `A -> 1 after 10 -> 2` and `match x { 1 -> 2 | after 10 -> 3 }` print ``help: a `receive`'s `after` clause is its last, inside the braces: `| after 1000 -> ...` ``.
  - An `after` before a pattern clause prints `help: move it after the pattern clauses`.
- Fix: "An `after` that the parser refuses outside a `receive`'s clauses, or before another clause, has a help line …", leaving the `after` alone to §6.3.

**2. `guide/style.md:13`, the count of shape rules that bind a library.**
- Quote: "Nine of the shape rules bind a library outside the standard library too", then rules 1–5, 7, 9–11.
- Wrong: report Appendix E.0 says "The shape rules hold in every library; the admission rules in the standard library alone." All eleven hold, so rules 6 and 8 are left out. `style.md` is in `guide/` but is not one of the four guides my brief names.
- Shown by history: `git show 9f014258^:report/library.md` reads "Shape rules 1 to 5, 7 and 9 to 11 hold in a library outside the standard library too". Commit 9f014258 (2026-11-26) changed the report and the style guide kept the old count. Both stood so at v0.11.0.
- Fix: "The eleven shape rules bind a library outside the standard library too", with rules 6 and 8 in the list.

**3. `guide/language.md:3269` and `:592`, what a library is.**
- Quotes: "`--load-path dir` adds compiled modules from outside the tree, such as a library the program uses" and "report Appendix G lists the libraries there are."
- Wrong: Appendix G's new paragraph says "Any other library is a package (§11.9)". Line 592 now reads as if there were no others. Line 3269 teaches a second way to use a library beside §9.6's package, and line 2065 of the same guide gives `--load-path` to "the program's own compiled modules".
- Shown by history only: `git log -S'lists the libraries there are'` dates line 592 to 2026-10-08, before §11.9 existed (2026-11-11). Nothing to run.
- Fix, line 3269: "such as a build of the program's own modules made elsewhere; a library is a package (§9.6)". Line 592: "report Appendix G lists those on the load path, and any other is a package (§9.6)".

**4. `guide/language.md:957`, a citation.**
- Quote: "A field read or an operator on a message whose type nothing fixes is refused with the request to give the function its mailbox type, `receiving M` (report §11.5)."
- Wrong: the rule is §4.8's, now a paragraph of its own there. §11.5 does not hold it: `grep "takes the message"` finds it in `report/language.md` alone, at v0.11.0 as now. The statement itself holds.
- Shown by `fn f() = receive { m -> m.x + 1 }` and `m -> m + m`:
  ```
  the type whose field x is read is not determined in f
    | = help: give f its mailbox type, `receiving ...`, or match the message with a constructor's pattern
  the operand type of `+` is not determined in f
    | = help: give f its mailbox type, `receiving ...`
  ```
- Fix: cite report §4.8.

#### Clarity

**5. `guide/language.md:596`, the verb rule against the new near-name help (§11.5).**
- Quote: "`foldLeft` in place of `fold` where the container has an order".
- The rule sets a reader up to write `List.fold`, and the help does not answer that slip. The bar of 0.85 catches typos only.
- Shown by a build:
  - No help line: `List.fold`, `Map.foldLeft`, `List.mpa`, `List.length`, `Io.Eror`.
  - A near name: `List.foldleft`, `Io.Tiemout`, `Os.Comand`, `Tcp.SocketMsgs`.
- The host's `string:jaro_similarity` gives:

  | Written | Meant | Similarity |
  |---|---|---|
  | `fold` | `foldLeft` | 0.833 |
  | `Eror` | `Error` | 0.85 exactly, and the rule is "above" |
  | `mpa` | `map` | 0.556 |
  | `to_int` | `toInt` | 0.822 |

- A build with nothing near gets no help at all; `:browse` is the prompt's alone.
- Fix: the user's to weigh. Either "at or above 0.85", or one sentence in the guide's §2.9 that an unknown name's help names a near one and `:browse List` lists the rest.

**6. `tour/README.md:65-69`, `guide/why.md:157-165`, the sibling refusal has no help.**
- Quote: "Counter.count needs mailbox Counter.CounterMsg, and the mailbox here is String".
- Both pages hold as printed. The new `Process.run` help reaches only a caller that "receives nothing"; a caller with another mailbox, the tour's own first-chapter case, gets none, though the remedy is the same one `why.md:171` names.
- Shown at the prompt after `:load Counter`: `fn other() : Unit receiving String = Counter.count(0)` prints no help. `fn other2() : Unit = Counter.count(0)` prints ``help: give other2 its mailbox type, `receiving Counter.CounterMsg`, or run Counter.count in a process of its own with `Process.run` ``.
- Fix: the user's to decide whether the mismatch gets ``run Counter.count in a process of its own with `Process.run` `` too.

**7. `guide/deployment.md:115`, what standard error holds.**
- Quote: "Standard error is the node's: every fault, as …, and every line of section 7."
- The report's §11 now writes the host's reports of a failed `on_load`. They are several lines, in the host's own form, and in neither of the guide's two kinds.
- Shown by a foreign call into a module whose `on_load` returns `{error,no_nif}`. The block is written once at the program's start and once more at each call:
  ```
  2026-11-28T23:33:50.462Z =WARNING REPORT==== 29-Nov-2026::00:33:50.462037 ===
  The on_load function for module bad_helper returned:
  {error,no_nif}
  ```
- Fix: add "and what the host logs as a warning or worse, in the host's own words (report §11)".

**8. `guide/language.md:807`, one job taught three ways.**
- Quote: "sorted last first by a sort reversed, `List.reverse(List.sort(list))`, or by a wrapper type with a `compare` of its own".
- Line 805 gives a third way, a negated key. All three are descending order. Not run.
- Fix: name one as the form and the other as the exception, or raise it as a gap in the library.

**9. The `=` help after a field (§11.5), against `guide/language.md:363`.**
- `p.age = 2;` prints ``help: there is no assignment: `let` binds a name, and equality is written `==` ``. The form the guide's §2.4 teaches for that reader is `P(..p, age = 2)`, which the help does not name.
- Fix: after a selection, name the `..` update. The user's to weigh.

#### Where writing Ernest was harder

**10. Guessed names.** In about fifteen small programs the one friction was names from other languages: `List.first`, `List.length`, `List.head`, `List.append`, `Map.insert`, `String.concat`, `String.length`. Each was `unknown name` with no near name. At the prompt each got `:browse List lists List's names`, and in a build nothing. Nothing else needed a workaround.

#### Each changed sentence, and where a guide teaches it

Taught, and the place holds:

| Changed sentence | Guide places | What I ran |
|---|---|---|
| "For Ernest 0.12.0" | every shell banner in the guides and the tour says 0.12.0; none is left at 0.11.0 | the clone's own build prints `0.12.0-dev`, as a build that is no release does |
| §4.8, the operator's help | `language.md:704-713` | `a + b` names `a`; `g() + b` names `b`; `g() + g()` says "annotate the value where it is bound" |
| §4.8, the `receive` paragraph | `language.md:957` | holds; citation wrong (finding 4) |
| §6.5, a fault in `f`, and a resource's process as target | `language.md:1513`, `1522`, `1774`, `3232`; `faq.md:65` | a `0` through `halves` faults the target with `division by zero` and "the sender goes on"; a fault through `adapted(listener, f)` prints `the process of Tcp.listen faulted: no such message 1`, the `Down` is `Fault("no such message 1")` at site `Tcp.listen`, and `Tcp.accept` and `Tcp.port` then answer `Left(Io.Closed)` |
| E.18, the `Forever` forms on a socket a fault ends | `language.md:974-982`, `1776` | an acceptor waiting in `Tcp.acceptForever` faults `no such message 1, the fault of the callee Tcp.listen`; a later one `callee had ended` |
| E.0 rule 3, E.27's draw | `language.md:2612`, `2632`; `why.md:38`; `tour/README.md:525-540` | the tour's chapter 7 on two bare nodes: the first three computes all on the less busy node; after `Clock.sleep(6000)` both read 0.0 and four computes fell 2 and 2; `$Session1.below` answers `Io.NotLoaded` and the block's local runs, as the page says |
| §11.5, the near name, `:browse`, `:load` | `language.md:605`, `3307` | at the prompt `List.zzzqqq` gives `:browse List lists List's names`; `Counter.count` before a load gives `:load Counter puts it in scope`; `Counter.cuont` gives the near name |
| §11.5, the block that discards | `language.md:73`, `88`, `290`, `1057-1060`, `1616-1619` write exactly that block | `List.forEach([1, 2], fn(x) = Map.put(...))` prints ``help: `{ let _ = ...; Unit }` discards the value on purpose`` |
| §11.5, `Process.run` | `language.md:957`, `1041`, `1363` | `skip` (mailbox not known) gets `receiving e` alone, as the guide's quote implies; `count` gets the `Process.run` help |
| §11.5, `=` | `language.md:246`, `344` | `x = 6;` and `greet(name = "a")` print the two helps |
| §11.5, `after` | `language.md:937`, `943` | holds (finding 1) |
| §11.5, `import` | `language.md:2077` | `import List` at the top and in a block print ``there is no `import` `` |
| §11.5, `->` | `language.md:344`; `faq.md:137-139` | `fn double(value : Int) -> Int =` names `: T`; `fn(x) -> …` names `=` |
| Appendix G's opening | `language.md:592`, `2071`, `2832`, `3123`, `3269` | 592 and 3269 are finding 3; 2071's refusal prints as quoted, with `ern build:` before it |

No guide teaches these, a line each:
- §6.5: a monitor `f` makes ends with the process kept for the address.
- §6.5: a fault given the process kept for the address is met at its next wait in `f`, and is then the target's.
- §7.3: a fault the kept process meets ends the address's target.
- §8.4: a bad foreign message to a resource's process ends it as a fault in `f` does.
- E.15: a fault a wrap met reaches a `Clock.sleep`.
- E.18: `ipAddress` answers `None` for a decimal number with a leading zero.
- E.18: the host closes a TLS connection at once after a fatal alert of its own.
- E.18: a socket and a listener live "until a fault ends it", and `close` answers at once after one.
- E.18: when the far end reads a TLS close, a millisecond to a second after the end.
- E.23: a program is killed when a fault ends its process; "however it ended".
- Appendix G: the three reasons a library is listed, and `Http` by name.
- G.11: `target` reads an authority as written; `filePath` places a path whatever the scheme and authority.
- §11: the host's reports of a failed `on_load` are written (finding 7).
- §11.5: the near name and its bar; the operator's right operand; the three parser helps as help lines.
- §12.3: the two new causes. Both print as the report writes them: `bad_helper's on_load function failed` and `the host cannot load torn_helper.beam`.

#### Kept for a reason a later rule removed

- `guide/style.md:13`, "Nine of the shape rules": the report's count until 9f014258 (finding 2).
- `guide/language.md:592`, "the libraries there are": written before packages (finding 3).
- `guide/language.md:3269`, a library by `--load-path`: the way before §11.9. I could not date it; the oldest commit `git log -S` finds is a sweep over all the guides.
- `guide/language.md:957`, "(report §11.5)": a pointer to a section that has not held the rule since at least v0.11.0.

#### What I read and ran, and what I did not

- **Read whole:** `guide/language.md`, `why.md`, `faq.md`, `deployment.md`, `style.md`, `guide/README.md`, `tour/README.md`; `diffs/report.diff`, `diffs/guides.diff`; `listings/citations.txt`, `terms.txt`, `unchecked.txt`.
- **Read of the report:** §2.4, §4.2, §4.8, §5.2–5.4, §6.3, §6.5, §7.3, §7.4, §11.5, part of §11.2.16, §12.8, Appendix E.0, E.24, E.27 and Appendix G's opening. The rest only through the diff and greps.
- **Ran:** about sixty small programs and six piped shell sessions in `scratch/U`.
  - Every new help line.
  - The inline messages at `language.md:391`, `957`, `2071`, `2075`, `2119-2127`, `3277`, `3489`, `3507`, `3515`, `faq.md:79`, `why.md:182` and `tour/README.md:523`. All print as quoted.
  - The unchecked `ern config` block at `language.md:2487-2513`, which writes the file shown.
  - The tour's chapters 1 and 7.
  - `listings/unchecked.txt`'s other guide blocks are fragments, a systemd unit and configuration with placeholders, and I ran none of them.
- **Stopped:** the two bare nodes (ports 28741 and 28742, pids 2510242 and 2510244) with `ern stop`; `ps` shows neither and nothing else of mine. The clone is unchanged.
- **Not read:** `src/stdlib/` and `src/libs/` sources (I ran `ern` instead), the root `README.md` beyond its hunk in the diff, `CHANGES.md`, the other diffs and listings, `docs/`.
- **Not run:** no `make` target, so the 201 checked guide blocks and 23 tour blocks were not re-run beyond the samples above. The two-node cases of §6.5 (the process kept for an address), TLS, and `Http` were not run, since no guide shows them.

### Reader N, the newcomer: report on commit 35a12236

Paths: `CLONE` is `clone`, `S` is `scratch/N`. Every command below was run by me with `CLONE/bin/ern`. Line numbers are of the files at this commit.

Overall: the guide taught enough. Five of my seven modules compiled at the first build, and I made two real mistakes in 805 lines. The two defects below I found by probing what the guide left open.

#### Defects

**1. A member declared without `export` is "not defined" to another module, and the help points the wrong way.**
- Place: the compiler's messages; guide §2.5 line 439, §7.1 line 2077, §7.2 line 2135.
- Quote: `fn Rank.compare(Rank(left), Rank(right)) : Ordering =` (guide line 439, no `export`); "The constructors of an exported type are exported with it" (line 2077, which says nothing of members).
- Wrong: the guide never shows an operator member whole and never says a member needs `export`. A reader who copies §2.5's form into a program of two modules is told the type has no `compare`, and is advised to wrap their own type in "a type of your own". A private function gets the right message (`Shop.Order.secret is a function Shop.Order keeps private`, help `export fn secret`); a private member does not.
- Shown: `S/probes4/m` (`money.ern` with `fn Money.+` and `fn Money.compare`, both without `export`; `main.ern` uses `+` and `<`). `ern build --build-root build .` prints:
  ```

  main.ern:2:43: `+` is not defined on Money.Money
  main.ern:3:24: `<` needs Money.Money.compare, and Money.Money has no compare
    | = help: hold it in a type of your own that declares `compare`
  ```
  With `export fn Money.+` and `export fn Money.compare` it builds and prints `3` and `true`.
- Fix: say "Money.+ is a member Money keeps private; `export fn Money.+` exports it", and give §7.2 one sentence and one whole `export fn T.+` declaration.

**2. An abstract value is shown as `<abstract>` outside its module, so a failed `Test.equal` there says nothing, and the guide says otherwise.**
- Place: guide §1.1 line 124, §7.1 line 2083, §7.2 (silent).
- Quote: "`Io.show(x)` is the text it prints, any value as its source would write it"; "each value as `Io.show` writes it".
- Wrong: outside the type's module `Io.show`, `Io.debug`, the shell and `Test.equal` all write `<abstract>`. A failing test cannot tell its two values apart. The guide never mentions `<abstract>`.
- Shown: `S/probes4` (`money.ern`, `main.ern`). `ern build --build-root build . && ern test build` prints:
  ```
  outside the module: failed: expected <abstract>, got <abstract>
  inside the module: failed: expected Money.Money(7), got Money.Money(6), differing at character 13
  ```

  and `ern run build/main.erc` prints `Money.Money(5)`, `<abstract>`, `Some(<abstract>)`. In the shell on my program, `Bank.Branch.transfer(branch, "bo", "ann", 9999)` answered `Left(Bank.Ledger.Overdrawn(account = "bo", available = <abstract>))`.
- Fix: one sentence in §7.2 (an abstract value shows as `<abstract>` outside its module; a test there compares through the module's functions), and correct line 124's "any value".

#### Matters of clarity

**3. The README opens its purpose on what Erlang lacks.**
- Place: `README.md` lines 13, 16, 18.
- Quote: "It exists for two things Erlang does not quite give"; "A module is not held to two versions"; "and not, as in Erlang, a message that sits in the mailbox forever".
- Wrong: a reader who does not know Erlang learns what Ernest is by subtraction. "Not held to two versions" answers a limit they never knew.
- Fix: state each of the three as what Ernest does, and put Erlang's contrast after it.

**4. The README's first transcript is said to be racy in the next paragraph.**
- Place: `README.md` line 51.
- Quote: "so the `Get` may reach `foo` before the `Inc` and answer `Some(0)`".
- Wrong: the showcase prints `Some(5)` and then says it may print something else. That put me off more than anything else on the page.
- Shown: I ran the session on two nodes (`S/readme`, `foo` on 127.0.0.1:48731, stopped with `ern stop`); it printed `Some(5)` twice.
- Fix: send and call in one input, or use a call for the `Inc`, so the README's first result is one the language promises.

**5. The README's session cannot be reproduced from the README, and "four more commands" counts forms.**
- Place: `README.md` line 123.
- Quote: "Two nodes on one machine take four more commands".
- Wrong: the four are flag names, not lines. I needed six lines (two `ern config`, two `--peer-dir`, `ern run --config-dir foo`, `ern stop`) and took them from guide §8.1. The README also never says the counter is saved as `counter.ern` where the shell starts.
- Fix: print the six lines.

**6. The README leans on words of Erlang's and Gleam's it never explains.**
- Place: `README.md` lines 51, 55, 78.
- Quote: "no shared secret, no epmd, no mesh"; "`process.receive(subject, 1000)` compiles wherever a subject is in hand"; "without OTP's behaviors".
- Wrong: `epmd`, a Gleam `Subject` and OTP's behaviors are assumed. `Right` (line 51) and "node" (line 15) are used with no gloss either.
- Fix: gloss each in three words or move the Gleam paragraph wholly to `why.md`, where it already stands.

**7. The README warns about `restarting` before it has said what that is.**
- Place: `README.md` line 67.
- Quote: "The counter is not one that restarts at a fault: a process that does is back on its old loop at its next fault".
- Wrong: nothing before it mentions a restart. I was lost.
- Fix: drop the sentence here; `why.md` line 49 carries it.

**8. "Where it stands" tells too little to go on.**
- Place: `README.md` line 93.
- Quote: "Young: the releases page names the latest".
- Wrong: no version, nothing of what is missing or who it is for. `ern --version` prints `0.12.0-dev` at this commit while every transcript prints `0.12.0` (a release step, noted only).
- Fix: name the release and two lines of what a user should not yet expect.

**9. Predictable first mistakes get no help, or a help beside the point.** Each run in `S/probes`:

| File | What I wrote | Message | Help told the fix? |
|---|---|---|---|
| `p10.ern` | `Tally(made : 0, refused : 0)` | ``expected `,` or `)` instead of `:` `` | none; wants "a field's value is `made = 0`" |
| `p24.ern` | `let pair = (1, "a")` | ``expected `)` instead of `,` `` | none; wants "a tuple is `#(1, "a")`" |
| `p6.ern` | `Address.call(server, Hold(amount = 1), 100)` | `missing field reply` | none; wants `fn(reply) = Hold(amount = 1, =reply)` |
| `q3.ern` | `reply(n)` | `reply is not a function; it has type Reply(Int)` | none; wants `answer(reply, n)` |
| `q3.ern` | `Address.call(worker, Get)` | `Address.call takes 3 arguments, not 2` | help speaks of partial application; the missing argument is the time |
| `p20.ern` | `then return 0` | ``the integer `0` cannot follow an expression`` | help speaks of calls; does not say there is no `return` |
| `r1.ern` | `Put(key, value) ->` for `Put(key : String, value : Int)` | `a constructor has exactly one positional field` | help writes `Put(x = ..., y = ...)`, not the fields' names |

The ones that told the fix: `if` without `else`, `<>` with an `Int`, a dropped `spawn`, a block ending in `let`, a trailing `;`, `receive` without `receiving`, a call in a `receive` guard, `x = x + 1`, `"a" + "b"`, partial application, `==` on addresses, `import`, a private function, an over-long name, a near name (`pars`), `Test` as a module's name, a missing `match` case.
- Fix: a help line for each of the seven.

**10. §1.3 relies on eight forms that §2 and §3 teach.**
- Place: guide lines 157 to 220.
- Quote: "The forms the program uses are §2's, each pointed at beneath it".
- Wrong: `match`, blocks, lambdas, `<>`, `Optional`, `Either`, field reads, `..` update and tuples all appear in the second section of the guide. It is the first place I was lost.
- Fix: keep `Os.arguments`, `Io.readLine` and `Os.exit` here, and move `Os.run` and `Os.Command(..)` after §2.

**11. Numbered principles and rules are cited from lists the reader never sees.**
- Place: guide lines 93, 592, 1530, 2081, 3481; `why.md` line 399; `faq.md` line 75.
- Quote: "principle 3"; "admission rule 2"; "shape rule 8"; "shape rule 6"; "the five principles of report §0"; "principle 5".
- Wrong: counts given without what they count. Line 11 says nothing of the report needs reading first.
- Fix: name the principle or rule in words where it is cited, and list the five principles once in §11.

**12. The guide points into the report 228 times on 186 lines, and some sentences are only the pointer.**
- Place: counted with `/usr/bin/grep -o 'report §\|report Appendix\|Report §' guide/language.md | wc -l`.
- Quote: "The other corners are report §5.7's" (line 586); "Report §8.6 gives the exact condition" (line 1413).
- Wrong: read alone, as line 11 invites, each is a door I was told I would not need.
- Fix: drop the pointers a first reading does not need, or gather them at each section's end.

**13. "The report" means two things within sixty lines.**
- Place: guide line 1419 against line 1361.
- Quote: "Beneath the trace the report lists the other processes left waiting".
- Wrong: at 1419 it is `ern run`'s fault report; at 1361 ("the report gives it no order") it is the language report.
- Fix: "the fault lists", as `why.md` line 246 says.

**14. The guide calls `Code.running` a "form" and the tool calls it "a primitive".**
- Place: guide line 2905.
- Quote: "a *form*, a call the compiler reads by a rule of its own"; "``a primitive: called where it is named``".
- Wrong: two words for one thing in one paragraph, and "form" is used 35 times in its plain sense elsewhere.
- Shown: `:type Code.running` prints `a primitive: called where it is named; a is the name of a top-level `fn` and m its mailbox type`.
- Fix: one word in both.

**15. Places where I was lost.**
- Line 686: "at a `{` that opens no part of the body". I cannot picture the case. Fix: an example.
- Line 719: "`let empty = fresh()`, `fresh` a function of the program's that answers `Stack([])`, a `Stack(a)` of a type `Stack` the program declares". Fix: show the three lines of code.
- Line 780: "One that stands as a function type's effect is none ... One that stands as a type argument is `Never`". Fix: mark as a corner; I wrote 805 lines without it.
- Line 860: the exception for `fn stop() = kill(Process.fromAddress(self()))`, which uses `kill` and `Process.fromAddress` before §5. Fix: move to §5.3.
- Lines 1513 to 1528: whose `self()` an adapted address's function sees, in three cases. Fix: mark as a corner.
- Line 1737: "Each cause is stated with its rule, in the section report §7.4 names for it, a library function's in its own section". Fix: delete; it describes the report.
- Line 1776: "`, the fault of the callee` and the site, or, where the callee is a process of another node, whose site is empty here, its peer". Fix: show the two lines as output.
- Line 592: "makes a published specification a library's and no module's vocabulary". Fix: say "JSON, HTTP and regular expressions are libraries, not the standard library".
- Line 2481: "a node reads every compiled file under its program's root and refuses §7.1's `build/` beneath it". See 20.

**16. Words and code relied on before the text says what they are.**
- Line 157: "top-level binding", defined at line 296, with no pointer.
- Line 149: "faults there", one paragraph before line 151 defines a fault.
- Lines 1041 to 1073 (§4.5, `gather.ern`): `Process.run`, `Reason` and `fault`, taught in §5.2 and §6.3. The hardest example of the first half stands before its parts.
- Line 1470: `Clock.alarm`, explained at line 1530.
- Line 2612: "An attached shell's own node", explained at line 3286.
- Line 2065: "the source root", defined at line 2069.
- Line 3268: "an interface it depends on"; the guide never says what an interface is.
- Line 1974: "which the module keeps abstract", before §7.2.
- `why.md` line 17: "`sys` is ..."; `faq.md` line 107: "The cookie a node's command line carries".
- Fix: a pointer or a three-word gloss at each.

**17. What I wanted and could not find.**
- A whole operator member, `export fn Money.+(...)`, and whether it is exported (see 1). I guessed, and it built.
- How to run one test. `ern test --help` has no option for it.
- A list of the toolchain's libraries. `:browse` alone lists only modules in scope; `:browse Json` says `no module Json is in scope; :load Json puts it in scope`, which works once you know the name.
- A way to tell apart processes spawned at one site. `:processes` printed `Bank.Branch.open:26 receiving 4152 bytes` twice for two accounts, and every account's fault names the same site.
- A way to mark a fault as expected in a test of a restarted process. `Test.faults` covers a function, not a spawned process, so each expected restart writes two lines among the test's output.
- A path for a first reading. The guide is 36,940 words, §8 is 8,973 of them, and only §8.2 says what may wait.
- Fix: a sentence for each in §7.1, §7.2 or §9.

**18. `why.md` and the README count the claims differently, and "three forms" names two sets.**
- Place: `why.md` line 3 ("in seven claims") against `README.md` lines 69 to 76 (six bullets under "What Ernest adds, which Why Ernest argues"); `why.md` line 308 ("Three forms": abstract type, requirement, operations record) against guide line 2180 ("three forms": requirement, operations record, record of closures).
- Fix: add *Little else* to the README's list; say "these three" differently in one of the two.

**19. The guide names `adapted`'s function `convert`, and the library names it `wrap`.**
- Place: guide line 1434, against `:doc adapted`, which prints `adapted(target : Address(b), wrap : (a) -> b)`. Line 1513 then sets "a wrap" apart from this function.
- Fix: one name.

**20. §7.1 teaches `--build-root build .`, and a node refuses a module run from above that `build`.**
- Place: guide line 2044 against line 2481.
- Shown: `S/nodeprobe`: `ern build square.ern` then `ern run --config-dir nodea square.erc` prints `ern run: build/bank/account.erc holds Bank.Account, not Build.Bank.Account; remove it, or keep a build root outside the program's root`. `ern run --config-dir nodea build/main.erc` runs. The message is good; the guide's clause is buried.
- Fix: give line 2481's clause its own sentence with the message.

**21. `:browse Prelude` lists `Io.show`, which the guide's account of the prelude does not cover.**
- Place: guide line 594 ("The names every module may use without a module's name before them"; "Two of its functions stand under its type `Address`").
- Shown: `:browse Prelude` prints `Io.show(value : a) : String needs a.show` among the prelude's functions; `:browse Io` prints it too.
- Fix: say so at line 594, or list it under `Io` alone.

**22. `ern doc` and `:browse` write an unnamed parameter two ways.**
- Shown: `ern doc bank/money.ern` prints `Bank.Money.toCents(_ : Money) : Int`; `:browse Bank.Money` prints `Bank.Money.toCents(Bank.Money.Money) : Int`. A member with pattern parameters is `_ + _ : Money`.
- Fix: one form.

#### Where the language made the program harder

**23. No text formatting.** One report line took nine `<>` and four `Int.toString`, and `ern format` lays it on eleven lines (`S/bank/main.ern` lines 36 to 44). `"total: {total}"` prints as written (`S/probes/r2.ern`). I expected interpolation or a `String.format`.

**24. The request lambda at every call.** `Address.call(a, fn(reply) = Ctor(x = ..., =reply), ms)` stands at 16 of my 26 call sites. A request with named fields always needs it. A form repeated at site after site.

**25. "Run this in a process and send me how it ended" has no helper.** `let _ = spawn(fn() = send(me, Wrap(Process.run(fn() = work()))))` and then a bare `Unit`. I wrote it three times; the guide writes it three times (§4.5, §5.6, §8.1). Formatted it is an eleven-line staircase to column 70 (`main.ern` lines 21 to 32). It belongs in the library.

**26. `let _ = spawn(...); Unit`.** A dropped address needs `let _ =`, and a block cannot end in a `let`, so a `Unit` line follows. 14 `let _ =` in 805 lines.

**27. An answer that is an `Optional` arrives as `Optional(Optional(a))`.** There is no `Optional.flatten` and no identity function; I wrote `Optional.andThen(x, fn(known) = known)` and three-way matches (`bank/account.ern` `read`, `bank/branch.ern` `balance`).

**28. An abstract value cannot be shown outside its module (defect 2).** I gave `Bank.Branch` an API in cents so that its tests' failures would read.

**29. No type alias.** `Address(Ledger.Msg)` stands 8 times and `Either(Ledger.Refusal, ...)` 6 times in signatures.

**30. A module's constructor silently hides the prelude's.** My `Left` (mistake A below) was accepted at its declaration and refused at two uses.

**31. A correct whole name is an error.** `Shop.Order.parse` inside `shop/cart.ern` is refused (`is written longer than its shortest resolving form`, help `write Order.parse`). Code moved between `main.ern` and `bank/branch.ern` must be requalified, and an exported declaration's doc example writes whole names beside code that writes short ones. The help gives the fix each time.

**32. `self()` in a spawned lambda is the child's, and compiles.** `spawn(fn() = work(self()))` builds and then faults `Q5.main faulted: deadlock` (`S/probes/q5.ern`). The guide warns in one clause (line 856); the compiler cannot.

**33. One-armed `if`.** `if left % 7 == 0 then corrupt(branch, from) else Unit;`.

#### Names I could not have predicted

- `Io.show`, `Io.debug`: `show` does no I/O. Expected `show(x)` in the prelude beside `compare`, since the requirement is `needs a.show`.
- `monitorService`: it watches any process restarted in place; §6.5's own example uses it on a local `spawn`, no service. Expected `monitorRestarts`. "Service" has four senses in the guide (§6.5, §8.2's `Peer.Service`, a service monitor, §9.5's, which line 3329 must disclaim).
- `Process.fromAddress`, `Process.fromReply`: by §2.9's own rule ("its argument's module's `toX`") I expected `Address.toProcess`.
- `Address.call` beside bare `send`, `self`, `adapted`: expected `call`, or `Address.send`. `adapted` itself: expected `Address.adapt`.
- `Process.run`: runs in a new process and waits. `Os.run` runs a host program. Expected `Process.await`.
- `Test.faults`: reads as a noun, as `:faults` and `Process.subscribeFaults` use it. Expected `Test.expectFault`. `Test.until`: expected `Test.eventually`.
- `Either`, `Left`, `Right`: expected `Result`, `Ok`, `Error`. `Left` is an English word I wanted for my own message.
- `Map.update`: it always stores. Expected `Map.upsert`; from `update` I expected "change where present".
- `Supervisor.group`, `Supervisor.child`: each answers a function to spawn. Expected `Supervisor.start` answering an address.
- `Down`: expected `Ended`.

#### The mistakes I made, with their messages

- **A.** `type MainMsg = Left(customer : Int, tally : Either(Reason, Tally))`. Message at two later uses: `main.ern:31:37: Left has named fields`, label `Left here is this module's constructor, and the prelude's is Prelude.Left`, help ``write `Left(customer = ..., tally = ...)` ``. The label told me the cause. The help did not fit: I wanted the prelude's. I renamed mine.
- **B.** A test sent `Corrupt` twice in a row to exceed a restart limit. `past its restart limit ...: failed: expected Some([]), got Some(["ann", "bo"]), differing at character 7`. The restart had emptied the mailbox, as §6.5 says. The message showed the effect; the guide's sentence gave the cause.
- **C.** `ern build --build-root X examples/hello.ern` then `ern run X/hello.erc`: `ern run: .../hello.erc: no such file or directory`. The file was `X/examples/hello.erc`. Correct, with no hint.

#### Kept for an earlier reason (candidates; I could not show their history)

- Guide §1.4 (50 words), §9.4 (39), §9.5 (67) and §11 (37): each is a section that only points elsewhere.
- `Io.show` listed under both `:browse Prelude` and `:browse Io` (21).
- `README.md` lines 55 to 65 and `why.md` lines 141 to 165: the same refused program and Gleam paragraph twice.

#### The program

- Path: `S/bank`. 805 lines in 7 modules: `Main` (104), `Bank.Money` (84), `Bank.Ledger` (161), `Bank.Account` (125), `Bank.Teller` (110), `Bank.Auditor` (74), `Bank.Branch` (147).
- What it does: a bank. A ledger process holds the balances and posts transfers. Each account is a process under one `Supervisor` group that holds amounts for undecided transfers and reads its balance from the ledger at each start. A teller, reached by an adapted address, numbers each transfer, runs it in a process of its own (hold, post, tell both accounts), and watches the accounts with `monitorService`. An auditor checks the ledger's total at each tick of its alarm. `main` runs four customers at once, 50 random transfers each.
- The fault on purpose: every seventh transfer first sends its paying account `Corrupt`, which faults it. The account restarts in place, loses its holds, and reads the ledger again. A test also drives the group past its restart limit and checks that the teller strikes the dead accounts.
- Built: `ern build --build-root build .`, status 0. `ern format --check .`, status 0.
- Tests: `ern test build`, `23 cases, 0 failed`, status 0, three runs.
- Ran: `ern run build/main.erc`, status 0, three runs; each ended `total  400.00, as it opened`, `restarts the teller was told of: Some(24)` (25 in earlier runs), `the auditor found 0 breaches`.
- Nothing I started is left running: the one node (`foo`, `S/readme`) was ended with `ern stop`, and I checked for processes under `S` afterwards. The clone's `git status` is clean.

#### What I read and what I did not

Read: both briefs; `CLONE/README.md`; `CLONE/guide/language.md` whole; `CLONE/guide/why.md`; `CLONE/guide/faq.md`; `listings/lengths.txt` and `listings/terms.txt`; what `ern` showed me (`--help`, messages, `:help`, `:browse`, `:doc`, `:type`, `:keys`, `ern doc` on my own modules). I did exercises §1.5, §2.11, §3.6, §6.7, §7.4(c) and the message of §8.9 at the tool, and the others on paper against §12.

Not read: the report, the tour, the deployment and style guides, the log, the plan, any proposal, the toolchain's code, the library's sources, `examples/` (I built `examples/hello.ern` into my scratch directory as the README says, without opening it), any other reader's brief, list or directory. I ran no `make` target, so `man ern` and the installed layout are untested. I did not try the Emacs mode, packages (§9.6), foreign code (§8.5, §8.6), sockets, or the shell at a real terminal (keys, completion, `Shift-Tab`); every shell session was piped.

### Reader L, the Erlang programmer: report on commit 35a12236

Every session of the tour's eight chapters, typed at five terminals with `CLONE/bin/ern`, printed what the page prints, apart from the run's own numbers and `0.12.0-dev` in the shell's first line. Every program and session of `guide/why.md` did too. I found two defects, both in the tour, and eleven matters of clarity.

#### Defects

**1. The tour's fix does not reach a counter started after it.**
- Place: `tour/8/counter.ern:13`, and `tour/README.md` §8, lines 546 and 634.
- Quote: "The new loop, written beside the old one, passes a bad amount over; `move` moves every counter of its node".
- Wrong: in the final program `start` still spawns `count`, the unfixed loop. A counter started after the move runs the bug, and the page never says so. An Erlang reader checks this first, because on Erlang a new spawn runs the new code.
- Shown, in a fresh directory with `tour/8/*.ern`:
  ```
  > :load Counter
  > let first = Counter.start()
  > Counter.move()
  > let second = Counter.start()
  > Code.running(Counter.count)
  [<address.205>] : List(Address(Counter.CounterMsg))
  > Counter.apply(second, "inc apples -1")
  "ok" : String
  the process of Counter.start:13 faulted: a negative amount
      Counter.handle:24
      Counter.count:17
  > Counter.apply(second, "report")

  "no answer" : String
  ```
- Fix: `start` in `tour/8` spawns `countGuarded`, with one sentence in chapter 8 saying so.

**2. A wrong section in chapter 1.**
- Place: `tour/README.md:72`.
- Quote: "`Some(5)`, where `None` would be an answer that did not come (§4.4)".
- Wrong: the guide's §4.4 is *Selective receive and `after`* and says nothing of `Address.call`. The rule is §4.5's ("The call returns `Some(v)` for an answer and `None` for none", `guide/language.md:971`). The citation is also the only one on the page without "the guide's".
- Shown: `sed -n 923,975p guide/language.md`.
- Fix: "(the guide's §4.5)".

#### Matters of clarity

**3. Guide §10 gives no Erlang spelling, and the compiler's help covers few of them.**
- Place: `guide/language.md` §10, lines 3435 to 3477.
- Quote: "What an Erlang programmer knows mostly carries over."
- Wrong: §10 maps meanings and no spellings, so the reader learns them from the compiler. All inputs below were typed at `ern shell` or built with `ern build`.

| Typed | Message | Did the help give the fix? |
|---|---|---|
| `counter ! Counter.Inc(5)` | expected end of input instead of `!` | no help |
| `Counter:count(0)`, `io:format(...)` | expected end of input instead of `:` | no help |
| `send(counter, Counter.Inc(5)).` | expected end of input instead of `.` | no help |
| `send(counter, {inc, 5})` | expected `;` or `}` instead of `,` | no help |
| `spawn(fun() -> ... end)` | expected `,` or `)` instead of `->` | no help |
| `let Total = 5`, `fn count(Total : Int)` | unknown constructor Total | no help |
| `;` between two `receive` clauses | expected `}` instead of `;` | no help |
| a clause body of two statements without braces | expected `}` instead of `;` | no help |
| `%% a comment` | expected an expression instead of `%` | no help |
| `total /= 6` | expected an expression instead of `=` | no help |
| `#{a => 1}` | illegal character `#` | no help |
| `spawn(Counter.count(0))` | expected () -> Unit receiving n, found Unit | no help |
| `Io.println(total)` | expected String, found Int | no help |
| `Adress.call(...)` | no module Adress under the source root or on the load path | no help |
| `quit`, `exit`, `q().`, `halt().` | unknown name quit, or expected end of input instead of `.` | no; none names `:quit` |
| `case total of 5 -> 1 end` | the name `total` cannot follow an expression | misleading: "a call is written `f(x)`, and statements are separated by `;`" |
| `not true`, `true andalso false`, `5 div 2`, `5 rem 2`, `catch 1/0`, `try ...` | ... cannot follow an expression | the same misleading help |
| `X = 5`, `total =:= 6` | expected end of input instead of `=` | yes: "`let` binds a name, and equality is written `==`" |
| `"a" ++ "b"` | expected an expression instead of `+` | yes: "write `<>` to concatenate" |
| `fn() -> ...` | a function's body follows `=`, not `->` | yes |
| `after` outside the braces | expected `}` instead of the reserved word `after` | yes |
| `send(counter, Inc(5))` | unknown constructor Inc | yes: "write `Counter.Inc`" |
| `Address.cal(...)`, `Counter.Incr(5)` | unknown name / unknown constructor | yes, the nearest name |
| `Process.info(counter)`, `List.length(...)` | unknown name | yes, `:browse` |
| `Address.call(counter, Counter.Get)` | takes 3 arguments, not 2 | yes |
| a call's `Optional` dropped in a block | this statement's value is discarded | yes: `let _ = ...` |

- Fix: §10 gains one item of spellings (`!` is `send`, `M:f` is `M.f`, no closing `.`, `{a, b}` is `#(a, b)`, `fun ... end` is `fn(x) = ...`, `case` is `match`, a variable is lowercase, `%` is `//`, `/=` is `!=`). The help "a call is written `f(x)`" is not given for `case`, `not`, `andalso`, `div`, `rem`, `catch` and `try`.

**4. An input that waits says nothing, and the tour does not name the way out.**
- Place: `tour/README.md` §1, lines 65 to 76.
- Quote: "`:quit` ends the shell."
- Wrong: the page shows `fn other() ... = Counter.count(0)` refused, so the reader tries the bare call. The shell then waits with no word, and every line typed meanwhile is held and run later.
- Shown: `> Counter.count(0)` printed nothing; five lines I typed after it sat unanswered. C-c printed `Killed, waiting in Counter.count:4` and the held lines then ran. `receive { x -> x }` did the same, with `Killed, waiting in $Session1.input 32:1`.
- Fix: one sentence in chapter 1: an input that waits is ended with C-c, which says where it waited.

**5. The README's price of kept versions has no size and no pointer.**
- Place: `README.md:16`.
- Quote: "The price is that every version is kept for the node's life."
- Wrong: this is the Erlang operator's first question, and the answer exists only in the deployment guide's §4.2 (the host's four limits, the line at four fifths, "about 260 such days").
- Shown: four versions of `Counter.count` ran side by side in one shell and answered `Some(1)`, `Some(2)`, `Some(3)`, `Some(4)`, so the bullet's claim holds; only its cost is unanswered.
- Fix: end the bullet with "([the deployment guide](guide/deployment.md)'s §4.2 says what that costs and when a node is restarted)".

**6. The cost of the deadlock count has no figure.**
- Place: `guide/why.md:304`.
- Quote: "`make bench`, in a checkout of the repository, measures a spawn and a monitor so counted against the host's own."
- Wrong: a hurried reader will not run `make bench` to learn whether a spawn costs double.
- Shown: 200,000 spawns, each sending one message back to `main`. Ernest took 3.9 to 4.4 s; the same program in Erlang took 5.1 to 5.5 s, and 3.0 s with `+S 1`. The machine was shared, so I trust only the sign: no multiple was visible.
- Fix: state the measured ratio with its machine and date, as the deployment guide's §4.1 does for a crossing spawn.

**7. `ern stop` is called orderly, and the stopped node's terminal says `Terminated`.**
- Place: `tour/README.md:638` and `:655`.
- Quote: "`ern stop` ends a node in order, and each shell connected to it is told."
- Wrong: the page gives the attached shell's and `a`'s lines but not `foo`'s. The terminal says `Terminated` with status 143, which reads as a kill. The deployment guide's §1.4 explains it; the tour does not point there.
- Shown: after `ern stop --config-dir foo` (status 0), `foo`'s terminal ended with `Terminated`, and `echo $?` gave 143. `bar` did the same.
- Fix: one clause: "`foo`'s own terminal says `Terminated`, the shell's word for the signal the node exits by (the deployment guide's §1.4)".

**8. "Bounded as Erlang's are" reads as a fixed width.**
- Place: `guide/language.md:3447`.
- Quote: "Integers are exact, and bounded as Erlang's are."
- Wrong: an Erlang programmer holds Erlang's integers to be unbounded, so "bounded" reads as 64 bits. The guide's own §2.1 says "of arbitrary precision" (line 250).
- Shown: `1267650600228229401496703205376 * 1267650600228229401496703205376` answered `1606938044258990275541962092341162602522202993782792835301376 : Int`, and `9223372036854775807 + 1` answered `9223372036854775808`.
- Fix: "Integers are of arbitrary precision, as Erlang's are."

**9. A checkout names itself `0.12.0-dev`, and the README does not say what follows.**
- Place: `README.md:99-106` and `:125`.
- Quote: "Without installing, the checkout's `bin/ern` runs in place."
- Wrong: every page prints `Ernest 0.12.0, session 1.`, while a clone prints `Ernest 0.12.0-dev, session 1.`. The deployment guide's §2.2 says two development builds connect "only where they are the same build", so two machines cloned a day apart refuse each other. The README's install path is the clone.
- Shown: `CLONE/bin/ern --version` printed `ern 0.12.0-dev`. I did not show the refusal, having one build.
- Fix: one sentence under *Installing*: a clone that is no release names itself `-dev` and connects only to the same build; nodes on several machines take a release archive.

**10. The README says the tour's chapter 2 makes two directories.**
- Place: `README.md:51`.
- Quote: "chapter 2 makes the two directories and starts `foo`."
- Wrong: chapter 2 makes three (`a`, `foo`, `bar`) with seven commands and starts two nodes.
- Fix: "chapter 2 makes the directories and starts `foo`".

**11. The tour's intro asks three hours and five terminals of a reader in a hurry.**
- Place: `tour/README.md:15`.
- Quote: "An hour to read, and about three to do along".
- Wrong: nothing exactly; this is where I would close the page. Copying each chapter's files as line 17 says, the eight chapters took far less.
- Fix: say that with the files copied the sessions alone are short, or name chapters 1, 2 and 8 as the short path.

**12. A fault's trace at the prompt names a host frame, and one line twice. I could not judge this one.**
- Place: met while straying in chapter 7.
- Shown: `Peer.compute("foo", fn() = 1 / 0, 5000)` printed
  ```
  fault: division by zero, on the peer foo
      erlang:'div'/2
      $Session1.input 66:1
      $Session1.input 66:1
  ```
  and a bare `1 / 0` printed `erlang:'div'/2` over one input line.
- No page I was given says what a trace's frames are, so I cannot call it wrong.
- Fix: none proposed.

**13. A sample is unchecked and in an order the tool does not write.**
- Place: `guide/why.md:190-202`, which `listings/unchecked.txt` lists.
- Wrong: its peer has `name`, `public-key`, `network-address`; `ern config` writes `name`, `network-address`, `public-key`, as the tour's block does.
- Shown: the sample is valid. With `listen` changed to `127.0.0.1:8754`, a node started from it (`listening on 127.0.0.1:8754`) and `ern stop` ended it.
- Fix: write the block in the order `ern config` writes.

#### Where the language made the work harder

I wrote little Ernest: a benchmark, the fragments made whole, and the stray files.

- A clause body of two statements needs braces, and the message for forgetting them (`expected `}` instead of `;``) does not say so.
- `Io.println` of an `Int` is refused, and nothing names `Int.toString` or `Io.show`.
- A constructor a module does not export cannot be sent from the prompt, so the tour needs `move` to send `Upgrade`. That is a design choice the page explains; it cost me one attempt.
- `Clock.monotonic()`, `List.forEach` and `let _ = spawn(...)` were each right at the first guess.

#### Kept for a reason that is gone

I found nothing certain. Three candidates:
- `guide/why.md:190`'s hand-written key order (finding 13).
- `watch` and `WatchMsg` in `tour/5` to `tour/8`: the page's sessions use them in chapter 4 alone. They still work; I ran `Counter.watch(far)` against chapter 8's file.
- `schedulers`, `primes` and their helpers in `tour/8/counter.ern`: chapter 7 "leaves the counter for a page", and the final program keeps the page's invented work.

#### The reader's account

**Where I would close the page**
- README: nowhere. Line 78, "a plain Erlang node cannot be a peer", is the first chill.
- Why Ernest: line 17, "Ernest is for programs written in it from the start. An Ernest program is not an OTP application." With a running OTP system and no way in by degrees, that is the end for many.
- The tour: line 15 (finding 11).
- The questions: line 47, "there is no tracing and no `observer`", with line 29's "`sys` ... has nothing in its place". The deployment guide's §6.1, which the questions send to, adds that a fleet moves to a new minor release "whole, every node stopped and started again". Erlang upgrades a cluster node by node.

**The first question each page did not answer**
- README: what do the kept versions cost? (finding 5)
- Why Ernest: what does a counted spawn cost? (finding 6)
- The tour: how does this differ from `nl(counter)` or `code:load_binary` on the other node? The answer (reach by hash, automatic, several versions) is spread over three documents and never set against the Erlang call. A second: does a new counter run the fix? (defect 1)
- The questions and §10: how do I write `Pid ! Msg`? (finding 3)

**What Erlang cannot do, and the pages show it**
- A send and a `receive` checked against the function's mailbox type (tour §1).
- A value of an old version refused by type after a reload (tour §5, why.md's `Counter$1` session).
- A spawn that carries its code and everything it reaches to a node with none of it (tour §2 and §6).
- Any number of versions live at once (shown with four).
- A whole-program deadlock ended as a fault with the waiting processes named, in 0.34 s, in a program that is no node.
- A foreign return checked at the crossing.
- An attached shell that reads the operator's files, where `-remsh` reads the node's.
- `Code.running`, a typed list of the processes on a loop.

**What restates Erlang**
- Selective receive, the tail-call loop, monitors and `Down`, `kill`.
- `Address.call` (`gen_server:call`) and `Peer.compute` (`erpc:call`).
- The upgrade door, which is `F(State)`; why.md says so itself.
- The attached shell (`-remsh`), the `Supervisor`'s three strategies, ETS, the unbounded mailbox.
- The 45 to 75 seconds for a silent peer, which is `net_ticktime 60`.
- `Peer.computeAnywhere`, which is near `pool:pspawn`.
- TLS distribution without epmd, which Erlang can be configured to do; here it is the only way.

**What Erlang has and the pages say Ernest lacks**
- A fun in a message across nodes.
- Links and exit signals.
- A process registry, `global`, `pg`, `net_kernel:monitor_nodes`.
- Tracing, `observer`, `sys`.
- `'DOWN'` ordered after the last message.
- A purge of old code.
- `terminate` and a shutdown timeout.
- Rolling upgrades across releases.
- A peer that is a plain Erlang node.

All are stated plainly, which I count for the documents.

**Sentences I suspected of a trick**
- README line 51, the `Get` that "may reach `foo` before the `Inc`": the page says so itself. In my runs it never did.
- Tour §5's deadlock: it is found because `ern test` is no node. Run as a node it waits for good: `timeout 20 ern test --config-dir n counter.erc` printed `counts per key: passed` and hung until the timeout (status 124). The tour's sentence says "a program that is no node" and why.md line 304 says the rest, so no trick, but every system I run is a node.
- Tour §7, all three computes on `foo`: the page says "in the run the page shows". Mine went one to `foo` and two to `bar`.
- Tour §8, `Code.running` finding on `foo` a counter compiled elsewhere: it held, and held again on a second set of nodes.
- I found no demo arranged to work. The one hole is defect 1.

**Sentences in the guide and the questions I tripped on**
- §10's "bounded as Erlang's are" (finding 8).
- §10's "`Address.call` is `gen_server:call` with a timeout, which answers `None`": the call it names exits, so "is" holds for half the sentence.
- §10's "A `Down` has no order with the last message": believed, and weaker than what I rely on.
- The questions' "runs the function again in the same process when it faults": a faulted process that lives on is not what the word "process" means to me. I believed it after tour §4 showed the address kept and the mailbox emptied.
- I disbelieved nothing after running it.

**What I checked beyond the pages' own sessions**
- The questions: the clause refused with `this clause can never match`, the second `answer` dropped (`Some(1)` twice), and the adapted `Address(Ticked)`.
- Tour §7's three prose claims: `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, the block's local crossing, and the `: String` fault.
- A peer not running: `Left(Io.Unreachable)` in 36 ms.
- A peer killed with `kill -9`: `the peer foo was lost: it closed`, then `the counter ended: Unreachable`.
- A peer stopped in order: `the counter ended: ProgramEnd`.
- A `foreign fn` at an attached prompt answering `94 : Int` for the node's process count.
- The four unchecked fragments of why.md, built inside whole programs.

**What convinced me, and whether I would try it**
- Three things convinced me: the refusal across versions in tour §5; chapter 8's move of a process on a node that never had the program, with its tally kept; and that every cost I looked for was already written down by the authors.
- I would try Ernest for a new program of a few nodes that I own end to end. I would not bring it near an existing OTP system, and I would not run it where I need tracing or node-by-node upgrades.

#### What I read and what I did not

**Read whole:** `README.md`, `guide/why.md`, `tour/README.md`, `guide/faq.md`, `listings/lengths.txt`, `listings/unchecked.txt`.

**Read because a page sent me:** `guide/language.md` §10, §4.3 to the start of §4.5 and the first lines of §5.1; `guide/deployment.md` §2.2, §2.3, §4.1 to §4.3 and §6.1 to §6.3. I used `grep` on the guide for the homes of the tour's citations and for "bounded", and one on the deployment guide for `Terminated` and 143.

**Opened:** `tour/1` to `tour/8`, copied and run; `examples/hello.ern`, copied and run.

**Not read:** the rest of both guides, the report, the log, the plan, the code, the diffs, the other listings, and any other reader's brief, list or scratch. One `pgrep` of mine printed the command lines of another reader's nodes; I opened nothing of theirs.

**Not done:** `make`, `make install`, `make bench`, `man ern`, the release archive, the site's Try it button, a second machine.

**State left:** every node, shell and terminal I started is stopped by process number, no `ernest.pid` is left under my scratch, and the clone is unchanged (`git status --short` is empty). My programs are under `scratch/L`.

### Reader M, the Gleam programmer: report on commit 35a12236

Every session and program the four documents print ran as printed, apart from the run's own numbers and the `-dev` in the shell's first line (finding 3). I found two defects in the new helps and no line of Gleam that is not Gleam's.

The tour was typed whole, chapters 1 to 8, in five terminals. I used ports 47655 and 47656, because another reader's nodes took 8655 and 8656 between my check and my start. Everything I started is stopped: nodes by `ern stop`, shells by `:quit`, the tmux servers by pid, and no port of mine listens.

#### Defects

**1. The near-name help names the wrong function for `sort_by`, and names none for `to_int` and `to_list`.**
- Place: the help on an unknown qualified name, at the prompt and in `ern build`.
- Quote: `= help: the nearest name List exports is `List.sort``
- What is wrong: the snake_case spelling of a camelCase name is the slip a Gleam programmer makes on every library call. For `List.sort_by` the help names `List.sort`, which takes other arguments, and not `List.sortBy`. For short names it finds nothing near.
- Shown, at `ern shell`:
  ```
  > List.sort_by
  input 15:1:1: unknown name List.sort_by
    | = help: the nearest name List exports is `List.sort`
  > String.to_int("5")
  input 16:1:1: unknown name String.to_int
    | = help: :browse String lists String's names
  > Map.to_list
  input 17:1:1: unknown name Map.to_list
    | = help: :browse Map lists Map's names
  ```

  Eight others were right: `Optional.with_default`, `Address.call_forever`, `Process.from_address`, `Peer.compute_anywhere`, `String.to_lower`, `List.for_each`, `Int.to_float`, `List.flat_map`. The same wrong help comes from `ern build` (`g5.ern:2:51`).
- Fix: compare the names with `_` dropped and case folded before the similarity is taken, so `sort_by` meets `sortBy` exactly.

**2. At the prompt, `import` gets its help only when a capitalized name follows.**
- Place: the shell's help for `import`.
- Quote: `= help: a call is written `f(x)`, and statements are separated by `;``
- What is wrong: a Gleam programmer's first line is `import gleam/io`. In a file it gets the right help. At the prompt it gets the help for a call, which says nothing of `import`.
- Shown:
  ```
  > import counter
  input 8:1:8: the name `counter` cannot follow an expression
    | = help: a call is written `f(x)`, and statements are separated by `;`
  > import Counter
  input 18:1:8: the type name `Counter` cannot follow an expression
    | = help: there is no `import`: a module is named where it is used, as `List.map`
  > import gleam/io

  input 19:1:8: the name `gleam` cannot follow an expression
    | = help: a call is written `f(x)`, and statements are separated by `;`
  ```
  In a file: `s1.ern:1:1: expected a declaration (...) instead of the name `import`` with the right help.
- Fix: give the `import` help at the prompt whatever token follows the name `import`.

**3. The shell's first line reads `0.12.0-dev` in the clone, and the pages print `0.12.0`.**
- Place: README.md:40, tour/README.md:52, 129 and 605, guide/why.md:80 and 386.
- Quote: `Ernest 0.12.0, session 1. :help for help.`
- What is wrong: `CLONE/bin/ern --version` prints `ern 0.12.0-dev`, and every shell I started says `Ernest 0.12.0-dev, session 1.` `VERSION` holds `0.12.0`. I could not show what the release's build prints; if it prints `0.12.0` this is no finding.
- Fix: check the release archive's first line against the pages before the tag.

#### Clarity

**4. tour/README.md:634 calls chapter 8 "*Code travels* at its peak", where 18 lines above the code went as text.**
- Quote: "That is *Why Ernest*'s claim *Code travels* at its peak" and, at line 616, "sent them to `foo` as text, and `foo` compiled them ... nothing compiled crossed".
- What is wrong: the claim is code known by its hash crossing with a spawn. In chapter 8 the fix reaches `foo` as source through an operator's shell, because a function cannot cross in a message. The tour's summit is the one place where code did not travel by hash. I did not believe the sentence.
- Fix: say what the chapter showed, a process moved to new code with its state kept, and leave the claim's name to chapters 2, 6 and 7.

**5. tour/README.md:476 says the refused spawn "would have to carry a function as a message's value".**
- Quote: "this spawn would have to carry a function as a message's value, which nothing does."
- What is wrong: the spawn carries no message. It is refused because the mailbox's type could later hold a function, which the sentence before it says correctly.
- Fix: "and a message to this process could carry a function, which nothing carries across".

**6. Neither guide/why.md:36 nor the tour says why a function in a message cannot cross when a lambda with its captures does.**
- Quote: "a spawned function crosses as code, by its hash, where a function in a message would have to cross as a value, which none does".
- What is wrong: `fn() = render(scene, row)` crosses with what it captured, and `fn() = Counter.primes(n)` did so in my run. The reader then meets "which none does" with no reason, in why.md and again at tour:476. Both send to §8.3. This is the sentence I believed least.
- Fix: one clause of the reason where the rule is first stated.

**7. A receiving function called at the prompt waits in silence, and tour chapter 1 does not say so.**
- Place: tour/README.md:72-76; guide §1.2, where the tour sends for "the rest".
- What is wrong: after the page's session the first thing I typed was `Counter.count(0)`, to see the loop run. The prompt takes it and waits, and the lines I typed after it queued unseen. Ctrl-C answers well: `Killed, waiting in Counter.count:4`. Neither the chapter nor §1.2 says an input may wait or that C-c ends it; only `:keys` does.
- Fix: one sentence in chapter 1: a loop called at the prompt runs in the input's process and waits, and C-c ends it.

**8. A requirement is not convincing as "not a type class", and the page only concedes it after 90 lines.**
- Place: guide/why.md:308 and 399; README.md:76 lists it under "What Ernest adds".
- Quote: "No program declares a type class, an interface or a trait." and, at line 399, "A requirement is a type class's constraint ... but for the two things the session shows".
- What the page shows: `sorted([3, 1, 2])` picks `Int`'s `compare` by the type with nothing written at the call. That is the instance resolution I left behind when I chose `list.sort(xs, int.compare)`. Line 399 says so honestly: nine built-in members, none a program can add, a member only in its type's module. Those two limits are shown by the session and I believe them.
- What is wrong: the section opens as if the thing were absent, and the README bills it as an addition. Of the section's three forms, the abstract type is Gleam's opaque type and the operations record is Gleam's record of functions. faq.md:17 says so; why.md does not. All that is new to me is `Operations(..Set)` filling the fields by name.
- Fix: move line 399's first sentence to the top of the section, and name there what Gleam already has.

**9. Selective receive is asserted in why.md and shown in none of the four documents.**
- Place: guide/why.md:169.
- Quote: "`receive` takes the first message that matches a clause, wherever it waits in the mailbox".
- What is wrong: it is the one item of "what remains" over a `Subject` with no program anywhere I was sent. The Gleam half of the sentence is right (see the Gleam check below).
- Fix: a `receive` in the tour that leaves a message waiting, or a pointer to the §4.4 listing.

**10. The foreign check is quoted in prose, never shown as a session.**
- Place: guide/why.md:182, tour/README.md:523.
- What is wrong: this is a thing Gleam's `@external` does not do, and both pages state the fault inside a sentence. It ran as said:
  ```
  > foreign fn sysInfo(item : Foreign.Term) : String = "erlang:system_info/1"
  sysInfo : (Foreign.Term) -> String
  > sysInfo(Foreign.atom("schedulers"))
  fault: the return of foreign function erlang:system_info/1 does not match String: is 24
  ```
- Fix: those two inputs as a console block in tour chapter 7.

**11. README.md:51 is one paragraph of nine sentences on six subjects, and its caveat says the first session may not print what is printed.**
- Quote: "so the `Get` may reach `foo` before the `Inc` and answer `Some(0)`".
- What is wrong: honest, but it is the reader's first session and the caveat sits mid-paragraph between `Address.call` and the configuration directories. I could not show the other order: every run answered `Some(5)`.
- Fix: split the paragraph in two: what the session did, and how the two nodes are made.

**12. README.md:67 speaks of a counter that "restarts at a fault" before `restarting` has been met.**
- Quote: "The counter is not one that restarts at a fault: a process that does is back on its old loop at its next fault".
- What is wrong: the README has not introduced `restarting`, so the sentence answers an objection the reader does not yet have.
- Fix: drop it from the README; tour chapters 6 and 8 and why.md:49 say it where it is understood.

**13. Slips of a hurried reader that got a message without the fix.**
All at `CLONE/bin/ern`:

| Typed | Message | Told the fix? |
|---|---|---|
| `io.println("hi")` | `unknown name io` | No; `Io` is not named |
| `Ok(1)`, `Error("a")`, `Nil` | `unknown constructor Ok` | No; faq.md:15 has the mapping |
| `case 1 { 1 -> "a" }` | `the integer `1` cannot follow an expression`, help: a call is written `f(x)` | No; `match` is not named |
| `Inc(amount: 5)` | `expected `,` or `)` instead of `:`` | No; `amount = 5` is not named |
| `[first, ..rest]` in a pattern | `expected a pattern instead of `..`` | No; `first :: rest` is not named |
| `"inc " <> rest ->` | `expected `->` instead of `<>`` | No; faq.md:17 lists it as lacking |
| `pub fn main()` | `expected a declaration (`export`, ...) instead of the name `pub`` | Half: `export` is in the list |
| `fn() { ... }`, `type T { ... }`, `fn main() : Unit {` | `expected `=` instead of `{`` | Yes |
| `fn main() -> Unit =` | `a function's result is annotated with `:`, not `->`` with help | Yes |
| `total = total + 1` | help: there is no assignment | Yes |
| `after 1000 ->` outside the bar | help: `| after 1000 -> ...` | Yes |
| `count(0)` in a `main` that receives nothing | help: `receiving CounterMsg`, or `Process.run` | Yes |
| `self()` in such a `main` | help: give main its mailbox type | Yes |
| `Address.call(counter, Counter.Get)` | `takes 3 arguments, not 2` | Yes |
| `send(counter, Inc(5))` | help: write `Counter.Inc` | Yes |
| `:load counter` | `counter is not a module name: each segment ...` | Yes |
| `Use.two()` before `:load` | help: `:load Use puts it in scope` | Yes |
| `ern test counter.ern` | `build it first: ern build counter.ern` | Yes |
| a call's value dropped in a block | help: `let _ = ...` | Yes |
| a generic caller of `sorted` without `needs` | help: add `needs a.compare` to twice's signature | Yes |

- Fix: a help for the first six rows, each a Gleam or Erlang habit.

**14. Tour chapter 2 with a port taken: the message says "carrier", and `ern config` cannot move the port.**
- Shown:
  ```
  $ ern run --config-dir foo
  ern run: the node's carrier did not start: its listen address 127.0.0.1:8655 is in use
  $ ern config --config-dir foo --listen 127.0.0.1:47655
  ern config: --listen is not given for a directory that exists: ern config changes nothing in foo
  ```
- What is wrong: "carrier" is defined in none of the README, the tour or why.md; faq.md:107 defines it in passing. "is not given for" reads as "you gave none". Neither message says the fix, which is to edit `listen` in `foo/ernest.conf` and the address in `a/ernest.conf`. I removed the three directories and began again.
- Fix: "--listen may not be given for a directory that exists; edit `listen` in foo/ernest.conf".

**15. Attaching before `ern reload --config-dir foo` says "unreachable" where the node refused.**
- Place: tour/README.md:597, the fourth of four commands and the one easily skipped.
- Shown:
  ```
  $ ern shell --config-dir ops --attach foo; echo status $?
  ern shell: the peer foo is unreachable
  status 1
  ```
  `foo`'s terminal: `a node with the key f72da53c... was refused: no peer has its key`.
- What is wrong: the terminal the reader is watching names no cause, and neither side names `ern reload`.
- Fix: a sentence in chapter 8 on what a skipped reload looks like, or the refusal said on the dialing side.

**16. A shell started without `--config-dir` answers `Left(Io.NotListed)` to a spawn on `foo`.**
- Place: tour/README.md:125-144.
- Shown: `> Peer.spawn("foo", fn() = Unit, 5000)` gives `Left(Io.NotListed) : Either(Io.Error, Address(Never))`.
- What is wrong: a reader who restarts the shell and forgets `--config-dir a` reads "not listed", opens `a/ernest.conf` and finds `foo` listed.
- Fix: a clause at line 144: a shell started without `--config-dir` lists no peer.

**17. Sentences I tripped on.**
- why.md:9: "its name with its module's a part of it". It took a second read to see that the name is inside the hash.
- why.md:25 and faq.md:107: "floor" is used undefined; the first sends to §8, the second gives no definition.
- why.md:300: "the runtime's look for one may be late". Late how is not said.
- why.md:401: every value has `show`, yet `needs a.show` is written, with the reason deferred to §7.3. I did not believe it until I read §7.3's paragraph and ran it (`Io.show needs a.show, which shown does not declare`).
- faq.md:7: "well made too", hanging off the sentence's end.
- faq.md:9: "which being the language buys and a library cannot".
- faq.md:51: "since a full mailbox that held a sender would hold a caller waiting on that sender's reply, and the two would wait for good".
- faq.md:107: one sentence with "carrier" and four appositions.
- faq.md:121: "Three answers exist ... The third takes a rule from each of three systems". The third is Ernest's own composite, not an answer that existed.
- tour:232: "the input in the session that the shell's first line numbers".
- tour:371: the paragraph on why the type is named `Counter$3.CounterMsg`: five rules in 150 words, understood on the second reading.
- tour:482: "`Tally(Map.empty)` is no constant" with no word on what a constant is (see finding 21).

**18. Too long for what it shows.**
- why.md, *Abstract types and requirements*: 903 words, for one thing a Gleam reader lacks.
- why.md, *A deadlock of the whole program is found*, lines 296-304: five paragraphs of mechanism after two programs that had already made the case.
- why.md:49: the door, `restarting`, `Code.running` and `countTwice` in one paragraph.
- faq.md, *Where are `gen_server` and the supervisors?*: 608 words.
- Tour chapter 5 (1022 words) carries four subjects; the version-naming paragraph could go to the guide.
- Tour chapter 8 (1089 words) is long, but each paragraph answered something I had just seen.

**19. The `ernest.conf` in why.md:190 is not in the order `ern config` writes.**
- What is wrong: the page has `name`, `public-key`, `network-address`; the tool and tour:103 write `name`, `network-address`, `public-key`. The block is in `unchecked.txt`.
- Fix: paste what `ern config` writes.

**20. `:browse Counter` lists the type without its constructors.**
- Shown: `type Counter.CounterMsg` and `Counter.count(...)` only; `:doc Counter.CounterMsg` shows `Inc`, `Get` and `Reset`.
- What is wrong: the help for an unknown `Counter.Zzz` sends to `:browse Counter`, which does not show the names one sends.
- Fix: list the constructors of an exported type.

#### Where the language made the work harder

**21. A top-level binding that does not cross is found at run time, on the peer.**
`export let empty = Tally(Map.empty)` builds and runs on its own node. From a peer:
```
> Peer.compute("foo", fn() = Use.two(), 5000)
Left(Io.NotLoaded("the binding Tally.empty has no value here")) : Either(Io.Error, Int)
```
why.md's own `export let empty = Stack([])` crosses: the same compute answered `Right(2)`. Nothing at the binding or at the build tells the two apart.

**22. A function that calls a function with a requirement restates it.** `twice` calling `sorted` needs `needs a.compare` again. An unannotated `fn sorted(list) = List.sort(list)` is refused: `a type variable no requirement can name`. The helps told the fix both times.

**23. `Peer.spawn` takes only a function answering `Unit`.** Spawning `Counter.start()` or `Counter.primes(5)` is refused, with the help `{ let _ = ...; Unit }`.

**24. snake_case.** Every library name I typed from habit was wrong once (finding 1).

#### Things kept for an earlier reason

I found none I can show to be vestigial. These are the copies in my area:
- README.md:55-65 and why.md:141-165 hold the same Gleam sentence, word for word, and the same `other.ern` console block.
- README.md:23-34 is tour chapter 1's `counter.ern`, and README.md:39-48 is chapter 2's session.
- `tour/2/counter.ern` is byte for byte `tour/1/counter.ern`, kept by the rule that each directory is a whole program.
- The hand-ordered `ernest.conf` of finding 19 may be the order an earlier `ern config` wrote. I could not show it.

#### What the brief asked, document by document

**README.** It shows the remote spawn onto a bare node and the refused `other.ern`. It asserts the claim on module versions (shown in why.md), "no shared secret, no epmd, no mesh", and Gleam's panic, which is right.

**Why Ernest.**
- *Code travels*: shown by the reload session, which ran to the character, with `Counter.Inc(1)` refused as line 76 says. The spawn and compute fragments are asserted here and shown in the tour.
- *The mailbox in the function's type*: see below.
- *Foreign code*: asserted in prose; true when run.
- *A distribution built for a WAN*: a configuration file, and nothing on the page or in the tour leaves 127.0.0.1. The trust model is stated plainly: "A listed peer is trusted whole".
- *Deadlock*: shown twice, both runs exact. Its limits are stated: no deadlock is looked for on a node, and one false case.
- *Abstract types and requirements*: finding 8.

**The tour, by chapter.**
1. Shown; it says honestly that a `Subject` refuses the first error too.
2. Shown: typed remote spawn, keys only.
3. Nothing Gleam lacks, and the chapter does not pretend otherwise.
4. Shown: a restart with the address kept. Gleam reaches that through a `Name`.
5. Shown: the test's deadlock, and the old process refused the new protocol at compile time. This was the strongest chapter.
6. Shown: the bound mailbox type refused, `Peer.compute`, the adapted address. The reason is asserted (findings 5 and 6).
7. Shown, with the `Left(Io.NotLoaded(...))` and the block form exactly as the prose says.
8. Shown; misnamed (finding 4).

**The questions.** The answers on Gleam are fair, and the list of what Gleam has that Ernest lacks is longer than I expected. "Why one mailbox per process" answers my real question and states its cost. Each claim I ran held: `this clause can never match`, the adapted `Address(Ticked)`, `None` at a deadline and at a callee's end, and `callForever` faulting with the callee's cause.

**Does the mailbox in the function's type buy anything over a `Subject`, on the page?**
- Shown: one error moved from a run-time panic to a build error, receiving in a process that does not own the mailbox (`other.ern`, and chapter 1's `fn other()`).
- Shown: `Peer.spawn` of a bound mailbox type refused (chapter 6), and a test's mailbox in `Test.Case(m)` (chapter 5).
- Asserted: selective receive.
- The four costs at why.md:171 are stated.
- With `gleam/otp`'s actor I do not call `process.receive` on another's subject, so what I see is real and narrow. The page claims no more than that.

**Gleam's lines, checked.** Against hexdocs for `gleam/erlang/process` (the fetch reported gleam_erlang v1.3.0) and `gleam/otp/actor` (reported v1.3.0). I read them through a fetch that summarizes and shortens long quotes, so the sentences below are its excerpts. None is not Gleam's.
- `process.receive(subject, 1000)` panicking in a process that does not own a non-named subject: "This function will panic if a process tries to receive with a non-named subject that it does not own."
- "on a named subject receives nothing": "If a process that does not own the `Subject` attempts to receive with it then it will not receive a message."
- `process.new_subject()` and `process.spawn` answering a `Pid`: right.
- `actor.new`, the `Subject` handed to the parent in `Started`, `process.named_subject(name)`, a later process taking a failed one's name: right.
- "two ways to another order, a subject for each kind or Erlang code": "you can send them on two different subjects" or "write some Erlang code to perform a selective receive".
- `process.call` panics at a timeout and at the callee's exit: right. Its arguments run subject, timeout, function, where `Address.call` runs address, function, timeout; faq.md:9's "is" is a likeness.
- `Result(value, error)`, `Option`, `Nil`, `Pid`, `const`, `use`, type aliases, labeled arguments, the string-prefix pattern, opaque types, the actor's "support for the tracing and debugging features in OTP": right.

**What convinced me, and whether I would try it.**
- Chapter 5's test, ended with `faulted: deadlock` and the line it waits on, where mine would wait for a timeout.
- The reload that keeps the old process and refuses it the new protocol with a reason.
- A typed spawn onto a node that holds nothing, set up by two files of keys.
- The foreign return checked where `@external` trusts.
- The tour itself: three hundred typed lines, and the page was right about each.

Not convinced: the requirement as an addition, and chapter 8's name.

I chose no distribution and no reload, and I would not move for the mailbox type alone. I would give Ernest an evening for the three things above that I gave up, and for the test runner.

#### What I read and did not

**Read:** `README.md`, `guide/why.md`, `tour/README.md`, `guide/faq.md`, whole and in that order. `listings/lengths.txt` and `listings/unchecked.txt`. Guide §1.2, where the tour sends. One paragraph of guide §7.3 on `show`, where why.md:401 sends. A grep of `guide/language.md` for "floor" and of `guide/deployment.md` for the stop status, 143, which its line 112 documents. The `tour/N/` sources, by copying them. Gleam's two hexdocs pages.

**Ran:** the tour whole; why.md's `other.ern`, `counter.ern`, `dead.ern`, `mutual.ern`, the reload session, `stack.ern` with `main.ern`, `color.ern`, `unique.ern`, the `hashed` and `String.negate` session; `examples/hello.ern` from a copy.

**Not read:** the report, the log, the plan, the code, the diffs, any other chapter of the guides, any other reader's brief or directory.

**Not run:** `make install` and the `man` lines of the README; the `sorted.erc` program itself, only its refused twins; the fragments at why.md:27, 40 and 51 as written, since the tour runs their like.

**Not shown:** finding 3's release build; the `Some(0)` order of README.md:51; a fault under `restarting` after a move, asserted at tour:634.

My files are under `scratch/M` alone, and nothing in the clone was written.

### Reader C1: the parser and its tests, `git diff v0.11.0..35a12236`

I ran everything with `CLONE/bin/ern build` (files in `scratch/C1/progs/`) or `ern shell` with input piped in. I also ran mutations: copies of `ern_parser.erl` compiled in `scratch/C1/mut`, with `ern_parser_tests` run against each copy. Nothing in the clone changed, and no process of mine is still running.

#### Defects

**1. A result type followed by `needs` is refused as a body. This is a regression.**
- Place: `src/toolchain/parser/ern_parser.erl:687`, `{_, [{Next, _} | _]} -> Next =:= '=' orelse Next =:= receiving;`. The rule is also in `report/toolchain.md:588`: "where a type and then `=` or `receiving` follow it".
- What is wrong: Appendix A's FnDecl is `[ Return ] [ Requirement ] "="`, so `needs` can follow a result type. Also, `needs` is an `{ident, _, needs}` 3-tuple, which the `{Next, _}` pattern never matches. In v0.11.0 this input got the annotation refusal (diff lines 102–104). The help now leads to a worse program: `fn less(x : a, y : a) = Bool needs ...` gives "the name `needs` cannot follow an expression".
- Program: `fn less(x : a, y : a) -> Bool needs a.compare = x < y`
  ```

  needs.ern:1:23: a function's body follows `=`, not `->`
    | = help: write `=` before the body, as `fn(x) = x + 1`
  ```
  The shell prints the same.
- Fix: also answer true for `[{ident, _, needs} | _]`, and §11.5 names `needs` beside `=` and `receiving`.

**2. An `=` after a top-level body gets no help, in a file or at the prompt.**
- Place: `ern_parser.erl:375-389`; `declaration_help(_) -> undefined.`
- What is wrong: in OCaml and SML, `=` is equality, so principle 1's reader writes `fn isZero(x : Int) : Bool = x = 0`. The same slip gets the assignment help inside a block. §11.5:586 says "where the parser expects a delimiter", and the start of a declaration is no delimiter, so the report is silent here.
- Program, in a file and at the prompt alike:
  ```
  toplevel.ern:1:26: expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`) instead of `=`
  ```
  It has no help line. `let flag : Bool = 1 = 1` prints the same.
- Fix: `declaration_help({'=', _}) -> assignment_help();`, and §11.5 gains the sentence. This changes §11.5, so it is the user's decision.

**3. `if c then x = 1 else y` says that the `if` has no `else`.**
- Place: `ern_parser.erl:1010-1017`, `` "`if` needs an `else`" ``.
- What is wrong: §11.5:586 gives an `=` where a delimiter is expected the assignment help. The change made `then` such a delimiter but left out `else`, so the message here is false.
- Program: `fn f(ready : Bool, count : Int) : Int = if ready then count = count + 1 else count`
  ```
  ifassign.ern:1:41: `if` needs an `else`
    | = help: every `if` is an expression; give the other branch a value
  ```
- Fix: in the `[Next | _]` clause, send `{'=', _}` to `delimiter_instead("`else`", Next, assignment_help())`.

**4. An `=` after a tuple's first element says the tuple is too short.**
- Place: `ern_parser.erl:2005-2009` (`components/2`), which runs before `expect_after_items(Rest1, ')', Help)` at line 1285.
- What is wrong: the new help on the tuple's `)` can only be reached after the second element.
- Program: `fn f() = #(x = 1, y = 2)`, and the same at the prompt.
  ```
  tuple.ern:1:10: a tuple has two components or more
    | = help: write the component itself, or add another
  ```
  For comparison, `#(a, x = 1)` gets the assignment help. `#(a; 1)` gets the same wrong message.
- Fix: `components(Position, {[_], [{')', _} | _]})`, so the check fires only when `)` follows a single element.

**5. Rust's or Swift's `-> T {` is refused as a body, and the help leads nowhere. This is a regression.**
- Place: `ern_parser.erl:685-691`.
- Program: `fn answer() -> Int { 42 }` gives "a function's body follows `=`, not `->`". Following the help gives `fn answer() = Int { 42 }`, which gets "expected a declaration (...) instead of `{`".
- At v0.11.0 the annotation refusal led to a two-step fix.
- The same happens with `fn inc(x : Int) -> Int` at the end of the input or the prompt: it is called a body, though it is an annotation.
- Fix: read a type followed by `{` or by the end of input as an annotation too. This changes §11.5:588, so it is the user's decision.

**6. §11.5:586 promises the `=` help in more places than the code gives it.**
- Place: the sentence says "An `=` where the parser expects a delimiter". The code gives the help only after an expression that is not a constructor's argument.
- These get no help, though the parser expects a delimiter at each:
  - `match x { y = 1 -> y }` (tested as undefined)
  - `Some(f(x) = 1)` (tested)
  - `fn f(x = 1)` and `fn f(x : Int = 1)`, which print "expected `,` or `)` instead of `=`"
  - `Point(x = a = 1, y = 2)`, which prints "expected `,` or `)` instead of `=`". Here the `=` follows a field's value, not a field's name, so even the narrower rule the test states would give it the help.
- A default parameter, which Python and Kotlin users write, is a gap the report is silent on.
- Fix: narrow the sentence to "after an expression, but a constructor's positional argument". Give `named_construction`'s and `field_of`'s closing bracket `assignment_help()`. Decide a help for a default parameter. Both of the last two are the user's decisions.

#### Clarity

**7. `after 1000 = 0` is told "there is no assignment".**
- Place: line 1040.
- Here `=` stands for `->`, as in `match x { Some(y) = y }`, which gets no help. Same slip, two answers.
- Fix: use `expect`, as after a pattern.

**8. The `after` help where a name stands misleads.**
- Place: lines 37–48 and §11.5:587.
- `let after = 1`, `fn after() : Int = 1` and `timer.after` each print "`after` is a reserved word, and names nothing", then a help giving the place of a `receive`'s clause. The user meant a name. This is deliberate: it is tested, and it is the catalog's reserved-word example.
- Recommendation: no `after` help where a name, a field or a pattern is expected. The user decides.

**9. A foreign function is told about a body it does not have.**
- `foreign fn g() -> "m:g/0"` gives "a function's body follows `=`" with a lambda for its example.
- A foreign function always declares a result type, so the annotation refusal fits every `->` there.
- Fix: in `foreign_declaration`, refuse `->` as an annotation always.

**10. `delimiter_instead/3` repeats `expected_instead/2`.**
- Place: lines 1882–1886 against 1900–1907.
- It builds `"expected " ++ Expected ++ " instead of " ++ describe(Token)` a second time, a copy that must agree with the first.
- Fix: `expected_instead(Expected, Token, Help)`, with `/2` passing undefined.

**11. Names.**
- `expect_delimiter` and `delimiter_instead` are named for the token's role. `expect` also expects delimiters (`'->'` after a pattern, `{` after `receive`). What sets them apart is that an expression precedes the token and that an `=` there gets a help. `expect_after_expression` would say so.
- `Help` in `parse_one/4`, `bracketed/4`, `bit_segments/3`, `expect_after_items/3` and `delimiter_instead/3` holds only an `=`'s help, and four comments each say so again. `EqualsHelp` would carry it.
- `import_test` names a word, not a behavior.

**12. Comments that no longer hold.**
- Line 1880, "after an expression": `delimiter_instead` is also called after types, parameters and patterns, through `expect_after_items/1`.
- Header lines 4–5, "no backtracking": `is_annotation_ahead` parses a type of any length and throws it away. The note at line 654 says this is for the refusal alone, but the header does not.
- Lines 646–650 and the test comment at lines 282–285 still say `->` "is refused with the form to write" without qualification. The paragraph at 652 contradicts that; merge the two.

**13. Duplicated test assertions.** `result_annotation_test` lines 294–295 and `an_arrow_before_a_body_test` lines 1753–1754 assert the same two inputs to the same message. Drop them from one of the two tests.

#### Ernest

None. I wrote only probe programs.

#### Kept for an earlier reason

- `expect_after_items/2` (lines 1864–1865) has no caller but `/1`. Its `]` and `>>` callers moved to `/3`. Fix: `/1` calls `/3`.
- The duplicated assertions of item 13.

#### The tests

I mutated each change and ran `ern_parser_tests`. Every other test module's expected output was searched with grep for "instead of `=`" and for the help texts.

**Would fail if the change were taken out:**
- the block's `;`/`}`
- the prompt and `parse_expr`
- the match's `}`
- `then`
- the parenthesis `)`
- the list's `]`
- the guard's `->`
- the argument help
- both `import` clauses in `refuse_juxtaposition`
- `declaration_help`
- `after_placed` in `parse/1` and in `parse_one/4`, and its `help = undefined` guard (four tests fail without the guard)
- the pattern clause's `expect`
- the constructor's exclusion
- the `receiving` branch, and the lookahead itself, forced true or false

**Pass with the change taken out (nothing in the repository holds these):**
- the match's `{` after the scrutinee (`match x = 1 {`)
- the receive's closing `}`
- the `after` clause's `->`
- the `)` of `size(...)` and of `unit(...)`
- the tuple's `)` help
- the bitstring's `>>` help

Each of these prints correctly when run by hand.

**Pass without the change but guard against over-matching:** `imports List`, and the annotation assertions in `an_arrow_before_a_body_test`.

No test holds `needs` after a result type, which is item 1's defect.

#### What I read

- **Read:** the brief and the common brief; the diff; the part's lines of `sizes.txt` (no clone or slow test is in the part); all of `docs/code_style.md`; §0, §4.2, §4.5, §5.2–§5.4, §6.3, §11.5 and Appendix A; `ern_parser.erl` whole; the parser tests' helpers and their new and related tests; the catalog entries for these helps, to know what the catalog tests hold.
- **Not read:** the lexer, the formatter and the Emacs mode, which did not change; the log; the plan.

### Reader C2: the checker, and the emitter's tests

The probe programs are under `scratch/C2/` (`a/`, `b/`, `c/src/app/`, `d/`, `e/`). Every program was run with `CLONE/bin/ern build` (the deadlock with `ern run`). "Mutant" means a copy of the module with one change taken out, compiled into `scratch/C2/mut/` and put first on the code path. I ran `ern_typecheck_tests` whole from the clone's directory, with `ERN_TEST_DIR` set to scratch. Unmodified, all 315 tests pass. The clone is unchanged and no process is left running.

#### Defects

1. **The `Process.run` help names a fix that deadlocks.**
   - Place: §11.5, the last sentence of the effect-error bullet; `ern_typecheck.erl:6095-6108`, `run_needs_mailbox/5`.
   - Quote: `", or run " ++ Name ++ " in a process of its own with `Process.run`"`.
   - What is wrong: the code matches the sentence. The fix it names fails for any callee that receives what others send to the caller, and the test's own first example is such a callee. Following the help on that example (`a/run_followed.ern`: `let n = Process.run(fn() = gatherHere(0))`) builds, then:
     ```
     RunFollowed.main faulted: deadlock
         RunFollowed.main:9 on Process.run:342
         1 process of Process.run:342 waits in Process.judged:364
         1 process of RunFollowed.main:9 waits in RunFollowed.gatherHere:3
     ```
   - A second case: `e/me.ern` has `fn me() : Address(Msg) receiving Msg = self()`, called from `f : Unit`. It is told "or run me in a process of its own with `Process.run`", which would give back the address of a process that has already ended. The reason the comment gives for leaving `monitor` out (6081-6083, "the messages it makes reach the process that calls it") applies to every such callee.
   - Fix: the user's call. Either drop the clause from §11.5 and the code, or name `Process.run` only for a callee that makes its own senders.

2. **The module's own nearest name depends on declaration order.**
   - Place: `ern_typecheck.erl:8369-8372`, `candidates("name", ...)`, which reads `#env.globals`.
   - What is wrong: the globals hold an own declaration only once its group has been checked. A name declared after the use is never offered.
     - `c/src/app/m6.ern` (use first, `export fn aera2` after) gives `unknown name App.M6.aera` with no help.
     - `m7.ern` (the other order) gives `help: the nearest name App.M7 exports is `aera2``.
   - §11.5 states no order. `nearest_name_test` passes only because `local` stands before `h`.
   - Fix: take the own namespace's names from `#env.local_values`, filtered by `exported`.

3. **The discard help is withheld where the lambda's result is its parameter's type.**
   - Place: `ern_typecheck.erl:5518`. Quote: `andalso Value =/= ?UNIT andalso element(1, Value) =/= tvar`.
   - What is wrong: §11.5's "the types differ at the result alone" holds here, yet no help line is printed at all. `e/tap.ern`, `List.forEach([1, 2], fn(x) = { Io.println(Io.show(x)); x })`, gives "the argument does not fit List.forEach: expected (Int) -> Unit, found (a) -> a" and no help.
   - With the `tvar` test removed (mutant m8), the help appears and all 315 checker tests pass.
   - Fix: drop the `tvar` test. The unify that follows it already decides.

4. **The guard's right-operand change is practically dead, and wrong where it is reached. The root cause is older.**
   - Place: `ern_typecheck.erl:5722`, `receive_guard`'s `operands_local([Left, Right], Env)`.
   - Why it is almost never reached: the guard's comparison is also inferred through `binop_type`. Its deferred operator already reads both operands and is reported first. Evidence:
     - Taking `Right` out of `binop_type` changes `d/guard.ern`'s help.
     - Reverting the guard's own line changes nothing there.
   - Where it is reached: a guard on a signature variable that `needs a.compare` resolves. There the new help asks to annotate a parameter that is already annotated. `d/req2.ern` (`fn f(n : a) : Int receiving Int needs a.compare = receive { x when b.item < n -> x }`) gives "the operand type of `<` is not determined" with `help: annotate the parameter, `n : ...``.
   - The cause is outside the diff, at 3361-3368: `solve_one(#deferred_guard_order)` leaves a signature variable unsolved. `d/req.ern` (`fn f(n : a) : a receiving a needs a.compare = receive { x when x < n -> x }`) says "the operand type of `<` is not determined in f" with `help: give f its mailbox type, `receiving ...``, though `f` declares `receiving a`. §6.3 makes this a type error ("orders only Int, Float, String, Char, and Bool").
   - Fix: have `solve_one` refuse a signature variable through `guard_order/3`, and drop the guard deferral's `local`.

5. **A name beginning with `_` is never offered.**
   - Place: `ern_typecheck.erl:8395-8401`, `is_value_name`. Quote: `[First | _] -> First >= $a andalso First =< $z;`.
   - What is wrong: §2.3's `ident` allows names that begin with `_`, and this check drops them. Its stated purpose, keeping operators out, never matters: an identifier shares no character with an operator, so their similarity is 0.
   - `c/src/app/m2.ern`, `Util._scael(...)` beside `export fn _scale`, gives no help. Without the check (mutant m4) it gives "`Util._scale`" (similarity 0.944).
   - Fix: remove `is_value_name`.

6. **The discard help misleads at a lambda that writes its result type.**
   - Place: `discarded_rule/4` and §11.5.
   - `e/annotated.ern`, `fn(x) : Int = x + 1`, gets the help. Following it (`annotated_fixed.ern`) is refused: "the lambda body does not have the declared type: expected Int, found Unit".
   - The report is silent on this case.
   - Fix: a sentence in §11.5 giving the help only to a lambda that writes no result type.

7. **A call written as a spawn's whole argument gets the spawn's help, not `Process.run`.**
   - Place: §11.5; the code at `use_effect` 5998-6003, `spawn_help`.
   - What is wrong: §11.5's sentence covers `spawn(loop(0))` in a function's body. The code gives only "to start loop in a process of its own, write `spawn(fn() = loop(0))`" (`spawned_call_help_test`). No sentence of the report states that help.
   - Fix: §11.5 gains the spawn help's sentence, stating that it stands in the `Process.run` help's place.

8. **Two errors with opposite helps at one span (outside the diff, `ern_resolve`).**
   - `c/src/app/m12.ern`, `type Pair = Pair(left : M12.Shap)`, gives two errors at one span:
     - "App.M12.Shap is the module's own Shap, which no binding hides" with `help: write `Shap``, a type nothing declares;
     - then "unknown type App.M12.Shap" with `help: the nearest name App.M12 exports is `Shape``.
   - Fix: give the too-long-name error only for a name the module declares.

9. **Changed behaviors no test holds.** Each mutant below passed all 315 checker tests.
   - The forms set from the start (312-313): without it, `c/src/app/m1.ern` prints "`App.Util.Shape`" for "`Util.Shape`". The CLI's `nearest_name_help_test` has no type-declaration case either.
   - `written_form`'s local branch (8388-8390): without it, `m10.ern` prints `total` where the parameter `total` hides it, in place of `M10.total`.
   - The member exclusion (8372): without it, `m11.ern` (`Int.compar(a, b)`) gets "`Int.compare`", a member no body can write.
   - The rigid check in `discarded_rule` (5521): without it, `e/rigid.ern` (`fn g(x : a) : Unit = List.forEach([x], fn(y : Int) = 1)`) gets the discard help, whose fix would break the annotation variable.
   - The `$` exclusion (8364) and `is_value_name`: no test. I could not build a program that reaches the `$` check.
   - The guard's right operand (5722): no test (see 4).

   Which tests hold their change:
   - `process_run_named_test` fails when either of `call_needs_mailbox`'s two exclusions is taken out: the wrap check (mutant m10) or the clause for a guard's or size expression's own help (m11).
   - `nearest_name_test` holds the bar, the tie, the private names and the abstract constructor.
   - `right_operand_annotated_test` fails when `binop_type`'s `Right` is taken out.
   - `discarded_lambda_value_test` fails when `discarding`'s `named` clause is taken out.
   - The seven modified tests hold the `Process.run` suffix.
   - Emitter tests:
     - With `ern_boundary:lacked/6` put back to `code:ensure_loaded`, both emitter tests fail; `foreign_unloadable_test` gets "raised error:undef".
     - With `ern_rt:load/1` put back, `foreign_on_load_runs_once_test` fails with `{runs,2}`.
     - `failing_on_load`'s claim that an atom answer writes no report holds on OTP 29: I checked it with the host.

   Fix: one assertion for each, in the test of its section.

#### Clarity

10. **`nearest/4`'s comment cites the wrong log entry** (8332-8337). Quote: "The bar is Ernest's (the log's *The First Hour Decided*): at the host compiler's 0.66".
    - That entry is the decision that took 0.66 (commit 7024568a: "above 0.66 … Why: the log's *The First Hour Decided*").
    - 0.85 came in 35a12236: "Why: the log's *The Nine Helps Built*".
    - The line "%% another way. The names" also breaks the paragraph's wrap.
    - Fix: cite *The Nine Helps Built* and rewrap.

11. **A record comment names the wrong function** (197-199). Quote: "or undefined (annotatable/1)".
    - An operator's local is now `operands_local/2`'s, and `annotatable` takes two arguments.
    - Fix: "(annotatable/2; an operator's, operands_local/2)".

12. **`call_needs_mailbox`'s comment names a case that never reaches it** (6083-6084). Quote: "and a top-level `let`, whose origin's help is its own text".
    - A top-level `let`'s mailbox is `Never`, which is a type, so its call is refused as a mismatch. `b/src/app/top.ern` gives "App.Util.gather needs mailbox App.Util.Inbox, and the mailbox here is Never".
    - Fix: drop the top-level `let` from the comment.

13. **`run_needs_mailbox` copies code that already has a helper** (6097-6108).
    - It repeats `needs_mailbox/5`'s `Need` (6066-6069) and `needs_mailbox/4`'s message. The text "needs a mailbox, and … receives nothing" now stands three times (6002, 6074, 6105).
    - `call_needs_mailbox` exists only to dispatch to it.
    - Fix: one `call_needs_mailbox` that picks the case and passes `needs_mailbox` the help with the clause appended.

14. **Names in `discarded_rule/4`** (5513-5535).
    - `discarded_rule` reads as "a rule that was discarded"; it is the rule given the discard help.
    - `Value` names a type, the found result, which `Found` names unresolved: one thing, two names.
    - `Discarded` is whether the types differ at the result alone.
    - Fix: `discard_helped/4`, `FoundResult`, `IsResultAlone`.

15. **"Written" means three things in the nearest-name code.**
    - `Written` (8344) is the name as the source wrote it, as the glossary's **Written** says.
    - `IsWritten` (8361) is whether another module can write the name, that is, whether it is exported.
    - `written_form/3` (8387) is the form the help writes.
    - Also, `nearest/4` and the diagnostic's `nearest` field hold a help's text, not a name.
    - Fix: `IsExported`, `code_name/3` beside `ern_types:code_namespace/2`, and `nearest_help`.

16. **`nearest/4` could be shorter.**
    - `lists:last(lists:sort(Similarities))` is `lists:max(Similarities)`.
    - The bar can filter inside the comprehension, leaving one `case`: `[] -> undefined; Near -> {_, _, Nearest} = lists:max(Near), …`.
    - `nearest_candidates/3` exists only for the `$` test.

17. **Made redundant by this diff: the `set_forms` at 329-332.**
    - Line 313 now puts the forms on the env, and `declare_types` threads that env, so the forms are already there.
    - A mutant without the later `set_forms` passes all 315 tests, `names_in_diagnostics_test` among them, which reads `Util.Msg` in a value's help. It still prints m1's, m9's and m10's shortest forms.
    - Fix: drop the outer `set_forms`.

18. **The tests' clarity.**
    - `nearest_name_test` (7207):
      - Its comment claims "a member [is] none, in the module's own namespace too", but no case has a member.
      - `Near` and `Nearest` (7225, 7238) are funs with near-identical names, and `Nearest` also binds a help in the comprehension at 7236, above its own binding.
      - In its comment, "`length` 0.667 like `get`" names the nearest name, while "`each` 0 like `forEach`" names the meant one (`each`'s nearest is `map`, at 0.528).
      - `nested_check/2` (7267) is used once and only rewraps in `{error, …}`.
    - `discarded_lambda_value_test`'s two `assertNotEqual` (7306, 7309) do not pin which refusal came. The first's help is "the types differ at Int and String"; the second has no help.
    - In the emitter tests, `Seven` (2946) names a fun that runs a program and returns its outcome.
    - Fix: a member case; rename the two funs; drop `nested_check`; use `assertEqual` on the help; rename `Seven`.

19. **Low:** the nearest name is computed at every unknown qualified name, including where the caller throws it away (`fill_field/5` at 4117, `declared_value/3` at 5045, used by the shell's `:type` and signatures). A failed `declared_scheme(['List'], fo, prelude_env())` takes 32.4 µs, against 0.5 µs for a found name. It is harmless and needs no change.

#### Where writing Ernest made the work harder

None that the language caused. To reach the guard's own deferral (item 4) I needed a polymorphic top-level value, and only a function that never returns gave one; that is a probe, not a program.

#### Kept for an earlier reason

- The `set_forms` at 329 (item 17).
- `deferred_guard_order`'s `local`: the binop's deferred operator reports first (item 4).

From the listings:
- The clone at `ern_typecheck_tests.erl:5389-5436` is `leaf_placement_test`'s table of distinct cases.
- The clone at `ern_prelude.erl:609-636` is the prelude's table of members.
- Neither is a copy to factor.
- None of my part's tests is in `slowest.txt`.
- `ern_typecheck.erl` is 8408 lines (+166), its tests 7312 (+171).

#### Read, and not read

**Read:**
- The diff whole.
- Each changed function whole in `ern_typecheck.erl`, with its callers and the functions it reads: the unknown and lookup functions, `use_effect`, the `needs_mailbox` family, `operator_result`, `binop_type`, `receive_guard`, `guard_operand`, `solve_one`, `unresolved`, `undetermined`, `annotatable`, `check_expr`, `unify_at`, `exported_*`, `checked/7`, and the env's comments.
- From `ern_types`: `resolve`, `unify`, `bind_variable`, `set_forms`, `code_namespace`.
- `ern_diagnostic.hrl`; `ern_build:checked/4` and `nearest_hinted/1`, and `ern_shell:load_hinted` (as callers only).
- The new and modified tests, and the CLI's `nearest_name_help_test` (to judge coverage).
- `docs/code_style.md`.
- Report §2.3, §4.2, §4.8, §6.2, §6.3, §11.5, §12.3, and E.21's `Process.run` line.
- The runtime half of 3e98e4a7, only to build the emitter tests' mutants.

**Not read:** the log, the plan, the rest of `ern_typecheck.erl`, the shell's `:browse` (C5's), and other areas.

### Reader C4: the runtime (ern_boundary, ern_code, ern_os, ern_rt, ern_tcp) and its tests, v0.11.0..35a12236

I found no defect in the changed code. Every changed behavior I ran agrees with its report sentence. What I found is a set of clarity findings, six changed behaviors that no test holds (four of them shown working by my programs), and one clause that can never run.

The scratch programs are under `scratch/C4/` (`onload/` and `res/`). Each was run with `CLONE/bin/ern`, one after another. No process of mine is left running.

#### Defects

None found. The behavior table below shows each sentence checked.

#### Clarity

1. **`ern_code.erl:114-119` and `ern_rt.erl:3714-3718`.**
   - Quote: "which tries a module whose load fails once at the call, so that its on_load function runs once (§12.3)", and "…its on_load function runs once (§12.3, ern_code:own_loaded/1)".
   - What is wrong: under `ern run` the `on_load` function runs twice. It runs once when the run loads the unit (`ern_code:calls_loaded/1`, as §12 has it) and once at the call. §12.3 states no count. `ern_cli_tests:foreign_unloadable_said_test` itself asserts two reports.
   - Shown: `onload/` holds `c4_counted.beam`, whose `on_load` appends a line to `runs.txt` and answers `error`. `ern run --load-path beams build/counted.erc` printed `Counted.main faulted: foreign function c4_counted:seven/0: c4_counted's on_load function failed`, status 1, and `runs.txt` held 2 lines.
   - Fix: "runs once at the call, the run's load of the unit having tried it once before (§12)".

2. **`ern_os.erl:14-18`, the module header, no longer holds.**
   - Quote: "The program runs until it exits, until its process is killed, … or until its owner dies (E.23). Its process lives on after the exit … until it is killed or its owner dies."
   - What is wrong: E.23 now says "A program is killed when its process is killed or a fault ends it", and that the process lives "until a fault ends it". Shown by `res/exited.ern` (table row 3).
   - Fix: add "or a fault ends it (§6.5)" to both lists.

3. **`ern_os.erl:418-419`, the clause `{'$ern_fault', Thrown} -> ended_with(…)` in `starting/3`, can never run.**
   - The function's own comment (388-389) says "nothing else knows the process".
   - A fault needs the address, through `adapted` or a checker, and the address is given only at the `<<"s">>` answer (393-395).
   - Fix: drop the clause.

4. **`ern_tcp.erl:784-793`, `accept_closed/2`'s list of ways the socket closed, omits a fault.**
   - Quote: "a trapped end, a kill, its owner's death, the program's end or the TCP process's".
   - What is wrong: a fault is a message (`listener_loop/1`:695, `listener_closed/1`:738), not a trapped exit, though `listener_loop`'s comment (654-661) lists it.
   - Fix: add "a fault sent it (ern_rt:fault_ended/1)" to that bullet.

5. **`ern_tcp.erl:937-940`, `971-974` and `977-981` repeat one form three times.**
   - Each is `ern_rt:stop(Writer), close_socket(Transport, Socket, ending(Transport, State)), exit(…)`.
   - The comment at 932-936 requires the copies to agree ("Here and at each end below…"), and `ern_os` has `ended_with/2` for the same job.
   - Fix: one helper, `ended(Connection, ExitReason)`.

6. **`ern_tcp.erl:978`, `Ended = ern_rt:fault_ended(Thrown)`, names one thing two ways.**
   - Here `Ended` is an exit reason. In the same module `Ended` is the moment of the socket's end (1077, 1115, 1136).
   - The glossary says the host's exit reason is an `ExitReason`.
   - Fix: `ExitReason = …`.

7. **`ern_rt.erl:4767`, `Exited = exit_read(Ended, Launch)`.**
   - The value is the run's outcome, `{ended, _}` or `{raised, …}`, and an exit only where a late `Os.exit` was read.
   - Fix: `Ended1`, as the style numbers a value that changes.

8. **Two names in `ern_boundary` and `ern_os` each name two works in the runtime.**
   - `ern_boundary:unloaded/1` (114) answers the text after the function's name, while `ern_code:unloaded/1` (448) unloads a unit. Beside `raise_text/2`, the name does not say its value is text. Fix: `unloaded_text/1`.
   - `ern_os:ended_with/2` (882) is a `no_return` that stops the program and exits, while `ern_rt:ended_with/2` (3750) answers a term. `ern_os`'s now calls `ern_rt`'s through `fault_ended/1`. Fix: `die_with/2`, beside `die_with_owner/1`.

9. **`ern_rt.erl:445-455`, the comment on `faulted/3`.**
   - Quote: "A process of this node the runtime started takes Thrown at its next wait…: one with a row".
   - What is wrong: the comment then excepts a resource's process, "which has a row". Line 451 also breaks short ("no wait of").
   - Fix: "one the program spawned, with a row, and one kept…", and reflow the paragraph.

10. **`ern_tcp.erl:147`.**
    - Quote: "Its own reads for 5,000 ms in its process of the connection's `terminate`".
    - What is wrong: the subject is unclear.
    - Fix: "Unset, it has the host's process of the connection read 5,000 ms in its `terminate`".

11. **`ern_os.erl:85-94`.** The new paragraph "Report §6.5, §8.4: a fault sent it…" is joined to the one before with no blank `%%` line. Fix: add the blank line.

12. **`ern_tcp.erl:34-36`, the `-dialyzer` comment, no longer holds.**
    - Quote: "loops end only in the exit that tells a waiting call the socket was closed or its owner died".
    - What is wrong: they also end at a kill, at the program's end, and now at a fault.
    - Fix: "end only in an exit, however they end".

13. **Tests: one form repeated across four runtime test modules.**
    - `ern_os_tests.erl:1680` `reported/1` copies `ern_tcp_tests.erl:2559`.
    - The line `Reporter = fun(Report, _Peer) -> Self ! {reported, Report} end` stands at 13 sites in `ern_os_tests`, `ern_tcp_tests`, `ern_rt_tests` and `ern_peer_tests`.
    - Fix: one pair in `ern_helpers`, the faults option and the collector.

#### Changed behaviors against the report

1. **§12.3, a failed `on_load`:** `onload/counted.ern` printed the `on_load function failed` cause above. Agrees.
2. **§12.3, a file the host refuses:** `c4_named.beam` holding module `c4_other_name` gave `the host cannot load c4_named.beam`. Before the file existed, the same program gave `no module c4_named on the load path`. Agrees.
3. **§6.5 and E.23, a fault ends the process of a program that has exited:**
   - `res/exited.ern` printed `Fault("boom 1") Os.start`, then `Left(Io.Closed)`.
   - The fault was reported with the trace `Exited.boom:3` / `Exited.main:24`.
   - Agrees.
4. **E.23 and §6.6, a `readForever` waiting on a program a fault ends:**
   - `res/forever.ern` printed `reader Fault("boom 1") Forever.main:9`, with the report "…the fault of the callee Os.start".
   - No `sleep 4242` process was left.
   - Agrees.
5. **E.18 and §8.4, sockets:**
   - `res/sockets.ern` printed `socket Fault("boom 1") Tcp.accept` and `reader Fault("boom 1") Sockets.faulted:18`, and the far end read `Left(Io.Closed)`.
   - A bad message gave `bad Fault("message does not match Tcp.SocketMsg") Tcp.accept`, reported with an empty trace.
   - Agrees.
6. **E.18 and E.23, a call waiting as the fault comes:**
   - `res/waiting.ern` printed `read Left(Io.Closed)` and `os read Left(Io.Closed)`.
   - No `sleep 4243` process was left.
   - Agrees.
7. **E.18, the closer's look:** `res/closing.ern` printed `took 5 ms`, `5 ms`, `2 ms` for 4 MiB the far end read at once. Agrees.
8. **E.18, `alert_timeout` set to 0:** `res/alerted.ern`, a plain-text client against `listenTls` with an openssl self-signed certificate, printed `read Left(Io.Other("TLS server: … Unexpected Message …"))` and then `close took 0 ms`, twice. Agrees.
9. **E.18, `ipAddress`:**
   - `res/addresses.ern` answered `None` for `192.0.2.07`, `00.0.0.0`, `::ffff:1.2.3.04` and `64:ff9b::01.2.3.4`.
   - It read `0.0.0.0` and `0001::1`.
   - Agrees.
10. **Not run, since each needs a pair of nodes:**
    - §6.5, the process kept for an adapted address meeting a wrap's fault (`kept_loop/2`, `is_kept/1`);
    - §8.6, an `Os.exit` read after the end's wait (`exit_read/2`).

    I read the code against the sentences and found no difference. The tests for both are in `test/ern_nodes_tests.erl`, whose bodies I did not read.

#### New tests: would each fail with its change taken out?

- **`fault_ends_a_program_test`:** yes. `cat` keeps the program counted as a source, so no deadlock is found and the test hangs to its timeout.
- **`fault_ends_a_listener_test`:** yes. It hangs, since the held accept is a pending I/O.
- **`fault_ends_a_socket_test` and `bad_message_ends_a_listener_test`:** yes. The main process faults with a deadlock in place of the expected output.
- **`tls_ends_at_once_after_its_handshake_failed_test_`:** yes. Each end takes 5,000 ms or more against a bound of 2,500.
- **`close_answers_soon_after_its_bytes_test_`:** yes. The far end takes nothing until after the socket's end, so the first look always finds bytes, and the next comes at 1,000 ms against a bound of 500.
- **`tcp_ip_address_leading_zero_test`:** no. No code changed; it says it was written after the code.
- **`close_of_a_socket_that_holds_nothing`:** only adjusted to the sooner look.
- **Outside the part:** `ern_emitter_tests:foreign_on_load_runs_once_test` would fail (three runs before the change).

#### Changed behaviors no test holds

- `ern_os:over/2`'s fault clause, on a program that has exited. Before the change its catch-all dropped the fault; shown by row 3.
- `ern_tcp:listener_closed/1`'s fault clause.
- A fault on a TLS socket.
- `fault_ended/1`'s `program_end` branch.
- A bad message to a socket or a running program; only the listener's is tested. The socket's is shown by row 5.
- A `readForever` on a socket or program that a fault ends; shown by rows 4 and 5.

#### Leftovers kept from an earlier rule

None found.

#### Listings

- **sizes:** `ern_rt.erl` is 6,775 lines (+72). The size predates this release.
- **clones:** the three in my part are in unchanged test code: `ern_stdlib_tests` `char_test`'s assertion list, and `ern_laws_tests`. None is in the diff.
- **slowest:** no runtime test is among the 30 slowest.

#### What I read and what I did not

**Read:**
- the whole diff;
- `ern_boundary` 1-200 and 656-760;
- `ern_code` 40-280 and 800-830;
- `ern_rt`'s changed functions with their neighbors: 340-615, 2085-2125, 3680-3810, 4690-4890, 5280-5365, 5435-5480, 6300-6365 and 6755-6780;
- `ern_os` 1-240, 384-620 and 780-890;
- `ern_tcp` 1-245 and 645-1175;
- the new tests and the helpers they use, and `ern_waits:called/3`;
- the emitter's and the cli's tests of §12.3;
- `docs/code_style.md`;
- report §6.5, §6.6, §6.9, §7.3, §7.4, §8.4-8.6, §12's opening, §12.3, E.18, E.21 and E.23.

**Not read or run:**
- the bodies of the nodes tests;
- the rest of `ern_rt`;
- the C helper, which did not change;
- nothing on two nodes, and no fault on a TLS socket.

One grep over `src` and `docs` printed a line of `docs/log/2026-11-28.md`. I did not open the log or use that line.

### Reader C5: the shell's Erlang, the command line with the builder, `src/nodes/` and `src/shared/`, at `35a12236`

Three things changed in this part since `v0.11.0`. The checker's nearest-name help now reaches `ern build` (`ern_build:nearest_hinted/1` in `checked/4`). It also reaches the prompt, with a `:browse` help as the last resort (`ern_shell:load_hinted/2`, `browse_hinted/2`). The record `#diagnostic{}` gains the field `nearest`. There are three new tests. Nothing in `src/nodes/`, in `ern_cli.erl` or in `src/shared/*.erl` changed. I ran every program below with `CLONE/bin/ern` in `scratch/C5`, one at a time. Every node and shell I started has ended, and none is left running.

#### Defects

**1. A false `:load` help hides the nearest name and the `:browse` help.**
- **Place:** `src/shell/ern_shell.erl:2391-2407` (`load_help/2`), which `load_hinted/2` (3042) asks first.
- **Quote:** `lists:search(fun(Module) -> is_unloaded_module(Session, Module) end, Modules)`
- **What is wrong:** take a name under a loaded nested module whose shorter prefix is not loaded. The search passes over the loaded `Greet.Extra` and offers `:load Greet`. Loading `Greet` puts nothing in scope, so §11.2's "the `:load` that would put it in scope" does not hold. By §11.5 this `:load` stands in the place of the nearest name, and also of `:browse`. §11.2's literal "or else the longest module whose name begins it" supports what the code does, so the report sentence needs mending too. The walk predates this change; the nearest name is what it now hides.
- **Program:** `src/greet.ern` exports `hi`, `src/greet/extra.ern` exports `hello`, run with `ern shell --source-root src`:
  ```
  > Greet.Extra, compiled from src/greet/extra.ern
  > no documentation for Greet.Extra.helo; :load Greet puts it in scope
  > input 3:1:1: unknown name Greet.Extra.zz ...  = help: :load Greet puts it in scope
  > Greet, compiled from src/greet.ern
  > input 5:1:1: unknown name Greet.Extra.helo ... = help: the nearest name Greet.Extra exports is `Greet.Extra.hello`
  ```

  (Earlier, `Greet.Extra.helo` before `:load Greet` gave `:load Greet puts it in scope`.)
- **Fix:** `load_help/2` stops its walk at the first module that is loaded. §11.2 reads "the longest module whose name begins it, where no longer one is loaded".

**2. In the module's own namespace, the nearest name depends on declaration order.**
- **Place:** `src/toolchain/checker/ern_typecheck.erl:8360-8372` (`nearest_candidates/3`, `candidates("name", …)`). This is the checker's code, seen through `ern build`.
- **Quote:** `[Name || QualifiedName := _ <- Globals, …, IsWritten(QualifiedName), …]`
- **What is wrong:** `Globals` holds only the definitions checked so far. An export declared after the use is never a candidate. §11.5 says "the nearest name … that the namespace exports", and the record's own comment says `exported` is the set "among which the nearest name of its own namespace is chosen".
- **Program:** `main.ern` declares `export fn total`, then `fn g() : Int = Main.totl2()`, then `export fn totl2x`. The help is `the nearest name Main exports is `total``, at 0.867. Put `totl2x` first and the help is `` `totl2x` ``, at 0.944. Likewise, `Main.mian` with `main` declared last gets no help, though `main` scores 0.917.
- **Fix:** where `Namespace =:= Own`, take the value names from `Env#env.exported`, not from `Globals`.

**3. `Prelude.x` that names nothing gets a message the report does not state, and no help.**
- **Place:** `ern_typecheck.erl:7573`, 1004 and 7829, which predate the release. They pass by `load_hinted/2` because they set no `unknown_namespace`.
- **Quote:** `fail(Span, "the prelude declares no " ++ atom_to_list(Name))`
- **What is wrong:** §11.5 says that any other qualified name that names nothing is `unknown name …`, with the nearest name or, at the prompt, `:browse`. `:browse` does take `Prelude`.
- **Program:** at the prompt, `Prelude.lenght` printed `input 1:1:1: the prelude declares no lenght` with no help line. `ern build` printed the same.
- **Fix:** either the report states this refusal and that it has no help, or `Prelude` names go through `unknown/4`.

**4. The build test does not hold the precedence of the out-of-reach help over the nearest name.**
- **Place:** `src/toolchain/cli/test/ern_cli_tests.erl:2484-2489` (`nearest_name_help_test`).
- **Quote:** `write(Hidden, "src/top/shell/util.ern", "export fn gg() : Int = 2\n")`
- **What is wrong:** `string:jaro_similarity("g","gg")` is 0.833, below the 0.85 bar, so no nearest name ever competes there. That half would pass whatever the order. The fixture fits the decided bar of 0.66, which the build raised to 0.85 (see "Kept for an earlier reason" below). The `Json` half does hold its precedence (`encod`/`encode` is 0.944).
- **Program:** a root `util.ern` exporting `total`, `top/shell/util.ern` exporting `totals`, and `top/shell.ern` writing `Util.total()`. The code is right: it prints `help: Util here is Top.Shell.Util, which hides the root's Util from Top.Shell; …`.
- **Fix:** use that pair, `total` and `totals`, in the test.

**5. The prompt test does not hold "the `:load` … stands in their place".**
- **Place:** `test/ern_shell_tests.erl:6014-6041`.
- **What is wrong:** before `:load Greet` the checker has no interface for `Greet`, so no nearest name is computed, and `:browse` does not take it. Moving the `:load` after the other two in `load_hinted/2` would pass the test. Finding 1 is the only case where they compete.
- **Fix:** add the `Greet.Extra` case of finding 1, expecting the nearest name, once 1 is fixed.

#### Clarity

**6. A comment that no longer holds.** `src/shared/include/ern_diagnostic.hrl:21-23` says `unknown_namespace` is "for the shell to name the `:load` that would put it there". Its readers are now `ern_build:library_hidden/2`, `ern_build:found_nowhere/2`, `ern_resolve:out_of_reach/4` and the new `browse_hinted/2`. Fix: name what each of them reads it for.

**7. A field named for something else.** In `ern_diagnostic.hrl:7` and `:28`, the field `nearest` holds the help's text, "the nearest name List exports is …", not the nearest name. Fix: rename it `nearest_help`.

**8. One chain of helps, written twice and deeply nested.**
- `ern_shell.erl:3046-3050` nests `browse_hinted(…nearest_hinted(found_nowhere(Hidden, fun(Segment) -> … end)))` to column 99. `ern_build.erl:1821-1826` nests four calls deep.
- The two chains must agree on the order `library_hidden` → `found_nowhere` → `nearest_hinted`, which §11.5 fixes. `code_style.md` says that a repeated form whose copies must agree becomes a helper.
- Fix: bind `IsFound` first, and give both callers one `ern_build` helper for the three steps.

**9. A comment one step short.** `ern_build.erl:1798-1803`, the comment of `checked/4`, names `out_of_reach`, `found_nowhere` and `nearest_hinted`, but not `library_hidden/2`, which the chain applies. Fix: add it.

**10. One thing named two ways.** In `ern_build.erl:1810-1812` (`checked/4`), `DependencyRoots` is a `load_path()` by its spec. The glossary's word for that is `LoadPath`, not `Roots`. In `at_root/3` (1932) the same name holds a list of directories. Fix: call it `LoadPath` in `checked/4`.

**11. A test comment that says more than its test.** `ern_cli_tests.erl:2441` says "a library's and a program's module's alike", but the test uses `List`, which is the standard library's. The glossary keeps "the libraries" apart from the standard library. Fix: say "the standard library's".

**12. The report is silent on the constructor's message.** §11.5 (toolchain.md:564) gives `unknown name` and `unknown type`. The checker also writes `unknown constructor Shapes.Circel`; the new help covers it ("of its kind"), and the build test checks for it. The report never states it. Fix: add "and a constructor `unknown constructor`".

#### Kept for an earlier reason

- The `gg` fixture of finding 4, which served the 0.66 bar.
- The `unknown_namespace` comment of finding 6, written when only the shell read the field.

#### Writing Ernest

Nothing made the probes harder to write.

#### Each changed behavior against its sentence

- **§11.5 in `ern build`:** agrees for a name, a type (`Shapes.Shap` gave `` `Shapes.Shape` ``) and a constructor, a pattern's included. A private name, a private type and an abstract type's constructor get no help. The code differs only in finding 2 (own namespace).
- **§11.5, §4.2's helps first:** agrees. `out_of_reach` is shown by my program in finding 4, and `library_hidden` by the test. At the prompt, `library_hidden` is shown with a `json.ern` in the source root.
- **§11.5 at the prompt:** agrees for the nearest name, `:load` first and `:browse` last, a type's included (`Map.Zz` gave `:browse Map …`). It also holds in `:type`, and in a `:reload` that breaks a declaring input (`` `Greet.helloo` `` and `:browse Greet …`). A `:load`ed module's own source gets the nearest name and no `:browse`. The code differs in findings 1 and 3.
- **§12.3, a module that cannot load:** agrees. The cause is `ern_c5_on_load's on_load function failed`, and the host's warning appears twice, holding `{error,{load_failed,"no NIF here"}}`. A junk file gives the fault alone: `the host cannot load ern_c5_junk.beam`.

#### The new tests

- **`foreign_unloadable_said_test`:** it would fail without the change. In `v0.11.0`, `ern_boundary:lacked/6` called `code:ensure_loaded/1`. That gives a different cause, "raised …", and runs `on_load` a third time. I read this in `git show v0.11.0:…`; I did not run it.
- **`nearest_name_help_test`:** it fails without `nearest_hinted` in `checked/4`. It holds the `library_hidden` precedence but not the `out_of_reach` one (finding 4).
- **`nearest_name_at_the_prompt_test_`:** it fails without `nearest_hinted` or `browse_hinted` in `load_hinted/2`. It does not hold the `:load` precedence (finding 5).
- **Changed behaviors that no test holds:**
  - the help in `:reload`'s path (`compiled_again/2`, 4512-4516);
  - a type's nearest name at build level, and a type's help at the prompt;
  - no `:browse` in a `:load`ed module's source;
  - a startup file's input.

#### Seen in passing, outside the diff

- At the prompt and in `:load`, a diagnostic is not followed by an empty line. Two errors of a `:load`ed module print back to back, while §11.5 says "Each error is followed by an empty line." I have not checked whether this is meant.
- A run writes the host's `on_load` warning even when the foreign function is never called (`ern_code:calls_loaded/1`). §12.3's "where it writes any" covers this.

#### Listings

- **Sizes:** `ern_shell.erl` +17, `ern_build.erl` +12, the command line's tests +93, the shell's tests +29.
- **Clones:** the three `ern_shell_tests.erl` clones (3623-3750, 3857/5886) predate the diff. They are the `line_session` and `?assertMatch` form; the new tests use a comprehension that names the failing line instead.
- **Slowest:** no new test is among the slowest. `input_cost_flat` (15 s) and `config_startup_mode` (11 s) are not touched.

#### What I read and what I did not

- **Read:**
  - the diff;
  - in `ern_shell.erl`: `check_module`, `load_hinted`, `browse_hinted`, `browsable`, `load_help`, `is_unloaded_module`, `previous_hinted` and `compiled_again`;
  - in `ern_build.erl`: `checked/4`, `library_hidden`, `found_nowhere`, `nearest_hinted` and `given_namespaces`;
  - the checker's `unknown/4`, `nearest/4` and `candidates/4`, and `ern_resolve:out_of_reach/4`;
  - `ern_boundary`'s `lacked/6` and `unloaded/1`, now and at `v0.11.0`;
  - `ern_cli:said_otherwise/2`, `ern_code:calls_loaded/1` and `ern_examples:example/5`;
  - all of `code_style.md`;
  - §11.5 whole, §12.3, and §11.2's `:browse` and `:load` sentences.
- **Not read:** the rest of `ern_shell.erl`, `ern_build.erl` and `ern_cli.erl`, `src/nodes/`, and tests other than the three new ones and their helpers.
- **Not run:** the EUnit tests themselves (no `make`), and the `v0.11.0` code.

### Reader C7: `test/`, `tools/`, `site/`, the Makefiles and `bin/ern`, read at 35a12236

**The diff left files out.** `diffs/c7_tests_site.diff` does not hold three files of my part that changed since v0.11.0: `test/ern_shell_tests.erl` (+29 lines), `tools/site.ern` (+72) and `tools/site/check.ern` (+7). I read them with `git diff v0.11.0..35a12236` in the clone. The robots and sitemap tests cannot be judged without `tools/site.ern`.

#### Defects

**1. A termination after an `Os.exit` keeps the exit's status, which the report does not say.**
- **Place:** report/toolchain.md:682 (§11.8) and report/language.md:1054 (§8.6). The code is `ern_rt:exit_read/2` (d95013ae). The test is test/ern_nodes_tests.erl:3780, `termination_after_a_late_exit`, which cites §11.8.
- **Quote:** §11.8 says "with the status of what began it where the signal cut short an end already begun". §8.6 says "a termination once the end has begun, whoever began it, end the program at once, with the status of what began the end".
- **What is wrong:** suppose main's return begins the end, an `Os.exit(7)` comes after it, and a termination then cuts the flush. The code ends with 7. The report's sentence gives 0, the return's status. The test asserts 7 "and not with the return's 0", citing the very section that says 0. The same holds for an `Os.exit` during the wait, which was true before this release too.
- **Programs, run with `CLONE/bin/ern`:**
  - `scratch/C7/late/late_exit.ern` is a plain run. Main writes 1 MB to a FIFO that is held open and never read, then returns. Its subscriber, once told, calls `Os.exit(7)` or answers. `run_late.sh` sends a termination once the run is in its flush. It printed `exit: still running after the subscriber was told` / `exit: status 7`, and `answer: status 0`.
  - `scratch/C7/kept/kept_late.ern` runs on node a beside a bare node b. Its main returns; 3 s later b sends 7 to a's adapted address, whose function calls `Os.exit`. `run_kept.sh term` printed `term: a still running after its kept process called Os.exit` / `term: a's status 7`. `run_kept.sh read` printed `a's status 7`, with 1048576 bytes read.
- **Fix:** §8.6 gains "An `Os.exit` once the end has begun gives its status in place of what began the end, and a termination after it keeps it", and §11.8 follows.

**2. The report is silent on whether a node applies a peer's message during its flush.**
- **Place:** §8.6 (language.md:1054) and §8.7 *Its start and its end*. `exit_after_the_wait` (nodes_tests:3768) relies on this behavior.
- **Quote:** §8.6 says "Live local processes then die with the reason `ProgramEnd`, and the runtime flushes…". §8.7 says "from then until its connections have closed the node *stops*".
- **What is wrong:** after the wait is over, and before the node stops, a node still starts a process kept for an adapted address and runs its function for a peer's message. That function can give the node its status. No sentence says so. The second program in item 1 shows it.
- **Fix:** one sentence in §8.6: during the flush, a peer's message to an adapted address the node made is applied as before.

**3. The paths test claims to check `build/`, and it cannot fail there.**
- **Place:** test/ern_docs_tests.erl:784–795, with `exists/1` at :813.
- **Quote:** "or under build/, whose products the documents name", and `lists:usort(["build/" | …])`.
- **What is wrong:** `exists/1` passes any path git ignores, and `.gitignore` ignores `/build/`, so every `build/…` path a document names passes whether or not it exists. The entry costs one `git check-ignore` per path and checks nothing. It was carried over from the hand-written list because nothing broke.
- **Command:** `git check-ignore -q -- 'build/no/such/file.md' && echo ignored` printed `ignored`.
- **Fix:** drop `"build/"` from `Tops` and from the comment, or check `build/` paths against what `make` writes.

**4. A name under `Prelude` gets the wrong refusal and no help (outside my part, found while checking the shell test).**
- **Place:** §11.5, toolchain.md:564–566. The code is src/toolchain/checker/ern_typecheck.erl:7573.
- **Quote:** "Any other qualified name that names nothing is `unknown name List.foo`". At the prompt, "where none of them stands and `:browse` takes the namespace … the help line is `:browse List lists List's names`". §11.2 says `:browse Prelude` is taken.
- **What is wrong:** the code writes a text no report sentence states, and gives no help line.
- **Program:** `printf 'Prelude.spwan\nPrelude.zz\n' | ern shell --source-root shellsrc` printed `input 1:1:1: the prelude declares no spwan` with no help line. `ern build` of `fn f() : Int = Prelude.zz` printed `the prelude declares no zz`. `Address.zz`, by contrast, printed `= help: :browse Address lists Address's names`.
- **Fix:** the report states `Prelude`'s text and its help, or the checker writes `unknown name Prelude.zz` with the §11.5 help.

#### Clarity

**5. The new two-node tests repeat their setup and their ending.**
- **Place:** nodes_tests:8504–8517, :8602–8616 and :8728–8742. The clones listing flags 219 and 201 tokens.
- **What is wrong:** all three repeat the same six-line setup: make a, make b at port 0, b lists a, start b bare, a lists b at its bound port, start the program on a. Four older tests repeat it too (:5113, :5142, :5278, :7313). `kept_wrap_fault` and `kept_wrap_fault_after_return` also share their whole ending, and differ only in the program, the printed line and the said line.
- **Fix:** one helper that starts the program on a beside a bare b, and one test function over a table of {program, printed, said}.

**6. `Check.pages` answers addresses, and `pages` names two things.**
- **Place:** tools/site/check.ern:55, `export fn pages(out) : Either(String, List(String))`, beside the local `let pages = List.filterMap(read, …)` at :30, which holds `Read` records. In tools/site.ern, `let pages <- Check.pages(out)` has each element named `address`.
- **What is wrong:** one value is called both pages and addresses, and one name holds two different things in one module.
- **Fix:** rename the export `addresses`.

**7. The paths test's comment ends without its noun.**
- **Place:** ern_docs_tests:790–791.
- **Quote:** "A regression: the top directories were written out, and left out five".
- **What is wrong:** "five" has no noun, and the subject is the directories rather than the list that left them out.
- **Fix:** "A regression: a list written out by hand left out five of the top directories".

**8. The site tests' header lists what each test holds, and misses two.**
- **Place:** ern_site_tests:8–14.
- **What is wrong:** its list of what is "held each by a test of its own" names neither the robots' file nor the sitemap.
- **Fix:** add both.

**9. The sitemap test's names and count.**
- **Place:** ern_site_tests:257 and :259.
- **Quote:** `?assertEqual(26, length(Pages))` and `Written = iolist_to_binary(…)`.
- **What is wrong:** `Written` is the expected text, not what was written. The 26 restates `pages/0`'s list of 27, so a second place has to change when a page is added.
- **Fix:** rename it `Expected`, and use `length(files(?EXPECTED)) - 1`.

**10. Names that do not say their work.**
- **Place:** nodes_tests:3866 and :8679.
- **What is wrong:**
  - `writeMegabyte` in `kept_exiter` holds a connection, makes an address, spawns on the peer, reads a line, and only then writes.
  - `ern_kept_held:held/0` (wait for the wrap's delivery to end) shares `held` with the `held()` loops of the same file's programs.
  - `Firer` names a socket, not the process that fires.
- **Fix:** `started`/`spawnedAndWritten`, `until_delivered/0`, `FireSocket`.

**11. The TLS close test keeps fixed waits from before the harness's rule.**
- **Place:** integration_tests:1861–1862, :1893–1902 and :1874, and ern_tcp_tests:3856.
- **What is wrong:**
  - `ssl:transport_accept(Listen, 10000)`, `ssl:handshake(…, 10000)`, the program's `Tcp.connect`/`Tcp.write(…, 10000)` and `tls_taken`'s `after 10000` are fixed 10 s bounds. The harness's rule (the code style's **WaitMs**) gives each wait `wait_ms`.
  - The `receive {'DOWN', …}` has no bound but EUnit's.
- **Fix:** `ern_harness:wait_ms()`, the `waitMs()` declaration, and an `after` on the `DOWN`.

**12. The shell test's comment is hard to parse.**
- **Place:** test/ern_shell_tests.erl:6014–6018.
- **Quote:** "and where none is above the bar, `foldl` 0.767 like `foldLeft`, and `:browse` takes the namespace, with the `:browse` that lists its names".
- **What is wrong:** the sentence is hard to read. The 0.767 is right: `string:jaro_similarity("foldl","foldLeft")` gives 0.7667.
- **Fix:** "where no name is above the bar (`foldl`, 0.767 to `foldLeft`) and `:browse` takes the namespace, with the `:browse` that lists its names".

**13. The `paths/1` helper recomputes the same top directories for every document.** `Tops` (ern_docs_tests:793) runs `git ls-files` once per document for the same answer. Fix: compute it once in `document_paths_test`.

#### Kept for an earlier reason

- `"build/"` in the paths test's tops (item 3).
- The literal 10000 ms bounds in the TLS close test (item 11).

#### New tests: would each fail with its change out?

I judged each by reading the change. I reverted nothing.

- **Would fail:**
  - `exit_after_the_wait` and `termination_after_a_late_exit`: before the change, `flush_launch` ran inside `end_program` and dropped the exit's message, so the status was 0.
  - `kept_wrap_fault`: the kept process was ended by an exit signal and the target was never told, so `prints` times out.
  - `kept_wrap_fault_after_return` and `listener_fault_across_nodes`: the fault was lost or never read.
  - `nearest_name_at_the_prompt`: there was no help line.
  - `robots/0` and `sitemap/0`: there was no file.
- **Fixes to the tests themselves:** `reload_waits_on_no_stopped_peer` and `close_sends_its_record_before_the_run_ends`. By its own comment, the close test passed on the code before the close's own fix, so it holds the far end's read and not that fix (not shown). `document_paths_test` only widens the test, and no code changed with it.

#### Changed behaviors no test holds

- The sitemap's percent-encoding of a segment (`located`, `Uri.encode`): no fixture address needs it, and the test does not encode.
- Two `Os.exit`s after the wait, where "the first exit read gives the status".
- The `:browse Prelude` help (item 4).

#### Writing Ernest

Nothing made the probes harder. The checker's help fixed both of my mistakes: `Fs.writeFile` became `Fs.write`, and main needed `receiving Never` to adapt `self()` to a function whose result is `Never`.

#### What I read, and what I did not

- **Read:**
  - the diff whole, the three files it left out, `ern_harness.erl` whole, `code_style.md` whole and `ern_site_tests.erl` whole;
  - from `ern_nodes_tests.erl`: lines 3420–4060, 8487–8790 and 10505–10583;
  - from `ern_integration_tests.erl`: lines 1795–1930, `said_line` and `build`; from `ern_docs_tests.erl`: lines 300–370 and 760–817;
  - `check.ern`'s walk and addresses; `tls_taken` and `tls_connection_of`; `ern_site_shell_tests` lines 1–235;
  - d95013ae's change to `ern_rt.erl`, and `docs/design/site.md`'s lines on the root;
  - report §6.5, §6.8, §6.9, §7.3, §8.6, parts of §8.7, §11.2.7, §11.5, §11.8 and §12.4.
- **Not read:** the log, the plan, other diffs, the runtime code of 00d9b6b8 and 97f87db1, the Makefiles, `bin/ern` beyond its end, the site's client, and tests under `src/` beyond the helpers named.
- **The slowest listing:** my part's slowest lines are the nodes tests at 80–90 s, which wait out the report's 75 s detector (§12.6). `ern_site_shell_tests:unrunnable_test_` takes 39 s and is unchanged since v0.11.0; I did not time it.
- **Clean-up:** every probe node and shell was stopped and checked with `ps`, and the clone is clean.

### Reader E: the Ernest code, `v0.11.0..35a12236`

#### Scope

The diff `e_ernest.diff` touches four files:
- `src/stdlib/tcp.ern`: only the doc of `ipAddress` changed. `sizes.txt` shows +0 lines.
- `src/libs/http/http.ern`: the docs of `target` and `filePath` changed, and two tests were added, `absoluteAuthority` and `connectAuthority` (+73 lines).
- `tools/site.ern`: robots.txt and sitemap.xml are new: `robotsWritten`, `sitemapWritten`, `located`, `linesWritten`, `notFoundAddress` and `siteAddress` (+56 lines).
- `tools/site/check.ern`: `Check.pages` is new (+5 lines).

Nothing changed in `examples/`, the tour, the shell's Ernest or the other tools.

**Each changed behavior against its sentence.** The code agrees with the report in every case, shown by programs I ran:
- **E.18 (library.md:711), `ipAddress` refuses a leading zero.** The probe `scratch/E/addresses.ern` printed `"192.0.2.07" None`, `"00.0.0.0" None`, `"::ffff:192.0.2.07" None`, `"0x7f.0.0.1" None`, `"0001::1" Some(<<0, 1, …, 1>>)` and `"1.2.3.4́" None`.
- **G.11 (library.md:1354), the authority is read as written.** The probe `scratch/E/targets.ern` printed:
  - `GET "http://:80/a"`: authority with host `""` and port `Some(80)`, placed at `/srv/a`.
  - `GET "https://u@/a"`: userinfo `Some("u")` and host `""`, placed at `/srv/a`.
  - `CONNECT "@"`: userinfo `Some("")` and host `""`, `filePath` `None`.
  - `CONNECT "x:"`: port `None`.
  - `GET "http:"`: no authority, placed at `/srv`.
- **G.11 (library.md:1358), `filePath` "whatever the target's scheme and authority".** In the same probe, `HTTP://X/a` and `https://u@/a` are both placed at `/srv/a`.
- **robots.txt and the sitemap.** The report is silent; these are a repository tool, not something the language promises. The code cites site.md, which my brief does not name, so I read the output against sitemaps.org 0.9 and RFC 9309 instead. `test/build/site/head-out` has 90 `.html` files and 89 `<loc>` lines; `/404.html` is left out, and robots.txt reads `User-agent: *`, `Allow: /`, a blank line, `Sitemap: https://ernest-lang.org/sitemap.xml`. Both conform.

**`since 0.12.0`.** The diff added one export, `Site.Check.pages`. Its doc block does not end with `since 0.12.0`, and the page `ern doc` writes shows no since. No export of any module under `tools/` has one, and shape rule 6 binds libraries, which tools are not.

#### Defects

1. **tcp.ern:604-605 and E.18 (library.md:711): a promise the host's documentation does not make.**
   - Quote: "a decimal number with a leading zero, `192.0.2.07`, … None".
   - What is wrong: the refusal is the host's, but the host's documentation never states it. inet's doc of `parse_strict_address` says only "Like parse_address/1 but _doesn't_ accept a short form IPv4 address string". The doc of `parse_ipv4strict_address` says "Requires an IPv4 address string containing four fields". The rule appears only in a source comment, inet_parse.erl:541, "Parse IPv4 strict dotted decimal address, no leading zeros".
   - E.0 rule 1 measures "exactly" by the host's own documentation, and code_style's *Shims* says a host function whose page "leaves unspecified what the contract states … is not exact, and Ernest closes the difference". Yet ern_tcp.erl:1334 still calls the shim "inet:parse_strict_address/1 exactly". Only `tcp_ip_address_leading_zero_test` holds the sentence.
   - It is correct on OTP 29: the probe above printed `"192.0.2.07" None`. It cannot be seen today.
   - Fix, for the user to choose: refuse a leading zero in `ipAddress`'s own Ernest check, beside the sign and the zone, or stop calling the shim exact and state that the test holds the host to this.

   No other defect in behavior was found in the diff.

#### Clarity

2. **tools/site.ern:47 and site/templates/base.html:10: the site's address is written twice.**
   - Quote: `let siteAddress : String = "https://ernest-lang.org"` beside `og:image" content="https://ernest-lang.org/assets/…`.
   - These copies must agree (code_style: "A repeated form becomes a helper where its copies must agree").
   - Inside site.ern, robots.txt builds its URL by hand at :248 (`siteAddress <> "/sitemap.xml"`) while `located` builds every other URL. The file name `sitemap.xml` also appears twice: at :248, and as `Path("sitemap.xml")` at :264.
   - Fix: give base.html a token filled from `siteAddress`, and write `"Sitemap: " <> located("/sitemap.xml")`.

3. **Names that do not say what they hold.**
   - `siteAddress` (site.ern:47): in this generator an address is a page's path (`Run.Output.address`, `notFoundAddress` on the line above, `Check.addressOf`), but here it is the origin. Better: `siteOrigin` or `siteUrl`.
   - `urls` (:258) holds the lines of the `<url>` elements, not URLs.
   - `located` (:274) answers a URL; better `urlOf`.
   - `Check.pages` answers addresses, while the local `pages` in `checked` (check.ern:30) is a `List(Read)`: one word for two things in one module.
   - The test lambda `get` (http.ern:4177, copied from :4149) builds a request under the container verb for lookup.

4. **tools/site/check.ern:9 and :53-56: `pages` gives the link check a second job.**
   - Quote: "It gives the sitemap the pages too (`pages`)".
   - Its doc names its caller ("which the sitemap names") and states no order, though it answers in `Fs.list`'s unspecified order (library.md:674).
   - The sitemap therefore sorts again (site.ern:257), and the site is walked twice: `filesUnder(out, "")` runs at check.ern:20 and again at :56.
   - Fix: let `checked` answer the sorted addresses it already walked, and write the sitemap from them after the check.

5. **The pages leave out the edges the new sentences state.** Shape rule 6 asks that "An example shows … an edge the text states where a line shows it".
   - `Tcp.ipAddress` has no line for `192.0.2.07`.
   - `Http.target` shows no userinfo or empty host.
   - `Http.filePath` shows no absolute form.
   - `target`'s new paragraph says the `Host` header is the server's to fit, but the page never names `Uri.parseAuthority`, which reads one (G.12).
   - Fix: add `Tcp.ipAddress("192.0.2.07")` to the zone-and-sign example, one line each to the other two, and a *See also* naming `Uri.parseAuthority`.

6. **tcp.ern:629-633 and 636-639: `ipAddress` searches the text's bytes for three characters.**
   - Quote: `List.any(["%", "+", "-"], fn(mark) = Bytes.contains(bytes, String.toUtf8(mark)))`, with the comment "since a search of a string matches whole graphemes".
   - E.5 (library.md:387) gives the form for this: "a code point is found through `toList`".
   - The probe `scratch/E/marks.ern` shows the `toList` form agrees with the bytes form on every case, including `"fe80::1%\u{301}eth0"`, where `String.contains` answers false.
   - git puts the bytes line on 2026-11-26 (e9a2e3fb) and E.5's sentence on 2026-11-07 (db806d18), so this is a second way written after the rule, not something left over.
   - Fix: `if List.any(String.toList(text), fn(char) = List.contains(['%', '+', '-'], char)) then None else strictAddress(text)`, and drop the comment's second sentence.

7. **http.ern:4174-4212: the new test repeats what the module already has.**
   - `absoluteAuthority` copies the `get` and `placed` lambdas verbatim from `filePathLeft` (:4149-4153).
   - It reads `target(get(text))`, while twelve other tests use the module's `targetOf(method, text)` (:2247).
   - Counts in http.ern: the literal `Request(… version = http11, headers = [])` appears 7 times; the lambda that places a target under `/srv` appears in 3 tests and 1 doc example.
   - Fix: a top-level `placedOf(method, text)` beside `targetOf`, and `targetOf("GET", text)` in the new test.

8. **tools/site.ern:282-283: robots.txt is written through the template type.**
   - Quote: `Template.text(List.map(lines, Template.Line))`.
   - `Template.Line` is "A line of a page: one that a template's indentation reaches" (template.ern:9-11). A robots.txt line is not one.
   - Fix: join the lines with a line feed after each, or see item 11.

9. **site.ern:271-278: `located` encodes characters a path may hold raw. This cannot happen with today's pages.**
   - It percent-encodes every character but the unreserved ones. RFC 3986 §6.2.2.2 does not treat `%40` as equivalent to `@`.
   - So a page whose name held `@`, `:` or a sub-delim would be listed under a URL different from the one the site links to. The probe `scratch/E/located.ern` printed `https://ernest-lang.org/man/a%40b%2Bc/`.
   - Today all 89 addresses use only `[a-z0-9._/]`. I did not check how the site's own links write such a name.
   - Fix: say in the comment that every name is unreserved, or encode only what a path segment cannot hold raw.

10. **The tool modules' own pages.** `ern doc tools/site.ern` writes `Site.main` alone, with no text: the `//` header that this diff extended, and its line `ern run site.erc root out version tag`, do not reach the page. The `Site.Check` page has no description either. This is minor, since tools are not libraries.

#### Where the language made the code harder

11. **No inverse of `String.lines` (lines each ended by a line feed).** There are 7 sites in two spellings:
    - `String.join(List.map(xs, fn(x) = x <> "\n"), "")` at history.ern:164, region.ern:211 and template.ern:172. The new `linesWritten` (site.ern:283) goes through template.ern's copy.
    - `String.join(xs, "\n") <> "\n"` at shell.ern:1159, manual.ern:16 and examples/snake.ern:266. This one is wrong for an empty list, and shell.ern:1159 guards against that by hand. The probe printed `#("", "\n", [""])`: the second spelling gives `"\n"` for `[]`, and `String.lines` reads that back as `[""]`.
    - `linesWritten : (Path, List(String)) -> Either(String, Unit)` is the new private function whose type names none of its program's own types.

12. **`Fs.Entry` has a path but no name.** 8 sites take `Path.name(entry.path)`, and 4 of them fault on a `None` that cannot come: check.ern:159, site.ern:348 and :398, unpack.ern:496. The other 4 are fs.ern:190, unpack.ern:427, manual.ern:44 and site.ern:318. The new `Check.pages` reaches one of the faulting sites through `filesUnder`.

13. **Two standard-library modules cannot share a private helper.** tcp.ern:191-211 and os.ern:180-200 hold identical `callLimited`, `callUnlimited`, `closed` and `timed`, 2 copies each. This is the 209-token clone in `clones.txt`. The copies must agree under E.0 shape rule 8, and the language has no visibility between `export` and one module. It predates the diff.

#### The other clone lines for my modules

- The 146-token tcp.ern/os.ern clone is the thin `read`, `readForever` and `write` wrappers, the same verbs by design.
- The three http.ern clones are the table of status phrases and test lists of pairs. There is nothing to fold.

#### Kept from an earlier reason

None found. The candidate, item 6, was written after the rule that replaces it, not before.

#### What I read and what I did not

**Read:**
- briefs E and common, `e_ernest.diff`, and the `sizes.txt` and `clones.txt` lines for my modules;
- tcp.ern, site.ern and check.ern whole;
- http.ern 1300-1540, 2150-2420 and 4075-4340;
- the report's §0, E.0, E.5, E.18, G.11 and G.12, `guide/style.md` and `docs/code_style.md`;
- the `ern doc` pages of all four modules;
- os.ern 160-205, template.ern 1-179 and run.ern 1-122 and 470-509;
- ern_tcp.erl `strict_address` and the ip tests in `ern_stdlib_tests`;
- the host's inet.erl docs and inet_parse.erl;
- base.html's head, parts of site.js, and the generated `head-out` sitemap and robots.txt;
- the headings of site.md, to check that the code's citations resolve (all do).

**Not read:**
- site.md's body, the log, the plan and `docs/language_feedback.md`, so I do not know which of items 11-13 are already filed;
- the rest of http.ern;
- the site's tests (c7).

**Left behind:** my probes are in `scratch/E` and nothing of mine is still running. The clone is clean at 35a12236.

### Reader S, security: report on 35a12236 against v0.11.0

I found one real exposure, in `Tcp`. Nothing else in the changed code lets a far end, a peer or foreign code do anything new.

#### Defects

**1. `Tcp.connect`, `connectTls` and `listen` read a host text loosely, and `Tcp.ipAddress` reads it strictly. The report is silent on the loose reading.**

1. **Place:** `src/runtime/ern_tcp.erl:337`, `named/1`, which `ip_address/1` reaches from `connect/7`, `listen/6` and the TLS `reference/1`. In the report: E.18 line 711, and the comment on `Tcp.connect` at line 760.
2. **Quote:**
   - The code: `named(Name) -> case inet:parse_address(Name) of {ok, IpAddress} -> {ok, IpAddress};`
   - The report on `ipAddress`: "It answers `None` for another text, a host's name, a number with a sign, a decimal number with a leading zero, `192.0.2.07`, ..."
3. **What is wrong:**
   - `inet:parse_address` is the host's lax, inet_aton-style reader. It takes octal (`0177.0.0.1`), hexadecimal (`0x7f.0.0.1`), short forms (`127.1`), a bare 32-bit number (`2130706433`) and a sign.
   - `ipAddress` uses the strict reader and answers `None` for all of them, which tells the reader "not an address, a name".
   - `connect` then reaches loopback. A leading zero is octal, so `127.0.0.010` reaches `127.0.0.8`, where a person reads `.10`.
   - A program that admits a host text from the network by `ipAddress` before it connects (a webhook, an outbound fetch) is bypassed: the classic parser-differential SSRF. `Uri`'s host is "as `Tcp.connect` takes a host" (G.12), so a URL's authority reaches it directly.
   - A program that connects first and then checks `Tcp.remote`'s host with `ipAddress` is safe.
   - `listen("0", p)` listens on every interface.
   - The diff only changed `ipAddress`'s doc and E.18's sentence, but those now name the very case.
4. **Shown:** `scratch/S/ip/src/main.ern` and `octal.ern`, run with `CLONE/bin/ern`, against a listener on `127.0.0.1` (and one on `127.0.0.8`):
   ```

   127.0.0.1: ipAddress Some(<<127, 0, 0, 1>>), connect connected to Right(Tcp.Endpoint(host = "127.0.0.1", port = 34117))
   0177.0.0.1: ipAddress None, connect connected to Right(Tcp.Endpoint(host = "127.0.0.1", port = 34117))
   0x7f.0.0.1: ipAddress None, connect connected to Right(... "127.0.0.1" ...)
   127.1: ipAddress None, connect connected to Right(... "127.0.0.1" ...)
   2130706433: ipAddress None, connect connected to Right(... "127.0.0.1" ...)
   127.000.000.001: ipAddress None, connect connected to Right(... "127.0.0.1" ...)
   127.0.0.010: ipAddress None
   connect reached Right(Tcp.Endpoint(host = "127.0.0.8", port = 46423))
   listen "0": Right(35429)
   ```
   `erl` shows the same split: `inet:parse_address("192.0.2.010")` gives `{192,0,2,8}`, while `parse_strict_address` gives `einval`. `inet:getaddr` reads these forms as numbers too, so a name lookup does not protect.
5. **Fix:**
   - Code: `ip_address/1` answers `Left(Invalid)` for a text the lax reader takes and the strict one refuses, so that `connect`, `connectTls`, `listen` and `ipAddress` agree.
   - Report: E.18 gains one sentence saying so.

#### Matters of clarity

**2. E.18 line 711 leaves a reader to take these texts for names.**
- **Quote:** "None for another text, a host's name, … a decimal number with a leading zero".
- **What is wrong:** E.18 never says how `connect` and `listen` read a host text. A reader concludes `192.0.2.07` is looked up as a name; the host reads it as an address.
- **Shown:** by finding 1.
- **Fix:** the sentence of finding 1's fix, placed where E.18 says how `connect` and `listen` read a host.

**3. Setting `alert_timeout` changes the whole host, the node's carrier among it, and only from the run's first `listenTls` or `connectTls`.**
- **Place:** `ern_tcp.erl:156`; E.18 line 713.
- **Quote:** "After a fatal alert of its own the host closes a connection over TLS at once, its `alert_timeout` set to 0."
- **What is wrong:**
  - The host reads this setting each time a connection ends (OTP `ssl_gen_statem.erl:1234`, `terminate({shutdown, own_alert}, …)`).
  - `with_ssl/3` is its only setter.
  - So on a node, the carrier's own TLS waits 5 s after its own alert until the program's first TLS call, and not at all after it.
  - This is harmless, but the carrier's behavior depends on what the program did, and §12.5 does not say so.
- **Shown:** by reading only; I did not start a node.
- **Fix:** set it as a node boots, or have §12.5 say the carrier takes it from the first TLS call.

#### Where Ernest made the work harder

Nothing in my two probe programs. They tried `Tcp.ipAddress`, `Tcp.connect` and `Tcp.listen`, and 19 targets through `Http.filePath`.

#### Left over from an earlier rule

None found. I checked these:
- `ipAddress`'s Ernest check for `%`, `+` and `-` is still needed. The host's strict reader takes `fe80::1%eth0`, `192.0.2.+1`, `1.2.3.+04` and `192.0.2.-0`.
- `ern_code:ensure_loaded/1` still has callers: `ern_cli` at 1484, 1546 and 2684, and `ern_rt:6412`.
- `LINGER_CHECK` is still the cap of the wait between looks.

#### What changed, and what each lets someone do

- **A fault that ends a listener, a socket or a started program** (the `'$ern_fault'` clauses in `listener_loop`, `listener_closed`, `socket_loop`, and in `starting`, `running` and `over`). It now ends the resource as §6.5 and §8.4 say. Foreign code could already kill these processes, since "the checks confine nothing". A peer is trusted (§8.7: "A node trusts each peer it lists"). A far end cannot reach the path. The bytes still linger through `close_socket`.
- **A wrap's fault met by the kept process** (`is_kept`, `kept_loop`). The fault goes to the target. The `'$ern_kept'` mark is read only for a pid of this node. No exposure.
- **A socket's close, its last bytes, and `alert_timeout`.** The waits between looks run from 1 ms up to 1 s, and the 5 s idle and 3 min bounds hold. No new hold for a far end. `alert_timeout` 0 shortens what a failed handshake holds.
- **`Http.target` and `Http.filePath`** (doc and tests only; the code is unchanged). I ran 19 targets: absolute forms, `CONNECT`, `%2e%2e`, `.%2e`, `%5c`, `%00`, overlong UTF-8, `//..`, `*`. None escapes the root. `..%5c..%5cetc` is the single name `/srv/..\..\etc`, which leaves nothing on Linux. A `CONNECT` target is `None`. A lowercase `connect` is origin form, correctly, since methods are case-sensitive.
- **A foreign call into a module the host cannot load** (`unloaded/1`). `code:prepare_loading` loads nothing and runs no on_load function. The module comes from a declaration, or from the host's name for a fun that foreign code gave. No exposure.
- **The boundary's check** (`checker_loop`). Only the comment changed. The monitor and lookout references cannot be forged.

#### What I read and what I did not

- **Read:**
  - The whole of `s_security.diff`.
  - Each changed function whole in its file, with its callers:
    - `ern_boundary`: `raised`, `lacked`, `unloaded`, `checker_loop`, `lookout`.
    - `ern_rt`: `faulted`, `fault_ended`, `is_kept`, `kept`, `reaper_held`, `kept_loop`, `sent`, `adapted_way`, `met`, `ended_with`, `is_program_ending`, `load`, `undefined_function`, `run_main`'s end, `exit_read`.
    - `ern_code`: `ensure_loaded`, `own_loaded`, `own_file`.
    - `ern_os`: `spawn_program`, `starting`, `running`, and `over` in part.
    - `ern_tcp`: `serve`, `with_ssl`, `ip_address`, `named`, `connect`, `reference`, `strict_address`, `opened`, `listener_loop`, `listener_closed`, `socket_process`, `writer`, `socket_loop`, `ending`, `close_socket`, `closer`, `lingering`.
    - `tcp.ern`'s `ipAddress`, `http.ern`'s `target` and `filePath` with their helpers, `path.ern`'s `join` and `under`, and the shell's `browse_hinted`.
  - Report: §8.4, §8.2, §8.6, §11.2 with its subsections .15 to .17, §11.3, E.17, E.18, E.23 and G.11, and parts of E.21 and G.12.
  - Untouched code, briefly: `bin/ern`, `ern_cli:node_flags`, the helper's `given_environment` and its fork and exec (no descriptor leaks), `ern_node`'s creation of the directory and key and `add_peer`, and the carrier's head. In `site.js`, the sinks only: it uses `textContent` throughout, and pages it fetches are same-origin parts moved in with `adoptNode`.
- **Not read:**
  - The shell's code for its history and startup files, and the rest of `ern_shell`.
  - Http's parsers and body readers, unchanged since v0.11.0.
  - The rest of the helper and of the libraries.
  - `site.js` beyond its sinks.
  - The log and the plan, by the brief.
- **Not run:** a node, so finding 3 is not shown by a run.
- **State:** all my runs ended by themselves, and none of my processes is left running.
